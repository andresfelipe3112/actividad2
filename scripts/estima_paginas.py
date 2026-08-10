#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Estima la extension del informe en paginas, contando por separado el
cuerpo (secciones 1 a 7) de la portada, las referencias y el anexo, que
la actividad excluye del limite de 5 a 6 paginas.

Uso:
    python3 scripts/estima_paginas.py
"""

from pathlib import Path

from docx import Document
from docx.shared import Emu

RAIZ = Path(__file__).resolve().parent.parent
INFORME = RAIZ / "entregable" / "Informe_Normalizacion_Andres_Pinilla.docx"

CM = 360000                  # EMU por centimetro
ANCHO_CARACTER = 0.194       # cm, ancho medio de Times New Roman 12 pt
ALTO_LINEA = 0.487           # cm por linea a interlineado simple
ALTO_FILA_TABLA = 0.58       # cm por fila de tabla a 9,5 pt


def main() -> None:
    doc = Document(INFORME)
    seccion = doc.sections[0]
    ancho = (seccion.page_width - seccion.left_margin - seccion.right_margin) / CM
    alto_pagina = (seccion.page_height - seccion.top_margin - seccion.bottom_margin) / CM
    caracteres_por_linea = ancho / ANCHO_CARACTER

    # Alto de cada imagen, indexada por su posicion en el documento.
    altos_imagen = [s.height / CM for s in doc.inline_shapes]

    zona = "portada"
    acumulado = {"portada": 0.0, "cuerpo": 0.0, "referencias": 0.0, "anexo": 0.0}
    palabras = {k: 0 for k in acumulado}
    imagen_actual = 0

    for parrafo in doc.paragraphs:
        texto = parrafo.text.strip()
        if texto.startswith("1. Introduccion"):
            zona = "cuerpo"
        elif texto == "Referencias":
            zona = "referencias"
        elif texto.startswith("Anexo."):
            zona = "anexo"

        palabras[zona] += len(texto.split())
        espaciado = parrafo.paragraph_format

        if texto:
            lineas = max(1, -(-len(texto) // int(caracteres_por_linea)))
            acumulado[zona] += lineas * ALTO_LINEA * (espaciado.line_spacing or 1.5)

        # Imagenes ancladas en este parrafo
        for _ in parrafo._p.findall(
                ".//{http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing}inline"):
            if imagen_actual < len(altos_imagen):
                acumulado[zona] += altos_imagen[imagen_actual]
                imagen_actual += 1

        acumulado[zona] += (espaciado.space_before.pt if espaciado.space_before else 0) * 0.0353
        acumulado[zona] += (espaciado.space_after.pt if espaciado.space_after else 0) * 0.0353

    # Las tablas estan todas en el cuerpo del informe
    filas_tabla = sum(len(t.rows) for t in doc.tables)
    acumulado["cuerpo"] += filas_tabla * ALTO_FILA_TABLA

    print(f"Area de texto: {ancho:.2f} x {alto_pagina:.2f} cm "
          f"({caracteres_por_linea:.0f} caracteres por linea)")
    print(f"Tablas: {len(doc.tables)} con {filas_tabla} filas en total")
    print(f"Imagenes: {len(altos_imagen)}\n")

    print(f"{'Zona':<14}{'Palabras':>10}{'Alto (cm)':>12}{'Paginas':>10}")
    print("-" * 46)
    for nombre in ("portada", "cuerpo", "referencias", "anexo"):
        paginas = acumulado[nombre] / alto_pagina
        print(f"{nombre:<14}{palabras[nombre]:>10}{acumulado[nombre]:>12.1f}{paginas:>10.1f}")

    paginas_cuerpo = acumulado["cuerpo"] / alto_pagina
    print("-" * 46)
    if 5 <= paginas_cuerpo <= 6.4:
        estado = "DENTRO del limite de 5 a 6 paginas"
    elif paginas_cuerpo < 5:
        estado = f"CORTO: faltan {(5 - paginas_cuerpo) * 420:.0f} palabras aprox."
    else:
        estado = f"LARGO: sobran {(paginas_cuerpo - 6) * 420:.0f} palabras aprox."
    print(f"Cuerpo (secciones 1 a 7): {paginas_cuerpo:.1f} paginas  ->  {estado}")


if __name__ == "__main__":
    main()
