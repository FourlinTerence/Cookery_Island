# Image officielle PHP 8.4 avec serveur web Apache intégré (simple, stable et sans configuration Nginx/FPM)
FROM php:8.4-apache

# 1. Installation des dépendances système et des extensions PHP requises par Symfony 8.1 & MySQL
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libicu-dev \
    libzip-dev \
    && docker-php-ext-install pdo_mysql intl zip opcache \
    && rm -rf /var/lib/apt/lists/*

# 2. Activation du module rewrite d'Apache et configuration du dossier public/ de Symfony
RUN a2enmod rewrite \
    && sed -ri -e 's!/var/www/html!/var/www/html/public!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!/var/www/html/public!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf \
    && printf '<Directory /var/www/html/public>\n    AllowOverride None\n    Require all granted\n    FallbackResource /index.php\n</Directory>\n' > /etc/apache2/conf-available/symfony.conf \
    && a2enconf symfony

# 3. Installation de Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1

# 4. Copie du code source de l'application
WORKDIR /var/www/html
COPY . .

# 5. Installation des dépendances PHP de production et compilation AssetMapper
ENV APP_ENV=prod
ENV APP_DEBUG=0
RUN composer install --no-dev --optimize-autoloader --no-interaction \
    && php bin/console asset-map:compile --no-interaction \
    && mkdir -p var/cache var/log \
    && chown -R www-data:www-data var

# 6. Port exposé par défaut (adapté dynamiquement à $PORT au démarrage pour Railway / Render / Fly.io)
EXPOSE 8080

CMD ["sh", "-c", "sed -i \"s/Listen 80/Listen ${PORT:-8080}/g\" /etc/apache2/ports.conf && sed -i \"s/:80>/:${PORT:-8080}>/g\" /etc/apache2/sites-available/000-default.conf && apache2-foreground"]
