#!/usr/bin/env bash
set -euo pipefail
umask 0002

for directory in \
    storage/app/public \
    storage/framework/cache/data \
    storage/framework/sessions \
    storage/framework/views \
    storage/logs \
    bootstrap/cache; do
    install -d -m 0775 -o www-data -g www-data "$directory"
done

rm -f /srv/backend/bootstrap/cache/*.php

if [[ -n "${DB_HOST:-}" ]]; then
    available=false
    for attempt in $(seq 1 50); do
        if nc -z "$DB_HOST" "${DB_PORT:-3306}"; then
            available=true
            break
        fi
        sleep 2
    done
    [[ "$available" == true ]] || { echo 'Database is unavailable' >&2; exit 1; }
fi

su-exec www-data php artisan package:discover --no-interaction
su-exec www-data php artisan config:cache --no-interaction
su-exec www-data php artisan route:cache --no-interaction

if [[ "${RUN_MIGRATIONS:-true}" == "true" ]]; then
    su-exec www-data php artisan migrate --force --no-interaction
    su-exec www-data php artisan db:seed --class=JapaneseDatasetSeeder --force --no-interaction
fi

exec "$@"
