#!/usr/bin/env bash
# Имитирует «релиз выпущен»: шлёт webhook в n8n и показывает результат.
#   ./scripts/run-demo.sh v1.4.0     успешный релиз
#   ./scripts/run-demo.sh v1.3.2     релиз с упавшим пайплайном (в заметках будет предупреждение)
#   ./scripts/run-demo.sh v9.9.9     неизвестный релиз (workflow должен упасть)
#   ./scripts/run-demo.sh bad        неверный формат версии (упадёт на проверке входа)
set -uo pipefail
cd "$(dirname "$0")/.."
VERSION=${1:-v1.4.0}
echo "POST /webhook/release  {\"version\": \"$VERSION\"}"
START=$(date +%s)
RESPONSE=$(curl -s -m 900 -X POST localhost:5678/webhook/release -H 'Content-Type: application/json' -d "{\"version\":\"$VERSION\",\"project\":\"delivery-eta\"}")
echo "ответ n8n ($(( $(date +%s) - START )) с): $RESPONSE"
FILE="workspace/output/release-notes-$VERSION.md"
if [ -f "$FILE" ]; then echo; echo "--- $FILE"; cat "$FILE"; echo; fi
