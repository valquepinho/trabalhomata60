-- ==============================================================================
-- ScienceReview – Carga sintética v3: 5.000 registros em CADA uma das 17 tabelas
-- (85.000 linhas). Esquema alvo: 01_schema.sql. SQL nativo do PostgreSQL
-- (generate_series, make_date, md5, lpad: extensões do PostgreSQL, não SQL ANSI).
--
-- Base: popular_banco_5000_corrigido_v2.sql do grupo (mesmo esqueleto: 250
-- instituições ativas, 97 trilhas ativas, 3 blocos de atribuição gerando 1 a 3
-- revisões por submissão, mesmas regras de origem/status das atribuições).
-- Correções da v3 (a v2 violava regras do domínio – ver PROGRESSO.md §1.3):
--   * revisor sempre do comitê da trilha da submissão e nunca autor dela (RN1, RN3);
--   * tópico abordado e interesse do revisor na trilha correspondente (RN2);
--   * prazos da trilha derivados da data da edição; registro, versões, atribuições
--     e revisões em ordem cronológica coerente;
--   * status coerentes: revisão SUBMETIDA só em atribuição ACEITA; PENDENTE ->
--     EM_ANDAMENTO (registro criado na atribuição); RECUSADA/REMOVIDA -> CANCELADA
--     sem nota; submissão ACEITA/REJEITADA só com >= 1 revisão submetida;
--     submissões sem atribuição ficam REGISTRADA/SUBMETIDA/RETIRADA;
--   * versão 1 sempre INICIAL; FINAL/REVISADA/DOCUMENTO_ADICIONAL como versões seguintes;
--   * recomendação coerente com a nota (>=8 ACEITAR, 5–7 COM RESSALVAS, <=4 REJEITAR);
--   * afiliações históricas (500 pessoas com vínculo encerrado) e 100 homônimos,
--     para que consultas precisem tratar histórico e agrupar por identificador.
-- Execução: banco vazio criado com 01_schema.sql. O script TRUNCA as 17 tabelas.
-- Em seguida execute 02b_vacuum_analyze.sql (estatísticas e mapa de visibilidade).
-- ==============================================================================

BEGIN;

TRUNCATE TABLE
    tbl_revisao, tbl_atribuicao_revisao, tabela_imp_tem_interesse, tbl_aborda,
    tbl_topico, tbl_escreve, tbl_versao_submissao, tbl_submissao, tbl_artigo,
    tbl_comite, tbl_trilha, tabela_imp_se_inscreve, tbl_edicao, tbl_evento,
    tbl_vinculo_institucional, tbl_instituicao, tbl_pessoa
RESTART IDENTITY CASCADE;

-- 1. Pessoas (5.000). Pessoas 4901–5000 são homônimas de 1–100.
INSERT INTO tbl_pessoa (cp_id_pessoa, nm_pessoa, email_principal, cd_orcid, pais_pessoa)
SELECT g,
       'Pessoa ' || lpad((CASE WHEN g > 4900 THEN g - 4900 ELSE g END)::text, 5, '0'),
       'pessoa' || g || '@exemplo.org',
       CASE WHEN g % 3 = 0
            THEN '0000-0002-' || lpad((g % 10000)::text, 4, '0') || '-' || lpad(((g * 7) % 10000)::text, 4, '0')
       END,
       -- país por pares de posições no comitê (j = (g-1)/97): membros j e j+1 (j par) da
       -- mesma trilha compartilham o país, gerando pares autor/revisor do mesmo país
       (ARRAY['BR', 'PT', 'US', 'AR', 'ES', 'DE', 'CL', 'FR'])[(((g - 1) / 97) / 2) % 8 + 1]
FROM generate_series(1, 5000) AS g;

-- 2. Instituições (5.000)
INSERT INTO tbl_instituicao (cp_id_instituicao, nm_instituicao, sg_instituicao, pais_instituicao,
                             cidade_instituicao, uf_instituicao)
