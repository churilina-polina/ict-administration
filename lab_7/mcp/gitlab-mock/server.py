"""Мок GitLab как MCP-сервер.

Отдаёт агенту два инструмента с заготовленными данными (data.json) и
метрики Prometheus на /metrics, чтобы было видно, как агент ходит за данными.
"""
import json
import time
from pathlib import Path

from mcp.server.fastmcp import FastMCP
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from starlette.requests import Request
from starlette.responses import Response

DATA = json.loads((Path(__file__).parent / "data.json").read_text(encoding="utf-8"))

TOOL_CALLS = Counter("mcp_gitlab_tool_calls_total", "Вызовы инструментов", ["tool", "result"])
TOOL_SECONDS = Histogram("mcp_gitlab_tool_seconds", "Время инструмента", ["tool"])

mcp = FastMCP("gitlab-mock", host="0.0.0.0", port=8000)


def _release(version: str):
    release = DATA["releases"].get(version)
    if release is None:
        known = ", ".join(DATA["releases"])
        raise ValueError(f"Релиз {version!r} не найден. Известные релизы: {known}")
    return release


def _section(labels):
    """В какую группу заметок идёт MR (то же правило, что в skill, чтобы маленькая модель не путалась)."""
    if "breaking" in labels:
        return "Требует действий"
    if "feature" in labels:
        return "Новое"
    if "bugfix" in labels:
        return "Исправлено"
    return "не включать в заметки"


def _tracked(tool):
    def wrapper(version: str):
        started = time.time()
        try:
            result = tool(version)
            TOOL_CALLS.labels(tool.__name__, "ok").inc()
            return result
        except Exception:
            TOOL_CALLS.labels(tool.__name__, "error").inc()
            raise
        finally:
            TOOL_SECONDS.labels(tool.__name__).observe(time.time() - started)

    wrapper.__name__ = tool.__name__
    wrapper.__doc__ = tool.__doc__
    return wrapper


@mcp.tool()
@_tracked
def list_merge_requests(version: str) -> str:
    """Список влитых merge request'ов релиза: номер (iid), заголовок, автор, метки, описание и section (в какую группу заметок идёт).

    version: метка релиза, например v1.4.0
    """
    release = _release(version)
    merge_requests = [{**mr, "section": _section(mr["labels"])} for mr in release["merge_requests"]]
    return json.dumps(
        {"version": version, "released_at": release["released_at"], "merge_requests": merge_requests},
        ensure_ascii=False,
        indent=2,
    )


@mcp.tool()
@_tracked
def get_pipeline_status(version: str) -> str:
    """Статус пайплайна, собравшего релиз: success или failed, длительность, упавшие задачи. Для упавшего есть warning_line, готовая строка для заметок.

    version: метка релиза, например v1.4.0
    """
    pipeline = dict(_release(version)["pipeline"])
    if pipeline["status"] == "failed":
        jobs = ", ".join(pipeline["failed_jobs"])
        pipeline["warning_line"] = (
            f"> ВНИМАНИЕ: пайплайн релиза упал (упавшие задачи: {jobs}). Не сообщайте клиентам, что релиз выпущен."
        )
    return json.dumps(pipeline, ensure_ascii=False, indent=2)


@mcp.custom_route("/metrics", methods=["GET"])
async def metrics(_: Request) -> Response:
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@mcp.custom_route("/health", methods=["GET"])
async def health(_: Request) -> Response:
    return Response("ok")


if __name__ == "__main__":
    mcp.run(transport="streamable-http")
