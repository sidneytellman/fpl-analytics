-- =====================================================================
-- queries.sql – FPL Analytics
-- Example queries against fpl_analytics. Each query is preceded by a
-- comment explaining what question it answers and why the app needs it.
-- =====================================================================

USE fpl_analytics;


-- ---------------------------------------------------------------------
-- 1. Player search: midfielders priced at 6.0m or less, cheapest first.
--    Basic SELECT with JOINs, WHERE and ORDER BY. Used when a manager
--    is looking for budget options in a specific position.
-- ---------------------------------------------------------------------
SELECT p.web_name,
       t.short_name AS team,
       pos.short_name AS position,
       p.price
FROM players p
JOIN teams t       ON t.team_id = p.team_id
JOIN positions pos ON pos.position_id = p.position_id
WHERE pos.short_name = 'MID'
  AND p.price <= 6.0
ORDER BY p.price, p.web_name;


-- ---------------------------------------------------------------------
-- 2. Fixtures and results for one gameweek, with team names.
--    The teams table is joined twice: once for the home side and once
--    for the away side.
-- ---------------------------------------------------------------------
SELECT g.name         AS gameweek,
       home_t.name    AS home_team,
       f.home_score,
       f.away_score,
       away_t.name    AS away_team,
       f.kickoff
FROM fixtures f
JOIN teams home_t   ON home_t.team_id = f.home_team_id
JOIN teams away_t   ON away_t.team_id = f.away_team_id
LEFT JOIN gameweeks g ON g.gameweek_id = f.gameweek_id
WHERE f.gameweek_id = 1
ORDER BY f.kickoff;


-- ---------------------------------------------------------------------
-- 3. Top 10 players by total points this season.
--    Uses the view v_player_value, which already aggregates each
--    player's stats, so the app doesn't have to repeat that logic.
-- ---------------------------------------------------------------------
SELECT web_name, team, position, price, total_points
FROM v_player_value
ORDER BY total_points DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 4. Best value per position: the top 3 players in each position by
--    points per million, counting only players with at least 270
--    minutes (three full matches) so one lucky cameo doesn't top the list.
--    Window function ROW_NUMBER() ranks the players within each position.
-- ---------------------------------------------------------------------
SELECT position, web_name, team, price, total_points, points_per_million
FROM (
    SELECT v.*,
           ROW_NUMBER() OVER (PARTITION BY v.position
                              ORDER BY v.points_per_million DESC) AS rn
    FROM v_player_value v
    WHERE v.minutes >= 270
) ranked
WHERE rn <= 3
ORDER BY position, rn;


-- ---------------------------------------------------------------------
-- 5. Players in form: most points over the last 5 finished gameweeks.
--    Subquery picks out the 5 latest finished gameweeks. (MySQL does not
--    allow LIMIT directly inside IN, so it is wrapped in a derived table.)
-- ---------------------------------------------------------------------
SELECT p.web_name,
       t.short_name   AS team,
       SUM(s.points)  AS points_last_5
FROM player_gameweek_stats s
JOIN players p ON p.player_id = s.player_id
JOIN teams t   ON t.team_id = p.team_id
WHERE s.gameweek_id IN (
    SELECT gameweek_id FROM (
        SELECT gameweek_id
        FROM gameweeks
        WHERE finished = 1
        ORDER BY gameweek_id DESC
        LIMIT 5
    ) last_five
)
GROUP BY p.player_id, p.web_name, t.short_name
ORDER BY points_last_5 DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 6. Highest-scoring player in each gameweek.
--    Points are summed per gameweek first (a player can have two fixtures
--    in a double gameweek), then RANK() picks the top scorer. RANK keeps
--    ties, so a gameweek can show more than one player.
-- ---------------------------------------------------------------------
WITH gw_points AS (
    SELECT gameweek_id, player_id, SUM(points) AS points
    FROM player_gameweek_stats
    GROUP BY gameweek_id, player_id
),
ranked AS (
    SELECT gameweek_id, player_id, points,
           RANK() OVER (PARTITION BY gameweek_id ORDER BY points DESC) AS rnk
    FROM gw_points
)
SELECT g.name AS gameweek, p.web_name, r.points
FROM ranked r
JOIN gameweeks g ON g.gameweek_id = r.gameweek_id
JOIN players p   ON p.player_id = r.player_id
WHERE r.rnk = 1
ORDER BY r.gameweek_id;


-- ---------------------------------------------------------------------
-- 7. Players scoring more goals than their expected goals (xG).
--    A large positive difference can mean a player is finishing well,
--    or is on a lucky streak that may not last.
-- ---------------------------------------------------------------------
SELECT p.web_name,
       t.short_name                      AS team,
       SUM(s.goals)                      AS goals,
       SUM(s.xg)                         AS xg,
       ROUND(SUM(s.goals) - SUM(s.xg), 2) AS goals_minus_xg
