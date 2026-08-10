#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
=======================================================================
 ACTIVIDAD 3 - ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION
 genera_informe.py - Construye el informe en formato Word

 Formato exigido por la actividad:
   * Tipo de letra Times New Roman, 12 puntos
   * Interlineado 1.5
   * Extension de 5 a 6 paginas, sin contar portada ni bibliografia

 Las capturas de pantalla se toman de la carpeta evidencias/. Si alguna
 no existe todavia, se inserta un marcador visible en su lugar para que
 el documento pueda revisarse antes de tenerlas todas.

 Uso:
     python3 scripts/genera_informe.py
=======================================================================
"""

from pathlib import Path

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
EVIDENCIAS = RAIZ / "evidencias"
DIAGRAMAS = RAIZ / "diagramas"
DESTINO = RAIZ / "entregable" / "Informe_Normalizacion_Andres_Pinilla.docx"

FUENTE = "Times New Roman"
TAM = Pt(12)
GRIS = RGBColor(0x44, 0x44, 0x44)
ANCHO_FIG = 12.8          # centimetros: ancho de las figuras del cuerpo
ALTO_MAX_FIG = 6.5        # centimetros: alto maximo de una figura del cuerpo
ALTO_MAX_ANEXO = 12.0     # centimetros: alto maximo de una figura del anexo

# Captura insertada en el cuerpo del informe: es la que sostiene el
# argumento central del ejercicio.
CAPTURA_DF = "captura3_dependencias_funcionales.png"

# Capturas agrupadas en el anexo de evidencias.
CAPTURAS_ANEXO = [
    ("captura1_carga_datos.png",
     "Perfilado del conjunto de datos y carga de los 10.280 registros con db_load.py"),
    ("captura2_verificacion_1fn_2fn.png",
     "Verificacion de la primera y la segunda forma normal"),
    ("captura4_modelo_y_migracion.png",
     "Creacion del modelo en 3FN y migracion de los datos"),
    ("captura5_sin_perdida.png",
     "Verificacion de la descomposicion sin perdida: huella MD5 identica"),
    ("captura6_correccion_anomalia.png",
     "Correccion de la anomalia de modificacion: 1.823 filas frente a 1"),
    ("captura7_diccionario_claves.png",
     "Diccionario de datos, claves primarias, alternativas y ajenas"),
    ("captura8_pruebas_integridad.png",
     "Pruebas negativas de integridad rechazadas por el gestor"),
    ("captura9_consultas_analiticas.png",
     "Explotacion de la base de datos normalizada mediante reuniones"),
    ("captura10_repositorio_local.png",
     "Repositorio local con la base de datos y los guiones de la actividad"),
]


# ---------------------------------------------------------------------
#  Utilidades de formato
# ---------------------------------------------------------------------
def configurar_documento(doc: Document) -> None:
    """Aplica el formato exigido: Times New Roman 12 e interlineado 1.5."""
    normal = doc.styles["Normal"]
    normal.font.name = FUENTE
    normal.font.size = TAM
    normal.element.rPr.rFonts.set(qn("w:eastAsia"), FUENTE)
    normal.element.rPr.rFonts.set(qn("w:cs"), FUENTE)

    formato = normal.paragraph_format
    formato.line_spacing = 1.5
    formato.space_after = Pt(4)
    formato.space_before = Pt(0)
    formato.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

    for nombre, tamano, espacio_antes in (
        ("Heading 1", 13, 10),
        ("Heading 2", 12, 8),
    ):
        estilo = doc.styles[nombre]
        estilo.font.name = FUENTE
        estilo.font.size = Pt(tamano)
        estilo.font.bold = True
        estilo.font.italic = False
        estilo.font.color.rgb = RGBColor(0x00, 0x00, 0x00)
        estilo.element.rPr.rFonts.set(qn("w:eastAsia"), FUENTE)
        estilo.paragraph_format.line_spacing = 1.5
        estilo.paragraph_format.space_before = Pt(espacio_antes)
        estilo.paragraph_format.space_after = Pt(4)
        estilo.paragraph_format.keep_with_next = True

    for seccion in doc.sections:
        seccion.top_margin = Cm(2.54)
        seccion.bottom_margin = Cm(2.54)
        seccion.left_margin = Cm(2.54)
        seccion.right_margin = Cm(2.54)


def numerar_paginas(doc: Document) -> None:
    """Inserta el numero de pagina centrado en el pie."""
    parrafo_pie = doc.sections[0].footer.paragraphs[0]
    parrafo_pie.alignment = WD_ALIGN_PARAGRAPH.CENTER
    ejecucion = parrafo_pie.add_run()
    ejecucion.font.name = FUENTE
    ejecucion.font.size = Pt(10)

    inicio = OxmlElement("w:fldChar")
    inicio.set(qn("w:fldCharType"), "begin")
    instruccion = OxmlElement("w:instrText")
    instruccion.set(qn("xml:space"), "preserve")
    instruccion.text = "PAGE"
    fin = OxmlElement("w:fldChar")
    fin.set(qn("w:fldCharType"), "end")
    for elemento in (inicio, instruccion, fin):
        ejecucion._r.append(elemento)


def parrafo(doc, texto, sangria=True):
    p = doc.add_paragraph(texto)
    if sangria:
        p.paragraph_format.first_line_indent = Cm(1.25)
    return p


def enriquecido(doc, fragmentos, sangria=True):
    """Parrafo con fragmentos en negrita ('n') o cursiva ('c')."""
    p = doc.add_paragraph()
    if sangria:
        p.paragraph_format.first_line_indent = Cm(1.25)
    for texto, estilo in fragmentos:
        ejecucion = p.add_run(texto)
        ejecucion.bold = "n" in estilo
        ejecucion.italic = "c" in estilo
    return p


def vineta(doc, fragmentos):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.line_spacing = 1.5
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.left_indent = Cm(0.9)
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    for texto, estilo in fragmentos:
        ejecucion = p.add_run(texto)
        ejecucion.font.name = FUENTE
        ejecucion.font.size = TAM
        ejecucion.bold = "n" in estilo
        ejecucion.italic = "c" in estilo
    return p


def codigo(doc, lineas):
    """Bloque monoespaciado para relaciones y dependencias funcionales."""
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.9)
    p.paragraph_format.line_spacing = 1.0
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(6)
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    for indice, linea in enumerate(lineas):
        ejecucion = p.add_run(("\n" if indice else "") + linea)
        ejecucion.font.name = "Consolas"
        ejecucion.font.size = Pt(10)
    return p


def leyenda(doc, etiqueta, texto):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.line_spacing = 1.0
    p.paragraph_format.space_before = Pt(2)
    p.paragraph_format.space_after = Pt(8)
    fuerte = p.add_run(f"{etiqueta}. ")
    fuerte.bold = True
    fuerte.font.size = Pt(10)
    fuerte.font.name = FUENTE
    resto = p.add_run(texto)
    resto.font.size = Pt(10)
    resto.font.name = FUENTE
    resto.font.color.rgb = GRIS
    return p


def imagen(doc, ruta: Path, etiqueta, titulo, ancho_cm=ANCHO_FIG, alto_max_cm=ALTO_MAX_FIG):
    """Inserta una imagen centrada con su leyenda, o un marcador si falta.

    Las capturas de terminal tienen proporciones muy dispares: unas son
    verticales y otras muy alargadas. Para que ninguna desborde la caja de
    texto, se escala al ancho indicado salvo que ello supere el alto
    maximo, caso en el cual manda el alto.
    """
    if ruta.exists():
        ancho_px, alto_px = Image.open(ruta).size
        proporcion = ancho_px / alto_px
        ancho_final = min(ancho_cm, alto_max_cm * proporcion)

        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(6)
        p.paragraph_format.space_after = Pt(0)
        p.add_run().add_picture(str(ruta), width=Cm(ancho_final))
    else:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(8)
        p.paragraph_format.space_after = Pt(8)
        marca = p.add_run(f"[ PENDIENTE: insertar aqui la captura  {ruta.name} ]")
        marca.bold = True
        marca.font.size = Pt(11)
        marca.font.color.rgb = RGBColor(0xB0, 0x00, 0x00)
        _recuadrar(p)
    leyenda(doc, etiqueta, titulo)


def _recuadrar(p):
    pPr = p._p.get_or_add_pPr()
    bordes = OxmlElement("w:pBdr")
    for lado in ("top", "left", "bottom", "right"):
        borde = OxmlElement(f"w:{lado}")
        borde.set(qn("w:val"), "dashed")
        borde.set(qn("w:sz"), "8")
        borde.set(qn("w:space"), "6")
        borde.set(qn("w:color"), "B00000")
        bordes.append(borde)
    pPr.append(bordes)


def tabla(doc, encabezados, filas, anchos_cm=None):
    t = doc.add_table(rows=1, cols=len(encabezados))
    t.style = "Table Grid"
    t.alignment = WD_TABLE_ALIGNMENT.CENTER

    for celda, texto in zip(t.rows[0].cells, encabezados):
        celda.text = ""
        p = celda.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.line_spacing = 1.0
        p.paragraph_format.space_after = Pt(1)
        p.paragraph_format.space_before = Pt(1)
        ejecucion = p.add_run(texto)
        ejecucion.bold = True
        ejecucion.font.name = FUENTE
        ejecucion.font.size = Pt(9.5)
        _sombrear(celda, "DCE4EA")

    for fila in filas:
        celdas = t.add_row().cells
        for indice, (celda, texto) in enumerate(zip(celdas, fila)):
            celda.text = ""
            p = celda.paragraphs[0]
            p.alignment = (WD_ALIGN_PARAGRAPH.LEFT if indice == 0
                           else WD_ALIGN_PARAGRAPH.CENTER)
            p.paragraph_format.line_spacing = 1.0
            p.paragraph_format.space_after = Pt(1)
            p.paragraph_format.space_before = Pt(1)
            ejecucion = p.add_run(texto)
            ejecucion.font.name = FUENTE
            ejecucion.font.size = Pt(9.5)

    if anchos_cm:
        for fila in t.rows:
            for celda, ancho in zip(fila.cells, anchos_cm):
                celda.width = Cm(ancho)
    return t


def _sombrear(celda, color_hex):
    sombreado = OxmlElement("w:shd")
    sombreado.set(qn("w:val"), "clear")
    sombreado.set(qn("w:fill"), color_hex)
    celda._tc.get_or_add_tcPr().append(sombreado)


def salto_de_pagina(doc):
    doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


# =====================================================================
#  Contenido del informe
# =====================================================================
def portada(doc):
    for _ in range(4):
        doc.add_paragraph()

    for texto, tamano, negrita in (
        ("ANALISIS DE DATOS: EJERCICIO DE NORMALIZACION", 16, True),
        ("Normalizacion hasta la tercera forma normal de un conjunto de datos "
         "socioeconomicos en MySQL", 12, False),
    ):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.first_line_indent = Cm(0)
        p.paragraph_format.space_after = Pt(14)
        ejecucion = p.add_run(texto)
        ejecucion.bold = negrita
        ejecucion.font.size = Pt(tamano)
        ejecucion.font.name = FUENTE

    for _ in range(6):
        doc.add_paragraph()

    for texto, negrita in (
        ("Andres Felipe Pinilla Meneses", True),
        ("", False),
        ("Actividad 3", False),
        ("Diseno y programacion de bases de datos relacionales", False),
        ("", False),
        ("Docente tutor del curso", False),
        ("", False),
        ("9 de agosto de 2026", False),
    ):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.first_line_indent = Cm(0)
        p.paragraph_format.space_after = Pt(3)
        ejecucion = p.add_run(texto)
        ejecucion.bold = negrita
        ejecucion.font.size = TAM
        ejecucion.font.name = FUENTE

    salto_de_pagina(doc)


def introduccion(doc):
    doc.add_heading("1. Introduccion", level=1)

    parrafo(doc,
        "Este informe documenta el procesamiento del conjunto de datos data.xlsx del repositorio "
        "Data_set_TEC_UMD —10.280 registros con seis atributos sobre edad, nivel educativo, "
        "ingreso mensual, sexo y anios de escolaridad— para aplicar la teoria de la "
        "normalizacion, eliminar redundancias y establecer relaciones. El trabajo se realizo "
        "sobre un servidor MySQL 8.0.46 mediante sentencias SQL y guiones en Python. El criterio "
        "que lo guio fue no dar por supuesta ninguna dependencia funcional: todas se comprobaron "
        "con consultas sobre los registros reales, incluidas las que, contra lo esperable, no se "
        "cumplen.", sangria=False)


def marco(doc):
    doc.add_heading("2. Fundamentacion teorica", level=1)

    doc.add_heading("2.1. Como la normalizacion optimiza una base de datos", level=2)

    enriquecido(doc, [
        ("Martinez Lopez y Gallegos Ruiz (2017) sintetizan los objetivos de la normalizacion "
         "en tres: ", ""),
        ("minimizar la redundancia", "n"),
        (", ", ""),
        ("minimizar el mantenimiento", "n"),
        (" y ", ""),
        ("disminuir los problemas de actualizacion", "n"),
        (" (p. 78). La optimizacion no es, por tanto, solo cuestion de espacio: es sobre todo "
         "cuestion de integridad y de costo de mantenimiento.", ""),
    ], sangria=False)

    parrafo(doc,
        "El mecanismo se entiende observando lo que ocurre cuando no se normaliza. Agrupar toda la "
        "informacion en una sola tabla provoca tres anomalias (pp. 117-118): la de insercion "
        "impide registrar una entidad que aun no tenga hechos asociados; la de modificacion "
        "aparece cuando un mismo hecho esta en muchas filas, y corregirlo en unas y no en otras "
        "deja la base inconsistente; la de eliminacion borra la informacion descriptiva que solo "
        "esas filas sostenian. La normalizacion ataca la causa comun de las tres: el "
        "almacenamiento repetido de un mismo hecho. Al descomponer la relacion para que cada hecho "
        "se registre una sola vez, la inconsistencia deja de ser posible por construccion. Los "
        "autores advierten, eso si, que al avanzar el proceso las relaciones se fragmentan, de "
        "modo que lo natural suele ser llegar hasta la 3FN (p. 88).")

    doc.add_heading("2.2. Procedimientos para normalizar una base de datos relacional",
                    level=2)

    parrafo(doc,
        "El procedimiento parte de la dependencia funcional. Segun la definicion de Codd que "
        "recogen los autores, B es funcionalmente dependiente de A si para cada valor de A existe "
        "un valor de B, y solo uno, asociado con el (p. 79). De ahi se derivan la dependencia "
        "completa, cuando B no depende de ningun subconjunto propio de A, y la transitiva, cuando "
        "A determina B y B determina C siendo B un atributo no clave (p. 80). Sobre esa base, los "
        "pasos son:", sangria=False)

    vineta(doc, [("1FN. ", "n"),
        ("Comprobar que todos los atributos sean atomicos, es decir, que ninguno tenga por "
         "dominio un conjunto (p. 82).", "")])

    vineta(doc, [("2FN. ", "n"),
        ("Verificar que cada atributo no clave dependa de forma funcional completa de la clave "
         "primaria (p. 84).", "")])

    vineta(doc, [("3FN. ", "n"),
        ("Eliminar las dependencias transitivas entre la clave primaria y los atributos que no "
         "participen en una clave alternativa; el determinante intermedio pasa a ser clave "
         "primaria de una relacion nueva (p. 85).", "")])

    vineta(doc, [("Verificacion. ", "n"),
        ("Comprobar que la reunion natural de las relaciones resultantes reproduce la relacion "
         "original, propiedad que los autores llaman dependencia funcional de combinacion "
         "(p. 81).", "")])

    parrafo(doc,
        "Se adopto el enfoque de analisis —entender la realidad como una unica tupla con "
        "multiples y heterogeneos campos a la que se aplican en fases progresivas las reglas de "
        "normalizacion (p. 119)— porque la hoja de calculo entregada es esa relacion universal "
        "de partida.")


def datos_y_carga(doc):
    doc.add_heading("3. Conjunto de datos, diseno y carga", level=1)

    parrafo(doc,
        "Antes de disenar nada se perfilo la hoja de calculo para conocer el dominio real de "
        "cada atributo (Tabla 1).", sangria=False)

    leyenda(doc, "Tabla 1", "Perfilado de los seis atributos de data.xlsx (10.280 registros)")
    tabla(doc,
        ["Atributo", "Tipo", "Distintos", "Nulos", "Dominio observado"],
        [["id", "Entero", "10.280", "0", "1 a 10.280, sin duplicados"],
         ["edad", "Entero", "80", "0", "12 a 98 anios"],
         ["nivel_edu", "Texto", "4", "0", "4 categorias educativas"],
         ["ingreso_mensual", "Entero", "477", "0", "1.000 a 81.000"],
         ["sex", "Texto", "2", "0", "Hombre, Mujer"],
         ["anios_esc", "Entero", "23", "0", "0 a 22 anios"]],
        anchos_cm=[3.4, 1.9, 2.2, 1.4, 6.2])

    enriquecido(doc, [
        ("Dos hallazgos orientaron el diseno. Primero, ", ""),
        ("redundancia masiva", "n"),
        (": nivel_edu y sex tienen 4 y 2 valores distintos pero se almacenan 10.280 veces cada "
         "uno, ocupando entre ambos 271.254 bytes para expresar apenas seis valores diferentes. "
         "Segundo, ", ""),
        ("un error de digitacion en la fuente", "n"),
        (": la categoria 'Prrimaria completa' aparece con la letra r duplicada en 1.823 "
         "registros. No es un detalle anecdotico, sino la anomalia de modificacion "
         "materializada en el insumo, y permite medir el beneficio de normalizar con datos "
         "reales. No hay valores nulos, lo que permitio declarar todos los atributos NOT NULL.",
         ""),
    ], sangria=False)

    parrafo(doc,
        "Se creo la base de datos encuesta_socioeconomica con motor InnoDB, el unico de MySQL que "
        "soporta claves ajenas y transacciones. Conforme al enfoque de analisis, el primer objeto "
        "creado fue la relacion universal, copia literal de la hoja de calculo:")

    codigo(doc, ["R0 = stg_encuesta (id, edad, nivel_edu, ingreso_mensual, sex, anios_esc)"])

    enriquecido(doc, [
        ("Al conservarse intacta hasta el final, sirve de testigo para demostrar que la "
         "descomposicion no perdio informacion. La carga se hizo con el db_load.py que la "
         "actividad senala como insumo, el cual no podia ejecutarse tal como venia: se conectaba a "
         "SQLite en lugar de MySQL, leia un datos.csv inexistente y recorria el lector del archivo "
         "despues de cerrarlo, por lo que nunca habria insertado una fila. La version adaptada "
         "conserva su intencion, perfila los datos, ", ""),
        ("genera las sentencias SQL de carga", "n"),
        (" —21 INSERT multi-fila de hasta 500 tuplas— y las ejecuta en una transaccion.", ""),
    ], sangria=False)


def normalizacion(doc):
    doc.add_heading("4. Proceso de normalizacion", level=1)

    enriquecido(doc, [
        ("Primera y segunda forma normal. ", "n"),
        ("La atomicidad se comprobo buscando separadores de lista en los atributos de texto con "
         "una expresion regular: cero filas contienen varios valores en una celda. No hay grupos "
         "repetitivos y la clave id es valida —10.280 filas frente a 10.280 valores distintos, sin "
         "nulos—, luego R0 esta en 1FN. Esa clave consta de un unico atributo, y un conjunto de un "
         "solo elemento no admite subconjuntos propios no vacios: toda dependencia respecto a ella "
         "es necesariamente completa, el razonamiento que los autores aplican a Pedidos en su "
         "Ejemplo 3.8 (p. 84). Se verifico ademas que ningun id determina mas de un valor de los "
         "atributos restantes. R0 esta en 2FN.", ""),
    ], sangria=False)

    enriquecido(doc, [
        ("Tercera forma normal. ", "n"),
        ("El metodo de prueba se deriva de la definicion de Codd: para comprobar si X determina "
         "Y basta agrupar por X y contar los valores distintos de Y; si algun grupo presenta mas "
         "de uno, la dependencia no se cumple. La hipotesis mas plausible era que los anios de "
         "escolaridad determinaran el nivel educativo, y la prueba la descarta: tres valores de "
         "anios_esc corresponden a mas de un nivel porque los rangos se solapan. Con 9 anios hay "
         "personas en primaria completa y en secundaria completa —3.401 registros afectados—; "
         "con 12 y 13 el solapamiento se da entre secundaria y medio superior. Ninguna de las "
         "cinco dependencias evaluadas entre atributos no clave se cumple (Figura 1).", ""),
    ], sangria=False)

    imagen(doc, EVIDENCIAS / CAPTURA_DF, "Figura 1",
           "Prueba empirica de las dependencias funcionales sobre los 10.280 registros")

    enriquecido(doc, [
        ("El resultado obliga a una conclusion intermedia: ", ""),
        ("entre los atributos tal como aparecen en R0 no hay dependencias transitivas, luego R0 "
         "esta tecnicamente en 3FN", "n"),
        (". Y aun asi, como mostro el perfilado, no esta libre de redundancia ni de anomalias. No "
         "hay contradiccion: las formas normales garantizan la ausencia de dependencias "
         "problematicas entre los atributos ", ""),
        ("presentes", "c"),
        (" en la relacion, no la ausencia de redundancia originada por un analisis de requisitos "
         "incompleto.", ""),
    ], sangria=False)

    parrafo(doc,
        "Y ese analisis si estaba incompleto. El nivel educativo no es un rotulo de texto: es una "
        "entidad con atributos propios, tres de los cuales se derivan del propio conjunto de datos "
        "mediante funciones de agregacion: el orden del nivel en la progresion educativa y los "
        "anios de escolaridad minimos y maximos que le corresponden. Al completar el diseno con "
        "ellos se obtiene la relacion ampliada R0', donde las cuatro dependencias que forman la "
        "transitividad se cumplen sin un solo incumplimiento y nivel_edu no es clave candidata, "
        "pues sus 4 valores se reparten entre 10.280 tuplas:")

    codigo(doc, [
        "id  ->  nivel_edu  ->  {orden_nivel, anios_min_nivel, anios_max_nivel}",
        " A          B                             C"])

    parrafo(doc,
        "Es la forma del Ejemplo 3.10 del libro, donde Numero_Pedido determina Codigo_Cliente y "
        "este el nombre y telefono del cliente (p. 85). Los atributos C se trasladaron a una "
        "relacion nueva con clave primaria B, y B se conservo en la original como clave ajena. "
        "Igual se procedio con sex.")


def modelo(doc):
    doc.add_heading("5. Modelo resultante, claves primarias y claves ajenas", level=1)

    imagen(doc, DIAGRAMAS / "figura1_modelo_3fn.png", "Figura 2",
           "Modelo relacional en tercera forma normal, con sus claves y cardinalidades")

    leyenda(doc, "Tabla 2", "Claves del modelo en tercera forma normal")
    tabla(doc,
        ["Relacion", "Tipo", "Filas", "Clave primaria", "Claves alternativas", "Claves ajenas"],
        [["sexo", "Catalogo", "2", "id_sexo", "descripcion", "—"],
         ["nivel_educativo", "Catalogo", "4", "id_nivel", "nombre_nivel, orden", "—"],
         ["persona", "Hechos", "10.280", "id_persona", "—", "id_sexo, id_nivel"]],
        anchos_cm=[3.0, 1.8, 1.6, 2.4, 3.4, 2.9])

    parrafo(doc,
        "Las claves primarias de los catalogos son sustitutas: se prefirio un entero de un byte "
        "antes que el texto descriptivo, y no solo por el ahorro de espacio. Si nombre_nivel fuese "
        "la clave primaria, corregir el error de digitacion obligaria a propagar el cambio a las "
        "1.823 filas que lo referencian, reintroduciendo el problema que la normalizacion "
        "pretende eliminar. Los atributos descriptivos se declararon UNIQUE, con lo que son "
        "claves alternativas y no pierden su capacidad de identificar.", sangria=False)

    parrafo(doc,
        "Las dos claves ajenas de persona se declararon ON UPDATE CASCADE y ON DELETE RESTRICT: "
        "la primera propaga un cambio de clave, la segunda impide eliminar un elemento de "
        "catalogo en uso, cerrando la anomalia de eliminacion. Se anadieron cinco restricciones "
        "CHECK de dominio y un comentario por atributo, de modo que el diccionario de datos que el "
        "gestor mantiene en information_schema quede completo (p. 124). Cinco pruebas negativas "
        "disenadas para fallar confirmaron su eficacia: el gestor las rechazo todas con codigos "
        "de error distintos.")


def verificacion(doc):
    doc.add_heading("6. Verificacion de la descomposicion y resultados", level=1)

    parrafo(doc,
        "La descomposicion solo es valida si no pierde informacion. Se reconstruyo la relacion "
        "universal mediante la reunion natural de las tres relaciones y se comparo con el "
        "testigo conservado, con cuatro pruebas independientes: la cardinalidad coincide —10.280 "
        "tuplas en ambas, sin tuplas espurias ni faltantes—; la diferencia simetrica de "
        "conjuntos, calculada con EXCEPT en ambos sentidos, resulta vacia; la comparacion "
        "atributo por atributo arroja cero discrepancias; y, de forma concluyente, la huella MD5 "
        "del contenido completo de ambas relaciones, ordenado por clave primaria, es identica "
        "(Figura 7 del anexo).", sangria=False)

    enriquecido(doc, [
        ("Demostrada la equivalencia, se corrigio el error de digitacion comparando ambos "
         "escenarios de forma controlada: la correccion sobre el diseno plano se aplico en una "
         "transaccion revertida con ROLLBACK, para medir su costo sin alterar el testigo, y la del "
         "diseno normalizado se confirmo con COMMIT. Corregir 'Prrimaria completa' exigio "
         "reescribir ", ""),
        ("1.823 filas en el diseno plano y una sola en el normalizado", "n"),
        (". Las 1.823 personas quedaron corregidas sin modificar un solo registro de la tabla "
         "persona, porque no almacenan el texto sino la clave que apunta a el: el esfuerzo de "
         "mantenimiento paso de crecer con el volumen de datos a ser constante.", ""),
    ], sangria=False)

    leyenda(doc, "Tabla 3", "Resultados de la normalizacion hasta la tercera forma normal")
    tabla(doc,
        ["Indicador", "Diseno plano", "Modelo en 3FN", "Variacion"],
        [["Bytes en atributos categoricos", "271.254", "20.652", "−92,39 %"],
         ["Tamano de los datos en disco", "1.552 KB", "368 KB", "−76,29 %"],
         ["Filas a reescribir para corregir un nivel", "1.823", "1", "−99,95 %"],
         ["Restricciones de integridad declaradas", "1", "13", "+12"],
         ["Tuplas perdidas en la descomposicion", "—", "0", "sin perdida"]],
        anchos_cm=[6.9, 2.7, 2.7, 2.7])

    parrafo(doc,
        "El modelo habilita, ademas, analisis que el diseno plano no permitia expresar: el ingreso "
        "promedio pasa de 4.677 en primaria incompleta a 10.589 en medio superior, y la brecha de "
        "ingreso entre hombres y mujeres se estrecha del 31,34 % al 19,57 % al subir el nivel "
        "educativo.")


def repositorio_y_conclusiones(doc):
    doc.add_heading("7. Repositorio local y conclusiones", level=1)

    parrafo(doc,
        "La base de datos y los artefactos se guardaron en un repositorio local administrado con "
        "Git: los once guiones SQL numerados en orden de ejecucion, los guiones de Python, las "
        "figuras, el respaldo generado con mysqldump —estructura, 10.280 registros, claves ajenas, "
        "restricciones CHECK y comentarios del diccionario de datos— y un README con las "
        "instrucciones para reproducir el ejercicio o restaurarlo desde el respaldo.",
        sangria=False)

    parrafo(doc,
        "La leccion metodologica mas valiosa fue comprobar que la relacion de partida estaba "
        "tecnicamente en 3FN y, a la vez, cargada de redundancia y de anomalias: las formas "
        "normales operan sobre los atributos que la relacion contiene, de modo que si el analisis "
        "de requisitos omitio que el nivel educativo es una entidad con atributos propios, ninguna "
        "forma normal detectara la omision. Verificar las dependencias con consultas en lugar de "
        "suponerlas fue lo que permitio descubrirlo.")

    parrafo(doc,
        "El beneficio quedo medido sobre datos reales y no postulado en abstracto: la redundancia "
        "categorica disminuyo un 92,39 % y corregir el error de la fuente paso de 1.823 filas a "
        "una sola. Ese es el sentido de los tres objetivos que Martinez Lopez y Gallegos Ruiz "
        "atribuyen a la normalizacion: no se trata solo de ahorrar espacio, sino de hacer que la "
        "inconsistencia sea imposible por construccion.")


def referencias(doc):
    salto_de_pagina(doc)
    doc.add_heading("Referencias", level=1)

    fuentes = [
        "Codd, E. F. (1970). A relational model of data for large shared data banks. "
        "Communications of the ACM, 13(6), 377-387. https://doi.org/10.1145/362384.362685",

        "Martinez Lopez, F. J. y Gallegos Ruiz, A. (2017). Programacion de bases de datos "
        "relacionales. RA-MA Editorial. "
        "https://elibro.tecmd.elogim.com/es/ereader/tecmd/106525",

        "Oracle Corporation. (2024). MySQL 8.0 reference manual. "
        "https://dev.mysql.com/doc/refman/8.0/en/",

        "[COMPLETAR: referencia en APA del texto «Diseño de base de datos», capítulo 1, "
        "según la ficha bibliográfica suministrada en el aula.]",
    ]

    for fuente in fuentes:
        p = doc.add_paragraph(fuente)
        p.paragraph_format.first_line_indent = Cm(-1.25)
        p.paragraph_format.left_indent = Cm(1.25)
        p.paragraph_format.space_after = Pt(10)
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT


def anexo(doc):
    salto_de_pagina(doc)
    doc.add_heading("Anexo. Evidencias de ejecucion", level=1)

    parrafo(doc,
        "Se reproduce el esquema del proceso seguido y las capturas de pantalla de las operaciones "
        "ejecutadas sobre el servidor MySQL que no se incluyeron en el cuerpo del informe.",
        sangria=False)

    imagen(doc, DIAGRAMAS / "figura2_proceso_normalizacion.png", "Figura 3",
           "Etapas del proceso de normalizacion aplicado al conjunto de datos",
           14.5, ALTO_MAX_ANEXO)

    for indice, (archivo, titulo) in enumerate(CAPTURAS_ANEXO, start=4):
        imagen(doc, EVIDENCIAS / archivo, f"Figura {indice}", titulo,
               14.5, ALTO_MAX_ANEXO)


def main() -> None:
    EVIDENCIAS.mkdir(exist_ok=True)
    DESTINO.parent.mkdir(exist_ok=True)

    doc = Document()
    configurar_documento(doc)
    numerar_paginas(doc)

    portada(doc)
    introduccion(doc)
    marco(doc)
    datos_y_carga(doc)
    normalizacion(doc)
    modelo(doc)
    verificacion(doc)
    repositorio_y_conclusiones(doc)
    referencias(doc)
    anexo(doc)

    doc.save(DESTINO)

    pendientes = [a for a in (CAPTURA_DF,) if not (EVIDENCIAS / a).exists()]
    pendientes += [a for a, _ in CAPTURAS_ANEXO if not (EVIDENCIAS / a).exists()]

    print(f"Informe generado: {DESTINO.relative_to(RAIZ)} "
          f"({DESTINO.stat().st_size / 1024:.0f} KB)")
    if pendientes:
        print(f"\nCapturas pendientes ({len(pendientes)}). Guardalas en evidencias/ "
              f"con estos nombres y vuelve a ejecutar este guion:")
        for archivo in pendientes:
            print(f"  - {archivo}")
    else:
        print("Todas las capturas estan incorporadas.")


if __name__ == "__main__":
    main()
