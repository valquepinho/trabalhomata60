-- ==============================================================================
-- ScienceReview – Infraestrutura do experimento de indexação (PostgreSQL 12+, testado no 16)
-- Executar UMA vez, no banco já criado (01_schema.sql) e populado (02_povoamento.sql),
-- no Query Tool do pgAdmin (com Auto commit ligado, padrão) ou no psql.
--
-- Cria o esquema "bench", separado do esquema de dados "public", com:
--   bench.consulta         – as 20 consultas selecionadas (texto idêntico ao catálogo)
--   bench.indice_plano     – os índices de cada plano (P1, P2, P3 por consulta; G1–G3 globais)
--   bench.medicao          – uma linha por execução (aquecimento marcado e excluído das estatísticas)
--   bench.plano_execucao   – planos JSON (1ª medição e uma execução extra com TIMING ON como evidência)
--   bench.estado_indices   – índices existentes em public durante cada medição (prova de isolamento)
--   bench.ambiente         – versão e configurações do PostgreSQL no momento de cada cenário
-- O script é idempotente: recria funções e dados de definição, mas NÃO apaga medições.
-- Recursos específicos do PostgreSQL: PL/pgSQL, procedimentos (CALL), EXPLAIN (... FORMAT JSON),
-- tipos json/jsonb, clock_timestamp(), regclass.
-- ==============================================================================

CREATE SCHEMA IF NOT EXISTS bench;

