-- ==============================================================================
-- ScienceReview – Consolidação estatística das medições (somente SQL do PostgreSQL)
-- Executar após os cenários. Cria visões no esquema bench e exibe os resumos.
-- Medições de aquecimento (repeticao = 0) são excluídas.
--
-- Definições:
--   speedup S = média(baseline) / média(plano)   (S > 1 ganho; S < 1 degradação)
--   ANÁLISE EXPLORATÓRIA (as métricas do barema são o speedup médio e o desvio padrão):
--   Teste de Welch: t = (m_b - m_p) / sqrt(s_b²/n_b + s_p²/n_p); |t| > 2,093 (t(0,975; 19))
--   => "ganho (exploratório)" ou "perda (exploratório)"; senão "sem diferença detectada".
--   IC95% aproximado de S (método delta em escala log, erro padrão das médias):
--   S · exp(±2,093 · sqrt((s_b/m_b)²/n_b + (s_p/m_p)²/n_p)).
--   Limitações: as 20 execuções de um cenário são consecutivas (não totalmente independentes) e
--   há 60 comparações por rodada sem correção para comparações múltiplas; os resultados do teste
--   e do IC servem apenas para orientar a interpretação, não como prova de superioridade.
--   dp_propagado = S · sqrt((s_b/m_b)² + (s_p/m_p)²) (fórmula do relatório original, que mede a
--   dispersão de execuções individuais, não a incerteza da média; mantida apenas para comparação).
--   Por plano: média e desvio padrão amostral dos 20 speedups individuais (exigência do barema),
--   além da média geométrica (mais adequada para razões).
-- ==============================================================================

CREATE OR REPLACE VIEW bench.vw_resumo AS
SELECT m.cenario, m.consulta, c.categoria,
       count(*)                                                      AS n,
       avg(m.execution_ms)                                           AS media_ms,
       stddev_samp(m.execution_ms)                                   AS dp_ms,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY m.execution_ms)   AS mediana_ms,
       min(m.execution_ms)                                           AS min_ms,
       max(m.execution_ms)                                           AS max_ms,
       avg(m.planning_ms)                                            AS media_planejamento_ms,
       min(m.linhas)                                                 AS linhas_min,
       max(m.linhas)                                                 AS linhas_max,
       avg(m.shared_hit + m.shared_read)                             AS media_buffers,
       max(m.jit_ms)                                                 AS jit_ms_max
FROM bench.medicao m
JOIN bench.consulta c ON c.id = m.consulta
WHERE NOT m.aquecimento
GROUP BY m.cenario, m.consulta, c.categoria;

CREATE OR REPLACE VIEW bench.vw_speedup AS
SELECT x.*,
       CASE WHEN x.t_welch >  2.093 THEN 'ganho (exploratório)'
            WHEN x.t_welch < -2.093 THEN 'perda (exploratório)'
            ELSE 'sem diferença detectada' END                        AS classificacao,
       x.speedup * exp(-2.093 * x.erro_rel_log)                      AS ic95_inf,
       x.speedup * exp( 2.093 * x.erro_rel_log)                      AS ic95_sup
FROM (
    SELECT p.cenario AS plano, p.consulta, p.categoria,
           b.n AS n_base, b.media_ms AS media_base_ms, b.dp_ms AS dp_base_ms,
           p.n AS n_plano, p.media_ms AS media_plano_ms, p.dp_ms AS dp_plano_ms,
           b.media_ms / p.media_ms                                    AS speedup,
           (b.media_ms - p.media_ms) / NULLIF(sqrt(b.dp_ms ^ 2 / b.n + p.dp_ms ^ 2 / p.n), 0) AS t_welch,
           sqrt((b.dp_ms / b.media_ms) ^ 2 / b.n + (p.dp_ms / p.media_ms) ^ 2 / p.n) AS erro_rel_log,
           (b.media_ms / p.media_ms) * sqrt((b.dp_ms / b.media_ms) ^ 2 + (p.dp_ms / p.media_ms) ^ 2) AS dp_propagado,
           (b.linhas_min = p.linhas_min AND b.linhas_max = p.linhas_max) AS mesmo_resultado
    FROM bench.vw_resumo p
    JOIN bench.vw_resumo b ON b.consulta = p.consulta AND b.cenario = 'BASELINE'
    WHERE p.cenario <> 'BASELINE'
) x;

