# Apache Kafka
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Apache Kafka
SERVICE := kafka
COMPOSE := docker compose
ALL     := $(COMPOSE) --profile ui
BIN    := /opt/kafka/bin
SERVER := --bootstrap-server kafka:19092
RUN    := $(COMPOSE) exec -T $(SERVICE)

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
        topics create-topic describe produce consume groups lag delete-topic clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 9092 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  Bootstrap:        $(C)localhost:$$port$(N)\n  Outro container:  $(C)kafka:19092$(N) (rede infra-kafka_default)\n  Interface web:    $(C)make ui$(N)\n\n"

ui: check ## Sobe a interface web (Kafka UI) e abre no navegador
	@$(ALL) up -d --wait --wait-timeout 240
	@url="http://localhost:$$($(ALL) port kafka-ui 8080 | cut -d: -f2)" && \
	printf "\n$(G)● Kafka UI no ar$(N)  $(C)$$url$(N)\n\n" && \
	{ open "$$url" || xdg-open "$$url"; } >/dev/null 2>&1 || true

##@ Tópicos

topics: check ## Lista os tópicos
	@$(RUN) $(BIN)/kafka-topics.sh $(SERVER) --list

create-topic: check ## Cria um tópico (TOPIC=pedidos PARTITIONS=3)
	@$(call need,TOPIC,make create-topic TOPIC=pedidos PARTITIONS=3)
	@$(RUN) $(BIN)/kafka-topics.sh $(SERVER) --create --topic "$(TOPIC)" --partitions $(or $(PARTITIONS),1) --replication-factor 1

describe: check ## Mostra os detalhes de um tópico (TOPIC=pedidos)
	@$(call need,TOPIC,make describe TOPIC=pedidos)
	@$(RUN) $(BIN)/kafka-topics.sh $(SERVER) --describe --topic "$(TOPIC)"

##@ Mensagens

produce: check ## Envia mensagens, uma por linha (TOPIC=pedidos, Ctrl+D sai)
	@$(call need,TOPIC,make produce TOPIC=pedidos)
	@$(COMPOSE) exec $(if $(shell [ -t 0 ] && echo tty),,-T) $(SERVICE) $(BIN)/kafka-console-producer.sh $(SERVER) --topic "$(TOPIC)"

consume: check ## Lê desde o início (TOPIC=pedidos, GROUP=app opcional)
	@$(call need,TOPIC,make consume TOPIC=pedidos)
	@$(COMPOSE) exec $(if $(shell [ -t 0 ] && echo tty),,-T) $(SERVICE) $(BIN)/kafka-console-consumer.sh $(SERVER) --topic "$(TOPIC)" --from-beginning $(if $(GROUP),--group "$(GROUP)") $(if $(MAX),--max-messages $(MAX))

groups: check ## Lista os grupos de consumidores
	@$(RUN) $(BIN)/kafka-consumer-groups.sh $(SERVER) --list

lag: check ## Mostra o atraso de um grupo (GROUP=app)
	@$(call need,GROUP,make lag GROUP=app)
	@$(RUN) $(BIN)/kafka-consumer-groups.sh $(SERVER) --describe --group "$(GROUP)"

##@ Perigo

delete-topic: check ## Apaga um tópico (TOPIC=pedidos)
	@$(call need,TOPIC,make delete-topic TOPIC=pedidos)
	@if $(call ask,Apagar o tópico $(TOPIC)?); then \
		$(RUN) $(BIN)/kafka-topics.sh $(SERVER) --delete --topic "$(TOPIC)"; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
