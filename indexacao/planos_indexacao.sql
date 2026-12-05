-- ==============================================================================
-- ScienceReview – Planos de indexação das 20 consultas selecionadas (3 por consulta)
-- Estratégia: P1 = B-tree simples em FKs de junção/filtro principal;
--             P2 = índices parciais (predicado da consulta) e/ou compostos;
--             P3 = índices de cobertura (INCLUDE), cadeia de junção coberta ou BRIN.
-- Extensões do PostgreSQL: INCLUDE (11+), índices parciais (WHERE), BRIN.
-- Uso manual (pgAdmin): execute SOMENTE o bloco CREATE de um plano, meça, e execute o bloco
-- DROP correspondente antes do próximo. A execução automatizada e verificada está em
-- ../experimentos/02_plano1.sql, 03_plano2.sql e 04_plano3.sql.
-- ==============================================================================

-- =============================================================================
-- Q03 | Intermediária | Autores distintos por instituição
-- Ajuste em relação ao plano do grupo: refeito: a consulta passou a unir tbl_escreve pelo vínculo declarado (ce_vinculo), não por ce_pessoa
-- =============================================================================
-- @plan Q03 P1
CREATE INDEX idx_q03_p1_escreve_vinculo ON tbl_escreve (ce_vinculo);
-- @drop
DROP INDEX IF EXISTS idx_q03_p1_escreve_vinculo;
-- @end

-- @plan Q03 P2
CREATE INDEX idx_q03_p2_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa);
CREATE INDEX idx_q03_p2_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q03_p2_escreve_vinc_cob;
DROP INDEX IF EXISTS idx_q03_p2_vinculo_id_inst;
-- @end

-- @plan Q03 P3
CREATE INDEX idx_q03_p3_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa);
CREATE INDEX idx_q03_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);
CREATE INDEX idx_q03_p3_inst_id_nome ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q03_p3_escreve_vinc_cob;
DROP INDEX IF EXISTS idx_q03_p3_vinculo_id_inst;
DROP INDEX IF EXISTS idx_q03_p3_inst_id_nome;
-- @end


-- =============================================================================
-- Q05 | Intermediária | Revisões concluídas por revisor
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q05 P1
CREATE INDEX idx_q05_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
CREATE INDEX idx_q05_p1_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q05_p1_atrib_revisor;
DROP INDEX IF EXISTS idx_q05_p1_comite_pessoa;
-- @end

-- @plan Q05 P2
CREATE INDEX idx_q05_p2_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
CREATE INDEX idx_q05_p2_comite_pessoa ON tbl_comite (ce_pessoa);
CREATE INDEX idx_q05_p2_rev_submetida ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE status_revisao = 'SUBMETIDA';
-- @drop
DROP INDEX IF EXISTS idx_q05_p2_atrib_revisor;
DROP INDEX IF EXISTS idx_q05_p2_comite_pessoa;
DROP INDEX IF EXISTS idx_q05_p2_rev_submetida;
-- @end

-- @plan Q05 P3
CREATE INDEX idx_q05_p3_atrib_revisor_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao);
CREATE INDEX idx_q05_p3_comite_pessoa_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);
CREATE INDEX idx_q05_p3_rev_atrib_cob ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, cp_id_revisao);
-- @drop
DROP INDEX IF EXISTS idx_q05_p3_atrib_revisor_cob;
DROP INDEX IF EXISTS idx_q05_p3_comite_pessoa_cob;
DROP INDEX IF EXISTS idx_q05_p3_rev_atrib_cob;
-- @end


-- =============================================================================
-- Q06 | Intermediária | Instituições com mais trabalhos aceitos
-- Ajuste em relação ao plano do grupo: P3 refeito: a ordem inversa por ce_pessoa deixou de existir; passa a cobrir a cadeia submissão->autoria->vínculo
-- =============================================================================
-- @plan Q06 P1
CREATE INDEX idx_q06_p1_sub_status ON tbl_submissao (status_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q06_p1_sub_status;
-- @end

-- @plan Q06 P2
CREATE INDEX idx_q06_p2_sub_aceita ON tbl_submissao (cp_id_submissao) WHERE status_submissao = 'ACEITA';
-- @drop
DROP INDEX IF EXISTS idx_q06_p2_sub_aceita;
-- @end

-- @plan Q06 P3
CREATE INDEX idx_q06_p3_sub_aceita ON tbl_submissao (cp_id_submissao) WHERE status_submissao = 'ACEITA';
CREATE INDEX idx_q06_p3_escreve_sub_vinc ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo);
CREATE INDEX idx_q06_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q06_p3_sub_aceita;
DROP INDEX IF EXISTS idx_q06_p3_escreve_sub_vinc;
DROP INDEX IF EXISTS idx_q06_p3_vinculo_id_inst;
-- @end


-- =============================================================================
-- Q09 | Intermediária | Conflitos potenciais por instituição (revisor e autor)
-- Ajuste em relação ao plano do grupo: P1 sem escreve(ce_pessoa); P2 com índice composto (pessoa, início) cobrindo instituição e término, para o vínculo vigente na data da atribuição; a junção da autoria passou a ser por ce_vinculo
-- =============================================================================
-- @plan Q09 P1
CREATE INDEX idx_q09_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
CREATE INDEX idx_q09_p1_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q09_p1_atrib_revisor;
DROP INDEX IF EXISTS idx_q09_p1_comite_pessoa;
-- @end

-- @plan Q09 P2
CREATE INDEX idx_q09_p2_vinculo_pessoa_per ON tbl_vinculo_institucional (ce_pessoa, dt_inicio) INCLUDE (ce_instituicao, dt_fim);
CREATE INDEX idx_q09_p2_escreve_sub_vinc ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo);
CREATE INDEX idx_q09_p2_comite_pess_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);
-- @drop
DROP INDEX IF EXISTS idx_q09_p2_vinculo_pessoa_per;
DROP INDEX IF EXISTS idx_q09_p2_escreve_sub_vinc;
DROP INDEX IF EXISTS idx_q09_p2_comite_pess_cob;
-- @end

