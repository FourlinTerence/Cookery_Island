# ---------------------------------------------------------------
# Symfony 8 + PHP 8.4 + Apache
# ---------------------------------------------------------------

FROM php:8.4-apache

# ---------- Packages système ----------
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
        opcache \
        bcmath \
    && docker-php-ext-enable opcache \
    && rm -rf /var/lib/apt/lists/*

# ---------- Apache ----------
RUN a2enmod rewrite

# ---------- Répertoire ----------
WORKDIR /var/www/html

# ---------- Composer ----------
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# ---------- Copie du projet ----------
COPY . .

# ---------- Variables minimales pour le build Symfony ----------
RUN printf "APP_ENV=prod\n\
APP_DEBUG=0\n\
APP_SECRET=dummy-secret\n\
DATABASE_URL=mysql://dummy:dummy@localhost:3306/dummy?serverVersion=10.11.0-MariaDB&charset=utf8mb4\n\
DEFAULT_URI=https://localhost\n" > .env

# ---------- Dépendances PHP ----------
RUN composer install \
    --no-dev \
    --optimize-autoloader \
    --no-interaction \
    --no-scripts

# ---------- Cache Symfony ----------
RUN php bin/console cache:clear --env=prod --no-debug

# ---------- Asset Mapper ----------
RUN php bin/console asset-map:compile --env=prod --no-interaction

# ---------- Permissions ----------
RUN mkdir -p var/cache var/log \
    && chown -R www-data:www-data var

# ---------- Apache pointe sur /public ----------
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public

RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' \
    /etc/apache2/sites-available/*.conf \
    /etc/apache2/apache2.conf \
    /etc/apache2/conf-available/*.conf

EXPOSE 80

CMD ["apache2-foreground"]