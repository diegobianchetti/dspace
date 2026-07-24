# dspace — PostgreSQL 17 para DSpace 9.2.0
# Imagem baseada em postgres:17 (Debian Bookworm) com:
#   - Locale pt_BR.UTF-8 gerado em build time (requerido pelo banco dspace)
#   - Configuração de performance via custom-postgresql.conf (carregada pelo conf.d)
#   - Usuário e database dspace criados por script initdb
#   - Extensão pgcrypto habilitada no database dspace (sem apt extra)
#
# Uso local:
#   make build-db
# ou:
#   docker build -t dspace-postgres ./db/postgres-17

FROM docker.io/library/postgres:17
LABEL maintainer="diego@oogway.com.br"
LABEL description="PostgreSQL 17 com locale pt_BR, pgcrypto e tuning dev/demo para DSpace 9.2.0"

# --- Timezone ---
ENV TZ="America/Sao_Paulo"

# --- Variáveis documentadas ---
# POSTGRES_USER: superusuário do postgres (padrão da imagem oficial)
ENV POSTGRES_USER=postgres
# A senha do usuário dspace é definida em runtime via POSTGRES_DSPACE_PASSWORD.
# Não há ENV/ARG hardcoded para evitar exposição no Dockerfile (Docker Scout).
# Se não for passada, o script initdb usa fallback 'dspace' apenas em ambientes demo.

# --- Locale pt_BR.UTF-8 ---
# Necessário para CREATE DATABASE com LC_COLLATE/LC_CTYPE = pt_BR.UTF-8
RUN apt-get update \
    && apt-get install -y --no-install-recommends locales \
    && localedef -i pt_BR -c -f UTF-8 \
         -A /usr/share/locale/locale.alias pt_BR.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# --- Configuração customizada de performance ---
# Copiada para /etc/postgresql/; o script initdb a move para $PGDATA/conf.d/
# (PostgreSQL 14+ inclui conf.d/ automaticamente no postgresql.conf)
COPY custom-postgresql.conf /etc/postgresql/custom-postgresql.conf

# --- Script de inicialização do DSpace ---
# Executa uma única vez quando o PGDATA está vazio (comportamento padrão da imagem)
# Ordem: 01-init-dspace.sh (cria user, db, pgcrypto, copia conf customizado)
COPY initdb/01-init-dspace.sh /docker-entrypoint-initdb.d/01-init-dspace.sh
RUN chmod +x /docker-entrypoint-initdb.d/01-init-dspace.sh

EXPOSE 5432
