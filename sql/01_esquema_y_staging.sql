-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 01: creacion del esquema y de la RELACION UNIVERSAL (staging)
--
--  Autor  : Andres Felipe Pinilla Meneses
--  Fuente : Data_set_TEC_UMD/data.xlsx  (10.280 registros, 6 atributos)
--  DBMS   : MySQL 8.0
--
--  El enfoque de diseno empleado es el ENFOQUE DE ANALISIS descrito por
--  Martinez Lopez y Gallegos Ruiz (2017, seccion 5.1.2): se parte de una
--  unica relacion con multiples y heterogeneos campos -la relacion
--  universal R0- y sobre ella se aplican progresivamente las reglas de
--  normalizacion hasta alcanzar la 3FN.
-- =====================================================================

DROP DATABASE IF EXISTS encuesta_socioeconomica;
CREATE DATABASE encuesta_socioeconomica
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE encuesta_socioeconomica;

-- ---------------------------------------------------------------------
--  RELACION UNIVERSAL R0
--
--  R0 = STG_ENCUESTA (id, edad, nivel_edu, ingreso_mensual, sex, anios_esc)
--
--  Reproduce la hoja de calculo TAL CUAL, sin ninguna transformacion.
--  Es el punto de partida del proceso de normalizacion y sirve, ademas,
--  como testigo para demostrar mas adelante que la descomposicion
--  realizada es una DESCOMPOSICION SIN PERDIDA DE INFORMACION.
--
--  Deliberadamente NO se declaran aqui restricciones de dominio ni
--  claves ajenas: se busca capturar el defecto de diseno original para
--  poder medirlo y corregirlo.
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS stg_encuesta;
CREATE TABLE stg_encuesta (
    id               INT          NOT NULL,
    edad             INT          NULL,
    nivel_edu        VARCHAR(60)  NULL,
    ingreso_mensual  INT          NULL,
    sex              VARCHAR(20)  NULL,
    anios_esc        INT          NULL,
    PRIMARY KEY (id)
) ENGINE = InnoDB
  COMMENT = 'Relacion universal R0: copia literal de data.xlsx (diseno NO normalizado)';

SELECT 'Esquema encuesta_socioeconomica y tabla stg_encuesta creados.' AS resultado;
