# Observabilidade
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Observabilidade
SERVICE := lgtm
COMPOSE := docker compose
ALL     := $(COMPOSE)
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
        reload targets query test-trace clean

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
	@web=$$($(COMPOSE) port $(SERVICE) 3000 | cut -d: -f2) && prom=$$($(COMPOSE) port $(SERVICE) 9090 | cut -d: -f2) && grpc=$$($(COMPOSE) port $(SERVICE) 4317 | cut -d: -f2) && http=$$($(COMPOSE) port $(SERVICE) 4318 | cut -d: -f2) && \
	printf "\n$(G)● $(TITLE) no ar$(N)\n  Grafana:     $(C)http://localhost:$$web$(N)\n  Prometheus:  $(C)http://localhost:$$prom$(N)\n  Nos teus apps:\n    $(C)export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:$$http$(N)  (HTTP, ou gRPC na $$grpc)\n\n"

ui: check ## Abre o Grafana no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 3000 | cut -d: -f2)" && echo "$$url" && $(call open,$$url)

##@ Métricas

reload: check ## Aplica o que mudou na pasta scrape/, sem reiniciar
	@curl -fsS -X POST "http://localhost:$$($(COMPOSE) port $(SERVICE) 9090 | cut -d: -f2)/-/reload" && printf "$(G)Configuração aplicada.$(N)\n"

targets: check ## Mostra se o Prometheus consegue ler cada alvo
	@curl -fsS "http://localhost:$$($(COMPOSE) port $(SERVICE) 9090 | cut -d: -f2)/api/v1/targets?state=active" | \
	tr ',' '\n' | sed -nE -e 's/^"scrapeUrl":"(.*)"$$/\1/p' -e 's/^"lastError":"(.+)"$$/  erro: \1/p' -e 's/^"health":"(.*)"$$/  estado: \1/p'

query: check ## Executa uma consulta PromQL (Q='up')
	@$(call need,Q,make query Q='up')
	@curl -fsS -G "http://localhost:$$($(COMPOSE) port $(SERVICE) 9090 | cut -d: -f2)/api/v1/query" --data-urlencode 'query=$(Q)'; echo

test-trace: check ## Envia um trace de teste (procure por "teste-make" no Tempo)
	@now=$$(date +%s) && id=$$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n') && \
	curl -fsS -o /dev/null "http://localhost:$$($(COMPOSE) port $(SERVICE) 4318 | cut -d: -f2)/v1/traces" -H 'Content-Type: application/json' -d \
	"{\"resourceSpans\":[{\"resource\":{\"attributes\":[{\"key\":\"service.name\",\"value\":{\"stringValue\":\"teste-make\"}}]},\"scopeSpans\":[{\"spans\":[{\"traceId\":\"$$id\",\"spanId\":\"$${id:0:16}\",\"name\":\"ola\",\"kind\":1,\"startTimeUnixNano\":\"$${now}000000000\",\"endTimeUnixNano\":\"$${now}250000000\"}]}]}]}" && \
	printf "$(G)Enviado.$(N) Trace ID: $$id\n"

##@ Perigo

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
