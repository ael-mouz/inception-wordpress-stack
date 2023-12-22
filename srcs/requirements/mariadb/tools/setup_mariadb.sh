#!/bin/sh
set -eu

install -d -o mysql -g mysql /run/mysqld
if [ ! -d /var/lib/mysql/mysql ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql --skip-test-db
fi
password=$(cat /run/secrets/db_password)
case "$password" in ''|*[!a-f0-9]*) exit 1 ;; esac
umask 077
cat > /run/mysqld/bootstrap.sql <<SQL
CREATE DATABASE IF NOT EXISTS wordpress CHARACTER SET utf8mb4;
CREATE USER IF NOT EXISTS 'wordpress'@'%' IDENTIFIED BY '$password';
ALTER USER 'wordpress'@'%' IDENTIFIED BY '$password';
GRANT ALL ON wordpress.* TO 'wordpress'@'%';
SQL
chown mysql:mysql /run/mysqld/bootstrap.sql
exec mariadbd --user=mysql --init-file=/run/mysqld/bootstrap.sql
