#!/usr/bin/env bash
# Готовит то, чего нет в репозитории: пароли (.env) и сертификаты (certs/).
# Запускается один раз перед первым "docker compose up". Повторный запуск ничего не перетирает.
set -euo pipefail
cd "$(dirname "$0")/.."

rand() { openssl rand -hex 8; }

if [ ! -f .env ]; then
  # пароль root у GitLab не должен содержать словарных слов ("root", "admin"...), иначе он молча не создаст администратора
  cat > .env <<ENV
# Сгенерировано scripts/setup.sh. Только для локального учебного стенда, в git не попадает.
GITLAB_ROOT_PASSWORD=Zq7-$(rand)-Xw
KEYCLOAK_ADMIN_PASSWORD=Admin-$(rand)
DEV_PASSWORD=Dev-$(rand)
GRAFANA_ADMIN_PASSWORD=Graf-$(rand)
GITLAB_CLIENT_SECRET=$(openssl rand -hex 24)
GRAFANA_CLIENT_SECRET=$(openssl rand -hex 24)
ENV
  chmod 600 .env
  echo "создан .env"
else
  echo ".env уже есть, не трогаю"
fi

if [ ! -f certs/server.crt ]; then
  mkdir -p certs
  # 1) свой корневой центр сертификации (CA)
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=Lab6 Local CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -keyout certs/ca.key -out certs/ca.crt 2>/dev/null
  # 2) сертификат сервера на все четыре имени, подписанный этим CA
  openssl req -newkey rsa:2048 -nodes -subj "/CN=gitlab.lab6.test" \
    -keyout certs/server.key -out certs/server.csr 2>/dev/null
  cat > certs/server.ext <<EXT
subjectAltName=DNS:gitlab.lab6.test,DNS:registry.lab6.test,DNS:keycloak.lab6.test,DNS:grafana.lab6.test
extendedKeyUsage=serverAuth
basicConstraints=CA:FALSE
EXT
  openssl x509 -req -in certs/server.csr -CA certs/ca.crt -CAkey certs/ca.key -CAcreateserial \
    -days 365 -extfile certs/server.ext -out certs/server.crt 2>/dev/null
  rm certs/server.csr certs/server.ext
  chmod 644 certs/*.crt certs/server.key
  echo "созданы сертификаты в certs/"
else
  echo "сертификаты уже есть, не трогаю"
fi

grep -q "gitlab.lab6.test" /etc/hosts || echo "
ВНИМАНИЕ: в /etc/hosts нет имён стенда. Выполните:
  echo \"127.0.0.1 gitlab.lab6.test registry.lab6.test keycloak.lab6.test grafana.lab6.test\" | sudo tee -a /etc/hosts"
