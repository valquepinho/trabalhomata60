-- ==============================================================================
-- ScienceReview – Testes semânticos das consultas revisadas após a auditoria (Q09, Q30, Q34, Q40,
-- Q41, Q48, Q50). Para cada caso, o cenário é montado num sub-bloco que é SEMPRE desfeito (o banco
-- não é alterado) e uma métrica é calculada com a versão anterior da consulta (tag git
-- pre-revisao-auditoria) e com a versão atual (consultas_50.sql). Esperado: ok = true em todas.
-- Executar após 02_povoamento.sql e ANTES de 02b_vacuum_analyze.sql (ou depois dos experimentos): as
-- operações desfeitas deixam versões mortas de linhas que o VACUUM limpa. pgAdmin: arquivo inteiro.
-- ==============================================================================

DROP TABLE IF EXISTS pg_temp.resultado_testes_semanticos;
CREATE TEMPORARY TABLE resultado_testes_semanticos (teste TEXT, consulta TEXT, cenario TEXT,
    versao_anterior BIGINT, versao_atual BIGINT, relacao_esperada TEXT, ok BOOLEAN);

CREATE OR REPLACE FUNCTION pg_temp.comparar(p_setup TEXT, p_antiga TEXT, p_nova TEXT,
                                            OUT antiga BIGINT, OUT nova BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        IF p_setup <> '' THEN EXECUTE p_setup; END IF;
        EXECUTE p_antiga INTO antiga;
        EXECUTE p_nova INTO nova;
        RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = '__desfazer__';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> '__desfazer__' THEN RAISE; END IF;
    END;
END;
$$;

INSERT INTO resultado_testes_semanticos (teste, consulta, cenario, versao_anterior, versao_atual, relacao_esperada)
SELECT t.teste, t.consulta, t.cenario, r.antiga, r.nova, t.rel
FROM (VALUES
  ('S00', 'Q09', 'dados reais (sem alteração)', $s$$s$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
FROM tbl_atribuicao_revisao atr
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_vinculo_institucional vi_rev ON vi_rev.ce_pessoa = com.ce_pessoa AND vi_rev.dt_fim IS NULL
INNER JOIN tbl_escreve esc ON esc.ce_submissao = atr.ce_submissao
INNER JOIN tbl_vinculo_institucional vi_aut ON vi_aut.cp_id_vinculo = esc.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = vi_rev.ce_instituicao
WHERE vi_rev.ce_instituicao = vi_aut.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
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
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, '='),
  ('S01', 'Q09', 'vínculo do revisor (pessoa 98) começa 10 dias APÓS a atribuição 1', $s$UPDATE tbl_vinculo_institucional SET dt_inicio = DATE '2025-04-24' WHERE cp_id_vinculo = 98$s$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
FROM tbl_atribuicao_revisao atr
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_vinculo_institucional vi_rev ON vi_rev.ce_pessoa = com.ce_pessoa AND vi_rev.dt_fim IS NULL
INNER JOIN tbl_escreve esc ON esc.ce_submissao = atr.ce_submissao
INNER JOIN tbl_vinculo_institucional vi_aut ON vi_aut.cp_id_vinculo = esc.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = vi_rev.ce_instituicao
WHERE vi_rev.ce_instituicao = vi_aut.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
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
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, '>'),
  ('S02', 'Q09', 'vínculo do revisor (pessoa 98) termina 5 dias APÓS a atribuição 1 (vigente na data)', $s$UPDATE tbl_vinculo_institucional SET dt_fim = DATE '2025-04-19' WHERE cp_id_vinculo = 98$s$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
FROM tbl_atribuicao_revisao atr
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_vinculo_institucional vi_rev ON vi_rev.ce_pessoa = com.ce_pessoa AND vi_rev.dt_fim IS NULL
INNER JOIN tbl_escreve esc ON esc.ce_submissao = atr.ce_submissao
INNER JOIN tbl_vinculo_institucional vi_aut ON vi_aut.cp_id_vinculo = esc.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = vi_rev.ce_instituicao
WHERE vi_rev.ce_instituicao = vi_aut.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, $q$SELECT COALESCE(SUM(potenciais_conflitos), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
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
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, '<'),
  ('S03', 'Q30', 'dados reais (sem alteração)', $s$$s$, $q$SELECT COALESCE(SUM(pareceres), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(r.cp_id_revisao) AS pareceres,
       COUNT(DISTINCT c.ce_pessoa) AS revisores
FROM tbl_revisao r
INNER JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
INNER JOIN tbl_vinculo_institucional v ON v.ce_pessoa = c.ce_pessoa AND v.dt_fim IS NULL
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
WHERE r.status_revisao = 'SUBMETIDA'
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, $q$SELECT COALESCE(SUM(pareceres), 0) FROM (SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(r.cp_id_revisao) AS pareceres,
       COUNT(DISTINCT c.ce_pessoa) AS revisores
FROM tbl_revisao r
INNER JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
INNER JOIN tbl_vinculo_institucional v
        ON v.ce_pessoa = c.ce_pessoa
       AND v.dt_inicio <= CAST(r.dt_submissao AS DATE)
       AND (v.dt_fim IS NULL OR v.dt_fim >= CAST(r.dt_submissao AS DATE))
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
WHERE r.status_revisao = 'SUBMETIDA'
GROUP BY i.cp_id_instituicao, i.nm_instituicao) t $q$, '='),
  ('S04', 'Q34', 'dados reais (sem alteração)', $s$$s$, $q$SELECT count(*) FROM (WITH deficit AS (
    SELECT s.cp_id_submissao, s.ce_trilha,
           t.nr_revisores_desejado - COUNT(a.cp_id_atribuicao) AS faltam
    FROM tbl_submissao s
    INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
    LEFT JOIN tbl_atribuicao_revisao a
           ON a.ce_submissao = s.cp_id_submissao AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    WHERE s.status_submissao = 'EM_REVISAO'
    GROUP BY s.cp_id_submissao, s.ce_trilha, t.nr_revisores_desejado
    HAVING COUNT(a.cp_id_atribuicao) < t.nr_revisores_desejado
)
SELECT d.cp_id_submissao, d.faltam, COUNT(DISTINCT c.cp_id_comite) AS candidatos_elegiveis
FROM deficit d
INNER JOIN tbl_aborda ab ON ab.ce_submissao = d.cp_id_submissao
LEFT JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
LEFT JOIN tbl_comite c
       ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = d.ce_trilha AND c.situacao = 'ATIVO'
      AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a2
                      WHERE a2.ce_submissao = d.cp_id_submissao AND a2.ce_revisor = c.cp_id_comite)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e
                      WHERE e.ce_submissao = d.cp_id_submissao AND e.ce_pessoa = c.ce_pessoa)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e2
                      INNER JOIN tbl_vinculo_institucional va ON va.cp_id_vinculo = e2.ce_vinculo
                      INNER JOIN tbl_vinculo_institucional vr ON vr.ce_pessoa = c.ce_pessoa AND vr.dt_fim IS NULL
                      WHERE e2.ce_submissao = d.cp_id_submissao AND va.ce_instituicao = vr.ce_instituicao)
GROUP BY d.cp_id_submissao, d.faltam
ORDER BY candidatos_elegiveis, d.cp_id_submissao) t $q$, $q$SELECT count(*) FROM (WITH deficit AS (
    SELECT s.cp_id_submissao, s.ce_trilha,
           t.nr_revisores_desejado - COUNT(a.cp_id_atribuicao) AS faltam
    FROM tbl_submissao s
    INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
    LEFT JOIN tbl_atribuicao_revisao a
           ON a.ce_submissao = s.cp_id_submissao AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    WHERE s.status_submissao = 'EM_REVISAO'
    GROUP BY s.cp_id_submissao, s.ce_trilha, t.nr_revisores_desejado
    HAVING COUNT(a.cp_id_atribuicao) < t.nr_revisores_desejado
)
SELECT d.cp_id_submissao, d.faltam, COUNT(DISTINCT c.cp_id_comite) AS candidatos_elegiveis
FROM deficit d
LEFT JOIN tbl_aborda ab ON ab.ce_submissao = d.cp_id_submissao
LEFT JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
LEFT JOIN tbl_comite c
       ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = d.ce_trilha AND c.situacao = 'ATIVO'
      AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a2
                      WHERE a2.ce_submissao = d.cp_id_submissao AND a2.ce_revisor = c.cp_id_comite)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e
                      WHERE e.ce_submissao = d.cp_id_submissao AND e.ce_pessoa = c.ce_pessoa)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e2
                      INNER JOIN tbl_vinculo_institucional va ON va.cp_id_vinculo = e2.ce_vinculo
                      INNER JOIN tbl_vinculo_institucional vr ON vr.ce_pessoa = c.ce_pessoa AND vr.dt_fim IS NULL
                      WHERE e2.ce_submissao = d.cp_id_submissao AND va.ce_instituicao = vr.ce_instituicao)
