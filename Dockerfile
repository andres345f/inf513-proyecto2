# =====================================================================
# Despliegue del DEMO en Railway (todo-en-uno).
# Compila el frontend React y sirve el backend Laravel con Apache.
# La base PostgreSQL es un servicio aparte de Railway (ver docs/DESPLIEGUE_RAILWAY.md).
# =====================================================================

# ---------- Etapa 1: compilar el frontend (React + Vite) ----------
FROM node:22-bookworm-slim AS frontend
WORKDIR /app/frontend

# Instala dependencias con la lista bloqueada (reproducible).
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci

# Compila. El modo "laravel" publica en ../backend/public/app con base /app/.
COPY frontend/ ./
RUN npm run build:laravel
# Resultado: /app/backend/public/app  (index.html + assets)

# ---------- Etapa 2: backend Laravel sobre Apache + PHP 8.2 ----------
FROM php:8.2-apache AS app

# Extensiones de PHP que pide el proyecto (pdo_pgsql, gd, intl, mbstring, zip).
RUN apt-get update && apt-get install -y --no-install-recommends \
        libpq-dev libicu-dev libonig-dev libzip-dev \
        libpng-dev libjpeg62-turbo-dev libfreetype6-dev \
        unzip git \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" pdo_pgsql pgsql intl mbstring zip gd \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Apache: reescritura, cabeceras y la raíz pública de Laravel.
RUN a2enmod rewrite headers
COPY docker/vhost.conf /etc/apache2/sites-available/000-default.conf

# Composer (desde la imagen oficial).
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html/backend

# Código del backend y dependencias de PHP (sin paquetes de desarrollo).
COPY backend/ ./
RUN composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist

# Frontend ya compilado dentro de public/app.
COPY --from=frontend /app/backend/public/app ./public/app

# Permisos de escritura de Laravel.
RUN chown -R www-data:www-data storage bootstrap/cache

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["entrypoint.sh"]
