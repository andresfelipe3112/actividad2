#!/usr/bin/env bash
# ---------------------------------------------------------------------
#  Atajo para invocar el cliente mysql contra el servidor de la actividad.
#
#  Uso:
#     ./scripts/db.sh                       -> sesion interactiva
#     ./scripts/db.sh < sql/01_....sql      -> ejecuta un script
#     ./scripts/db.sh -e "SELECT ...;"      -> ejecuta una sentencia
# ---------------------------------------------------------------------
set -euo pipefail

MYSQL_BIN="/usr/local/opt/mysql-client/bin/mysql"
[ -x "$MYSQL_BIN" ] || MYSQL_BIN="$(command -v mysql)"

exec "$MYSQL_BIN" \
    --host=127.0.0.1 \
    --port=3307 \
    --user=root \
    --password=root \
    --default-character-set=utf8mb4 \
    --table \
    "$@"
