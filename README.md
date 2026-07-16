# grapgrag-neo4j-pet · 宠物养护知识图谱

> **GraphRAG + Neo4j 双图谱** 宠物养护知识检索与风险链可视化系统。
>
> 面向养猫/养狗铲屎官、新手养宠人、宠物医学生、宠物店从业者。用**策展图谱**展示"品种 → 易感病 → 禁忌食物 → 适用药品"完整风险传导链路，并用 **GraphRAG** 对养护科普语料做自然语言讲解。

![status](https://img.shields.io/badge/status-demo-green) ![stack](https://img.shields.io/badge/stack-Neo4j%20%2B%20GraphRAG%20%2B%20Ollama-blue)

---

## ✨ 功能特性

- **风险链可视化**：选择品种（猫狗 25 种）→ 一键渲染"品种→易感病→治疗药→忌口→物种级毒物"图谱，深度可调（输入整数 1–8 控制扩展跳数）。
- **自然语言问答（GraphRAG）**：右侧 Chat 面板基于 12 篇养护科普语料作答（如「猫能吃泰诺吗」「折耳猫遗传病」），答案带引用来源。
- **食物毒性查询**：输入食物名（葡萄/巧克力/百合…）→ 显示对犬/猫的毒性与机制。
- **疫苗图谱**：传染病 → 对应疫苗（DAPP / FVRCP / 狂犬 / FeLV …）全景。
- **中英双语**：节点保留中文名 + 英文学术名（如 `金毛寻回犬 / Golden Retriever`）。
- **全本地 LLM**：Ollama 服务 qwen2.5:14b + nomic-embed-text，不依赖外部 API。

## 🏗 双图谱架构

```
浏览器 ──▶ Nginx (:8502)
            ├─ 静态托管 web/ (index.html + neovis.js)
            ├─ /api/  ──────────▶ GraphRAG 后端 (:8000) ──▶ Ollama (:11434)
            │                   （复用 graphrag-web 的 api-service）
            └─ (前端 neovis.js 直连 Neo4j Bolt — 仅 demo，生产应改后端代理)

Neo4j (:7687)   策展本体：177 节点 / 322 关系（品种/疾病/食物/药/症状/疫苗/身体系统/物种）
GraphRAG        pet-care 数据集：12 篇养护科普 → 索引（parquet + LanceDB）
```

| 图谱 | 用途 | 数据来源 |
|---|---|---|
| **Neo4j 显式图** | 可信风险链推理 + 可视化（多跳 Cypher） | 人工策展，源自 OMIA / ASPCA / Merck / Plumb's |
| **GraphRAG 隐式图** | 自然语言问答（有依据讲解） | 12 篇养护科普文章 |

## 📊 当前数据规模

| 节点 | 数量 | 关系 | 数量 |
|---|---|---|---|
| Breed 品种 | 25 | SUSCEPTIBLE_TO 易感 | 76 |
| Disease 疾病 | 52 | INDICATES 症状提示 | 57 |
| Medication 药物 | 30 | TREATS 治疗 | 45 |
| Food 食物/毒物 | 26 | TOXIC_TO 毒性 | 38 |
| Symptom 症状 | 22 | AVOID_FOOD 忌口 | 10 |
| Vaccine 疫苗 | 6 | PREVENTED_BY 疫苗预防 | 10 |
| BodySystem | 14 | UNSAFE_FOR 禁用 | 9 |
| Species | 2 | BELONGS_TO | 25 |

每条关系带 `source` 属性（OMIA / ASPCA / Merck / Plumb's / AAHA / AAFP）。

## 📁 目录结构

```
grapgrag-neo4j-pet/
├── data/                    # 图谱种子数据（16 个 CSV）
│   ├── species.csv  body_systems.csv  breeds.csv  diseases.csv
│   ├── foods.csv    medications.csv   symptoms.csv  vaccines.csv
│   ├── breed_disease.csv     # 品种 -SUSCEPTIBLE_TO-> 疾病
│   ├── food_toxic.csv        # 食物 -TOXIC_TO-> 物种
│   ├── drug_treats.csv       # 药 -TREATS-> 疾病
│   ├── drug_unsafe_for.csv   # 药 -UNSAFE_FOR-> 物种
│   ├── disease_avoid_food.csv# 病 -AVOID_FOOD-> 食物
│   ├── disease_prevented_by.csv # 病 -PREVENTED_BY-> 疫苗
│   ├── disease_affects.csv   # 病 -AFFECTS-> 身体系统
│   └── symptom_indicates.csv # 症状 -INDICATES-> 疾病
├── corpus/                  # GraphRAG 语料（12 篇养护科普）
├── web/
│   ├── index.html           # 单页应用（图谱 viz + Chat）
│   └── neovis.js            # Neo4j 可视化库（本地托管）
├── load.cypher              # 建约束 + LOAD CSV 入库脚本
├── verify.cypher            # 验证查询
├── 方案设计.md               # 完整方案设计
├── 技术踩坑.md               # ★ 踩坑记录（必看）
└── README.md
```

---

## 🚀 部署步骤

> **前置条件**：一台 Linux 服务器（已装 Docker）、root 权限。
> Chat 功能依赖一个 GraphRAG + Ollama 后端（本项目复用 [graphrag-web](https://github.com/yixue-26/graphrag-web) 的 api-service）。若只想要图谱可视化，可跳过第 4-5 步。

### 1. 部署 Neo4j

```bash
mkdir -p /yx/pet-care-graph/import

docker run -d --name neo4j-petcare --restart=always \
  -p 7474:7474 -p 7687:7687 \
  -e NEO4J_AUTH=neo4j/petcare2026 \
  -v /yx/pet-care-graph/import:/var/lib/neo4j/import \
  -v neo4j_petcare_data:/data \
  neo4j:5-community

# 等 ~30s 启动，验证
sleep 30 && curl -s http://localhost:7474 | head -c 50
```

> Docker Hub 慢的话配镜像加速：`/etc/docker/daemon.json` 加 `"registry-mirrors": ["https://docker.m.daocloud.io"]`。
> Neo4j Browser：`http://<IP>:7474/`，账号 `neo4j` / 密码 `petcare2026`（**生产务必改密码**）。

### 2. 加载图谱数据

```bash
# 把 data/*.csv 放到 Neo4j import 目录
cp data/*.csv /yx/pet-care-graph/import/

# 执行入库脚本（建约束 + LOAD CSV 全部表）
cat load.cypher | docker exec -i neo4j-petcare cypher-shell -u neo4j -p petcare2026 --format plain

# 验证
cat verify.cypher | docker exec -i neo4j-petcare cypher-shell -u neo4j -p petcare2026 --format plain
```

应看到各标签节点数（Disease 52、Breed 25…）和金毛易感病列表。

### 3. 部署前端 + Nginx

```bash
mkdir -p /yx/pet-care-graph/web
cp web/index.html web/neovis.js /yx/pet-care-graph/web/

cat > /etc/nginx/conf.d/petcare.conf <<'EOF'
server {
    listen 8502;
    server_name _;
    root /yx/pet-care-graph/web;
    index index.html;
    location /api/ {
        proxy_pass http://127.0.0.1:8000;      # GraphRAG 后端
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_read_timeout 300s;
    }
    location / { try_files $uri $uri/ /index.html; }
}
EOF

nginx -t && systemctl reload nginx
```

修改 `index.html` 顶部的 `BOLT`/`server_user`/`server_password` 指向你的 Neo4j。

### 4.（Chat 功能）索引 GraphRAG 语料

依赖已部署的 GraphRAG + Ollama（见 graphrag-web 项目）。把语料索引成一个 `pet-care` 数据集：

```bash
# 在 GraphRAG 项目下建 pet-care 数据集目录
mkdir -p /yx/graphrag/projects/pet-care/input
cp corpus/*.txt /yx/graphrag/projects/pet-care/input/

# 复用已有数据集的 Ollama 配置 + prompts
cp /yx/graphrag/projects/operation-dulce/settings.yaml /yx/graphrag/projects/pet-care/
cp /yx/graphrag/projects/operation-dulce/.env         /yx/graphrag/projects/pet-care/
cp -r /yx/graphrag/projects/operation-dulce/prompts   /yx/graphrag/projects/pet-care/

# 把实体类型改成宠物领域（提升抽取质量）
sed -i "s/entity_types: \[organization,person,geo,event\]/entity_types: [品种,疾病,症状,药物,食物,疫苗,物种]/" \
  /yx/graphrag/projects/pet-care/settings.yaml

# 索引（约 15–40 分钟，取决于 GPU）
/yx/graphrag/.venv/bin/graphrag index --root /yx/graphrag/projects/pet-care
```

### 5.（Chat 功能）注册数据集到后端

把 `pet-care` 加入 graphrag-web 后端的 `listing.json`：

```python
# /yx/graphrag/projects/listing.json 追加：
{
  "key": "pet-care", "path": "pet-care",
  "name": "宠物养护知识库",
  "description": "GraphRAG 索引的宠物养护科普语料",
  "community_level": 1     # 用 communities.parquet 的实际最大 level
}
```

```bash
systemctl restart graphrag-api.service   # graphrag-web 的后端
```

### 6. 验证

```bash
# 图谱 + 页面
curl -s http://localhost:8502/ | head -c 80
# Chat 代理
curl -s http://localhost:8502/api/health        # 应返回 {"status":"ok"}
# 一次问答
curl -s -X POST http://localhost:8502/api/search \
  -H 'Content-Type: application/json' \
  -d '{"query":"折耳猫遗传病","dataset":"pet-care","methods":["local"]}'
```

浏览器打开 **`http://<服务器IP>:8502/`**。

---

## 📖 使用说明

| 入口 | 说明 |
|---|---|
| `http://<IP>:8502/` | 主页面：左图谱 + 右 Chat |
| `http://<IP>:7474/` | Neo4j Browser（neo4j / petcare2026），可直接跑 Cypher |

**页面操作**：
- 选品种 + 调**深度**（1–8）→ 看风险链按跳数展开
- 输入食物 + 点"查毒性" → 食物对犬猫的毒性
- 点"疫苗图谱" → 传染病与疫苗关系
- 右侧 Chat 输入问题 → GraphRAG 基于科普语料讲解

---

## ⚠️ 重要：上线前必读

本项目是 **demo**，**不满足生产要求**。上线前至少需要：

1. **安全**：Neo4j 凭证目前硬编码在前端 JS（任何人 F12 可见）→ 必须改后端代理；上 HTTPS；Neo4j 绑 127.0.0.1；加 API 鉴权与限流。
2. **数据权威性**：所有医疗数据**必须由执业兽医审核**后才能对外。当前为人工策展，虽源自权威源但未经专家复核。
3. **免责**：UI 已有提示，但上线需显著声明"仅供参考，不替代兽医诊疗"。

详见 [技术踩坑.md](技术踩坑.md) 的"已知限制"章节。

## 📜 许可

代码 MIT。数据为人工策编辑纂的事实性内容（每条附 `source` 出处），权威原文不重分发。Neo4j / GraphRAG / Ollama / neovis.js 各遵循其自身许可。