CREATE TABLE IF NOT EXISTS bench.consulta (
    id         TEXT PRIMARY KEY,
    categoria  TEXT NOT NULL,
    titulo     TEXT NOT NULL,
    tabelas    TEXT[] NOT NULL,
    sql        TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS bench.indice_plano (
    plano     TEXT NOT NULL,            -- P1, P2, P3 (por consulta) ou G1, G2, G3 (globais)
    consulta  TEXT,                     -- nula nos planos globais
    ordem     INTEGER NOT NULL,
    nome      TEXT NOT NULL,
    tabela    TEXT NOT NULL,
    ddl       TEXT NOT NULL,
    PRIMARY KEY (plano, nome)
);

CREATE TABLE IF NOT EXISTS bench.medicao (
    id            BIGSERIAL PRIMARY KEY,
    cenario       TEXT NOT NULL,        -- BASELINE, P1, P2, P3, G1, G2, G3, BASELINE_CONTROLE
    consulta      TEXT NOT NULL,
    repeticao     INTEGER NOT NULL,     -- 0 = aquecimento; 1..n = medições válidas
    aquecimento   BOOLEAN NOT NULL,
    execution_ms  DOUBLE PRECISION NOT NULL,
    planning_ms   DOUBLE PRECISION,
    linhas        BIGINT,
    shared_hit    BIGINT,
    shared_read   BIGINT,
    jit_ms        DOUBLE PRECISION,
    no_raiz       TEXT,
    registrado_em TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS bench.plano_execucao (
    cenario   TEXT NOT NULL,
    consulta  TEXT NOT NULL,
    tipo      TEXT NOT NULL,            -- 'medicao_1' (TIMING OFF) ou 'evidencia_timing' (TIMING ON)
    plano     JSON NOT NULL,
    PRIMARY KEY (cenario, consulta, tipo)
);

CREATE TABLE IF NOT EXISTS bench.estado_indices (
    cenario       TEXT NOT NULL,
    consulta      TEXT NOT NULL,
    indexname     TEXT NOT NULL,
    tablename     TEXT NOT NULL,
    experimental  BOOLEAN NOT NULL,
    indexdef      TEXT NOT NULL,
    PRIMARY KEY (cenario, consulta, indexname)
);

CREATE TABLE IF NOT EXISTS bench.ambiente (
    cenario  TEXT NOT NULL,
    chave    TEXT NOT NULL,
    valor    TEXT,
    PRIMARY KEY (cenario, chave)
);

CREATE TABLE IF NOT EXISTS bench.execucao_cenario (
    cenario      TEXT PRIMARY KEY,
    repeticoes   INTEGER NOT NULL,
    aquecimento  INTEGER NOT NULL,
    inicio       TIMESTAMPTZ NOT NULL,
    fim          TIMESTAMPTZ,
    situacao     TEXT NOT NULL          -- EM_EXECUCAO ou CONCLUIDO
);

-- As tabelas do esquema bench recebem inserções antes e durante o experimento; o autovacuum/
-- autoanalyze delas é desligado para não gerar atividade de fundo durante as medições (as tabelas de
-- dados em public não são alteradas pelo experimento, logo não disparam autovacuum).
ALTER TABLE bench.consulta         SET (autovacuum_enabled = false);
ALTER TABLE bench.indice_plano     SET (autovacuum_enabled = false);
ALTER TABLE bench.medicao          SET (autovacuum_enabled = false);
ALTER TABLE bench.plano_execucao   SET (autovacuum_enabled = false);
ALTER TABLE bench.estado_indices   SET (autovacuum_enabled = false);
ALTER TABLE bench.ambiente         SET (autovacuum_enabled = false);
ALTER TABLE bench.execucao_cenario SET (autovacuum_enabled = false);

-- Índices experimentais = prefixos idx_q (planos por consulta) e idx_g (planos globais).
CREATE OR REPLACE FUNCTION bench.indices_experimentais()
RETURNS TABLE (indexname TEXT, tablename TEXT)
LANGUAGE sql STABLE AS $$
    SELECT i.indexname::text, i.tablename::text
    FROM pg_indexes i
    WHERE i.schemaname = 'public'
      AND (i.indexname LIKE 'idx\_q%' OR i.indexname LIKE 'idx\_g%')
    ORDER BY 1;
$$;

-- Índices do baseline: todos os índices de public que não são experimentais
-- (sustentam PRIMARY KEY, UNIQUE ou os índices únicos do esquema).
CREATE OR REPLACE VIEW bench.vw_indices_baseline AS
SELECT i.tablename, i.indexname,
       COALESCE((SELECT c.contype::text FROM pg_constraint c
                 WHERE c.conindid = (quote_ident(i.schemaname) || '.' || quote_ident(i.indexname))::regclass
                 LIMIT 1), 'u(indice)') AS origem,     -- p = PRIMARY KEY, u = UNIQUE
       i.indexdef
FROM pg_indexes i
WHERE i.schemaname = 'public'
  AND NOT (i.indexname LIKE 'idx\_q%' OR i.indexname LIKE 'idx\_g%')
ORDER BY i.tablename, i.indexname;

-- Recuperação: remove qualquer índice experimental remanescente (ex.: após uma falha).
CREATE OR REPLACE PROCEDURE bench.limpar_indices()
LANGUAGE plpgsql AS $$
DECLARE
    r RECORD;
    n INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM bench.indices_experimentais() LOOP
        EXECUTE format('DROP INDEX IF EXISTS public.%I', r.indexname);
        n := n + 1;
    END LOOP;
    RAISE NOTICE 'Índices experimentais removidos: %', n;
END;
$$;

-- Registra versão e parâmetros relevantes do servidor.
CREATE OR REPLACE PROCEDURE bench.registrar_ambiente(p_cenario TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM bench.ambiente WHERE cenario = p_cenario;
    INSERT INTO bench.ambiente (cenario, chave, valor)
    SELECT p_cenario, 'version', version()
    UNION ALL
    SELECT p_cenario, name, setting || COALESCE(' ' || unit, '')
    FROM pg_settings
    WHERE name IN ('shared_buffers', 'work_mem', 'effective_cache_size', 'random_page_cost', 'seq_page_cost',
                   'jit', 'jit_above_cost', 'max_parallel_workers_per_gather', 'enable_seqscan',
                   'enable_indexscan', 'enable_bitmapscan', 'enable_indexonlyscan', 'default_statistics_target',
                   'track_io_timing', 'server_version', 'effective_io_concurrency')
    UNION ALL
    SELECT p_cenario, 'tamanho_banco', pg_size_pretty(pg_database_size(current_database()));
END;
$$;

-- Mede uma consulta: p_aquecimento execuções descartadas + p_repeticoes medidas.
-- Tempo = "Execution Time" de EXPLAIN (ANALYZE, BUFFERS, TIMING OFF, FORMAT JSON),
-- medido no servidor (não inclui rede/cliente). TIMING OFF evita o custo de
-- cronometrar cada nó; o tempo total continua sendo medido.
CREATE OR REPLACE PROCEDURE bench.medir(p_cenario TEXT, p_consulta TEXT, p_repeticoes INTEGER, p_aquecimento INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    v_sql   TEXT;
    v_plano JSON;
    v_rep   INTEGER;
BEGIN
    SELECT sql INTO STRICT v_sql FROM bench.consulta WHERE id = p_consulta;
    FOR v_rep IN (1 - p_aquecimento) .. p_repeticoes LOOP
        EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, TIMING OFF, FORMAT JSON) ' || v_sql INTO v_plano;
        INSERT INTO bench.medicao (cenario, consulta, repeticao, aquecimento, execution_ms, planning_ms,
                                   linhas, shared_hit, shared_read, jit_ms, no_raiz)
        VALUES (p_cenario, p_consulta, GREATEST(v_rep, 0), v_rep <= 0,
                (v_plano -> 0 ->> 'Execution Time')::double precision,
                (v_plano -> 0 ->> 'Planning Time')::double precision,
                (v_plano -> 0 -> 'Plan' ->> 'Actual Rows')::bigint,
                (v_plano -> 0 -> 'Plan' ->> 'Shared Hit Blocks')::bigint,
                (v_plano -> 0 -> 'Plan' ->> 'Shared Read Blocks')::bigint,
                (v_plano -> 0 -> 'JIT' -> 'Timing' ->> 'Total')::double precision,
                v_plano -> 0 -> 'Plan' ->> 'Node Type');
        IF v_rep = 1 THEN
            INSERT INTO bench.plano_execucao VALUES (p_cenario, p_consulta, 'medicao_1', v_plano);
        END IF;
    END LOOP;
    -- Evidência adicional (não entra nas estatísticas): plano com tempo por nó.
    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || v_sql INTO v_plano;
    INSERT INTO bench.plano_execucao VALUES (p_cenario, p_consulta, 'evidencia_timing', v_plano);
END;
$$;

-- Executa um cenário completo e remove os índices que criou.
--   BASELINE : apenas os índices de PK/UNIQUE do esquema.
--   P1/P2/P3 : para cada consulta, cria SOMENTE os índices do plano daquela consulta,
--              mede, e remove-os antes da consulta seguinte (sem contaminação).
--   G1/G2/G3 : (análise complementar) cria todos os índices do plano global, mede as 20
--              consultas e remove-os ao final.
--   BASELINE_CONTROLE : (análise complementar) repete o baseline ao final, para estimar a
--              variabilidade entre execuções do mesmo cenário no mesmo ambiente.
-- O cenário inteiro executa em UMA transação (compatível com o pgAdmin, que envia o arquivo
-- como uma única requisição): se ocorrer qualquer erro, tudo é desfeito – inclusive os
-- CREATE INDEX – e as medições anteriores do cenário são preservadas.
CREATE OR REPLACE PROCEDURE bench.executar_cenario(p_cenario TEXT, p_repeticoes INTEGER DEFAULT 20,
                                                   p_aquecimento INTEGER DEFAULT 1)
LANGUAGE plpgsql AS $$
DECLARE
    c        RECORD;
    ix       RECORD;
    v_tab    TEXT;
    v_global BOOLEAN := p_cenario IN ('G1', 'G2', 'G3');
    v_esper  TEXT[];
    v_atual  TEXT[];
BEGIN
    IF p_cenario NOT IN ('BASELINE', 'P1', 'P2', 'P3', 'G1', 'G2', 'G3', 'BASELINE_CONTROLE') THEN
        RAISE EXCEPTION 'Cenário inválido: % (use BASELINE, P1, P2, P3, G1, G2, G3 ou BASELINE_CONTROLE)', p_cenario;
    END IF;
    IF p_repeticoes < 1 OR p_aquecimento < 0 THEN
        RAISE EXCEPTION 'Parâmetros inválidos: repetições >= 1 e aquecimento >= 0';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_stat_user_tables
               WHERE schemaname = 'public' AND last_vacuum IS NULL AND last_autovacuum IS NULL) THEN
        RAISE EXCEPTION 'Há tabelas de dados sem VACUUM (mapa de visibilidade). Execute banco/02b_vacuum_analyze.sql antes.';
    END IF;
    IF EXISTS (SELECT 1 FROM bench.indices_experimentais()) THEN
        RAISE EXCEPTION 'Existem índices experimentais no banco (%). Execute CALL bench.limpar_indices(); antes.',
            (SELECT string_agg(indexname, ', ') FROM bench.indices_experimentais());
    END IF;

    DELETE FROM bench.medicao        WHERE cenario = p_cenario;
    DELETE FROM bench.plano_execucao WHERE cenario = p_cenario;
    DELETE FROM bench.estado_indices WHERE cenario = p_cenario;
    DELETE FROM bench.execucao_cenario WHERE cenario = p_cenario;
    INSERT INTO bench.execucao_cenario VALUES (p_cenario, p_repeticoes, p_aquecimento, clock_timestamp(), NULL, 'EM_EXECUCAO');
    CALL bench.registrar_ambiente(p_cenario);
    -- Grava páginas sujas pendentes (ex.: da carga) antes de medir, para que um checkpoint
    -- não coincida com as medições. Requer superusuário ou pg_checkpoint (PG15+); sem
    -- privilégio, o passo é ignorado e registrado em bench.ambiente.
    BEGIN
        EXECUTE 'CHECKPOINT';
    EXCEPTION WHEN insufficient_privilege THEN
        INSERT INTO bench.ambiente VALUES (p_cenario, 'checkpoint_inicial', 'não executado (sem privilégio)');
    END;

    IF v_global THEN
        FOR ix IN SELECT * FROM bench.indice_plano WHERE plano = p_cenario ORDER BY ordem LOOP
            EXECUTE ix.ddl;
        END LOOP;
        FOR v_tab IN SELECT DISTINCT tabela FROM bench.indice_plano WHERE plano = p_cenario LOOP
            EXECUTE format('ANALYZE public.%I', v_tab);
        END LOOP;
    END IF;

    FOR c IN SELECT * FROM bench.consulta ORDER BY id LOOP
        IF p_cenario IN ('P1', 'P2', 'P3') THEN
            FOR ix IN SELECT * FROM bench.indice_plano WHERE plano = p_cenario AND consulta = c.id ORDER BY ordem LOOP
                EXECUTE ix.ddl;
            END LOOP;
        END IF;
        -- Estatísticas das tabelas da consulta (com 5.000 linhas o ANALYZE lê a tabela inteira,
        -- logo as estatísticas são idênticas em todos os cenários).
        FOREACH v_tab IN ARRAY c.tabelas LOOP
            EXECUTE format('ANALYZE public.%I', v_tab);
        END LOOP;

        -- Verificação automática do isolamento: os índices experimentais presentes devem ser
        -- exatamente os do plano em teste (nenhum no baseline).
        SELECT COALESCE(array_agg(nome ORDER BY nome), '{}') INTO v_esper
        FROM bench.indice_plano
        WHERE plano = p_cenario AND (v_global OR consulta = c.id);
        SELECT COALESCE(array_agg(indexname ORDER BY indexname), '{}') INTO v_atual
        FROM bench.indices_experimentais();
        IF v_esper IS DISTINCT FROM v_atual THEN
            RAISE EXCEPTION 'Isolamento violado em %/%: esperado %, encontrado %', p_cenario, c.id, v_esper, v_atual;
        END IF;
        INSERT INTO bench.estado_indices
        SELECT p_cenario, c.id, i.indexname, i.tablename,
               (i.indexname LIKE 'idx\_q%' OR i.indexname LIKE 'idx\_g%'), i.indexdef
        FROM pg_indexes i WHERE i.schemaname = 'public';

        CALL bench.medir(p_cenario, c.id, p_repeticoes, p_aquecimento);

        IF p_cenario IN ('P1', 'P2', 'P3') THEN
            FOR ix IN SELECT * FROM bench.indice_plano WHERE plano = p_cenario AND consulta = c.id ORDER BY ordem LOOP
                EXECUTE format('DROP INDEX public.%I', ix.nome);
            END LOOP;
            IF EXISTS (SELECT 1 FROM bench.indices_experimentais()) THEN
                RAISE EXCEPTION 'Índices de %/% não foram removidos', p_cenario, c.id;
            END IF;
        END IF;
        RAISE NOTICE '% % concluída', p_cenario, c.id;
    END LOOP;

    IF v_global THEN
        FOR ix IN SELECT * FROM bench.indice_plano WHERE plano = p_cenario ORDER BY ordem LOOP
            EXECUTE format('DROP INDEX public.%I', ix.nome);
        END LOOP;
    END IF;
    IF EXISTS (SELECT 1 FROM bench.indices_experimentais()) THEN
        RAISE EXCEPTION 'Restaram índices experimentais ao final de %', p_cenario;
    END IF;
    UPDATE bench.execucao_cenario SET fim = clock_timestamp(), situacao = 'CONCLUIDO' WHERE cenario = p_cenario;
END;
$$;

-- Visões de consolidação (definições em 06_consolidar_resultados.sql)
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
-- Definição das 20 consultas (texto idêntico a ../consultas/consultas_50.sql)
-- ------------------------------------------------------------------------------
DELETE FROM bench.consulta;
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q03', 'Intermediária', 'Autores distintos por instituição', ARRAY['tbl_escreve', 'tbl_vinculo_institucional', 'tbl_instituicao'], $sql$
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT e.ce_pessoa) AS total_autores
FROM tbl_escreve e
INNER JOIN tbl_vinculo_institucional v ON v.cp_id_vinculo = e.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q05', 'Intermediária', 'Revisões concluídas por revisor', ARRAY['tbl_pessoa', 'tbl_comite', 'tbl_atribuicao_revisao', 'tbl_revisao'], $sql$
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(rev.cp_id_revisao) AS revisoes_concluidas
FROM tbl_pessoa p
INNER JOIN tbl_comite com ON p.cp_id_pessoa = com.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON com.cp_id_comite = atr.ce_revisor
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.status_revisao = 'SUBMETIDA'
GROUP BY p.cp_id_pessoa, p.nm_pessoa
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q06', 'Intermediária', 'Instituições com mais trabalhos aceitos', ARRAY['tbl_submissao', 'tbl_escreve', 'tbl_vinculo_institucional', 'tbl_instituicao'], $sql$
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT s.cp_id_submissao) AS trabalhos_aceitos
FROM tbl_submissao s
INNER JOIN tbl_escreve e ON s.cp_id_submissao = e.ce_submissao
INNER JOIN tbl_vinculo_institucional v ON v.cp_id_vinculo = e.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
WHERE s.status_submissao = 'ACEITA'
GROUP BY i.cp_id_instituicao, i.nm_instituicao
ORDER BY trabalhos_aceitos DESC, i.cp_id_instituicao
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q09', 'Intermediária', 'Conflitos potenciais por instituição (revisor e autor)', ARRAY['tbl_atribuicao_revisao', 'tbl_comite', 'tbl_vinculo_institucional', 'tbl_escreve', 'tbl_instituicao'], $sql$
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
FROM tbl_atribuicao_revisao atr
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_vinculo_institucional vi_rev
        ON vi_rev.ce_pessoa = com.ce_pessoa
       AND vi_rev.dt_inicio <= CAST(atr.dt_atribuicao AS DATE)
       AND (vi_rev.dt_fim IS NULL OR vi_rev.dt_fim >= CAST(atr.dt_atribuicao AS DATE))
