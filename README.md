*This project has been created as part of the 42 curriculum by mdalkili.*

# Inception

## Description

Inception runs a WordPress site on a Debian VM. Docker Compose separates the web server, PHP application and database. Only NGINX publishes a port, HTTPS on 443.

## Instructions

On a Debian VM with sudo, internet access, `make`, `openssl`, Docker and the `docker compose` command installed, run `make` from the repository root. It creates local configuration and passwords, prepares storage, builds the services and starts the site. Open [mdalkili.42.fr](https://mdalkili.42.fr/) in the VM; the certificate is self-signed. Use `make down` to stop the site and keep its data. See the [developer guide](DEV_DOC.md) before using an existing site, and the [user guide](USER_DOC.md) for sign-in and checks.

## Project description

The Makefile runs `srcs/docker-compose.yml`. Docker builds each service into its own image and runs it in its own container. The repository holds all the sources: the `Makefile`, the Compose file, and for each service in `srcs/requirements/` a Dockerfile and a `tools/start.sh` script (NGINX also has a configuration template). Images are built from Debian Bookworm, the penultimate stable release.

Main design choices: each script ends with `exec`, so the server runs as PID 1; WordPress waits for a MariaDB health check; passwords are generated locally and mounted as Docker secrets.

- NGINX loads a TLS 1.2/1.3 configuration from a template and serves static files.
- PHP-FPM handles PHP requests at `wordpress:9000`. WP-CLI installs WordPress once MariaDB is healthy.
- MariaDB stores posts, settings and accounts at `mariadb:3306`.

| Choice | Why |
| --- | --- |
| Virtual machines vs Docker | The VM has its own kernel. Containers share that kernel and isolate the three services. |
| Secrets vs environment variables | Environment variables set names and ports. Compose mounts password files in the services that need them. |
| Docker network vs host network | A bridge provides service names and separate network namespaces. Host mode shares the VM's network. |
| Docker volumes vs bind mounts | A bind mount is a host path written directly in a service. This project uses two named volumes that Docker lists and manages; their `local` driver options place the data in `/home/mdalkili/data`. |

## Resources

[Docker Compose](https://docs.docker.com/compose/) · [NGINX FastCGI](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html) · [WP-CLI](https://developer.wordpress.org/cli/commands/) · [MariaDB initialization](https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db)

ChatGPT and Codex helped draft the Makefile, Compose file, Dockerfiles, scripts, NGINX configuration and guides. They also helped debug startup, storage, port changes and WordPress roles. Claude was used to review the project against the subject and evaluation sheet, simplify the Makefile, Compose file, scripts and storage setup, and update these documents.
