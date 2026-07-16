"""pet-care-graph 独立后端：Neo4j 图谱查询，返回 vis-network 格式。

不依赖 graphrag-web。Neo4j 仅通过 127.0.0.1 访问（凭证在后端，前端不可见）。
"""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.routers import graph
from app.services.graph_service import GraphService

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    import os
    app.state.graph = GraphService(
        os.environ.get("NEO4J_URI", "bolt://127.0.0.1:7687"),
        os.environ.get("NEO4J_USER", "neo4j"),
        os.environ.get("NEO4J_PASSWORD", "petcare2026"),
    )
    logger.info("pet-care-graph API ready")
    yield
    app.state.graph.close()


app = FastAPI(title="pet-care-graph API", version="1.0.0", lifespan=lifespan)
app.include_router(graph.router)


@app.get("/api/graph/health")
async def health() -> dict:
    return {"status": "ok"}
