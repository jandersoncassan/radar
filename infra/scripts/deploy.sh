#!/usr/bin/env bash
# Deploy manual da F0, executado no VPS como usuário jande.
# Uso: ~/radar/infra/scripts/deploy.sh
set -euo pipefail

REPO_DIR="${REPO_DIR:-$HOME/radar}"
COMPOSE_FILE="$REPO_DIR/infra/compose/docker-compose.yml"

cd "$REPO_DIR"
echo "==> Atualizando o código"
git pull --ff-only

echo "==> Validando o Compose"
docker compose -f "$COMPOSE_FILE" config -q

echo "==> Subindo os serviços"
docker compose -f "$COMPOSE_FILE" up -d --remove-orphans

echo "==> Estado"
docker compose -f "$COMPOSE_FILE" ps
