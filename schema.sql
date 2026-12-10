-- MySQL dump 10.13  Distrib 8.4.13, for Linux (x86_64)
--
-- Host: localhost    Database: fpl_analytics
-- ------------------------------------------------------
-- Server version	8.4.13

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `fixtures`
--

DROP TABLE IF EXISTS `fixtures`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fixtures` (
  `fixture_id` smallint unsigned NOT NULL,
  `gameweek_id` tinyint unsigned DEFAULT NULL,
  `home_team_id` tinyint unsigned NOT NULL,
  `away_team_id` tinyint unsigned NOT NULL,
  `kickoff` datetime DEFAULT NULL,
  `home_score` tinyint unsigned DEFAULT NULL,
  `away_score` tinyint unsigned DEFAULT NULL,
  `home_difficulty` tinyint unsigned NOT NULL,
  `away_difficulty` tinyint unsigned NOT NULL,
  `finished` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`fixture_id`),
  KEY `gameweek_id` (`gameweek_id`),
  KEY `home_team_id` (`home_team_id`),
  KEY `away_team_id` (`away_team_id`),
  CONSTRAINT `fixtures_ibfk_1` FOREIGN KEY (`gameweek_id`) REFERENCES `gameweeks` (`gameweek_id`) ON DELETE SET NULL,
  CONSTRAINT `fixtures_ibfk_2` FOREIGN KEY (`home_team_id`) REFERENCES `teams` (`team_id`) ON DELETE RESTRICT,
  CONSTRAINT `fixtures_ibfk_3` FOREIGN KEY (`away_team_id`) REFERENCES `teams` (`team_id`) ON DELETE RESTRICT,
  CONSTRAINT `fixtures_chk_1` CHECK ((`home_team_id` <> `away_team_id`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `gameweeks`
--

DROP TABLE IF EXISTS `gameweeks`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `gameweeks` (
  `gameweek_id` tinyint unsigned NOT NULL,
  `name` varchar(20) NOT NULL,
  `deadline` datetime NOT NULL,
  `finished` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`gameweek_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `managers`
--

DROP TABLE IF EXISTS `managers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `managers` (
  `manager_id` int unsigned NOT NULL AUTO_INCREMENT,
  `username` varchar(30) NOT NULL,
  `email` varchar(255) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`manager_id`),
  UNIQUE KEY `username` (`username`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=61 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `player_gameweek_stats`
--

DROP TABLE IF EXISTS `player_gameweek_stats`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `player_gameweek_stats` (
  `player_id` smallint unsigned NOT NULL,
  `fixture_id` smallint unsigned NOT NULL,
  `gameweek_id` tinyint unsigned NOT NULL,
  `minutes` tinyint unsigned NOT NULL DEFAULT '0',
  `goals` tinyint unsigned NOT NULL DEFAULT '0',
  `assists` tinyint unsigned NOT NULL DEFAULT '0',
  `clean_sheet` tinyint(1) NOT NULL DEFAULT '0',
  `bonus` tinyint unsigned NOT NULL DEFAULT '0',
  `xg` decimal(4,2) NOT NULL DEFAULT '0.00',
  `xa` decimal(4,2) NOT NULL DEFAULT '0.00',
  `points` tinyint NOT NULL DEFAULT '0',
  PRIMARY KEY (`player_id`,`fixture_id`),
  KEY `fixture_id` (`fixture_id`),
  KEY `gameweek_id` (`gameweek_id`),
  CONSTRAINT `player_gameweek_stats_ibfk_1` FOREIGN KEY (`player_id`) REFERENCES `players` (`player_id`) ON DELETE RESTRICT,
  CONSTRAINT `player_gameweek_stats_ibfk_2` FOREIGN KEY (`fixture_id`) REFERENCES `fixtures` (`fixture_id`) ON DELETE RESTRICT,
  CONSTRAINT `player_gameweek_stats_ibfk_3` FOREIGN KEY (`gameweek_id`) REFERENCES `gameweeks` (`gameweek_id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `players`
