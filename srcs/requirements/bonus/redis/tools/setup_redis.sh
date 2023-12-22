#!/bin/sh
set -eu

umask 077
printf 'requirepass %s\n' "$(cat /run/secrets/redis_password)" > /run/cache.conf
chown redis:redis /run/cache.conf
exec setpriv --reuid=redis --regid=redis --init-groups redis-server /run/cache.conf \
    --bind 0.0.0.0 --save "" --appendonly no --maxmemory 96mb --maxmemory-policy allkeys-lru