-- @plan Q09 P3
CREATE INDEX idx_q09_p3_atrib_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (ce_submissao, cp_id_atribuicao);
CREATE INDEX idx_q09_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);
CREATE INDEX idx_q09_p3_vinculo_id_inst ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q09_p3_atrib_cob;
DROP INDEX IF EXISTS idx_q09_p3_comite_id_cob;
DROP INDEX IF EXISTS idx_q09_p3_vinculo_id_inst;
-- @end


-- =============================================================================
-- Q11 | Intermediária | Convites de revisão recusados por pessoa
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q11 P1
CREATE INDEX idx_q11_p1_atrib_recusada ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao = 'RECUSADA';
-- @drop
DROP INDEX IF EXISTS idx_q11_p1_atrib_recusada;
-- @end

-- @plan Q11 P2
CREATE INDEX idx_q11_p2_atrib_status_rev ON tbl_atribuicao_revisao (status_atribuicao, ce_revisor) INCLUDE (cp_id_atribuicao);
-- @drop
DROP INDEX IF EXISTS idx_q11_p2_atrib_status_rev;
-- @end

-- @plan Q11 P3
CREATE INDEX idx_q11_p3_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
CREATE INDEX idx_q11_p3_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q11_p3_atrib_revisor;
DROP INDEX IF EXISTS idx_q11_p3_comite_pessoa;
-- @end


-- =============================================================================
-- Q17 | Intermediária | Pareceres com recomendação de aceite por trilha
-- Ajuste em relação ao plano do grupo: predicado parcial (P2) e INCLUDE (P3) acrescidos de status_revisao, novo filtro da consulta
-- =============================================================================
-- @plan Q17 P1
CREATE INDEX idx_q17_p1_rev_recomendacao ON tbl_revisao (recomendacao);
CREATE INDEX idx_q17_p1_sub_trilha ON tbl_submissao (ce_trilha);
-- @drop
DROP INDEX IF EXISTS idx_q17_p1_rev_recomendacao;
DROP INDEX IF EXISTS idx_q17_p1_sub_trilha;
-- @end

-- @plan Q17 P2
CREATE INDEX idx_q17_p2_rev_aceitar ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE recomendacao = 'ACEITAR' AND status_revisao = 'SUBMETIDA';
-- @drop
DROP INDEX IF EXISTS idx_q17_p2_rev_aceitar;
-- @end

-- @plan Q17 P3
CREATE INDEX idx_q17_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);
CREATE INDEX idx_q17_p3_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao);
CREATE INDEX idx_q17_p3_rev_atrib_recom ON tbl_revisao (ce_atribuicao, recomendacao) INCLUDE (status_revisao, cp_id_revisao);
-- @drop
DROP INDEX IF EXISTS idx_q17_p3_sub_trilha_cob;
DROP INDEX IF EXISTS idx_q17_p3_atrib_sub_cob;
DROP INDEX IF EXISTS idx_q17_p3_rev_atrib_recom;
-- @end


-- =============================================================================
-- Q21 | Intermediária | Atribuições automáticas por trilha
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q21 P1
CREATE INDEX idx_q21_p1_atrib_origem ON tbl_atribuicao_revisao (tp_origem_atribuicao);
CREATE INDEX idx_q21_p1_sub_trilha ON tbl_submissao (ce_trilha);
-- @drop
DROP INDEX IF EXISTS idx_q21_p1_atrib_origem;
DROP INDEX IF EXISTS idx_q21_p1_sub_trilha;
-- @end

-- @plan Q21 P2
CREATE INDEX idx_q21_p2_atrib_auto ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE tp_origem_atribuicao = 'AUTOMATICA';
CREATE INDEX idx_q21_p2_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q21_p2_atrib_auto;
DROP INDEX IF EXISTS idx_q21_p2_sub_trilha_cob;
-- @end

-- @plan Q21 P3
CREATE INDEX idx_q21_p3_atrib_sub_origem ON tbl_atribuicao_revisao (ce_submissao, tp_origem_atribuicao) INCLUDE (cp_id_atribuicao);
CREATE INDEX idx_q21_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q21_p3_atrib_sub_origem;
DROP INDEX IF EXISTS idx_q21_p3_sub_trilha_cob;
-- @end


-- =============================================================================
-- Q23 | Intermediária | Documentos adicionais por submissão
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q23 P1
CREATE INDEX idx_q23_p1_versao_tipo ON tbl_versao_submissao (tp_versao);
-- @drop
DROP INDEX IF EXISTS idx_q23_p1_versao_tipo;
-- @end

-- @plan Q23 P2
CREATE INDEX idx_q23_p2_versao_docadic ON tbl_versao_submissao (ce_submissao) INCLUDE (cp_id_versao) WHERE tp_versao = 'DOCUMENTO_ADICIONAL';
-- @drop
DROP INDEX IF EXISTS idx_q23_p2_versao_docadic;
-- @end

-- @plan Q23 P3
CREATE INDEX idx_q23_p3_versao_tipo_sub ON tbl_versao_submissao (tp_versao, ce_submissao) INCLUDE (cp_id_versao);
CREATE INDEX idx_q23_p3_sub_id_cob ON tbl_submissao (cp_id_submissao) INCLUDE (ce_trilha, titulo_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q23_p3_versao_tipo_sub;
DROP INDEX IF EXISTS idx_q23_p3_sub_id_cob;
-- @end


-- =============================================================================
-- Q25 | Intermediária | Submissões com pareceres ainda sem nota
-- Ajuste em relação ao plano do grupo: INCLUDE de P2/P3 acrescido de status_revisao, novo filtro da consulta
-- =============================================================================
-- @plan Q25 P1
CREATE INDEX idx_q25_p1_rev_nota ON tbl_revisao (nota_geral);
-- @drop
DROP INDEX IF EXISTS idx_q25_p1_rev_nota;
-- @end

-- @plan Q25 P2
CREATE INDEX idx_q25_p2_rev_sem_nota ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL;
-- @drop
DROP INDEX IF EXISTS idx_q25_p2_rev_sem_nota;
-- @end

-- @plan Q25 P3
CREATE INDEX idx_q25_p3_rev_sem_nota ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL;
CREATE INDEX idx_q25_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao);
CREATE INDEX idx_q25_p3_sub_titulo ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q25_p3_rev_sem_nota;
DROP INDEX IF EXISTS idx_q25_p3_atrib_id_cob;
DROP INDEX IF EXISTS idx_q25_p3_sub_titulo;
-- @end


