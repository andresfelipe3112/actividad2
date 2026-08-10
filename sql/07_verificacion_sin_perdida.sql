-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 07: verificacion de la DESCOMPOSICION SIN PERDIDA y medicion
--             de la reduccion de redundancia
--
--  Una descomposicion es SIN PERDIDA DE INFORMACION cuando la reunion
--  natural de las relaciones resultantes devuelve exactamente la
--  relacion original, sin tuplas de mas ni de menos. Es la propiedad que
--  los autores describen como dependencia funcional de combinacion:
--  R = R1 * R2 * ... * Rn  (Martinez Lopez y Gallegos Ruiz, 2017, p. 81).
-- =====================================================================

USE encuesta_socioeconomica;

-- ---------------------------------------------------------------------
--  Reunion natural de las tres relaciones para reconstruir R0
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_r0_reconstruida AS
SELECT
    p.id_persona                        AS id,
    p.edad                              AS edad,
    n.nombre_nivel                      AS nivel_edu,
    CAST(p.ingreso_mensual AS SIGNED)   AS ingreso_mensual,
    s.descripcion                       AS sex,
    p.anios_esc                         AS anios_esc
FROM persona            p
JOIN sexo               s ON s.id_sexo  = p.id_sexo
JOIN nivel_educativo    n ON n.id_nivel = p.id_nivel;


SELECT '===== PRUEBA 7.1 - CARDINALIDAD DE LA REUNION =====' AS `Prueba`;

SELECT
    (SELECT COUNT(*) FROM stg_encuesta)      AS tuplas_en_R0_original,
    (SELECT COUNT(*) FROM v_r0_reconstruida) AS tuplas_en_R0_reconstruida,
    IF((SELECT COUNT(*) FROM stg_encuesta) = (SELECT COUNT(*) FROM v_r0_reconstruida),
       'IGUALES: la reunion no genera ni pierde tuplas',
       'DIFERENTES: la descomposicion tiene perdida') AS veredicto;


SELECT '===== PRUEBA 7.2 - DIFERENCIA SIMETRICA DE CONJUNTOS =====' AS `Prueba`;

-- Se comparan las dos relaciones atributo por atributo en ambos
-- sentidos. Para que la descomposicion sea sin perdida, ambas
-- diferencias deben ser vacias.
SELECT
    'Tuplas en R0 original que NO estan en la reconstruida' AS direccion_de_la_comparacion,
    COUNT(*)                                               AS diferencias
FROM (
    SELECT id, edad, nivel_edu, ingreso_mensual, sex, anios_esc FROM stg_encuesta
    EXCEPT
    SELECT id, edad, nivel_edu, ingreso_mensual, sex, anios_esc FROM v_r0_reconstruida
) AS d
UNION ALL
SELECT
    'Tuplas en la reconstruida que NO estan en R0 original',
    COUNT(*)
FROM (
    SELECT id, edad, nivel_edu, ingreso_mensual, sex, anios_esc FROM v_r0_reconstruida
    EXCEPT
    SELECT id, edad, nivel_edu, ingreso_mensual, sex, anios_esc FROM stg_encuesta
) AS d;


SELECT '===== PRUEBA 7.3 - COMPARACION ATRIBUTO POR ATRIBUTO =====' AS `Prueba`;

-- Verificacion independiente, sin EXCEPT: se reunen ambas relaciones por
-- la clave primaria y se cuentan las discrepancias en cada atributo.
SELECT
    COUNT(*)                                                              AS filas_comparadas,
    SUM(o.edad            <> r.edad)                                      AS discrepancias_edad,
    SUM(o.nivel_edu       <> r.nivel_edu)                                 AS discrepancias_nivel_edu,
    SUM(o.ingreso_mensual <> r.ingreso_mensual)                           AS discrepancias_ingreso,
    SUM(o.sex             <> r.sex)                                       AS discrepancias_sex,
    SUM(o.anios_esc       <> r.anios_esc)                                 AS discrepancias_anios_esc
FROM stg_encuesta       o
JOIN v_r0_reconstruida  r ON r.id = o.id;


SELECT '===== PRUEBA 7.4 - SUMA DE CONTROL (CHECKSUM) DE AMBAS RELACIONES =====' AS `Prueba`;

-- Huella criptografica del contenido completo de cada relacion, ordenado
-- por clave primaria. Si las dos huellas coinciden, el contenido es
-- identico bit a bit.
SELECT 'R0 original' AS relacion,
       MD5(GROUP_CONCAT(CONCAT_WS('|', id, edad, nivel_edu, ingreso_mensual, sex, anios_esc)
                        ORDER BY id SEPARATOR ';')) AS huella_md5
FROM (SELECT * FROM stg_encuesta ORDER BY id) t
UNION ALL
SELECT 'R0 reconstruida',
       MD5(GROUP_CONCAT(CONCAT_WS('|', id, edad, nivel_edu, ingreso_mensual, sex, anios_esc)
                        ORDER BY id SEPARATOR ';'))
FROM (SELECT * FROM v_r0_reconstruida ORDER BY id) t;


SELECT '===== PRUEBA 7.5 - REDUCCION DE REDUNDANCIA CONSEGUIDA =====' AS `Prueba`;

-- Se compara el espacio logico que ocupan los atributos categoricos
-- antes y despues de la normalizacion.
--   ANTES  : el texto completo repetido en cada una de las 10.280 filas.
--   DESPUES: 1 byte de clave ajena por fila mas el texto en el catalogo.
SELECT
    (SELECT SUM(CHAR_LENGTH(nivel_edu) + CHAR_LENGTH(sex)) FROM stg_encuesta)
        AS bytes_antes_diseno_plano,
    (SELECT COUNT(*) * 2 FROM persona)
      + (SELECT SUM(CHAR_LENGTH(nombre_nivel)) FROM nivel_educativo)
      + (SELECT SUM(CHAR_LENGTH(descripcion))  FROM sexo)
        AS bytes_despues_3fn,
    ROUND(100.0 * (1 -
        ( (SELECT COUNT(*) * 2 FROM persona)
          + (SELECT SUM(CHAR_LENGTH(nombre_nivel)) FROM nivel_educativo)
          + (SELECT SUM(CHAR_LENGTH(descripcion))  FROM sexo) )
        / (SELECT SUM(CHAR_LENGTH(nivel_edu) + CHAR_LENGTH(sex)) FROM stg_encuesta)
    ), 2) AS reduccion_porcentual;


SELECT '===== PRUEBA 7.6 - TAMANO FISICO DE LAS TABLAS EN EL DBMS =====' AS `Prueba`;

SELECT
    TABLE_NAME                                    AS tabla,
    TABLE_ROWS                                    AS filas_estimadas,
    ROUND(DATA_LENGTH  / 1024)                    AS datos_kb,
    ROUND(INDEX_LENGTH / 1024)                    AS indices_kb,
    ROUND((DATA_LENGTH + INDEX_LENGTH) / 1024)    AS total_kb
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'encuesta_socioeconomica'
  AND TABLE_TYPE   = 'BASE TABLE'
ORDER BY (DATA_LENGTH + INDEX_LENGTH) DESC;
