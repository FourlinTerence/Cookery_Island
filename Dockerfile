# Dockerfile for Cookery Island (Symfony 8.1) – PHP 8.4 + Apache
# ---------------------------------------------------------------
# Base image with Apache and PHP 8.4 (official Debian‑based image)
FROM php:8.4-apache AS base

# ---------- Install system dependencies & PHP extensions ----------
# Needed extensions for Symfony (pdo_mysql, zip, opcache, intl, bcmath, etc.)
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libzip-dev \
    libicu-dev \
    libonig-dev \
    default-mysql-client \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql zip intl opcache bcmath \
    && docker-php-ext-enable opcache

# ---------- Enable Apache rewrite module (required by Symfony) ----------
RUN a2enmod rewrite

# ---------- Set working directory ----------
WORKDIR /var/www/html

# ---------- Copy composer files and install PHP dependencies ----------
COPY composer.json composer.lock ./
# Use Composer's official installer (non‑interactive, no dev deps)
RUN php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');" \
    && php composer-setup.php --install-dir=/usr/local/bin --filename=composer \
    && php -r "unlink('composer-setup.php');" \
    && composer install --no-dev --optimize-autoloader --no-interaction

# ---------- Copy the rest of the application ----------
COPY . .

# ---------- Compile Symfony AssetMapper assets ----------
RUN php bin/console asset-map:compile --no-interaction

# ---------- Ensure proper permissions for Symfony cache/logs ----------
RUN mkdir -p var/cache var/log && chown -R www-data:www-data var

# ---------- Expose the port that Railway forwards (default 8080). ----------
# Apache listens on 80 inside the container; Railway will map its $PORT to 80.
EXPOSE 80

# ---------- Default command (run Apache in foreground) ----------
CMD ["apache2-foreground"]
