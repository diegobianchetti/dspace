#!/bin/sh
# entrypoint.sh — Prepara a configuração e inicia o DSpace Angular via PM2
#
# Fluxo:
#   1. Se existir config.prod.yml.template e as variáveis de ambiente estiverem
#      definidas, processa o template com envsubst e gera config/config.yml.
#   2. Inicia o PM2 com o ecosystem definido em ecosystem.config.json.
#
# Variáveis de ambiente utilizadas (produção):
#   UI_HOST        — hostname público da UI
#   REST_HOST      — hostname público do backend REST
#   REST_NAMESPACE — prefixo do endpoint REST (ex: /server)

set -e

TEMPLATE="/app/config/config.prod.yml.template"
CONFIG="/app/config/config.yml"

if [ -f "$TEMPLATE" ]; then
  echo "==> [entrypoint] Processando template de configuração..."
  # Substitui apenas as variáveis explicitamente listadas;
  # evita que outras ocorrências de ${...} no YAML sejam alteradas.
  envsubst '${UI_HOST} ${REST_HOST} ${REST_NAMESPACE}' \
    < "$TEMPLATE" \
    > "$CONFIG"
  echo "==> [entrypoint] config.yml gerado a partir do template."
else
  echo "==> [entrypoint] Template não encontrado; usando config.yml existente (se houver)."
fi

echo "==> [entrypoint] Iniciando DSpace Angular via PM2..."
exec pm2-runtime ecosystem.config.json
