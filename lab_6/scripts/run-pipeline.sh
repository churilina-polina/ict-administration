#!/usr/bin/env bash
# Запускает новый пайплайн (то же самое, что кнопка "New pipeline" в интерфейсе).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
ensure_token
api "projects/delivery%2Fdelivery-eta/pipeline" -X POST -d ref=main \
  | python3 -c 'import sys,json; p=json.load(sys.stdin); print("пайплайн #%s: %s" % (p["id"], p["web_url"]))'
