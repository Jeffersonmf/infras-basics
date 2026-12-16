# OpenSearch
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := OpenSearch
SERVICE := opensearch
COMPOSE := docker compose
ALL     := $(COMPOSE) --profile ui
CURL := $(COMPOSE) exec -T $(SERVICE) curl -sS --fail-with-body
API  := http://localhost:9200
JSON := -H 'Content-Type: application/json'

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
        health indices create-index put search drop-index clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 9200 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  API:            $(C)http://localhost:$$port$(N) (sem senha)\n  Interface web:  $(C)make ui$(N)\n\n"

ui: check ## Sobe o OpenSearch Dashboards e abre no navegador
	@$(ALL) up -d --wait --wait-timeout 300
	@url="http://localhost:$$($(ALL) port dashboards 5601 | cut -d: -f2)" && \
	printf "\n$(G)● Dashboards no ar$(N)  $(C)$$url$(N)\n\n" && $(call open,$$url)

##@ Índices e busca

health: check ## Mostra a saúde do cluster
	@$(CURL) "$(API)/_cluster/health?pretty"

indices: check ## Lista os índices
	@$(CURL) "$(API)/_cat/indices?v&s=index&expand_wildcards=open"

create-index: check ## Cria um índice (INDEX=produtos)
	@$(call need,INDEX,make create-index INDEX=produtos)
	@$(CURL) -X PUT "$(API)/$(INDEX)" $(JSON) -d '{"settings":{"number_of_replicas":0}}'; echo

put: check ## Grava um documento .json (INDEX=produtos FILE=produto.json)
	@$(call need,INDEX,make put INDEX=produtos FILE=produto.json)
	@$(call need,FILE,make put INDEX=produtos FILE=produto.json)
	@$(CURL) -X POST "$(API)/$(INDEX)/_doc?refresh=true&pretty" $(JSON) --data-binary @- < "$(FILE)"

search: check ## Busca em um índice (INDEX=produtos Q="cafe")
	@$(call need,INDEX,make search INDEX=produtos Q=cafe)
	@$(CURL) -G "$(API)/$(INDEX)/_search?pretty" --data-urlencode 'q=$(or $(Q),*)'

##@ Perigo

drop-index: check ## Apaga um índice (INDEX=produtos)
	@$(call need,INDEX,make drop-index INDEX=produtos)
	@if $(call ask,Apagar o índice $(INDEX)?); then $(CURL) -X DELETE "$(API)/$(INDEX)"; echo; else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
