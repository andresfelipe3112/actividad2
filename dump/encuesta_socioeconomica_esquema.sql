-- MySQL dump 10.13  Distrib 8.0.46, for Linux (aarch64)
--
-- Host: localhost    Database: encuesta_socioeconomica
-- ------------------------------------------------------
-- Server version	8.0.46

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
-- Current Database: `encuesta_socioeconomica`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `encuesta_socioeconomica` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `encuesta_socioeconomica`;

--
-- Table structure for table `nivel_educativo`
--

DROP TABLE IF EXISTS `nivel_educativo`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `nivel_educativo` (
  `id_nivel` tinyint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Clave primaria sustituta del catalogo de niveles educativos',
  `nombre_nivel` varchar(60) NOT NULL COMMENT 'Denominacion oficial del nivel educativo alcanzado',
  `orden` tinyint unsigned NOT NULL COMMENT 'Posicion del nivel en la progresion educativa (1 = mas bajo)',
  `anios_min` tinyint unsigned NOT NULL COMMENT 'Anios de escolaridad minimos observados en el nivel',
  `anios_max` tinyint unsigned NOT NULL COMMENT 'Anios de escolaridad maximos observados en el nivel',
  PRIMARY KEY (`id_nivel`),
  UNIQUE KEY `uq_nivel_nombre` (`nombre_nivel`),
  UNIQUE KEY `uq_nivel_orden` (`orden`),
  CONSTRAINT `chk_nivel_anios_max` CHECK ((`anios_max` <= 30)),
  CONSTRAINT `chk_nivel_rango` CHECK ((`anios_min` <= `anios_max`))
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catalogo de niveles educativos. Claves alternativas: nombre_nivel, orden';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `persona`
--

DROP TABLE IF EXISTS `persona`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `persona` (
  `id_persona` int unsigned NOT NULL COMMENT 'Identificador de la persona encuestada; corresponde al campo id de data.xlsx',
  `edad` tinyint unsigned NOT NULL COMMENT 'Edad en anios cumplidos al momento de la encuesta',
  `ingreso_mensual` decimal(10,2) NOT NULL COMMENT 'Ingreso mensual declarado. Se usa DECIMAL y no FLOAT por ser un valor monetario que exige precision exacta',
  `anios_esc` tinyint unsigned NOT NULL COMMENT 'Anios de escolaridad acumulados por la persona',
  `id_sexo` tinyint unsigned NOT NULL COMMENT 'Clave ajena hacia el catalogo sexo',
  `id_nivel` tinyint unsigned NOT NULL COMMENT 'Clave ajena hacia el catalogo nivel_educativo',
  PRIMARY KEY (`id_persona`),
  KEY `fk_persona_sexo` (`id_sexo`),
  KEY `fk_persona_nivel` (`id_nivel`),
  KEY `ix_persona_ingreso` (`ingreso_mensual`),
  KEY `ix_persona_edad` (`edad`),
  CONSTRAINT `fk_persona_nivel` FOREIGN KEY (`id_nivel`) REFERENCES `nivel_educativo` (`id_nivel`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_persona_sexo` FOREIGN KEY (`id_sexo`) REFERENCES `sexo` (`id_sexo`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `chk_persona_anios` CHECK ((`anios_esc` between 0 and 30)),
  CONSTRAINT `chk_persona_edad` CHECK ((`edad` between 0 and 120)),
  CONSTRAINT `chk_persona_ingreso` CHECK ((`ingreso_mensual` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Tabla de hechos: una fila por persona encuestada (10.280 registros)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `sexo`
--

DROP TABLE IF EXISTS `sexo`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sexo` (
  `id_sexo` tinyint unsigned NOT NULL AUTO_INCREMENT COMMENT 'Clave primaria sustituta del catalogo de sexo',
  `descripcion` varchar(20) NOT NULL COMMENT 'Denominacion del sexo declarado por la persona encuestada',
  PRIMARY KEY (`id_sexo`),
  UNIQUE KEY `uq_sexo_descrip` (`descripcion`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catalogo de sexo. Clave alternativa: descripcion';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `stg_encuesta`
--

DROP TABLE IF EXISTS `stg_encuesta`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `stg_encuesta` (
  `id` int NOT NULL,
  `edad` int DEFAULT NULL,
  `nivel_edu` varchar(60) DEFAULT NULL,
  `ingreso_mensual` int DEFAULT NULL,
  `sex` varchar(20) DEFAULT NULL,
  `anios_esc` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Relacion universal R0: copia literal de data.xlsx (diseno NO normalizado)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Temporary view structure for view `v_catalogo_niveles`
--

DROP TABLE IF EXISTS `v_catalogo_niveles`;
/*!50001 DROP VIEW IF EXISTS `v_catalogo_niveles`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_catalogo_niveles` AS SELECT 
 1 AS `nivel_edu`,
 1 AS `anios_min_nivel`,
 1 AS `anios_max_nivel`,
 1 AS `orden_nivel`,
 1 AS `personas`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_r0_ampliada`
--

DROP TABLE IF EXISTS `v_r0_ampliada`;
/*!50001 DROP VIEW IF EXISTS `v_r0_ampliada`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_r0_ampliada` AS SELECT 
 1 AS `id`,
 1 AS `edad`,
 1 AS `nivel_edu`,
 1 AS `orden_nivel`,
 1 AS `anios_min_nivel`,
 1 AS `anios_max_nivel`,
 1 AS `ingreso_mensual`,
 1 AS `sex`,
 1 AS `anios_esc`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_r0_reconstruida`
--

DROP TABLE IF EXISTS `v_r0_reconstruida`;
/*!50001 DROP VIEW IF EXISTS `v_r0_reconstruida`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_r0_reconstruida` AS SELECT 
 1 AS `id`,
 1 AS `edad`,
 1 AS `nivel_edu`,
 1 AS `ingreso_mensual`,
 1 AS `sex`,
 1 AS `anios_esc`*/;
SET character_set_client = @saved_cs_client;

--
-- Current Database: `encuesta_socioeconomica`
--

USE `encuesta_socioeconomica`;

--
-- Final view structure for view `v_catalogo_niveles`
--

/*!50001 DROP VIEW IF EXISTS `v_catalogo_niveles`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `v_catalogo_niveles` AS select `stg_encuesta`.`nivel_edu` AS `nivel_edu`,min(`stg_encuesta`.`anios_esc`) AS `anios_min_nivel`,max(`stg_encuesta`.`anios_esc`) AS `anios_max_nivel`,dense_rank() OVER (ORDER BY min(`stg_encuesta`.`anios_esc`) )  AS `orden_nivel`,count(0) AS `personas` from `stg_encuesta` group by `stg_encuesta`.`nivel_edu` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_r0_ampliada`
--

/*!50001 DROP VIEW IF EXISTS `v_r0_ampliada`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `v_r0_ampliada` AS select `e`.`id` AS `id`,`e`.`edad` AS `edad`,`e`.`nivel_edu` AS `nivel_edu`,`c`.`orden_nivel` AS `orden_nivel`,`c`.`anios_min_nivel` AS `anios_min_nivel`,`c`.`anios_max_nivel` AS `anios_max_nivel`,`e`.`ingreso_mensual` AS `ingreso_mensual`,`e`.`sex` AS `sex`,`e`.`anios_esc` AS `anios_esc` from (`stg_encuesta` `e` join `v_catalogo_niveles` `c` on((`c`.`nivel_edu` = `e`.`nivel_edu`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_r0_reconstruida`
--

/*!50001 DROP VIEW IF EXISTS `v_r0_reconstruida`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `v_r0_reconstruida` AS select `p`.`id_persona` AS `id`,`p`.`edad` AS `edad`,`n`.`nombre_nivel` AS `nivel_edu`,cast(`p`.`ingreso_mensual` as signed) AS `ingreso_mensual`,`s`.`descripcion` AS `sex`,`p`.`anios_esc` AS `anios_esc` from ((`persona` `p` join `sexo` `s` on((`s`.`id_sexo` = `p`.`id_sexo`))) join `nivel_educativo` `n` on((`n`.`id_nivel` = `p`.`id_nivel`))) */;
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

-- Dump completed on 2026-08-10  1:10:54
