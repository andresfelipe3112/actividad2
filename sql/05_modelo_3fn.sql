-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 05: DDL del modelo logico y fisico en TERCERA FORMA NORMAL
--
--  Resultado de la descomposicion de R0':
--
--    SEXO            (id_sexo, descripcion)
--    NIVEL_EDUCATIVO (id_nivel, nombre_nivel, orden, anios_min, anios_max)
--    PERSONA         (id_persona, edad, ingreso_mensual, anios_esc,
--                     id_sexo, id_nivel)
--
--  (los atributos subrayados en el informe corresponden a las claves
--   primarias; id_sexo e id_nivel son claves ajenas en PERSONA)
--
--  Los comentarios COMMENT de tablas y columnas alimentan el DICCIONARIO
--  DE DATOS que el propio DBMS mantiene en information_schema, tal como
--  describen Martinez Lopez y Gallegos Ruiz (2017, seccion 5.4).
-- =====================================================================

USE encuesta_socioeconomica;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS persona;
DROP TABLE IF EXISTS nivel_educativo;
DROP TABLE IF EXISTS sexo;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
--  ENTIDAD 1: SEXO   (tabla de catalogo o dimension)
--
--  Extraida del atributo 'sex' de R0. Se emplea una CLAVE SUSTITUTA
--  (id_sexo) en lugar de usar el texto como clave primaria, por dos
--  razones: ocupa 1 byte frente a los 6 de 'Hombre', y aisla a la tabla
--  PERSONA de cualquier cambio en la redaccion de la descripcion.
--  El atributo 'descripcion' se declara UNIQUE: es una CLAVE ALTERNATIVA.
-- ---------------------------------------------------------------------
CREATE TABLE sexo (
    id_sexo      TINYINT UNSIGNED NOT NULL AUTO_INCREMENT
                 COMMENT 'Clave primaria sustituta del catalogo de sexo',
    descripcion  VARCHAR(20)      NOT NULL
                 COMMENT 'Denominacion del sexo declarado por la persona encuestada',
    CONSTRAINT pk_sexo         PRIMARY KEY (id_sexo),
    CONSTRAINT uq_sexo_descrip UNIQUE      (descripcion)
) ENGINE = InnoDB
  COMMENT = 'Catalogo de sexo. Clave alternativa: descripcion';

-- ---------------------------------------------------------------------
--  ENTIDAD 2: NIVEL_EDUCATIVO   (tabla de catalogo o dimension)
--
--  Extraida del atributo 'nivel_edu' de R0 junto con los atributos que
--  dependen funcionalmente de el (orden, anios_min, anios_max). Es
--  precisamente esta extraccion la que elimina la dependencia funcional
--  transitiva id -> nivel_edu -> {orden, anios_min, anios_max} y lleva
--  el esquema a la 3FN.
-- ---------------------------------------------------------------------
CREATE TABLE nivel_educativo (
    id_nivel      TINYINT UNSIGNED NOT NULL AUTO_INCREMENT
                  COMMENT 'Clave primaria sustituta del catalogo de niveles educativos',
    nombre_nivel  VARCHAR(60)      NOT NULL
                  COMMENT 'Denominacion oficial del nivel educativo alcanzado',
    orden         TINYINT UNSIGNED NOT NULL
                  COMMENT 'Posicion del nivel en la progresion educativa (1 = mas bajo)',
    anios_min     TINYINT UNSIGNED NOT NULL
                  COMMENT 'Anios de escolaridad minimos observados en el nivel',
    anios_max     TINYINT UNSIGNED NOT NULL
                  COMMENT 'Anios de escolaridad maximos observados en el nivel',
    CONSTRAINT pk_nivel            PRIMARY KEY (id_nivel),
    CONSTRAINT uq_nivel_nombre     UNIQUE      (nombre_nivel),
    CONSTRAINT uq_nivel_orden      UNIQUE      (orden),
    CONSTRAINT chk_nivel_rango     CHECK       (anios_min <= anios_max),
    CONSTRAINT chk_nivel_anios_max CHECK       (anios_max <= 30)
) ENGINE = InnoDB
  COMMENT = 'Catalogo de niveles educativos. Claves alternativas: nombre_nivel, orden';

-- ---------------------------------------------------------------------
--  ENTIDAD 3: PERSONA   (tabla de hechos)
--
--  Conserva unicamente los atributos que dependen funcionalmente de
--  forma completa y directa de su clave primaria, mas las dos claves
--  ajenas que la relacionan con los catalogos.
--
--  Se preserva el 'id' original de la hoja de calculo como clave
--  primaria (id_persona) para mantener la trazabilidad con la fuente.
-- ---------------------------------------------------------------------
CREATE TABLE persona (
    id_persona       INT UNSIGNED     NOT NULL
                     COMMENT 'Identificador de la persona encuestada; corresponde al campo id de data.xlsx',
    edad             TINYINT UNSIGNED NOT NULL
                     COMMENT 'Edad en anios cumplidos al momento de la encuesta',
    ingreso_mensual  DECIMAL(10,2)    NOT NULL
                     COMMENT 'Ingreso mensual declarado. Se usa DECIMAL y no FLOAT por ser un valor monetario que exige precision exacta',
    anios_esc        TINYINT UNSIGNED NOT NULL
                     COMMENT 'Anios de escolaridad acumulados por la persona',
    id_sexo          TINYINT UNSIGNED NOT NULL
                     COMMENT 'Clave ajena hacia el catalogo sexo',
    id_nivel         TINYINT UNSIGNED NOT NULL
                     COMMENT 'Clave ajena hacia el catalogo nivel_educativo',

    CONSTRAINT pk_persona          PRIMARY KEY (id_persona),

    -- Integridad referencial. Se elige RESTRICT en el borrado para que no
    -- sea posible eliminar un elemento de catalogo que este en uso, y
    -- CASCADE en la actualizacion para que un cambio de clave se propague.
    CONSTRAINT fk_persona_sexo     FOREIGN KEY (id_sexo)
                                   REFERENCES sexo (id_sexo)
                                   ON UPDATE CASCADE
                                   ON DELETE RESTRICT,
    CONSTRAINT fk_persona_nivel    FOREIGN KEY (id_nivel)
                                   REFERENCES nivel_educativo (id_nivel)
                                   ON UPDATE CASCADE
                                   ON DELETE RESTRICT,

    -- Restricciones de dominio (integridad semantica)
    CONSTRAINT chk_persona_edad    CHECK (edad BETWEEN 0 AND 120),
    CONSTRAINT chk_persona_ingreso CHECK (ingreso_mensual >= 0),
    CONSTRAINT chk_persona_anios   CHECK (anios_esc BETWEEN 0 AND 30)
) ENGINE = InnoDB
  COMMENT = 'Tabla de hechos: una fila por persona encuestada (10.280 registros)';

-- Indices de apoyo para las consultas analiticas mas frecuentes.
-- (MySQL crea automaticamente un indice por cada clave ajena)
CREATE INDEX ix_persona_ingreso ON persona (ingreso_mensual);
CREATE INDEX ix_persona_edad    ON persona (edad);

SELECT 'Modelo en 3FN creado: sexo, nivel_educativo, persona.' AS resultado;
