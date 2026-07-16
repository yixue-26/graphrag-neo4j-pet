"""图谱查询路由。POST body 用 Pydantic 校验，防 Cypher 注入。"""

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.deps import get_graph
from app.services.graph_service import GraphService

router = APIRouter(prefix="/api/graph", tags=["graph"])


class BreedReq(BaseModel):
    name: str = Field(min_length=1, max_length=64)
    depth: int = Field(default=2, ge=1, le=8)   # 整数 1-8，防注入


class FoodReq(BaseModel):
    name: str = Field(min_length=1, max_length=64)


@router.post("/breed")
async def breed(req: BreedReq, svc: GraphService = Depends(get_graph)) -> dict:
    return svc.breed(req.name, req.depth)


@router.post("/food")
async def food(req: FoodReq, svc: GraphService = Depends(get_graph)) -> dict:
    return svc.food(req.name)


@router.get("/vaccines")
async def vaccines(svc: GraphService = Depends(get_graph)) -> dict:
    return svc.vaccines()
