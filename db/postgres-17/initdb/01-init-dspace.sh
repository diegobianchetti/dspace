#!/bin/bash
# 01-init-dspace.sh — Inicialização do banco de dados DSpace
#
# Executado automaticamente pelo entrypoint da imagem postgres:17
# uma única vez, quando $PGDATA está vazio (primeiro start do container).
#
# O que este script faz:
#   1. Cria o usuário dspace com CREATEDB
#   2. Cria o database dspace com locale pt_BR.UTF-8
#   3. Habilita a extensão pgcrypto (sem apt — extensão já inclusa no postgres)
#   4. Copia custom-postgresql.conf para $PGDATA/conf.d/ (carregado automaticamente)

set -e

# Fallback para demo/lab se a senha não foi passada em runtime.
# Em produção, sempre defina POSTGRES_DSPACE_PASSWORD no compose/run.
POSTGRES_DSPACE_PASSWORD="${POSTGRES_DSPACE_PASSWORD:-dspace}"

echo "==> [01-init-dspace] Criando usuário dspace..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres <<-EOSQL
    CREATE USER dspace
        WITH CREATEDB
             PASSWORD '${POSTGRES_DSPACE_PASSWORD}';
EOSQL

echo "==> [01-init-dspace] Criando database dspace (LC_COLLATE=pt_BR.UTF-8)..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres <<-EOSQL
    CREATE DATABASE dspace
        OWNER       dspace
        ENCODING    'UTF8'
        LC_COLLATE  'pt_BR.UTF-8'
        LC_CTYPE    'pt_BR.UTF-8'
        TEMPLATE    template0;
EOSQL

echo "==> [01-init-dspace] Habilitando pgcrypto no database dspace..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname dspace <<-EOSQL
    CREATE EXTENSION IF NOT EXISTS pgcrypto;
EOSQL

echo "==> [01-init-dspace] Copiando configuração customizada para conf.d..."
mkdir -p "$PGDATA/conf.d"
cp /etc/postgresql/custom-postgresql.conf "$PGDATA/conf.d/custom-postgresql.conf"

echo "==> [01-init-dspace] Inicialização concluída."
