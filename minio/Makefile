# MinIO
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := MinIO
SERVICE := minio
COMPOSE := docker compose
ALL     := $(COMPOSE)
# O alias "local" já vem configurado no container (variável MC_HOST_local).
MC := $(COMPOSE) exec -T $(SERVICE) mc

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

.PHONY: help check docker up down stop restart update status logs stats shell info console \
        buckets create-bucket public private ls put get drop-bucket clean

##@ Geral

help: ## Mostra esta ajuda
	@printf "\n$(B)$(TITLE)$(N)   uso: make $(C)<comando>$(N) [VAR=valor]\n"
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n$(B)%s$(N)\n", substr($$0, 5) } \
		/^[a-z0-9-]+:.*## / { printf "  $(C)%-16s$(N) %s\n", $$1, $$2 }' $(firstword $(MAKEFILE_LIST))
	@echo

# A senha é gerada na primeira vez e fica no .env, que o git ignora. Com uma senha padrão conhecida,
# qualquer página aberta no navegador conseguiria usar este serviço pelo localhost.
check:
	@docker info >/dev/null 2>&1 || { \
		printf "$(R)O Docker não está rodando.$(N) Ligue com: $(C)make docker$(N)\n"; exit 1; }
	@[ -n "$$MINIO_ROOT_PASSWORD" ] || grep -qs '^MINIO_ROOT_PASSWORD=.' .env || { \
		umask 077; [ -z "$$(tail -c1 .env 2>/dev/null)" ] || echo >> .env; \
		printf 'MINIO_ROOT_PASSWORD=%s\n' "$$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" >> .env; \
		printf "$(G)Senha gerada em minio/.env$(N)\n"; }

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
	@api=$$($(COMPOSE) port $(SERVICE) 9000 | cut -d: -f2) && web=$$($(COMPOSE) port $(SERVICE) 9001 | cut -d: -f2) && \
	$(COMPOSE) exec -T -e API=$$api -e WEB=$$web $(SERVICE) sh -c 'printf "\n$(G)● $(TITLE) no ar$(N)\n  API S3:   $(C)http://localhost:%s$(N)\n  Console:  $(C)http://localhost:%s$(N)\n  Usuário:  %s\n  Senha:    %s\n\n" \
		"$$API" "$$WEB" "$$MINIO_ROOT_USER" "$$MINIO_ROOT_PASSWORD"'

console: check ## Abre o console no navegador
	@url="http://localhost:$$($(COMPOSE) port $(SERVICE) 9001 | cut -d: -f2)" && echo "$$url" && \
	{ open "$$url" || xdg-open "$$url"; } >/dev/null 2>&1 || true

##@ Buckets

buckets: check ## Lista os buckets
	@$(MC) ls local

create-bucket: check ## Cria um bucket (BUCKET=fotos)
	@$(call need,BUCKET,make create-bucket BUCKET=fotos)
	@$(MC) mb "local/$(BUCKET)"

public: check ## Deixa a leitura do bucket pública (BUCKET=fotos)
	@$(call need,BUCKET,make public BUCKET=fotos)
	@$(MC) anonymous set download "local/$(BUCKET)"

private: check ## Volta o bucket para privado (BUCKET=fotos)
	@$(call need,BUCKET,make private BUCKET=fotos)
	@$(MC) anonymous set none "local/$(BUCKET)"

##@ Arquivos

ls: check ## Lista os arquivos (BUCKET=fotos)
	@$(call need,BUCKET,make ls BUCKET=fotos)
	@$(MC) ls --recursive "local/$(BUCKET)"

put: check ## Envia um arquivo (FILE=foto.png BUCKET=fotos)
	@$(call need,FILE,make put FILE=foto.png BUCKET=fotos)
	@$(call need,BUCKET,make put FILE=foto.png BUCKET=fotos)
	@[ -f "$(FILE)" ] || { printf "$(R)Arquivo não encontrado: $(FILE)$(N)\n"; exit 1; }
	@$(MC) pipe --quiet "local/$(BUCKET)/$$(basename "$(FILE)")" < "$(FILE)" >/dev/null && \
	printf "$(G)Enviado para $(BUCKET)/$$(basename "$(FILE)")$(N)\n"

get: check ## Baixa para a pasta downloads/ (KEY=foto.png BUCKET=fotos)
	@$(call need,KEY,make get KEY=foto.png BUCKET=fotos)
	@$(call need,BUCKET,make get KEY=foto.png BUCKET=fotos)
	@mkdir -p downloads && file="downloads/$$(basename "$(KEY)")" && \
	if $(MC) cat "local/$(BUCKET)/$(KEY)" > "$$file.part"; \
	then mv "$$file.part" "$$file" && printf "$(G)Salvo em $$file$(N)\n"; else rm -f "$$file.part"; exit 1; fi

##@ Perigo

drop-bucket: check ## Apaga um bucket com tudo dentro (BUCKET=fotos)
	@$(call need,BUCKET,make drop-bucket BUCKET=fotos)
	@if $(call ask,Apagar o bucket $(BUCKET) e todos os arquivos dele?); then \
		$(MC) rb --force "local/$(BUCKET)"; \
	else echo "Cancelado."; fi

clean: check ## Desliga e APAGA todos os dados
	@if $(call ask,Isso apaga TODOS os dados do $(TITLE). Continuar?); then \
		$(ALL) down -v; \
	else echo "Cancelado."; fi
