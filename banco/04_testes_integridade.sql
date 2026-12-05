-- ==============================================================================
-- ScienceReview – Testes das restrições de integridade (executar após 02_povoamento.sql e ANTES de
-- 02b_vacuum_analyze.sql, ou depois dos experimentos: as operações desfeitas deixam versões mortas de linhas
-- que alteram o mapa de visibilidade até o próximo VACUUM).
-- Cada teste tenta uma operação dentro de um sub-bloco que é sempre desfeito: o banco NÃO
-- é alterado. O resultado aparece na tabela temporária exibida ao final (pgAdmin: aba Data Output).
-- Esperado: todas as linhas com ok = true.
-- ==============================================================================

DROP TABLE IF EXISTS pg_temp.resultado_testes_integridade;
CREATE TEMPORARY TABLE resultado_testes_integridade (
    teste TEXT, regra TEXT, esperado TEXT, obtido TEXT, ok BOOLEAN, detalhe TEXT);

-- Executa um comando num sub-bloco que é sempre desfeito; devolve 'aceita' ou 'rejeitada'.
CREATE OR REPLACE FUNCTION pg_temp.tentar(p_sql TEXT, OUT obtido TEXT, OUT detalhe TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = '__desfazer__';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM = '__desfazer__' THEN obtido := 'aceita'; detalhe := 'operação aceita (e desfeita)';
            ELSE obtido := 'rejeitada'; detalhe := SQLERRM; END IF;
        WHEN check_violation OR foreign_key_violation OR unique_violation OR not_null_violation THEN
            obtido := 'rejeitada'; detalhe := SQLERRM;
    END;
END;
$$;

INSERT INTO resultado_testes_integridade (teste, regra, esperado, obtido, detalhe)
SELECT t.teste, t.regra, t.esperado, r.obtido, r.detalhe
FROM (VALUES
    ('T01', 'RN1 (gatilho)', 'rejeitada',
     'INSERT INTO tbl_atribuicao_revisao (ce_submissao, ce_revisor, ce_versao, nr_rodada, dt_atribuicao, tp_origem_atribuicao, status_atribuicao) '
     'VALUES (1, 2, 1, 2, TIMESTAMP ''2025-06-01 10:00'', ''MANUAL'', ''PENDENTE'')'),            -- revisor da trilha 2, submissão da trilha 1
    ('T02', 'RN1 (gatilho, UPDATE)', 'rejeitada',
     'UPDATE tbl_atribuicao_revisao SET ce_revisor = 2 WHERE cp_id_atribuicao = 1'),
    ('T03', 'RN1 (atribuição válida)', 'aceita',
     'INSERT INTO tbl_atribuicao_revisao (ce_submissao, ce_revisor, ce_versao, nr_rodada, dt_atribuicao, tp_origem_atribuicao, status_atribuicao) '
     'VALUES (1, 292, 1, 2, TIMESTAMP ''2025-06-01 10:00'', ''MANUAL'', ''PENDENTE'')'),          -- 292 = membro da trilha 1
    ('T04', 'RN2 (gatilho)', 'rejeitada',
     'INSERT INTO tbl_aborda (ce_submissao, ce_topico) VALUES (1, 2)'),                       -- tópico da trilha 2
    ('T05', 'RN2 (tópico válido)', 'aceita',
     'INSERT INTO tbl_aborda (ce_submissao, ce_topico) VALUES (1, 98)'),                      -- tópico 98 = trilha 1
    ('T06', 'RN1/RN2 (troca de trilha da submissão)', 'rejeitada',
     'UPDATE tbl_submissao SET ce_trilha = 2 WHERE cp_id_submissao = 1'),
    ('T07', 'RN1 (troca de trilha do revisor)', 'rejeitada',
     'UPDATE tbl_comite SET ce_trilha = 3 WHERE cp_id_comite = (SELECT ce_revisor FROM tbl_atribuicao_revisao WHERE cp_id_atribuicao = 1)'),
    ('T08', 'RN2 (troca de trilha do tópico)', 'rejeitada',
     'UPDATE tbl_topico SET ce_trilha = 2 WHERE cp_id_topico = 1'),
    ('T09', '[N2] FK composta vínculo x autor', 'rejeitada',
     'INSERT INTO tbl_escreve VALUES (1, 2, 2, FALSE, 3, 1, TIMESTAMP ''2025-06-01 10:00'')'),  -- vínculo 3 pertence à pessoa 3
    ('T10', '[N3] um único autor responsável', 'rejeitada',
     'INSERT INTO tbl_escreve VALUES (1, 2, 2, TRUE, NULL, 1, TIMESTAMP ''2025-06-01 10:00'')'),
    ('T11', '[N1] uma edição por evento e ano', 'rejeitada',
     'INSERT INTO tbl_edicao (ce_evento, nr_edicao, dt_inicio, dt_fim) VALUES (1, 99, DATE ''2016-01-11'', DATE ''2016-01-12'')'),
    ('T12', '[M3] prazos em ordem cronológica', 'rejeitada',
     'UPDATE tbl_trilha SET dt_fim_revisoes = dt_fim_submissoes - 1 WHERE cp_id_trilha = 1'),
    ('T13', 'nota fora do domínio 1..10', 'rejeitada',
     'UPDATE tbl_revisao SET nota_geral = 11 WHERE cp_id_revisao = 2'),
    ('T14', 'RN3 (regra de aplicação: aceita, detectada pela validação)', 'aceita',
     'INSERT INTO tbl_atribuicao_revisao (ce_submissao, ce_revisor, ce_versao, nr_rodada, dt_atribuicao, tp_origem_atribuicao, status_atribuicao) '
     'VALUES (1, 1, 1, 2, TIMESTAMP ''2025-06-01 10:00'', ''MANUAL'', ''PENDENTE'')')            -- comitê 1 = pessoa 1, autora da submissão 1
) AS t(teste, regra, esperado, sql)
CROSS JOIN LATERAL pg_temp.tentar(t.sql) r;

UPDATE resultado_testes_integridade SET ok = (esperado = obtido);

SELECT teste, regra, esperado, obtido, ok, detalhe FROM resultado_testes_integridade ORDER BY teste;
