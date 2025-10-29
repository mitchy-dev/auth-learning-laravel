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
