# K3s
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := K3s
SERVICE := k3s
COMPOSE := docker compose
ALL     := $(COMPOSE)
KUBECTL := $(COMPOSE) exec -T $(SERVICE) kubectl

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

.PHONY: help check docker up down stop restart update status logs stats shell info \
        kubeconfig k nodes pods services events apply delete load-image clean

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

info: kubeconfig ## Mostra como conectar
	@http=$$($(COMPOSE) port $(SERVICE) 80 | cut -d: -f2) && https=$$($(COMPOSE) port $(SERVICE) 443 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  kubectl:  $(C)export KUBECONFIG=$(CURDIR)/kubeconfig$(N)\n  Ingress:  $(C)http://localhost:$$http$(N) e $(C)https://localhost:$$https$(N)\n\n"

kubeconfig: check ## Gera o arquivo kubeconfig nesta pasta (não mexe no ~/.kube)
	@port=$$($(COMPOSE) port $(SERVICE) 6443 | cut -d: -f2) && umask 077 && \
	if $(COMPOSE) exec -T $(SERVICE) cat /etc/rancher/k3s/k3s.yaml > kubeconfig.tmp; \
	then sed "s/127.0.0.1:6443/127.0.0.1:$$port/" kubeconfig.tmp > kubeconfig; rm -f kubeconfig.tmp; \
	else rm -f kubeconfig.tmp; exit 1; fi

##@ Cluster

k: check ## Executa o kubectl (CMD="get svc -A")
	@$(call need,CMD,make k CMD="get svc -A")
	@$(KUBECTL) $(CMD)

nodes: check ## Lista os nós
	@$(KUBECTL) get nodes -o wide

pods: check ## Lista os pods de todos os namespaces
	@$(KUBECTL) get pods -A

services: check ## Lista os services e ingresses
	@$(KUBECTL) get svc,ingress -A

events: check ## Mostra os últimos eventos
	@$(KUBECTL) get events -A --sort-by=.lastTimestamp | tail -30

##@ Aplicações

apply: check ## Aplica um manifesto (FILE=app.yaml)
	@$(call need,FILE,make apply FILE=app.yaml)
	@$(KUBECTL) apply -f - < "$(FILE)"

delete: check ## Remove o que o manifesto criou (FILE=app.yaml)
	@$(call need,FILE,make delete FILE=app.yaml)
	@$(KUBECTL) delete -f - < "$(FILE)"

load-image: check ## Leva uma imagem local do Docker para o cluster (IMAGE=app:dev)
	@$(call need,IMAGE,make load-image IMAGE=app:dev)
	@set -o pipefail; docker save "$(IMAGE)" | $(COMPOSE) exec -T $(SERVICE) ctr -n k8s.io images import -

##@ Perigo

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v && rm -f kubeconfig; \
	else echo "Cancelado."; fi