SELECT g, 'Instituicao ' || lpad(g::text, 5, '0'), 'INST' || g,
       CASE g % 5 WHEN 0 THEN 'BR' WHEN 1 THEN 'PT' WHEN 2 THEN 'US' WHEN 3 THEN 'ES' ELSE 'DE' END,
       'Cidade ' || g,
       CASE WHEN g % 5 = 0 THEN CASE WHEN g % 2 = 0 THEN 'BA' ELSE 'SP' END END
FROM generate_series(1, 5000) AS g;

-- 3. Vínculos (5.000): 1–4500 = vínculo atual da pessoa g; 4501–5000 = vínculo
--    encerrado (histórico) das pessoas 1–500 em outra instituição. Pessoas
--    4501–5000 não têm vínculo. A instituição atual é ((p-1) % 250) + 1, exceto
--    para 5% dos membros (posição j % 20 = 1 no comitê), que compartilham a
--    instituição do membro anterior da mesma trilha (gera conflitos de interesse).
INSERT INTO tbl_vinculo_institucional (cp_id_vinculo, ce_pessoa, ce_instituicao, dt_inicio, dt_fim)
SELECT g, g,
       CASE WHEN ((g - 1) / 97) % 20 = 1 THEN ((g - 98) % 250) + 1 ELSE ((g - 1) % 250) + 1 END,
       DATE '2018-01-01' + (g % 730),
       NULL
FROM generate_series(1, 4500) AS g
UNION ALL
SELECT g, g - 4500,
       ((g - 4500 - 1 + 125) % 250) + 1,
       DATE '2010-01-01' + (g % 365),
       DATE '2017-12-31'
FROM generate_series(4501, 5000) AS g
ORDER BY 1;

-- 4. Eventos (5.000)
INSERT INTO tbl_evento (cp_id_evento, sg_evento, nm_evento, ds_evento)
SELECT g, 'EV' || lpad(g::text, 5, '0'), 'Evento Cientifico ' || g,
       'Evento cientifico sintetico para avaliacao de desempenho do SGBD.'
FROM generate_series(1, 5000) AS g;

-- 5. Edições (5.000; 500 eventos x 10 anos 2016–2025, uma edição por evento/ano).
--    As 25 edições 4701–4725 (jul–ago/2025) recebem as 97 trilhas ativas.
INSERT INTO tbl_edicao (cp_id_edicao, ce_evento, nr_edicao, dt_inicio, dt_fim)
SELECT g, ((g - 1) % 500) + 1, ((g - 1) / 500) + 1,
       make_date(2016 + (g - 1) / 500, 1, 1) + ((g - 1) % 300),
       make_date(2016 + (g - 1) / 500, 1, 1) + ((g - 1) % 300) + 3
FROM generate_series(1, 5000) AS g;

-- 6. Trilhas (5.000). 1–97 ativas, distribuídas nas edições 4701–4725 (3 a 4 por
--    edição); 98–5000 históricas, uma por edição (exceto 4701–4725). Os nomes se
--    repetem entre edições (unicidade é por edição). Prazos relativos à edição.
INSERT INTO tbl_trilha (cp_id_trilha, ce_edicao, nm_trilha, ds_trilha, tp_anonimato,
                        nr_revisores_desejado, dt_fim_registro, dt_fim_submissoes,
                        dt_fim_revisoes, dt_fim_replica, dt_fim_decisao, dt_fim_versao_final)
SELECT t.g, t.ed,
       (ARRAY['Bancos de Dados', 'Engenharia de Software', 'Inteligencia Artificial',
              'Redes de Computadores', 'Computacao Grafica', 'Sistemas Distribuidos',
              'Seguranca da Informacao', 'Interacao Humano-Computador', 'Teoria da Computacao',
              'Computacao em Nuvem', 'Informatica na Educacao', 'Visao Computacional'])[((t.g - 1) % 12) + 1],
       'Trilha tematica ' || t.g,
       CASE t.g % 3 WHEN 0 THEN 'DUPLO_ANONIMO' WHEN 1 THEN 'SIMPLES_ANONIMO' ELSE 'NAO_ANONIMO' END,
       CASE t.g % 3 WHEN 0 THEN 3 WHEN 1 THEN 2 ELSE 4 END,
       e.dt_inicio - 110, e.dt_inicio - 100, e.dt_inicio - 60,
       e.dt_inicio - 50,  e.dt_inicio - 40,  e.dt_inicio - 25
