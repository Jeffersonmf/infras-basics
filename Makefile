# Liga e desliga várias infras de uma vez. Cada pasta também tem o seu próprio Makefile.
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

# Em ordem de subida: quem depende de outro vem depois
ALL := postgres cockroachdb mongodb scylladb dynamodb clickhouse redis valkey \
       kafka nats rabbitmq debezium minio opensearch temporal keycloak \
       observability backstage k3s argocd

# Dependências: pedir a da esquerda sobe também as da direita
DEPS_debezium := kafka postgres
DEPS_argocd   := k3s

# Cores
B := \033[1m
C := \033[36m
G := \033[32m
Y := \033[33m
R := \033[31m
N := \033[0m

# S="postgres kafka" escolhe as infras. S=all escolhe todas.
WANTED  := $(if $(filter all,$(S)),$(ALL),$(S))
UNKNOWN := $(filter-out $(ALL),$(WANTED))
PICKED  := $(filter $(WANTED),$(ALL))
WITHDEP := $(filter $(PICKED) $(foreach s,$(PICKED),$(DEPS_$(s))),$(ALL))
reverse  = $(if $(1),$(call reverse,$(wordlist 2,$(words $(1)),$(1))) $(firstword $(1)))

.PHONY: help check docker need-s up down restart status stats info clean

##@ Comandos

help: ## Mostra esta ajuda
	@printf "\n$(B)Infras Basics$(N)   uso: make $(C)<comando>$(N) [S=\"postgres kafka\"]\n"
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n$(B)%s$(N)\n", substr($$0, 5) } \
		/^[a-z0-9-]+:.*## / { printf "  $(C)%-10s$(N) %s\n", $$1, $$2 }' $(firstword $(MAKEFILE_LIST))
	@printf "\n$(B)Infras$(N)\n" && echo "$(ALL)" | fold -s -w 70 | sed 's/^/  /' && echo

check:
	@docker info >/dev/null 2>&1 || { \
		printf "$(R)O Docker não está rodando.$(N) Ligue com: $(C)make docker$(N)\n"; exit 1; }

need-s:
	@[ -n "$(S)" ] || { printf "$(R)Faltou S.$(N) Exemplo: $(C)make $(firstword $(MAKECMDGOALS)) S=\"postgres kafka\"$(N)\n"; exit 1; }
	@[ -z "$(UNKNOWN)" ] || { printf "$(R)Não conheço: $(UNKNOWN).$(N) Veja os nomes com: $(C)make$(N)\n"; exit 1; }

docker: ## Liga o Colima com Rosetta 2 e virtiofs
	@colima start --vm-type vz --vz-rosetta --mount-type virtiofs

up: need-s check ## Sobe as infras escolhidas e o que elas precisam (S="postgres kafka" ou S=all)
	@for s in $(WITHDEP); do printf "$(B)▸ $$s$(N)\n"; $(MAKE) -C $$s --no-print-directory up || exit 1; done

down: check ## Desliga as escolhidas, ou todas se não passar S (os dados ficam)
	@[ -z "$(UNKNOWN)" ] || { printf "$(R)Não conheço: $(UNKNOWN).$(N) Veja os nomes com: $(C)make$(N)\n"; exit 1; }
	@for s in $(call reverse,$(if $(S),$(PICKED),$(filter-out argocd,$(ALL)))); do \
		c=$$s; [ "$$s" = argocd ] && c=k3s; \
		[ -n "$$(docker ps -q --filter name=^infra-$$c)" ] || [ -n "$$(docker ps -aq --filter label=com.docker.compose.project=infra-$$s)" ] || continue; \
		printf "$(B)▸ $$s$(N)\n"; $(MAKE) -C $$s --no-print-directory down || exit 1; done

restart: need-s check ## Reinicia as infras escolhidas (S="postgres kafka")
	@for s in $(PICKED); do printf "$(B)▸ $$s$(N)\n"; $(MAKE) -C $$s --no-print-directory restart || exit 1; done

status: check ## Mostra o que está rodando
	@docker ps -a --filter name=^infra- --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

stats: check ## Painel fixo com estado, CPU e memória de todas (q sai)
	@./stats.sh

info: need-s check ## Mostra como conectar nas infras escolhidas (S="postgres kafka")
	@for s in $(PICKED); do $(MAKE) -C $$s --no-print-directory info; done

##@ Perigo

clean: need-s check ## Desliga e APAGA os dados das infras escolhidas (S="postgres kafka")
	@printf "$(Y)Isso apaga TODOS os dados de: $(PICKED).$(N)\n"
	@[ "$(FORCE)" = "1" ] || { printf "Continuar? [s/N] "; read -r r; [[ "$$r" =~ ^[sSyY]$$ ]]; } || { echo "Cancelado."; exit 1; }; \
	for s in $(call reverse,$(PICKED)); do printf "$(B)▸ $$s$(N)\n"; $(MAKE) -C $$s --no-print-directory clean FORCE=1 || exit 1; done
