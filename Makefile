LOGIN   = mdalkili
DATA    = /home/$(LOGIN)/data
COMPOSE = sudo docker compose -f srcs/docker-compose.yml
SECRETS = $(addprefix secrets/,db_password.txt db_root_password.txt \
          wp_owner_password.txt wp_reader_password.txt)

.PHONY: all up down ps logs re
.DELETE_ON_ERROR:

all: up

up: srcs/.env $(SECRETS)
	@domain=$$(sed -n 's/^DOMAIN_NAME=//p' srcs/.env); \
	grep -qw "$$domain" /etc/hosts || echo "127.0.0.1 $$domain" | sudo tee -a /etc/hosts >/dev/null
	sudo mkdir -p $(DATA)/mariadb $(DATA)/wordpress
	$(COMPOSE) up -d --build

srcs/.env:
	cp srcs/.env.example $@

$(SECRETS):
	@mkdir -p secrets
	(umask 077; openssl rand -hex 24 > $@)

down: srcs/.env
	$(COMPOSE) down

ps:
	$(COMPOSE) ps -a

logs:
	$(COMPOSE) logs --tail=80

re: down up