FROM (SELECT g,
             CASE WHEN g <= 97 THEN 4700 + ((g - 1) % 25) + 1
                  WHEN g - 97 <= 4700 THEN g - 97
                  ELSE g - 97 + 25 END AS ed
      FROM generate_series(1, 5000) AS g) t
JOIN tbl_edicao e ON e.cp_id_edicao = t.ed
ORDER BY t.g;

-- 7. Comitês (5.000): pessoa g é membro do comitê da trilha ((g-1) % 97) + 1;
--    os 97 primeiros coordenam a trilha. Membro j da trilha T tem id T + 97*j.
INSERT INTO tbl_comite (cp_id_comite, ce_trilha, ce_pessoa, dt_inicio, dt_fim, funcao, situacao)
SELECT g, ((g - 1) % 97) + 1, g, DATE '2025-01-01', NULL,
       CASE WHEN g <= 97 THEN 'COORDENADOR_TRILHA' ELSE 'MEMBRO' END, 'ATIVO'
FROM generate_series(1, 5000) AS g;

-- 8. Inscrições (5.000): cada pessoa g inscrita na edição da trilha em que submete.
INSERT INTO tabela_imp_se_inscreve (ce_edicao, ce_pessoa)
SELECT t.ce_edicao, g
FROM generate_series(1, 5000) AS g
JOIN tbl_trilha t ON t.cp_id_trilha = ((g - 1) % 97) + 1
ORDER BY g;

-- 9. Artigos (5.000)
INSERT INTO tbl_artigo (cp_id_artigo, titulo_artigo, idioma_artigo, dt_criacao)
SELECT g, 'Titulo do artigo ' || g, CASE WHEN g % 2 = 0 THEN 'pt' ELSE 'en' END,
       TIMESTAMP '2025-01-01 08:00:00' + g * INTERVAL '1 minute'
FROM generate_series(1, 5000) AS g;

-- ---------------------------------------------------------------------------
-- Tabela auxiliar temporária com o desenho das 5.000 atribuições (3 blocos da v2).
-- Bloco 1 (g 1–2500): submissão g; bloco 2 (g 2501–4500): submissão g-2500;
-- bloco 3 (g 4501–5000): submissão g-4500 -> 1 a 3 revisões por submissão.
-- Status/origem: fórmulas da v2 (status com deslocamento k entre blocos).
-- ---------------------------------------------------------------------------
CREATE TEMPORARY TABLE tmp_atr ON COMMIT DROP AS
SELECT g, sub, bloco,
       CASE WHEN k % 20 = 0 THEN 'RECUSADA'
            WHEN k % 10 = 1 THEN 'PENDENTE'
            WHEN k % 25 = 0 THEN 'REMOVIDA'
            ELSE 'ACEITA' END AS st_atr,
       CASE WHEN g % 10 = 0 THEN 'AUTOMATICA' WHEN g % 3 = 0 THEN 'IMPORTADA' ELSE 'MANUAL' END AS origem
FROM (SELECT g,
             CASE WHEN g <= 2500 THEN g WHEN g <= 4500 THEN g - 2500 ELSE g - 4500 END AS sub,
             CASE WHEN g <= 2500 THEN 1 WHEN g <= 4500 THEN 2 ELSE 3 END AS bloco,
             -- k desloca o status entre blocos (na v2 as 3 atribuições de uma submissão
             -- tinham sempre o mesmo status, pois 2500 e 4500 são múltiplos de 20 e 25)
             g + 7 * (CASE WHEN g <= 2500 THEN 0 WHEN g <= 4500 THEN 1 ELSE 2 END) AS k
      FROM generate_series(1, 5000) AS g) x;

