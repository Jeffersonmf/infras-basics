# Argo CD
# Rode `make` (ou `make help`) para ver todos os comandos.

SHELL         := /bin/bash
.DEFAULT_GOAL := help

TITLE   := Argo CD
# Versão do Argo CD instalada no cluster
VERSION := v3.6.7
MANIFEST := https://raw.githubusercontent.com/argoproj/argo-cd/$(VERSION)/manifests/install.yaml

# O cluster é o da pasta ../k3s
K    := docker exec -i infra-k3s kubectl
NSK  := $(K) -n argocd
URL   = http://argocd.localhost:$$(docker port infra-k3s 80/tcp | head -1 | cut -d: -f2)
# $(call open,url)          -> abre no navegador (macOS ou Linux)
open = { open "$(1)" || xdg-open "$(1)"; } >/dev/null 2>&1 || true
comma := ,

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

.PHONY: help check docker up down restart status logs stats info password ui \
        apps create-app sync drop-app clean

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
	@[ "$$(docker inspect -f '{{.State.Health.Status}}' infra-k3s 2>/dev/null)" = "healthy" ] || { \
		printf "$(R)O K3s não está rodando.$(N) Suba antes com: $(C)make -C ../k3s up$(N)\n"; exit 1; }

docker: ## Liga o Colima com Rosetta 2 e virtiofs
	@colima start --vm-type vz --vz-rosetta --mount-type virtiofs

up: check ## Instala (ou religa) no cluster e espera ficar pronto
	@$(K) apply --server-side --force-conflicts --field-manager=infra -f - < config.yaml >/dev/null
	@$(NSK) apply --server-side --force-conflicts -f $(MANIFEST) >/dev/null
	@$(NSK) scale deploy,statefulset --all --replicas=1 >/dev/null
	@echo "Esperando os pods (na primeira vez baixa as imagens, pode levar alguns minutos)..."
	@for x in $$($(NSK) get deploy,statefulset -o name); do $(NSK) rollout status "$$x" --timeout=600s >/dev/null || { \
		printf "$(R)$$x não ficou pronto.$(N)\n"; $(NSK) get pods; exit 1; }; done
	@for i in $$(seq 1 60); do curl -fs -o /dev/null "$(URL)" && break; sleep 2; done
	@$(MAKE) --no-print-directory info

down: check ## Desliga os pods (apps e configurações ficam)
	@$(NSK) scale deploy,statefulset --all --replicas=0

restart: check ## Reinicia e espera ficar pronto
	@$(NSK) rollout restart deploy,statefulset
	@for x in $$($(NSK) get deploy,statefulset -o name); do $(NSK) rollout status "$$x" --timeout=600s; done

status: check ## Mostra os pods
	@$(NSK) get pods

logs: check ## Acompanha os logs de todos os pods (Ctrl+C sai)
	@$(NSK) logs -f --tail 20 --prefix --max-log-requests 20 -l app.kubernetes.io/name

stats: check ## Mostra o uso de CPU e memória
	@$(NSK) top pods

info: check ## Mostra como conectar
	@printf "\n$(G)● $(TITLE) no ar$(N)\n  Console:  $(C)$(URL)$(N)\n  Usuário:  admin\n  Senha:    %s\n\n" "$$($(MAKE) --no-print-directory password)"

password: check ## Mostra a senha inicial do admin
	@$(NSK) get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo

ui: check ## Abre o console no navegador
	@url="$(URL)" && echo "$$url" && $(call open,$$url)

##@ Aplicações

apps: check ## Lista as aplicações
	@$(NSK) get applications

create-app: check ## Publica uma pasta de um repositório Git (NAME=guestbook REPO=https://... DIR=guestbook)
	@$(call need,NAME,make create-app NAME=guestbook REPO=https://github.com/argoproj/argocd-example-apps DIR=guestbook)
	@$(call need,REPO,make create-app NAME=guestbook REPO=https://github.com/argoproj/argocd-example-apps DIR=guestbook)
	@$(call need,DIR,make create-app NAME=guestbook REPO=https://github.com/argoproj/argocd-example-apps DIR=guestbook)
	@printf '%s\n' \
		'apiVersion: argoproj.io/v1alpha1' 'kind: Application' \
		'metadata: {name: "$(NAME)", namespace: argocd, finalizers: [resources-finalizer.argocd.argoproj.io]}' \
		'spec:' '  project: default' \
		'  source: {repoURL: "$(REPO)", path: "$(DIR)", targetRevision: "$(or $(BRANCH),HEAD)"}' \
		'  destination: {server: "https://kubernetes.default.svc", namespace: "$(or $(NAMESPACE),$(NAME))"}' \
		'  syncPolicy: {automated: {prune: true, selfHeal: true}, syncOptions: [CreateNamespace=true]}' | $(K) apply -f -

sync: check ## Força a sincronização com o Git (NAME=guestbook)
	@$(call need,NAME,make sync NAME=guestbook)
	@$(NSK) annotate application "$(NAME)" argocd.argoproj.io/refresh=hard --overwrite

##@ Perigo

drop-app: check ## Remove uma aplicação e tudo que ela criou (NAME=guestbook)
	@$(call need,NAME,make drop-app NAME=guestbook)
	@if $(call ask,Remover a aplicação $(NAME) e os recursos dela?); then \
		$(NSK) delete application "$(NAME)"; \
	else echo "Cancelado."; fi

clean: check ## Desinstala do cluster e APAGA tudo, inclusive as aplicações
	@if $(call ask,Isso desinstala o Argo CD e remove as aplicações dele. Continuar?); then \
		if $(K) get crd applications.argoproj.io >/dev/null 2>&1; then \
			[ -z "$$($(NSK) get applications -o name)" ] || { \
				$(NSK) scale deploy,statefulset --all --replicas=1 >/dev/null; \
				$(NSK) delete applications --all --timeout=180s; } || exit 1; \
		fi; \
		$(NSK) delete --ignore-not-found -f $(MANIFEST) >/dev/null; \
		$(K) delete --ignore-not-found namespace argocd; \
	else echo "Cancelado."; fi