GROUP BY d.cp_id_submissao, d.faltam
ORDER BY candidatos_elegiveis, d.cp_id_submissao) t $q$, '='),
  ('S05', 'Q34', 'submissão 5 (em déficit) fica sem tópico cadastrado', $s$DELETE FROM tbl_aborda WHERE ce_submissao = 5$s$, $q$SELECT count(*) FROM (WITH deficit AS (
    SELECT s.cp_id_submissao, s.ce_trilha,
           t.nr_revisores_desejado - COUNT(a.cp_id_atribuicao) AS faltam
    FROM tbl_submissao s
    INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
    LEFT JOIN tbl_atribuicao_revisao a
           ON a.ce_submissao = s.cp_id_submissao AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    WHERE s.status_submissao = 'EM_REVISAO'
    GROUP BY s.cp_id_submissao, s.ce_trilha, t.nr_revisores_desejado
    HAVING COUNT(a.cp_id_atribuicao) < t.nr_revisores_desejado
)
SELECT d.cp_id_submissao, d.faltam, COUNT(DISTINCT c.cp_id_comite) AS candidatos_elegiveis
FROM deficit d
INNER JOIN tbl_aborda ab ON ab.ce_submissao = d.cp_id_submissao
LEFT JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
LEFT JOIN tbl_comite c
       ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = d.ce_trilha AND c.situacao = 'ATIVO'
      AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a2
                      WHERE a2.ce_submissao = d.cp_id_submissao AND a2.ce_revisor = c.cp_id_comite)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e
                      WHERE e.ce_submissao = d.cp_id_submissao AND e.ce_pessoa = c.ce_pessoa)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e2
                      INNER JOIN tbl_vinculo_institucional va ON va.cp_id_vinculo = e2.ce_vinculo
                      INNER JOIN tbl_vinculo_institucional vr ON vr.ce_pessoa = c.ce_pessoa AND vr.dt_fim IS NULL
                      WHERE e2.ce_submissao = d.cp_id_submissao AND va.ce_instituicao = vr.ce_instituicao)
