# PostgreSQL
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := PostgreSQL
SERVICE := postgres
COMPOSE := docker compose
ALL     := $(COMPOSE)
# Usuário, senha e banco vêm das variáveis do próprio container.
# DB=outro escolhe outro banco em qualquer comando abaixo.
RUN  := $(COMPOSE) exec -T -e DB=$(DB) $(SERVICE)
PSQL := sh -c 'exec psql -v ON_ERROR_STOP=1 -U "$$POSTGRES_USER" -d "$${DB:-$$POSTGRES_DB}" "$$@"' psql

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

.PHONY: help check docker up down stop restart update status logs stats shell info psql dbs \
        tables conns sql create-db backup restore drop-db clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 5432 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e PORT=$$port $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  URL: $(C)postgresql://%s:%s@localhost:%s/%s$(N)\n\n" \
		"$$POSTGRES_USER" "$$POSTGRES_PASSWORD" "$$PORT" "$$POSTGRES_DB"'

##@ Banco de dados (aceitam DB=nome)

psql: check ## Abre o psql
	@$(COMPOSE) exec -e DB=$(DB) $(SERVICE) $(PSQL)

dbs: check ## Lista os bancos
	@$(RUN) $(PSQL) -c '\l'

tables: check ## Lista as tabelas
	@$(RUN) $(PSQL) -c "SELECT schemaname AS schema, tablename AS tabela, pg_size_pretty(pg_total_relation_size(format('%I.%I', schemaname, tablename)::regclass)) AS tamanho FROM pg_tables WHERE schemaname NOT IN ('pg_catalog', 'information_schema') ORDER BY 1, 2"

conns: check ## Lista as conexões abertas
	@$(RUN) $(PSQL) -c "SELECT pid, usename, datname, state, left(query, 60) AS query FROM pg_stat_activity WHERE datname IS NOT NULL"

sql: check ## Executa um arquivo .sql (FILE=script.sql)
	@$(call need,FILE,make sql FILE=script.sql)
	@$(RUN) $(PSQL) < "$(FILE)"

create-db: check ## Cria um banco (NAME=loja)
	@$(call need,NAME,make create-db NAME=loja)
	@$(RUN) $(PSQL) -c 'CREATE DATABASE "$(NAME)"'

##@ Backup

backup: check ## Salva o banco em backups/
	@mkdir -p backups
	@db=$$($(RUN) sh -c 'echo "$${DB:-$$POSTGRES_DB}"') && \
	file="backups/$$db-$$(date +%Y%m%d-%H%M%S).dump" && \
	if $(RUN) sh -c 'pg_dump -Fc -U "$$POSTGRES_USER" "$${DB:-$$POSTGRES_DB}"' > "$$file"; \
	then printf "$(G)Salvo em $$file$(N)\n"; else rm -f "$$file"; exit 1; fi

restore: check ## Restaura um backup por cima do banco (FILE=backups/x.dump)
	@$(call need,FILE,make restore FILE=backups/app-20260101-120000.dump)
	@[ -f "$(FILE)" ] || { printf "$(R)Arquivo não encontrado: $(FILE)$(N)\n"; exit 1; }
	@if $(call ask,Isso substitui as tabelas atuais pelas do backup. Continuar?); then \
		$(RUN) sh -c 'pg_restore --clean --if-exists --no-owner --exit-on-error --single-transaction -U "$$POSTGRES_USER" -d "$${DB:-$$POSTGRES_DB}"' < "$(FILE)" \
		&& printf "$(G)Restaurado.$(N)\n"; \
	else echo "Cancelado."; fi

##@ Perigo

drop-db: check ## Apaga um banco (NAME=loja)
	@$(call need,NAME,make drop-db NAME=loja)
	@if $(call ask,Apagar o banco $(NAME)?); then \
		$(RUN) $(PSQL) -c 'DROP DATABASE "$(NAME)" WITH (FORCE)'; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