-- =============================================================================
-- Q27 | Intermediária | Submissões no dia do prazo final por trilha e edição
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q27 P1
CREATE INDEX idx_q27_p1_sub_registro ON tbl_submissao (dt_registro);
CREATE INDEX idx_q27_p1_trilha_edicao ON tbl_trilha (ce_edicao);
-- @drop
DROP INDEX IF EXISTS idx_q27_p1_sub_registro;
DROP INDEX IF EXISTS idx_q27_p1_trilha_edicao;
-- @end

-- @plan Q27 P2
CREATE INDEX idx_q27_p2_sub_trilha_reg ON tbl_submissao (ce_trilha, dt_registro) INCLUDE (cp_id_submissao);
CREATE INDEX idx_q27_p2_edicao_nr_cob ON tbl_edicao (cp_id_edicao) INCLUDE (nr_edicao);
-- @drop
DROP INDEX IF EXISTS idx_q27_p2_sub_trilha_reg;
DROP INDEX IF EXISTS idx_q27_p2_edicao_nr_cob;
-- @end

-- @plan Q27 P3
CREATE INDEX idx_q27_p3_sub_registro_brin ON tbl_submissao USING brin (dt_registro);
-- @drop
DROP INDEX IF EXISTS idx_q27_p3_sub_registro_brin;
-- @end


-- =============================================================================
-- Q31 | Avançada | Revisores com carga acima da média global
-- Ajuste em relação ao plano do grupo: P2/P3 viram índices parciais das atribuições ativas (a consulta passou a filtrar a carga ativa)
-- =============================================================================
-- @plan Q31 P1
CREATE INDEX idx_q31_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
CREATE INDEX idx_q31_p1_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q31_p1_atrib_revisor;
DROP INDEX IF EXISTS idx_q31_p1_comite_pessoa;
-- @end

-- @plan Q31 P2
CREATE INDEX idx_q31_p2_atrib_ativa_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');
-- @drop
DROP INDEX IF EXISTS idx_q31_p2_atrib_ativa_cob;
-- @end

-- @plan Q31 P3
CREATE INDEX idx_q31_p3_atrib_ativa_cob ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');
CREATE INDEX idx_q31_p3_comite_pess_cob ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);
CREATE INDEX idx_q31_p3_pessoa_nome_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q31_p3_atrib_ativa_cob;
DROP INDEX IF EXISTS idx_q31_p3_comite_pess_cob;
DROP INDEX IF EXISTS idx_q31_p3_pessoa_nome_cob;
-- @end


-- =============================================================================
-- Q33 | Avançada | Submissões com falta de revisores alocados
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q33 P1
CREATE INDEX idx_q33_p1_sub_trilha ON tbl_submissao (ce_trilha);
-- @drop
DROP INDEX IF EXISTS idx_q33_p1_sub_trilha;
-- @end

-- @plan Q33 P2
CREATE INDEX idx_q33_p2_atrib_ativas ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');
CREATE INDEX idx_q33_p2_sub_trilha ON tbl_submissao (ce_trilha);
-- @drop
DROP INDEX IF EXISTS idx_q33_p2_atrib_ativas;
DROP INDEX IF EXISTS idx_q33_p2_sub_trilha;
-- @end

-- @plan Q33 P3
CREATE INDEX idx_q33_p3_atrib_sub_status ON tbl_atribuicao_revisao (ce_submissao, status_atribuicao) INCLUDE (cp_id_atribuicao);
CREATE INDEX idx_q33_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q33_p3_atrib_sub_status;
DROP INDEX IF EXISTS idx_q33_p3_sub_trilha_cob;
-- @end


-- =============================================================================
-- Q35 | Avançada | Divergência alta entre notas de uma mesma submissão
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q35 P1
CREATE INDEX idx_q35_p1_rev_status ON tbl_revisao (status_revisao);
-- @drop
DROP INDEX IF EXISTS idx_q35_p1_rev_status;
-- @end

-- @plan Q35 P2
CREATE INDEX idx_q35_p2_rev_submetida ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral, cp_id_revisao) WHERE status_revisao = 'SUBMETIDA';
-- @drop
DROP INDEX IF EXISTS idx_q35_p2_rev_submetida;
-- @end

-- @plan Q35 P3
CREATE INDEX idx_q35_p3_rev_atrib_status ON tbl_revisao (ce_atribuicao, status_revisao) INCLUDE (nota_geral, cp_id_revisao);
CREATE INDEX idx_q35_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q35_p3_rev_atrib_status;
DROP INDEX IF EXISTS idx_q35_p3_atrib_id_cob;
-- @end


-- =============================================================================
-- Q38 | Avançada | Pareceres entregues após o prazo de revisão da trilha
-- Ajuste em relação ao plano do grupo: INCLUDE de P2 acrescido de status_revisao, novo filtro da consulta
-- =============================================================================
-- @plan Q38 P1
CREATE INDEX idx_q38_p1_sub_trilha ON tbl_submissao (ce_trilha);
-- @drop
DROP INDEX IF EXISTS idx_q38_p1_sub_trilha;
-- @end

