#!/bin/sh
set -eu

cd "$(dirname "$0")/../.."
. /etc/os-release
[ "$ID" = debian ] || { echo "Use Debian 12 or 13." >&2; exit 1; }
case "$VERSION_ID" in 12*|13*) ;; *) echo "Use Debian 12 or 13." >&2; exit 1 ;; esac

# Install Docker and the tools used by this project.
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg make openssl
if ! sudo docker compose version >/dev/null 2>&1; then
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/debian/gpg |
        sudo tee /etc/apt/keyrings/docker.asc >/dev/null
    sudo chmod a+r /etc/apt/keyrings/docker.asc
    printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian %s stable\n' \
        "$(dpkg --print-architecture)" "$VERSION_CODENAME" |
        sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi
sudo systemctl enable --now docker

data=/home/mdalkili/data
case "$(sudo docker info --format '{{.DockerRootDir}}')" in
    "$data"|"$data"/*) echo "Move Docker storage outside $data." >&2; exit 1 ;;
esac

# Keep existing site credentials; never replace them with new passwords.
if [ -d "$data/db/files/mysql" ] || [ -f "$data/wp/files/wp-config.php" ]; then
    for file in srcs/.env secrets/db_password.txt secrets/db_root_password.txt \
        secrets/wp_owner_password.txt secrets/wp_reader_password.txt; do
        [ -s "$file" ] || { echo "Restore existing site file: $file" >&2; exit 1; }
    done
fi

mkdir -p secrets
chmod 700 secrets
[ -f srcs/.env ] || cp srcs/.env.example srcs/.env
chmod 600 srcs/.env
umask 077
for name in db db_root wp_owner wp_reader; do
    file="secrets/${name}_password.txt"
    [ -f "$file" ] || openssl rand -hex 24 > "$file"
    [ -s "$file" ] || { echo "Empty password file: $file" >&2; exit 1; }
    chmod 600 "$file"
done

# Prepare the hostname and persistent storage.
domain=$(awk -F= '$1 == "DOMAIN_NAME" { print $2; exit }' srcs/.env)
https_port=$(awk -F= '$1 == "HTTPS_PORT" { print $2; exit }' srcs/.env)
https_port=${https_port:-443}
grep -Fq "$domain" /etc/hosts ||
    printf '127.0.0.1 %s\n' "$domain" | sudo tee -a /etc/hosts >/dev/null

sudo install -d -m 700 "$data"
for service in db wp; do
    sudo mkdir -p "$data/$service/lower" "$data/$service/files" "$data/$service/work"
done

# Build, start and wait for the site.
compose() {
    sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml "$@"
}
compose config -q
compose up -d --build
attempt=0
while [ "$attempt" -lt 120 ]; do
    if curl -kfsS --connect-timeout 2 --max-time 5 \
        "https://$domain:$https_port/" >/dev/null 2>&1; then
        echo "Site is ready: https://$domain:$https_port/"
        echo "The HTTPS certificate is self-signed. Passwords are in secrets/."
        exit 0
    fi
    sleep 2
    attempt=$((attempt + 1))
done
compose logs --tail=40 >&2
echo "Site did not start. Check the logs above." >&2
exit 1
