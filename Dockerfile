# =====================================================
# Symfony 8 + PHP 8.4 + Apache + MySQL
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
    default-mysql-client \
    && docker-php-ext-install \
        pdo_mysql \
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
    /etc/apache2/conf-available/*.conf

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
DATABASE_URL=mysql://dummy:dummy@localhost:3306/dummy?serverVersion=10.11.0-MariaDB&charset=utf8mb4\n\
DEFAULT_URI=https://localhost\n" > .env

# -----------------------------------------------------
# Installation des dépendances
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

# -----------------------------------------------------
# Installation des assets ImportMap / Stimulus
# -----------------------------------------------------

RUN php bin/console importmap:install --env=prod

# -----------------------------------------------------
# Compilation Asset Mapper
# -----------------------------------------------------

RUN php bin/console asset-map:compile \
    --env=prod \
    --no-interaction

# -----------------------------------------------------
# Permissions
# -----------------------------------------------------

RUN mkdir -p var/cache var/log && \
    chown -R www-data:www-data var

# -----------------------------------------------------
# Port
# -----------------------------------------------------

EXPOSE 80

# -----------------------------------------------------
# Démarrage Apache
# -----------------------------------------------------

CMD ["apache2-foreground"]