-- Status das submissões: 1–2500 passaram por revisão (fórmula da v2; 'SUBMETIDA'
-- vira 'EM_REVISAO'; decisão só se houver ao menos uma revisão submetida).
-- 2501–5000 sem revisores: ímpares REGISTRADA (sem arquivo), múltiplos de 25 pares
-- RETIRADA, demais SUBMETIDA.
CREATE TEMPORARY TABLE tmp_sub ON COMMIT DROP AS
SELECT g,
       ((g - 1) % 97) + 1 AS trilha,
       CASE
         WHEN g > 2500 THEN
              CASE WHEN g % 2 = 1 THEN 'REGISTRADA' WHEN g % 50 = 0 THEN 'RETIRADA' ELSE 'SUBMETIDA' END
         WHEN NOT EXISTS (SELECT 1 FROM tmp_atr a WHERE a.sub = gs.g AND a.st_atr = 'ACEITA') THEN 'EM_REVISAO'
         WHEN ((g - 1) % 250) < 50 THEN CASE WHEN g % 2 = 0 THEN 'ACEITA' ELSE 'EM_REVISAO' END
         ELSE CASE g % 5 WHEN 0 THEN 'REJEITADA' WHEN 1 THEN 'ACEITA' WHEN 2 THEN 'EM_REVISAO'
                         WHEN 3 THEN 'EM_REVISAO' ELSE 'ACEITA' END
       END AS status
FROM generate_series(1, 5000) AS gs(g);

-- 10. Submissões (5.000) nas 97 trilhas ativas; 10% no dia do prazo final.
INSERT INTO tbl_submissao (cp_id_submissao, ce_artigo, ce_trilha, titulo_submissao, resumo_submissao,
                           idioma_submissao, dt_registro, status_submissao)
SELECT s.g, s.g, s.trilha,
       'Submissao do artigo ' || s.g,
       'Resumo cientifico da submissao ' || s.g || '.',
       CASE WHEN s.g % 2 = 0 THEN 'pt' ELSE 'en' END,
       CASE WHEN s.g % 10 = 0
            THEN t.dt_fim_submissoes + TIME '08:00' + (s.g % 600) * INTERVAL '1 minute'
            ELSE t.dt_fim_submissoes - (1 + s.g % 30) + TIME '08:00' + (s.g % 600) * INTERVAL '1 minute'
       END,
       s.status
FROM tmp_sub s
JOIN tbl_trilha t ON t.cp_id_trilha = s.trilha
ORDER BY s.g;

-- 11. Versões (5.000). Versão 1 INICIAL para toda submissão não REGISTRADA (3.750;
--     ids 1–3750, logo a versão inicial da submissão s <= 2500 tem id s);
--     250 DOCUMENTO_ADICIONAL (5%); FINAL (camera-ready) para ACEITA com g % 7 <> 0;
--     o restante (até 5.000) com REVISADA para submissões EM_REVISAO.
CREATE TEMPORARY TABLE tmp_ver ON COMMIT DROP AS
WITH base AS (
    SELECT s.g AS sub, 'INICIAL' AS tipo, 1 AS prio, s.g AS ordem
    FROM tmp_sub s WHERE s.status <> 'REGISTRADA'
), doc AS (
    SELECT s.g AS sub, 'DOCUMENTO_ADICIONAL' AS tipo, 4 AS prio, s.g AS ordem
    FROM tmp_sub s WHERE s.status <> 'REGISTRADA' AND s.g % 14 = 0
    ORDER BY s.g LIMIT 250
), fin AS (
    SELECT s.g AS sub, 'FINAL' AS tipo, 3 AS prio, s.g AS ordem
    FROM tmp_sub s WHERE s.status = 'ACEITA' AND s.g % 7 <> 0
), rev AS (
    SELECT s.g AS sub, 'REVISADA' AS tipo, 2 AS prio, s.g AS ordem
    FROM tmp_sub s WHERE s.status = 'EM_REVISAO'
    ORDER BY s.g
    LIMIT (5000 - (SELECT count(*) FROM base) - (SELECT count(*) FROM doc) - (SELECT count(*) FROM fin))
), todas AS (
    SELECT * FROM base UNION ALL SELECT * FROM doc UNION ALL SELECT * FROM fin UNION ALL SELECT * FROM rev
)
SELECT row_number() OVER (ORDER BY CASE WHEN tipo = 'INICIAL' THEN 0 ELSE 1 END, sub, prio) AS id,
       sub, tipo,
       row_number() OVER (PARTITION BY sub ORDER BY prio) AS nr
