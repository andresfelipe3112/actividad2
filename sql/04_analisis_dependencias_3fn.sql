-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 04: analisis de dependencias funcionales y prueba de la 3FN
--
--  "Una relacion esta en 3FN si esta en 2FN y, ademas, no tiene
--   dependencias funcionales transitivas entre la clave primaria y sus
--   atributos que no participen en una clave alternativa."
--                        (Martinez Lopez y Gallegos Ruiz, 2017, p. 85)
--
--  Una dependencia funcional transitiva (A -> C) existe cuando A -> B y
--  B -> C, siendo B un atributo que no es clave (ibid., p. 80).
--  Este script prueba EMPIRICAMENTE, con los 10.280 registros reales,
--  que dependencias existen y cuales no.
--
--  METODO DE PRUEBA
--  ----------------
--  Para comprobar si se cumple la dependencia funcional X -> Y basta
--  agrupar por X y contar los valores distintos de Y. Segun la
--  definicion de Codd, "para cada valor de X existe un valor de Y, y
--  solo uno, asociado con el"; por tanto, si algun grupo presenta mas de
--  un valor de Y, la dependencia NO se cumple.
-- =====================================================================

USE encuesta_socioeconomica;

-- =====================================================================
--  PARTE A - DEPENDENCIAS FUNCIONALES ENTRE ATRIBUTOS NO CLAVE
-- =====================================================================

SELECT '===== PRUEBA A.1 - CANDIDATAS A DEPENDENCIA TRANSITIVA EN R0 =====' AS `Prueba`;

SELECT 'anios_esc -> nivel_edu' AS dependencia_evaluada,
       COUNT(*)                 AS determinantes_con_mas_de_un_valor,
       IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE') AS veredicto
FROM (SELECT anios_esc FROM stg_encuesta
      GROUP BY anios_esc HAVING COUNT(DISTINCT nivel_edu) > 1) t
UNION ALL
SELECT 'nivel_edu -> anios_esc', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT nivel_edu FROM stg_encuesta
      GROUP BY nivel_edu HAVING COUNT(DISTINCT anios_esc) > 1) t
UNION ALL
SELECT 'edad -> anios_esc', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT edad FROM stg_encuesta
      GROUP BY edad HAVING COUNT(DISTINCT anios_esc) > 1) t
UNION ALL
SELECT 'nivel_edu -> ingreso_mensual', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT nivel_edu FROM stg_encuesta
      GROUP BY nivel_edu HAVING COUNT(DISTINCT ingreso_mensual) > 1) t
UNION ALL
SELECT 'sex -> ingreso_mensual', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT sex FROM stg_encuesta
      GROUP BY sex HAVING COUNT(DISTINCT ingreso_mensual) > 1) t;


SELECT '===== PRUEBA A.2 - EVIDENCIA: POR QUE anios_esc NO DETERMINA nivel_edu =====' AS `Prueba`;

-- Los rangos de anios_esc de los distintos niveles se SOLAPAN, de modo
-- que un mismo numero de anios de escolaridad corresponde a niveles
-- educativos diferentes.
SELECT
    anios_esc,
    COUNT(DISTINCT nivel_edu)                       AS niveles_distintos,
    GROUP_CONCAT(DISTINCT nivel_edu ORDER BY nivel_edu SEPARATOR ' | ') AS niveles_en_conflicto,
    COUNT(*)                                        AS filas_afectadas
FROM stg_encuesta
GROUP BY anios_esc
HAVING COUNT(DISTINCT nivel_edu) > 1
ORDER BY anios_esc;

SELECT 'CONCLUSION PARCIAL: entre los atributos TAL COMO APARECEN en R0 no' AS `Conclusion`
UNION ALL SELECT 'hay dependencias transitivas, luego R0 esta tecnicamente en 3FN.'
UNION ALL SELECT 'Sin embargo, R0 NO esta libre de redundancia ni de anomalias,'
UNION ALL SELECT 'como se demuestra en la PARTE B.';