GROUP BY d.cp_id_submissao, d.faltam
ORDER BY candidatos_elegiveis, d.cp_id_submissao) t WHERE t.cp_id_submissao = 5$q$, $q$SELECT count(*) FROM (WITH deficit AS (
    SELECT s.cp_id_submissao, s.ce_trilha,
           t.nr_revisores_desejado - COUNT(a.cp_id_atribuicao) AS faltam
    FROM tbl_submissao s
    INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
    LEFT JOIN tbl_atribuicao_revisao a
           ON a.ce_submissao = s.cp_id_submissao AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    WHERE s.status_submissao = 'EM_REVISAO'
    GROUP BY s.cp_id_submissao, s.ce_trilha, t.nr_revisores_desejado
    HAVING COUNT(a.cp_id_atribuicao) < t.nr_revisores_desejado
)
SELECT d.cp_id_submissao, d.faltam, COUNT(DISTINCT c.cp_id_comite) AS candidatos_elegiveis
FROM deficit d
LEFT JOIN tbl_aborda ab ON ab.ce_submissao = d.cp_id_submissao
LEFT JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
LEFT JOIN tbl_comite c
       ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = d.ce_trilha AND c.situacao = 'ATIVO'
      AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a2
                      WHERE a2.ce_submissao = d.cp_id_submissao AND a2.ce_revisor = c.cp_id_comite)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e
                      WHERE e.ce_submissao = d.cp_id_submissao AND e.ce_pessoa = c.ce_pessoa)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e2
                      INNER JOIN tbl_vinculo_institucional va ON va.cp_id_vinculo = e2.ce_vinculo
                      INNER JOIN tbl_vinculo_institucional vr ON vr.ce_pessoa = c.ce_pessoa AND vr.dt_fim IS NULL
                      WHERE e2.ce_submissao = d.cp_id_submissao AND va.ce_instituicao = vr.ce_instituicao)
