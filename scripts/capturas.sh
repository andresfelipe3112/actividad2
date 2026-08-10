#!/usr/bin/env bash
# ---------------------------------------------------------------------
#  Ejecuta, una por una, las operaciones que deben quedar registradas
#  como capturas de pantalla en el informe.
#
#  Uso:
#     ./scripts/capturas.sh          -> muestra la lista
#     ./scripts/capturas.sh 3        -> ejecuta la operacion 3 y espera
#                                       a que tomes la captura
#
#  Guarda cada imagen en evidencias/ con el nombre que el guion indica
#  y, al terminar, ejecuta:  python3 scripts/genera_informe.py
# ---------------------------------------------------------------------
set -uo pipefail

cd "$(dirname "$0")/.."
DB="./scripts/db.sh"
PY="./scripts/py"          # resuelve un Python que tenga las dependencias

titulo() {
    printf '\n'
    printf '=%.0s' {1..78}; printf '\n'
    printf '  CAPTURA %s  ->  guardala como  evidencias/%s\n' "$1" "$2"
    printf '  %s\n' "$3"
    printf '=%.0s' {1..78}; printf '\n\n'
}

# Reconstruye el modelo en 3FN a partir de la relacion universal, sin
# mostrar salida. Deja el error de digitacion 'Prrimaria completa' tal
# como viene en la fuente.
preparar_pristino() {
    $DB < sql/05_modelo_3fn.sql   > /dev/null 2>&1
    $DB < sql/06_migracion_a_3fn.sql > /dev/null 2>&1
}

# Igual que la anterior, pero aplicando ademas la correccion de calidad.
# Es el estado definitivo de la base de datos.
preparar_final() {
    preparar_pristino
    $DB < sql/08_correccion_calidad.sql > /dev/null 2>&1
}

case "${1:-lista}" in

1)  titulo 1 "captura1_carga_datos.png" \
        "Perfilado del dataset y carga de los 10.280 registros con db_load.py"
    $PY scripts/db_load.py
    ;;

2)  titulo 2 "captura2_verificacion_1fn_2fn.png" \
        "Verificacion de la primera y la segunda forma normal"
    $DB < sql/03_verificacion_1fn_2fn.sql 2>&1 | grep -v "Using a password"
    ;;

3)  titulo 3 "captura3_dependencias_funcionales.png" \
        "Prueba de dependencias funcionales (va en el CUERPO del informe)"
    $DB < sql/04_analisis_dependencias_3fn.sql 2>&1 \
        | grep -v "Using a password" | sed -n '1,46p'
    ;;

4)  titulo 4 "captura4_modelo_y_migracion.png" \
        "Creacion del modelo en 3FN y migracion de los datos"
    $DB < sql/05_modelo_3fn.sql 2>&1 | grep -v "Using a password"
    $DB -e "USE encuesta_socioeconomica; SHOW FULL TABLES;" 2>&1 | grep -v "Using a password"
    $DB < sql/06_migracion_a_3fn.sql 2>&1 | grep -v "Using a password" | sed -n '1,34p'
    ;;

5)  preparar_pristino          # la prueba exige el dato tal como viene de la fuente
    titulo 5 "captura5_sin_perdida.png" \
        "Descomposicion sin perdida: huella MD5 identica y redundancia"
    $DB < sql/07_verificacion_sin_perdida.sql 2>&1 \
        | grep -v "Using a password" | sed -n '1,44p'
    ;;

6)  preparar_pristino          # hay que partir del error para poder corregirlo
    titulo 6 "captura6_correccion_anomalia.png" \
        "Anomalia de modificacion: 1.823 filas frente a 1"
    $DB < sql/08_correccion_calidad.sql 2>&1 \
        | grep -v "Using a password" | sed -n '1,40p'
    ;;

7)  preparar_final
    titulo 7 "captura7_diccionario_claves.png" \
        "Claves primarias, alternativas, ajenas y restricciones CHECK"
    $DB < sql/09_diccionario_y_claves.sql 2>&1 \
        | grep -v "Using a password" | sed -n '48,120p'
    ;;

8)  preparar_final
    titulo 8 "captura8_pruebas_integridad.png" \
        "Pruebas negativas: los cinco errores son el resultado esperado"
    $DB --force < sql/10_pruebas_integridad.sql 2>&1 | grep -v "Using a password"
    ;;

9)  preparar_final
    titulo 9 "captura9_consultas_analiticas.png" \
        "Explotacion de la base normalizada mediante reuniones"
    $DB < sql/11_consultas_analiticas.sql 2>&1 \
        | grep -v "Using a password" | sed -n '1,40p'
    ;;

10) titulo 10 "captura10_repositorio_local.png" \
        "Repositorio local: contenido y registro de versiones"
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    printf '\n'
    git -c core.pager=cat log --oneline --stat | head -32
    ;;

*)  cat <<'FIN'

  CAPTURAS DE PANTALLA DEL INFORME
  --------------------------------
  Ejecuta  ./scripts/capturas.sh N  y toma la captura de la terminal.

    1   Carga de los 10.280 registros con db_load.py
    2   Verificacion de 1FN y 2FN
    3   Dependencias funcionales   <-- va en el CUERPO del informe
    4   Modelo en 3FN y migracion
    5   Descomposicion sin perdida (huella MD5)
    6   Anomalia de modificacion: 1.823 filas frente a 1
    7   Claves primarias, ajenas y restricciones CHECK
    8   Pruebas negativas de integridad
    9   Consultas analiticas
   10   Repositorio local

  Al terminar:  ./scripts/py scripts/genera_informe.py

FIN
    ;;
esac
