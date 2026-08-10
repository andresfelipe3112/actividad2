#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
=======================================================================
 ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
 db_load.py  -  Carga de la hoja de calculo a MySQL mediante SQL

 Autor : Andres Felipe Pinilla Meneses
 DBMS  : MySQL 8.0  (127.0.0.1:3307)

-----------------------------------------------------------------------
 ADAPTACION DEL INSUMO ENTREGADO EN EL REPOSITORIO
-----------------------------------------------------------------------
 El archivo db_load.py incluido en el repositorio Data_set_TEC_UMD
 (conservado sin cambios en scripts/db_load_original.py) no podia
 ejecutarse tal como se entrego, por tres razones:

   1. Se conectaba a SQLite (sqlite3.connect) y no al DBMS MySQL que
      exige la actividad.
   2. Leia un archivo 'datos.csv' que no existe en el repositorio; el
      insumo real es 'data.xlsx'.
   3. Contenia un defecto de programacion: el lector CSV se creaba
      dentro del bloque 'with open(...)' pero se recorria despues de
      cerrarse el archivo, por lo que el bucle de INSERT nunca habria
      insertado ninguna fila.

 Adicionalmente, el CREATE TABLE original describia una tabla de tres
 columnas (id, nombre, edad) que no corresponde a la estructura de
 data.xlsx (seis columnas).

 Esta version conserva la intencion del insumo -leer el conjunto de
 datos y cargarlo en la base mediante sentencias INSERT- y la adapta al
 entorno real de la actividad:

   * Lee data.xlsx con openpyxl.
   * GENERA un archivo .sql con las sentencias SQL de carga, de modo que
      la carga quede documentada como codigo SQL verificable.
   * EJECUTA esas sentencias contra MySQL usando lotes multi-fila.
   * Perfila el conjunto de datos e informa las anomalias detectadas.

 Uso:
     python3 scripts/db_load.py
=======================================================================
"""

from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

import openpyxl
import mysql.connector

# ----------------------------------------------------------------------
# Parametros
# ----------------------------------------------------------------------
RAIZ = Path(__file__).resolve().parent.parent
EXCEL = RAIZ / "Data_set_TEC_UMD" / "data.xlsx"
SALIDA_SQL = RAIZ / "sql" / "02_carga_staging.sql"

CONEXION = dict(
    host="127.0.0.1",
    port=3307,
    user="root",
    password="root",
    database="encuesta_socioeconomica",
)

TABLA = "stg_encuesta"
COLUMNAS = ["id", "edad", "nivel_edu", "ingreso_mensual", "sex", "anios_esc"]
FILAS_POR_LOTE = 500          # filas por sentencia INSERT multi-fila


# ----------------------------------------------------------------------
def escapar(valor) -> str:
    """Convierte un valor de Python en un literal SQL seguro."""
    if valor is None:
        return "NULL"
    if isinstance(valor, (int, float)):
        return str(valor)
    texto = str(valor).replace("\\", "\\\\").replace("'", "''")
    return f"'{texto}'"


def leer_excel(ruta: Path) -> list[tuple]:
    """Lee la hoja de calculo y devuelve las filas de datos (sin encabezado)."""
    if not ruta.exists():
        sys.exit(f"ERROR: no se encontro el archivo {ruta}")

    libro = openpyxl.load_workbook(ruta, data_only=True, read_only=True)
    hoja = libro[libro.sheetnames[0]]

    iterador = hoja.iter_rows(values_only=True)
    encabezado = [str(c).strip() for c in next(iterador)]
    if encabezado != COLUMNAS:
        sys.exit(f"ERROR: encabezado inesperado {encabezado}; se esperaba {COLUMNAS}")

    filas = [f for f in iterador if f[0] is not None]
    libro.close()
    return filas


def perfilar(filas: list[tuple]) -> None:
    """Imprime el perfilado del conjunto de datos y las anomalias halladas."""
    print("-" * 66)
    print(f"PERFILADO DEL CONJUNTO DE DATOS  ({len(filas):,} registros)".replace(",", "."))
    print("-" * 66)

    for indice, columna in enumerate(COLUMNAS):
        valores = [f[indice] for f in filas]
        nulos = sum(1 for v in valores if v is None or (isinstance(v, str) and not v.strip()))
        distintos = len(set(valores))
        print(f"  {columna:<18} distintos={distintos:<6} nulos={nulos}")

    print("\n  Dominio de 'nivel_edu' (categorias y frecuencia):")
    for categoria, veces in Counter(f[2] for f in filas).most_common():
        alerta = "   <-- ERROR DE DIGITACION EN LA FUENTE" if categoria == "Prrimaria completa" else ""
        print(f"    {veces:>6} filas   {categoria!r}{alerta}")

    print("\n  Dominio de 'sex':")
    for categoria, veces in Counter(f[4] for f in filas).most_common():
        print(f"    {veces:>6} filas   {categoria!r}")

    duplicados = len(filas) - len({f[0] for f in filas})
    print(f"\n  Unicidad de 'id': {duplicados} duplicados "
          f"(rango {min(f[0] for f in filas)}-{max(f[0] for f in filas)})")
    print("-" * 66)


def generar_sql(filas: list[tuple], ruta: Path) -> list[str]:
    """Construye las sentencias INSERT multi-fila y las guarda en un .sql."""
    sentencias: list[str] = []
    columnas_sql = ", ".join(COLUMNAS)

    for inicio in range(0, len(filas), FILAS_POR_LOTE):
        lote = filas[inicio:inicio + FILAS_POR_LOTE]
        tuplas = ",\n    ".join(
            "(" + ", ".join(escapar(v) for v in fila) + ")" for fila in lote
        )
        sentencias.append(f"INSERT INTO {TABLA} ({columnas_sql}) VALUES\n    {tuplas};")

    encabezado = f"""-- =====================================================================
