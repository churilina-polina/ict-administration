#!/usr/bin/env bash
# Одни и те же адреса запрашиваем с ноутбука и из "чужой" сети и сравниваем коды ответа.
set -euo pipefail
cd "$(dirname "$0")/.."

urls=(
  "https://gitlab.lab6.test:8443/users/sign_in"
  "https://gitlab.lab6.test:8443/admin"
  "https://gitlab.lab6.test:8443/api/v4/admin/ci/variables"
  "https://gitlab.lab6.test:8443/-/health"
  "https://registry.lab6.test:8443/v2/"
  "https://keycloak.lab6.test:8443/realms/company/"
  "https://keycloak.lab6.test:8443/admin/master/console/"
)

mine() {
  local host=${1#https://}; host=${host%%:*}
  curl -s --cacert certs/ca.crt --resolve "$host:8443:127.0.0.1" -o /dev/null -w '%{http_code}' "$1"
}

theirs=$(docker compose run --rm -T outsider "${urls[@]}" 2>/dev/null)

printf '%-56s %-10s %s\n' "адрес" "ноутбук" "чужая сеть"
for u in "${urls[@]}"; do
  printf '%-56s %-10s %s\n' "$u" "$(mine "$u")" "$(echo "$theirs" | awk -v u="$u" '$2==u{print $1}')"
done
echo
curl -s -o /dev/null -w 'http://gitlab.lab6.test:8880/  ->  %{http_code} на %{redirect_url}\n' \
  --resolve gitlab.lab6.test:8880:127.0.0.1 http://gitlab.lab6.test:8880/
echo
echo "403 - отказал nginx. 401 и 404 - nginx пропустил, отвечает уже сам сервис (мы не залогинены)."
