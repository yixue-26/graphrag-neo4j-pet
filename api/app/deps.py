"""FastAPI 依赖：从 app.state 取单例 GraphService。"""

from fastapi import Request

from app.services.graph_service import GraphService


def get_graph(request: Request) -> GraphService:
    return request.app.state.graph
