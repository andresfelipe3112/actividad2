-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 10: pruebas negativas de integridad
--
--  Cada una de estas cuatro sentencias DEBE FALLAR. El error devuelto por
--  el DBMS es, precisamente, la evidencia de que las restricciones
--  declaradas en el modelo estan protegiendo la base de datos.
--
--  Se ejecuta con la opcion --force del cliente mysql para que el script
--  continue despues de cada error esperado.
-- =====================================================================

USE encuesta_socioeconomica;

SELECT '--- PRUEBA 1: clave ajena inexistente (id_nivel = 99) ---' AS prueba_esperada_fallo;
INSERT INTO persona (id_persona, edad, ingreso_mensual, anios_esc, id_sexo, id_nivel)
VALUES (999001, 30, 5000, 10, 1, 99);

SELECT '--- PRUEBA 2: violacion de dominio (edad = 200) ---' AS prueba_esperada_fallo;
INSERT INTO persona (id_persona, edad, ingreso_mensual, anios_esc, id_sexo, id_nivel)
VALUES (999002, 200, 5000, 10, 1, 1);

SELECT '--- PRUEBA 3: violacion de la clave primaria (id_persona duplicado) ---' AS prueba_esperada_fallo;
INSERT INTO persona (id_persona, edad, ingreso_mensual, anios_esc, id_sexo, id_nivel)
VALUES (1, 30, 5000, 10, 1, 1);

SELECT '--- PRUEBA 4: borrado de un elemento de catalogo en uso (ON DELETE RESTRICT) ---' AS prueba_esperada_fallo;
DELETE FROM nivel_educativo WHERE id_nivel = 1;

SELECT '--- PRUEBA 5: violacion de clave alternativa (nombre_nivel duplicado) ---' AS prueba_esperada_fallo;
INSERT INTO nivel_educativo (nombre_nivel, orden, anios_min, anios_max)
VALUES ('Secundaria completa', 9, 9, 13);

SELECT '===== ESTADO FINAL: NINGUNA DE LAS OPERACIONES INVALIDAS SE APLICO =====' AS resultado;
SELECT
    (SELECT COUNT(*) FROM persona)         AS filas_en_persona,
    (SELECT COUNT(*) FROM nivel_educativo) AS filas_en_nivel_educativo,
    (SELECT COUNT(*) FROM sexo)            AS filas_en_sexo,
    'Se esperan 10280, 4 y 2 respectivamente' AS criterio;
