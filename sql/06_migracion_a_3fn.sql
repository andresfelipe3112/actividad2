-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 06: migracion de la relacion universal al modelo en 3FN
--
--  La migracion se realiza con sentencias INSERT ... SELECT, es decir,
--  la propia base de datos proyecta la relacion universal sobre las tres
--  relaciones resultantes de la descomposicion.
--
--  IMPORTANTE: en esta etapa los valores se trasladan LITERALMENTE, sin
--  corregir el error de digitacion 'Prrimaria completa'. Primero hay que
--  demostrar que la descomposicion es fiel a la fuente (script 07); solo
--  despues se corrige la calidad del dato (script 08).
-- =====================================================================

USE encuesta_socioeconomica;

-- ---------------------------------------------------------------------
--  PASO 0: se vacian las relaciones destino para que el guion pueda
--          reejecutarse sin volver a crear las tablas.
--
--  El orden es obligatorio: primero la tabla que contiene las claves
--  ajenas y despues los catalogos a los que apuntan, porque la regla
--  ON DELETE RESTRICT impide borrar un elemento de catalogo en uso. Se
--  emplea DELETE y no TRUNCATE porque TRUNCATE no esta permitido sobre
--  una tabla referenciada por una clave ajena.
--
--  Se reinician los contadores AUTO_INCREMENT para que las claves
--  sustitutas sean siempre las mismas y el modelo resulte reproducible.
--
--  Estas sentencias van antes de START TRANSACTION porque ALTER TABLE
--  provoca una confirmacion implicita en MySQL.
-- ---------------------------------------------------------------------
DELETE FROM persona;
DELETE FROM nivel_educativo;
DELETE FROM sexo;
ALTER TABLE sexo            AUTO_INCREMENT = 1;
ALTER TABLE nivel_educativo AUTO_INCREMENT = 1;

START TRANSACTION;

-- ---------------------------------------------------------------------
--  PASO 1: proyeccion del catalogo SEXO
--          R0 [sex] -> SEXO (id_sexo, descripcion)
-- ---------------------------------------------------------------------
INSERT INTO sexo (descripcion)
SELECT DISTINCT sex
FROM stg_encuesta
WHERE sex IS NOT NULL
ORDER BY sex;

SELECT 'PASO 1 - catalogo sexo' AS paso, COUNT(*) AS filas_insertadas FROM sexo;

-- ---------------------------------------------------------------------
--  PASO 2: proyeccion del catalogo NIVEL_EDUCATIVO
--          R0 [nivel_edu, anios_esc] -> NIVEL_EDUCATIVO
--
--  El orden y el rango de anios se derivan del propio conjunto de datos
--  mediante funciones de agregacion, no se asignan a mano.
-- ---------------------------------------------------------------------
INSERT INTO nivel_educativo (nombre_nivel, orden, anios_min, anios_max)
SELECT
    nivel_edu,
    DENSE_RANK() OVER (ORDER BY MIN(anios_esc)) AS orden,
    MIN(anios_esc)                              AS anios_min,
    MAX(anios_esc)                              AS anios_max
FROM stg_encuesta
WHERE nivel_edu IS NOT NULL
GROUP BY nivel_edu;

SELECT 'PASO 2 - catalogo nivel_educativo' AS paso, COUNT(*) AS filas_insertadas FROM nivel_educativo;

-- ---------------------------------------------------------------------
--  PASO 3: proyeccion de la tabla de hechos PERSONA
--
--  Los atributos de texto se sustituyen por las claves ajenas obtenidas
--  al reunir la relacion universal con cada catalogo.
-- ---------------------------------------------------------------------
INSERT INTO persona (id_persona, edad, ingreso_mensual, anios_esc, id_sexo, id_nivel)
SELECT
    e.id,
    e.edad,
    e.ingreso_mensual,
    e.anios_esc,
    s.id_sexo,
    n.id_nivel
FROM stg_encuesta       e
JOIN sexo               s ON s.descripcion  = e.sex
JOIN nivel_educativo    n ON n.nombre_nivel = e.nivel_edu;

SELECT 'PASO 3 - tabla de hechos persona' AS paso, COUNT(*) AS filas_insertadas FROM persona;

COMMIT;

-- ---------------------------------------------------------------------
--  Control de integridad: ninguna fila de la fuente debe quedar sin
--  migrar. Si el JOIN hubiese descartado alguna fila (por un valor de
--  catalogo no reconocido) la diferencia seria distinta de cero.
-- ---------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM stg_encuesta) AS filas_en_R0,
    (SELECT COUNT(*) FROM persona)      AS filas_en_persona,
    (SELECT COUNT(*) FROM stg_encuesta)
        - (SELECT COUNT(*) FROM persona) AS filas_perdidas,
    IF((SELECT COUNT(*) FROM stg_encuesta) = (SELECT COUNT(*) FROM persona),
       'CORRECTO: se migraron todas las filas',
       'ERROR: hay filas sin migrar') AS veredicto;

-- ---------------------------------------------------------------------
--  Contenido resultante de los catalogos
-- ---------------------------------------------------------------------
SELECT '===== CONTENIDO DEL CATALOGO sexo =====' AS `Resultado`;
SELECT * FROM sexo ORDER BY id_sexo;

SELECT '===== CONTENIDO DEL CATALOGO nivel_educativo =====' AS `Resultado`;
SELECT * FROM nivel_educativo ORDER BY orden;

SELECT '===== MUESTRA DE LA TABLA DE HECHOS persona =====' AS `Resultado`;
SELECT * FROM persona ORDER BY id_persona LIMIT 8;
