dockerfile
# ---------------------------------------------------------------
# Dockerfile for Cookery Island (Symfony 8.1) – PHP 8.4 + Apache
# ---------------------------------------------------------------
FROM php:8.4-apache AS base

# ---------- Install system dependencies & PHP extensions ----------
RUN apt-get update && apt-get install -y \
    git unzip libzip-dev libicu-dev libonig-dev default-mysql-client \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql zip intl opcache bcmath \
    && docker-php-ext-enable opcache

# ---------- Enable Apache rewrite module (required by Symfony) ----------
RUN a2enmod rewrite

# ---------- Working directory ----------
WORKDIR /var/www/html

# ---------- Copy the whole project (including bin/, src/, etc.) ----------
COPY . .

# ---------- Install Composer (if not already present) ----------
RUN php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');" \
    && php composer-setup.php --install-dir=/usr/local/bin --filename=composer \
    && php -r "unlink('composer-setup.php');"

# ---------- Install PHP dependencies (no auto‑scripts) ----------
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-scripts

# ---------- Set the **runtime** environment variables for the build ----------
ENV APP_ENV=prod \
    APP_DEBUG=0 \
    # Variable factice juste pour que le kernel démarre (la vraie valeur sera injectée par Render)
    DATABASE_URL="mysql://dummy:dummy@localhost:3306/dummy?serverVersion=10.4.28-MariaDB&charset=utf8mb4"

# ---------- Symfony commands (run after dependencies) ----------
RUN php bin/console cache:clear --no-debug \
    && php bin/console asset-map:compile --no-interaction

# ---------- Ensure proper permissions ----------
RUN mkdir -p var/cache var/log && chown -R www-data:www-data var

# ---------- Expose port (Render forwards $PORT → 80) ----------
EXPOSE 80

# ---------- Run Apache in foreground ----------
CMD ["apache2-foreground"]
