# =====================================================
# Symfony 8 + PHP 8.4 + Apache + PostgreSQL
# =====================================================

FROM php:8.4-apache

# -----------------------------------------------------
# Dépendances système
# -----------------------------------------------------

RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libzip-dev \
    libicu-dev \
    libonig-dev \
    libpq-dev \
    postgresql-client \
    && docker-php-ext-install \
        pdo_pgsql \
        zip \
        intl \
        bcmath \
        opcache \
    && docker-php-ext-enable opcache \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------
# Apache
# -----------------------------------------------------

RUN a2enmod rewrite

ENV APACHE_DOCUMENT_ROOT=/var/www/html/public

RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' \
    /etc/apache2/sites-available/*.conf \
    /etc/apache2/apache2.conf \
    /etc/apache2/conf-available/*.conf \
    && sed -ri -e 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

# -----------------------------------------------------
# Répertoire de travail
# -----------------------------------------------------

WORKDIR /var/www/html

# -----------------------------------------------------
# Composer
# -----------------------------------------------------

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# -----------------------------------------------------
# Copie du projet
# -----------------------------------------------------

COPY . .

# -----------------------------------------------------
# Variables temporaires pour le build
# -----------------------------------------------------

RUN printf "APP_ENV=prod\n\
APP_DEBUG=0\n\
APP_SECRET=dummy-build-secret\n\
DATABASE_URL=postgresql://dummy:dummy@localhost:5432/dummy?serverVersion=16&charset=utf8\n\
DEFAULT_URI=https://localhost\n" > .env

# -----------------------------------------------------
# Dépendances Symfony
# -----------------------------------------------------

RUN composer install \
    --no-dev \
    --optimize-autoloader \
    --no-interaction \
    --no-scripts

# -----------------------------------------------------
# Symfony
# -----------------------------------------------------

RUN php bin/console cache:clear --env=prod --no-debug

RUN php bin/console importmap:install --env=prod

RUN php bin/console asset-map:compile \
    --env=prod \
    --no-interaction

# -----------------------------------------------------
# Permissions
# -----------------------------------------------------

RUN mkdir -p var/cache var/log && \
    chown -R www-data:www-data var

# -----------------------------------------------------
# Script d'entrée (Entrypoint pour les migrations)
# -----------------------------------------------------

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 80

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["apache2-foreground"]