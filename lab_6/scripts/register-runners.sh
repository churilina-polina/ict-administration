#!/usr/bin/env bash
# Регистрирует оба раннера в GitLab и раскладывает им конфиги в runner/generated/.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
wait_gitlab
ensure_token

register() {   # register <static|k8s> <описание> <тег>
  local kind="$1" desc="$2" tag="$3" dir="runner/generated/$1"
  mkdir -p "$dir"
  if grep -q 'token = "glrt-' "$dir/config.toml" 2>/dev/null; then
    echo "$desc: уже зарегистрирован"; return
  fi
  local token
  token=$(api user/runners -X POST \
    -d runner_type=instance_type -d "description=$desc" -d "tag_list=$tag" -d run_untagged=false \
    | python3 -c 'import sys,json; print(json.load(sys.stdin)["token"])')
  cp certs/ca.crt "$dir/ca.crt"
  local arch=amd64
  case "$(uname -m)" in arm64|aarch64) arch=arm64 ;; esac
  sed -e "s/__TOKEN__/$token/" -e "s/__ARCH__/$arch/" "runner/$kind.config.toml.template" > "$dir/config.toml"
  echo "$desc: зарегистрирован, тег $tag"
}

register static "static-docker" static

# менеджеру динамических раннеров нужен доступ к API кластера
mkdir -p runner/generated/k8s
docker compose exec -T k3s cat /output/kubeconfig.yaml \
  | sed 's#https://127.0.0.1:6443#https://k3s:6443#' > runner/generated/k8s/kubeconfig.yaml
register k8s "dynamic-k8s" k8s

docker compose restart runner-static runner-k8s >/dev/null
echo "готово: Admin -> CI/CD -> Runners"
