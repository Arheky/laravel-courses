# ---------- 1) Frontend (Vite + Vue) derlemesi ----------
FROM node:20-alpine AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm install --legacy-peer-deps --no-audit --no-fund
COPY . .
RUN npm run build \
 && ls -la public/build \
 && if [ ! -f public/build/manifest.json ] && [ -f public/build/.vite/manifest.json ]; then cp public/build/.vite/manifest.json public/build/manifest.json; fi \
 && test -f public/build/manifest.json

# ---------- 2) PHP bağımlılıkları (sadece üretim paketleri) ----------
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --optimize --no-dev --no-scripts --ignore-platform-reqs

# ---------- 3) Çalışma imajı ----------
FROM php:8.3-cli
WORKDIR /var/www/html

COPY --from=vendor /app /var/www/html
COPY --from=assets /app/public/build /var/www/html/public/build

# Eski paket önbelleği (dev paketlerini içerir) imaja girmesin
RUN rm -f bootstrap/cache/*.php \
 && mkdir -p bootstrap/cache database \
    storage/framework/cache storage/framework/sessions storage/framework/views storage/logs \
 && chmod -R 775 storage bootstrap/cache database

ENV APP_ENV=production \
    APP_DEBUG=false \
    DB_CONNECTION=sqlite \
    DB_DATABASE=/var/www/html/database/database.sqlite \
    SESSION_DRIVER=file \
    CACHE_STORE=file \
    QUEUE_CONNECTION=sync \
    LOG_CHANNEL=stderr \
    PHP_CLI_SERVER_WORKERS=4

COPY render-start.sh /usr/local/bin/render-start.sh
RUN chmod +x /usr/local/bin/render-start.sh

EXPOSE 10000
CMD ["/usr/local/bin/render-start.sh"]
