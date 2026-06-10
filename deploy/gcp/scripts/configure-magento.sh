#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DEPLOY_DIR=$(cd "$SCRIPT_DIR/.." && pwd)

set -a
source "$DEPLOY_DIR/.env"
set +a

required=(
    DOMAIN
    MYSQL_DATABASE
    MYSQL_USER
    MYSQL_PASSWORD
    RABBITMQ_DEFAULT_USER
    RABBITMQ_DEFAULT_PASS
    MAGENTO_BACKEND_FRONTNAME
    MAGENTO_CRYPT_KEY
    OPENWEATHER_API_KEY
)

for variable in "${required[@]}"; do
    if [[ -z "${!variable:-}" ]]; then
        echo "Missing required value: $variable" >&2
        exit 1
    fi
done

"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento setup:config:set \
    --backend-frontname="$MAGENTO_BACKEND_FRONTNAME" \
    --key="$MAGENTO_CRYPT_KEY" \
    --db-host=db \
    --db-name="$MYSQL_DATABASE" \
    --db-user="$MYSQL_USER" \
    --db-password="$MYSQL_PASSWORD" \
    --db-engine=innodb \
    --db-model=mysql4 \
    --db-init-statements="SET NAMES utf8;" \
    --skip-db-validation \
    --session-save=redis \
    --session-save-redis-host=redis \
    --session-save-redis-port=6379 \
    --session-save-redis-db=2 \
    --cache-backend=redis \
    --cache-backend-redis-server=redis \
    --cache-backend-redis-port=6379 \
    --cache-backend-redis-db=0 \
    --page-cache=redis \
    --page-cache-redis-server=redis \
    --page-cache-redis-port=6379 \
    --page-cache-redis-db=1 \
    --amqp-host=rabbitmq \
    --amqp-port=5672 \
    --amqp-user="$RABBITMQ_DEFAULT_USER" \
    --amqp-password="$RABBITMQ_DEFAULT_PASS" \
    --amqp-virtualhost="${RABBITMQ_DEFAULT_VHOST:-/}" \
    --consumers-wait-for-messages=1 \
    --queue-default-connection=amqp \
    --lock-provider=db \
    --document-root-is-pub=true \
    --no-interaction
