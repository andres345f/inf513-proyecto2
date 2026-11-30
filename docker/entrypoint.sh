#!/usr/bin/env bash
set -e

# Railway asigna el puerto por la variable PORT. Apache debe escuchar ahí.
PORT="${PORT:-8080}"
sed -i "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf
sed -i "s/<VirtualHost \*:[0-9]*>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

cd /var/www/html/backend

# Cachés frescas, ya con las variables de entorno de Railway disponibles.
php artisan optimize:clear || true
php artisan config:cache || true
php artisan view:cache || true

# Laravel escribe sesiones, caché y logs en storage (sistema efímero: se reinicia en cada despliegue).
chown -R www-data:www-data storage bootstrap/cache

exec apache2-foreground
