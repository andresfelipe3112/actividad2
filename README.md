# Actividad 3 — Análisis de datos: ejercicio de normalización

Repositorio local de la base de datos y de los artefactos de la actividad.

**Autor:** Andrés Felipe Pinilla Meneses
**Conjunto de datos:** [`Data_set_TEC_UMD/data.xlsx`](Data_set_TEC_UMD/data.xlsx) — 10.280 registros, 6 atributos
**DBMS:** MySQL 8.0.46 (contenedor Docker, puerto 3307)
**Base de datos:** `encuesta_socioeconomica`

---

## Resultado

La relación universal de la hoja de cálculo se normalizó hasta la **tercera forma normal**,
obteniendo tres relaciones:

| Relación | Tipo | Filas | Clave primaria | Claves ajenas |
|---|---|---|---|---|
| `sexo` | catálogo | 2 | `id_sexo` | — |
| `nivel_educativo` | catálogo | 4 | `id_nivel` | — |
| `persona` | hechos | 10.280 | `id_persona` | `id_sexo`, `id_nivel` |

**Verificaciones obtenidas:**

- Descomposición **sin pérdida de información**: la reunión natural de las tres relaciones
  reproduce la relación original con **huella MD5 idéntica** (`ee07b77d…`).
- Reducción de la redundancia en los atributos categóricos: **92,39 %**
  (271.254 → 20.652 bytes).
- Anomalía de modificación corregida: el error de digitación `'Prrimaria completa'`
  presente en 1.823 registros se corrigió modificando **una sola fila**.
- Las 5 pruebas negativas de integridad fueron rechazadas por el DBMS.

---

## Puesta en marcha

```bash
# 1. Levantar el servidor MySQL
docker compose up -d --wait

# 2. Crear el esquema y la relación universal
./scripts/db.sh < sql/01_esquema_y_staging.sql

# 3. Cargar los datos de la hoja de cálculo
./scripts/py scripts/db_load.py

# 4. Ejecutar el proceso completo de normalización y verificación
for f in sql/03_*.sql sql/04_*.sql sql/05_*.sql sql/06_*.sql \
         sql/07_*.sql sql/08_*.sql sql/09_*.sql sql/11_*.sql; do
    ./scripts/db.sh < "$f"
done

# 5. Pruebas negativas de integridad (los errores son el resultado esperado)
./scripts/db.sh --force < sql/10_pruebas_integridad.sql

# 6. Regenerar las figuras del informe
./scripts/py scripts/genera_diagramas.py
```

Restauración desde el respaldo, sin necesidad de rehacer el proceso:

```bash
docker exec -i encuesta_mysql mysql -uroot -proot < dump/encuesta_socioeconomica.sql
```

---

## Estructura

```
actividad 3/
├── Data_set_TEC_UMD/                    Repositorio del conjunto de datos (clonado)
│   ├── data.xlsx                        Hoja de cálculo original
│   └── db_load.py                       Insumo entregado por el curso
├── docker-compose.yml                   Servidor MySQL 8.0 en el puerto 3307
├── sql/
│   ├── 01_esquema_y_staging.sql          Esquema + relación universal R0
│   ├── 02_carga_staging.sql              21 sentencias INSERT (generado)
│   ├── 03_verificacion_1fn_2fn.sql       Pruebas de 1FN y 2FN
│   ├── 04_analisis_dependencias_3fn.sql  Dependencias funcionales y prueba de 3FN
│   ├── 05_modelo_3fn.sql                 DDL del modelo normalizado
│   ├── 06_migracion_a_3fn.sql            INSERT … SELECT hacia las tres relaciones
│   ├── 07_verificacion_sin_perdida.sql   Descomposición sin pérdida y redundancia
│   ├── 08_correccion_calidad.sql         Anomalía de modificación: 1.823 filas → 1
│   ├── 09_diccionario_y_claves.sql       Diccionario de datos y catálogo de claves
│   ├── 10_pruebas_integridad.sql         Pruebas negativas (deben fallar)
│   └── 11_consultas_analiticas.sql       Explotación de la base normalizada
├── scripts/
│   ├── db.sh                             Atajo para el cliente mysql
│   ├── db_load.py                        Carga adaptada: Excel → SQL → MySQL
│   ├── db_load_original.py               Insumo original, sin modificar
│   ├── genera_diagramas.py               Figuras 1 y 2 del informe
│   └── genera_informe.py                 Informe en Word
├── diagramas/                            Figuras en SVG y PNG
├── evidencias/                           Capturas de pantalla
├── entregable/                           Informe final en Word
└── dump/                                 Respaldo de la base de datos
```

---

## Nota sobre `db_load.py`

El archivo entregado en el repositorio del curso no podía ejecutarse tal como venía:
se conectaba a SQLite en lugar de MySQL, leía un `datos.csv` inexistente (el insumo real
es `data.xlsx`), definía una tabla de tres columnas que no corresponde a la estructura del
conjunto de datos, y recorría el lector CSV después de cerrar el archivo, por lo que el
bucle de inserción nunca habría insertado ninguna fila.

La versión de [`scripts/db_load.py`](scripts/db_load.py) conserva la intención del insumo
—leer el conjunto de datos y cargarlo mediante sentencias `INSERT`— y la adapta al entorno
de la actividad. El original se conserva sin cambios en
[`scripts/db_load_original.py`](scripts/db_load_original.py) para efectos de comparación.

---

## Referencia

Martínez López, F. J. y Gallegos Ruiz, A. (2017). *Programación de bases de datos
relacionales*. RA-MA Editorial.

---

## Capturas de pantalla del informe

```bash
./scripts/capturas.sh        # lista las 10 operaciones a capturar
./scripts/capturas.sh 3      # ejecuta la operación 3 y espera la captura
```

Cada opción deja la base de datos en el estado que la prueba requiere, de modo que
el orden en que se tomen las capturas es indiferente. Guarda las imágenes en
`evidencias/` con el nombre que el guion indica y luego regenera el informe:

```bash
./scripts/py scripts/genera_informe.py    # incorpora las capturas al documento
./scripts/py scripts/estima_paginas.py    # verifica la extensión del cuerpo
```