FROM todas;

INSERT INTO tbl_versao_submissao (cp_id_versao, ce_submissao, nr_versao, tp_versao, dt_envio,
                                  ce_responsavel_envio, nm_arquivo, ds_localizacao_arquivo, hash_arquivo)
SELECT v.id, v.sub, v.nr, v.tipo,
       CASE v.tipo
         WHEN 'INICIAL'  THEN s.dt_registro + (1 + v.sub % 5) * INTERVAL '1 hour'
         WHEN 'REVISADA' THEN t.dt_fim_revisoes + 2 + TIME '10:00'
         WHEN 'FINAL'    THEN t.dt_fim_decisao + 1 + (v.sub % 10) + TIME '14:00'
         ELSE                 s.dt_registro + INTERVAL '1 day'
       END,
       v.sub,
       'artigo_' || v.sub || '_v' || v.nr || '.pdf',
       '/documentos/' || v.sub || '/artigo_' || v.sub || '_v' || v.nr || '.pdf',
       md5('arquivo-' || v.sub || '-' || v.nr)
FROM tmp_ver v
JOIN tbl_submissao s ON s.cp_id_submissao = v.sub
JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
ORDER BY v.id;

-- 12. Autoria (5.000): autor da submissão g é a pessoa g, com o vínculo atual
--     declarado (pessoas 4501–5000 não têm vínculo -> ce_vinculo nulo).
INSERT INTO tbl_escreve (ce_submissao, ce_pessoa, nr_ordem_autor, in_responsavel,
                         ce_vinculo, ce_adicionado_por, dt_inclusao)
SELECT s.cp_id_submissao, s.cp_id_submissao, 1, TRUE,
       CASE WHEN s.cp_id_submissao <= 4500 THEN s.cp_id_submissao END,
       s.cp_id_submissao, s.dt_registro
FROM tbl_submissao s
ORDER BY s.cp_id_submissao;

-- 13. Tópicos (5.000) nas 97 trilhas ativas: tópico k da trilha T tem id T + 97*k.
INSERT INTO tbl_topico (cp_id_topico, ce_trilha, nm_topico, ds_topico)
SELECT g, ((g - 1) % 97) + 1, 'Topico ' || g, 'Descricao do topico ' || g
FROM generate_series(1, 5000) AS g;

-- 14. Submissão x tópico (5.000): demanda concentrada nos tópicos k = 0..5 da
--     própria trilha da submissão (582 tópicos com demanda).
INSERT INTO tbl_aborda (ce_submissao, ce_topico)
SELECT g, (((g - 1) % 97) + 1) + 97 * (((g - 1) / 97) % 6)
FROM generate_series(1, 5000) AS g;

-- 15. Interesses (5.000): membro g declara interesse em um tópico k = 2..9 da
--     trilha de seu comitê (tópicos k = 0,1 têm demanda sem oferta).
INSERT INTO tabela_imp_tem_interesse (ce_pessoa, ce_topico, nivel_expertise)
SELECT g, (((g - 1) % 97) + 1) + 97 * (2 + ((g - 1) / 97) % 8), ((g - 1) % 5) + 1
FROM generate_series(1, 5000) AS g;

