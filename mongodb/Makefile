# MongoDB
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := MongoDB
SERVICE := mongodb
COMPOSE := docker compose
ALL     := $(COMPOSE)
# Usuário e senha vêm das variáveis do próprio container.
# DB=nome escolhe o banco (padrão: test).
RUN   := $(COMPOSE) exec -T -e DB=$(DB) $(SERVICE)
AUTH  := -u "$$MONGO_INITDB_ROOT_USERNAME" -p "$$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin
MONGO := sh -c 'exec mongosh --quiet $(AUTH) "$$@" "$${DB:-test}"' mongosh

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

.PHONY: help check docker up down stop restart update status logs stats shell info mongosh \
        dbs collections js backup restore drop-db clean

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
	@port=$$($(COMPOSE) port $(SERVICE) 27017 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e PORT=$$port $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  URL: $(C)mongodb://%s:%s@localhost:%s/?authSource=admin$(N)\n\n" \
		"$$MONGO_INITDB_ROOT_USERNAME" "$$MONGO_INITDB_ROOT_PASSWORD" "$$PORT"'

##@ Banco de dados (aceitam DB=nome)

mongosh: check ## Abre o mongosh
	@$(COMPOSE) exec -e DB=$(DB) $(SERVICE) $(MONGO)

dbs: check ## Lista os bancos
	@$(RUN) $(MONGO) --eval 'db.adminCommand({listDatabases: 1}).databases.forEach(d => print(d.name.padEnd(24), (d.sizeOnDisk / 1024 / 1024).toFixed(2) + " MB"))'

collections: check ## Lista as coleções e quantos documentos têm
	@$(RUN) $(MONGO) --eval 'db.getCollectionNames().sort().forEach(c => print(c.padEnd(24), db.getCollection(c).estimatedDocumentCount()))'

js: check ## Executa um arquivo .js (FILE=script.js)
	@$(call need,FILE,make js FILE=script.js DB=loja)
	@$(RUN) $(MONGO) --file /dev/stdin < "$(FILE)"

##@ Backup

backup: check ## Salva em backups/ (tudo ou só DB=nome)
	@mkdir -p backups
	@file="backups/$(or $(DB),tudo)-$$(date +%Y%m%d-%H%M%S).archive.gz" && \
	if $(RUN) sh -c 'mongodump --quiet $(AUTH) $${DB:+--db "$$DB"} --archive --gzip' > "$$file"; \
	then printf "$(G)Salvo em $$file$(N)\n"; else rm -f "$$file"; exit 1; fi

restore: check ## Restaura um backup por cima (FILE=backups/x.archive.gz)
	@$(call need,FILE,make restore FILE=backups/tudo-20260101-120000.archive.gz)
	@[ -f "$(FILE)" ] || { printf "$(R)Arquivo não encontrado: $(FILE)$(N)\n"; exit 1; }
	@if $(call ask,Isso substitui as coleções atuais pelas do backup. Continuar?); then \
		$(RUN) sh -c 'mongorestore --quiet $(AUTH) --nsExclude "admin.*" --drop --archive --gzip' < "$(FILE)" \
		&& printf "$(G)Restaurado.$(N)\n"; \
	else echo "Cancelado."; fi

##@ Perigo

drop-db: check ## Apaga um banco (NAME=loja)
	@$(call need,NAME,make drop-db NAME=loja)
	@if $(call ask,Apagar o banco $(NAME)?); then \
		$(COMPOSE) exec -T -e DB="$(NAME)" $(SERVICE) $(MONGO) --eval 'db.dropDatabase()'; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
