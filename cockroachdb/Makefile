# CockroachDB
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := CockroachDB
SERVICE := cockroachdb
COMPOSE := docker compose
ALL     := $(COMPOSE) --profile ui
# DB=outro escolhe outro banco em qualquer comando abaixo (padrão: defaultdb).
DBNAME := $(or $(DB),defaultdb)
RUN    := $(COMPOSE) exec -T $(SERVICE)
SQL    := /cockroach/cockroach sql --insecure -d "$(DBNAME)"
EXTERN := /cockroach/cockroach-data/extern

# $(call open,url)          -> abre no navegador (macOS ou Linux)
open = { open "$(1)" || xdg-open "$(1)"; } >/dev/null 2>&1 || true

# Cores
B := \033[1m
C := \033[36m
G := \033[32m
Y := \033[33m
R := \033[31m
N := \033[0m

# $(call need,VAR,exemplo)  -> para com uma mensagem amigável se VAR não foi passada
need = [ -n "$($(1))" ] || { printf "$(R)Faltou $(1).$(N) Exemplo: $(C)$(2)$(N)\n"; exit 1; }
# $(call ask,pergunta)      -> pede confirmação (pule com FORCE=1)
ask = { [ "$(FORCE)" = "1" ] || { printf "$(Y)$(1)$(N) [s/N] "; read -r r; [[ "$$r" =~ ^[sSyY]$$ ]]; }; }

.PHONY: help check docker up down stop restart update status logs stats shell info ui ui-off sql \
        dbs tables create-db backup restore drop-db clean

##@ Geral

help: ## Mostra esta ajuda
	@printf "\n$(B)$(TITLE)$(N)   uso: make $(C)<comando>$(N) [VAR=valor]\n"
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n$(B)%s$(N)\n", substr($$0, 5) } \
		/^[a-z0-9-]+:.*## / { printf "  $(C)%-16s$(N) %s\n", $$1, $$2 }' $(firstword $(MAKEFILE_LIST))
	@echo

check:
	@docker info >/dev/null 2>&1 || { \
		printf "$(R)O Docker não está rodando.$(N) Ligue com: $(C)make docker$(N)\n"; exit 1; }

docker: ## Liga o Colima com Rosetta 2 e virtiofs
	@colima start --vm-type vz --vz-rosetta --mount-type virtiofs

up: check ## Sobe e espera ficar pronto
	@$(COMPOSE) up -d --wait --wait-timeout 240 || { \
		printf "\n$(R)Não subiu. Últimos logs:$(N)\n"; $(COMPOSE) logs --tail 30; exit 1; }
	@$(MAKE) --no-print-directory info

down: check ## Desliga e remove o container (os dados ficam)
	@$(ALL) down

stop: check ## Só pausa, sem remover (volte com make up)
	@$(ALL) stop

restart: check ## Reinicia e espera ficar pronto
	@$(COMPOSE) restart
	@$(COMPOSE) up -d --wait --wait-timeout 240

update: check ## Baixa a imagem de novo e recria o container
	@$(COMPOSE) pull
	@$(COMPOSE) up -d --wait --wait-timeout 240

status: check ## Mostra se está rodando e saudável
	@$(ALL) ps -a --format 'table {{.Name}}\t{{.Status}}\t{{.Ports}}'

logs: check ## Acompanha os logs (Ctrl+C sai)
	@$(ALL) logs -f --tail 100

stats: check ## Mostra o uso de CPU e memória
	@$(COMPOSE) stats --no-stream

shell: check ## Abre um terminal dentro do container
	@$(COMPOSE) exec $(SERVICE) sh

info: check ## Mostra como conectar
	@port=$$($(COMPOSE) port $(SERVICE) 26257 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  URL:      $(C)postgresql://root@localhost:$$port/defaultdb?sslmode=disable$(N)\n  Console:  $(C)make ui$(N)\n\n"

ui: check ## Abre o console no navegador (feche depois com make ui-off)
	@$(ALL) up -d --wait --wait-timeout 240
	@url="http://localhost:$$($(ALL) port console 8080 | cut -d: -f2)" && \
	printf "\n$(G)● Console no ar$(N)  $(C)$$url$(N)\n  Ele aceita SQL sem senha. Quando terminar: $(C)make ui-off$(N)\n\n" && $(call open,$$url)

ui-off: check ## Fecha o console, sem mexer no banco
	@$(ALL) rm -sf console

##@ Banco de dados (aceitam DB=nome)

sql: check ## Abre o cliente SQL, ou executa um arquivo (FILE=script.sql)
	@$(if $(FILE),$(RUN) $(SQL) < "$(FILE)",$(COMPOSE) exec $(SERVICE) $(SQL))

dbs: check ## Lista os bancos
	@$(RUN) $(SQL) --format=table -e 'SHOW DATABASES'

tables: check ## Lista as tabelas
	@$(RUN) $(SQL) --format=table -e 'SHOW TABLES'

create-db: check ## Cria um banco (NAME=loja)
	@$(call need,NAME,make create-db NAME=loja)
	@$(RUN) $(SQL) -e 'CREATE DATABASE "$(NAME)"'

##@ Backup

backup: check ## Salva o banco em backups/
	@mkdir -p backups
	@dir="$(DBNAME)-$$(date +%Y%m%d-%H%M%S)" && file="backups/$$dir.tar.gz" && set -o pipefail && \
	$(RUN) $(SQL) -e "BACKUP DATABASE \"$(DBNAME)\" INTO 'nodelocal://1/$$dir'" >/dev/null && \
	if $(RUN) tar -cz -C $(EXTERN) "$$dir" > "$$file"; \
	then printf "$(G)Salvo em $$file$(N)\n"; else rm -f "$$file"; exit 1; fi; \
	$(RUN) rm -rf "$(EXTERN)/$$dir"

restore: check ## Restaura um backup por cima do banco (FILE=backups/x.tar.gz)
	@$(call need,FILE,make restore FILE=backups/loja-20260101-120000.tar.gz)
	@[ -f "$(FILE)" ] || { printf "$(R)Arquivo não encontrado: $(FILE)$(N)\n"; exit 1; }
	@dir=$$(tar -tzf "$(FILE)" 2>/dev/null | head -1 | cut -d/ -f1); \
	[[ "$$dir" =~ ^[A-Za-z0-9_]+-[0-9]{8}-[0-9]{6}$$ ]] || { printf "$(R)Não parece um backup feito por make backup: $(FILE)$(N)\n"; exit 1; }; \
	src="$${dir%-*-*}" && db="$(or $(DB),$$src)" && tmp="$${db}_restaurando" && \
	if $(call ask,Isso substitui o banco $$db pelo do backup. Continuar?); then \
		$(RUN) mkdir -p $(EXTERN) && $(RUN) tar -xz -C $(EXTERN) < "$(FILE)" && \
		$(RUN) $(SQL) -d defaultdb -e "RESTORE DATABASE \"$$src\" FROM LATEST IN 'nodelocal://1/$$dir' WITH new_db_name = '$$tmp'" >/dev/null && \
		$(RUN) $(SQL) -d system -e "DROP DATABASE IF EXISTS \"$$db\" CASCADE" -e "ALTER DATABASE \"$$tmp\" RENAME TO \"$$db\"" >/dev/null && \
		printf "$(G)Banco $$db restaurado.$(N)\n"; code=$$?; \
		$(RUN) rm -rf "$(EXTERN)/$$dir"; exit $$code; \
	else echo "Cancelado."; fi

##@ Perigo

drop-db: check ## Apaga um banco (NAME=loja)
	@$(call need,NAME,make drop-db NAME=loja)
	@if $(call ask,Apagar o banco $(NAME)?); then \
		$(RUN) $(SQL) -e 'DROP DATABASE "$(NAME)" CASCADE'; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