FROM player_gameweek_stats s
JOIN players p ON p.player_id = s.player_id
JOIN teams t   ON t.team_id = p.team_id
GROUP BY p.player_id, p.web_name, t.short_name
HAVING SUM(s.xg) > 0
ORDER BY goals_minus_xg DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 8. League table calculated from finished fixtures.
--    The CTE turns every fixture into two rows (one per team) so home and
--    away matches can be counted the same way. Win = 3 points, draw = 1.
-- ---------------------------------------------------------------------
WITH results AS (
    SELECT home_team_id AS team_id, home_score AS goals_for, away_score AS goals_against
    FROM fixtures
    WHERE finished = 1
    UNION ALL
    SELECT away_team_id, away_score, home_score
    FROM fixtures
    WHERE finished = 1
)
SELECT t.name,
       COUNT(*)                                  AS played,
       SUM(r.goals_for > r.goals_against)        AS won,
       SUM(r.goals_for = r.goals_against)        AS drawn,
       SUM(r.goals_for < r.goals_against)        AS lost,
       SUM(r.goals_for)                          AS goals_for,
       SUM(r.goals_against)                      AS goals_against,
       SUM(r.goals_for) - SUM(r.goals_against)   AS goal_difference,
       SUM(r.goals_for > r.goals_against) * 3
         + SUM(r.goals_for = r.goals_against)    AS points
FROM results r
JOIN teams t ON t.team_id = r.team_id
GROUP BY t.team_id, t.name
ORDER BY points DESC, goal_difference DESC, goals_for DESC;


-- ---------------------------------------------------------------------
-- 9. Easiest upcoming schedule: average difficulty of each team's next
--    5 unplayed fixtures (lower = easier). Helps managers decide which
--    teams' players to transfer in.
-- ---------------------------------------------------------------------
WITH upcoming AS (
    SELECT home_team_id AS team_id, home_difficulty AS difficulty, kickoff
    FROM fixtures
    WHERE finished = 0
    UNION ALL
    SELECT away_team_id, away_difficulty, kickoff
    FROM fixtures
    WHERE finished = 0
),
numbered AS (
    SELECT team_id, difficulty,
           ROW_NUMBER() OVER (PARTITION BY team_id
                              ORDER BY kickoff IS NULL, kickoff) AS n
    FROM upcoming
)
SELECT t.name,
       COUNT(*)                   AS fixtures_counted,
       ROUND(AVG(n.difficulty), 2) AS avg_difficulty
FROM numbered n
JOIN teams t ON t.team_id = n.team_id
WHERE n.n <= 5
GROUP BY t.team_id, t.name
ORDER BY avg_difficulty, t.name;


-- ---------------------------------------------------------------------
-- 10. One manager's watchlist with current stats for each player.
--     Combines the manager's own data (watchlist, note) with the
--     aggregated player stats from the view.
-- ---------------------------------------------------------------------
SELECT m.username,
       v.web_name, v.team, v.position, v.price, v.total_points,
       w.note,
       w.added_at
FROM watchlist w
JOIN managers m       ON m.manager_id = w.manager_id
JOIN v_player_value v ON v.player_id = w.player_id
WHERE m.manager_id = (SELECT MIN(manager_id) FROM watchlist)  -- first manager who has a watchlist
ORDER BY w.added_at DESC;


-- ---------------------------------------------------------------------
-- 11. Most watched players across all managers.
--     Shows which players are popular in the app right now.
-- ---------------------------------------------------------------------
SELECT p.web_name,
       t.short_name AS team,
       COUNT(*)     AS watchers
FROM watchlist w
JOIN players p ON p.player_id = w.player_id
JOIN teams t   ON t.team_id = p.team_id
GROUP BY p.player_id, p.web_name, t.short_name
ORDER BY watchers DESC, p.web_name
LIMIT 10;


-- ---------------------------------------------------------------------
-- 12. Players who have not played a single minute this season.
--     NOT EXISTS finds players with no stats row where minutes > 0.
--     Useful for spotting injured or benched players to avoid.
-- ---------------------------------------------------------------------
SELECT p.web_name,
       t.short_name AS team,
       p.price
FROM players p
JOIN teams t ON t.team_id = p.team_id
WHERE NOT EXISTS (
    SELECT 1
    FROM player_gameweek_stats s
    WHERE s.player_id = p.player_id
      AND s.minutes > 0
)
ORDER BY p.price DESC;


-- ---------------------------------------------------------------------
-- 13. Watchlist changes (INSERT / UPDATE / DELETE), as the app does them.
--     Wrapped in a transaction that ends with ROLLBACK, so running this
--     block demonstrates the statements without changing the test data.
-- ---------------------------------------------------------------------
-- Pick an existing manager and player so the example works with any data.
SET @manager_id = (SELECT MIN(manager_id) FROM managers);
SET @player_id  = (SELECT MIN(player_id)  FROM players);

START TRANSACTION;


-- Add the player to the manager's watchlist (or update the note if he
-- is already on it).
INSERT INTO watchlist (manager_id, player_id, note)
VALUES (@manager_id, @player_id, 'Good fixtures coming up') AS new
ON DUPLICATE KEY UPDATE note = new.note;

-- Change the note.
UPDATE watchlist
SET note = 'Price rise expected'
WHERE manager_id = @manager_id AND player_id = @player_id;

-- Remove the player from the watchlist.
DELETE FROM watchlist
WHERE manager_id = @manager_id AND player_id = @player_id;

ROLLBACK;