#!/usr/bin/env bash
# 10 запросов подряд к странице входа GitLab: первые проходят, дальше nginx отвечает 429.
set -euo pipefail
cd "$(dirname "$0")/.."
for i in $(seq 1 10); do
  code=$(curl -s --cacert certs/ca.crt --resolve gitlab.lab6.test:8443:127.0.0.1 -o /dev/null -w '%{http_code}' \
    https://gitlab.lab6.test:8443/users/sign_in)
  printf 'запрос %2d -> %s\n' "$i" "$code"
done