DROP VIEW IF EXISTS bench.vw_speedup_plano;
CREATE VIEW bench.vw_speedup_plano AS
SELECT plano,
       count(*)                                                        AS consultas,
       avg(speedup)                                                    AS speedup_medio,
       stddev_samp(speedup)                                            AS dp_speedup,
       exp(avg(ln(speedup)))                                           AS speedup_geometrico,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY speedup)            AS speedup_mediano,
       min(speedup)                                                    AS speedup_min,
       max(speedup)                                                    AS speedup_max,
       count(*) FILTER (WHERE speedup > 1)                             AS beneficiadas,
       count(*) FILTER (WHERE speedup < 1)                             AS prejudicadas,
       count(*) FILTER (WHERE classificacao = 'ganho (exploratório)')  AS ganho_exploratorio,
       count(*) FILTER (WHERE classificacao = 'perda (exploratório)')  AS perda_exploratoria,
       count(*) FILTER (WHERE classificacao = 'sem diferença detectada') AS sem_diferenca_detectada
FROM bench.vw_speedup
GROUP BY plano;

CREATE OR REPLACE VIEW bench.vw_speedup_plano_categoria AS
SELECT plano, categoria, count(*) AS consultas, avg(speedup) AS speedup_medio,
       stddev_samp(speedup) AS dp_speedup, exp(avg(ln(speedup))) AS speedup_geometrico,
       count(*) FILTER (WHERE speedup > 1) AS beneficiadas, count(*) FILTER (WHERE speedup < 1) AS prejudicadas
FROM bench.vw_speedup
GROUP BY plano, categoria;

-- Melhor cenário OBSERVADO (menor tempo médio) entre BASELINE, P1, P2 e P3 – o baseline participa.
-- "evidencia_exploratoria" indica se o melhor plano difere do baseline pelo teste de Welch; menor
-- média observada não significa superioridade estatisticamente demonstrada.
DROP VIEW IF EXISTS bench.vw_melhor_plano;
CREATE VIEW bench.vw_melhor_plano AS
WITH candidatos AS (
    SELECT r.consulta, r.categoria, r.cenario, r.media_ms, b.media_ms AS media_base_ms
    FROM bench.vw_resumo r
    JOIN bench.vw_resumo b ON b.consulta = r.consulta AND b.cenario = 'BASELINE'
    WHERE r.cenario IN ('BASELINE', 'P1', 'P2', 'P3')
), melhor AS (
    SELECT DISTINCT ON (consulta) * FROM candidatos ORDER BY consulta, media_ms
), melhor_indexado AS (
    SELECT DISTINCT ON (consulta) consulta, plano, speedup, classificacao
    FROM bench.vw_speedup WHERE plano IN ('P1', 'P2', 'P3') ORDER BY consulta, speedup DESC
)
SELECT m.consulta, m.categoria,
       m.cenario                         AS melhor_cenario_observado,
       m.media_ms                        AS melhor_media_ms,
       m.media_base_ms                   AS media_baseline_ms,
       m.media_base_ms / m.media_ms      AS speedup_do_melhor,
       CASE WHEN m.cenario = 'BASELINE' THEN 'baseline mais rápido em média (nenhum plano o superou)'
            ELSE i.classificacao END     AS evidencia_exploratoria,
       i.plano                           AS melhor_plano_indexado,
       i.speedup                         AS speedup_melhor_plano_indexado
FROM melhor m
JOIN melhor_indexado i ON i.consulta = m.consulta;

-- Uso efetivo dos índices do plano pelo otimizador (nome do índice no plano JSON da 1ª medição).
CREATE OR REPLACE VIEW bench.vw_uso_indices AS
SELECT ip.plano, c.id AS consulta, ip.nome AS indice,
       position(ip.nome IN pe.plano::text) > 0 AS usado_no_plano