INNER JOIN tbl_escreve esc ON esc.ce_submissao = atr.ce_submissao
INNER JOIN tbl_vinculo_institucional vi_aut ON vi_aut.cp_id_vinculo = esc.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = vi_rev.ce_instituicao
WHERE vi_rev.ce_instituicao = vi_aut.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q11', 'Intermediária', 'Convites de revisão recusados por pessoa', ARRAY['tbl_pessoa', 'tbl_comite', 'tbl_atribuicao_revisao'], $sql$
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS recusas
FROM tbl_pessoa p
INNER JOIN tbl_comite c ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON c.cp_id_comite = atr.ce_revisor
WHERE atr.status_atribuicao = 'RECUSADA'
GROUP BY p.cp_id_pessoa, p.nm_pessoa
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q17', 'Intermediária', 'Pareceres com recomendação de aceite por trilha', ARRAY['tbl_trilha', 'tbl_submissao', 'tbl_atribuicao_revisao', 'tbl_revisao'], $sql$
SELECT t.cp_id_trilha, t.nm_trilha, COUNT(r.cp_id_revisao) AS recomendacoes_positivas
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON t.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_atribuicao_revisao a ON s.cp_id_submissao = a.ce_submissao
INNER JOIN tbl_revisao r ON a.cp_id_atribuicao = r.ce_atribuicao
WHERE r.recomendacao = 'ACEITAR'
  AND r.status_revisao = 'SUBMETIDA'
GROUP BY t.cp_id_trilha, t.nm_trilha
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q21', 'Intermediária', 'Atribuições automáticas por trilha', ARRAY['tbl_trilha', 'tbl_submissao', 'tbl_atribuicao_revisao'], $sql$
SELECT tr.cp_id_trilha, tr.nm_trilha, COUNT(atr.cp_id_atribuicao) AS originadas_automaticamente
FROM tbl_trilha tr
INNER JOIN tbl_submissao s ON tr.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_atribuicao_revisao atr ON s.cp_id_submissao = atr.ce_submissao
WHERE atr.tp_origem_atribuicao = 'AUTOMATICA'
GROUP BY tr.cp_id_trilha, tr.nm_trilha
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q23', 'Intermediária', 'Documentos adicionais por submissão', ARRAY['tbl_submissao', 'tbl_trilha', 'tbl_versao_submissao'], $sql$
SELECT s.cp_id_submissao, s.titulo_submissao, tr.nm_trilha, COUNT(v.cp_id_versao) AS docs_adicionais
FROM tbl_submissao s
INNER JOIN tbl_trilha tr ON s.ce_trilha = tr.cp_id_trilha
INNER JOIN tbl_versao_submissao v ON s.cp_id_submissao = v.ce_submissao
WHERE v.tp_versao = 'DOCUMENTO_ADICIONAL'
GROUP BY s.cp_id_submissao, s.titulo_submissao, tr.nm_trilha
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q25', 'Intermediária', 'Submissões com pareceres ainda sem nota', ARRAY['tbl_submissao', 'tbl_atribuicao_revisao', 'tbl_revisao'], $sql$
SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(rev.cp_id_revisao) AS revisoes_sem_nota
FROM tbl_submissao s
INNER JOIN tbl_atribuicao_revisao atr ON s.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.nota_geral IS NULL
  AND rev.status_revisao <> 'CANCELADA'
GROUP BY s.cp_id_submissao, s.titulo_submissao
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q27', 'Intermediária', 'Submissões no dia do prazo final por trilha e edição', ARRAY['tbl_edicao', 'tbl_trilha', 'tbl_submissao'], $sql$
SELECT ed.nr_edicao, t.cp_id_trilha, t.nm_trilha, COUNT(s.cp_id_submissao) AS submissoes_ultima_hora
FROM tbl_edicao ed
INNER JOIN tbl_trilha t ON ed.cp_id_edicao = t.ce_edicao
INNER JOIN tbl_submissao s ON t.cp_id_trilha = s.ce_trilha
WHERE s.dt_registro >= t.dt_fim_submissoes
  AND s.dt_registro < t.dt_fim_submissoes + INTERVAL '1' DAY
GROUP BY ed.nr_edicao, t.cp_id_trilha, t.nm_trilha
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q31', 'Avançada', 'Revisores com carga acima da média global', ARRAY['tbl_pessoa', 'tbl_comite', 'tbl_atribuicao_revisao'], $sql$
SELECT com.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS carga
FROM tbl_pessoa p
INNER JOIN tbl_comite com ON p.cp_id_pessoa = com.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON com.cp_id_comite = atr.ce_revisor
WHERE atr.status_atribuicao IN ('PENDENTE', 'ACEITA')
GROUP BY com.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa
HAVING COUNT(atr.cp_id_atribuicao) > (
    SELECT AVG(carga.q) FROM (
        SELECT COUNT(a2.cp_id_atribuicao) AS q
        FROM tbl_atribuicao_revisao a2
        WHERE a2.status_atribuicao IN ('PENDENTE', 'ACEITA')
        GROUP BY a2.ce_revisor
    ) AS carga
)
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q33', 'Avançada', 'Submissões com falta de revisores alocados', ARRAY['tbl_trilha', 'tbl_submissao', 'tbl_atribuicao_revisao'], $sql$
SELECT tr.cp_id_trilha, tr.nm_trilha, sub.cp_id_submissao, sub.titulo_submissao,
       COUNT(atr.cp_id_atribuicao) AS alocados, tr.nr_revisores_desejado
FROM tbl_trilha tr
INNER JOIN tbl_submissao sub ON tr.cp_id_trilha = sub.ce_trilha
LEFT JOIN tbl_atribuicao_revisao atr
       ON sub.cp_id_submissao = atr.ce_submissao
      AND atr.status_atribuicao IN ('PENDENTE', 'ACEITA')
WHERE sub.status_submissao = 'EM_REVISAO'
GROUP BY tr.cp_id_trilha, tr.nm_trilha, sub.cp_id_submissao, sub.titulo_submissao, tr.nr_revisores_desejado
HAVING COUNT(atr.cp_id_atribuicao) < tr.nr_revisores_desejado
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q35', 'Avançada', 'Divergência alta entre notas de uma mesma submissão', ARRAY['tbl_submissao', 'tbl_atribuicao_revisao', 'tbl_revisao'], $sql$
SELECT sub.cp_id_submissao, sub.titulo_submissao,
       MAX(rev.nota_geral) AS mx, MIN(rev.nota_geral) AS mn,
       MAX(rev.nota_geral) - MIN(rev.nota_geral) AS divergencia
