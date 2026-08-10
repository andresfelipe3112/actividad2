-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 08: correccion de la anomalia de modificacion
--
--  La hoja de calculo original contiene un error de digitacion:
--  'Prrimaria completa' (con doble r) en 1.823 registros. Este script
--  compara el costo de corregirlo en el diseno plano frente al costo en
--  el diseno normalizado, y aplica la correccion definitiva.
-- =====================================================================

USE encuesta_socioeconomica;

SELECT '===== SITUACION DE PARTIDA =====' AS `Etapa`;

SELECT
    n.id_nivel,
    n.nombre_nivel                       AS valor_erroneo,
    COUNT(p.id_persona)                  AS personas_que_lo_referencian
FROM nivel_educativo n
JOIN persona         p ON p.id_nivel = n.id_nivel
WHERE n.nombre_nivel = 'Prrimaria completa'
GROUP BY n.id_nivel, n.nombre_nivel;


-- ---------------------------------------------------------------------
--  ESCENARIO A: costo de la correccion en el DISENO PLANO
--
--  Se ejecuta sobre la relacion universal para medir el numero real de
--  filas afectadas y, acto seguido, se REVIERTE con ROLLBACK, ya que
--  stg_encuesta debe conservarse como testigo fiel de la fuente.
-- ---------------------------------------------------------------------
SELECT '===== ESCENARIO A - CORRECCION EN EL DISENO PLANO (SE REVIERTE) =====' AS `Etapa`;

START TRANSACTION;

UPDATE stg_encuesta
   SET nivel_edu = 'Primaria completa'
 WHERE nivel_edu = 'Prrimaria completa';

SELECT
    'Diseno plano: una sola tabla'  AS diseno,
    'stg_encuesta'                  AS tabla_modificada,
    ROW_COUNT()                     AS filas_reescritas;

ROLLBACK;

SELECT 'ROLLBACK ejecutado: stg_encuesta permanece intacta como testigo.' AS `Nota`;


-- ---------------------------------------------------------------------
--  ESCENARIO B: costo de la correccion en el DISENO EN 3FN
--
--  El valor del nivel educativo se almacena UNA sola vez, en el
--  catalogo. Corregirlo exige modificar una unica fila y las 1.823
--  personas quedan corregidas de forma automatica, porque no guardan el
--  texto sino la clave ajena que apunta a el.
-- ---------------------------------------------------------------------
SELECT '===== ESCENARIO B - CORRECCION EN EL DISENO EN 3FN (DEFINITIVA) =====' AS `Etapa`;

START TRANSACTION;

UPDATE nivel_educativo
   SET nombre_nivel = 'Primaria completa'
 WHERE nombre_nivel = 'Prrimaria completa';

SELECT
    'Diseno en 3FN: catalogo + hechos' AS diseno,
    'nivel_educativo'                  AS tabla_modificada,
    ROW_COUNT()                        AS filas_reescritas;

COMMIT;


SELECT '===== EFECTO DE LA CORRECCION =====' AS `Etapa`;

-- Sin haber modificado ni una sola fila de la tabla persona, las 1.823
-- personas leen ahora la denominacion correcta.
SELECT
    n.id_nivel,
    n.nombre_nivel                AS valor_corregido,
    COUNT(p.id_persona)           AS personas_corregidas_automaticamente
FROM nivel_educativo n
JOIN persona         p ON p.id_nivel = n.id_nivel
WHERE n.id_nivel = 2
GROUP BY n.id_nivel, n.nombre_nivel;


SELECT '===== COMPARACION DEL ESFUERZO DE MANTENIMIENTO =====' AS `Etapa`;

SELECT
    'Diseno plano (R0)'                 AS diseno,
    1823                                AS filas_a_reescribir,
    'O(n): crece con el numero de encuestados' AS complejidad
UNION ALL
SELECT
    'Diseno en 3FN',
    1,
    'O(1): constante, no depende del volumen de datos';


SELECT '===== CATALOGO FINAL DE NIVELES EDUCATIVOS =====' AS `Etapa`;
SELECT * FROM nivel_educativo ORDER BY orden;

SELECT '===== VERIFICACION DE INTEGRIDAD REFERENCIAL TRAS LA CORRECCION =====' AS `Etapa`;

-- Ninguna persona puede quedar apuntando a un nivel o a un sexo
-- inexistente: es lo que garantizan las claves ajenas.
SELECT
    (SELECT COUNT(*) FROM persona p
      LEFT JOIN nivel_educativo n ON n.id_nivel = p.id_nivel
     WHERE n.id_nivel IS NULL)                       AS personas_sin_nivel_valido,
    (SELECT COUNT(*) FROM persona p
      LEFT JOIN sexo s ON s.id_sexo = p.id_sexo
     WHERE s.id_sexo IS NULL)                        AS personas_sin_sexo_valido,
    'Ambos valores deben ser 0'                      AS criterio;
