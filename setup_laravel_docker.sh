#!/usr/bin/env bash
set -euo pipefail

# ===== 実行コマンド =====
# chmod +x ./setup_laravel_docker.sh && ./setup_laravel_docker.sh
# ===== 設定 =====
LARAVEL_VERSION="^11.0"
APP_DIR="backend"
DB_DIR="db"
ENV_FILE="$APP_DIR/.env"

# ===== プロジェクト全体のgit管理対象外 =====
echo ".idea/" >> .gitignore

# ===== Laravel プロジェクト作成 =====
echo "🚀 Creating Laravel project..."
docker run --rm -v "$(pwd)":/app composer create-project laravel/laravel "$APP_DIR" "$LARAVEL_VERSION"

# ===== docker-compose.yml 生成 =====
echo "🧱 Copying docker-compose.yml..."
cat > docker-compose.yml <<YAML
services:
  backend:
    container_name: $APP_DIR
    build:
      context: ./$APP_DIR
      dockerfile: Dockerfile
      target: development
      args:
        - APP_PORT=\${APP_PORT:-8000}
    ports:
      - \${APP_PORT:-8000}:\${APP_PORT:-8000}
    volumes:
      - type: bind
        source: ./$APP_DIR
        target: /var/www/html

  # frontend:
  #   container_name: frontend
  #   build:
  #     context: ./frontend
  #     dockerfile: Dockerfile
  #     target: development
  #     args:
  #       - TARGET=production
  #   ports:
  #     - "3000:3000"
  #   environment:
  #     - NEXT_PUBLIC_BACKEND_URL=http://localhost:8000
  #   volumes:
  #     - ./frontend:/app:cached
  #   depends_on:
  #     - backend

  db:
    container_name: $DB_DIR
    build:
      context: ./$DB_DIR
      dockerfile: Dockerfile
    ports:
      - "3306:3306"
    volumes:
      - "./$DB_DIR/data:/var/lib/mysql"
    environment:
      - "MYSQL_ROOT_PASSWORD=password"
      - "MYSQL_DATABASE=laravel"

#  local_ses:
#    build:
#      context: ./local_ses
#      dockerfile: Dockerfile
#    ports:
#      - "8005:8005"
YAML

# ===== Dockerfile 作成 =====
echo "🐳 Copying Dockerfile..."
cat > "$APP_DIR/Dockerfile" <<'DOCKER'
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
DOCKER

# ===== Apache 設定ファイル作成 =====
echo "⚙️ Copying custom.conf..."
cat > "$APP_DIR/custom.conf" <<'CONF'
<VirtualHost *:${APP_PORT}>

  ServerAdmin webmaster@localhost
  DocumentRoot /var/www/html/public

  <Directory /var/www/>
    AllowOverride All
    Require all granted
  </Directory>

  ErrorLog ${APACHE_LOG_DIR}/error.log
  CustomLog ${APACHE_LOG_DIR}/access.log combined

</VirtualHost>
CONF

# ===== DBファイルディレクトリ作成 =====
echo "📁 Creating $DB_DIR directory..."
mkdir -p "$DB_DIR"

# ===== my.conf 生成 =====
echo "📝 Creating my.conf..."
cat > "$DB_DIR/my.conf" <<'CONF'
[mysqld]
character-set-server=utf8mb4
[client]
default-character-set=utf8mb4
CONF

# ===== Dockerfile 生成 =====
echo "🐳 Creating Dockerfile..."
cat > "$DB_DIR/Dockerfile" <<'DOCKER'
# ベースイメージとしてMySQL 8.0を使用
FROM mysql:8.0

# カスタム設定をコピー
COPY ./my.conf /etc/mysql/conf.d/my.conf

# 環境変数（必要に応じてdocker-compose.yml側で上書き可能）
ENV MYSQL_ROOT_PASSWORD=password
ENV MYSQL_DATABASE=laravel

# データ永続化用ディレクトリ
VOLUME /var/lib/mysql

EXPOSE 3306
DOCKER

# ===== .gitignore 生成 =====
echo "🙈 Creating .gitignore..."
cat > "$DB_DIR/.gitignore" <<'GIT'
/data
GIT

echo "✅ db directory and files created successfully."


# ===== Docker 起動 =====
echo "🧩 Building and starting containers..."
docker-compose up -d --build

# ===== Laravel Breeze インストール =====
echo "🪄 Installing Laravel Breeze..."
docker-compose exec $APP_DIR composer require laravel/breeze --dev
docker-compose exec $APP_DIR php artisan breeze:install api --no-interaction || true

# ===== .env 設定更新 =====
echo "🔧 Updating .env configuration for MySQL connection..."

# Laravelがまだ生成されていない場合はスキップ
if [ -f "$ENV_FILE" ]; then
  # macOS (BSD sed) と Linux (GNU sed) の両対応
  if sed --version >/dev/null 2>&1; then
    # GNU sed
      sed -i 's/^[#[:space:]]*DB_CONNECTION[[:space:]]*=.*/DB_CONNECTION=mysql/' "$ENV_FILE"
      sed -i 's/^[#[:space:]]*DB_HOST[[:space:]]*=.*/DB_HOST=db/' "$ENV_FILE"
      sed -i 's/^[#[:space:]]*DB_PORT[[:space:]]*=.*/DB_PORT=3306/' "$ENV_FILE"
      sed -i 's/^[#[:space:]]*DB_DATABASE[[:space:]]*=.*/DB_DATABASE=laravel/' "$ENV_FILE"
      sed -i 's/^[#[:space:]]*DB_USERNAME[[:space:]]*=.*/DB_USERNAME=root/' "$ENV_FILE"
      sed -i 's/^[#[:space:]]*DB_PASSWORD[[:space:]]*=.*/DB_PASSWORD=password/' "$ENV_FILE"
    else
      # BSD sed（macOS）
      sed -i '' 's/^[#[:space:]]*DB_CONNECTION[[:space:]]*=.*/DB_CONNECTION=mysql/' "$ENV_FILE"
      sed -i '' 's/^[#[:space:]]*DB_HOST[[:space:]]*=.*/DB_HOST=db/' "$ENV_FILE"
      sed -i '' 's/^[#[:space:]]*DB_PORT[[:space:]]*=.*/DB_PORT=3306/' "$ENV_FILE"
      sed -i '' 's/^[#[:space:]]*DB_DATABASE[[:space:]]*=.*/DB_DATABASE=laravel/' "$ENV_FILE"
      sed -i '' 's/^[#[:space:]]*DB_USERNAME[[:space:]]*=.*/DB_USERNAME=root/' "$ENV_FILE"
      sed -i '' 's/^[#[:space:]]*DB_PASSWORD[[:space:]]*=.*/DB_PASSWORD=password/' "$ENV_FILE"
    fi

  echo "✅ .env updated successfully."
else
  echo "⚠️ .env file not found. Skipping environment variable setup."
fi

docker-compose exec $APP_DIR php artisan migrate || true

 echo "✅ Laravel Breeze Docker setup completed successfully!"
 echo "Access your app at: http://localhost:${APP_PORT:-8000}"
