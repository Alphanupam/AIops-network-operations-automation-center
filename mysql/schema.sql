-- MySQL dump 10.13  Distrib 8.4.13, for Linux (x86_64)
--
-- Host: localhost    Database: aiops_db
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
-- Table structure for table `device_connections`
--

DROP TABLE IF EXISTS `device_connections`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `device_connections` (
  `connection_id` int unsigned NOT NULL AUTO_INCREMENT,
  `source_device_id` int unsigned NOT NULL,
  `target_device_id` int unsigned NOT NULL,
  `connection_type` enum('PRIMARY_UPLINK','SECONDARY_UPLINK','INTERCONNECT','DOWNLINK') NOT NULL,
  `description` text,
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`connection_id`),
  UNIQUE KEY `unique_connection` (`source_device_id`,`target_device_id`,`connection_type`),
  KEY `target_device_id` (`target_device_id`),
  CONSTRAINT `device_connections_ibfk_1` FOREIGN KEY (`source_device_id`) REFERENCES `devices` (`device_id`),
  CONSTRAINT `device_connections_ibfk_2` FOREIGN KEY (`target_device_id`) REFERENCES `devices` (`device_id`),
  CONSTRAINT `device_connections_chk_1` CHECK ((`source_device_id` <> `target_device_id`))
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `device_status_history`
--

DROP TABLE IF EXISTS `device_status_history`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `device_status_history` (
  `history_id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `device_id` int unsigned NOT NULL,
  `incident_id` varchar(100) DEFAULT NULL,
  `previous_status` enum('UP','DOWN','DEGRADED','UNREACHABLE','UNKNOWN') DEFAULT NULL,
  `new_status` enum('UP','DOWN','DEGRADED','UNREACHABLE','UNKNOWN') NOT NULL,
  `change_reason` text,
  `source` varchar(50) DEFAULT 'Zabbix',
  `event_time` datetime(3) NOT NULL,
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`history_id`),
  KEY `incident_id` (`incident_id`),
  KEY `idx_history_device` (`device_id`),
  KEY `idx_history_time` (`event_time`),
  CONSTRAINT `device_status_history_ibfk_1` FOREIGN KEY (`device_id`) REFERENCES `devices` (`device_id`),
  CONSTRAINT `device_status_history_ibfk_2` FOREIGN KEY (`incident_id`) REFERENCES `incidents` (`incident_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `devices`
--

DROP TABLE IF EXISTS `devices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `devices` (
  `device_id` int unsigned NOT NULL AUTO_INCREMENT,
  `device_name` varchar(100) NOT NULL,
  `container_name` varchar(100) NOT NULL,
  `device_type` enum('SWITCH','ROUTER','SERVER') NOT NULL,
  `device_category` varchar(100) NOT NULL,
  `project_id` int unsigned NOT NULL,
  `ip_address` varchar(255) DEFAULT NULL,
  `monitoring_address` varchar(255) NOT NULL,
  `monitoring_protocol` varchar(30) DEFAULT NULL,
  `monitoring_port` int unsigned DEFAULT NULL,
  `criticality` enum('CRITICAL','HIGH','MEDIUM','LOW') DEFAULT 'HIGH',
  `observed_status` enum('UP','DOWN','DEGRADED','UNKNOWN') NOT NULL DEFAULT 'UNKNOWN',
  `current_status` enum('UP','DOWN','DEGRADED','UNREACHABLE','UNKNOWN') DEFAULT 'UNKNOWN',
  `support_group` varchar(100) DEFAULT NULL,
  `location` varchar(150) DEFAULT NULL,
  `description` text,
  `last_status_change` datetime(3) DEFAULT NULL,
  `last_checked_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`device_id`),
  UNIQUE KEY `device_name` (`device_name`),
  UNIQUE KEY `container_name` (`container_name`),
  KEY `idx_device_status` (`current_status`),
  KEY `idx_device_project` (`project_id`),
  CONSTRAINT `devices_ibfk_1` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `incident_events`
--

DROP TABLE IF EXISTS `incident_events`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `incident_events` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `event_id` varchar(100) NOT NULL,
  `incident_id` varchar(100) DEFAULT NULL,
  `problem_event_id` varchar(100) DEFAULT NULL,
  `device_name` varchar(100) NOT NULL,
  `project_name` varchar(150) NOT NULL,
  `alert_type` varchar(100) NOT NULL,
  `severity` varchar(30) NOT NULL,
  `priority` enum('P1','P2','P3','P4') NOT NULL,
  `device_status` enum('DOWN','UP','DEGRADED') NOT NULL,
  `is_recovery` tinyint(1) NOT NULL DEFAULT '0',
  `source` varchar(50) NOT NULL,
  `event_time` datetime(3) NOT NULL,
  `detected_at` datetime(3) NOT NULL,
  `raw_payload` json NOT NULL,
  `processing_status` enum('RECEIVED','PROCESSED','DUPLICATE','UNMATCHED','FAILED') NOT NULL DEFAULT 'RECEIVED',
  `delivery_count` int unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_source_event` (`source`,`event_id`),
  KEY `idx_event_time` (`event_time`),
  KEY `idx_problem_event` (`source`,`problem_event_id`),
  KEY `idx_device` (`device_name`),
  KEY `fk_event_incident` (`incident_id`),
  CONSTRAINT `fk_event_incident` FOREIGN KEY (`incident_id`) REFERENCES `incidents` (`incident_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=53 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `incident_impacts`
