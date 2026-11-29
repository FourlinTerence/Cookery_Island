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
# ---------- Create a minimal .env file for Symfony during build ----------
RUN echo "APP_ENV=prod" > .env && \
    echo "APP_DEBUG=0" >> .env && \
    echo "APP_SECRET=9f4c2a8e1b7d3056a2c4f8e910d3b5a7" >> .env && \
    echo "DATABASE_URL=mysql://dummy:dummy@localhost:3306/dummy?serverVersion=10.4.28-MariaDB&charset=utf8mb4" >> .env
# ---------- Symfony commands (run after dependencies) ----------
RUN php bin/console cache:clear --no-debug \
    && php bin/console asset-map:compile --no-interaction
# ---------- Ensure proper permissions ----------
RUN mkdir -p var/cache var/log && chown -R www-data:www-data var
# ---------- Expose port (Render forwards $PORT → 80) ----------
EXPOSE 80
# ---------- Run Apache in foreground ----------
CMD ["apache2-foreground"]
