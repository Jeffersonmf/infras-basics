# ScyllaDB
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := ScyllaDB
SERVICE := scylladb
COMPOSE := docker compose
ALL     := $(COMPOSE)
RUN := $(COMPOSE) exec -T $(SERVICE)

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

.PHONY: help check docker up down stop restart update status logs stats shell info cqlsh \
        keyspaces tables cql create-keyspace nodes nodetool drop-keyspace clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 9042 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  CQL:        $(C)localhost:$$port$(N) (sem usuário e senha)\n  Datacenter: $(C)datacenter1$(N)\n\n"

##@ CQL

cqlsh: check ## Abre o cqlsh (KEYSPACE=loja opcional)
	@$(COMPOSE) exec $(SERVICE) cqlsh $(if $(KEYSPACE),-k $(KEYSPACE))

keyspaces: check ## Lista os keyspaces
	@$(RUN) cqlsh -e 'DESCRIBE KEYSPACES'

tables: check ## Lista as tabelas (KEYSPACE=loja)
	@$(call need,KEYSPACE,make tables KEYSPACE=loja)
	@$(RUN) cqlsh -k "$(KEYSPACE)" -e 'DESCRIBE TABLES'

cql: check ## Executa um arquivo .cql (FILE=schema.cql)
	@$(call need,FILE,make cql FILE=schema.cql)
	@$(RUN) cqlsh $(if $(KEYSPACE),-k $(KEYSPACE)) < "$(FILE)"

create-keyspace: check ## Cria um keyspace (NAME=loja)
	@$(call need,NAME,make create-keyspace NAME=loja)
	@$(RUN) cqlsh -e "CREATE KEYSPACE $(NAME) WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 1}"

##@ Nó

nodes: check ## Mostra o estado do nó (UN = tudo certo)
	@$(RUN) nodetool status

nodetool: check ## Executa o nodetool (CMD="tablestats loja")
	@$(call need,CMD,make nodetool CMD="tablestats loja")
	@$(RUN) nodetool $(CMD)

##@ Perigo

drop-keyspace: check ## Apaga um keyspace (NAME=loja)
	@$(call need,NAME,make drop-keyspace NAME=loja)
	@if $(call ask,Apagar o keyspace $(NAME)?); then \
		$(RUN) cqlsh -e 'DROP KEYSPACE $(NAME)'; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