-- 16. Atribuições (5.000). Revisor = membro do comitê da trilha da submissão:
--     bloco 1 -> membro seguinte ao autor (j+1); bloco 2 -> j+2; bloco 3 ->
--     membro de maior id da trilha que não seja o autor nem os revisores dos
--     blocos 1–2 (concentra carga em poucos revisores = sobrecarga).
CREATE TEMPORARY TABLE tmp_rev ON COMMIT DROP AS
WITH m AS (
    SELECT a.g, a.sub, a.bloco, s.trilha,
           (a.sub - 1) / 97 AS j_autor,
           (5000 - s.trilha) / 97 + 1 AS n_membros
    FROM tmp_atr a JOIN tmp_sub s ON s.g = a.sub
)
SELECT m.g,
       CASE WHEN m.bloco = 1 THEN m.trilha + 97 * ((m.j_autor + 1) % m.n_membros)
            WHEN m.bloco = 2 THEN m.trilha + 97 * ((m.j_autor + 2) % m.n_membros)
            ELSE (SELECT max(c.cp_id_comite) FROM tbl_comite c
                  WHERE c.ce_trilha = m.trilha
                    AND c.cp_id_comite NOT IN (m.sub,
                                               m.trilha + 97 * ((m.j_autor + 1) % m.n_membros),
                                               m.trilha + 97 * ((m.j_autor + 2) % m.n_membros)))
       END AS revisor
FROM m;

INSERT INTO tbl_atribuicao_revisao (cp_id_atribuicao, ce_submissao, ce_revisor, ce_versao, nr_rodada,
                                    dt_atribuicao, tp_origem_atribuicao, status_atribuicao, dt_resposta)
SELECT a.g, a.sub, r.revisor, a.sub, 1,
       x.dt_atr, a.origem, a.st_atr,
       CASE WHEN a.st_atr = 'PENDENTE' THEN NULL ELSE x.dt_atr + (1 + a.g % 3) * INTERVAL '1 day' END
FROM tmp_atr a
JOIN tmp_rev r ON r.g = a.g
JOIN tbl_submissao s ON s.cp_id_submissao = a.sub
JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
CROSS JOIN LATERAL (SELECT t.dt_fim_submissoes + 2 + (a.g % 7) + TIME '09:00'
                           + (a.g % 600) * INTERVAL '1 minute' AS dt_atr) x
ORDER BY a.g;

-- 17. Revisões (5.000), uma por atribuição. ~7% das submetidas entregues após o
--     dia do prazo de revisões (g % 12 = 0). Notas: bloco 1 em 1–6, bloco 2 em
--     6–10, bloco 3 em 1–10 (gera divergências >= 3 pontos).
INSERT INTO tbl_revisao (cp_id_revisao, ce_atribuicao, dt_inicio, dt_submissao, status_revisao,
                         nota_geral, recomendacao, comentario_autores, comentario_confidencial)
SELECT b.g, b.g, b.dt_ini,
       CASE WHEN b.st_rev <> 'SUBMETIDA' THEN NULL
            WHEN b.g % 12 = 0 THEN b.prazo + 1 + (b.g % 5) + TIME '10:00' + (b.g % 300) * INTERVAL '1 minute'
            ELSE b.dt_ini + (3 + b.g % 20) * INTERVAL '1 day'
       END,
       b.st_rev, b.nota,
       CASE WHEN b.nota >= 8 THEN 'ACEITAR' WHEN b.nota >= 5 THEN 'ACEITAR_COM_RESSALVAS'
            WHEN b.nota IS NOT NULL THEN 'REJEITAR' END,
       CASE WHEN b.st_rev = 'SUBMETIDA' THEN 'Comentario de avaliacao ' || b.g END,
       CASE WHEN b.st_rev = 'SUBMETIDA' THEN 'Comentario confidencial ' || b.g END
