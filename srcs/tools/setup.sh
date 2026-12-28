#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

# Settings and passwords (existing files are kept)
[ -f srcs/.env ] || cp srcs/.env.example srcs/.env
mkdir -p secrets
for name in db db_root wp_owner wp_reader; do
    file="secrets/${name}_password.txt"
    [ -s "$file" ] || (umask 077; openssl rand -hex 24 > "$file")
done

# Domain name
domain=$(sed -n 's/^DOMAIN_NAME=//p' srcs/.env)
grep -qw "$domain" /etc/hosts ||
    echo "127.0.0.1 $domain" | sudo tee -a /etc/hosts >/dev/null

# Volume directories
for service in db wp; do
    sudo mkdir -p "/home/mdalkili/data/$service/lower" \
        "/home/mdalkili/data/$service/files" "/home/mdalkili/data/$service/work"
done

sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build
