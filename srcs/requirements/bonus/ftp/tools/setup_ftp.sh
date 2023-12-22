#!/bin/sh
set -eu

id transfer >/dev/null 2>&1 || useradd -o -u 33 -g www-data -d /var/www/html -s /bin/bash transfer
echo "transfer:$(cat /run/secrets/ftp_password)" | chpasswd
openssl req -x509 -nodes -newkey rsa:2048 -days 365 -subj /CN=localhost \
    -keyout /etc/ssl/private/vsftpd.key -out /etc/ssl/private/vsftpd.crt
exec vsftpd /etc/vsftpd.conf