-- @plan Q38 P2
CREATE INDEX idx_q38_p2_sub_trilha ON tbl_submissao (ce_trilha);
CREATE INDEX idx_q38_p2_rev_atrib_dt ON tbl_revisao (ce_atribuicao) INCLUDE (dt_submissao, status_revisao, cp_id_revisao);
-- @drop
DROP INDEX IF EXISTS idx_q38_p2_sub_trilha;
DROP INDEX IF EXISTS idx_q38_p2_rev_atrib_dt;
-- @end

-- @plan Q38 P3
CREATE INDEX idx_q38_p3_sub_trilha_cob ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);
CREATE INDEX idx_q38_p3_atrib_id_cob ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao, ce_revisor);
CREATE INDEX idx_q38_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q38_p3_sub_trilha_cob;
DROP INDEX IF EXISTS idx_q38_p3_atrib_id_cob;
DROP INDEX IF EXISTS idx_q38_p3_comite_id_cob;
-- @end


-- =============================================================================
-- Q39 | Avançada | Aceitos ainda sem versão final (camera-ready)
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q39 P1
CREATE INDEX idx_q39_p1_versao_sub_tipo ON tbl_versao_submissao (ce_submissao, tp_versao);
-- @drop
DROP INDEX IF EXISTS idx_q39_p1_versao_sub_tipo;
-- @end

-- @plan Q39 P2
CREATE INDEX idx_q39_p2_versao_final ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = 'FINAL';
-- @drop
DROP INDEX IF EXISTS idx_q39_p2_versao_final;
-- @end

-- @plan Q39 P3
CREATE INDEX idx_q39_p3_versao_final ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = 'FINAL';
CREATE INDEX idx_q39_p3_sub_aceita ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao) WHERE status_submissao = 'ACEITA';
-- @drop
DROP INDEX IF EXISTS idx_q39_p3_versao_final;
DROP INDEX IF EXISTS idx_q39_p3_sub_aceita;
-- @end


-- =============================================================================
-- Q40 | Avançada | Cobertura temática do comitê por tópico
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q40 P1
CREATE INDEX idx_q40_p1_aborda_topico ON tbl_aborda (ce_topico);
CREATE INDEX idx_q40_p1_interesse_topico ON tabela_imp_tem_interesse (ce_topico);
CREATE INDEX idx_q40_p1_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q40_p1_aborda_topico;
DROP INDEX IF EXISTS idx_q40_p1_interesse_topico;
DROP INDEX IF EXISTS idx_q40_p1_comite_pessoa;
-- @end

-- @plan Q40 P2
CREATE INDEX idx_q40_p2_aborda_topico ON tbl_aborda (ce_topico);
CREATE INDEX idx_q40_p2_interesse_top_pess ON tabela_imp_tem_interesse (ce_topico, ce_pessoa);
CREATE INDEX idx_q40_p2_comite_pessoa ON tbl_comite (ce_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q40_p2_aborda_topico;
DROP INDEX IF EXISTS idx_q40_p2_interesse_top_pess;
DROP INDEX IF EXISTS idx_q40_p2_comite_pessoa;
-- @end

-- @plan Q40 P3
CREATE INDEX idx_q40_p3_aborda_topico ON tbl_aborda (ce_topico);
CREATE INDEX idx_q40_p3_interesse_top_pess ON tabela_imp_tem_interesse (ce_topico, ce_pessoa);
CREATE INDEX idx_q40_p3_comite_pessoa ON tbl_comite (ce_pessoa);
CREATE INDEX idx_q40_p3_topico_cob ON tbl_topico (cp_id_topico) INCLUDE (ce_trilha, nm_topico);
-- @drop
DROP INDEX IF EXISTS idx_q40_p3_aborda_topico;
DROP INDEX IF EXISTS idx_q40_p3_interesse_top_pess;
DROP INDEX IF EXISTS idx_q40_p3_comite_pessoa;
DROP INDEX IF EXISTS idx_q40_p3_topico_cob;
-- @end


-- =============================================================================
-- Q46 | Avançada | Pareceres de aceitos com nota inferior a algum rejeitado da trilha
-- Ajuste em relação ao plano do grupo: INCLUDE de P3 acrescido de status_revisao, novo filtro da consulta
-- =============================================================================
-- @plan Q46 P1
CREATE INDEX idx_q46_p1_sub_trilha_status ON tbl_submissao (ce_trilha, status_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q46_p1_sub_trilha_status;
-- @end

-- @plan Q46 P2
CREATE INDEX idx_q46_p2_sub_rejeitada ON tbl_submissao (ce_trilha, cp_id_submissao) WHERE status_submissao = 'REJEITADA';
CREATE INDEX idx_q46_p2_sub_aceita ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao, ce_trilha) WHERE status_submissao = 'ACEITA';
-- @drop
DROP INDEX IF EXISTS idx_q46_p2_sub_rejeitada;
DROP INDEX IF EXISTS idx_q46_p2_sub_aceita;
-- @end

-- @plan Q46 P3
CREATE INDEX idx_q46_p3_sub_trilha_status ON tbl_submissao (ce_trilha, status_submissao);
CREATE INDEX idx_q46_p3_rev_atrib_nota ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, nota_geral, cp_id_revisao);
-- @drop
DROP INDEX IF EXISTS idx_q46_p3_sub_trilha_status;
DROP INDEX IF EXISTS idx_q46_p3_rev_atrib_nota;
-- @end


-- =============================================================================
-- Q48 | Avançada | Submissões com revisor designado do mesmo país e de outra instituição
-- Ajuste em relação ao plano do grupo: mantido
-- =============================================================================
-- @plan Q48 P1
CREATE INDEX idx_q48_p1_pessoa_pais_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q48_p1_pessoa_pais_cob;
-- @end

-- @plan Q48 P2
CREATE INDEX idx_q48_p2_pessoa_pais_cob ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa);
CREATE INDEX idx_q48_p2_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);
CREATE INDEX idx_q48_p2_vinculo_id_cob ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q48_p2_pessoa_pais_cob;
DROP INDEX IF EXISTS idx_q48_p2_comite_id_cob;
DROP INDEX IF EXISTS idx_q48_p2_vinculo_id_cob;
-- @end

