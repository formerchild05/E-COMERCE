#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 /path/to/database.sql[.gz]" >&2
    exit 1
fi

DATABASE_FILE=$(realpath "$1")
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DEPLOY_DIR=$(cd "$SCRIPT_DIR/.." && pwd)

set -a
source "$DEPLOY_DIR/.env"
set +a

"$SCRIPT_DIR/compose.sh" up -d --wait db

if [[ "$DATABASE_FILE" == *.gz ]]; then
    gzip -dc "$DATABASE_FILE"
else
    cat "$DATABASE_FILE"
fi | "$SCRIPT_DIR/compose.sh" exec -T \
    -e MYSQL_PWD="$MYSQL_PASSWORD" \
    db mariadb -u"$MYSQL_USER" "$MYSQL_DATABASE"

echo "Database restored from $DATABASE_FILE"
