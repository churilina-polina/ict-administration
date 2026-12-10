#!/usr/bin/env bash
# Поднимает стенд целиком: пароли, контейнеры, владелец n8n, импорт workflow.
# Повторный запуск безопасен.
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/setup.sh
set -a; . ./.env; set +a

# Модель живёт на самом Mac (Ollama), в Docker её нет: на Mac в контейнере не будет доступа к видеоядру
if ! curl -sf localhost:11434/api/version >/dev/null; then
  echo "Ollama не запущена. Выполните: brew install ollama && brew services start ollama && ollama pull qwen2.5:7b"
  exit 1
fi
ollama list | grep -q 'qwen2.5:7b' || { echo "Нет модели: ollama pull qwen2.5:7b"; exit 1; }

docker compose up -d --build
until curl -sf localhost:5678/healthz >/dev/null; do sleep 2; done

# владелец n8n (если уже создан, вернётся ошибка, это нормально)
curl -s -o /dev/null -X POST localhost:5678/rest/owner/setup -H 'Content-Type: application/json' \
  -d "{\"email\":\"$N8N_OWNER_EMAIL\",\"firstName\":\"Polina\",\"lastName\":\"Churilina\",\"password\":\"$N8N_OWNER_PASSWORD\"}" || true

docker compose exec -T n8n n8n import:credentials --input=/import/credentials.json 2>&1 | grep -v license
docker compose exec -T n8n n8n import:workflow --input=/import/workflow.json 2>&1 | grep -v license
docker compose exec -T n8n n8n publish:workflow --id=lab7-release-notes 2>&1 | grep -v license
docker compose restart n8n >/dev/null
until curl -sf localhost:5678/healthz >/dev/null; do sleep 2; done
sleep 5
echo
echo "Готово. n8n: http://localhost:5678   Grafana: http://localhost:3007   Prometheus: http://localhost:9097"
echo "Запуск: ./scripts/run-demo.sh v1.4.0"