-- @plan Q48 P3
CREATE INDEX idx_q48_p3_pessoa_pais ON tbl_pessoa (pais_pessoa, cp_id_pessoa);
CREATE INDEX idx_q48_p3_comite_pessoa ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);
CREATE INDEX idx_q48_p3_escreve_pessoa ON tbl_escreve (ce_pessoa) INCLUDE (ce_submissao, ce_vinculo);
-- @drop
DROP INDEX IF EXISTS idx_q48_p3_pessoa_pais;
DROP INDEX IF EXISTS idx_q48_p3_comite_pessoa;
DROP INDEX IF EXISTS idx_q48_p3_escreve_pessoa;
-- @end


-- =============================================================================
-- Q49 | Avançada | Instituições sem nenhum trabalho rejeitado
-- Ajuste em relação ao plano do grupo: refeito: a junção autoria-vínculo passou a ser por ce_vinculo; agrupamento por id (P3 cobre o nome por id)
-- =============================================================================
-- @plan Q49 P1
CREATE INDEX idx_q49_p1_escreve_vinculo ON tbl_escreve (ce_vinculo);
CREATE INDEX idx_q49_p1_vinculo_inst ON tbl_vinculo_institucional (ce_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q49_p1_escreve_vinculo;
DROP INDEX IF EXISTS idx_q49_p1_vinculo_inst;
-- @end

-- @plan Q49 P2
CREATE INDEX idx_q49_p2_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao);
CREATE INDEX idx_q49_p2_vinculo_inst_cob ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo);
CREATE INDEX idx_q49_p2_sub_status_cob ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao);
-- @drop
DROP INDEX IF EXISTS idx_q49_p2_escreve_vinc_cob;
DROP INDEX IF EXISTS idx_q49_p2_vinculo_inst_cob;
DROP INDEX IF EXISTS idx_q49_p2_sub_status_cob;
-- @end

-- @plan Q49 P3
CREATE INDEX idx_q49_p3_escreve_vinc_cob ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao);
CREATE INDEX idx_q49_p3_vinculo_inst_cob ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo);
CREATE INDEX idx_q49_p3_sub_status_cob ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao);
CREATE INDEX idx_q49_p3_inst_id_nome ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao);
-- @drop
DROP INDEX IF EXISTS idx_q49_p3_escreve_vinc_cob;
DROP INDEX IF EXISTS idx_q49_p3_vinculo_inst_cob;
DROP INDEX IF EXISTS idx_q49_p3_sub_status_cob;
DROP INDEX IF EXISTS idx_q49_p3_inst_id_nome;
-- @end


-- =============================================================================
-- Q50 | Avançada | Revisores que avaliaram as submissões mais bem ranqueadas
-- Ajuste em relação ao plano do grupo: P1 indexa o filtro de status e a FK do revisor; P2/P3 com índice parcial das revisões SUBMETIDA com nota (a consulta passou a ranquear só pareceres submetidos e com nota)
-- =============================================================================
-- @plan Q50 P1
CREATE INDEX idx_q50_p1_rev_status ON tbl_revisao (status_revisao);
CREATE INDEX idx_q50_p1_atrib_revisor ON tbl_atribuicao_revisao (ce_revisor);
-- @drop
DROP INDEX IF EXISTS idx_q50_p1_rev_status;
DROP INDEX IF EXISTS idx_q50_p1_atrib_revisor;
-- @end

-- @plan Q50 P2
CREATE INDEX idx_q50_p2_rev_sub_nota ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = 'SUBMETIDA' AND nota_geral IS NOT NULL;
CREATE INDEX idx_q50_p2_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor);
-- @drop
DROP INDEX IF EXISTS idx_q50_p2_rev_sub_nota;
DROP INDEX IF EXISTS idx_q50_p2_atrib_sub_cob;
-- @end

-- @plan Q50 P3
CREATE INDEX idx_q50_p3_rev_sub_nota ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = 'SUBMETIDA' AND nota_geral IS NOT NULL;
CREATE INDEX idx_q50_p3_atrib_sub_cob ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor);
CREATE INDEX idx_q50_p3_comite_id_cob ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);
CREATE INDEX idx_q50_p3_pessoa_nome ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa);
-- @drop
DROP INDEX IF EXISTS idx_q50_p3_rev_sub_nota;
DROP INDEX IF EXISTS idx_q50_p3_atrib_sub_cob;
DROP INDEX IF EXISTS idx_q50_p3_comite_id_cob;
DROP INDEX IF EXISTS idx_q50_p3_pessoa_nome;
-- @end


-- #############################################################################
-- ANÁLISE COMPLEMENTAR: PLANOS GLOBAIS G1, G2, G3
-- Gk = união deduplicada dos índices Pk das 20 consultas, criada de uma só vez
-- (todas as consultas medidas com todos os índices da estratégia k presentes).
-- Execução automatizada: ../experimentos/05_planos_globais_complementar.sql
-- #############################################################################

