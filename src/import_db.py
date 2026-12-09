import time
from datetime import datetime
from decimal import Decimal

from db import get_connection
from fetch import download

BOOTSTRAP_URL = "https://fantasy.premierleague.com/api/bootstrap-static/"
FIXTURES_URL = "https://fantasy.premierleague.com/api/fixtures/"
SUMMARY_URL = "https://fantasy.premierleague.com/api/element-summary/{}/"


def to_datetime(value):
    if value is None:
        return None
    return datetime.fromisoformat(value).replace(tzinfo=None)


def import_teams(cursor, teams):
    sql = """
        INSERT INTO teams (team_id, name, short_name)
        VALUES (%s, %s, %s)
        ON DUPLICATE KEY UPDATE
            name = VALUES(name),
            short_name = VALUES(short_name)
    """
    rows = [(t["id"], t["name"], t["short_name"]) for t in teams]
    cursor.executemany(sql, rows)
    print(f"Teams: {len(rows)} rows imported")


def import_gameweeks(cursor, events):
    sql = """
        INSERT INTO gameweeks (gameweek_id, name, deadline, finished)
        VALUES (%s, %s, %s, %s)
        ON DUPLICATE KEY UPDATE
            name = VALUES(name),
            deadline = VALUES(deadline),
            finished = VALUES(finished)
    """
    rows = [
        (e["id"], e["name"], to_datetime(e["deadline_time"]), e["finished"])
        for e in events
    ]
    cursor.executemany(sql, rows)
    print(f"Gameweeks: {len(rows)} rows imported")


def import_players(cursor, elements):
    sql = """
        INSERT INTO players
            (player_id, team_id, position_id, first_name, last_name, web_name, price)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        ON DUPLICATE KEY UPDATE
            team_id = VALUES(team_id),
            position_id = VALUES(position_id),
            first_name = VALUES(first_name),
            last_name = VALUES(last_name),
            web_name = VALUES(web_name),
            price = VALUES(price)
    """
    rows = [
        (
            p["id"],
            p["team"],
            p["element_type"],
            p["first_name"],
            p["second_name"],
            p["web_name"],
            Decimal(p["now_cost"]) / 10,
        )
        for p in elements
    ]
    cursor.executemany(sql, rows)
    print(f"Players: {len(rows)} rows imported")


def import_fixtures(cursor, fixtures):
    sql = """
        INSERT INTO fixtures
            (fixture_id, gameweek_id, home_team_id, away_team_id, kickoff,
             home_score, away_score, home_difficulty, away_difficulty, finished)
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        ON DUPLICATE KEY UPDATE
            gameweek_id = VALUES(gameweek_id),
            home_team_id = VALUES(home_team_id),
            away_team_id = VALUES(away_team_id),
            kickoff = VALUES(kickoff),
            home_score = VALUES(home_score),
            away_score = VALUES(away_score),
            home_difficulty = VALUES(home_difficulty),
            away_difficulty = VALUES(away_difficulty),
            finished = VALUES(finished)
    """
    rows = [
        (
            f["id"],
            f["event"],
            f["team_h"],
            f["team_a"],
            to_datetime(f["kickoff_time"]),
            f["team_h_score"],
            f["team_a_score"],
            f["team_h_difficulty"],
            f["team_a_difficulty"],
            f["finished"],
        )
        for f in fixtures
    ]
    cursor.executemany(sql, rows)
    print(f"Fixtures: {len(rows)} rows imported")


def import_player_stats(cursor, elements, pause=0.2):
    sql = """
        INSERT INTO player_gameweek_stats
            (player_id, fixture_id, gameweek_id, minutes, goals, assists,
             clean_sheet, bonus, xg, xa, points)
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        ON DUPLICATE KEY UPDATE
            gameweek_id = VALUES(gameweek_id),
            minutes = VALUES(minutes),
            goals = VALUES(goals),
            assists = VALUES(assists),
            clean_sheet = VALUES(clean_sheet),
            bonus = VALUES(bonus),
            xg = VALUES(xg),
            xa = VALUES(xa),
            points = VALUES(points)
    """
    players = [p for p in elements if p["minutes"] > 0]
    total = 0

    for i, p in enumerate(players, start=1):
        try:
            summary = download(SUMMARY_URL.format(p["id"]))
        except Exception as err:
            print(f"Skipped player {p['id']}: {err}")
            continue

        rows = [
            (
                p["id"],
                h["fixture"],
                h["round"],
                h["minutes"],
                h["goals_scored"],
                h["assists"],
                h["clean_sheets"] > 0,
                h["bonus"],
                Decimal(h["expected_goals"]),
                Decimal(h["expected_assists"]),
                h["total_points"],
            )
            for h in summary["history"]
        ]
        cursor.executemany(sql, rows)
        total += len(rows)

        if i % 50 == 0:
            print(f"  {i}/{len(players)} players done")
        time.sleep(pause)

    print(f"Player stats: {total} rows imported")


def main():
    data = download(BOOTSTRAP_URL)
    fixtures = download(FIXTURES_URL)

    conn = get_connection()
    cursor = conn.cursor()
    try:
        import_teams(cursor, data["teams"])
        import_gameweeks(cursor, data["events"])
        import_players(cursor, data["elements"])
        import_fixtures(cursor, fixtures)
        import_player_stats(cursor, data["elements"])
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cursor.close()
        conn.close()


if __name__ == "__main__":
    main()