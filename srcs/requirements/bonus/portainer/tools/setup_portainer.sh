#!/bin/sh
set -eu

exec ./portainer --admin-password-file /run/secrets/management_password
