#!/bin/bash
set -euo pipefail
: "${WP_ADMIN_PASSWORD:?Set the dashboard secret}" "${RENDER_EXTERNAL_URL:?Missing public URL}"
[[ ${#WP_ADMIN_PASSWORD} -ge 24 ]]
export HTTP_HOST="${RENDER_EXTERNAL_URL#https://}"
admin_password=$WP_ADMIN_PASSWORD
unset WP_ADMIN_PASSWORD
install -d -o mysql -g mysql /run/mysqld
mariadbd --user=mysql --skip-networking --innodb-buffer-pool-size=40M \
    --max-connections=12 --key-buffer-size=4M --performance-schema=OFF &
redis-server --bind 127.0.0.1 --save "" --appendonly no --maxmemory 16mb --maxmemory-policy allkeys-lru &
for i in {1..60}; do
    if mariadb-admin ping --silent; then break; fi
    sleep 1
done
dbpass=$(openssl rand -hex 24)
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS wordpress;
CREATE USER IF NOT EXISTS 'wordpress'@'localhost' IDENTIFIED BY '$dbpass';
ALTER USER 'wordpress'@'localhost' IDENTIFIED BY '$dbpass';
GRANT ALL ON wordpress.* TO 'wordpress'@'localhost';
SQL
wpcli() { wp --allow-root "$@"; }
wpcli config create --force --dbname=wordpress --dbuser=wordpress --dbhost=localhost \
    --prompt=dbpass <<< "$dbpass" >/dev/null 2>&1
unset dbpass
wpcli config set WP_REDIS_HOST 127.0.0.1
wpcli config set WP_MEMORY_LIMIT 96M
if ! wpcli core is-installed; then
    wpcli core install --url="$RENDER_EXTERNAL_URL" --title="Inception | ael-mouz" \
        --admin_user="$WP_OWNER" --admin_email=demo@example.org --skip-email \
        --prompt=admin_password <<< "$admin_password" >/dev/null 2>&1
    wpcli post update 1 --post_title="Inception on Render" \
        --post_content="A temporary WordPress demo by ael-mouz, served by NGINX and PHP-FPM with MariaDB and Redis. Changes reset when the free instance is replaced."
    wpcli rewrite structure '/%postname%/'
    wpcli plugin activate redis-cache
    wpcli redis enable
fi
printf '%s:%s\n' "$WP_OWNER" "$(openssl passwd -6 -stdin <<< "$admin_password")" > /run/adminer.htpasswd
chown root:www-data /run/adminer.htpasswd
chmod 640 /run/adminer.htpasswd
viewer=$(printf 'inception-preview:%s' "$admin_password" | sha256sum | cut -c1-32)
unset admin_password
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS showcase;
CREATE OR REPLACE VIEW showcase.published_posts AS
    SELECT ID, post_title, post_date, post_content FROM wordpress.wp_posts
    WHERE post_status='publish' AND post_type='post' AND post_password='';
CREATE OR REPLACE VIEW showcase.published_pages AS
    SELECT ID, post_title, post_name, post_modified FROM wordpress.wp_posts
    WHERE post_status='publish' AND post_type='page' AND post_password='';
CREATE OR REPLACE VIEW showcase.categories AS
    SELECT t.name, t.slug, COUNT(p.ID) AS published_posts
    FROM wordpress.wp_terms t
    JOIN wordpress.wp_term_taxonomy tax ON t.term_id=tax.term_id AND tax.taxonomy='category'
    LEFT JOIN wordpress.wp_term_relationships rel ON tax.term_taxonomy_id=rel.term_taxonomy_id
    LEFT JOIN showcase.published_posts p ON rel.object_id=p.ID
    GROUP BY t.term_id, t.name, t.slug;
CREATE USER IF NOT EXISTS 'reader'@'localhost' IDENTIFIED BY '$viewer';
ALTER USER 'reader'@'localhost' IDENTIFIED BY '$viewer';
GRANT SELECT ON showcase.* TO 'reader'@'localhost';
SQL
unset viewer
wpcli config set DISALLOW_FILE_MODS true --raw
chown root:www-data wp-config.php
chmod 640 wp-config.php
mkdir -p wp-content/uploads
chown -R www-data:www-data wp-content/uploads
sed -i 's/^pm = .*/pm = ondemand/;s/^pm.max_children = .*/pm.max_children = 2/' /etc/php/8.2/fpm/pool.d/www.conf
php-fpm8.2 -F &
sed "s/PORT_VALUE/${PORT:-10000}/" /etc/nginx/demo.conf > /run/nginx.conf
nginx -c /run/nginx.conf -g 'daemon off;' &
wait -n
exit 1
