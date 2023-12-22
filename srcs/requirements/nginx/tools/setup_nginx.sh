#!/bin/sh
set -eu

case "$DOMAIN_NAME" in ''|*[!A-Za-z0-9.-]*) exit 1 ;; esac
cd /etc/nginx/ssl
if ! openssl x509 -in server.crt -noout -checkend 86400 2>/dev/null ||
   ! openssl x509 -in server.crt -noout -checkhost "$DOMAIN_NAME" | grep -q 'does match'; then
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
        -subj "/CN=$DOMAIN_NAME" -addext "subjectAltName=DNS:$DOMAIN_NAME" \
        -keyout server.key -out server.crt
fi
sed "s/DOMAIN_PLACEHOLDER/$DOMAIN_NAME/g" /etc/nginx/nginx.conf > /etc/nginx/runtime.conf
exec nginx -c /etc/nginx/runtime.conf -g 'daemon off;'
