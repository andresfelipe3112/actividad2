#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
=======================================================================
 ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
 genera_diagramas.py - Construye las figuras del informe

 Genera dos figuras en PNG a partir de SVG escrito por codigo:

   Figura 1: diagrama relacional del modelo en 3FN, con claves primarias,
             claves ajenas y cardinalidades en notacion de pata de gallo.
   Figura 2: esquema del proceso de normalizacion, de la relacion
             universal R0 a las tres relaciones en 3FN.

 Uso:
     python3 scripts/genera_diagramas.py
=======================================================================
"""

from pathlib import Path

import cairosvg

RAIZ = Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "diagramas"

# Paleta -------------------------------------------------------------
TINTA = "#1a2733"          # texto principal
TENUE = "#5b6b7a"          # texto secundario
LINEA = "#8899a8"          # conectores
BORDE = "#2f4356"          # borde de las tablas
CAB_HECHOS = "#2f4356"     # cabecera de la tabla de hechos
CAB_CATALOGO = "#527a8a"   # cabecera de las tablas de catalogo
FONDO_FILA = "#ffffff"
FONDO_ALT = "#f4f7f9"
ACENTO = "#b4472e"         # claves primarias
ACENTO_FK = "#1f6f5c"      # claves ajenas

TIPO = "'Times New Roman', Times, serif"

ALTO_CAB = 46
ALTO_FILA = 34


def tabla(x, y, ancho, nombre, subtitulo, atributos, color_cabecera):
    """Dibuja una tabla: cabecera con el nombre y una fila por atributo.

    Cada atributo es una tupla (marca, nombre, tipo) donde marca puede ser
    'PK', 'FK', 'AK' (clave alternativa) o '' (atributo comun).
    """
    alto = ALTO_CAB + ALTO_FILA * len(atributos)
    partes = [
        f'<g>',
        # sombra sutil
        f'<rect x="{x + 3}" y="{y + 4}" width="{ancho}" height="{alto}" rx="7" '
        f'fill="#000000" opacity="0.07"/>',
        # cuerpo
        f'<rect x="{x}" y="{y}" width="{ancho}" height="{alto}" rx="7" '
        f'fill="{FONDO_FILA}" stroke="{BORDE}" stroke-width="1.6"/>',
        # cabecera
        f'<path d="M {x} {y + 7} a 7 7 0 0 1 7 -7 h {ancho - 14} a 7 7 0 0 1 7 7 '
        f'v {ALTO_CAB - 7} h {-ancho} Z" fill="{color_cabecera}"/>',
        f'<text x="{x + 16}" y="{y + 22}" font-family="{TIPO}" font-size="19" '
        f'font-weight="bold" fill="#ffffff">{nombre}</text>',
        f'<text x="{x + 16}" y="{y + 39}" font-family="{TIPO}" font-size="12.5" '
        f'fill="#dfe8ee">{subtitulo}</text>',
    ]

    for indice, (marca, atributo, tipo_dato) in enumerate(atributos):
        fila_y = y + ALTO_CAB + indice * ALTO_FILA
        if indice % 2 == 1:
            partes.append(
                f'<rect x="{x + 1}" y="{fila_y}" width="{ancho - 2}" '
                f'height="{ALTO_FILA}" fill="{FONDO_ALT}"/>'
            )
        partes.append(
            f'<line x1="{x}" y1="{fila_y}" x2="{x + ancho}" y2="{fila_y}" '
            f'stroke="#dde5ea" stroke-width="1"/>'
        )

        color_marca = {"PK": ACENTO, "FK": ACENTO_FK, "AK": TENUE}.get(marca, TENUE)
        if marca:
            partes.append(
                f'<text x="{x + 14}" y="{fila_y + 22}" font-family="{TIPO}" '
                f'font-size="12" font-weight="bold" fill="{color_marca}">{marca}</text>'
            )

        peso = "bold" if marca in ("PK", "FK") else "normal"
        partes.append(
            f'<text x="{x + 48}" y="{fila_y + 22}" font-family="{TIPO}" '
            f'font-size="16" font-weight="{peso}" fill="{TINTA}">{atributo}</text>'
        )
        # Las claves primarias se subrayan, como es convencion en el modelo
        # relacional. Se dibuja una linea explicita porque el atributo
        # text-decoration no se respeta al convertir el SVG a PNG.
        if marca == "PK":
            ancho_texto = len(atributo) * 7.9
            partes.append(
                f'<line x1="{x + 48}" y1="{fila_y + 26}" '
                f'x2="{x + 48 + ancho_texto}" y2="{fila_y + 26}" '
                f'stroke="{TINTA}" stroke-width="1.3"/>'
            )
        partes.append(
            f'<text x="{x + ancho - 14}" y="{fila_y + 22}" font-family="{TIPO}" '
            f'font-size="13" fill="{TENUE}" text-anchor="end">{tipo_dato}</text>'
        )

    partes.append("</g>")
    return "\n".join(partes), alto


def pata_de_gallo(x, y, hacia_derecha=True):
    """Simbolo de cardinalidad 'muchos' (pata de gallo)."""
    d = 14 if hacia_derecha else -14
    return (
        f'<g stroke="{LINEA}" stroke-width="1.8" fill="none">'
        f'<line x1="{x}" y1="{y}" x2="{x + d}" y2="{y - 10}"/>'
        f'<line x1="{x}" y1="{y}" x2="{x + d}" y2="{y}"/>'
        f'<line x1="{x}" y1="{y}" x2="{x + d}" y2="{y + 10}"/>'
        f"</g>"
    )


def barra_uno(x, y):
    """Simbolo de cardinalidad 'uno' (barra perpendicular)."""
    return (
        f'<line x1="{x}" y1="{y - 9}" x2="{x}" y2="{y + 9}" '
        f'stroke="{LINEA}" stroke-width="2.2"/>'
    )


# =====================================================================
#  FIGURA 1 - Modelo relacional en 3FN
# =====================================================================
def figura_modelo_3fn() -> str:
    ancho_lienzo, alto_lienzo = 1360, 660

    sexo_x, sexo_y, sexo_w = 90, 120, 400
    nivel_x, nivel_y, nivel_w = 90, 300, 400
    per_x, per_y, per_w = 830, 200, 440

    svg_sexo, alto_sexo = tabla(
        sexo_x, sexo_y, sexo_w, "sexo", "Catalogo  ·  2 filas",
        [("PK", "id_sexo", "TINYINT UNSIGNED"),
         ("AK", "descripcion", "VARCHAR(20)")],
        CAB_CATALOGO,
    )

    svg_nivel, alto_nivel = tabla(
        nivel_x, nivel_y, nivel_w, "nivel_educativo", "Catalogo  ·  4 filas",
        [("PK", "id_nivel", "TINYINT UNSIGNED"),
         ("AK", "nombre_nivel", "VARCHAR(60)"),
         ("AK", "orden", "TINYINT UNSIGNED"),
         ("", "anios_min", "TINYINT UNSIGNED"),
         ("", "anios_max", "TINYINT UNSIGNED")],
        CAB_CATALOGO,
    )

    svg_persona, _ = tabla(
        per_x, per_y, per_w, "persona", "Tabla de hechos  ·  10.280 filas",
        [("PK", "id_persona", "INT UNSIGNED"),
         ("", "edad", "TINYINT UNSIGNED"),
         ("", "ingreso_mensual", "DECIMAL(10,2)"),
         ("", "anios_esc", "TINYINT UNSIGNED"),
         ("FK", "id_sexo", "TINYINT UNSIGNED"),
         ("FK", "id_nivel", "TINYINT UNSIGNED")],
        CAB_HECHOS,
    )

    # Anclajes de los conectores
    y_sexo = sexo_y + alto_sexo / 2
    y_nivel = nivel_y + alto_nivel / 2
    y_fk_sexo = per_y + ALTO_CAB + ALTO_FILA * 4 + ALTO_FILA / 2
    y_fk_nivel = per_y + ALTO_CAB + ALTO_FILA * 5 + ALTO_FILA / 2

    x_sal = sexo_x + sexo_w
    x_ent = per_x
    codo_sexo = 660
    codo_nivel = 730

    conectores = f"""
    <!-- relacion sexo 1:M persona -->
    <path d="M {x_sal} {y_sexo} H {codo_sexo} V {y_fk_sexo} H {x_ent - 14}"
          fill="none" stroke="{LINEA}" stroke-width="1.8"/>
    {barra_uno(x_sal + 12, y_sexo)}
    {pata_de_gallo(x_ent - 14, y_fk_sexo)}
    <text x="{(codo_sexo + x_ent) / 2}" y="{(y_sexo + y_fk_sexo) / 2}" font-family="{TIPO}"
          font-size="15" fill="{TENUE}" text-anchor="middle">1 : M</text>
    <text x="{(codo_sexo + x_ent) / 2}" y="{(y_sexo + y_fk_sexo) / 2 + 21}" font-family="{TIPO}"
          font-size="14" font-style="italic" fill="{TENUE}" text-anchor="middle">declara un sexo</text>

    <!-- relacion nivel_educativo 1:M persona -->
    <path d="M {x_ent - 14} {y_fk_nivel} H {codo_nivel} V {y_nivel} H {x_sal + 12}"
          fill="none" stroke="{LINEA}" stroke-width="1.8"/>
    {barra_uno(x_sal + 12, y_nivel)}
    {pata_de_gallo(x_ent - 14, y_fk_nivel)}
    <text x="{(x_sal + codo_nivel) / 2}" y="{y_nivel + 30}" font-family="{TIPO}"
          font-size="15" fill="{TENUE}" text-anchor="middle">1 : M</text>
    <text x="{(x_sal + codo_nivel) / 2}" y="{y_nivel + 51}" font-family="{TIPO}"
          font-size="14" font-style="italic" fill="{TENUE}" text-anchor="middle">alcanza
          un nivel educativo</text>
    """

    leyenda = f"""
    <g font-family="{TIPO}" font-size="14.5">
      <text x="90" y="{alto_lienzo - 34}" font-weight="bold" fill="{TINTA}">Convenciones:</text>
      <text x="212" y="{alto_lienzo - 34}" font-weight="bold" fill="{ACENTO}">PK</text>
      <text x="240" y="{alto_lienzo - 34}" fill="{TENUE}">clave primaria (subrayada)</text>
      <text x="432" y="{alto_lienzo - 34}" font-weight="bold" fill="{ACENTO_FK}">FK</text>
      <text x="460" y="{alto_lienzo - 34}" fill="{TENUE}">clave ajena</text>
      <text x="552" y="{alto_lienzo - 34}" font-weight="bold" fill="{TENUE}">AK</text>
      <text x="582" y="{alto_lienzo - 34}" fill="{TENUE}">clave alternativa (UNIQUE)</text>
      <text x="778" y="{alto_lienzo - 34}" fill="{TENUE}">·  cardinalidad en notacion de pata de gallo</text>
    </g>
    """

    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{ancho_lienzo}"
     height="{alto_lienzo}" viewBox="0 0 {ancho_lienzo} {alto_lienzo}">
  <rect width="{ancho_lienzo}" height="{alto_lienzo}" fill="#ffffff"/>
  <text x="{ancho_lienzo / 2}" y="52" font-family="{TIPO}" font-size="25"
        font-weight="bold" fill="{TINTA}" text-anchor="middle">Modelo relacional en tercera forma normal</text>
  <text x="{ancho_lienzo / 2}" y="78" font-family="{TIPO}" font-size="15.5"
        fill="{TENUE}" text-anchor="middle">Base de datos encuesta_socioeconomica  ·  MySQL 8.0</text>
  {conectores}
  {svg_sexo}
  {svg_nivel}
  {svg_persona}
  {leyenda}
</svg>"""


