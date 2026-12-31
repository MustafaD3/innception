#!/bin/sh
set -eu

mkdir -p /etc/nginx/tls
if [ ! -f /etc/nginx/tls/site.crt ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -subj "/CN=$DOMAIN_NAME" -addext "subjectAltName=DNS:$DOMAIN_NAME" \
        -keyout /etc/nginx/tls/site.key -out /etc/nginx/tls/site.crt
fi
# PHP must see a non-default port, or WordPress redirects in a loop.
export PORT_SUFFIX=""
[ "$HTTPS_PORT" = 443 ] || PORT_SUFFIX=":$HTTPS_PORT"

envsubst '$DOMAIN_NAME $HTTPS_PORT $FPM_PORT $PORT_SUFFIX' \
    < /etc/nginx/site.conf.template > /etc/nginx/conf.d/site.conf
exec nginx -g 'daemon off;'
