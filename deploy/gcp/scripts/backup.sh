#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DEPLOY_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
REPO_ROOT=$(cd "$DEPLOY_DIR/../.." && pwd)
BACKUP_DIR="$REPO_ROOT/deploy/backups"
TIMESTAMP=$(date -u +%Y%m%d-%H%M%S)

set -a
source "$DEPLOY_DIR/.env"
set +a

mkdir -p "$BACKUP_DIR"

"$SCRIPT_DIR/compose.sh" exec -T \
    -e MYSQL_PWD="$MYSQL_PASSWORD" \
    db mariadb-dump \
    --single-transaction \
    --quick \
    --routines \
    --triggers \
    -u"$MYSQL_USER" \
    "$MYSQL_DATABASE" \
    | gzip > "$BACKUP_DIR/database-$TIMESTAMP.sql.gz"

tar -czf "$BACKUP_DIR/media-$TIMESTAMP.tar.gz" \
    -C "$REPO_ROOT" \
    pub/media

echo "Backup completed in $BACKUP_DIR"
