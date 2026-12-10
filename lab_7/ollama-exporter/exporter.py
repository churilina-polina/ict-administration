"""Экспортер метрик Ollama.

Сама Ollama метрик в формате Prometheus не отдаёт, поэтому раз в запрос
спрашиваем её API (/api/version, /api/ps) и переводим ответ в текст Prometheus.
"""
import json
import os
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

OLLAMA = os.environ.get("OLLAMA_URL", "http://host.docker.internal:11434")


def get(path):
    with urllib.request.urlopen(OLLAMA + path, timeout=3) as response:
        return json.load(response)


def render() -> str:
    lines = [
        "# HELP ollama_up Отвечает ли Ollama на запросы",
        "# TYPE ollama_up gauge",
    ]
    try:
        get("/api/version")
        lines.append("ollama_up 1")
        loaded = get("/api/ps").get("models", [])
    except Exception:
        lines.append("ollama_up 0")
        loaded = []
    lines += [
        "# HELP ollama_loaded_models Сколько моделей сейчас держится в памяти",
        "# TYPE ollama_loaded_models gauge",
        f"ollama_loaded_models {len(loaded)}",
        "# HELP ollama_model_memory_bytes Память, которую занимает загруженная модель",
        "# TYPE ollama_model_memory_bytes gauge",
    ]
    for model in loaded:
        lines.append(f'ollama_model_memory_bytes{{model="{model["name"]}"}} {model.get("size", 0)}')
    return "\n".join(lines) + "\n"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = render().encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


HTTPServer(("0.0.0.0", 9101), Handler).serve_forever()
