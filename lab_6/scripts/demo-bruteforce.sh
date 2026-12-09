#!/usr/bin/env bash
# Имитация подбора пароля: 12 раз неверный пароль на странице входа Keycloak.
# Сначала Keycloak отвечает 200 ("неверный пароль"), потом nginx начинает отдавать 429.
set -euo pipefail
cd "$(dirname "$0")/.."
KC="https://keycloak.lab6.test:8443"
c() { curl -s --cacert certs/ca.crt --resolve keycloak.lab6.test:8443:127.0.0.1 "$@"; }
jar=$(mktemp); page=$(mktemp)
trap 'rm -f "$jar" "$page"' EXIT

c -c "$jar" -b "$jar" -o "$page" \
  "$KC/realms/company/protocol/openid-connect/auth?client_id=gitlab&response_type=code&scope=openid&redirect_uri=https%3A%2F%2Fgitlab.lab6.test%3A8443%2Fusers%2Fauth%2Fopenid_connect%2Fcallback"

for i in $(seq 1 12); do
  action=$(grep -o 'action="[^"]*login-actions/authenticate[^"]*"' "$page" | head -1 | sed 's/^action="//; s/"$//; s/&amp;/\&/g' || true)
  [ -n "$action" ] && last="$action"
  code=$(c -c "$jar" -b "$jar" -o "$page" -w '%{http_code}' -d username=dev -d password=wrong-password "$last")
  case $code in
    200) note="Keycloak: неверный пароль" ;;
    429) note="nginx: слишком часто, до Keycloak запрос не дошёл" ;;
    *)   note="" ;;
  esac
  printf 'попытка %2d -> %s  %s\n' "$i" "$code" "$note"
  sleep 2
done
