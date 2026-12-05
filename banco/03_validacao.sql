-- ==============================================================================
-- ScienceReview – Validação do banco populado (executar após 02_povoamento.sql).
-- Parte A: cada linha conta violações de uma regra; o esperado é 0 em todas.
-- Parte B: volumetria, estrutura e seletividade dos dados sintéticos.
-- Somente leitura.
-- ==============================================================================

-- Parte A – regras do domínio não cobertas (ou cobertas) por restrições declarativas
SELECT regra, violacoes FROM (
          SELECT 1 AS ord, 'RN1 revisor fora do comite da trilha da submissao' AS regra, count(*) AS violacoes
          FROM tbl_atribuicao_revisao a JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
          JOIN tbl_submissao s ON s.cp_id_submissao = a.ce_submissao WHERE c.ce_trilha <> s.ce_trilha
UNION ALL SELECT 2, 'RN2 topico abordado de outra trilha', count(*)
          FROM tbl_aborda ab JOIN tbl_topico t ON t.cp_id_topico = ab.ce_topico
          JOIN tbl_submissao s ON s.cp_id_submissao = ab.ce_submissao WHERE t.ce_trilha <> s.ce_trilha
UNION ALL SELECT 3, 'RN3 revisor autor da propria submissao', count(*)
          FROM tbl_atribuicao_revisao a JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
          JOIN tbl_escreve e ON e.ce_submissao = a.ce_submissao AND e.ce_pessoa = c.ce_pessoa
UNION ALL SELECT 4, 'interesse fora do comite da trilha do topico', count(*)
          FROM tabela_imp_tem_interesse i JOIN tbl_topico t ON t.cp_id_topico = i.ce_topico
          WHERE NOT EXISTS (SELECT 1 FROM tbl_comite c WHERE c.ce_pessoa = i.ce_pessoa AND c.ce_trilha = t.ce_trilha)
UNION ALL SELECT 5, 'revisao SUBMETIDA de atribuicao nao ACEITA', count(*)
          FROM tbl_revisao r JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
          WHERE r.status_revisao = 'SUBMETIDA' AND a.status_atribuicao <> 'ACEITA'
UNION ALL SELECT 6, 'revisao nao SUBMETIDA com nota ou recomendacao', count(*)
          FROM tbl_revisao WHERE status_revisao <> 'SUBMETIDA' AND (nota_geral IS NOT NULL OR recomendacao IS NOT NULL)
UNION ALL SELECT 7, 'revisao SUBMETIDA sem nota', count(*)
          FROM tbl_revisao WHERE status_revisao = 'SUBMETIDA' AND nota_geral IS NULL
UNION ALL SELECT 8, 'submissao ACEITA/REJEITADA sem revisao SUBMETIDA', count(*)
          FROM tbl_submissao s WHERE s.status_submissao IN ('ACEITA', 'REJEITADA') AND NOT EXISTS (
               SELECT 1 FROM tbl_atribuicao_revisao a JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
               WHERE a.ce_submissao = s.cp_id_submissao AND r.status_revisao = 'SUBMETIDA')
UNION ALL SELECT 9, 'submissao REGISTRADA/SUBMETIDA/RETIRADA com atribuicao', count(DISTINCT s.cp_id_submissao)
          FROM tbl_submissao s JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
          WHERE s.status_submissao IN ('REGISTRADA', 'SUBMETIDA', 'RETIRADA')
UNION ALL SELECT 10, 'submissao (exceto REGISTRADA) sem versao INICIAL nr 1', count(*)
          FROM tbl_submissao s WHERE s.status_submissao <> 'REGISTRADA' AND NOT EXISTS (
               SELECT 1 FROM tbl_versao_submissao v WHERE v.ce_submissao = s.cp_id_submissao
               AND v.nr_versao = 1 AND v.tp_versao = 'INICIAL')
UNION ALL SELECT 11, 'versao FINAL de submissao nao ACEITA', count(*)
          FROM tbl_versao_submissao v JOIN tbl_submissao s ON s.cp_id_submissao = v.ce_submissao
          WHERE v.tp_versao = 'FINAL' AND s.status_submissao <> 'ACEITA'
UNION ALL SELECT 12, 'submissao sem autor responsavel', count(*)
          FROM tbl_submissao s WHERE NOT EXISTS (SELECT 1 FROM tbl_escreve e
               WHERE e.ce_submissao = s.cp_id_submissao AND e.in_responsavel)
UNION ALL SELECT 13, 'responsavel pelo envio da versao nao e autor', count(*)
          FROM tbl_versao_submissao v WHERE NOT EXISTS (SELECT 1 FROM tbl_escreve e
               WHERE e.ce_submissao = v.ce_submissao AND e.ce_pessoa = v.ce_responsavel_envio)
UNION ALL SELECT 14, 'autor nao inscrito na edicao da submissao', count(*)
          FROM tbl_escreve e JOIN tbl_submissao s ON s.cp_id_submissao = e.ce_submissao
          JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
          WHERE NOT EXISTS (SELECT 1 FROM tabela_imp_se_inscreve i WHERE i.ce_pessoa = e.ce_pessoa AND i.ce_edicao = t.ce_edicao)
UNION ALL SELECT 15, 'vinculo declarado na autoria nao vigente na inclusao', count(*)
          FROM tbl_escreve e JOIN tbl_vinculo_institucional v ON v.cp_id_vinculo = e.ce_vinculo
          WHERE e.dt_inclusao::date < v.dt_inicio OR (v.dt_fim IS NOT NULL AND e.dt_inclusao::date > v.dt_fim)
UNION ALL SELECT 16, 'T: prazos da trilha posteriores ao inicio da edicao', count(*)
          FROM tbl_trilha t JOIN tbl_edicao e ON e.cp_id_edicao = t.ce_edicao WHERE t.dt_fim_versao_final > e.dt_inicio
UNION ALL SELECT 17, 'T: artigo criado apos o registro da submissao', count(*)
          FROM tbl_artigo ar JOIN tbl_submissao s ON s.ce_artigo = ar.cp_id_artigo WHERE ar.dt_criacao > s.dt_registro
UNION ALL SELECT 18, 'T: submissao registrada apos o dia do prazo', count(*)
          FROM tbl_submissao s JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
          WHERE s.dt_registro >= t.dt_fim_submissoes + 1
UNION ALL SELECT 19, 'T: versao enviada antes do registro da submissao', count(*)
          FROM tbl_versao_submissao v JOIN tbl_submissao s ON s.cp_id_submissao = v.ce_submissao
          WHERE v.dt_envio < s.dt_registro
UNION ALL SELECT 20, 'T: versao INICIAL enviada apos o dia do prazo', count(*)
          FROM tbl_versao_submissao v JOIN tbl_submissao s ON s.cp_id_submissao = v.ce_submissao
          JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
          WHERE v.tp_versao = 'INICIAL' AND v.dt_envio >= t.dt_fim_submissoes + 1
UNION ALL SELECT 21, 'T: atribuicao antes do envio da versao atribuida', count(*)
          FROM tbl_atribuicao_revisao a JOIN tbl_versao_submissao v ON v.cp_id_versao = a.ce_versao
          WHERE a.dt_atribuicao < v.dt_envio
UNION ALL SELECT 22, 'T: revisao iniciada antes da atribuicao', count(*)
          FROM tbl_revisao r JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
          WHERE r.dt_inicio < a.dt_atribuicao
UNION ALL SELECT 23, 'T: versao FINAL fora da janela decisao..versao final', count(*)
          FROM tbl_versao_submissao v JOIN tbl_submissao s ON s.cp_id_submissao = v.ce_submissao
          JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
          WHERE v.tp_versao = 'FINAL' AND (v.dt_envio < t.dt_fim_decisao OR v.dt_envio >= t.dt_fim_versao_final + 1)
UNION ALL SELECT 24, 'recomendacao incoerente com a nota', count(*)
          FROM tbl_revisao WHERE (recomendacao = 'ACEITAR' AND nota_geral < 8)
                              OR (recomendacao = 'REJEITAR' AND nota_geral > 4)
UNION ALL SELECT 25, 'versoes de uma submissao com numeracao nao sequencial', count(*)
          FROM (SELECT ce_submissao, max(nr_versao) mx, count(*) n FROM tbl_versao_submissao GROUP BY 1) x WHERE mx <> n
) v
ORDER BY ord;

