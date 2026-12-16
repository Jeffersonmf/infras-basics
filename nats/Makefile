# NATS
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := NATS
SERVICE := nats
COMPOSE := docker compose
ALL     := $(COMPOSE)
CLI := $(COMPOSE) --progress quiet run --rm -T --quiet-pull cli nats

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

.PHONY: help check docker up down stop restart update status logs stats shell info pub sub \
        streams create-stream messages nats drop-stream clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 4222 | cut -d: -f2) && web=$$($(COMPOSE) port $(SERVICE) 8222 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  URL:            $(C)nats://localhost:$$port$(N)\n  Monitoramento:  $(C)http://localhost:$$web$(N)\n\n"

##@ Mensagens

pub: check ## Publica uma mensagem (SUBJECT=pedidos.novo MSG="ola")
	@$(call need,SUBJECT,make pub SUBJECT=pedidos.novo MSG=ola)
	@$(call need,MSG,make pub SUBJECT=pedidos.novo MSG=ola)
	@$(CLI) pub "$(SUBJECT)" "$(MSG)"

sub: check ## Escuta um assunto em tempo real (SUBJECT='pedidos.>', Ctrl+C sai)
	@$(call need,SUBJECT,make sub SUBJECT='pedidos.>')
	@$(COMPOSE) --progress quiet run --rm --quiet-pull cli nats sub "$(SUBJECT)"

##@ JetStream

streams: check ## Lista os streams
	@$(CLI) stream ls

create-stream: check ## Cria um stream que guarda as mensagens (STREAM=PEDIDOS SUBJECT='pedidos.>')
	@$(call need,STREAM,make create-stream STREAM=PEDIDOS SUBJECT='pedidos.>')
	@$(call need,SUBJECT,make create-stream STREAM=PEDIDOS SUBJECT='pedidos.>')
	@$(CLI) stream add "$(STREAM)" --subjects "$(SUBJECT)" --defaults

messages: check ## Mostra as mensagens guardadas (STREAM=PEDIDOS)
	@$(call need,STREAM,make messages STREAM=PEDIDOS)
	@$(CLI) sub --stream "$(STREAM)" --all --count "$$($(CLI) stream info "$(STREAM)" --json | sed -nE 's/.*"messages": ([0-9]+).*/\1/p' | head -1)" --timeout 5s

nats: check ## Executa qualquer comando do cliente nats (CMD="server check connection")
	@$(call need,CMD,make nats CMD="server check connection")
	@$(CLI) $(CMD)

##@ Perigo

drop-stream: check ## Apaga um stream (STREAM=PEDIDOS)
	@$(call need,STREAM,make drop-stream STREAM=PEDIDOS)
	@if $(call ask,Apagar o stream $(STREAM) e as mensagens?); then $(CLI) stream rm -f "$(STREAM)"; else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
