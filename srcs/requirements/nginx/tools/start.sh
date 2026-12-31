#!/bin/sh
set -eu

mkdir -p /etc/nginx/tls
if [ ! -f /etc/nginx/tls/site.crt ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -subj "/CN=$DOMAIN_NAME" -addext "subjectAltName=DNS:$DOMAIN_NAME" \
        -keyout /etc/nginx/tls/site.key -out /etc/nginx/tls/site.crt
fi
envsubst '$DOMAIN_NAME $HTTPS_PORT $FPM_PORT' \
    < /etc/nginx/site.conf.template > /etc/nginx/conf.d/site.conf
exec nginx -g 'daemon off;'
