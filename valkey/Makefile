# Valkey
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Valkey
SERVICE := valkey
COMPOSE := docker compose
ALL     := $(COMPOSE)
# A senha vem da variável REDISCLI_AUTH do próprio container.
CLI := $(COMPOSE) exec -T $(SERVICE) valkey-cli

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

.PHONY: help check docker up down stop restart update status logs stats shell info cli cmd \
        ping keys bigkeys memory clients monitor flush clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 6379 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e PORT=$$port $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  URL: $(C)redis://:%s@localhost:%s$(N)\n\n" \
		"$$REDISCLI_AUTH" "$$PORT"'

##@ Valkey

cli: check ## Abre o valkey-cli
	@$(COMPOSE) exec $(SERVICE) valkey-cli

cmd: check ## Executa um comando (CMD="SET nome valor")
	@$(call need,CMD,make cmd CMD="SET nome valor")
	@$(CLI) $(CMD)

ping: check ## Testa se responde
	@$(CLI) ping

keys: check ## Lista até 100 chaves (PATTERN='user:*')
	@$(CLI) --scan --pattern '$(or $(PATTERN),*)' | head -100

bigkeys: check ## Procura as maiores chaves
	@$(CLI) --bigkeys

memory: check ## Mostra a memória usada e o total de chaves
	@$(CLI) info memory | grep -E '^(used_memory_human|used_memory_peak_human|maxmemory_human|maxmemory_policy)'
	@printf "dbsize:"; $(CLI) dbsize

clients: check ## Lista os clientes conectados
	@$(CLI) client list

monitor: check ## Mostra os comandos em tempo real (Ctrl+C sai)
	@$(COMPOSE) exec $(SERVICE) valkey-cli monitor

##@ Perigo

flush: check ## Apaga todas as chaves
	@if $(call ask,Apagar todas as chaves do $(TITLE)?); then $(CLI) flushall; else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