FROM tbl_submissao sub
INNER JOIN tbl_atribuicao_revisao atr ON sub.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.status_revisao = 'SUBMETIDA'
GROUP BY sub.cp_id_submissao, sub.titulo_submissao
HAVING COUNT(rev.cp_id_revisao) >= 2
   AND MAX(rev.nota_geral) - MIN(rev.nota_geral) >= 3
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q38', 'Avançada', 'Pareceres entregues após o prazo de revisão da trilha', ARRAY['tbl_trilha', 'tbl_submissao', 'tbl_atribuicao_revisao', 'tbl_revisao', 'tbl_comite', 'tbl_pessoa'], $sql$
SELECT tr.cp_id_trilha, tr.nm_trilha, p.cp_id_pessoa, p.nm_pessoa, tr.dt_fim_revisoes, rev.dt_submissao,
       COUNT(rev.cp_id_revisao) OVER (PARTITION BY tr.cp_id_trilha) AS total_atrasos_trilha
FROM tbl_trilha tr
INNER JOIN tbl_submissao sub ON tr.cp_id_trilha = sub.ce_trilha
INNER JOIN tbl_atribuicao_revisao atr ON sub.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_pessoa p ON com.ce_pessoa = p.cp_id_pessoa
WHERE rev.status_revisao = 'SUBMETIDA'
  AND rev.dt_submissao >= tr.dt_fim_revisoes + INTERVAL '1' DAY
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q39', 'Avançada', 'Aceitos ainda sem versão final (camera-ready)', ARRAY['tbl_submissao', 'tbl_trilha', 'tbl_versao_submissao'], $sql$
SELECT sub.cp_id_submissao, sub.titulo_submissao, tr.nm_trilha,
       COUNT(sub.cp_id_submissao) OVER (PARTITION BY tr.cp_id_trilha) AS total_sem_final_trilha
FROM tbl_submissao sub
INNER JOIN tbl_trilha tr ON sub.ce_trilha = tr.cp_id_trilha
WHERE sub.status_submissao = 'ACEITA'
  AND NOT EXISTS (
      SELECT 1
      FROM tbl_versao_submissao ver
      WHERE ver.ce_submissao = sub.cp_id_submissao
        AND ver.tp_versao = 'FINAL'
  )
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q40', 'Avançada', 'Cobertura temática do comitê por tópico', ARRAY['tbl_topico', 'tbl_trilha', 'tbl_aborda', 'tabela_imp_tem_interesse', 'tbl_comite'], $sql$
SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c
                ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha AND c.situacao = 'ATIVO'
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q46', 'Avançada', 'Pareceres de aceitos com nota inferior a algum rejeitado da trilha', ARRAY['tbl_submissao', 'tbl_atribuicao_revisao', 'tbl_revisao'], $sql$
SELECT s_aceito.ce_trilha, s_aceito.cp_id_submissao, s_aceito.titulo_submissao, r_aceito.nota_geral,
       COUNT(r_aceito.cp_id_revisao) OVER (PARTITION BY s_aceito.ce_trilha) AS qtd_casos_trilha
FROM tbl_submissao s_aceito
INNER JOIN tbl_atribuicao_revisao atr_a ON s_aceito.cp_id_submissao = atr_a.ce_submissao
INNER JOIN tbl_revisao r_aceito ON atr_a.cp_id_atribuicao = r_aceito.ce_atribuicao
WHERE s_aceito.status_submissao = 'ACEITA'
  AND r_aceito.status_revisao = 'SUBMETIDA'
  AND r_aceito.nota_geral < ANY (
      SELECT r_rej.nota_geral
      FROM tbl_submissao s_rej
      INNER JOIN tbl_atribuicao_revisao atr_r ON s_rej.cp_id_submissao = atr_r.ce_submissao
      INNER JOIN tbl_revisao r_rej ON atr_r.cp_id_atribuicao = r_rej.ce_atribuicao
      WHERE s_rej.status_submissao = 'REJEITADA'
        AND r_rej.status_revisao = 'SUBMETIDA'
        AND s_rej.ce_trilha = s_aceito.ce_trilha
  )
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q48', 'Avançada', 'Submissões com revisor designado do mesmo país e de outra instituição', ARRAY['tbl_submissao', 'tbl_escreve', 'tbl_pessoa', 'tbl_vinculo_institucional', 'tbl_atribuicao_revisao', 'tbl_comite'], $sql$
SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
FROM tbl_submissao s
INNER JOIN tbl_escreve e ON s.cp_id_submissao = e.ce_submissao
INNER JOIN tbl_pessoa p_autor ON e.ce_pessoa = p_autor.cp_id_pessoa
INNER JOIN tbl_vinculo_institucional vi_autor ON e.ce_vinculo = vi_autor.cp_id_vinculo
WHERE EXISTS (
    SELECT 1
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_comite c ON a.ce_revisor = c.cp_id_comite
    INNER JOIN tbl_pessoa p_revisor ON c.ce_pessoa = p_revisor.cp_id_pessoa
    INNER JOIN tbl_vinculo_institucional vi_revisor
            ON p_revisor.cp_id_pessoa = vi_revisor.ce_pessoa
           AND vi_revisor.dt_inicio <= CAST(a.dt_atribuicao AS DATE)
           AND (vi_revisor.dt_fim IS NULL OR vi_revisor.dt_fim >= CAST(a.dt_atribuicao AS DATE))
    WHERE a.ce_submissao = s.cp_id_submissao
      AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
      AND p_autor.pais_pessoa = p_revisor.pais_pessoa
      AND p_autor.cp_id_pessoa <> p_revisor.cp_id_pessoa
      AND vi_autor.ce_instituicao <> vi_revisor.ce_instituicao
)
GROUP BY s.cp_id_submissao, s.titulo_submissao
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q49', 'Avançada', 'Instituições sem nenhum trabalho rejeitado', ARRAY['tbl_instituicao', 'tbl_vinculo_institucional', 'tbl_escreve', 'tbl_submissao'], $sql$
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT s.cp_id_submissao) AS total_submissoes
FROM tbl_instituicao i
INNER JOIN tbl_vinculo_institucional vi ON i.cp_id_instituicao = vi.ce_instituicao
INNER JOIN tbl_escreve e ON e.ce_vinculo = vi.cp_id_vinculo
INNER JOIN tbl_submissao s ON e.ce_submissao = s.cp_id_submissao
GROUP BY i.cp_id_instituicao, i.nm_instituicao
HAVING COUNT(CASE WHEN s.status_submissao = 'REJEITADA' THEN 1 END) = 0
$sql$);
INSERT INTO bench.consulta (id, categoria, titulo, tabelas, sql) VALUES ('Q50', 'Avançada', 'Revisores que avaliaram as submissões mais bem ranqueadas', ARRAY['tbl_atribuicao_revisao', 'tbl_revisao', 'tbl_pessoa', 'tbl_comite'], $sql$
WITH media_sub AS (
    SELECT a.ce_submissao, AVG(r.nota_geral) AS media, COUNT(*) AS pareceres
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
      AND r.nota_geral IS NOT NULL
    GROUP BY a.ce_submissao
), ranking AS (
    SELECT ce_submissao, RANK() OVER (ORDER BY media DESC, pareceres DESC) AS rk
    FROM media_sub
)
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS avaliou_top10
FROM tbl_pessoa p
INNER JOIN tbl_comite c ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON c.cp_id_comite = atr.ce_revisor
INNER JOIN tbl_revisao r ON r.ce_atribuicao = atr.cp_id_atribuicao AND r.status_revisao = 'SUBMETIDA'
WHERE atr.ce_submissao IN (SELECT ce_submissao FROM ranking WHERE rk <= 10)
GROUP BY p.cp_id_pessoa, p.nm_pessoa
$sql$);

