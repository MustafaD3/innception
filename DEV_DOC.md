# Inception developer guide

## 1. Fresh installation

Use a Debian VM with a sudo-enabled user, internet access and free port 443. Install `make`, `openssl` and Docker first; `docker compose version` must work. On Debian 13, `sudo apt install make openssl docker.io docker-compose` provides them. From the repository root, run `make`. It creates local settings and passwords, prepares storage, maps the site name to localhost and starts the site. The certificate is self-signed.

### Configuration files and secrets

On the first run, setup copies `srcs/.env.example` to `srcs/.env`. To change a value before the site is installed, make that copy yourself and edit it, then run `make`.

| Variable | Purpose |
| --- | --- |
| `DOMAIN_NAME` | Site hostname |
| `DB_NAME`, `DB_USER` | WordPress database and its account (letters, digits and `_`; the user cannot be `root`) |
| `WP_TITLE` | Site title |
| `WP_OWNER`, `WP_OWNER_EMAIL` | Administrator account; the name must not contain `admin` |
| `WP_READER`, `WP_READER_EMAIL` | Subscriber account |
| `HTTPS_PORT`, `DB_PORT`, `FPM_PORT` | Ports, by default `443`, `3306` and `9000` |

Setup also creates four random passwords in `secrets/`: `db_password.txt`, `db_root_password.txt`, `wp_owner_password.txt` and `wp_reader_password.txt`. Git ignores `secrets/` and `srcs/.env`.

## 2. Prepare storage

The setup uses the default Docker data root and a local filesystem such as ext4. The local volume driver uses [OverlayFS](https://docs.kernel.org/filesystems/overlayfs.html) with an empty lower layer and a separate work directory per volume. The writable layers persist across `make down` and rebuilds. Keep Docker storage outside the project data directory.

| Volume | Container path | VM directory |
| --- | --- | --- |
| `inception_db` | `/var/lib/mysql` | `/home/mdalkili/data/db/files` |
| `inception_wp` | `/var/www/html` (read-only in NGINX) | `/home/mdalkili/data/wp/files` |

For an existing Docker installation or site, check `sudo docker info --format '{{.DockerRootDir}}'` and preserve the original settings, passwords and data before running setup.

## 3. Existing site

Removing Docker volumes can leave the VM directories above intact. Restore the original `srcs/.env` and `secrets/` in the new clone before running `make`. Setup generates any missing password file, even when site data already exists. New password files cannot reset existing database accounts. Keep the local configuration and all four [password files](USER_DOC.md#sign-in) out of Git.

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
