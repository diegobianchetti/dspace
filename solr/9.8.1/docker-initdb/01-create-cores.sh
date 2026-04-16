#!/bin/bash
# 01-create-cores.sh — Cria os 4 cores do DSpace no Solr
#
# Executado automaticamente pelo entrypoint da imagem solr:9.8.1
# uma única vez, quando o diretório de dados está vazio (primeiro start).
#
# Cada core é criado a partir do configset correspondente copiado para
# /opt/solr/server/solr/configsets/ durante o build da imagem.

set -e

CONFIGSETS_DIR="/opt/solr/server/solr/configsets"

echo "==> [01-create-cores] Criando cores do DSpace..."

for core in authority oai search statistics; do
    echo "    -> core: ${core}"
    precreate-core "$core" "${CONFIGSETS_DIR}/${core}"
done

echo "==> [01-create-cores] Cores criados: authority, oai, search, statistics."
