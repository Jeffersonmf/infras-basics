# Debezium
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Debezium
SERVICE := debezium
COMPOSE := docker compose
ALL     := $(COMPOSE)
# DB=nome escolhe o banco do Postgres (padrão: o banco criado na pasta ../postgres).
CURL   := $(COMPOSE) exec -T $(SERVICE) curl -fsS
API    := http://localhost:8083/connectors
PG     := docker exec -i infra-postgres
# Nome do conector: NAME, ou o nome do banco
PGDB    = $$($(PG) sh -c 'echo "$${DB:-$$POSTGRES_DB}"')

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

.PHONY: help check docker up down stop restart update status logs stats shell info deps \
        connect connectors errors restart-connector plugins disconnect clean

##@ Geral

help: ## Mostra esta ajuda
	@printf "\n$(B)$(TITLE)$(N)   uso: make $(C)<comando>$(N) [VAR=valor]\n"
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n$(B)%s$(N)\n", substr($$0, 5) } \
		/^[a-z0-9-]+:.*## / { printf "  $(C)%-18s$(N) %s\n", $$1, $$2 }' $(firstword $(MAKEFILE_LIST))
	@echo

check:
	@docker info >/dev/null 2>&1 || { \
		printf "$(R)O Docker não está rodando.$(N) Ligue com: $(C)make docker$(N)\n"; exit 1; }

docker: ## Liga o Colima com Rosetta 2 e virtiofs
	@colima start --vm-type vz --vz-rosetta --mount-type virtiofs

