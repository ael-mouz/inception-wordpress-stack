#!/bin/sh
set -eu
umask 077
[ -f srcs/.env ] || cp srcs/.env.example srcs/.env
mkdir -p secrets
generate_password() {
    value=$(openssl rand -hex 24)
    printf '%s\n' "$value" | tr -d '\r' > "$1"
}

for role in db redis owner editor ftp management; do
    file=secrets/${role}_password
    [ -s "$file" ] || generate_password "$file"
done
