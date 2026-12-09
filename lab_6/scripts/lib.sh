# общее для скриптов: обращения к GitLab через внешний nginx с проверкой нашего CA
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[ -f .env ] || { echo "нет .env - сначала ./scripts/setup.sh"; exit 1; }
GL="https://gitlab.lab6.test:8443"
TOKEN_FILE="runner/generated/api-token"

# --resolve: работает, даже если /etc/hosts ещё не настроен
glcurl() { curl -sS --fail-with-body --cacert certs/ca.crt --resolve gitlab.lab6.test:8443:127.0.0.1 "$@"; }

api() { local path="$1"; shift; glcurl -H "PRIVATE-TOKEN: $(cat "$TOKEN_FILE")" "$@" "$GL/api/v4/$path"; }

wait_gitlab() {
  printf "жду GitLab"
  until glcurl -o /dev/null "$GL/users/sign_in" 2>/dev/null; do printf "."; sleep 10; done
  echo " готов"
}

# API-токен администратора. Через интерфейс его не получить без ручных кликов,
# поэтому это единственная команда, выполняемая внутри контейнера GitLab.
ensure_token() {
  mkdir -p runner/generated
  if [ -s "$TOKEN_FILE" ] && api user -o /dev/null 2>/dev/null; then return; fi
  echo "создаю API-токен root (gitlab-rails runner, это около минуты)..."
  local token="glpat-$(openssl rand -hex 10)"
  docker compose exec -T gitlab gitlab-rails runner "
    t = User.find_by_username('root').personal_access_tokens.create!(
      name: 'lab6-scripts-' + Time.now.to_i.to_s, scopes: ['api'], expires_at: 30.days.from_now)
    t.set_token('$token'); t.save!"
  (umask 077; echo "$token" > "$TOKEN_FILE")
}
