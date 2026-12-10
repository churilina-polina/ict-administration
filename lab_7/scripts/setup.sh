#!/usr/bin/env bash
# Создаёт .env со случайными паролями. Повторный запуск ничего не перезаписывает.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -f .env ]; then echo ".env уже есть"; exit 0; fi
{
  echo "N8N_ENCRYPTION_KEY=$(openssl rand -hex 24)"
  echo "N8N_OWNER_EMAIL=owner@lab7.test"
  echo "N8N_OWNER_PASSWORD=Zq7-$(openssl rand -hex 6)-Xw"
  echo "GRAFANA_ADMIN_PASSWORD=$(openssl rand -hex 10)"
} > .env
echo ".env создан"
