"""Neo4j 图谱查询服务：跑参数化 Cypher，返回 vis-network {nodes, edges}。

颜色/字号在服务端按节点标签注入（前端不再持有任何图谱配置/凭证）。
变长路径深度 depth 在路由层已校验为 1-8 整数，故此处字符串拼接安全
（Neo4j 不支持参数化关系跳数）。
"""

import logging
from typing import Any

from neo4j import GraphDatabase
from neo4j.graph import Node, Relationship

logger = logging.getLogger(__name__)

NODE_COLORS = {
    "Breed": "#52c41a", "Species": "#8c8c8c", "Disease": "#fa8c16",
    "Medication": "#1677ff", "Food": "#f5222d", "Symptom": "#722ed1",
    "BodySystem": "#d9d9d9", "Vaccine": "#13c2c2",
}
NODE_SIZE = {
    "Breed": 34, "Species": 28, "Disease": 26, "Medication": 24,
    "Food": 22, "Symptom": 20, "BodySystem": 18, "Vaccine": 26,
}
EDGE_COLORS = {
    "SUSCEPTIBLE_TO": "#fa8c16", "TOXIC_TO": "#f5222d", "UNSAFE_FOR": "#d4380d",
    "TREATS": "#1677ff", "AVOID_FOOD": "#faad14", "INDICATES": "#8c8c8c",
    "BELONGS_TO": "#d9d9d9", "PREVENTED_BY": "#13c2c2",
}
EDGE_LABEL = {
    "SUSCEPTIBLE_TO": "易感", "TOXIC_TO": "剧毒", "UNSAFE_FOR": "禁用",
    "TREATS": "治疗", "AVOID_FOOD": "忌口", "INDICATES": "提示",
    "BELONGS_TO": "", "PREVENTED_BY": "预防",
}
# 关键属性用于 tooltip 显示
TIP_PROPS = ("severity", "prevalence", "toxin", "mechanism", "reason", "description",
             "dosage_note", "note", "drug_class", "category", "covers")


def _tooltip(label: str, props: dict) -> str:
    parts = [f"[{label}] {props.get('name', '')}"]
    if props.get("name_en"):
        parts.append(f"EN: {props['name_en']}")
    if props.get("aliases"):
        parts.append(f"别名: {', '.join(props['aliases']) if isinstance(props['aliases'], list) else props['aliases']}")
    for k in TIP_PROPS:
        if props.get(k):
            parts.append(f"{k}: {props[k]}")
    if props.get("source"):
        parts.append(f"来源: {props['source']}")
    return "\n".join(parts)


class GraphService:
    """封装 Neo4j 会话与结果格式化。"""

    def __init__(self, uri: str, user: str, password: str) -> None:
        self.driver = GraphDatabase.driver(uri, auth=(user, password))

    def close(self) -> None:
        self.driver.close()

    def _format(self, records: list) -> dict:
        nodes: dict[str, dict] = {}
        edges: dict[str, dict] = {}
        for rec in records:
            for v in rec.values():
                if isinstance(v, Node):
                    eid = v.element_id
                    if eid not in nodes:
                        label = next(iter(v.labels)) if v.labels else "Node"
                        props = dict(v)
                        name = props.get("name") or props.get("name_en") or eid
                        nodes[eid] = {
                            "id": eid, "label": name, "group": label,
                            "title": _tooltip(label, props),
                            "color": NODE_COLORS.get(label, "#bbb"),
                            "size": NODE_SIZE.get(label, 18),
                        }
                elif isinstance(v, Relationship):
                    eid = v.element_id
                    if eid not in edges:
                        t = v.type
                        # v.nodes 可能是 Node 对象或 element_id 字符串，统一取 element_id
                        start_eid = v.nodes[0].element_id if isinstance(v.nodes[0], Node) else v.nodes[0]
                        end_eid = v.nodes[1].element_id if isinstance(v.nodes[1], Node) else v.nodes[1]
                        edges[eid] = {
                            "id": eid, "from": start_eid, "to": end_eid,
                            "label": EDGE_LABEL.get(t, t),
                            "color": EDGE_COLORS.get(t, "#888"),
                            "type": t,
                        }
        return {"nodes": list(nodes.values()), "edges": list(edges.values())}

    def _run(self, query: str, params: dict) -> dict:
        with self.driver.session() as session:
            res = session.run(query, **params)
            return self._format(list(res))

    # ---- 业务查询（参数化；depth 已校验整数）----

    def breed(self, name: str, depth: int) -> dict:
        """N 跳变长路径子图（去重 nodes+edges，防路径爆炸）。"""
        query = (
            f"MATCH (b:Breed {{name: $name}})-[*0..{depth}]-(n) "
            "WITH collect(DISTINCT n) AS ns "
            "UNWIND ns AS a "
            "MATCH (a)-[r]-(c) WHERE c IN ns "
            "RETURN DISTINCT a, r, c"
        )
        return self._run(query, {"name": name})

    def food(self, name: str) -> dict:
        return self._run(
            "MATCH (f:Food {name: $name})-[r:TOXIC_TO]->(s:Species) RETURN f, s, r",
            {"name": name},
        )

    def vaccines(self) -> dict:
        return self._run(
            "MATCH (d:Disease)-[r:PREVENTED_BY]->(v:Vaccine) RETURN d, v, r", {}
        )
