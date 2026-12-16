# DynamoDB Local
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := DynamoDB Local
SERVICE := dynamodb
COMPOSE := docker compose
ALL     := $(COMPOSE)
comma := ,
DDB := $(COMPOSE) --progress quiet run --rm -T --quiet-pull cli dynamodb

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

.PHONY: help check docker up down stop restart update status logs stats shell info tables \
        create-table describe put scan aws drop-table clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 8000 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  Endpoint:  $(C)http://localhost:$$port$(N)\n  Nos teus apps:\n    $(C)export AWS_ENDPOINT_URL_DYNAMODB=http://localhost:$$port AWS_REGION=us-east-1$(N)\n    $(C)export AWS_ACCESS_KEY_ID=local AWS_SECRET_ACCESS_KEY=local$(N)\n\n"

##@ Tabelas

tables: check ## Lista as tabelas
	@$(DDB) list-tables --query 'TableNames[]' --output table

create-table: check ## Cria uma tabela com chaves de texto (TABLE=pedidos PK=cliente SK=data)
	@$(call need,TABLE,make create-table TABLE=pedidos PK=cliente SK=data)
	@$(call need,PK,make create-table TABLE=pedidos PK=cliente SK=data)
	@$(DDB) create-table --table-name "$(TABLE)" --billing-mode PAY_PER_REQUEST \
		--attribute-definitions AttributeName=$(PK),AttributeType=S $(if $(SK),AttributeName=$(SK)$(comma)AttributeType=S) \
		--key-schema AttributeName=$(PK),KeyType=HASH $(if $(SK),AttributeName=$(SK)$(comma)KeyType=RANGE) \
		--query 'TableDescription.[TableName,TableStatus]' --output text

describe: check ## Mostra os detalhes de uma tabela (TABLE=pedidos)
	@$(call need,TABLE,make describe TABLE=pedidos)
	@$(DDB) describe-table --table-name "$(TABLE)"

##@ Itens

put: check ## Grava um item (TABLE=pedidos ITEM='{"cliente":{"S":"ana"}}')
	@$(call need,TABLE,make put TABLE=pedidos ITEM='{\"cliente\":{\"S\":\"ana\"}}')
	@$(if $(ITEM),true,$(call need,ITEM,make put TABLE=pedidos ITEM='{\"cliente\":{\"S\":\"ana\"}}'))
	@$(DDB) put-item --table-name "$(TABLE)" --item '$(ITEM)' && printf "$(G)Gravado.$(N)\n"

scan: check ## Mostra até 20 itens (TABLE=pedidos)
	@$(call need,TABLE,make scan TABLE=pedidos)
	@$(DDB) scan --table-name "$(TABLE)" --max-items 20 --query Items

aws: check ## Executa qualquer comando do DynamoDB na AWS CLI (CMD="list-tables")
	@$(call need,CMD,make aws CMD="list-tables")
	@$(DDB) $(CMD)

##@ Perigo

drop-table: check ## Apaga uma tabela (TABLE=pedidos)
	@$(call need,TABLE,make drop-table TABLE=pedidos)
	@if $(call ask,Apagar a tabela $(TABLE)?); then \
		$(DDB) delete-table --table-name "$(TABLE)" --query 'TableDescription.TableName' --output text; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
