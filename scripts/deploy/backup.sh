#!/usr/bin/env bash
set -euo pipefail
umask 077

: "${DEPLOY_ROOT:?DEPLOY_ROOT must be set (e.g. /opt/nihongoflow)}"
: "${BACKUP_DIR:?BACKUP_DIR must be set to persistent storage outside DEPLOY_ROOT}"
: "${BACKUP_GPG_RECIPIENT:?BACKUP_GPG_RECIPIENT must be a GPG recipient ID or email}"
BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
if [[ ! "$BACKUP_RETENTION_DAYS" =~ ^[1-9][0-9]*$ ]]; then
  echo "BACKUP_RETENTION_DAYS must be a positive integer." >&2
  exit 1
fi

DEPLOY_ROOT="$(realpath -e "$DEPLOY_ROOT")"
mkdir -p "$BACKUP_DIR"
BACKUP_DIR="$(realpath -e "$BACKUP_DIR")"
case "$BACKUP_DIR/" in
  "$DEPLOY_ROOT/"*)
    echo "BACKUP_DIR must be outside DEPLOY_ROOT." >&2
    exit 1
    ;;
esac

ENV_FILE="$DEPLOY_ROOT/.env"
COMPOSE_FILE="$DEPLOY_ROOT/docker-compose.release.yml"
if [[ ! -f "$ENV_FILE" || ! -f "$COMPOSE_FILE" ]]; then
  echo "Expected .env and docker-compose.release.yml in DEPLOY_ROOT." >&2
  exit 1
fi

timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
base="nihongoflow-mysql-${timestamp}.sql.gz.gpg"
temporary="$BACKUP_DIR/.${base}.tmp"
final="$BACKUP_DIR/$base"
trap 'rm -f "$temporary"' EXIT

docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" exec -T db \
  sh -ec 'export MYSQL_PWD="$MYSQL_PASSWORD"; exec mysqldump --single-transaction --routines --triggers --events --hex-blob --user="$MYSQL_USER" "$MYSQL_DATABASE"' \
  | gzip -9 \
  | gpg --batch --yes --trust-model tofu --encrypt --recipient "$BACKUP_GPG_RECIPIENT" --output "$temporary"

mv "$temporary" "$final"
sha256sum "$final" > "$final.sha256"
find "$BACKUP_DIR" -maxdepth 1 -type f \
  -name 'nihongoflow-mysql-*.sql.gz.gpg*' \
  -mtime "+$BACKUP_RETENTION_DAYS" -delete
echo "Encrypted database backup created: $final"