GROUP BY d.cp_id_submissao, d.faltam
ORDER BY candidatos_elegiveis, d.cp_id_submissao) t WHERE t.cp_id_submissao = 5$q$, '<'),
  ('S06', 'Q40', 'dados reais (sem alteração)', $s$$s$, $q$SELECT SUM(oferta) FROM (SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha) t $q$, $q$SELECT SUM(oferta) FROM (SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c
                ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha AND c.situacao = 'ATIVO'
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha) t $q$, '='),
  ('S07', 'Q40', 'todos os interessados no tópico 539 passam a INATIVO no comitê da trilha', $s$UPDATE tbl_comite c SET situacao = 'INATIVO' FROM tabela_imp_tem_interesse ti, tbl_topico tp WHERE ti.ce_topico = 539 AND tp.cp_id_topico = 539 AND c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = tp.ce_trilha$s$, $q$SELECT SUM(oferta) FROM (SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha) t WHERE t.cp_id_topico = 539$q$, $q$SELECT SUM(oferta) FROM (SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c
                ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha AND c.situacao = 'ATIVO'
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha) t WHERE t.cp_id_topico = 539$q$, '>'),
  ('S08', 'Q41', 'mesmo cenário de S07 (tópico 539 sem interessado ativo)', $s$UPDATE tbl_comite c SET situacao = 'INATIVO' FROM tabela_imp_tem_interesse ti, tbl_topico tp WHERE ti.ce_topico = 539 AND tp.cp_id_topico = 539 AND c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = tp.ce_trilha$s$, $q$SELECT count(*) FROM (SELECT t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico, COUNT(ab.ce_submissao) AS submissoes
FROM tbl_topico tp
INNER JOIN tbl_trilha t ON t.cp_id_trilha = tp.ce_trilha
INNER JOIN tbl_aborda ab ON ab.ce_topico = tp.cp_id_topico
WHERE NOT EXISTS (
    SELECT 1
    FROM tabela_imp_tem_interesse ti
    INNER JOIN tbl_comite c ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = tp.ce_trilha
    WHERE ti.ce_topico = tp.cp_id_topico
)
GROUP BY t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico
ORDER BY submissoes DESC, tp.cp_id_topico) t WHERE t.cp_id_topico = 539$q$, $q$SELECT count(*) FROM (SELECT t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico, COUNT(ab.ce_submissao) AS submissoes
FROM tbl_topico tp
INNER JOIN tbl_trilha t ON t.cp_id_trilha = tp.ce_trilha
INNER JOIN tbl_aborda ab ON ab.ce_topico = tp.cp_id_topico
WHERE NOT EXISTS (
    SELECT 1
    FROM tabela_imp_tem_interesse ti
    INNER JOIN tbl_comite c
            ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = tp.ce_trilha AND c.situacao = 'ATIVO'
    WHERE ti.ce_topico = tp.cp_id_topico
)
GROUP BY t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico
ORDER BY submissoes DESC, tp.cp_id_topico) t WHERE t.cp_id_topico = 539$q$, '<'),
  ('S09', 'Q48', 'dados reais (atribuições recusadas/removidas deixam de contar)', $s$$s$, $q$SELECT count(*) FROM (SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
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
            ON p_revisor.cp_id_pessoa = vi_revisor.ce_pessoa AND vi_revisor.dt_fim IS NULL
    WHERE a.ce_submissao = s.cp_id_submissao
      AND p_autor.pais_pessoa = p_revisor.pais_pessoa
      AND p_autor.cp_id_pessoa <> p_revisor.cp_id_pessoa
      AND vi_autor.ce_instituicao <> vi_revisor.ce_instituicao
)
GROUP BY s.cp_id_submissao, s.titulo_submissao) t $q$, $q$SELECT count(*) FROM (SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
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
GROUP BY s.cp_id_submissao, s.titulo_submissao) t $q$, '>='),
  ('S10', 'Q48', 'a única atribuição qualificante da submissão 195 passa a RECUSADA', $s$UPDATE tbl_atribuicao_revisao SET status_atribuicao = 'RECUSADA' WHERE cp_id_atribuicao = 195$s$, $q$SELECT count(*) FROM (SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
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
            ON p_revisor.cp_id_pessoa = vi_revisor.ce_pessoa AND vi_revisor.dt_fim IS NULL
    WHERE a.ce_submissao = s.cp_id_submissao
      AND p_autor.pais_pessoa = p_revisor.pais_pessoa
      AND p_autor.cp_id_pessoa <> p_revisor.cp_id_pessoa
      AND vi_autor.ce_instituicao <> vi_revisor.ce_instituicao
)
GROUP BY s.cp_id_submissao, s.titulo_submissao) t WHERE t.cp_id_submissao = 195$q$, $q$SELECT count(*) FROM (SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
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
GROUP BY s.cp_id_submissao, s.titulo_submissao) t WHERE t.cp_id_submissao = 195$q$, '>'),
  ('S11', 'Q50', 'dados reais (sem alteração)', $s$$s$, $q$SELECT count(*) FROM (WITH media_sub AS (
    SELECT a.ce_submissao, AVG(r.nota_geral) AS media, COUNT(*) AS pareceres
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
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
GROUP BY p.cp_id_pessoa, p.nm_pessoa) t $q$, $q$SELECT count(*) FROM (WITH media_sub AS (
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
GROUP BY p.cp_id_pessoa, p.nm_pessoa) t $q$, '='),
  ('S12', 'Q50', 'parecer da submissão 2001 passa a SUBMETIDA sem nota (permitido pelo esquema)', $s$UPDATE tbl_revisao SET status_revisao = 'SUBMETIDA', dt_submissao = dt_inicio + INTERVAL '1' DAY, nota_geral = NULL, recomendacao = NULL WHERE cp_id_revisao = 2001$s$, $q$WITH media_sub AS (
    SELECT a.ce_submissao, AVG(r.nota_geral) AS media, COUNT(*) AS pareceres
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
    GROUP BY a.ce_submissao
), ranking AS (
    SELECT ce_submissao, RANK() OVER (ORDER BY media DESC, pareceres DESC) AS rk
    FROM media_sub
)
SELECT count(*) FROM ranking WHERE rk <= 10 AND ce_submissao = 2001$q$, $q$WITH media_sub AS (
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
SELECT count(*) FROM ranking WHERE rk <= 10 AND ce_submissao = 2001$q$, '>')
) AS t(teste, consulta, cenario, setup, antiga, nova, rel)
CROSS JOIN LATERAL pg_temp.comparar(t.setup, t.antiga, t.nova) r;

UPDATE resultado_testes_semanticos SET ok = CASE relacao_esperada
    WHEN '='  THEN versao_anterior = versao_atual WHEN '>'  THEN versao_anterior > versao_atual
    WHEN '<'  THEN versao_anterior < versao_atual WHEN '>=' THEN versao_anterior >= versao_atual END;

SELECT teste, consulta, cenario, versao_anterior, versao_atual, relacao_esperada, ok
FROM resultado_testes_semanticos ORDER BY teste;
