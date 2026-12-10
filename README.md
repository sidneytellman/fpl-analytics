# FPL Analytics

![Tests](https://github.com/sidneytellman/fpl-analytics/actions/workflows/tests.yml/badge.svg)
![Weekly update](https://github.com/sidneytellman/fpl-analytics/actions/workflows/weekly.yml/badge.svg)

Automated Fantasy Premier League analytics. Every week, a GitHub Actions
workflow fetches fresh player and fixture data from the FPL API, generates
charts with Python, and publishes them to a live site.

**Live site:** https://sidneytellman.github.io/fpl-analytics/

The charts on the live site are interactive: hover over any player to see
their name, team, price and stats, filter by position, and drag to zoom in.
You can also search for any player to see their season so far and a projection
for their next five fixtures.

![xG vs xA chart](docs/xg_vs_xa.png)

## How it works

```
FPL API → fetch.py / history.py → data/*.csv + docs/data/players.json
        → charts.py → docs/*.html + docs/*.png → GitHub Pages
                 ↑
     GitHub Actions (every Tuesday 06:00 UTC)
```

1. `src/fetch.py` pulls all player data and upcoming fixtures from the FPL API
   and saves them as dated CSV files in `data/`.
2. `src/history.py` downloads each player's gameweek history and previous
   seasons, calculates a points projection, and saves everything to
   `docs/data/players.json` for the player search page.
3. `src/charts.py` builds the charts: interactive HTML with Plotly for the live
   site, and static PNG images with matplotlib for this README.
4. `src/main.py` runs all of the above in order.
5. `.github/workflows/weekly.yml` runs the pipeline on a schedule and commits
   the new data and charts back to the repo.
6. GitHub Pages serves the `docs/` folder as the public site.

## Charts

All scatter charts include players with 450+ minutes. In each chart the top
players are highlighted in red and labelled, everyone else is shown in blue,
and buttons let you filter by position.

- **Who's creating and finishing the most?** Expected goals (xG) vs expected
  assists (xA). Dashed lines mark the top 10% for each.
- **Best value in FPL right now.** Total points vs price, highlighting points
  per million.
- **Best value by position.** The top 10 points per million for goalkeepers,
  defenders, midfielders and forwards.
- **Who's beating their xG?** Goals scored vs expected goals. Players above
  the diagonal are scoring more than their chances suggest.
- **Differentials.** Form vs ownership, highlighting in-form players owned by
  fewer than 10% of managers.
- **Defensive returns.** Clean sheets vs expected goals conceded per 90 for
  goalkeepers and defenders.
- **Fixture difficulty.** Every team's next five fixtures, coloured by FPL's
  difficulty rating, with the easiest run at the top.
- **Trends over time.** Total points, form, price and ownership for the current
  top 10, built from the weekly data files.

## Player search

`docs/player.html` lets you search for any player who has played this season
and shows:

- points per gameweek, cumulative points, and xG/xA per gameweek
- previous Premier League seasons, with points per 90
- a projection for the next five fixtures, next to FPL's own expected points

The projection is a simple, transparent model: 50% recent form (last five
matches played), 30% this season's average and 20% last season's points per
90, scaled to the minutes the player gets now. Each fixture then adjusts that
up or down by its difficulty rating. It does not know about injuries,
rotation or penalties.

## Run it locally

```
pip install -r requirements.txt
python src/main.py
```

Fetching player histories makes one request per player, so a full run takes a
few minutes. The charts and data are saved to `docs/`. The player search page
reads a JSON file, so view the site through a local web server rather than
opening the file directly:

```
python -m http.server 8000 -d docs
```

Then open http://localhost:8000.

## Database

Besides the CSV and JSON files, the project stores its data in a MySQL 8.4 database, fpl_analytics. The database holds teams, positions, players, gameweeks, fixtures and per-match player stats, plus managers and their player watchlists.

Database files
File	Contents
schema.sql	All tables, data types, constraints, relations and the view v_player_value
data.sql	Synthetic test data
queries.sql	Example SQL queries, each with a comment explaining its purpose
database-diagram.png	ER diagram
reflektion.pdf	Reflection on architecture, normalisation, security and design choices
src/	Application code, including the code that connects to MySQL

ER diagram

Requirements
Docker Desktop
Python 3.10+
1. Create a .env file

Create a file called .env in the project root. Docker uses it to set up MySQL, and the Python code uses it to connect:

MYSQL_ROOT_PASSWORD=choose-a-root-password
MYSQL_USER=fpl_admin
MYSQL_PASSWORD=choose-a-password
DB_HOST=127.0.0.1
DB_PORT=3309
DB_NAME=fpl_analytics

Keep MYSQL_USER=fpl_admin: the view in schema.sql is created with fpl_admin as its owner. .env is listed in .gitignore, so passwords never end up in the repository.

2. Start MySQL
docker compose -f fpl-compose.yaml up -d

This starts MySQL 8.4 in a container called fpl-mysql, creates the empty database fpl_analytics and the user from .env, and makes the server available on 127.0.0.1:3309. Wait about 20 seconds for it to finish starting.

3. Load the schema and test data

Copy the files into the container and import them. Run schema.sql before data.sql:

docker cp schema.sql fpl-mysql:/tmp/schema.sql
docker cp data.sql fpl-mysql:/tmp/data.sql
docker exec fpl-mysql sh -c 'MYSQL_PWD=$MYSQL_PASSWORD mysql -u $MYSQL_USER fpl_analytics < /tmp/schema.sql'
docker exec fpl-mysql sh -c 'MYSQL_PWD=$MYSQL_PASSWORD mysql -u $MYSQL_USER fpl_analytics < /tmp/data.sql'

The commands read the username and password from the container itself, so you don't need to type them. They work the same in PowerShell, Command Prompt and bash.

4. Run the example queries

Connect to the database with DBeaver or another SQL client:

Setting	Value
Host	127.0.0.1
Port	3309
Database	fpl_analytics
User	fpl_admin
Password	MYSQL_PASSWORD from .env

Open queries.sql and run the queries one at a time. The last block demonstrates INSERT, UPDATE and DELETE inside a transaction that ends with ROLLBACK, so it does not change the data.

5. Run the application
pip install -r requirements.txt
python src/app.py

app.py is a command-line program for FPL managers. Log in with a username from the managers table (run SELECT username FROM managers LIMIT 5; to find one), then choose from the menu:

Search players by name, position and max price, sorted by price, total points or points per million, ten results per page
My watchlist – the players you're following, with their points and notes
Add to watchlist
Edit note on a watchlisted player
Remove from watchlist
Team report – goals vs expected goals (xG) for every team

All user input is sent to MySQL as query parameters, never pasted into the SQL string. The sort order can't be a parameter, so the user picks from a fixed list and only those exact strings reach the query.

Python files that use the database
File	Purpose
src/db.py	Opens the MySQL connection using the settings in .env. Run it on its own to test the connection.
src/app.py	The command-line program described above
src/import_db.py	Fetches teams, gameweeks, players, fixtures and per-match stats from the FPL API and saves them in the database
src/seed_users.py	Creates 30 synthetic managers (with Faker) and gives each a random watchlist
Optional: build the data from the FPL API instead

data.sql already contains a full set of data. To build it yourself with live data from the API, load only schema.sql in step 3 and then run:

python src/import_db.py
python src/seed_users.py

import_db.py makes one request per player, so it takes a few minutes. Run it before seed_users.py, because the watchlists need players to exist. Don't run seed_users.py on a database that already has data.sql loaded, since the usernames would clash.

## Engineering

- **Continuous integration.** Every push and pull request runs
  `.github/workflows/tests.yml`: linting with ruff, then the test suite.
- **Tests.** `pytest` covers the data cleaning (`test_fetch.py`), and the charts.