# =====================================================================
#  FIGURA 2 - Proceso de normalizacion
# =====================================================================
def figura_proceso() -> str:
    ancho_lienzo, alto_lienzo = 1360, 480
    svg = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{ancho_lienzo}" '
        f'height="{alto_lienzo}" viewBox="0 0 {ancho_lienzo} {alto_lienzo}">',
        f'<rect width="{ancho_lienzo}" height="{alto_lienzo}" fill="#ffffff"/>',
        f'<text x="{ancho_lienzo / 2}" y="48" font-family="{TIPO}" font-size="25" '
        f'font-weight="bold" fill="{TINTA}" text-anchor="middle">'
        f'Proceso de normalizacion aplicado al conjunto de datos</text>',
        f'<text x="{ancho_lienzo / 2}" y="74" font-family="{TIPO}" font-size="15.5" '
        f'fill="{TENUE}" text-anchor="middle">Enfoque de analisis: de la relacion universal '
        f'a la tercera forma normal</text>',
    ]

    etapas = [
        ("R0  ·  Relacion universal",
         "stg_encuesta (id, edad, nivel_edu,\ningreso_mensual, sex, anios_esc)",
         "10.280 filas  ·  1 tabla",
         "Copia literal de data.xlsx"),
        ("1FN  y  2FN",
         "Atributos atomicos, sin grupos\nrepetitivos; clave primaria simple",
         "Se cumplen  ·  verificado",
         "Toda DF respecto a id es completa"),
        ("Analisis de DF  ·  3FN",
         "id -> nivel_edu -> {orden,\nanios_min, anios_max}",
         "Dependencia transitiva",
         "nivel_edu es determinante no clave"),
        ("Modelo en 3FN",
         "sexo  +  nivel_educativo\n+  persona",
         "3 tablas  ·  2 claves ajenas",
         "Redundancia categorica: -92,39 %"),
    ]

    caja_w, caja_h, sep = 290, 250, 60
    inicio_x = (ancho_lienzo - (caja_w * 4 + sep * 3)) / 2
    caja_y = 140

    for indice, (titulo, cuerpo, metrica, nota) in enumerate(etapas):
        x = inicio_x + indice * (caja_w + sep)
        destacada = indice == 3
        relleno = "#eef4f7" if destacada else "#ffffff"
        borde = CAB_HECHOS if destacada else LINEA
        grosor = 2.2 if destacada else 1.5

        svg.append(
            f'<rect x="{x}" y="{caja_y}" width="{caja_w}" height="{caja_h}" rx="8" '
            f'fill="{relleno}" stroke="{borde}" stroke-width="{grosor}"/>'
        )
        svg.append(
            f'<rect x="{x}" y="{caja_y}" width="{caja_w}" height="6" rx="3" '
            f'fill="{CAB_HECHOS if destacada else CAB_CATALOGO}"/>'
        )
        svg.append(
            f'<text x="{x + caja_w / 2}" y="{caja_y + 40}" font-family="{TIPO}" '
            f'font-size="17.5" font-weight="bold" fill="{TINTA}" text-anchor="middle">{titulo}</text>'
        )
        for linea_i, linea in enumerate(cuerpo.split("\n")):
            svg.append(
                f'<text x="{x + caja_w / 2}" y="{caja_y + 76 + linea_i * 22}" '
                f'font-family="{TIPO}" font-size="14.5" fill="{TENUE}" '
                f'text-anchor="middle">{linea.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")}</text>'
            )
        svg.append(
            f'<line x1="{x + 30}" y1="{caja_y + 150}" x2="{x + caja_w - 30}" '
            f'y2="{caja_y + 150}" stroke="#dde5ea" stroke-width="1.2"/>'
        )
        svg.append(
            f'<text x="{x + caja_w / 2}" y="{caja_y + 180}" font-family="{TIPO}" '
            f'font-size="16" font-weight="bold" fill="{ACENTO if indice == 2 else CAB_HECHOS}" '
            f'text-anchor="middle">{metrica}</text>'
        )
        for linea_i, linea in enumerate(_partir(nota, 34)):
            svg.append(
                f'<text x="{x + caja_w / 2}" y="{caja_y + 208 + linea_i * 19}" '
                f'font-family="{TIPO}" font-size="13.5" font-style="italic" '
                f'fill="{TENUE}" text-anchor="middle">{linea}</text>'
            )

        if indice < 3:
            flecha_x = x + caja_w + 10
            medio = caja_y + caja_h / 2
            svg.append(
                f'<path d="M {flecha_x} {medio} H {flecha_x + sep - 26}" '
                f'stroke="{CAB_HECHOS}" stroke-width="2.4" fill="none"/>'
            )
            svg.append(
                f'<path d="M {flecha_x + sep - 26} {medio} l -11 -7 v 14 Z" '
                f'fill="{CAB_HECHOS}"/>'
            )

    svg.append(
        f'<text x="{ancho_lienzo / 2}" y="{alto_lienzo - 40}" font-family="{TIPO}" '
        f'font-size="14.5" fill="{TENUE}" text-anchor="middle">'
        f'La descomposicion es sin perdida de informacion: la reunion natural de las tres '
        f'relaciones reproduce R0 con huella MD5 identica.</text>'
    )
    svg.append("</svg>")
    return "\n".join(svg)


def _partir(texto, ancho):
    """Divide un texto en lineas de a lo sumo 'ancho' caracteres."""
    palabras, lineas, actual = texto.split(), [], ""
    for palabra in palabras:
        if len(actual) + len(palabra) + 1 <= ancho:
            actual = f"{actual} {palabra}".strip()
        else:
            lineas.append(actual)
            actual = palabra
    if actual:
        lineas.append(actual)
    return lineas


def exportar(svg: str, nombre: str, escala: float = 2.0) -> None:
    ruta_svg = DESTINO / f"{nombre}.svg"
    ruta_png = DESTINO / f"{nombre}.png"
    ruta_svg.write_text(svg, encoding="utf-8")
    cairosvg.svg2png(bytestring=svg.encode("utf-8"),
                     write_to=str(ruta_png), scale=escala)
    print(f"  {ruta_png.relative_to(RAIZ)}  ({ruta_png.stat().st_size / 1024:.0f} KB)")


def main() -> None:
    DESTINO.mkdir(exist_ok=True)
    print("Generando figuras del informe:")
    exportar(figura_modelo_3fn(), "figura1_modelo_3fn")
    exportar(figura_proceso(), "figura2_proceso_normalizacion")
    print("Listo.")


if __name__ == "__main__":
    main()
