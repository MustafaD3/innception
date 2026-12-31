#!/bin/sh
set -eu

url="https://$DOMAIN_NAME"
[ "$HTTPS_PORT" = 443 ] || url="$url:$HTTPS_PORT"

wpcli() {
    wp --allow-root "$@"
}

mkdir -p /run/php
sed -i "s|^listen = .*|listen = $FPM_PORT|" /etc/php/8.2/fpm/pool.d/www.conf

[ -f wp-includes/version.php ] || wpcli core download

if [ ! -f wp-config.php ]; then
    wpcli config create --dbname="$DB_NAME" --dbuser="$DB_USER" \
        --dbpass="$(cat /run/secrets/db_password)" --dbhost="mariadb:$DB_PORT"
    chmod 640 wp-config.php
fi
# Applied on every start so that a port change in .env takes effect.
wpcli config set DB_HOST "mariadb:$DB_PORT"

if ! wpcli core is-installed; then
    wpcli core install --url="$url" --title="$WP_TITLE" --skip-email \
        --admin_user="$WP_OWNER" --admin_email="$WP_OWNER_EMAIL" \
        --admin_password="$(cat /run/secrets/wp_owner_password)"
fi
wpcli option update home "$url"
wpcli option update siteurl "$url"

if ! wpcli user get "$WP_READER" >/dev/null 2>&1; then
    wpcli user create "$WP_READER" "$WP_READER_EMAIL" --role=subscriber \
        --user_pass="$(cat /run/secrets/wp_reader_password)"
fi

chown -R www-data:www-data /var/www/html
exec php-fpm8.2 -F