--

DROP TABLE IF EXISTS `incident_impacts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `incident_impacts` (
  `impact_id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `incident_id` varchar(100) NOT NULL,
  `affected_device_id` int unsigned DEFAULT NULL,
  `affected_project_id` int unsigned NOT NULL,
  `affected_service` varchar(150) DEFAULT NULL,
  `impact_type` enum('DIRECT_OUTAGE','UPSTREAM_FAILURE','CONNECTIVITY_LOSS','REDUNDANCY_LOSS','SERVICE_DEGRADATION') NOT NULL,
  `impact_severity` enum('CRITICAL','HIGH','MEDIUM','LOW') NOT NULL,
  `impact_status` enum('ACTIVE','RESOLVED') DEFAULT 'ACTIVE',
  `description` text,
  `impacted_at` datetime(3) NOT NULL,
  `recovered_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`impact_id`),
  UNIQUE KEY `uq_incident_impact` (`incident_id`,`affected_project_id`,(coalesce(`affected_device_id`,0)),(coalesce(`affected_service`,_utf8mb4'')),`impact_type`),
  KEY `affected_device_id` (`affected_device_id`),
  KEY `affected_project_id` (`affected_project_id`),
  KEY `idx_impact_incident` (`incident_id`),
  KEY `idx_impact_status` (`impact_status`),
  CONSTRAINT `incident_impacts_ibfk_1` FOREIGN KEY (`incident_id`) REFERENCES `incidents` (`incident_id`),
  CONSTRAINT `incident_impacts_ibfk_2` FOREIGN KEY (`affected_device_id`) REFERENCES `devices` (`device_id`),
  CONSTRAINT `incident_impacts_ibfk_3` FOREIGN KEY (`affected_project_id`) REFERENCES `projects` (`project_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `incidents`
--

DROP TABLE IF EXISTS `incidents`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `incidents` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `incident_id` varchar(100) NOT NULL,
  `problem_event_id` varchar(100) NOT NULL,
  `device_name` varchar(100) NOT NULL,
  `device_type` varchar(50) NOT NULL,
  `device_category` varchar(100) NOT NULL,
  `project_name` varchar(150) NOT NULL,
  `ip_address` varchar(255) DEFAULT NULL,
  `alert_type` varchar(100) NOT NULL,
  `severity` varchar(30) NOT NULL,
  `priority` enum('P1','P2','P3','P4') NOT NULL,
  `device_status` enum('DOWN','UP','DEGRADED') NOT NULL,
  `incident_status` enum('OPEN','ACKNOWLEDGED','IN_PROGRESS','RESOLVED','CLOSED') NOT NULL DEFAULT 'OPEN',
  `description` text,
  `source` varchar(50) NOT NULL,
  `opened_at` datetime(3) NOT NULL,
  `detected_at` datetime(3) NOT NULL,
  `resolved_at` datetime(3) DEFAULT NULL,
  `duration_seconds` bigint unsigned DEFAULT NULL,
  `duplicate_count` int unsigned NOT NULL DEFAULT '0',
  `glpi_ticket_id` bigint unsigned DEFAULT NULL,
  `ai_diagnosis` json DEFAULT NULL,
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `incident_id` (`incident_id`),
  UNIQUE KEY `uq_problem` (`source`,`problem_event_id`),
  KEY `idx_device` (`device_name`),
  KEY `idx_project` (`project_name`),
  KEY `idx_status` (`incident_status`),
  KEY `idx_priority` (`priority`),
  KEY `idx_opened_at` (`opened_at`)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `projects`
--

DROP TABLE IF EXISTS `projects`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `projects` (
  `project_id` int unsigned NOT NULL AUTO_INCREMENT,
  `project_name` varchar(150) NOT NULL,
  `project_code` varchar(30) NOT NULL,
  `description` text,
  `status` enum('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
  `created_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`project_id`),
  UNIQUE KEY `project_name` (`project_name`),
  UNIQUE KEY `project_code` (`project_code`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-01  0:40:32