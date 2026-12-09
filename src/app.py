from db import get_connection

PAGE_SIZE = 10

# Column names can't be sent as %s parameters, so the user picks
# from a fixed list and only these exact strings reach the SQL.
SORT_OPTIONS = {
    "1": ("price DESC", "price, highest first"),
    "2": ("price ASC", "price, lowest first"),
    "3": ("total_points DESC", "total points"),
    "4": ("points_per_million DESC", "points per million"),
}


def choose_manager(cursor):
    username = input("Username: ").strip()
    cursor.execute(
        "SELECT manager_id, username FROM managers WHERE username = %s",
        (username,),
    )
    row = cursor.fetchone()
    if row is None:
        print("No manager with that username.")
    return row


def search_players(cursor):
    name = input("Name contains (blank = all): ").strip()
    position = input("Position GKP/DEF/MID/FWD (blank = all): ").strip().upper()
    max_price = input("Max price (blank = no limit): ").strip()

    print("Sort by:")
    for key, (_, label) in SORT_OPTIONS.items():
        print(f"  {key}. {label}")
    order_by = SORT_OPTIONS.get(input("Choice: ").strip(), SORT_OPTIONS["1"])[0]

    conditions = ["web_name LIKE %s"]
    params = [f"%{name}%"]
    if position:
        conditions.append("position = %s")
        params.append(position)
    if max_price:
        conditions.append("price <= %s")
        params.append(max_price)

    where = " AND ".join(conditions)
    page = 1
    while True:
        cursor.execute(
            f"""
            SELECT player_id, web_name, team, position, price,
                   total_points, points_per_million
            FROM v_player_value
            WHERE {where}
            ORDER BY {order_by}, player_id
            LIMIT %s OFFSET %s
            """,
            (*params, PAGE_SIZE, (page - 1) * PAGE_SIZE),
        )
        rows = cursor.fetchall()
        if not rows:
            print("No more results.")
            break

        print(f"\n--- Page {page} ---")
        print(f"{'ID':>4}  {'Name':<20} {'Team':<5} {'Pos':<4} {'Price':>5} {'Pts':>4} {'Pts/m':>6}")
        for r in rows:
            print(f"{r[0]:>4}  {r[1]:<20} {r[2]:<5} {r[3]:<4} {r[4]:>5} {r[5]:>4} {r[6]:>6}")

        nav = input("[n]ext, [p]revious, [q]uit: ").strip().lower()
        if nav == "n":
            page += 1
        elif nav == "p" and page > 1:
            page -= 1
        elif nav == "q":
            break


def show_watchlist(cursor, manager_id):
    cursor.execute(
        """
        SELECT p.player_id, p.web_name, v.team, p.price, v.total_points, w.note
        FROM watchlist w
        JOIN players p ON p.player_id = w.player_id
        JOIN v_player_value v ON v.player_id = p.player_id
        WHERE w.manager_id = %s
        ORDER BY v.total_points DESC
        """,
        (manager_id,),
    )
    rows = cursor.fetchall()
    if not rows:
        print("Your watchlist is empty.")
        return
    for r in rows:
        print(f"{r[0]:>4}  {r[1]:<20} {r[2]:<5} {r[3]:>5} {r[4]:>4}  {r[5] or ''}")


def add_to_watchlist(conn, cursor, manager_id):
    player_id = input("Player ID to add: ").strip()
    note = input("Note (optional): ").strip() or None
    try:
        cursor.execute(
            "INSERT INTO watchlist (manager_id, player_id, note) VALUES (%s, %s, %s)",
            (manager_id, player_id, note),
        )
        conn.commit()
        print("Added.")
    except Exception as err:
        conn.rollback()
        print(f"Could not add: {err}")


def update_note(conn, cursor, manager_id):
    player_id = input("Player ID: ").strip()
    note = input("New note: ").strip() or None
    cursor.execute(
        "UPDATE watchlist SET note = %s WHERE manager_id = %s AND player_id = %s",
        (note, manager_id, player_id),
    )
    conn.commit()
    print("Updated." if cursor.rowcount else "That player isn't on your watchlist.")


def remove_from_watchlist(conn, cursor, manager_id):
    player_id = input("Player ID to remove: ").strip()
    cursor.execute(
        "DELETE FROM watchlist WHERE manager_id = %s AND player_id = %s",
        (manager_id, player_id),
    )
    conn.commit()
    print("Removed." if cursor.rowcount else "That player isn't on your watchlist.")


def team_report(cursor):
    cursor.execute(
        """
        SELECT t.name, SUM(s.goals), SUM(s.xg), ROUND(SUM(s.goals) - SUM(s.xg), 2)
        FROM player_gameweek_stats s
        JOIN players p ON p.player_id = s.player_id
        JOIN teams t ON t.team_id = p.team_id
        GROUP BY t.team_id, t.name
        ORDER BY SUM(s.xg) DESC
        """
    )
    print(f"{'Team':<20} {'Goals':>5} {'xG':>7} {'+/-':>6}")
    for r in cursor.fetchall():
        print(f"{r[0]:<20} {r[1]:>5} {r[2]:>7} {r[3]:>6}")


def main():
    conn = get_connection()
    cursor = conn.cursor()
    try:
        manager = None
        while manager is None:
            manager = choose_manager(cursor)
        manager_id, username = manager
        print(f"Logged in as {username}")

        while True:
            print(
                "\n1. Search players\n2. My watchlist\n3. Add to watchlist\n"
                "4. Edit note\n5. Remove from watchlist\n6. Team report\n0. Quit"
            )
            choice = input("Choice: ").strip()
            if choice == "1":
                search_players(cursor)
            elif choice == "2":
                show_watchlist(cursor, manager_id)
            elif choice == "3":
                add_to_watchlist(conn, cursor, manager_id)
            elif choice == "4":
                update_note(conn, cursor, manager_id)
            elif choice == "5":
                remove_from_watchlist(conn, cursor, manager_id)
            elif choice == "6":
                team_report(cursor)
            elif choice == "0":
                break
    finally:
        cursor.close()
        conn.close()


if __name__ == "__main__":
    main()