--

DROP TABLE IF EXISTS `players`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `players` (
  `player_id` smallint unsigned NOT NULL,
  `team_id` tinyint unsigned NOT NULL,
  `position_id` tinyint unsigned NOT NULL,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `web_name` varchar(50) NOT NULL,
  `price` decimal(4,1) NOT NULL,
  PRIMARY KEY (`player_id`),
  KEY `team_id` (`team_id`),
  KEY `position_id` (`position_id`),
  CONSTRAINT `players_ibfk_1` FOREIGN KEY (`team_id`) REFERENCES `teams` (`team_id`) ON DELETE RESTRICT,
  CONSTRAINT `players_ibfk_2` FOREIGN KEY (`position_id`) REFERENCES `positions` (`position_id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `positions`
--

DROP TABLE IF EXISTS `positions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `positions` (
  `position_id` tinyint unsigned NOT NULL,
  `short_name` char(3) NOT NULL,
  `name` varchar(20) NOT NULL,
  `squad_limit` tinyint unsigned NOT NULL,
  PRIMARY KEY (`position_id`),
  UNIQUE KEY `short_name` (`short_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `teams`
--

DROP TABLE IF EXISTS `teams`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `teams` (
  `team_id` tinyint unsigned NOT NULL,
  `name` varchar(50) NOT NULL,
  `short_name` char(3) NOT NULL,
  PRIMARY KEY (`team_id`),
  UNIQUE KEY `short_name` (`short_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Temporary view structure for view `v_player_value`
--

DROP TABLE IF EXISTS `v_player_value`;
/*!50001 DROP VIEW IF EXISTS `v_player_value`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_player_value` AS SELECT 
 1 AS `player_id`,
 1 AS `web_name`,
 1 AS `team`,
 1 AS `position`,
 1 AS `price`,
 1 AS `minutes`,
 1 AS `total_points`,
 1 AS `total_xg`,
 1 AS `total_xa`,
 1 AS `points_per_million`*/;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `watchlist`
--

DROP TABLE IF EXISTS `watchlist`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `watchlist` (
  `manager_id` int unsigned NOT NULL,
  `player_id` smallint unsigned NOT NULL,
  `note` varchar(255) DEFAULT NULL,
  `added_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`manager_id`,`player_id`),
  KEY `player_id` (`player_id`),
  CONSTRAINT `watchlist_ibfk_1` FOREIGN KEY (`manager_id`) REFERENCES `managers` (`manager_id`) ON DELETE CASCADE,
  CONSTRAINT `watchlist_ibfk_2` FOREIGN KEY (`player_id`) REFERENCES `players` (`player_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping routines for database 'fpl_analytics'
--

--
-- Final view structure for view `v_player_value`
--

/*!50001 DROP VIEW IF EXISTS `v_player_value`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`fpl_admin`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `v_player_value` AS select `p`.`player_id` AS `player_id`,`p`.`web_name` AS `web_name`,`t`.`short_name` AS `team`,`pos`.`short_name` AS `position`,`p`.`price` AS `price`,coalesce(sum(`s`.`minutes`),0) AS `minutes`,coalesce(sum(`s`.`points`),0) AS `total_points`,coalesce(sum(`s`.`xg`),0) AS `total_xg`,coalesce(sum(`s`.`xa`),0) AS `total_xa`,round((coalesce(sum(`s`.`points`),0) / `p`.`price`),2) AS `points_per_million` from (((`players` `p` join `teams` `t` on((`t`.`team_id` = `p`.`team_id`))) join `positions` `pos` on((`pos`.`position_id` = `p`.`position_id`))) left join `player_gameweek_stats` `s` on((`s`.`player_id` = `p`.`player_id`))) group by `p`.`player_id`,`p`.`web_name`,`t`.`short_name`,`pos`.`short_name`,`p`.`price` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-09 13:25:32