-- @global G1 (19 índices)
CREATE INDEX idx_g1_01_escreve ON tbl_escreve (ce_vinculo);  -- origem: Q03, Q49
CREATE INDEX idx_g1_02_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor);  -- origem: Q05, Q09, Q31, Q50
CREATE INDEX idx_g1_03_comite ON tbl_comite (ce_pessoa);  -- origem: Q05, Q09, Q31, Q40
CREATE INDEX idx_g1_04_submissao ON tbl_submissao (status_submissao);  -- origem: Q06
CREATE INDEX idx_g1_05_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao = 'RECUSADA';  -- origem: Q11
CREATE INDEX idx_g1_06_revisao ON tbl_revisao (recomendacao);  -- origem: Q17
CREATE INDEX idx_g1_07_submissao ON tbl_submissao (ce_trilha);  -- origem: Q17, Q21, Q33, Q38
CREATE INDEX idx_g1_08_atribuicao_revisao ON tbl_atribuicao_revisao (tp_origem_atribuicao);  -- origem: Q21
CREATE INDEX idx_g1_09_versao_submissao ON tbl_versao_submissao (tp_versao);  -- origem: Q23
CREATE INDEX idx_g1_10_revisao ON tbl_revisao (nota_geral);  -- origem: Q25
CREATE INDEX idx_g1_11_submissao ON tbl_submissao (dt_registro);  -- origem: Q27
CREATE INDEX idx_g1_12_trilha ON tbl_trilha (ce_edicao);  -- origem: Q27
CREATE INDEX idx_g1_13_revisao ON tbl_revisao (status_revisao);  -- origem: Q35, Q50
CREATE INDEX idx_g1_14_versao_submissao ON tbl_versao_submissao (ce_submissao, tp_versao);  -- origem: Q39
CREATE INDEX idx_g1_15_aborda ON tbl_aborda (ce_topico);  -- origem: Q40
CREATE INDEX idx_g1_16_tem_interesse ON tabela_imp_tem_interesse (ce_topico);  -- origem: Q40
CREATE INDEX idx_g1_17_submissao ON tbl_submissao (ce_trilha, status_submissao);  -- origem: Q46
CREATE INDEX idx_g1_18_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa);  -- origem: Q48
CREATE INDEX idx_g1_19_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao);  -- origem: Q49
-- @drop
DROP INDEX IF EXISTS idx_g1_01_escreve;
DROP INDEX IF EXISTS idx_g1_02_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g1_03_comite;
DROP INDEX IF EXISTS idx_g1_04_submissao;
DROP INDEX IF EXISTS idx_g1_05_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g1_06_revisao;
DROP INDEX IF EXISTS idx_g1_07_submissao;
DROP INDEX IF EXISTS idx_g1_08_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g1_09_versao_submissao;
DROP INDEX IF EXISTS idx_g1_10_revisao;
DROP INDEX IF EXISTS idx_g1_11_submissao;
DROP INDEX IF EXISTS idx_g1_12_trilha;
DROP INDEX IF EXISTS idx_g1_13_revisao;
DROP INDEX IF EXISTS idx_g1_14_versao_submissao;
DROP INDEX IF EXISTS idx_g1_15_aborda;
DROP INDEX IF EXISTS idx_g1_16_tem_interesse;
DROP INDEX IF EXISTS idx_g1_17_submissao;
DROP INDEX IF EXISTS idx_g1_18_pessoa;
DROP INDEX IF EXISTS idx_g1_19_vinculo_institucional;
-- @end

-- @global G2 (34 índices)
CREATE INDEX idx_g2_01_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa);  -- origem: Q03
CREATE INDEX idx_g2_02_vinculo_institucional ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);  -- origem: Q03, Q48
CREATE INDEX idx_g2_03_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor);  -- origem: Q05
CREATE INDEX idx_g2_04_comite ON tbl_comite (ce_pessoa);  -- origem: Q05, Q40
CREATE INDEX idx_g2_05_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE status_revisao = 'SUBMETIDA';  -- origem: Q05
CREATE INDEX idx_g2_06_submissao ON tbl_submissao (cp_id_submissao) WHERE status_submissao = 'ACEITA';  -- origem: Q06
CREATE INDEX idx_g2_07_vinculo_institucional ON tbl_vinculo_institucional (ce_pessoa, dt_inicio) INCLUDE (ce_instituicao, dt_fim);  -- origem: Q09
CREATE INDEX idx_g2_08_escreve ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo);  -- origem: Q09
CREATE INDEX idx_g2_09_comite ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);  -- origem: Q09
CREATE INDEX idx_g2_10_atribuicao_revisao ON tbl_atribuicao_revisao (status_atribuicao, ce_revisor) INCLUDE (cp_id_atribuicao);  -- origem: Q11
CREATE INDEX idx_g2_11_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao) WHERE recomendacao = 'ACEITAR' AND status_revisao = 'SUBMETIDA';  -- origem: Q17
CREATE INDEX idx_g2_12_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE tp_origem_atribuicao = 'AUTOMATICA';  -- origem: Q21
CREATE INDEX idx_g2_13_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);  -- origem: Q21
CREATE INDEX idx_g2_14_versao_submissao ON tbl_versao_submissao (ce_submissao) INCLUDE (cp_id_versao) WHERE tp_versao = 'DOCUMENTO_ADICIONAL';  -- origem: Q23
CREATE INDEX idx_g2_15_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL;  -- origem: Q25
CREATE INDEX idx_g2_16_submissao ON tbl_submissao (ce_trilha, dt_registro) INCLUDE (cp_id_submissao);  -- origem: Q27
CREATE INDEX idx_g2_17_edicao ON tbl_edicao (cp_id_edicao) INCLUDE (nr_edicao);  -- origem: Q27
CREATE INDEX idx_g2_18_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');  -- origem: Q31
CREATE INDEX idx_g2_19_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');  -- origem: Q33
CREATE INDEX idx_g2_20_submissao ON tbl_submissao (ce_trilha);  -- origem: Q33, Q38
CREATE INDEX idx_g2_21_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral, cp_id_revisao) WHERE status_revisao = 'SUBMETIDA';  -- origem: Q35
CREATE INDEX idx_g2_22_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (dt_submissao, status_revisao, cp_id_revisao);  -- origem: Q38
CREATE INDEX idx_g2_23_versao_submissao ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = 'FINAL';  -- origem: Q39
CREATE INDEX idx_g2_24_aborda ON tbl_aborda (ce_topico);  -- origem: Q40
CREATE INDEX idx_g2_25_tem_interesse ON tabela_imp_tem_interesse (ce_topico, ce_pessoa);  -- origem: Q40
CREATE INDEX idx_g2_26_submissao ON tbl_submissao (ce_trilha, cp_id_submissao) WHERE status_submissao = 'REJEITADA';  -- origem: Q46
CREATE INDEX idx_g2_27_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao, ce_trilha) WHERE status_submissao = 'ACEITA';  -- origem: Q46
CREATE INDEX idx_g2_28_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (pais_pessoa);  -- origem: Q48
CREATE INDEX idx_g2_29_comite ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);  -- origem: Q48
CREATE INDEX idx_g2_30_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao);  -- origem: Q49
CREATE INDEX idx_g2_31_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo);  -- origem: Q49
CREATE INDEX idx_g2_32_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao);  -- origem: Q49
CREATE INDEX idx_g2_33_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = 'SUBMETIDA' AND nota_geral IS NOT NULL;  -- origem: Q50
CREATE INDEX idx_g2_34_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor);  -- origem: Q50
-- @drop
DROP INDEX IF EXISTS idx_g2_01_escreve;
DROP INDEX IF EXISTS idx_g2_02_vinculo_institucional;
DROP INDEX IF EXISTS idx_g2_03_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g2_04_comite;
DROP INDEX IF EXISTS idx_g2_05_revisao;
DROP INDEX IF EXISTS idx_g2_06_submissao;
DROP INDEX IF EXISTS idx_g2_07_vinculo_institucional;
DROP INDEX IF EXISTS idx_g2_08_escreve;
DROP INDEX IF EXISTS idx_g2_09_comite;
DROP INDEX IF EXISTS idx_g2_10_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g2_11_revisao;
DROP INDEX IF EXISTS idx_g2_12_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g2_13_submissao;
DROP INDEX IF EXISTS idx_g2_14_versao_submissao;
DROP INDEX IF EXISTS idx_g2_15_revisao;
DROP INDEX IF EXISTS idx_g2_16_submissao;
DROP INDEX IF EXISTS idx_g2_17_edicao;
DROP INDEX IF EXISTS idx_g2_18_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g2_19_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g2_20_submissao;
DROP INDEX IF EXISTS idx_g2_21_revisao;
DROP INDEX IF EXISTS idx_g2_22_revisao;
DROP INDEX IF EXISTS idx_g2_23_versao_submissao;
DROP INDEX IF EXISTS idx_g2_24_aborda;
DROP INDEX IF EXISTS idx_g2_25_tem_interesse;
DROP INDEX IF EXISTS idx_g2_26_submissao;
DROP INDEX IF EXISTS idx_g2_27_submissao;
DROP INDEX IF EXISTS idx_g2_28_pessoa;
DROP INDEX IF EXISTS idx_g2_29_comite;
DROP INDEX IF EXISTS idx_g2_30_escreve;
DROP INDEX IF EXISTS idx_g2_31_vinculo_institucional;
DROP INDEX IF EXISTS idx_g2_32_submissao;
DROP INDEX IF EXISTS idx_g2_33_revisao;
DROP INDEX IF EXISTS idx_g2_34_atribuicao_revisao;
-- @end