--  ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
--  Script 02: carga de datos de la hoja de calculo a la relacion universal
--
--  ARCHIVO GENERADO AUTOMATICAMENTE por scripts/db_load.py
--  Fuente : Data_set_TEC_UMD/data.xlsx
--  Filas  : {len(filas)}
--  Lotes  : {len(sentencias)} sentencias INSERT de hasta {FILAS_POR_LOTE} filas cada una
--
--  Se emplean INSERT multi-fila (una sola sentencia con varias tuplas en
--  la clausula VALUES) porque reducen de forma notable el numero de
--  viajes al servidor frente a un INSERT por registro.
-- =====================================================================

USE encuesta_socioeconomica;

TRUNCATE TABLE {TABLA};

"""
    ruta.write_text(encabezado + "\n\n".join(sentencias) + "\n", encoding="utf-8")
    return sentencias


def cargar(sentencias: list[str]) -> None:
    """Ejecuta las sentencias de carga contra MySQL dentro de una transaccion."""
    conexion = mysql.connector.connect(**CONEXION)
    cursor = conexion.cursor()
    try:
        cursor.execute(f"TRUNCATE TABLE {TABLA}")
        acumuladas = 0
        for numero, sentencia in enumerate(sentencias, start=1):
            cursor.execute(sentencia)
            acumuladas += cursor.rowcount
            print(f"  lote {numero:>3}/{len(sentencias)}  filas insertadas: "
                  f"{cursor.rowcount:>4}  acumuladas: {acumuladas:>6}")
        conexion.commit()

        cursor.execute(f"SELECT COUNT(*) FROM {TABLA}")
        (total,) = cursor.fetchone()
        print(f"\n  COMMIT realizado. Filas en {TABLA}: {total}")
    except mysql.connector.Error as error:
        conexion.rollback()
        sys.exit(f"ERROR de MySQL, se revirtio la transaccion: {error}")
    finally:
        cursor.close()
        conexion.close()


def main() -> None:
    print("=" * 66)
    print(" CARGA DE data.xlsx A LA RELACION UNIVERSAL stg_encuesta (MySQL 8.0)")
    print("=" * 66)

    filas = leer_excel(EXCEL)
    perfilar(filas)

    sentencias = generar_sql(filas, SALIDA_SQL)
    print(f"\nSQL generado: {SALIDA_SQL.relative_to(RAIZ)} "
          f"({len(sentencias)} sentencias INSERT, {SALIDA_SQL.stat().st_size / 1024:.0f} KB)")

    print("\nEjecutando la carga en MySQL...")
    cargar(sentencias)
    print("\nCarga finalizada correctamente.")


if __name__ == "__main__":
    main()
