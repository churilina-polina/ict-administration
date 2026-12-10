#!/usr/bin/env bash
# Что получил «чат саппорта»: какие сообщения пришли от n8n (канал, версия, группы)
cd "$(dirname "$0")/.."
docker compose logs --since "${1:-30m}" support-chat | grep '"body"' \
  | grep -o '\\"channel\\":\\"[^\\]*\\",\\"version\\":\\"[^\\]*\\",\\"groups\\":\[[^]]*\]' | tail -8 | sed "s/\\\\//g"