-- Parte B.1 – volumetria
SELECT count(*) AS tabelas,
       sum((xpath('/row/n/text()', query_to_xml('SELECT count(*) AS n FROM ' || table_name, false, true, '')))[1]::text::int) AS linhas
FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';

-- Parte B.2 – grafo de chaves estrangeiras (deve ser acíclico: nenhuma tabela alcança a si mesma)
WITH RECURSIVE fk AS (
    SELECT conrelid::regclass::text AS origem, confrelid::regclass::text AS destino
    FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace
), caminho(inicio, atual, trilha) AS (
    SELECT origem, destino, ARRAY[origem, destino] FROM fk
    UNION ALL
    SELECT c.inicio, f.destino, c.trilha || f.destino
    FROM caminho c JOIN fk f ON f.origem = c.atual
    WHERE NOT f.destino = ANY (c.trilha[2:])
)
SELECT count(*) AS ciclos_fk FROM caminho WHERE atual = inicio;

-- Parte B.3 – distribuições usadas pelas consultas (seletividade)
SELECT 'status_submissao' AS atributo, status_submissao AS valor, count(*) AS n,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS pct FROM tbl_submissao GROUP BY 2
UNION ALL SELECT 'status_atribuicao', status_atribuicao, count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_atribuicao_revisao GROUP BY 2
UNION ALL SELECT 'tp_origem_atribuicao', tp_origem_atribuicao, count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_atribuicao_revisao GROUP BY 2
UNION ALL SELECT 'status_revisao', status_revisao, count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_revisao GROUP BY 2
UNION ALL SELECT 'recomendacao', COALESCE(recomendacao, '(nula)'), count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_revisao GROUP BY 2
UNION ALL SELECT 'tp_versao', tp_versao, count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_versao_submissao GROUP BY 2
UNION ALL SELECT 'revisoes por submissao', n::text, count(*), round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM (SELECT s.cp_id_submissao, count(a.cp_id_atribuicao) n FROM tbl_submissao s
                LEFT JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao GROUP BY 1) x GROUP BY 2
