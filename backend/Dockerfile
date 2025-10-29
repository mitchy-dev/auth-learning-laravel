# ベースイメージ
FROM php:8.3-apache AS base

ENV APP_PORT=8000

WORKDIR /var/www/html

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y libzip-dev && \
    docker-php-ext-install zip pdo_mysql

COPY --from=composer /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1
ENV COMPOSER_HOME=/composer

COPY ./custom.conf /etc/apache2/sites-available/000-default.conf

# 開発環境用のビルドステージ
FROM base AS development

COPY . /var/www/html

# 開発環境ではすべての依存パッケージをインストール
RUN composer install && \
    chmod 777 -R /var/www/html/storage/ && \
    echo "Listen ${APP_PORT}" >> /etc/apache2/ports.conf && \
    a2enmod rewrite

# 本番環境用のビルドステージ
FROM base AS production

EXPOSE ${APP_PORT}

# 開発環境のビルド成果物をコピー
COPY --from=development /var/www/html .

# 本番環境では開発専用の依存パッケージを除外
RUN composer install --no-dev && \
    chmod 777 -R /var/www/html/storage/ && \
    echo "Listen \${APP_PORT}" >> /etc/apache2/ports.conf && \
    a2enmod rewrite

CMD ["apache2-foreground"]
