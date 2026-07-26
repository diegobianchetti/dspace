# dspace — Angular UI runtime (DSpace 9.2.0)
#
# Imagem de RUNTIME apenas — não executa o build do Angular.
# O dist/ deve ser gerado pelo workflow build-frontend.yml (ou localmente)
# antes do docker build:
#   make build-angular ANGULAR_SRC=/path/to/dspace-angular
#
# Fluxo:
#   1. build-frontend.yml executa `ng build` e copia dist/ para este diretório
#   2. docker build copia dist/ para /app/dist/
#   3. PM2 serve dist/server/main.js (SSR) na porta 4000
#
# Configuração de ambiente:
#   - Dev:  config/config.dev.yml é usado diretamente (montado ou copiado)
#   - Prod: entrypoint.sh processa config/config.prod.yml.template via envsubst
#           e gera config/config.yml antes de iniciar o PM2

FROM docker.io/library/node:20-alpine
LABEL maintainer="diego@oogway.com.br"
LABEL description="DSpace Angular 9.2.0 — runtime Node/PM2, tema dspace padrão"

# --- PM2 — gerenciador de processos para Node.js em produção ---
# gettext provides envsubst, used by entrypoint.sh to render config.prod.yml.template
RUN apk add --no-cache gettext \
    && npm install -g pm2 \
    && npm cache clean --force

WORKDIR /app

# --- Artefatos de build ---
# dist/ é gerado fora da imagem (build-frontend.yml ou make build-angular)
COPY dist/ ./dist/

# --- Configuração de runtime ---
# config.dev.yml e config.prod.yml.template são processados pelo entrypoint
COPY config/ ./config/

# --- Ecosystem PM2 ---
COPY docker/dspace-ui.json ./ecosystem.config.json

# --- Entrypoint ---
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 4000

ENTRYPOINT ["/entrypoint.sh"]
