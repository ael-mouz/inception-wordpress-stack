.DEFAULT_GOAL := up
COMPOSE := docker compose -f srcs/docker-compose.yml
ALL := $(COMPOSE) --profile '*'

.PHONY: showcase verify up init check down clean re status logs transfer management

showcase: init
	$(ALL) up -d --build --wait --wait-timeout 300

verify: check
	python3 tests/integration.py

up: init
	$(COMPOSE) up -d --build --wait --wait-timeout 300

init:
	sh init.sh

check: init
	$(ALL) config -q
	sh tests/smoke.sh

down clean:
	$(ALL) down --remove-orphans

re:
	$(MAKE) down
	$(MAKE) up

status:
	$(ALL) ps

logs:
	$(ALL) logs -f --tail=50

transfer management: init
	$(COMPOSE) --profile $@ up -d --build
