# Makefile — dspace (Oogway portfolio)
# Gerencia build e push das 4 imagens de container do DSpace 9.2.0.
#
# Uso rápido:
#   make build-all                                # builda tudo com VERSION=dev
#   make build-all VERSION=9.2.0                 # tag de versão explícita
#   make build-solr DSPACE_SRC=/outro/caminho    # fonte alternativa
#   make push-all VERSION=9.2.0                  # envia para o registry

# ─── Runtime ──────────────────────────────────────────────────────────────────
# Detecta podman (prioridade) ou docker.
# Sobrescreva se necessário: make build-all RUNTIME=docker
RUNTIME := $(shell command -v podman 2>/dev/null || command -v docker 2>/dev/null)

# ─── Variáveis configuráveis ──────────────────────────────────────────────────
REGISTRY    ?= ghcr.io/diegobianchetti/dspace
VERSION     ?= dev
DSPACE_SRC  ?= ./dspace
ANGULAR_SRC ?= ./dspace-angular

# ─── Nomes completos das imagens ──────────────────────────────────────────────
IMG_BACKEND  = $(REGISTRY)/dspace:$(VERSION)
IMG_DB       = $(REGISTRY)/dspace-postgres:$(VERSION)
IMG_SOLR     = $(REGISTRY)/dspace-solr:$(VERSION)
IMG_ANGULAR  = $(REGISTRY)/dspace-angular:$(VERSION)

# ─── Targets compostos ────────────────────────────────────────────────────────

.PHONY: build-all build-backend build-db build-solr build-angular \
        push-all clean

## build-all: builda as 4 imagens na ordem correta
build-all: build-backend build-db build-solr build-angular

## push-all: envia as 4 imagens para $(REGISTRY)
push-all:
	@echo "==> [push] Enviando imagens para $(REGISTRY) (VERSION=$(VERSION))..."
	$(RUNTIME) push $(IMG_BACKEND)
	$(RUNTIME) push $(IMG_DB)
	$(RUNTIME) push $(IMG_SOLR)
	$(RUNTIME) push $(IMG_ANGULAR)
	@echo "==> [push] Concluído."

# ─── Targets individuais ──────────────────────────────────────────────────────

## build-backend: builda a imagem do backend DSpace (contexto = DSPACE_SRC)
build-backend:
	@echo "==> [backend] Buildando $(IMG_BACKEND)"
	@echo "    Fonte   : $(DSPACE_SRC)"
	@echo "    Runtime : $(RUNTIME)"
	$(RUNTIME) build \
	  --tag  $(IMG_BACKEND) \
	  --file backend/9.2.0/Dockerfile \
	  $(DSPACE_SRC)

## build-db: builda a imagem do PostgreSQL customizado
build-db:
	@echo "==> [db] Buildando $(IMG_DB)"
	$(RUNTIME) build \
	  --tag $(IMG_DB) \
	  db/postgres-17/

## build-solr: copia configsets do DSPACE_SRC e builda a imagem Solr
build-solr:
	@echo "==> [solr] Copiando configsets de $(DSPACE_SRC)/dspace/solr/ ..."
	@mkdir -p solr/9.8.1/configsets
	@for core in authority oai search statistics; do \
	    echo "    -> $$core"; \
	    cp -r "$(DSPACE_SRC)/dspace/solr/$$core" solr/9.8.1/configsets/; \
	done
	@echo "==> [solr] Buildando $(IMG_SOLR)"
	$(RUNTIME) build \
	  --tag $(IMG_SOLR) \
	  solr/9.8.1/

## build-angular: copia dist/ do ANGULAR_SRC e builda a imagem Angular
build-angular:
	@echo "==> [angular] Copiando dist/ de $(ANGULAR_SRC)/dist/ ..."
	@mkdir -p angular/runtime/dist
	@cp -r "$(ANGULAR_SRC)/dist/." angular/runtime/dist/
	@echo "==> [angular] Buildando $(IMG_ANGULAR)"
	$(RUNTIME) build \
	  --tag $(IMG_ANGULAR) \
	  angular/runtime/

# ─── Limpeza ──────────────────────────────────────────────────────────────────

## clean: remove as imagens locais da versão corrente
clean:
	@echo "==> [clean] Removendo imagens locais (VERSION=$(VERSION))..."
	-$(RUNTIME) rmi $(IMG_BACKEND) $(IMG_DB) $(IMG_SOLR) $(IMG_ANGULAR)
	@echo "==> [clean] Concluído."

## fetch-sources: baixa os sources oficiais do DSpace 9.2.0 (gitignored)
fetch-sources:
	@echo "==> [fetch] Baixando sources oficiais do DSpace 9.2.0..."
	@if [ -d "dspace/.git" ]; then \
		echo "    dspace/ já existe — pulando"; \
	else \
		echo "    -> git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/DSpace.git dspace"; \
		git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/DSpace.git dspace; \
	fi
	@if [ -d "dspace-angular/.git" ]; then \
		echo "    dspace-angular/ já existe — pulando"; \
	else \
		echo "    -> git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/dspace-angular.git dspace-angular"; \
		git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/dspace-angular.git dspace-angular; \
	fi
	@echo "==> [fetch] Concluído."
	@echo "    Para o frontend, gere o dist/ antes do build:"
	@echo "      cd dspace-angular && npm ci && npm run build:prod"
