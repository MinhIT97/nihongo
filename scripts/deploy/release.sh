#!/usr/bin/env bash
set -euo pipefail

: "${DEPLOY_ROOT:?DEPLOY_ROOT must be set (e.g. /opt/nihongoflow)}"
: "${DEPLOY_APP_IMAGE:?DEPLOY_APP_IMAGE is required}"
: "${DEPLOY_WEB_IMAGE:?DEPLOY_WEB_IMAGE is required}"

HTTP_PORT="${DEPLOY_HTTP_PORT:-8096}"
ENV_FILE="${DEPLOY_ROOT}/.env"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing ${ENV_FILE}. Copy .env.example to ${ENV_FILE} before deploying." >&2
  exit 1
fi

cp docker-compose.release.yml "${DEPLOY_ROOT}/docker-compose.release.yml"
cp scripts/deploy/backup.sh "${DEPLOY_ROOT}/backup.sh"
chmod 700 "${DEPLOY_ROOT}/backup.sh"
cd "$DEPLOY_ROOT"

docker pull "$DEPLOY_APP_IMAGE"
docker pull "$DEPLOY_WEB_IMAGE"

docker compose -f docker-compose.release.yml --env-file "$ENV_FILE" up -d --remove-orphans

for attempt in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${HTTP_PORT}/api/v1/health" >/dev/null; then
    echo "Nihongo Flow release healthy on port ${HTTP_PORT}."
    exit 0
  fi
  sleep 2
done

echo "Healthcheck failed on http://127.0.0.1:${HTTP_PORT}/api/v1/health" >&2
docker compose -f docker-compose.release.yml logs --tail=50
exit 1
