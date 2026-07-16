// 宠物养护知识图谱 — 本体与数据入库脚本
// 用法：CSV 放在 import/ 目录，本脚本经 cypher-shell 执行

// ===== 1. 唯一性约束 =====
CREATE CONSTRAINT species_name IF NOT EXISTS FOR (s:Species) REQUIRE s.name IS UNIQUE;
CREATE CONSTRAINT breed_name IF NOT EXISTS FOR (b:Breed) REQUIRE b.name IS UNIQUE;
CREATE CONSTRAINT disease_name IF NOT EXISTS FOR (d:Disease) REQUIRE d.name IS UNIQUE;
CREATE CONSTRAINT food_name IF NOT EXISTS FOR (f:Food) REQUIRE f.name IS UNIQUE;
CREATE CONSTRAINT med_name IF NOT EXISTS FOR (m:Medication) REQUIRE m.name IS UNIQUE;
CREATE CONSTRAINT symptom_name IF NOT EXISTS FOR (sy:Symptom) REQUIRE sy.name IS UNIQUE;
CREATE CONSTRAINT bs_name IF NOT EXISTS FOR (bs:BodySystem) REQUIRE bs.name IS UNIQUE;
CREATE CONSTRAINT vaccine_name IF NOT EXISTS FOR (v:Vaccine) REQUIRE v.name IS UNIQUE;

// ===== 2. 物种 =====
LOAD CSV WITH HEADERS FROM 'file:///species.csv' AS row
MERGE (s:Species {name: row.name}) SET s.name_en = row.name_en;

// ===== 3. 身体系统 =====
LOAD CSV WITH HEADERS FROM 'file:///body_systems.csv' AS row
MERGE (bs:BodySystem {name: row.name}) SET bs.name_en = row.name_en;

// ===== 4. 品种 + BELONGS_TO =====
LOAD CSV WITH HEADERS FROM 'file:///breeds.csv' AS row
MERGE (s:Species {name: row.species})
MERGE (b:Breed {name: row.name})
SET b.name_en = row.name_en, b.aliases = split(row.aliases,'|'),
    b.size_group = row.size_group, b.lifespan_years = row.lifespan_years,
    b.origin = row.origin, b.source = row.source
MERGE (b)-[:BELONGS_TO]->(s);

// ===== 5. 疾病 =====
LOAD CSV WITH HEADERS FROM 'file:///diseases.csv' AS row
MERGE (d:Disease {name: row.name})
SET d.name_en = row.name_en, d.aliases = split(row.aliases,'|'),
    d.severity = row.severity, d.is_genetic = row.is_genetic,
    d.description = row.description, d.source = row.source;

// ===== 6. 食物 =====
LOAD CSV WITH HEADERS FROM 'file:///foods.csv' AS row
MERGE (f:Food {name: row.name})
SET f.name_en = row.name_en, f.aliases = split(row.aliases,'|'),
    f.category = row.category, f.source = row.source;

// ===== 7. 药物 =====
LOAD CSV WITH HEADERS FROM 'file:///medications.csv' AS row
MERGE (m:Medication {name: row.name})
SET m.name_en = row.name_en, m.aliases = split(row.aliases,'|'),
    m.drug_class = row.drug_class, m.otc_or_rx = row.otc_or_rx, m.source = row.source;

// ===== 8. 症状 =====
LOAD CSV WITH HEADERS FROM 'file:///symptoms.csv' AS row
MERGE (sy:Symptom {name: row.name})
SET sy.name_en = row.name_en, sy.aliases = split(row.aliases,'|'), sy.source = row.source;

// ===== 8b. 疫苗 =====
LOAD CSV WITH HEADERS FROM 'file:///vaccines.csv' AS row
MERGE (v:Vaccine {name: row.name})
SET v.name_en = row.name_en, v.aliases = split(row.aliases,'|'), v.covers = row.covers, v.source = row.source;

// ===== 9. 疾病 AFFECTS 身体系统 =====
LOAD CSV WITH HEADERS FROM 'file:///disease_affects.csv' AS row
MATCH (d:Disease {name: row.disease}), (bs:BodySystem {name: row.body_system})
MERGE (d)-[r:AFFECTS]->(bs) SET r.source = row.source;

// ===== 10. 品种 SUSCEPTIBLE_TO 疾病 =====
LOAD CSV WITH HEADERS FROM 'file:///breed_disease.csv' AS row
MATCH (b:Breed {name: row.breed}), (d:Disease {name: row.disease})
MERGE (b)-[r:SUSCEPTIBLE_TO]->(d) SET r.prevalence = row.prevalence, r.note = row.note, r.source = row.source;

// ===== 11. 食物 TOXIC_TO 物种 =====
LOAD CSV WITH HEADERS FROM 'file:///food_toxic.csv' AS row
MATCH (f:Food {name: row.food}), (s:Species {name: row.species})
MERGE (f)-[r:TOXIC_TO]->(s) SET r.severity = row.severity, r.toxin = row.toxin, r.mechanism = row.mechanism, r.source = row.source;

// ===== 12. 药物 UNSAFE_FOR 物种 =====
LOAD CSV WITH HEADERS FROM 'file:///drug_unsafe_for.csv' AS row
MATCH (m:Medication {name: row.medication}), (s:Species {name: row.species})
MERGE (m)-[r:UNSAFE_FOR]->(s) SET r.severity = row.severity, r.reason = row.reason, r.source = row.source;

// ===== 13. 药物 TREATS 疾病 =====
LOAD CSV WITH HEADERS FROM 'file:///drug_treats.csv' AS row
MATCH (m:Medication {name: row.medication}), (d:Disease {name: row.disease})
MERGE (m)-[r:TREATS]->(d) SET r.dosage_note = row.dosage_note, r.source = row.source;

// ===== 14. 疾病 AVOID_FOOD 食物 =====
LOAD CSV WITH HEADERS FROM 'file:///disease_avoid_food.csv' AS row
MATCH (d:Disease {name: row.disease}), (f:Food {name: row.food})
MERGE (d)-[r:AVOID_FOOD]->(f) SET r.reason = row.reason, r.source = row.source;

// ===== 15. 症状 INDICATES 疾病 =====
LOAD CSV WITH HEADERS FROM 'file:///symptom_indicates.csv' AS row
MATCH (sy:Symptom {name: row.symptom}), (d:Disease {name: row.disease})
MERGE (sy)-[r:INDICATES]->(d) SET r.source = row.source;

// ===== 16. 疾病 PREVENTED_BY 疫苗 =====
LOAD CSV WITH HEADERS FROM 'file:///disease_prevented_by.csv' AS row
MATCH (d:Disease {name: row.disease}), (v:Vaccine {name: row.vaccine})
MERGE (d)-[r:PREVENTED_BY]->(v) SET r.note = row.note, r.source = row.source;
