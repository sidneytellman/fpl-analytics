import random
from faker import Faker
from db import get_connection

NUM_MANAGERS = 30
NOTES = [
    "captain options",
    "Watch price rise",
    "Good fixtures coming up",
    "Injury doubt",
    "Wildcard used",
    "Differential pick",
    "Needs to transfer out",
    "Strong team selection",
    None, 
    None,
]

fake = Faker("sv_SE")
random.seed(42)  
Faker.seed(42)

def seed_managers(cursor):
    sql = "INSERT INTO managers (username, email) VALUES (%s, %s)"
    rows = [(fake.user_name(), fake.email()) for _ in range(NUM_MANAGERS)]
    cursor.executemany(sql, rows)
    print(f"Managers: {len(rows)} rows inserted.")

def seed_watchlists(cursor):
    cursor.execute("SELECT manager_id FROM managers")
    manager_ids = [row[0] for row in cursor.fetchall()]

    cursor.execute("SELECT player_id FROM players")
    player_ids = [row[0] for row in cursor.fetchall()]

    sql = "INSERT INTO watchlist (manager_id, player_id, note) VALUES (%s, %s, %s)"
    rows = []
    for manager_id in manager_ids:
        picks = random.sample(player_ids, k=random.randint(3, 8))
        for player_id in picks:
            rows.append((manager_id, player_id, random.choice(NOTES)))

    cursor.executemany(sql, rows)
    print(f"Watchlists: {len(rows)} rows inserted.")

def main():
    conn = get_connection()
    cursor = conn.cursor()
    try:
        seed_managers(cursor)
        seed_watchlists(cursor)
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cursor.close()
        conn.close()

if __name__ == "__main__":
    main()