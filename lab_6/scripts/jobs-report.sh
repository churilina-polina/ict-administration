#!/usr/bin/env bash
# Таблица по задачам последнего пайплайна: на каком раннере, сколько ждала в очереди, сколько шла.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
ensure_token
P="projects/delivery%2Fdelivery-eta"
id=$(api "$P/pipelines?per_page=1" | python3 -c 'import sys,json; print(json.load(sys.stdin)[0]["id"])')
api "$P/pipelines/$id/jobs?per_page=100" | python3 -c '
import sys, json
from datetime import datetime
jobs = sorted(json.load(sys.stdin), key=lambda j: j["id"])
t = lambda s: datetime.fromisoformat(s.replace("Z", "+00:00"))
print("пайплайн #%s" % sys.argv[1])
print("%-22s %-14s %-8s %10s %10s %8s" % ("задача", "раннер", "статус", "очередь,с", "работа,с", "старт,с"))
t0 = min(t(j["created_at"]) for j in jobs)
for j in jobs:
    runner = (j.get("runner") or {}).get("description", "-")
    start = "%.0f" % (t(j["started_at"]) - t0).total_seconds() if j.get("started_at") else "-"
    print("%-22s %-14s %-8s %10.1f %10.1f %8s" % (j["name"], runner, j["status"],
          j.get("queued_duration") or 0, j.get("duration") or 0, start))
' "$id"
