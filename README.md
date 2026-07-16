# graphrag-neo4j-pet · 宠物养护知识图谱

> **GraphRAG + Neo4j 双图谱** 宠物养护知识检索与风险链可视化系统。
>
> 面向养猫/养狗铲屎官、新手养宠人、宠物医学生、宠物店从业者。用**策展图谱**展示"品种 → 易感病 → 禁忌食物 → 适用药品"完整风险传导链路，用 **GraphRAG** 对养护科普语料做自然语言讲解，用 **Ollama** 提供通用对话能力。

![status](https://img.shields.io/badge/status-demo-green) ![stack](https://img.shields.io/badge/stack-Neo4j%20%2B%20GraphRAG%20%2B%20Ollama-blue)

---

## ✨ 功能特性

### 图谱可视化

- **风险链渲染**：选择品种（猫狗 25 种）→ 一键渲染"品种→易感病→治疗药→忌口→物种级毒物"图谱，深度可调（1–8 跳）。
- **食物毒性查询**：输入食物名（葡萄/巧克力/百合…）→ 显示对犬/猫的毒性与机制。
- **疫苗图谱**：传染病 → 对应疫苗（DAPP / FVRCP / 狂犬 / FeLV…）全景。
- **中英双语节点**：保留中文名 + 英文学术名（如 `金毛寻回犬 / Golden Retriever`）。

### 智能问答（Chat）

- **主题路由**：宠物相关问题走 GraphRAG 知识库检索，通用问题直接用 Ollama 回答，自动判断无需手动切换。
- **多轮记忆**：支持上下文连续对话，前端自动做指代消解（"它能吃什么" → "金毛犬能吃什么"），RAG 检索精准不被旧回复污染。
- **Markdown 渲染**：回答支持标题、加粗、列表、代码块、表格等格式，使用 marked.js + DOMPurify 安全渲染。
- **引用溯源**：每条知识库回答附带可展开的引用面板，可查看原文段落、社区报告、相关实体、知识关系。
- **全本地 LLM**：Ollama 服务 qwen2.5:14b + nomic-embed-text，不依赖外部 API。

---

## 🏗 双图谱架构

```
浏览器 ──▶ Nginx (:8502, SSL)
            ├─ /api/graph/ ──▶ pet-care FastAPI (:8010) ──▶ Neo4j (:7687)  ← 图谱查询
            ├─ /api/       ──▶ graphrag-web  (:8000)  ──▶ Ollama (:11434)  ← RAG 问答
            ├─ /ollama/    ──▶ Ollama (:11434)                              ← 通用对话
            └─ 静态托管 web/  (index.html + vis-network)

Neo4j (:7687)   策展本体：177 节点 / 322 关系（品种/疾病/食物/药/症状/疫苗/身体系统/物种）
GraphRAG        pet-care 数据集：12 篇养护科普 → 索引（parquet + LanceDB）
Ollama          qwen2.5:14b 用于 RAG 生成、指代消解、通用对话
```

| 图谱 | 用途 | 数据来源 |
|---|---|---|
| **Neo4j 显式图** | 可信风险链推理 + 可视化（多跳 Cypher） | 人工策展，源自 OMIA / ASPCA / Merck / Plumb's |
| **GraphRAG 隐式图** | 自然语言问答（有依据讲解） | 12 篇养护科普文章 |

### Chat 请求路由逻辑

```
用户提问
  │
  ├─ 含宠物关键词 ──▶ 前端调 Ollama 做指代消解 ──▶ GraphRAG 知识库检索 ──▶ 返回回答 + 引用面板
  │
  ├─ 无关键词但上轮是宠物（主题继承）──▶ 同上
  │
  └─ 通用问题 ──▶ Ollama 直答（带 6 条历史记忆）
```

---

## 📊 当前数据规模

### Neo4j 图谱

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

### GraphRAG 语料

12 篇养护科普文章，覆盖品种养护、遗传病、食物毒性、用药安全、疫苗、驱虫、常见症状、慢性病管理等主题。

---

## 📁 目录结构

```
pet-care-graph/
├── data/                          # 图谱种子数据（16 个 CSV）
│   ├── species.csv                #   物种（犬/猫）
│   ├── breeds.csv                 #   品种（25 种）
│   ├── diseases.csv               #   疾病（52 种）
│   ├── foods.csv                  #   食物/毒物（26 种）
│   ├── medications.csv            #   药物（30 种）
│   ├── symptoms.csv               #   症状（22 种）
│   ├── vaccines.csv               #   疫苗（6 种）
│   ├── body_systems.csv           #   身体系统（14 种）
│   ├── breed_disease.csv          #   品种 →SUSCEPTIBLE_TO→ 疾病
│   ├── food_toxic.csv             #   食物 →TOXIC_TO→ 物种
│   ├── drug_treats.csv            #   药 →TREATS→ 疾病
│   ├── drug_unsafe_for.csv        #   药 →UNSAFE_FOR→ 物种
│   ├── disease_avoid_food.csv     #   病 →AVOID_FOOD→ 食物
│   ├── disease_prevented_by.csv   #   病 →PREVENTED_BY→ 疫苗
│   ├── disease_affects.csv        #   病 →AFFECTS→ 身体系统
│   └── symptom_indicates.csv      #   症状 →INDICATES→ 疾病
│
├── corpus/                        # GraphRAG 语料（12 篇养护科普）
│   ├── 01_金毛寻回犬养护.txt
│   ├── 02_布偶与英短猫养护.txt
│   ├── 03_苏格兰折耳猫遗传病.txt
│   ├── 04_常见剧毒食物.txt
│   ├── 05_猫的用药安全.txt
│   ├── 06_髋关节发育不良.txt
│   ├── 07_猫肥厚型心肌病HCM.txt
│   ├── 08_犬猫核心疫苗.txt
│   ├── 09_定期驱虫.txt
│   ├── 10_常见症状与就医.txt
│   ├── 11_胰腺炎与饮食.txt
│   └── 12_慢性肾病管理.txt
│
├── web/                           # 前端（单页 HTML，无构建工具）
│   ├── index.html                 #   全部前端代码（图谱可视化 + Chat）
│   └── vis-network.min.js         #   vis-network 图谱库（本地托管）
│
├── api/                           # 图谱查询后端（FastAPI）
│   ├── .env                       #   环境变量（Neo4j 连接信息）
│   ├── app/
│   │   ├── main.py                #   FastAPI 入口，Neo4j 生命周期管理
│   │   ├── deps.py                #   依赖注入（GraphService 单例）
│   │   └── routers/
│   │       └── graph.py           #   POST /api/graph/breed|food, GET /vaccines
│   │   └── services/
│   │       └── graph_service.py   #   Cypher 查询 → vis-network nodes+edges 格式化
│   └── deploy/
│       └── pet-care-api.service   #   systemd 服务文件
│
├── nginx/                         # Nginx 配置
│   └── petcare.conf               #   SSL + 反代 + 限流 + Ollama 代理
│
├── load.cypher                    # Neo4j 建约束 + LOAD CSV 入库脚本
├── verify.cypher                  # 验证查询（检查数据完整性）
├── 方案设计.md                     # 完整方案设计文档
├── 技术踩坑.md                     # 踩坑记录与解决方案
├── 优化思路.md                     # 优化路线与演进方向
└── README.md                      # 本文件
```

---

## 🚀 部署步骤

> **前置条件**：一台 Linux 服务器（已装 Docker）、root 权限。
>
> Chat 功能依赖已部署的 GraphRAG + Ollama 后端（本项目复用 [graphrag-web](https://github.com/yixue-26/graphrag-web) 的 api-service）。若只想要图谱可视化，可跳过第 4–6 步。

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

> **Docker Hub 慢？** 在 `/etc/docker/daemon.json` 加 `"registry-mirrors": ["https://docker.m.daocloud.io"]` 然后 `systemctl restart docker`。
>
> Neo4j Browser：`http://<IP>:7474/`，账号 `neo4j` / 密码 `petcare2026`（**生产务必改密码**）。

### 2. 加载图谱数据

```bash
# 把 data/*.csv 放到 Neo4j import 目录
cp data/*.csv /yx/pet-care-graph/import/

# 执行入库脚本（建约束 + LOAD CSV 全部表）
cat load.cypher | docker exec -i neo4j-petcare cypher-shell -u neo4j -p petcare2026 --format plain

# 验证各标签节点数和关系数
cat verify.cypher | docker exec -i neo4j-petcare cypher-shell -u neo4j -p petcare2026 --format plain
```

应看到 Disease 52、Breed 25、Food 26 等节点数，以及金毛易感病列表。

### 3. 部署图谱查询后端（FastAPI）

```bash
# 复制 api/ 到服务器
scp -r api/ root@<IP>:/yx/pet-care-graph/api/

# 在服务器上安装依赖并启动
cd /yx/pet-care-graph/api
pip install fastapi uvicorn neo4j python-dotenv

# 配置 .env（Neo4j 连接信息）
cat > .env <<'EOF'
NEO4J_URI=bolt://127.0.0.1:7687
NEO4J_USER=neo4j
NEO4J_PASSWORD=petcare2026
EOF

# 启动（生产用 systemd，见 api/deploy/pet-care-api.service）
uvicorn app.main:app --host 0.0.0.0 --port 8010
```

### 4. 部署前端 + Nginx

```bash
# 复制前端文件
mkdir -p /yx/pet-care-graph/web
cp web/index.html web/vis-network.min.js /yx/pet-care-graph/web/

# 复制 Nginx 配置
cp nginx/petcare.conf /etc/nginx/conf.d/petcare.conf

# 如需自签 SSL 证书（首次）
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/petcare.key \
  -out /etc/nginx/ssl/petcare.crt \
  -subj "/CN=petcare"

# 测试并重载
nginx -t && systemctl reload nginx
```

Nginx 配置说明：

```nginx
# /api/graph/ → pet-care FastAPI 后端 (:8010)  ← 图谱查询，不限流
# /api/       → graphrag-web 后端 (:8000)      ← RAG 问答，限流 10r/m
# /ollama/    → Ollama 服务 (:11434)            ← 通用对话，剥离 Origin 头
```

### 5. 索引 GraphRAG 语料

依赖已部署的 GraphRAG + Ollama（见 [graphrag-web](https://github.com/yixue-26/graphrag-web) 项目）。

```bash
# 建 pet-care 数据集目录
mkdir -p /yx/graphrag/projects/pet-care/input
cp corpus/*.txt /yx/graphrag/projects/pet-care/input/

# 复用已有数据集的配置
cp /yx/graphrag/projects/operation-dulce/settings.yaml /yx/graphrag/projects/pet-care/
cp /yx/graphrag/projects/operation-dulce/.env         /yx/graphrag/projects/pet-care/
cp -r /yx/graphrag/projects/operation-dulce/prompts   /yx/graphrag/projects/pet-care/

# 把实体类型改成宠物领域（★ 关键步骤，否则抽取质量很差）
sed -i "s/entity_types: \[organization,person,geo,event\]/entity_types: [品种,疾病,症状,药物,食物,疫苗,物种]/" \
  /yx/graphrag/projects/pet-care/settings.yaml

# 索引（约 15–40 分钟，取决于 GPU）
cd /yx/graphrag
.venv/bin/graphrag index --root /yx/graphrag/projects/pet-care
```

### 6. 注册数据集到后端

把 `pet-care` 加入 graphrag-web 后端的 `listing.json`：

```json
{
  "key": "pet-care",
  "path": "pet-care",
  "name": "宠物养护知识库",
  "description": "GraphRAG 索引的宠物养护科普语料（品种/疾病/食物/用药/疫苗/驱虫）",
  "community_level": 1
}
```

```bash
systemctl restart graphrag-api.service
```

### 7. 验证

```bash
# 页面
curl -sk https://localhost:8502/ | head -c 80

# RAG 健康检查
curl -sk https://localhost:8502/api/health

# 图谱查询
curl -sk -X POST https://localhost:8502/api/graph/breed \
  -H 'Content-Type: application/json' \
  -d '{"name":"金毛寻回犬","depth":2}'

# RAG 问答
curl -sk -X POST https://localhost:8502/api/search \
  -H 'Content-Type: application/json' \
  -d '{"query":"折耳猫遗传病","dataset":"pet-care","methods":["local"]}'

# Ollama 直答
curl -sk https://localhost:8502/ollama/api/tags
```

浏览器打开 **`https://<服务器IP>:8502/`**（自签证书需手动确认）。

---

## 📖 使用说明

### 页面入口

| URL | 说明 |
|---|---|
| `https://<IP>:8502/` | 主页面：左侧图谱可视化 + 右侧 Chat |
| `http://<IP>:7474/` | Neo4j Browser（neo4j / petcare2026），可直接跑 Cypher |

### 左侧：图谱可视化

| 操作 | 说明 |
|---|---|
| 选择品种 + 调**深度**（1–8） | 渲染该品种的风险链，深度控制展开跳数 |
| 输入食物名 + 点"**查毒性**" | 显示该食物对犬/猫的毒性等级与机制 |
| 点"**疫苗图谱**" | 显示传染病与疫苗的对应关系 |
| 拖拽/缩放 | 交互式浏览图谱 |

### 右侧：智能问答

| 操作 | 说明 |
|---|---|
| 输入宠物问题（如"金毛能吃葡萄吗"） | 走 GraphRAG 知识库检索，带引用溯源 |
| 输入通用问题（如"今天天气怎么样"） | 走 Ollama 直答，不查知识库 |
| 连续对话 | 自动记忆上下文，指代消解（"它" → 具体品种名） |
| 点击"**▸ 查看引用**" | 展开引用面板，查看原文段落、社区报告、实体、关系 |
| 点击引用条目 | 展开查看完整原文 |

---

## 🗺 Neo4j 本体 Schema

```
节点类型（8 种）:
  Species        物种（犬/猫）
  Breed          品种（25 种猫狗）
  Disease        疾病（52 种）
  Medication     药物（30 种）
  Food           食物/毒物（26 种）
  Symptom        症状（22 种）
  Vaccine        疫苗（6 种）
  BodySystem     身体系统（14 种）

关系类型（8 种）:
  (Breed)     -[:BELONGS_TO]→    (Species)        品种归属物种
  (Breed)     -[:SUSCEPTIBLE_TO]→(Disease)         品种易感病
  (Symptom)   -[:INDICATES]→     (Disease)         症状提示疾病
  (Disease)   -[:AFFECTS]→       (BodySystem)      疾病影响系统
  (Disease)   -[:AVOID_FOOD]→    (Food)            疾病忌口食物
  (Disease)   -[:PREVENTED_BY]→  (Vaccine)         疾病疫苗预防
  (Medication)-[:TREATS]→        (Disease)         药物治疗疾病
  (Medication)-[:UNSAFE_FOR]→    (Species)         药物物种禁忌
  (Food)      -[:TOXIC_TO]→      (Species)         食物对物种有毒

每条关系均带 source 属性标注出处（OMIA / ASPCA / Merck / Plumb's / AAHA / AAFP）。
```

---

## 📡 API 接口

### 图谱查询（FastAPI, :8010）

| 方法 | 路径 | 说明 | 请求体 |
|---|---|---|---|
| POST | `/api/graph/breed` | 品种风险链 | `{name, depth}` |
| POST | `/api/graph/food` | 食物毒性查询 | `{name}` |
| GET  | `/api/graph/vaccines` | 疫苗图谱 | — |

### RAG 问答（graphrag-web, :8000）

| 方法 | 路径 | 说明 | 请求体 |
|---|---|---|---|
| POST | `/api/search` | 知识库问答 | `{query, dataset, methods, history?}` |
| POST | `/api/search/stream` | 流式问答（SSE） | 同上 |
| GET  | `/api/health` | 健康检查 | — |

### Ollama（:11434，通过 /ollama/ 代理）

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/ollama/v1/chat/completions` | Chat Completions 兼容接口 |
| GET  | `/ollama/api/tags` | 列出可用模型 |

---

## ⚠️ 已知限制与上线前必读

本项目是 **demo**，**不满足生产要求**。上线前至少需要：

1. **安全**：Neo4j 凭证目前硬编码在配置中 → 生产应改后端代理、加 API 鉴权；Neo4j 绑 127.0.0.1。
2. **数据权威性**：所有医疗数据**必须由执业兽医审核**后才能对外。当前为人工策展，虽源自权威源但未经专家复核。
3. **免责**：UI 已有首屏免责声明弹窗，但上线需显著声明"仅供参考，不替代兽医诊疗"。
4. **RAG 覆盖**：语料仅 12 篇，部分常见问题可能检索不到精准答案。

详见 [技术踩坑.md](技术踩坑.md) 和 [优化思路.md](优化思路.md)。

---

## 📚 相关文档

| 文档 | 内容 |
|---|---|
| [方案设计.md](方案设计.md) | 完整方案设计：架构、数据模型、数据源、部署方案 |
| [技术踩坑.md](技术踩坑.md) | 开发过程中的坑与解决方案（部署/Neo4j/GraphRAG/Nginx/前端/对话） |
| [优化思路.md](优化思路.md) | 优化路线图：P0 体验打磨 → P1 检索质量 → P2 融合 → P3 生产化 → P4 长期运营 |

---

## 📜 许可

代码 MIT。数据为人工策编辑纂的事实性内容（每条附 `source` 出处），权威原文不重分发。Neo4j / GraphRAG / Ollama / vis-network 各遵循其自身许可。
