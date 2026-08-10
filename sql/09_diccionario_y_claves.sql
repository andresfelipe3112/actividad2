-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 09: diccionario de datos y catalogo de claves primarias y ajenas
--
--  "La mayor parte de los DBMS del mercado poseen una base de datos del
--   sistema, que contiene metadatos [...]. Esto se denomina diccionario
--   de datos."   (Martinez Lopez y Gallegos Ruiz, 2017, seccion 5.4)
--
--  En MySQL ese diccionario es el esquema information_schema. Las
--  consultas siguientes lo interrogan para documentar el diseno con los
--  metadatos que el propio DBMS mantiene, en lugar de transcribirlos a
--  mano.
-- =====================================================================

USE encuesta_socioeconomica;

SELECT '===== DICCIONARIO DE DATOS DEL MODELO EN 3FN =====' AS `Seccion`;

SELECT
    c.TABLE_NAME                                   AS tabla,
    c.ORDINAL_POSITION                             AS pos,
    c.COLUMN_NAME                                  AS atributo,
    c.COLUMN_TYPE                                  AS tipo_y_longitud,
    IF(c.IS_NULLABLE = 'NO', 'NO', 'SI')           AS obligatorio,
    COALESCE(NULLIF(c.COLUMN_KEY, ''), '-')        AS clave,
    COALESCE(NULLIF(c.EXTRA, ''), '-')             AS extra
FROM information_schema.COLUMNS c
WHERE c.TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND c.TABLE_NAME IN ('sexo', 'nivel_educativo', 'persona')
ORDER BY FIELD(c.TABLE_NAME, 'sexo', 'nivel_educativo', 'persona'),
         c.ORDINAL_POSITION;


SELECT '===== DESCRIPCION SEMANTICA DE CADA ATRIBUTO =====' AS `Seccion`;

SELECT
    c.TABLE_NAME     AS tabla,
    c.COLUMN_NAME    AS atributo,
    c.COLUMN_COMMENT AS descripcion
FROM information_schema.COLUMNS c
WHERE c.TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND c.TABLE_NAME IN ('sexo', 'nivel_educativo', 'persona')
  AND c.COLUMN_COMMENT <> ''
ORDER BY FIELD(c.TABLE_NAME, 'sexo', 'nivel_educativo', 'persona'),
         c.ORDINAL_POSITION;


SELECT '===== CLAVES PRIMARIAS =====' AS `Seccion`;

SELECT
    k.TABLE_NAME                                        AS tabla,
    k.CONSTRAINT_NAME                                   AS nombre_restriccion,
    GROUP_CONCAT(k.COLUMN_NAME
                 ORDER BY k.ORDINAL_POSITION)           AS atributos
FROM information_schema.KEY_COLUMN_USAGE k
JOIN information_schema.TABLE_CONSTRAINTS t
     ON  t.CONSTRAINT_SCHEMA = k.CONSTRAINT_SCHEMA
     AND t.CONSTRAINT_NAME   = k.CONSTRAINT_NAME
     AND t.TABLE_NAME        = k.TABLE_NAME
WHERE k.TABLE_SCHEMA   = 'encuesta_socioeconomica'
  AND t.CONSTRAINT_TYPE = 'PRIMARY KEY'
  AND k.TABLE_NAME IN ('sexo', 'nivel_educativo', 'persona')
GROUP BY k.TABLE_NAME, k.CONSTRAINT_NAME
ORDER BY FIELD(k.TABLE_NAME, 'sexo', 'nivel_educativo', 'persona');


SELECT '===== CLAVES ALTERNATIVAS (RESTRICCIONES UNIQUE) =====' AS `Seccion`;

SELECT
    k.TABLE_NAME                                        AS tabla,
    k.CONSTRAINT_NAME                                   AS nombre_restriccion,
    GROUP_CONCAT(k.COLUMN_NAME
                 ORDER BY k.ORDINAL_POSITION)           AS atributos
FROM information_schema.KEY_COLUMN_USAGE k
JOIN information_schema.TABLE_CONSTRAINTS t
     ON  t.CONSTRAINT_SCHEMA = k.CONSTRAINT_SCHEMA
     AND t.CONSTRAINT_NAME   = k.CONSTRAINT_NAME
     AND t.TABLE_NAME        = k.TABLE_NAME
WHERE k.TABLE_SCHEMA    = 'encuesta_socioeconomica'
  AND t.CONSTRAINT_TYPE = 'UNIQUE'
GROUP BY k.TABLE_NAME, k.CONSTRAINT_NAME
ORDER BY k.TABLE_NAME;


SELECT '===== CLAVES AJENAS (FORANEAS) Y SUS REGLAS DE INTEGRIDAD =====' AS `Seccion`;

SELECT
    k.CONSTRAINT_NAME                                          AS nombre_restriccion,
    CONCAT(k.TABLE_NAME, '.', k.COLUMN_NAME)                   AS atributo_hijo,
    CONCAT(k.REFERENCED_TABLE_NAME, '.',
           k.REFERENCED_COLUMN_NAME)                           AS atributo_padre,
    r.UPDATE_RULE                                              AS al_actualizar,
    r.DELETE_RULE                                              AS al_borrar
FROM information_schema.KEY_COLUMN_USAGE k
JOIN information_schema.REFERENTIAL_CONSTRAINTS r
     ON  r.CONSTRAINT_SCHEMA = k.CONSTRAINT_SCHEMA
     AND r.CONSTRAINT_NAME   = k.CONSTRAINT_NAME
WHERE k.TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND k.REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY k.CONSTRAINT_NAME;


SELECT '===== RESTRICCIONES DE DOMINIO (CHECK) =====' AS `Seccion`;

SELECT
    cc.CONSTRAINT_NAME  AS nombre_restriccion,
    tc.TABLE_NAME       AS tabla,
    cc.CHECK_CLAUSE     AS condicion
FROM information_schema.CHECK_CONSTRAINTS cc
JOIN information_schema.TABLE_CONSTRAINTS tc
     ON  tc.CONSTRAINT_SCHEMA = cc.CONSTRAINT_SCHEMA
     AND tc.CONSTRAINT_NAME   = cc.CONSTRAINT_NAME
WHERE cc.CONSTRAINT_SCHEMA = 'encuesta_socioeconomica'
ORDER BY tc.TABLE_NAME, cc.CONSTRAINT_NAME;


SELECT '===== PRUEBA EN VIVO DE LAS RESTRICCIONES DE INTEGRIDAD =====' AS `Seccion`;

-- Se intenta insertar una persona con una clave ajena inexistente
-- (id_nivel = 99). El DBMS debe rechazar la operacion: esa es la
-- garantia que aporta declarar las claves ajenas.
SELECT 'Intento de INSERT con id_nivel = 99 (nivel inexistente):' AS prueba;
