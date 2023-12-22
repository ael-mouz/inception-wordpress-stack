#!/bin/sh
set -eu
domain=$(sed -n 's/^DOMAIN_NAME=//p' srcs/.env)
port=${HTTPS_PORT:-443}

request() {
    curl -ksS --max-time 15 --noproxy '*' --resolve "$domain:$port:127.0.0.1" \
        -H "Host: $domain" "$@"
}

for path in / /wp-login.php /adminer /website/; do
    code=$(request -o /dev/null -w '%{http_code}' "https://$domain:$port$path")
    echo "$path $code"
    [ "$code" = 200 ]
done
[ "$(request -o /dev/null -w '%{http_code}' "https://$domain:$port/wp-config.php")" = 403 ]

docker compose -f srcs/docker-compose.yml exec -T wordpress wp --allow-root core is-installed
docker compose -f srcs/docker-compose.yml exec -T wordpress wp --allow-root redis status | grep 'Status: Connected'
docker compose -f srcs/docker-compose.yml exec -T mariadb mariadb -N -e \
    "SELECT COUNT(*) FROM mysql.user WHERE User='root' AND Host='%'" | grep -x 0

# Compare privately, without printing secrets or matching log lines.
logs=$(docker compose -f srcs/docker-compose.yml logs --no-color)
for file in secrets/*_password; do
    if printf '%s\n' "$logs" | grep -Fq -f "$file"; then
        echo "Credential found in logs for $file" >&2
        exit 1
    fi
done
