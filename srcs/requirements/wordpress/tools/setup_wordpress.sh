#!/bin/sh
set -eu

install -m 440 -o root -g www-data /run/secrets/redis_password /run/redis_password
export HTTP_HOST="$DOMAIN_NAME"

# WP-CLI echoes resolved prompts, including their values.
private_wp() {
    wpcli "$@" >/dev/null 2>&1 || {
        echo "WordPress setup failed during $1 $2" >&2
        exit 1
    }
}

wpcli() {
    wp --allow-root --skip-plugins --skip-themes "$@"
}

if [ ! -f wp-includes/version.php ]; then
    wpcli core download
fi
if [ ! -f wp-config.php ]; then
    private_wp config create --dbname=wordpress --dbuser=wordpress --dbhost=mariadb \
        --prompt=dbpass < /run/secrets/db_password
fi
if ! wpcli core is-installed; then
    private_wp core install --url="https://$DOMAIN_NAME" --title="$WP_TITLE" \
        --admin_user="$WP_OWNER" --admin_email="$WP_EMAIL" --skip-email \
        --prompt=admin_password < /run/secrets/owner_password
fi
if ! wpcli user get "$WP_EDITOR" >/dev/null 2>&1; then
    private_wp user create "$WP_EDITOR" "$EDITOR_EMAIL" --role=editor \
        --prompt=user_pass < /run/secrets/editor_password
fi
wpcli config set WP_REDIS_HOST redis
wpcli config set WP_REDIS_PASSWORD "trim(file_get_contents('/run/redis_password'))" --raw
if ! wpcli plugin is-installed redis-cache; then
    wpcli plugin install redis-cache
fi
wpcli plugin activate redis-cache
if [ ! -f wp-content/object-cache.php ]; then
    wp --allow-root redis enable
fi
chown -R www-data:www-data /var/www/html
chmod 640 wp-config.php
exec php-fpm8.2 -F
