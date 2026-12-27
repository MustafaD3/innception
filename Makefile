DC = sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml

.PHONY: all up down ps logs setup check re
all: up

setup:
	@./srcs/tools/setup.sh

up: setup

down:
	$(DC) down

ps:
	$(DC) ps -a

logs:
	$(DC) logs --tail=80

check:
	$(DC) config -q

re: down
	$(MAKE) up