up: check deps ## Sobe e espera ficar pronto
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
	@port=$$($(COMPOSE) port $(SERVICE) 8083 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  API:       $(C)http://localhost:$$port$(N)\n  Próximo:   $(C)make connect TABLES=public.pedidos$(N)\n\n"

deps:
	@for c in kafka postgres; do \
		[ "$$(docker inspect -f '{{.State.Running}}' infra-$$c 2>/dev/null)" = "true" ] || { \
			printf "$(R)O $$c não está rodando.$(N) Suba antes com: $(C)make -C ../$$c up$(N)\n"; exit 1; }; \
	done
	@[ "$$($(PG) sh -c 'psql -U "$$POSTGRES_USER" -d "$$POSTGRES_DB" -Atc "show wal_level"')" = "logical" ] || { \
		printf "$(R)O Postgres está sem wal_level=logical.$(N) Recrie com: $(C)make -C ../postgres down up$(N)\n"; exit 1; }

##@ Conectores

connect: check deps ## Captura tabelas do Postgres (TABLES=public.a,public.b DB=app)
	@$(call need,TABLES,make connect TABLES=public.pedidos DB=app)
	@user=$$($(PG) printenv POSTGRES_USER) && pass=$$($(PG) printenv POSTGRES_PASSWORD) && \
	db="$(or $(DB),$$($(PG) printenv POSTGRES_DB))" && name="$(or $(NAME),$$db)" && slot="debezium_$$(echo "$$name" | tr 'A-Z.-' 'a-z__')" && \
	printf '{"connector.class":"io.debezium.connector.postgresql.PostgresConnector","plugin.name":"pgoutput","publication.autocreate.mode":"filtered","decimal.handling.mode":"string","database.hostname":"postgres","database.port":"5432","database.user":"%s","database.password":"%s","database.dbname":"%s","topic.prefix":"%s","slot.name":"%s","publication.name":"%s","table.include.list":"%s"}' \
		"$$user" "$$pass" "$$db" "$$name" "$$slot" "$$slot" "$(TABLES)" | \
	$(CURL) -o /dev/null -X PUT -H 'Content-Type: application/json' -d @- "$(API)/$$name/config" && \
	printf "$(G)Conector $$name criado.$(N) Veja as mudanças com:\n" && \
	for t in $$(echo "$(TABLES)" | tr ',' ' '); do printf "  $(C)make -C ../kafka consume TOPIC=$$name.$$t$(N)\n"; done

connectors: check ## Lista os conectores e o estado de cada um
	@$(CURL) "$(API)?expand=status" | $(COMPOSE) exec -T $(SERVICE) python3 -c 'import json,sys; \
	[print(n.ljust(24), v["status"]["connector"]["state"].ljust(10), "tarefas:", ", ".join(t["state"] for t in v["status"]["tasks"]) or "nenhuma") for n, v in sorted(json.load(sys.stdin).items())]'

errors: check ## Mostra o erro de um conector que falhou (NAME=app)
	@$(call need,NAME,make errors NAME=app)
	@$(CURL) "$(API)/$(NAME)/status" | $(COMPOSE) exec -T $(SERVICE) python3 -c 'import json,sys; s=json.load(sys.stdin); \
	print("\n".join(x["trace"] for x in [s["connector"]]+s["tasks"] if x.get("trace")) or "Sem erros.")'

restart-connector: check ## Reinicia um conector (NAME=app)
	@$(call need,NAME,make restart-connector NAME=app)
	@$(CURL) -o /dev/null -X POST "$(API)/$(NAME)/restart?includeTasks=true" && printf "$(G)Reiniciado.$(N)\n"

plugins: check ## Lista os bancos suportados
	@$(CURL) http://localhost:8083/connector-plugins | tr ',' '\n' | sed -nE 's/.*"class":"([^"]*)".*/\1/p'

##@ Perigo

disconnect: check deps ## Remove um conector e o slot dele no Postgres (NAME=app)
	@$(call need,NAME,make disconnect NAME=app)
	@if $(call ask,Remover o conector $(NAME)?); then CONNECTOR="$(NAME)" $(MAKE) --no-print-directory _remove; else echo "Cancelado."; fi

# Remove o conector $$CONNECTOR e, se for do Postgres, o slot dele. Sem apagar o slot, o Postgres
# guardaria o WAL para sempre e encheria o disco.
# O nome vem da API do Connect, que não tem senha. Por isso chega por variável de ambiente e é
# validado: escrito direto no comando, um nome com crases seria executado pelo shell.
_remove:
	@[[ "$$CONNECTOR" =~ ^[A-Za-z0-9._-]+$$ ]] || { \
		printf "$(R)Nome de conector inesperado:$(N) %q\nRemova pela API do Connect antes de continuar.\n" "$$CONNECTOR"; exit 1; }; \
	cfg=$$($(CURL) "$(API)/$$CONNECTOR/config") && $(CURL) -X DELETE "$(API)/$$CONNECTOR" || exit 1; \
	db=$$(echo "$$cfg" | sed -nE 's/.*"database.dbname":"([^"]*)".*/\1/p'); slot=$$(echo "$$cfg" | sed -nE 's/.*"slot.name":"([^"]*)".*/\1/p'); \
	[[ "$$db" =~ ^[A-Za-z0-9_-]+$$ && "$$slot" =~ ^[a-z0-9_]+$$ ]] || { \
		printf "$(G)Conector %s removido$(N) (sem slot do Postgres para limpar).\n" "$$CONNECTOR"; exit 0; }; \
	for i in 1 2 3 4 5 6 7 8 9 10; do \
		printf '%s\n' "SELECT pg_drop_replication_slot(slot_name) FROM pg_replication_slots WHERE slot_name = :'slot';" 'DROP PUBLICATION IF EXISTS :"slot";' | \
		$(PG) sh -c 'exec psql -q -U "$$POSTGRES_USER" -d "$$1" -v ON_ERROR_STOP=1 -v slot="$$2"' sh "$$db" "$$slot" >/dev/null 2>&1 && \
		{ printf "$(G)Conector %s removido.$(N)\n" "$$CONNECTOR"; exit 0; }; sleep 1; \
	done; printf "$(R)O conector saiu, mas o slot %s continua no Postgres.$(N)\n" "$$slot"; exit 1

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		for n in $$($(CURL) "$(API)" 2>/dev/null | tr -d '[]"' | tr ',' ' '); do CONNECTOR="$$n" $(MAKE) --no-print-directory _remove || exit 1; done; \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
