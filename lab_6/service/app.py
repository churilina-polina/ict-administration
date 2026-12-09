"""delivery-eta: прикидывает, через сколько минут приедет заказ."""
import json
import math
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

ASSEMBLY_BASE_MIN = 5       # взять заказ в сборку
ASSEMBLY_PER_ITEM_MIN = 0.5  # на каждый товар
COURIER_SPEED_KMH = 15


def eta_minutes(distance_km: float, items: int) -> int:
    if distance_km < 0 or items < 1:
        raise ValueError("distance_km >= 0 и items >= 1")
    assembly = ASSEMBLY_BASE_MIN + ASSEMBLY_PER_ITEM_MIN * items
    road = distance_km / COURIER_SPEED_KMH * 60
    return math.ceil(assembly + road)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        url = urlparse(self.path)
        if url.path == "/health":
            return self.reply(200, {"status": "ok"})
        if url.path == "/eta":
            query = parse_qs(url.query)
            try:
                minutes = eta_minutes(float(query["distance_km"][0]), int(query["items"][0]))
            except (KeyError, ValueError):
                return self.reply(400, {"error": "нужны distance_km и items"})
            return self.reply(200, {"eta_minutes": minutes})
        return self.reply(404, {"error": "not found"})

    def reply(self, code, body):
        data = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()  # nosec B104 - внутри контейнера