FROM (
    SELECT a.g, t.dt_fim_revisoes AS prazo,
           COALESCE(ar.dt_resposta, ar.dt_atribuicao) AS dt_ini,
           CASE a.st_atr WHEN 'ACEITA' THEN 'SUBMETIDA' WHEN 'PENDENTE' THEN 'EM_ANDAMENTO'
                         ELSE 'CANCELADA' END AS st_rev,
           CASE WHEN a.st_atr <> 'ACEITA' THEN NULL
                WHEN a.bloco = 1 THEN ((a.g - 1) % 6) + 1
                WHEN a.bloco = 2 THEN ((a.g - 1) % 5) + 6
                ELSE ((a.g - 1) % 10) + 1 END AS nota
    FROM tmp_atr a
    JOIN tbl_atribuicao_revisao ar ON ar.cp_id_atribuicao = a.g
    JOIN tbl_submissao s ON s.cp_id_submissao = a.sub
    JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
) b
ORDER BY b.g;

-- Sincroniza as sequências IDENTITY com os ids explícitos.
SELECT count(setval(pg_get_serial_sequence(tab, col), 5000)) AS sequencias_ajustadas
FROM (VALUES ('tbl_pessoa', 'cp_id_pessoa'), ('tbl_instituicao', 'cp_id_instituicao'),
             ('tbl_vinculo_institucional', 'cp_id_vinculo'), ('tbl_evento', 'cp_id_evento'),
             ('tbl_edicao', 'cp_id_edicao'), ('tbl_trilha', 'cp_id_trilha'),
             ('tbl_comite', 'cp_id_comite'), ('tbl_artigo', 'cp_id_artigo'),
             ('tbl_submissao', 'cp_id_submissao'), ('tbl_versao_submissao', 'cp_id_versao'),
             ('tbl_topico', 'cp_id_topico'), ('tbl_atribuicao_revisao', 'cp_id_atribuicao'),
             ('tbl_revisao', 'cp_id_revisao')) AS s(tab, col);

COMMIT;

-- Conferência de volumetria (esperado: 5.000 em cada tabela; total 85.000)
SELECT 'tbl_pessoa' AS tabela, COUNT(*) AS quantidade FROM tbl_pessoa
UNION ALL SELECT 'tbl_instituicao', COUNT(*) FROM tbl_instituicao
UNION ALL SELECT 'tbl_vinculo_institucional', COUNT(*) FROM tbl_vinculo_institucional
UNION ALL SELECT 'tbl_evento', COUNT(*) FROM tbl_evento
UNION ALL SELECT 'tbl_edicao', COUNT(*) FROM tbl_edicao
UNION ALL SELECT 'tabela_imp_se_inscreve', COUNT(*) FROM tabela_imp_se_inscreve
UNION ALL SELECT 'tbl_trilha', COUNT(*) FROM tbl_trilha
UNION ALL SELECT 'tbl_comite', COUNT(*) FROM tbl_comite
UNION ALL SELECT 'tbl_artigo', COUNT(*) FROM tbl_artigo
UNION ALL SELECT 'tbl_submissao', COUNT(*) FROM tbl_submissao
UNION ALL SELECT 'tbl_versao_submissao', COUNT(*) FROM tbl_versao_submissao
UNION ALL SELECT 'tbl_escreve', COUNT(*) FROM tbl_escreve
UNION ALL SELECT 'tbl_topico', COUNT(*) FROM tbl_topico
UNION ALL SELECT 'tbl_aborda', COUNT(*) FROM tbl_aborda
UNION ALL SELECT 'tabela_imp_tem_interesse', COUNT(*) FROM tabela_imp_tem_interesse
UNION ALL SELECT 'tbl_atribuicao_revisao', COUNT(*) FROM tbl_atribuicao_revisao
UNION ALL SELECT 'tbl_revisao', COUNT(*) FROM tbl_revisao
ORDER BY tabela;

-- Próximo passo obrigatório: banco/02b_vacuum_analyze.sql (VACUUM não pode ser executado
-- dentro de um script com vários comandos no pgAdmin, por isso está em arquivo separado).
