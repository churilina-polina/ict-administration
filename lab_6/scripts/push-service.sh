#!/usr/bin/env bash
# Создаёт проект delivery/delivery-eta и заливает в него содержимое service/ (это и запускает пайплайн).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
wait_gitlab
ensure_token

json() { python3 -c "import sys,json; print(json.load(sys.stdin)$1)"; }

group_id=$(api "groups/delivery" 2>/dev/null | json '["id"]' 2>/dev/null) || \
  group_id=$(api groups -X POST -d name=delivery -d path=delivery -d visibility=internal | json '["id"]')
api "projects/delivery%2Fdelivery-eta" -o /dev/null 2>/dev/null || \
  api projects -X POST -d name=delivery-eta -d path=delivery-eta -d "namespace_id=$group_id" \
    -d visibility=internal -o /dev/null

tmp=$(mktemp -d)
auth="Authorization: Basic $(printf 'root:%s' "$(cat "$TOKEN_FILE")" | base64)"
g() { git -c http.sslCAInfo="$PWD/certs/ca.crt" -c "http.curloptResolve=gitlab.lab6.test:8443:127.0.0.1" \
         -c "http.extraHeader=$auth" -c credential.helper= "$@"; }
g clone -q "$GL/delivery/delivery-eta.git" "$tmp/repo"
cp -R service/. "$tmp/repo/"
(
  root="$PWD"; cd "$tmp/repo"
  git add -A
  if git diff --cached --quiet; then echo "в проекте уже актуальный код"; exit 0; fi
  git -c user.name="Lab6" -c user.email="lab6@lab6.test" commit -qm "delivery-eta: сервис и пайплайн"
  git -c http.sslCAInfo="$root/certs/ca.crt" -c "http.curloptResolve=gitlab.lab6.test:8443:127.0.0.1" \
      -c "http.extraHeader=$auth" -c credential.helper= push -q origin HEAD:main
  echo "код залит"
)
rm -rf "$tmp"
echo "пайплайны: $GL/delivery/delivery-eta/-/pipelines"