UNION ALL SELECT 'submissao no dia do prazo', (s.dt_registro >= t.dt_fim_submissoes)::text, count(*),
          round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_submissao s JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha GROUP BY 2
UNION ALL SELECT 'revisao submetida apos o dia do prazo', (r.dt_submissao >= t.dt_fim_revisoes + 1)::text, count(*),
          round(100.0 * count(*) / sum(count(*)) OVER (), 1)
          FROM tbl_revisao r JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
          JOIN tbl_submissao s ON s.cp_id_submissao = a.ce_submissao JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
          WHERE r.status_revisao = 'SUBMETIDA' GROUP BY 2
UNION ALL SELECT 'vinculo', CASE WHEN dt_fim IS NULL THEN 'atual' ELSE 'encerrado' END, count(*),
          round(100.0 * count(*) / sum(count(*)) OVER (), 1) FROM tbl_vinculo_institucional GROUP BY 2
ORDER BY 1, 2;

-- Parte B.4 – cardinalidades relevantes
SELECT (SELECT count(DISTINCT ce_trilha) FROM tbl_submissao)                AS trilhas_com_submissao,
       (SELECT count(DISTINCT ce_instituicao) FROM tbl_vinculo_institucional) AS instituicoes_com_vinculo,
       (SELECT count(DISTINCT ce_topico) FROM tbl_aborda)                    AS topicos_com_demanda,
       (SELECT count(DISTINCT ce_topico) FROM tabela_imp_tem_interesse)      AS topicos_com_oferta,
       (SELECT count(DISTINCT ce_revisor) FROM tbl_atribuicao_revisao)       AS revisores_com_atribuicao,
       (SELECT max(n) FROM (SELECT count(*) n FROM tbl_atribuicao_revisao GROUP BY ce_revisor) x) AS carga_maxima,
       (SELECT count(*) FROM (SELECT nm_pessoa FROM tbl_pessoa GROUP BY 1 HAVING count(*) > 1) x) AS nomes_homonimos,
       (SELECT count(*) FROM tbl_escreve WHERE ce_vinculo IS NULL)           AS autorias_sem_vinculo;