-- =====================================================================
--  PARTE B - ANOMALIAS DEL DISENO EN UNA SOLA TABLA
--
--  Martinez Lopez y Gallegos Ruiz (2017, seccion 5.1.1) advierten que
--  agrupar toda la informacion en una unica tabla provoca problemas al
--  insertar, al modificar y al eliminar datos. A continuacion se
--  cuantifican esos tres problemas sobre este conjunto de datos.
-- =====================================================================

SELECT '===== PRUEBA B.1 - REDUNDANCIA: REPETICION DE VALORES CATEGORICOS =====' AS `Prueba`;

SELECT
    'nivel_edu'                       AS atributo_categorico,
    COUNT(DISTINCT nivel_edu)         AS valores_realmente_distintos,
    COUNT(*)                          AS veces_que_se_almacena,
    ROUND(COUNT(*) / COUNT(DISTINCT nivel_edu))  AS factor_de_repeticion,
    SUM(CHAR_LENGTH(nivel_edu))       AS bytes_ocupados
FROM stg_encuesta
UNION ALL
SELECT 'sex', COUNT(DISTINCT sex), COUNT(*),
       ROUND(COUNT(*) / COUNT(DISTINCT sex)), SUM(CHAR_LENGTH(sex))
FROM stg_encuesta;


SELECT '===== PRUEBA B.2 - ANOMALIA DE MODIFICACION (CASO REAL DEL DATASET) =====' AS `Prueba`;

-- La fuente contiene un error de digitacion: 'Prrimaria completa' con
-- doble 'r'. Esta consulta mide el costo de corregirlo en el diseno
-- plano frente al costo en un diseno normalizado.
SELECT
    nivel_edu                                        AS valor_erroneo_en_la_fuente,
    COUNT(*)                                         AS filas_a_actualizar_sin_normalizar,
    1                                                AS filas_a_actualizar_normalizado,
    CONCAT(COUNT(*), ' a 1')                         AS relacion_de_esfuerzo
FROM stg_encuesta
WHERE nivel_edu = 'Prrimaria completa'
GROUP BY nivel_edu;


SELECT '===== PRUEBA B.3 - ANOMALIA DE INSERCION Y DE ELIMINACION =====' AS `Prueba`;

-- ANOMALIA DE INSERCION: no es posible registrar un nivel educativo que
-- todavia no tenga encuestados, porque la unica forma de que exista un
-- nivel es que aparezca en la fila de una persona.
-- ANOMALIA DE ELIMINACION: si se borran todas las personas de un nivel,
-- el nivel desaparece de la base de datos.
SELECT
    nivel_edu                                                       AS nivel_educativo,
    COUNT(*)                                                        AS unicas_filas_que_lo_sostienen,
    CONCAT('Al borrar estas ', COUNT(*),
           ' filas el nivel desaparece de la BD')                   AS anomalia_de_eliminacion
FROM stg_encuesta
GROUP BY nivel_edu
ORDER BY COUNT(*);


-- =====================================================================
--  PARTE C - LA DEPENDENCIA TRANSITIVA QUE OBLIGA A DESCOMPONER
--
--  El analisis de requisitos muestra que "nivel educativo" no es un
--  simple rotulo de texto: es una ENTIDAD con atributos propios, que se
--  derivan del mismo conjunto de datos:
--      * orden        : posicion del nivel en la progresion educativa
--      * anios_min    : anios de escolaridad minimos observados
--      * anios_max    : anios de escolaridad maximos observados
--
--  Al completar el diseno con esos atributos se obtiene la relacion
--  ampliada R0':
--
--    R0' (id, edad, nivel_edu, orden_nivel, anios_min_nivel,
--         anios_max_nivel, ingreso_mensual, sex, anios_esc)
--
--  y en ella SI aparece la dependencia funcional transitiva, con la
--  misma forma que el Ejemplo 3.10 del libro
--  (Numero_Pedido -> Codigo_Cliente -> {Nombre_Cliente, Telefono_Cliente}).
-- =====================================================================

SELECT '===== PARTE C - CATALOGO DE NIVELES DERIVADO DEL PROPIO DATASET =====' AS `Prueba`;