-- Índices dos planos (texto idêntico a ../indexacao/planos_indexacao.sql)
DELETE FROM bench.indice_plano;
INSERT INTO bench.indice_plano (plano, consulta, ordem, nome, tabela, ddl) VALUES
    ('P1', 'Q03', 1, 'idx_q03_p1_escreve_vinculo', 'tbl_escreve', 'CREATE INDEX idx_q03_p1_escreve_vinculo ON tbl_escreve (ce_vinculo)'),
    ('P2', 'Q03', 1, 'idx_q03_p2_escreve_vinc_cob', 'tbl_escreve', 'CREATE INDEX idx_q03_p2_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa)'),
    ('P2', 'Q03', 2, 'idx_q03_p2_vinculo_id_inst', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q03_p2_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('P3', 'Q03', 1, 'idx_q03_p3_escreve_vinc_cob', 'tbl_escreve', 'CREATE INDEX idx_q03_p3_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa)'),
    ('P3', 'Q03', 2, 'idx_q03_p3_vinculo_id_inst', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q03_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('P3', 'Q03', 3, 'idx_q03_p3_inst_id_nome', 'tbl_instituicao', 'CREATE INDEX idx_q03_p3_inst_id_nome ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao)'),
    ('P1', 'Q05', 1, 'idx_q05_p1_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q05_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P1', 'Q05', 2, 'idx_q05_p1_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q05_p1_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P2', 'Q05', 1, 'idx_q05_p2_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q05_p2_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P2', 'Q05', 2, 'idx_q05_p2_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q05_p2_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P2', 'Q05', 3, 'idx_q05_p2_rev_submetida', 'tbl_revisao', 'CREATE INDEX idx_q05_p2_rev_submetida ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE status_revisao = ''SUBMETIDA'''),
    ('P3', 'Q05', 1, 'idx_q05_p3_atrib_revisor_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q05_p3_atrib_revisor_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao)'),
    ('P3', 'Q05', 2, 'idx_q05_p3_comite_pessoa_cob', 'tbl_comite', 'CREATE INDEX idx_q05_p3_comite_pessoa_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('P3', 'Q05', 3, 'idx_q05_p3_rev_atrib_cob', 'tbl_revisao', 'CREATE INDEX idx_q05_p3_rev_atrib_cob ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, cp_id_revisao)'),
    ('P1', 'Q06', 1, 'idx_q06_p1_sub_status', 'tbl_submissao', 'CREATE INDEX idx_q06_p1_sub_status ON tbl_submissao (status_submissao)'),
    ('P2', 'Q06', 1, 'idx_q06_p2_sub_aceita', 'tbl_submissao', 'CREATE INDEX idx_q06_p2_sub_aceita ON tbl_submissao (cp_id_submissao) WHERE status_submissao = ''ACEITA'''),
    ('P3', 'Q06', 1, 'idx_q06_p3_sub_aceita', 'tbl_submissao', 'CREATE INDEX idx_q06_p3_sub_aceita ON tbl_submissao (cp_id_submissao) WHERE status_submissao = ''ACEITA'''),
    ('P3', 'Q06', 2, 'idx_q06_p3_escreve_sub_vinc', 'tbl_escreve', 'CREATE INDEX idx_q06_p3_escreve_sub_vinc ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo)'),
    ('P3', 'Q06', 3, 'idx_q06_p3_vinculo_id_inst', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q06_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('P1', 'Q09', 1, 'idx_q09_p1_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q09_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P1', 'Q09', 2, 'idx_q09_p1_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q09_p1_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P2', 'Q09', 1, 'idx_q09_p2_vinculo_pessoa_per', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q09_p2_vinculo_pessoa_per ON tbl_vinculo_institucional (ce_pessoa, dt_inicio) INCLUDE (ce_instituicao, dt_fim)'),
    ('P2', 'Q09', 2, 'idx_q09_p2_escreve_sub_vinc', 'tbl_escreve', 'CREATE INDEX idx_q09_p2_escreve_sub_vinc ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo)'),
    ('P2', 'Q09', 3, 'idx_q09_p2_comite_pess_cob', 'tbl_comite', 'CREATE INDEX idx_q09_p2_comite_pess_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('P3', 'Q09', 1, 'idx_q09_p3_atrib_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q09_p3_atrib_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (ce_submissao, cp_id_atribuicao)'),
    ('P3', 'Q09', 2, 'idx_q09_p3_comite_id_cob', 'tbl_comite', 'CREATE INDEX idx_q09_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('P3', 'Q09', 3, 'idx_q09_p3_vinculo_id_inst', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q09_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('P1', 'Q11', 1, 'idx_q11_p1_atrib_recusada', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q11_p1_atrib_recusada ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao = ''RECUSADA'''),
    ('P2', 'Q11', 1, 'idx_q11_p2_atrib_status_rev', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q11_p2_atrib_status_rev ON tbl_atribuicao_revisao (status_atribuicao, ce_revisor) INCLUDE (cp_id_atribuicao)'),
    ('P3', 'Q11', 1, 'idx_q11_p3_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q11_p3_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P3', 'Q11', 2, 'idx_q11_p3_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q11_p3_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P1', 'Q17', 1, 'idx_q17_p1_rev_recomendacao', 'tbl_revisao', 'CREATE INDEX idx_q17_p1_rev_recomendacao ON tbl_revisao (recomendacao)'),
    ('P1', 'Q17', 2, 'idx_q17_p1_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q17_p1_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P2', 'Q17', 1, 'idx_q17_p2_rev_aceitar', 'tbl_revisao', 'CREATE INDEX idx_q17_p2_rev_aceitar ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE recomendacao = ''ACEITAR'' AND status_revisao = ''SUBMETIDA'''),
    ('P3', 'Q17', 1, 'idx_q17_p3_sub_trilha_cob', 'tbl_submissao', 'CREATE INDEX idx_q17_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('P3', 'Q17', 2, 'idx_q17_p3_atrib_sub_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q17_p3_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao)'),
    ('P3', 'Q17', 3, 'idx_q17_p3_rev_atrib_recom', 'tbl_revisao', 'CREATE INDEX idx_q17_p3_rev_atrib_recom ON tbl_revisao (ce_atribuicao, recomendacao) INCLUDE (status_revisao, cp_id_revisao)'),
    ('P1', 'Q21', 1, 'idx_q21_p1_atrib_origem', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q21_p1_atrib_origem ON tbl_atribuicao_revisao (tp_origem_atribuicao)'),
    ('P1', 'Q21', 2, 'idx_q21_p1_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q21_p1_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P2', 'Q21', 1, 'idx_q21_p2_atrib_auto', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q21_p2_atrib_auto ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE tp_origem_atribuicao = ''AUTOMATICA'''),
    ('P2', 'Q21', 2, 'idx_q21_p2_sub_trilha_cob', 'tbl_submissao', 'CREATE INDEX idx_q21_p2_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('P3', 'Q21', 1, 'idx_q21_p3_atrib_sub_origem', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q21_p3_atrib_sub_origem ON tbl_atribuicao_revisao (ce_submissao, tp_origem_atribuicao) INCLUDE (cp_id_atribuicao)'),
    ('P3', 'Q21', 2, 'idx_q21_p3_sub_trilha_cob', 'tbl_submissao', 'CREATE INDEX idx_q21_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('P1', 'Q23', 1, 'idx_q23_p1_versao_tipo', 'tbl_versao_submissao', 'CREATE INDEX idx_q23_p1_versao_tipo ON tbl_versao_submissao (tp_versao)'),
    ('P2', 'Q23', 1, 'idx_q23_p2_versao_docadic', 'tbl_versao_submissao', 'CREATE INDEX idx_q23_p2_versao_docadic ON tbl_versao_submissao (ce_submissao) INCLUDE (cp_id_versao) WHERE tp_versao = ''DOCUMENTO_ADICIONAL'''),
    ('P3', 'Q23', 1, 'idx_q23_p3_versao_tipo_sub', 'tbl_versao_submissao', 'CREATE INDEX idx_q23_p3_versao_tipo_sub ON tbl_versao_submissao (tp_versao, ce_submissao) INCLUDE (cp_id_versao)'),
    ('P3', 'Q23', 2, 'idx_q23_p3_sub_id_cob', 'tbl_submissao', 'CREATE INDEX idx_q23_p3_sub_id_cob ON tbl_submissao (cp_id_submissao) INCLUDE (ce_trilha, titulo_submissao)'),
    ('P1', 'Q25', 1, 'idx_q25_p1_rev_nota', 'tbl_revisao', 'CREATE INDEX idx_q25_p1_rev_nota ON tbl_revisao (nota_geral)'),
    ('P2', 'Q25', 1, 'idx_q25_p2_rev_sem_nota', 'tbl_revisao', 'CREATE INDEX idx_q25_p2_rev_sem_nota ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL'),
    ('P3', 'Q25', 1, 'idx_q25_p3_rev_sem_nota', 'tbl_revisao', 'CREATE INDEX idx_q25_p3_rev_sem_nota ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL'),
    ('P3', 'Q25', 2, 'idx_q25_p3_atrib_id_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q25_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao)'),
    ('P3', 'Q25', 3, 'idx_q25_p3_sub_titulo', 'tbl_submissao', 'CREATE INDEX idx_q25_p3_sub_titulo ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao)'),
    ('P1', 'Q27', 1, 'idx_q27_p1_sub_registro', 'tbl_submissao', 'CREATE INDEX idx_q27_p1_sub_registro ON tbl_submissao (dt_registro)'),
    ('P1', 'Q27', 2, 'idx_q27_p1_trilha_edicao', 'tbl_trilha', 'CREATE INDEX idx_q27_p1_trilha_edicao ON tbl_trilha (ce_edicao)'),
    ('P2', 'Q27', 1, 'idx_q27_p2_sub_trilha_reg', 'tbl_submissao', 'CREATE INDEX idx_q27_p2_sub_trilha_reg ON tbl_submissao (ce_trilha, dt_registro) INCLUDE (cp_id_submissao)'),
    ('P2', 'Q27', 2, 'idx_q27_p2_edicao_nr_cob', 'tbl_edicao', 'CREATE INDEX idx_q27_p2_edicao_nr_cob ON tbl_edicao (cp_id_edicao) INCLUDE (nr_edicao)'),
    ('P3', 'Q27', 1, 'idx_q27_p3_sub_registro_brin', 'tbl_submissao', 'CREATE INDEX idx_q27_p3_sub_registro_brin ON tbl_submissao USING brin (dt_registro)'),
    ('P1', 'Q31', 1, 'idx_q31_p1_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q31_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P1', 'Q31', 2, 'idx_q31_p1_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q31_p1_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P2', 'Q31', 1, 'idx_q31_p2_atrib_ativa_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q31_p2_atrib_ativa_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('P3', 'Q31', 1, 'idx_q31_p3_atrib_ativa_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q31_p3_atrib_ativa_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('P3', 'Q31', 2, 'idx_q31_p3_comite_pess_cob', 'tbl_comite', 'CREATE INDEX idx_q31_p3_comite_pess_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('P3', 'Q31', 3, 'idx_q31_p3_pessoa_nome_cob', 'tbl_pessoa', 'CREATE INDEX idx_q31_p3_pessoa_nome_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa)'),
    ('P1', 'Q33', 1, 'idx_q33_p1_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q33_p1_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P2', 'Q33', 1, 'idx_q33_p2_atrib_ativas', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q33_p2_atrib_ativas ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('P2', 'Q33', 2, 'idx_q33_p2_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q33_p2_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P3', 'Q33', 1, 'idx_q33_p3_atrib_sub_status', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q33_p3_atrib_sub_status ON tbl_atribuicao_revisao (ce_submissao, status_atribuicao) INCLUDE (cp_id_atribuicao)'),
    ('P3', 'Q33', 2, 'idx_q33_p3_sub_trilha_cob', 'tbl_submissao', 'CREATE INDEX idx_q33_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao)'),
    ('P1', 'Q35', 1, 'idx_q35_p1_rev_status', 'tbl_revisao', 'CREATE INDEX idx_q35_p1_rev_status ON tbl_revisao (status_revisao)'),
    ('P2', 'Q35', 1, 'idx_q35_p2_rev_submetida', 'tbl_revisao', 'CREATE INDEX idx_q35_p2_rev_submetida ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral, cp_id_revisao) WHERE status_revisao = ''SUBMETIDA'''),
    ('P3', 'Q35', 1, 'idx_q35_p3_rev_atrib_status', 'tbl_revisao', 'CREATE INDEX idx_q35_p3_rev_atrib_status ON tbl_revisao (ce_atribuicao, status_revisao) INCLUDE (nota_geral, cp_id_revisao)'),
    ('P3', 'Q35', 2, 'idx_q35_p3_atrib_id_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q35_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao)'),
    ('P1', 'Q38', 1, 'idx_q38_p1_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q38_p1_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P2', 'Q38', 1, 'idx_q38_p2_sub_trilha', 'tbl_submissao', 'CREATE INDEX idx_q38_p2_sub_trilha ON tbl_submissao (ce_trilha)'),
    ('P2', 'Q38', 2, 'idx_q38_p2_rev_atrib_dt', 'tbl_revisao', 'CREATE INDEX idx_q38_p2_rev_atrib_dt ON tbl_revisao (ce_atribuicao) INCLUDE (dt_submissao, status_revisao, cp_id_revisao)'),
    ('P3', 'Q38', 1, 'idx_q38_p3_sub_trilha_cob', 'tbl_submissao', 'CREATE INDEX idx_q38_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('P3', 'Q38', 2, 'idx_q38_p3_atrib_id_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q38_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao, ce_revisor)'),
    ('P3', 'Q38', 3, 'idx_q38_p3_comite_id_cob', 'tbl_comite', 'CREATE INDEX idx_q38_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('P1', 'Q39', 1, 'idx_q39_p1_versao_sub_tipo', 'tbl_versao_submissao', 'CREATE INDEX idx_q39_p1_versao_sub_tipo ON tbl_versao_submissao (ce_submissao, tp_versao)'),
    ('P2', 'Q39', 1, 'idx_q39_p2_versao_final', 'tbl_versao_submissao', 'CREATE INDEX idx_q39_p2_versao_final ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = ''FINAL'''),
    ('P3', 'Q39', 1, 'idx_q39_p3_versao_final', 'tbl_versao_submissao', 'CREATE INDEX idx_q39_p3_versao_final ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = ''FINAL'''),
    ('P3', 'Q39', 2, 'idx_q39_p3_sub_aceita', 'tbl_submissao', 'CREATE INDEX idx_q39_p3_sub_aceita ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao) WHERE status_submissao = ''ACEITA'''),
    ('P1', 'Q40', 1, 'idx_q40_p1_aborda_topico', 'tbl_aborda', 'CREATE INDEX idx_q40_p1_aborda_topico ON tbl_aborda (ce_topico)'),
    ('P1', 'Q40', 2, 'idx_q40_p1_interesse_topico', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_q40_p1_interesse_topico ON tabela_imp_tem_interesse (ce_topico)'),
    ('P1', 'Q40', 3, 'idx_q40_p1_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q40_p1_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P2', 'Q40', 1, 'idx_q40_p2_aborda_topico', 'tbl_aborda', 'CREATE INDEX idx_q40_p2_aborda_topico ON tbl_aborda (ce_topico)'),
    ('P2', 'Q40', 2, 'idx_q40_p2_interesse_top_pess', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_q40_p2_interesse_top_pess ON tabela_imp_tem_interesse (ce_topico, ce_pessoa)'),
    ('P2', 'Q40', 3, 'idx_q40_p2_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q40_p2_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P3', 'Q40', 1, 'idx_q40_p3_aborda_topico', 'tbl_aborda', 'CREATE INDEX idx_q40_p3_aborda_topico ON tbl_aborda (ce_topico)'),
    ('P3', 'Q40', 2, 'idx_q40_p3_interesse_top_pess', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_q40_p3_interesse_top_pess ON tabela_imp_tem_interesse (ce_topico, ce_pessoa)'),
    ('P3', 'Q40', 3, 'idx_q40_p3_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q40_p3_comite_pessoa ON tbl_comite (ce_pessoa)'),
    ('P3', 'Q40', 4, 'idx_q40_p3_topico_cob', 'tbl_topico', 'CREATE INDEX idx_q40_p3_topico_cob ON tbl_topico (cp_id_topico) INCLUDE (ce_trilha, nm_topico)'),
    ('P1', 'Q46', 1, 'idx_q46_p1_sub_trilha_status', 'tbl_submissao', 'CREATE INDEX idx_q46_p1_sub_trilha_status ON tbl_submissao (ce_trilha, status_submissao)'),
    ('P2', 'Q46', 1, 'idx_q46_p2_sub_rejeitada', 'tbl_submissao', 'CREATE INDEX idx_q46_p2_sub_rejeitada ON tbl_submissao (ce_trilha, cp_id_submissao) WHERE status_submissao = ''REJEITADA'''),
    ('P2', 'Q46', 2, 'idx_q46_p2_sub_aceita', 'tbl_submissao', 'CREATE INDEX idx_q46_p2_sub_aceita ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao, ce_trilha) WHERE status_submissao = ''ACEITA'''),
    ('P3', 'Q46', 1, 'idx_q46_p3_sub_trilha_status', 'tbl_submissao', 'CREATE INDEX idx_q46_p3_sub_trilha_status ON tbl_submissao (ce_trilha, status_submissao)'),
    ('P3', 'Q46', 2, 'idx_q46_p3_rev_atrib_nota', 'tbl_revisao', 'CREATE INDEX idx_q46_p3_rev_atrib_nota ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, nota_geral, cp_id_revisao)'),
    ('P1', 'Q48', 1, 'idx_q48_p1_pessoa_pais_cob', 'tbl_pessoa', 'CREATE INDEX idx_q48_p1_pessoa_pais_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa)'),
    ('P2', 'Q48', 1, 'idx_q48_p2_pessoa_pais_cob', 'tbl_pessoa', 'CREATE INDEX idx_q48_p2_pessoa_pais_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa)'),
    ('P2', 'Q48', 2, 'idx_q48_p2_comite_id_cob', 'tbl_comite', 'CREATE INDEX idx_q48_p2_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('P2', 'Q48', 3, 'idx_q48_p2_vinculo_id_cob', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q48_p2_vinculo_id_cob ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('P3', 'Q48', 1, 'idx_q48_p3_pessoa_pais', 'tbl_pessoa', 'CREATE INDEX idx_q48_p3_pessoa_pais ON tbl_pessoa (pais_pessoa, cp_id_pessoa)'),
    ('P3', 'Q48', 2, 'idx_q48_p3_comite_pessoa', 'tbl_comite', 'CREATE INDEX idx_q48_p3_comite_pessoa ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('P3', 'Q48', 3, 'idx_q48_p3_escreve_pessoa', 'tbl_escreve', 'CREATE INDEX idx_q48_p3_escreve_pessoa ON tbl_escreve (ce_pessoa) INCLUDE (ce_submissao, ce_vinculo)'),
    ('P1', 'Q49', 1, 'idx_q49_p1_escreve_vinculo', 'tbl_escreve', 'CREATE INDEX idx_q49_p1_escreve_vinculo ON tbl_escreve (ce_vinculo)'),
    ('P1', 'Q49', 2, 'idx_q49_p1_vinculo_inst', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q49_p1_vinculo_inst ON tbl_vinculo_institucional (ce_instituicao)'),
    ('P2', 'Q49', 1, 'idx_q49_p2_escreve_vinc_cob', 'tbl_escreve', 'CREATE INDEX idx_q49_p2_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao)'),
    ('P2', 'Q49', 2, 'idx_q49_p2_vinculo_inst_cob', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q49_p2_vinculo_inst_cob ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo)'),
    ('P2', 'Q49', 3, 'idx_q49_p2_sub_status_cob', 'tbl_submissao', 'CREATE INDEX idx_q49_p2_sub_status_cob ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao)'),
    ('P3', 'Q49', 1, 'idx_q49_p3_escreve_vinc_cob', 'tbl_escreve', 'CREATE INDEX idx_q49_p3_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao)'),
    ('P3', 'Q49', 2, 'idx_q49_p3_vinculo_inst_cob', 'tbl_vinculo_institucional', 'CREATE INDEX idx_q49_p3_vinculo_inst_cob ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo)'),
    ('P3', 'Q49', 3, 'idx_q49_p3_sub_status_cob', 'tbl_submissao', 'CREATE INDEX idx_q49_p3_sub_status_cob ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao)'),
    ('P3', 'Q49', 4, 'idx_q49_p3_inst_id_nome', 'tbl_instituicao', 'CREATE INDEX idx_q49_p3_inst_id_nome ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao)'),
    ('P1', 'Q50', 1, 'idx_q50_p1_rev_status', 'tbl_revisao', 'CREATE INDEX idx_q50_p1_rev_status ON tbl_revisao (status_revisao)'),
    ('P1', 'Q50', 2, 'idx_q50_p1_atrib_revisor', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q50_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor)'),
    ('P2', 'Q50', 1, 'idx_q50_p2_rev_sub_nota', 'tbl_revisao', 'CREATE INDEX idx_q50_p2_rev_sub_nota ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = ''SUBMETIDA'' AND nota_geral IS NOT NULL'),
    ('P2', 'Q50', 2, 'idx_q50_p2_atrib_sub_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q50_p2_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor)'),
    ('P3', 'Q50', 1, 'idx_q50_p3_rev_sub_nota', 'tbl_revisao', 'CREATE INDEX idx_q50_p3_rev_sub_nota ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = ''SUBMETIDA'' AND nota_geral IS NOT NULL'),
    ('P3', 'Q50', 2, 'idx_q50_p3_atrib_sub_cob', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_q50_p3_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor)'),
    ('P3', 'Q50', 3, 'idx_q50_p3_comite_id_cob', 'tbl_comite', 'CREATE INDEX idx_q50_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('P3', 'Q50', 4, 'idx_q50_p3_pessoa_nome', 'tbl_pessoa', 'CREATE INDEX idx_q50_p3_pessoa_nome ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa)'),
    ('G1', NULL, 1, 'idx_g1_01_escreve', 'tbl_escreve', 'CREATE INDEX idx_g1_01_escreve ON tbl_escreve (ce_vinculo)'),
    ('G1', NULL, 2, 'idx_g1_02_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g1_02_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor)'),
    ('G1', NULL, 3, 'idx_g1_03_comite', 'tbl_comite', 'CREATE INDEX idx_g1_03_comite ON tbl_comite (ce_pessoa)'),
    ('G1', NULL, 4, 'idx_g1_04_submissao', 'tbl_submissao', 'CREATE INDEX idx_g1_04_submissao ON tbl_submissao (status_submissao)'),
    ('G1', NULL, 5, 'idx_g1_05_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g1_05_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao = ''RECUSADA'''),
    ('G1', NULL, 6, 'idx_g1_06_revisao', 'tbl_revisao', 'CREATE INDEX idx_g1_06_revisao ON tbl_revisao (recomendacao)'),
    ('G1', NULL, 7, 'idx_g1_07_submissao', 'tbl_submissao', 'CREATE INDEX idx_g1_07_submissao ON tbl_submissao (ce_trilha)'),
    ('G1', NULL, 8, 'idx_g1_08_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g1_08_atribuicao_revisao ON tbl_atribuicao_revisao (tp_origem_atribuicao)'),
    ('G1', NULL, 9, 'idx_g1_09_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g1_09_versao_submissao ON tbl_versao_submissao (tp_versao)'),
    ('G1', NULL, 10, 'idx_g1_10_revisao', 'tbl_revisao', 'CREATE INDEX idx_g1_10_revisao ON tbl_revisao (nota_geral)'),
    ('G1', NULL, 11, 'idx_g1_11_submissao', 'tbl_submissao', 'CREATE INDEX idx_g1_11_submissao ON tbl_submissao (dt_registro)'),
    ('G1', NULL, 12, 'idx_g1_12_trilha', 'tbl_trilha', 'CREATE INDEX idx_g1_12_trilha ON tbl_trilha (ce_edicao)'),
    ('G1', NULL, 13, 'idx_g1_13_revisao', 'tbl_revisao', 'CREATE INDEX idx_g1_13_revisao ON tbl_revisao (status_revisao)'),
    ('G1', NULL, 14, 'idx_g1_14_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g1_14_versao_submissao ON tbl_versao_submissao (ce_submissao, tp_versao)'),
    ('G1', NULL, 15, 'idx_g1_15_aborda', 'tbl_aborda', 'CREATE INDEX idx_g1_15_aborda ON tbl_aborda (ce_topico)'),
    ('G1', NULL, 16, 'idx_g1_16_tem_interesse', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_g1_16_tem_interesse ON tabela_imp_tem_interesse (ce_topico)'),
    ('G1', NULL, 17, 'idx_g1_17_submissao', 'tbl_submissao', 'CREATE INDEX idx_g1_17_submissao ON tbl_submissao (ce_trilha, status_submissao)'),
    ('G1', NULL, 18, 'idx_g1_18_pessoa', 'tbl_pessoa', 'CREATE INDEX idx_g1_18_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa)'),
    ('G1', NULL, 19, 'idx_g1_19_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g1_19_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao)'),
    ('G2', NULL, 1, 'idx_g2_01_escreve', 'tbl_escreve', 'CREATE INDEX idx_g2_01_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa)'),
    ('G2', NULL, 2, 'idx_g2_02_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g2_02_vinculo_institucional ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('G2', NULL, 3, 'idx_g2_03_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_03_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor)'),
    ('G2', NULL, 4, 'idx_g2_04_comite', 'tbl_comite', 'CREATE INDEX idx_g2_04_comite ON tbl_comite (ce_pessoa)'),
    ('G2', NULL, 5, 'idx_g2_05_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_05_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE status_revisao = ''SUBMETIDA'''),
    ('G2', NULL, 6, 'idx_g2_06_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_06_submissao ON tbl_submissao (cp_id_submissao) WHERE status_submissao = ''ACEITA'''),
    ('G2', NULL, 7, 'idx_g2_07_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g2_07_vinculo_institucional ON tbl_vinculo_institucional (ce_pessoa, dt_inicio) INCLUDE (ce_instituicao, dt_fim)'),
    ('G2', NULL, 8, 'idx_g2_08_escreve', 'tbl_escreve', 'CREATE INDEX idx_g2_08_escreve ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo)'),
    ('G2', NULL, 9, 'idx_g2_09_comite', 'tbl_comite', 'CREATE INDEX idx_g2_09_comite ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('G2', NULL, 10, 'idx_g2_10_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_10_atribuicao_revisao ON tbl_atribuicao_revisao (status_atribuicao, ce_revisor) INCLUDE (cp_id_atribuicao)'),
    ('G2', NULL, 11, 'idx_g2_11_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_11_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE recomendacao = ''ACEITAR'' AND status_revisao = ''SUBMETIDA'''),
    ('G2', NULL, 12, 'idx_g2_12_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_12_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE tp_origem_atribuicao = ''AUTOMATICA'''),
    ('G2', NULL, 13, 'idx_g2_13_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_13_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('G2', NULL, 14, 'idx_g2_14_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g2_14_versao_submissao ON tbl_versao_submissao (ce_submissao) INCLUDE (cp_id_versao) WHERE tp_versao = ''DOCUMENTO_ADICIONAL'''),
    ('G2', NULL, 15, 'idx_g2_15_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_15_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL'),
    ('G2', NULL, 16, 'idx_g2_16_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_16_submissao ON tbl_submissao (ce_trilha, dt_registro) INCLUDE (cp_id_submissao)'),
    ('G2', NULL, 17, 'idx_g2_17_edicao', 'tbl_edicao', 'CREATE INDEX idx_g2_17_edicao ON tbl_edicao (cp_id_edicao) INCLUDE (nr_edicao)'),
    ('G2', NULL, 18, 'idx_g2_18_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_18_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('G2', NULL, 19, 'idx_g2_19_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_19_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('G2', NULL, 20, 'idx_g2_20_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_20_submissao ON tbl_submissao (ce_trilha)'),
    ('G2', NULL, 21, 'idx_g2_21_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_21_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral, cp_id_revisao) WHERE status_revisao = ''SUBMETIDA'''),
    ('G2', NULL, 22, 'idx_g2_22_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_22_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (dt_submissao, status_revisao, cp_id_revisao)'),
    ('G2', NULL, 23, 'idx_g2_23_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g2_23_versao_submissao ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = ''FINAL'''),
    ('G2', NULL, 24, 'idx_g2_24_aborda', 'tbl_aborda', 'CREATE INDEX idx_g2_24_aborda ON tbl_aborda (ce_topico)'),
    ('G2', NULL, 25, 'idx_g2_25_tem_interesse', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_g2_25_tem_interesse ON tabela_imp_tem_interesse (ce_topico, ce_pessoa)'),
    ('G2', NULL, 26, 'idx_g2_26_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_26_submissao ON tbl_submissao (ce_trilha, cp_id_submissao) WHERE status_submissao = ''REJEITADA'''),
    ('G2', NULL, 27, 'idx_g2_27_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_27_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao, ce_trilha) WHERE status_submissao = ''ACEITA'''),
    ('G2', NULL, 28, 'idx_g2_28_pessoa', 'tbl_pessoa', 'CREATE INDEX idx_g2_28_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa)'),
    ('G2', NULL, 29, 'idx_g2_29_comite', 'tbl_comite', 'CREATE INDEX idx_g2_29_comite ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('G2', NULL, 30, 'idx_g2_30_escreve', 'tbl_escreve', 'CREATE INDEX idx_g2_30_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao)'),
    ('G2', NULL, 31, 'idx_g2_31_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g2_31_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo)'),
    ('G2', NULL, 32, 'idx_g2_32_submissao', 'tbl_submissao', 'CREATE INDEX idx_g2_32_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao)'),
    ('G2', NULL, 33, 'idx_g2_33_revisao', 'tbl_revisao', 'CREATE INDEX idx_g2_33_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = ''SUBMETIDA'' AND nota_geral IS NOT NULL'),
    ('G2', NULL, 34, 'idx_g2_34_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g2_34_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor)'),
    ('G3', NULL, 1, 'idx_g3_01_escreve', 'tbl_escreve', 'CREATE INDEX idx_g3_01_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa)'),
    ('G3', NULL, 2, 'idx_g3_02_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g3_02_vinculo_institucional ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao)'),
    ('G3', NULL, 3, 'idx_g3_03_instituicao', 'tbl_instituicao', 'CREATE INDEX idx_g3_03_instituicao ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao)'),
    ('G3', NULL, 4, 'idx_g3_04_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_04_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao)'),
    ('G3', NULL, 5, 'idx_g3_05_comite', 'tbl_comite', 'CREATE INDEX idx_g3_05_comite ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite)'),
    ('G3', NULL, 6, 'idx_g3_06_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_06_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, cp_id_revisao)'),
    ('G3', NULL, 7, 'idx_g3_07_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_07_submissao ON tbl_submissao (cp_id_submissao) WHERE status_submissao = ''ACEITA'''),
    ('G3', NULL, 8, 'idx_g3_08_escreve', 'tbl_escreve', 'CREATE INDEX idx_g3_08_escreve ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo)'),
    ('G3', NULL, 9, 'idx_g3_09_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_09_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (ce_submissao, cp_id_atribuicao)'),
    ('G3', NULL, 10, 'idx_g3_10_comite', 'tbl_comite', 'CREATE INDEX idx_g3_10_comite ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa)'),
    ('G3', NULL, 11, 'idx_g3_11_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_11_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor)'),
    ('G3', NULL, 12, 'idx_g3_12_comite', 'tbl_comite', 'CREATE INDEX idx_g3_12_comite ON tbl_comite (ce_pessoa)'),
    ('G3', NULL, 13, 'idx_g3_13_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_13_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao)'),
    ('G3', NULL, 14, 'idx_g3_14_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_14_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao)'),
    ('G3', NULL, 15, 'idx_g3_15_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_15_revisao ON tbl_revisao (ce_atribuicao, recomendacao) INCLUDE (status_revisao, cp_id_revisao)'),
    ('G3', NULL, 16, 'idx_g3_16_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_16_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao, tp_origem_atribuicao) INCLUDE (cp_id_atribuicao)'),
    ('G3', NULL, 17, 'idx_g3_17_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g3_17_versao_submissao ON tbl_versao_submissao (tp_versao, ce_submissao) INCLUDE (cp_id_versao)'),
    ('G3', NULL, 18, 'idx_g3_18_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_18_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (ce_trilha, titulo_submissao)'),
    ('G3', NULL, 19, 'idx_g3_19_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_19_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL'),
    ('G3', NULL, 20, 'idx_g3_20_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_20_atribuicao_revisao ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao)'),
    ('G3', NULL, 21, 'idx_g3_21_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_21_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao)'),
    ('G3', NULL, 22, 'idx_g3_22_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_22_submissao ON tbl_submissao USING brin (dt_registro)'),
    ('G3', NULL, 23, 'idx_g3_23_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_23_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN (''PENDENTE'', ''ACEITA'')'),
    ('G3', NULL, 24, 'idx_g3_24_pessoa', 'tbl_pessoa', 'CREATE INDEX idx_g3_24_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa)'),
    ('G3', NULL, 25, 'idx_g3_25_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_25_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao, status_atribuicao) INCLUDE (cp_id_atribuicao)'),
    ('G3', NULL, 26, 'idx_g3_26_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_26_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao)'),
    ('G3', NULL, 27, 'idx_g3_27_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_27_revisao ON tbl_revisao (ce_atribuicao, status_revisao) INCLUDE (nota_geral, cp_id_revisao)'),
    ('G3', NULL, 28, 'idx_g3_28_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_28_atribuicao_revisao ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao, ce_revisor)'),
    ('G3', NULL, 29, 'idx_g3_29_versao_submissao', 'tbl_versao_submissao', 'CREATE INDEX idx_g3_29_versao_submissao ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = ''FINAL'''),
    ('G3', NULL, 30, 'idx_g3_30_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_30_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao) WHERE status_submissao = ''ACEITA'''),
    ('G3', NULL, 31, 'idx_g3_31_aborda', 'tbl_aborda', 'CREATE INDEX idx_g3_31_aborda ON tbl_aborda (ce_topico)'),
    ('G3', NULL, 32, 'idx_g3_32_tem_interesse', 'tabela_imp_tem_interesse', 'CREATE INDEX idx_g3_32_tem_interesse ON tabela_imp_tem_interesse (ce_topico, ce_pessoa)'),
    ('G3', NULL, 33, 'idx_g3_33_topico', 'tbl_topico', 'CREATE INDEX idx_g3_33_topico ON tbl_topico (cp_id_topico) INCLUDE (ce_trilha, nm_topico)'),
    ('G3', NULL, 34, 'idx_g3_34_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_34_submissao ON tbl_submissao (ce_trilha, status_submissao)'),
    ('G3', NULL, 35, 'idx_g3_35_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_35_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, nota_geral, cp_id_revisao)'),
    ('G3', NULL, 36, 'idx_g3_36_pessoa', 'tbl_pessoa', 'CREATE INDEX idx_g3_36_pessoa ON tbl_pessoa (pais_pessoa, cp_id_pessoa)'),
    ('G3', NULL, 37, 'idx_g3_37_escreve', 'tbl_escreve', 'CREATE INDEX idx_g3_37_escreve ON tbl_escreve (ce_pessoa) INCLUDE (ce_submissao, ce_vinculo)'),
    ('G3', NULL, 38, 'idx_g3_38_escreve', 'tbl_escreve', 'CREATE INDEX idx_g3_38_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao)'),
    ('G3', NULL, 39, 'idx_g3_39_vinculo_institucional', 'tbl_vinculo_institucional', 'CREATE INDEX idx_g3_39_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo)'),
    ('G3', NULL, 40, 'idx_g3_40_submissao', 'tbl_submissao', 'CREATE INDEX idx_g3_40_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao)'),
    ('G3', NULL, 41, 'idx_g3_41_revisao', 'tbl_revisao', 'CREATE INDEX idx_g3_41_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = ''SUBMETIDA'' AND nota_geral IS NOT NULL'),
    ('G3', NULL, 42, 'idx_g3_42_atribuicao_revisao', 'tbl_atribuicao_revisao', 'CREATE INDEX idx_g3_42_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor)');

-- Conferência
SELECT (SELECT count(*) FROM bench.consulta) AS consultas,
       (SELECT count(*) FROM bench.indice_plano WHERE plano IN ('P1','P2','P3')) AS indices_planos_por_consulta,
       (SELECT count(*) FROM bench.indice_plano WHERE plano LIKE 'G%') AS indices_planos_globais,
       (SELECT count(*) FROM bench.indices_experimentais()) AS indices_experimentais_existentes;
