-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 03: verificacion de la PRIMERA y la SEGUNDA forma normal
--             sobre la relacion universal R0 = stg_encuesta
-- =====================================================================

USE encuesta_socioeconomica;

-- =====================================================================
--  PRIMERA FORMA NORMAL (1FN)
--
--  "Una relacion esta en 1FN si sus atributos no tienen dominios que, a
--   su vez, sean conjuntos. O, dicho de otra manera, para que una
--   relacion este en 1FN todos sus atributos deben tener un solo valor
--   (ser atomicos)."   (Martinez Lopez y Gallegos Ruiz, 2017, p. 82)
--
--  Se verifican tres condiciones: atomicidad, ausencia de grupos
--  repetitivos y existencia de una clave primaria valida.
-- =====================================================================

SELECT '===== PRUEBA 1FN.1 - ATOMICIDAD DE LOS ATRIBUTOS DE TEXTO =====' AS `Prueba`;

-- Un atributo NO seria atomico si almacenara varios valores en una misma
-- celda; en la practica eso se detecta buscando separadores de lista.
SELECT
    'nivel_edu' AS atributo,
    COUNT(*)    AS filas_con_multiples_valores
FROM stg_encuesta
WHERE nivel_edu REGEXP '[,;|/]'
UNION ALL
SELECT
    'sex',
    COUNT(*)
FROM stg_encuesta
WHERE sex REGEXP '[,;|/]';


SELECT '===== PRUEBA 1FN.2 - AUSENCIA DE GRUPOS REPETITIVOS =====' AS `Prueba`;

-- Un grupo repetitivo se manifiesta como atributos numerados que
-- almacenan el mismo hecho (nivel_edu_1, nivel_edu_2, ...).
SELECT
    COLUMN_NAME  AS atributo,
    DATA_TYPE    AS tipo,
    IS_NULLABLE  AS admite_nulos
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND TABLE_NAME   = 'stg_encuesta'
ORDER BY ORDINAL_POSITION;


SELECT '===== PRUEBA 1FN.3 - VALIDEZ DE LA CLAVE PRIMARIA id =====' AS `Prueba`;

SELECT
    COUNT(*)                                        AS total_filas,
    COUNT(DISTINCT id)                              AS ids_distintos,
    COUNT(*) - COUNT(DISTINCT id)                   AS ids_duplicados,
    SUM(CASE WHEN id IS NULL THEN 1 ELSE 0 END)     AS ids_nulos,
    CASE WHEN COUNT(*) = COUNT(DISTINCT id)
          AND SUM(CASE WHEN id IS NULL THEN 1 ELSE 0 END) = 0
         THEN 'CUMPLE: id es clave primaria valida'
         ELSE 'NO CUMPLE'
    END                                             AS veredicto
FROM stg_encuesta;


SELECT '===== PRUEBA 1FN.4 - INTEGRIDAD DE ENTIDAD: NULOS POR ATRIBUTO =====' AS `Prueba`;

SELECT
    SUM(edad            IS NULL) AS nulos_edad,
    SUM(nivel_edu       IS NULL) AS nulos_nivel_edu,
    SUM(ingreso_mensual IS NULL) AS nulos_ingreso,
    SUM(sex             IS NULL) AS nulos_sex,
    SUM(anios_esc       IS NULL) AS nulos_anios_esc
FROM stg_encuesta;

SELECT 'CONCLUSION 1FN: R0 SI ESTA EN PRIMERA FORMA NORMAL.' AS `Conclusion`;


-- =====================================================================
--  SEGUNDA FORMA NORMAL (2FN)
--
--  "Una relacion esta en 2FN si esta en 1FN y, ademas, cada atributo que
--   no sea clave depende de forma funcional completa a su clave
--   primaria."   (Martinez Lopez y Gallegos Ruiz, 2017, p. 84)
--
--  Una dependencia funcional es COMPLETA (A => B) cuando B depende de A
--  pero no de ningun subconjunto propio de A. Si la clave primaria esta
--  formada por un unico atributo, no admite subconjuntos propios no
--  vacios y, por tanto, toda dependencia respecto a ella es
--  necesariamente completa. Es el mismo razonamiento que los autores
--  aplican a la relacion Pedidos en su Ejemplo 3.8 (p. 84).
-- =====================================================================

SELECT '===== PRUEBA 2FN.1 - CARDINALIDAD DE LA CLAVE PRIMARIA =====' AS `Prueba`;

SELECT
    s.INDEX_NAME                      AS indice,
    COUNT(*)                          AS atributos_en_la_clave,
    GROUP_CONCAT(s.COLUMN_NAME
                 ORDER BY s.SEQ_IN_INDEX) AS composicion,
    CASE WHEN COUNT(*) = 1
         THEN 'Clave SIMPLE: toda DF respecto a ella es COMPLETA => 2FN garantizada'
         ELSE 'Clave COMPUESTA: hay que probar cada DF parcial'
    END                               AS implicacion
FROM information_schema.STATISTICS s
WHERE s.TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND s.TABLE_NAME   = 'stg_encuesta'
  AND s.INDEX_NAME   = 'PRIMARY'
GROUP BY s.INDEX_NAME;


SELECT '===== PRUEBA 2FN.2 - id DETERMINA UN UNICO VALOR DE CADA ATRIBUTO =====' AS `Prueba`;

-- Si para algun id existiera mas de un valor de un atributo, la
-- dependencia funcional id -> atributo no se cumpliria.
SELECT
    'id -> edad'            AS dependencia_funcional,
    COUNT(*)                AS ids_que_la_incumplen
FROM (SELECT id FROM stg_encuesta GROUP BY id HAVING COUNT(DISTINCT edad) > 1) t
UNION ALL
SELECT 'id -> nivel_edu',       COUNT(*)
FROM (SELECT id FROM stg_encuesta GROUP BY id HAVING COUNT(DISTINCT nivel_edu) > 1) t
UNION ALL
SELECT 'id -> ingreso_mensual', COUNT(*)
FROM (SELECT id FROM stg_encuesta GROUP BY id HAVING COUNT(DISTINCT ingreso_mensual) > 1) t
UNION ALL
SELECT 'id -> sex',             COUNT(*)
FROM (SELECT id FROM stg_encuesta GROUP BY id HAVING COUNT(DISTINCT sex) > 1) t
UNION ALL
SELECT 'id -> anios_esc',       COUNT(*)
FROM (SELECT id FROM stg_encuesta GROUP BY id HAVING COUNT(DISTINCT anios_esc) > 1) t;

SELECT 'CONCLUSION 2FN: R0 SI ESTA EN SEGUNDA FORMA NORMAL.' AS `Conclusion`;
