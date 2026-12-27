# Inception developer guide

## 1. Fresh installation

Use a Debian 12 or 13 VM with a sudo-enabled user, internet access and free port 443. From the repository root, run `make`. It installs Docker Engine, Buildx and Compose, creates local settings and passwords, prepares storage, maps the site name to localhost and starts the site. The certificate is self-signed.

## 2. Prepare storage

The setup uses the default Docker data root and a local filesystem such as ext4. The local volume driver uses [OverlayFS](https://docs.kernel.org/filesystems/overlayfs.html) with an empty lower layer and a separate work directory per volume. The writable layers persist across `make down` and rebuilds. Setup stops if Docker storage overlaps the project data directory.

| Volume | Container path | VM directory |
| --- | --- | --- |
| `inception_db` | `/var/lib/mysql` | `/home/mdalkili/data/db/files` |
| `inception_wp` | `/var/www/html` (read-only in NGINX) | `/home/mdalkili/data/wp/files` |

For an existing Docker installation or site, check `sudo docker info --format '{{.DockerRootDir}}'` and preserve the original settings, passwords and data before running setup.

## 3. Existing site

Removing Docker volumes can leave the VM directories above intact. Restore the original `srcs/.env` and `secrets/` in the new clone before running `make`. Setup refuses to generate new credentials when it detects existing site data. New password files cannot reset existing database accounts. Keep the local configuration and all four [password files](USER_DOC.md#sign-in) out of Git.

## 4. Build and run

```bash
make
make ps
```

`make` validates Compose and runs `up -d --build`. For direct control, use Compose from the project root.

```bash
dc() { sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml "$@"; }
dc up -d --build
dc logs --tail=30
dc exec -u www-data wordpress wp user list --fields=user_login,roles
dc exec wordpress mariadb -h mariadb -u inception -p -e 'SHOW TABLES;' inception
dc exec mariadb mariadb -u root -p -e 'SHOW DATABASES;'
sudo docker volume inspect inception_db inception_wp
```

Use the application password for the first SQL command and the root password for the second. The health check uses the application account over TCP. In volume details, `upperdir` identifies the VM directory.

For a temporary port test, change `HTTPS_PORT`, `DB_PORT` or `FPM_PORT` in `srcs/.env` and run `make re`. Restore `443`, `3306` and `9000` respectively, then run `make re` again. Only HTTPS is published.
