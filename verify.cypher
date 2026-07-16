// 验证扩充后数据
// 1. 节点数
MATCH (n) RETURN labels(n)[0] AS label, count(*) AS cnt ORDER BY cnt DESC;
// 2. 关系数
MATCH ()-[r]->() RETURN type(r) AS rel, count(*) AS cnt ORDER BY cnt DESC;
// 3. 金毛风险链：易感病 + 每个病的治疗药（验证"用药"环补全）
MATCH (b:Breed {name:'金毛寻回犬'})-[:SUSCEPTIBLE_TO]->(d:Disease)
OPTIONAL MATCH (m:Medication)-[:TREATS]->(d)
RETURN d.name AS 易感病, collect(m.name) AS 治疗药;
// 4. 折耳猫的标志性遗传病（验证新增品种）
MATCH (b:Breed {name:'苏格兰折耳猫'})-[:SUSCEPTIBLE_TO]->(d:Disease) RETURN b.name, d.name;
// 5. 疫苗预防维度（验证新维度）
MATCH (d:Disease)-[:PREVENTED_BY]->(v:Vaccine) RETURN d.name AS 可预防疾病, v.name AS 疫苗 ORDER BY v.name;
