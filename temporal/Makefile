# Temporal
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Temporal
SERVICE := temporal
COMPOSE := docker compose
ALL     := $(COMPOSE)
# NS=nome escolhe o namespace (padrão: default)
NS := default
T  := $(COMPOSE) exec -T $(SERVICE) temporal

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
        namespaces create-namespace workflows start show terminate clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 7233 | cut -d: -f2) && web=$$($(COMPOSE) port $(SERVICE) 8233 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  Endereço:   $(C)localhost:$$port$(N)\n  Namespace:  $(C)default$(N)\n  Console:    $(C)http://localhost:$$web$(N)\n\n"

ui: check ## Abre o console no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 8233 | cut -d: -f2)" && echo "$$url" && $(call open,$$url)

##@ Namespaces e workflows (aceitam NS=nome)

namespaces: check ## Lista os namespaces
	@$(T) operator namespace list | grep -E '^ +NamespaceInfo.Name ' | awk '{print $$2}'

create-namespace: check ## Cria um namespace (NAME=loja)
	@$(call need,NAME,make create-namespace NAME=loja)
	@$(T) operator namespace create --namespace "$(NAME)"

workflows: check ## Lista os workflows
	@$(T) workflow list --namespace "$(NS)"

start: check ## Inicia um workflow (TYPE=Pedido QUEUE=pedidos INPUT='{"id":1}')
	@$(call need,TYPE,make start TYPE=Pedido QUEUE=pedidos)
	@$(call need,QUEUE,make start TYPE=Pedido QUEUE=pedidos)
	@$(T) workflow start --namespace "$(NS)" --type "$(TYPE)" --task-queue "$(QUEUE)" $(if $(INPUT),--input '$(INPUT)') $(if $(ID),--workflow-id "$(ID)")

show: check ## Mostra o histórico de um workflow (ID=pedido-1)
	@$(call need,ID,make show ID=pedido-1)
	@$(T) workflow show --namespace "$(NS)" --workflow-id "$(ID)"

terminate: check ## Encerra um workflow (ID=pedido-1)
	@$(call need,ID,make terminate ID=pedido-1)
	@$(T) workflow terminate --namespace "$(NS)" --workflow-id "$(ID)" --reason "encerrado pelo make"

##@ Perigo

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