-- @global G3 (42 índices)
CREATE INDEX idx_g3_01_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_pessoa);  -- origem: Q03
CREATE INDEX idx_g3_02_vinculo_institucional ON tbl_vinculo_institucional (cp_id_vinculo) INCLUDE (ce_instituicao);  -- origem: Q03, Q06, Q09
CREATE INDEX idx_g3_03_instituicao ON tbl_instituicao (cp_id_instituicao) INCLUDE (nm_instituicao);  -- origem: Q03, Q49
CREATE INDEX idx_g3_04_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao);  -- origem: Q05
CREATE INDEX idx_g3_05_comite ON tbl_comite (ce_pessoa) INCLUDE (cp_id_comite);  -- origem: Q05, Q31, Q48
CREATE INDEX idx_g3_06_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, cp_id_revisao);  -- origem: Q05
CREATE INDEX idx_g3_07_submissao ON tbl_submissao (cp_id_submissao) WHERE status_submissao = 'ACEITA';  -- origem: Q06
CREATE INDEX idx_g3_08_escreve ON tbl_escreve (ce_submissao) INCLUDE (ce_vinculo);  -- origem: Q06
CREATE INDEX idx_g3_09_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (ce_submissao, cp_id_atribuicao);  -- origem: Q09
CREATE INDEX idx_g3_10_comite ON tbl_comite (cp_id_comite) INCLUDE (ce_pessoa);  -- origem: Q09, Q38, Q50
CREATE INDEX idx_g3_11_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor);  -- origem: Q11
CREATE INDEX idx_g3_12_comite ON tbl_comite (ce_pessoa);  -- origem: Q11, Q40
CREATE INDEX idx_g3_13_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao);  -- origem: Q17, Q21, Q38
CREATE INDEX idx_g3_14_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao);  -- origem: Q17
CREATE INDEX idx_g3_15_revisao ON tbl_revisao (ce_atribuicao, recomendacao) INCLUDE (status_revisao, cp_id_revisao);  -- origem: Q17
CREATE INDEX idx_g3_16_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao, tp_origem_atribuicao) INCLUDE (cp_id_atribuicao);  -- origem: Q21
CREATE INDEX idx_g3_17_versao_submissao ON tbl_versao_submissao (tp_versao, ce_submissao) INCLUDE (cp_id_versao);  -- origem: Q23
CREATE INDEX idx_g3_18_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (ce_trilha, titulo_submissao);  -- origem: Q23
CREATE INDEX idx_g3_19_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (cp_id_revisao, status_revisao) WHERE nota_geral IS NULL;  -- origem: Q25
CREATE INDEX idx_g3_20_atribuicao_revisao ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao);  -- origem: Q25, Q35
CREATE INDEX idx_g3_21_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (titulo_submissao);  -- origem: Q25
CREATE INDEX idx_g3_22_submissao ON tbl_submissao USING brin (dt_registro);  -- origem: Q27
CREATE INDEX idx_g3_23_atribuicao_revisao ON tbl_atribuicao_revisao (ce_revisor) INCLUDE (cp_id_atribuicao) WHERE status_atribuicao IN ('PENDENTE', 'ACEITA');  -- origem: Q31
CREATE INDEX idx_g3_24_pessoa ON tbl_pessoa (cp_id_pessoa) INCLUDE (nm_pessoa);  -- origem: Q31, Q50
CREATE INDEX idx_g3_25_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao, status_atribuicao) INCLUDE (cp_id_atribuicao);  -- origem: Q33
CREATE INDEX idx_g3_26_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao);  -- origem: Q33
CREATE INDEX idx_g3_27_revisao ON tbl_revisao (ce_atribuicao, status_revisao) INCLUDE (nota_geral, cp_id_revisao);  -- origem: Q35
CREATE INDEX idx_g3_28_atribuicao_revisao ON tbl_atribuicao_revisao (cp_id_atribuicao) INCLUDE (ce_submissao, ce_revisor);  -- origem: Q38
CREATE INDEX idx_g3_29_versao_submissao ON tbl_versao_submissao (ce_submissao) WHERE tp_versao = 'FINAL';  -- origem: Q39
CREATE INDEX idx_g3_30_submissao ON tbl_submissao (ce_trilha) INCLUDE (cp_id_submissao, titulo_submissao) WHERE status_submissao = 'ACEITA';  -- origem: Q39
CREATE INDEX idx_g3_31_aborda ON tbl_aborda (ce_topico);  -- origem: Q40
CREATE INDEX idx_g3_32_tem_interesse ON tabela_imp_tem_interesse (ce_topico, ce_pessoa);  -- origem: Q40
CREATE INDEX idx_g3_33_topico ON tbl_topico (cp_id_topico) INCLUDE (ce_trilha, nm_topico);  -- origem: Q40
CREATE INDEX idx_g3_34_submissao ON tbl_submissao (ce_trilha, status_submissao);  -- origem: Q46
CREATE INDEX idx_g3_35_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (status_revisao, nota_geral, cp_id_revisao);  -- origem: Q46
CREATE INDEX idx_g3_36_pessoa ON tbl_pessoa (pais_pessoa, cp_id_pessoa);  -- origem: Q48
CREATE INDEX idx_g3_37_escreve ON tbl_escreve (ce_pessoa) INCLUDE (ce_submissao, ce_vinculo);  -- origem: Q48
CREATE INDEX idx_g3_38_escreve ON tbl_escreve (ce_vinculo) INCLUDE (ce_submissao);  -- origem: Q49
CREATE INDEX idx_g3_39_vinculo_institucional ON tbl_vinculo_institucional (ce_instituicao) INCLUDE (cp_id_vinculo);  -- origem: Q49
CREATE INDEX idx_g3_40_submissao ON tbl_submissao (cp_id_submissao) INCLUDE (status_submissao);  -- origem: Q49
CREATE INDEX idx_g3_41_revisao ON tbl_revisao (ce_atribuicao) INCLUDE (nota_geral) WHERE status_revisao = 'SUBMETIDA' AND nota_geral IS NOT NULL;  -- origem: Q50
CREATE INDEX idx_g3_42_atribuicao_revisao ON tbl_atribuicao_revisao (ce_submissao) INCLUDE (cp_id_atribuicao, ce_revisor);  -- origem: Q50
-- @drop
DROP INDEX IF EXISTS idx_g3_01_escreve;
DROP INDEX IF EXISTS idx_g3_02_vinculo_institucional;
DROP INDEX IF EXISTS idx_g3_03_instituicao;
DROP INDEX IF EXISTS idx_g3_04_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_05_comite;
DROP INDEX IF EXISTS idx_g3_06_revisao;
DROP INDEX IF EXISTS idx_g3_07_submissao;
DROP INDEX IF EXISTS idx_g3_08_escreve;
DROP INDEX IF EXISTS idx_g3_09_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_10_comite;
DROP INDEX IF EXISTS idx_g3_11_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_12_comite;
DROP INDEX IF EXISTS idx_g3_13_submissao;
DROP INDEX IF EXISTS idx_g3_14_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_15_revisao;
DROP INDEX IF EXISTS idx_g3_16_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_17_versao_submissao;
DROP INDEX IF EXISTS idx_g3_18_submissao;
DROP INDEX IF EXISTS idx_g3_19_revisao;
DROP INDEX IF EXISTS idx_g3_20_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_21_submissao;
DROP INDEX IF EXISTS idx_g3_22_submissao;
DROP INDEX IF EXISTS idx_g3_23_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_24_pessoa;
DROP INDEX IF EXISTS idx_g3_25_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_26_submissao;
DROP INDEX IF EXISTS idx_g3_27_revisao;
DROP INDEX IF EXISTS idx_g3_28_atribuicao_revisao;
DROP INDEX IF EXISTS idx_g3_29_versao_submissao;
DROP INDEX IF EXISTS idx_g3_30_submissao;
DROP INDEX IF EXISTS idx_g3_31_aborda;
DROP INDEX IF EXISTS idx_g3_32_tem_interesse;
DROP INDEX IF EXISTS idx_g3_33_topico;
DROP INDEX IF EXISTS idx_g3_34_submissao;
DROP INDEX IF EXISTS idx_g3_35_revisao;
DROP INDEX IF EXISTS idx_g3_36_pessoa;
DROP INDEX IF EXISTS idx_g3_37_escreve;
DROP INDEX IF EXISTS idx_g3_38_escreve;
DROP INDEX IF EXISTS idx_g3_39_vinculo_institucional;
DROP INDEX IF EXISTS idx_g3_40_submissao;
DROP INDEX IF EXISTS idx_g3_41_revisao;
DROP INDEX IF EXISTS idx_g3_42_atribuicao_revisao;
-- @end