CREATE OR REPLACE VIEW v_catalogo_niveles AS
SELECT
    nivel_edu,
    MIN(anios_esc)                                  AS anios_min_nivel,
    MAX(anios_esc)                                  AS anios_max_nivel,
    DENSE_RANK() OVER (ORDER BY MIN(anios_esc))     AS orden_nivel,
    COUNT(*)                                        AS personas
FROM stg_encuesta
GROUP BY nivel_edu;

SELECT * FROM v_catalogo_niveles ORDER BY orden_nivel;


SELECT '===== PRUEBA C.1 - RELACION AMPLIADA R0 PRIMA =====' AS `Prueba`;

CREATE OR REPLACE VIEW v_r0_ampliada AS
SELECT
    e.id,
    e.edad,
    e.nivel_edu,
    c.orden_nivel,
    c.anios_min_nivel,
    c.anios_max_nivel,
    e.ingreso_mensual,
    e.sex,
    e.anios_esc
FROM stg_encuesta e
JOIN v_catalogo_niveles c ON c.nivel_edu = e.nivel_edu;

SELECT * FROM v_r0_ampliada ORDER BY id LIMIT 8;


SELECT '===== PRUEBA C.2 - LAS TRES DF QUE FORMAN LA TRANSITIVIDAD =====' AS `Prueba`;

SELECT '1) id -> nivel_edu   (A -> B)' AS dependencia_funcional,
       COUNT(*) AS determinantes_que_la_incumplen,
       IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE') AS veredicto
FROM (SELECT id FROM v_r0_ampliada GROUP BY id HAVING COUNT(DISTINCT nivel_edu) > 1) t
UNION ALL
SELECT '2) nivel_edu -> orden_nivel   (B -> C)', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT nivel_edu FROM v_r0_ampliada GROUP BY nivel_edu HAVING COUNT(DISTINCT orden_nivel) > 1) t
UNION ALL
SELECT '3) nivel_edu -> anios_min_nivel   (B -> C)', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT nivel_edu FROM v_r0_ampliada GROUP BY nivel_edu HAVING COUNT(DISTINCT anios_min_nivel) > 1) t
UNION ALL
SELECT '4) nivel_edu -> anios_max_nivel   (B -> C)', COUNT(*), IF(COUNT(*) = 0, 'SI SE CUMPLE', 'NO SE CUMPLE')
FROM (SELECT nivel_edu FROM v_r0_ampliada GROUP BY nivel_edu HAVING COUNT(DISTINCT anios_max_nivel) > 1) t;


SELECT '===== PRUEBA C.3 - nivel_edu NO ES CLAVE CANDIDATA DE R0 PRIMA =====' AS `Prueba`;

-- Si nivel_edu fuese clave candidata, la dependencia nivel_edu -> C no
-- violaria la 3FN. La prueba muestra que no lo es: un mismo valor de
-- nivel_edu se repite en miles de tuplas.
SELECT
    COUNT(*)                                          AS tuplas_en_R0_prima,
    COUNT(DISTINCT nivel_edu)                         AS valores_distintos_de_nivel_edu,
    IF(COUNT(*) = COUNT(DISTINCT nivel_edu),
       'nivel_edu ES clave candidata',
       'nivel_edu NO es clave candidata: es un DETERMINANTE NO CLAVE') AS veredicto
FROM v_r0_ampliada;

SELECT 'CONCLUSION 3FN: existe la dependencia transitiva'                     AS `Conclusion`
UNION ALL SELECT '   id -> nivel_edu -> {orden_nivel, anios_min_nivel, anios_max_nivel}'
UNION ALL SELECT 'siendo nivel_edu un determinante que NO es clave. Por tanto R0 prima'
UNION ALL SELECT 'NO ESTA EN 3FN y debe descomponerse extrayendo el catalogo de'
UNION ALL SELECT 'niveles educativos a una relacion propia. El mismo razonamiento se'
UNION ALL SELECT 'aplica al atributo sex, que constituye el catalogo de sexo.';
