# RabbitMQ
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := RabbitMQ
SERVICE := rabbitmq
COMPOSE := docker compose
ALL     := $(COMPOSE)
# Usuário e senha vêm das variáveis do próprio container
ADMIN := $(COMPOSE) exec -T $(SERVICE) sh -c 'exec rabbitmqadmin --username "$$RABBITMQ_DEFAULT_USER" --password "$$RABBITMQ_DEFAULT_PASS" "$$@"' rabbitmqadmin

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
        queues create-queue publish peek exchanges connections purge drop-queue clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 5672 | cut -d: -f2) && web=$$($(COMPOSE) port $(SERVICE) 15672 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e PORT=$$port -e WEB=$$web $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  URL:      $(C)amqp://%s:%s@localhost:%s$(N)\n  Console:  $(C)http://localhost:%s$(N) (mesmo usuário e senha)\n\n" \
		"$$RABBITMQ_DEFAULT_USER" "$$RABBITMQ_DEFAULT_PASS" "$$PORT" "$$WEB"'

ui: check ## Abre o console no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 15672 | cut -d: -f2)" && echo "$$url" && $(call open,$$url)

##@ Filas e mensagens

queues: check ## Lista as filas e quantas mensagens têm
	@$(COMPOSE) exec -T $(SERVICE) rabbitmqctl -q list_queues name type messages consumers --formatter pretty_table

create-queue: check ## Cria uma fila durável (QUEUE=pedidos)
	@$(call need,QUEUE,make create-queue QUEUE=pedidos)
	@$(ADMIN) declare queue --name "$(QUEUE)" --type quorum --durable true && printf "$(G)Fila $(QUEUE) criada.$(N)\n"

publish: check ## Envia uma mensagem para a fila (QUEUE=pedidos MSG="ola")
	@$(call need,QUEUE,make publish QUEUE=pedidos MSG=ola)
	@$(call need,MSG,make publish QUEUE=pedidos MSG=ola)
	@$(ADMIN) publish message --routing-key "$(QUEUE)" --payload "$(MSG)"

peek: check ## Espia as mensagens sem tirar da fila (QUEUE=pedidos COUNT=10)
	@$(call need,QUEUE,make peek QUEUE=pedidos)
	@$(ADMIN) get messages --queue "$(QUEUE)" --count $(or $(COUNT),10) --ack-mode ack_requeue_true

exchanges: check ## Lista as exchanges
	@$(COMPOSE) exec -T $(SERVICE) rabbitmqctl -q list_exchanges name type --formatter pretty_table

connections: check ## Lista as conexões abertas
	@$(COMPOSE) exec -T $(SERVICE) rabbitmqctl -q list_connections user peer_host state --formatter pretty_table

##@ Perigo

purge: check ## Esvazia uma fila (QUEUE=pedidos)
	@$(call need,QUEUE,make purge QUEUE=pedidos)
	@if $(call ask,Apagar todas as mensagens da fila $(QUEUE)?); then \
		$(COMPOSE) exec -T $(SERVICE) rabbitmqctl -q purge_queue "$(QUEUE)"; else echo "Cancelado."; fi

drop-queue: check ## Apaga uma fila (QUEUE=pedidos)
	@$(call need,QUEUE,make drop-queue QUEUE=pedidos)
	@if $(call ask,Apagar a fila $(QUEUE)?); then \
		$(COMPOSE) exec -T $(SERVICE) rabbitmqctl -q delete_queue "$(QUEUE)"; else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
