# Keycloak
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Keycloak
SERVICE := keycloak
COMPOSE := docker compose
ALL     := $(COMPOSE)
# Faz login com o admin do próprio container e executa o kcadm
KC  := $(COMPOSE) exec -T $(SERVICE) sh -c 'PATH=$$PATH:/opt/keycloak/bin; kcadm.sh config credentials --server http://localhost:8080 --realm master --user "$$KC_BOOTSTRAP_ADMIN_USERNAME" --password "$$KC_BOOTSTRAP_ADMIN_PASSWORD" >/dev/null 2>&1 && kcadm.sh "$$@"' kcadm
URL  = http://localhost:$$($(COMPOSE) port $(SERVICE) 8080 | cut -d: -f2)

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
        realms create-realm create-user create-client token urls drop-realm clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 8080 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e PORT=$$port $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  Console:  $(C)http://localhost:%s$(N)\n  Usuário:  %s\n  Senha:    %s\n\n" \
		"$$PORT" "$$KC_BOOTSTRAP_ADMIN_USERNAME" "$$KC_BOOTSTRAP_ADMIN_PASSWORD"'

ui: check ## Abre o console no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 8080 | cut -d: -f2)" && echo "$$url" && $(call open,$$url)

##@ Realms e usuários

realms: check ## Lista os realms
	@$(KC) get realms --fields realm,enabled --format csv --noquotes

create-realm: check ## Cria um realm (REALM=dev)
	@$(call need,REALM,make create-realm REALM=dev)
	@$(KC) create realms -s realm="$(REALM)" -s enabled=true

create-user: check ## Cria um usuário (REALM=dev NAME=ana PASS=123)
	@$(call need,REALM,make create-user REALM=dev NAME=ana PASS=123)
	@$(call need,NAME,make create-user REALM=dev NAME=ana PASS=123)
	@$(call need,PASS,make create-user REALM=dev NAME=ana PASS=123)
	@$(KC) create users -r "$(REALM)" -s username="$(NAME)" -s enabled=true
	@$(KC) set-password -r "$(REALM)" --username "$(NAME)" --new-password "$(PASS)"

##@ Tokens

create-client: check ## Cria um client para gerar tokens (REALM=dev CLIENT=app SECRET=segredo)
	@$(call need,REALM,make create-client REALM=dev CLIENT=app SECRET=segredo)
	@$(call need,CLIENT,make create-client REALM=dev CLIENT=app SECRET=segredo)
	@$(KC) create clients -r "$(REALM)" -s clientId="$(CLIENT)" -s secret="$(or $(SECRET),segredo)" \
		-s publicClient=false -s serviceAccountsEnabled=true -s standardFlowEnabled=true -s 'redirectUris=["http://localhost:*"]'

token: check ## Gera um token JWT (REALM=dev CLIENT=app SECRET=segredo)
	@$(call need,REALM,make token REALM=dev CLIENT=app SECRET=segredo)
	@$(call need,CLIENT,make token REALM=dev CLIENT=app SECRET=segredo)
	@curl -sS "$(URL)/realms/$(REALM)/protocol/openid-connect/token" -d grant_type=client_credentials \
		-d client_id="$(CLIENT)" -d client_secret="$(or $(SECRET),segredo)" | sed -E 's/.*"access_token":"([^"]*)".*/\1/' && echo

urls: check ## Mostra issuer, JWKS e endpoint de token (REALM=dev)
	@$(call need,REALM,make urls REALM=dev)
	@url="$(URL)/realms/$(REALM)" && \
	printf "  Issuer:  $(C)$$url$(N)\n  JWKS:    $(C)$$url/protocol/openid-connect/certs$(N)\n  Token:   $(C)$$url/protocol/openid-connect/token$(N)\n"

##@ Perigo

drop-realm: check ## Apaga um realm (REALM=dev)
	@$(call need,REALM,make drop-realm REALM=dev)
	@if $(call ask,Apagar o realm $(REALM) com usuários e clients?); then \
		$(KC) delete "realms/$(REALM)"; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
