#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DEPLOY_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
REPO_ROOT=$(cd "$DEPLOY_DIR/../.." && pwd)

set -a
source "$DEPLOY_DIR/.env"
set +a

"$SCRIPT_DIR/compose.sh" pull
"$SCRIPT_DIR/compose.sh" up -d --wait db redis opensearch rabbitmq phpfpm

if [[ -n "${MAGENTO_REPO_PUBLIC_KEY:-}" && -n "${MAGENTO_REPO_PRIVATE_KEY:-}" ]]; then
    "$SCRIPT_DIR/compose.sh" exec -T phpfpm composer config --global \
        http-basic.repo.magento.com \
        "$MAGENTO_REPO_PUBLIC_KEY" \
        "$MAGENTO_REPO_PRIVATE_KEY"
fi

"$SCRIPT_DIR/compose.sh" exec -T phpfpm composer install \
    --no-dev \
    --prefer-dist \
    --optimize-autoloader \
    --no-interaction

"$SCRIPT_DIR/configure-magento.sh"

"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento maintenance:enable || true
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento setup:upgrade --keep-generated
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set web/unsecure/base_url "https://$DOMAIN/"
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set web/secure/base_url "https://$DOMAIN/"
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set web/secure/use_in_frontend 1
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set web/secure/use_in_adminhtml 1
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set web/secure/offloader_header X-Forwarded-Proto
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set catalog/search/engine opensearch
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set catalog/search/opensearch_server_hostname opensearch
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento config:set catalog/search/opensearch_server_port 9200
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento deploy:mode:set production --skip-compilation
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento setup:di:compile
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento setup:static-content:deploy -f vi_VN
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento indexer:reindex
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento cache:flush
"$SCRIPT_DIR/compose.sh" exec -T phpfpm php bin/magento maintenance:disable

"$SCRIPT_DIR/compose.sh" up -d --wait

echo "Deployment completed: https://$DOMAIN"
