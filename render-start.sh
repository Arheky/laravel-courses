#!/bin/sh
set -e
cd /var/www/html

# Boş SQLite veritabanı (ücretsiz serviste disk kalıcı değil, her açılışta yeniden kurulur)
rm -f database/database.sqlite
touch database/database.sqlite

# APP_KEY verilmemişse geçici bir anahtar üret
if [ -z "$APP_KEY" ]; then
  export APP_KEY="$(php artisan key:generate --show)"
fi

php artisan package:discover --ansi
php artisan migrate --force --seed
php artisan storage:link || true

exec php artisan serve --host=0.0.0.0 --port="${PORT:-10000}"