FROM bench.indice_plano ip
JOIN bench.consulta c ON ip.consulta = c.id OR (ip.consulta IS NULL)
JOIN bench.plano_execucao pe ON pe.cenario = ip.plano AND pe.consulta = c.id AND pe.tipo = 'medicao_1';

-- Nós de acesso de cada plano (resumo textual dos tipos de nó presentes no plano JSON).
CREATE OR REPLACE VIEW bench.vw_nos_plano AS
SELECT pe.cenario, pe.consulta,
       string_agg(DISTINCT n.no, ', ' ORDER BY n.no) AS tipos_de_no
FROM bench.plano_execucao pe
CROSS JOIN LATERAL (
    SELECT (regexp_matches(pe.plano::text, '"Node Type": "([^"]+)"', 'g'))[1] AS no
) n
WHERE pe.tipo = 'medicao_1'
GROUP BY pe.cenario, pe.consulta;

-- ------------------------------------------------------------------------------
-- Relatórios
-- ------------------------------------------------------------------------------
-- 1) Contagem de medições válidas por cenário (esperado: 20 consultas x 20 = 400)
SELECT cenario, count(*) FILTER (WHERE NOT aquecimento) AS medicoes_validas,
       count(*) FILTER (WHERE aquecimento) AS aquecimentos, count(DISTINCT consulta) AS consultas
FROM bench.medicao GROUP BY cenario ORDER BY cenario;

-- 2) Tempo médio e desvio padrão por consulta e cenário (ms)
SELECT consulta, categoria,
       round(max(media_ms) FILTER (WHERE cenario = 'BASELINE')::numeric, 3) AS baseline_media,
       round(max(dp_ms)    FILTER (WHERE cenario = 'BASELINE')::numeric, 3) AS baseline_dp,
       round(max(media_ms) FILTER (WHERE cenario = 'P1')::numeric, 3) AS p1_media,
       round(max(dp_ms)    FILTER (WHERE cenario = 'P1')::numeric, 3) AS p1_dp,
       round(max(media_ms) FILTER (WHERE cenario = 'P2')::numeric, 3) AS p2_media,
       round(max(dp_ms)    FILTER (WHERE cenario = 'P2')::numeric, 3) AS p2_dp,
       round(max(media_ms) FILTER (WHERE cenario = 'P3')::numeric, 3) AS p3_media,
       round(max(dp_ms)    FILTER (WHERE cenario = 'P3')::numeric, 3) AS p3_dp
FROM bench.vw_resumo GROUP BY consulta, categoria ORDER BY consulta;

-- 3) Speedup por consulta e plano
SELECT consulta, plano, round(speedup::numeric, 3) AS speedup,
       round(ic95_inf::numeric, 3) AS ic95_inf, round(ic95_sup::numeric, 3) AS ic95_sup,
       round(t_welch::numeric, 2) AS t_welch, classificacao, mesmo_resultado
FROM bench.vw_speedup WHERE plano IN ('P1', 'P2', 'P3') ORDER BY consulta, plano;

-- 4) Speedup médio e desvio padrão por plano (métricas do barema; colunas de teste são exploratórias)
SELECT plano, consultas, round(speedup_medio::numeric, 3) AS speedup_medio, round(dp_speedup::numeric, 3) AS dp_speedup,
       round(speedup_geometrico::numeric, 3) AS speedup_geometrico, round(speedup_mediano::numeric, 3) AS speedup_mediano,
       round(speedup_min::numeric, 3) AS minimo, round(speedup_max::numeric, 3) AS maximo,
       beneficiadas, prejudicadas, ganho_exploratorio, perda_exploratoria, sem_diferenca_detectada
FROM bench.vw_speedup_plano ORDER BY plano;

-- 5) Melhor cenário observado por consulta (inclui o baseline) e melhor plano indexado
SELECT consulta, categoria, melhor_cenario_observado, round(melhor_media_ms::numeric, 3) AS melhor_media_ms,
       round(speedup_do_melhor::numeric, 3) AS speedup_do_melhor, evidencia_exploratoria,
       melhor_plano_indexado, round(speedup_melhor_plano_indexado::numeric, 3) AS speedup_melhor_plano_indexado
FROM bench.vw_melhor_plano ORDER BY consulta;
