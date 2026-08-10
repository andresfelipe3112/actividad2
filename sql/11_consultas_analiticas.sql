-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 11: explotacion de la base de datos normalizada
--
--  Estas consultas muestran el proposito final del diseno: una vez
--  normalizado el esquema, la informacion se recompone mediante
--  reuniones (JOIN) sobre las claves ajenas, sin redundancia y con
--  garantia de consistencia.
-- =====================================================================

USE encuesta_socioeconomica;

SELECT '===== CONSULTA 1 - DISTRIBUCION POR NIVEL EDUCATIVO Y SEXO =====' AS `Consulta`;

SELECT
    n.orden                                                   AS `#`,
    n.nombre_nivel                                            AS nivel_educativo,
    SUM(s.descripcion = 'Hombre')                             AS hombres,
    SUM(s.descripcion = 'Mujer')                              AS mujeres,
    COUNT(*)                                                  AS total,
    CONCAT(ROUND(100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM persona), 2), ' %')             AS participacion
FROM persona            p
JOIN nivel_educativo    n ON n.id_nivel = p.id_nivel
JOIN sexo               s ON s.id_sexo  = p.id_sexo
GROUP BY n.id_nivel, n.orden, n.nombre_nivel
ORDER BY n.orden;


SELECT '===== CONSULTA 2 - INGRESO MENSUAL POR NIVEL EDUCATIVO =====' AS `Consulta`;

SELECT
    n.orden                                    AS `#`,
    n.nombre_nivel                             AS nivel_educativo,
    CONCAT(n.anios_min, ' - ', n.anios_max)    AS rango_anios_escolaridad,
    COUNT(*)                                   AS personas,
    ROUND(AVG(p.ingreso_mensual))              AS ingreso_promedio,
    MIN(p.ingreso_mensual)                     AS ingreso_minimo,
    MAX(p.ingreso_mensual)                     AS ingreso_maximo,
    ROUND(STDDEV_SAMP(p.ingreso_mensual))      AS desviacion_estandar
FROM persona            p
JOIN nivel_educativo    n ON n.id_nivel = p.id_nivel
GROUP BY n.id_nivel, n.orden, n.nombre_nivel, n.anios_min, n.anios_max
ORDER BY n.orden;


SELECT '===== CONSULTA 3 - BRECHA DE INGRESO POR SEXO EN CADA NIVEL =====' AS `Consulta`;

SELECT
    n.nombre_nivel                                                     AS nivel_educativo,
    ROUND(AVG(CASE WHEN s.descripcion = 'Hombre'
                   THEN p.ingreso_mensual END))                        AS promedio_hombres,
    ROUND(AVG(CASE WHEN s.descripcion = 'Mujer'
                   THEN p.ingreso_mensual END))                        AS promedio_mujeres,
    ROUND(AVG(CASE WHEN s.descripcion = 'Hombre' THEN p.ingreso_mensual END)
        - AVG(CASE WHEN s.descripcion = 'Mujer'  THEN p.ingreso_mensual END))
                                                                       AS brecha_absoluta,
    CONCAT(ROUND(100.0 * (
        AVG(CASE WHEN s.descripcion = 'Hombre' THEN p.ingreso_mensual END)
      - AVG(CASE WHEN s.descripcion = 'Mujer'  THEN p.ingreso_mensual END))
      / AVG(CASE WHEN s.descripcion = 'Hombre' THEN p.ingreso_mensual END), 2), ' %')
                                                                       AS brecha_relativa
FROM persona            p
JOIN nivel_educativo    n ON n.id_nivel = p.id_nivel
JOIN sexo               s ON s.id_sexo  = p.id_sexo
GROUP BY n.id_nivel, n.orden, n.nombre_nivel
ORDER BY n.orden;


SELECT '===== CONSULTA 4 - RETORNO ECONOMICO DE LA ESCOLARIDAD =====' AS `Consulta`;

-- Ingreso promedio segun los anios de escolaridad acumulados, con la
-- variacion respecto al tramo inmediatamente anterior.
SELECT
    p.anios_esc                                              AS anios_escolaridad,
    COUNT(*)                                                 AS personas,
    ROUND(AVG(p.ingreso_mensual))                            AS ingreso_promedio,
    ROUND(AVG(p.ingreso_mensual)
        - LAG(AVG(p.ingreso_mensual)) OVER (ORDER BY p.anios_esc)) AS variacion_vs_anterior
FROM persona p
GROUP BY p.anios_esc
HAVING COUNT(*) >= 30          -- se excluyen tramos con muy pocos casos
ORDER BY p.anios_esc;


SELECT '===== CONSULTA 5 - PERFIL POR GRUPO DE EDAD =====' AS `Consulta`;

SELECT
    CASE
        WHEN p.edad < 25 THEN '1. Menores de 25'
        WHEN p.edad < 35 THEN '2. De 25 a 34'
        WHEN p.edad < 45 THEN '3. De 35 a 44'
        WHEN p.edad < 60 THEN '4. De 45 a 59'
        ELSE                  '5. De 60 y mas'
    END                                          AS grupo_de_edad,
    COUNT(*)                                     AS personas,
    ROUND(AVG(p.anios_esc), 1)                   AS anios_escolaridad_promedio,
    ROUND(AVG(p.ingreso_mensual))                AS ingreso_promedio
FROM persona p
GROUP BY grupo_de_edad
ORDER BY grupo_de_edad;


SELECT '===== CONSULTA 6 - COHERENCIA ENTRE ESCOLARIDAD Y NIVEL DECLARADO =====' AS `Consulta`;

-- Control de calidad posible gracias al catalogo: se detectan personas
-- cuyos anios de escolaridad quedan fuera del rango de su nivel. En un
-- diseno plano esta comprobacion no seria expresable sin el catalogo.
SELECT
    n.nombre_nivel                                           AS nivel_educativo,
    CONCAT(n.anios_min, ' - ', n.anios_max)                  AS rango_esperado,
    SUM(p.anios_esc BETWEEN n.anios_min AND n.anios_max)     AS dentro_del_rango,
    SUM(NOT (p.anios_esc BETWEEN n.anios_min AND n.anios_max)) AS fuera_del_rango
FROM persona            p
JOIN nivel_educativo    n ON n.id_nivel = p.id_nivel
GROUP BY n.id_nivel, n.orden, n.nombre_nivel, n.anios_min, n.anios_max
ORDER BY n.orden;
