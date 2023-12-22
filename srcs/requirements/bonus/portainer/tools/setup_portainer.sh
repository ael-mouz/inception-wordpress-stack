#!/bin/sh
set -eu

exec ./portainer --host unix:///var/run/docker.sock --admin-password-file /run/secrets/management_password
