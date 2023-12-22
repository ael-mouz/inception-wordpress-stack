#!/bin/sh
set -eu

exec busybox httpd -f -p 8000 -h /site
