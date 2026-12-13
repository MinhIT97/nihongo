# syntax=docker/dockerfile:1
# =============================================================================
# Stage 1: Build React Web App (Production SPA, same-origin /api)
# =============================================================================
FROM node:22-alpine AS frontend
WORKDIR /app/apps/web

COPY apps/web/package*.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund

COPY apps/web/ ./
ENV VITE_API_URL=""
RUN npm run build

# =============================================================================
# Stage 2: Install Laravel Composer Dependencies (--no-dev)
# =============================================================================
FROM php:8.4-cli-alpine AS vendor
WORKDIR /srv/backend

RUN apk add --no-cache git curl unzip zip libzip-dev icu-dev oniguruma-dev \
    && docker-php-ext-install -j$(nproc) intl zip

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1

COPY backend/composer.json backend/composer.lock ./
RUN --mount=type=cache,target=/root/.composer/cache \
    composer install --no-dev --no-interaction --no-scripts --no-autoloader --prefer-dist

COPY backend/ ./
RUN composer dump-autoload --no-dev --no-scripts --optimize --no-interaction

# =============================================================================
# Stage 3: Production PHP-FPM Runtime (Laravel API)
# =============================================================================
FROM php:8.4-fpm-alpine AS production

RUN apk add --no-cache \
    bash \
    curl \
    libzip-dev \
    icu-dev \
    oniguruma-dev \
    mysql-client \
    netcat-openbsd \
    su-exec \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql \
        mbstring \
        bcmath \
        zip \
        intl \
        opcache

COPY <<'EOF' /usr/local/etc/php/conf.d/custom.ini
memory_limit = 256M
upload_max_filesize = 20M
post_max_size = 20M
max_execution_time = 60
expose_php = Off
opcache.enable = 1
opcache.enable_cli = 1
opcache.memory_consumption = 128
opcache.interned_strings_buffer = 16
opcache.max_accelerated_files = 10000
opcache.validate_timestamps = 0
opcache.save_comments = 1
EOF

RUN sed -i 's|^listen = .*|listen = 0.0.0.0:9000|' /usr/local/etc/php-fpm.d/www.conf

WORKDIR /srv/backend

COPY --from=vendor --chown=www-data:www-data /srv/backend /srv/backend
COPY --chown=www-data:www-data datasets /srv/datasets
COPY --chown=root:root docker/docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod +x /usr/local/bin/docker-entrypoint \
    && rm -rf /srv/backend/public/downloads \
    && mkdir -p /srv/backend/storage /srv/backend/bootstrap/cache \
    && chown -R www-data:www-data /srv/backend/storage /srv/backend/bootstrap/cache \
    && chmod -R 775 /srv/backend/storage /srv/backend/bootstrap/cache

EXPOSE 9000
ENTRYPOINT ["docker-entrypoint"]
CMD ["php-fpm"]

# =============================================================================
# Stage 4: Production Nginx (React SPA + Laravel API Reverse Proxy)
# =============================================================================
FROM nginx:1.28-alpine AS web
COPY --from=frontend /app/apps/web/dist /usr/share/nginx/html
COPY docker/nginx/security-headers.conf /etc/nginx/security-headers.conf
COPY docker/nginx/default.conf /etc/nginx/conf.d/default.conf
