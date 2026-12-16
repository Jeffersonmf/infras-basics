# ClickHouse
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := ClickHouse
SERVICE := clickhouse
COMPOSE := docker compose
ALL     := $(COMPOSE)
# Usuário, senha e banco vêm das variáveis do próprio container.
# DB=outro escolhe outro banco em qualquer comando abaixo.
CH  := sh -c 'exec clickhouse-client -u "$$CLICKHOUSE_USER" --password "$$CLICKHOUSE_PASSWORD" -d "$${DB:-$$CLICKHOUSE_DB}" "$$@"' clickhouse-client
RUN := $(COMPOSE) exec -T -e DB=$(DB) $(SERVICE) $(CH)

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

.PHONY: help check docker up down stop restart update status logs stats shell info ui \
        client dbs tables sql import-csv create-db drop-db clean

##@ Geral

help: ## Mostra esta ajuda
	@printf "\n$(B)$(TITLE)$(N)   uso: make $(C)<comando>$(N) [VAR=valor]\n"
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n$(B)%s$(N)\n", substr($$0, 5) } \
		/^[a-z0-9-]+:.*## / { printf "  $(C)%-16s$(N) %s\n", $$1, $$2 }' $(firstword $(MAKEFILE_LIST))
	@echo

# A senha é gerada na primeira vez e fica no .env, que o git ignora. Com uma senha padrão conhecida,
# qualquer página aberta no navegador conseguiria usar este serviço pelo localhost.
check:
	@docker info >/dev/null 2>&1 || { \
		printf "$(R)O Docker não está rodando.$(N) Ligue com: $(C)make docker$(N)\n"; exit 1; }
	@[ -n "$$CLICKHOUSE_PASSWORD" ] || grep -qs '^CLICKHOUSE_PASSWORD=.' .env || { \
		umask 077; [ -z "$$(tail -c1 .env 2>/dev/null)" ] || echo >> .env; \
		printf 'CLICKHOUSE_PASSWORD=%s\n' "$$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" >> .env; \
		printf "$(G)Senha gerada em clickhouse/.env$(N)\n"; }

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
	@http=$$($(COMPOSE) port $(SERVICE) 8123 | cut -d: -f2) && port=$$($(COMPOSE) port $(SERVICE) 9000 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e HTTP=$$http -e PORT=$$port $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  HTTP:    $(C)http://%s:%s@localhost:%s/?database=%s$(N)\n  Nativo:  $(C)clickhouse://%s:%s@localhost:%s/%s$(N)\n\n" \
		"$$CLICKHOUSE_USER" "$$CLICKHOUSE_PASSWORD" "$$HTTP" "$$CLICKHOUSE_DB" "$$CLICKHOUSE_USER" "$$CLICKHOUSE_PASSWORD" "$$PORT" "$$CLICKHOUSE_DB"'

ui: check ## Abre o editor SQL no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 8123 | cut -d: -f2)/play" && echo "$$url" && $(call open,$$url)

##@ Banco de dados (aceitam DB=nome)

client: check ## Abre o clickhouse-client
	@$(COMPOSE) exec -e DB=$(DB) $(SERVICE) $(CH)

dbs: check ## Lista os bancos
	@$(RUN) -q 'SHOW DATABASES'

tables: check ## Lista as tabelas com linhas e tamanho
	@$(RUN) -q "SELECT name AS tabela, engine, total_rows AS linhas, formatReadableSize(total_bytes) AS tamanho FROM system.tables WHERE database = currentDatabase() ORDER BY name FORMAT PrettyCompact"

sql: check ## Executa um arquivo .sql (FILE=script.sql)
	@$(call need,FILE,make sql FILE=script.sql)
	@$(RUN) --multiquery < "$(FILE)"

import-csv: check ## Importa um CSV com cabeçalho (FILE=vendas.csv TABLE=vendas)
	@$(call need,FILE,make import-csv FILE=vendas.csv TABLE=vendas)
	@$(call need,TABLE,make import-csv FILE=vendas.csv TABLE=vendas)
	@$(RUN) -q 'INSERT INTO $(TABLE) FORMAT CSVWithNames' < "$(FILE)" && printf "$(G)Importado em $(TABLE).$(N)\n"

create-db: check ## Cria um banco (NAME=loja)
	@$(call need,NAME,make create-db NAME=loja)
	@$(RUN) -q 'CREATE DATABASE "$(NAME)"' && printf "$(G)Banco $(NAME) criado.$(N)\n"

##@ Perigo

drop-db: check ## Apaga um banco (NAME=loja)
	@$(call need,NAME,make drop-db NAME=loja)
	@if $(call ask,Apagar o banco $(NAME)?); then $(RUN) -q 'DROP DATABASE "$(NAME)"'; else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
