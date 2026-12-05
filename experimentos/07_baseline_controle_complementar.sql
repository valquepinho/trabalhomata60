-- ==============================================================================
-- ScienceReview – ANÁLISE COMPLEMENTAR: baseline de controle
-- Repete o cenário baseline (sem índices de otimização) depois dos demais cenários.
-- A razão baseline/baseline_controle deveria ser 1: o desvio observado estima a variação
-- entre execuções do mesmo cenário no mesmo ambiente (ruído de fundo do experimento).
-- ==============================================================================

SELECT count(*) AS indices_experimentais_antes FROM bench.indices_experimentais();
CALL bench.executar_cenario('BASELINE_CONTROLE', 20, 1);
SELECT cenario, count(*) FILTER (WHERE NOT aquecimento) AS medicoes_validas
FROM bench.medicao WHERE cenario = 'BASELINE_CONTROLE' GROUP BY cenario;
