-- ==============================================================================
-- ScienceReview – ANÁLISE COMPLEMENTAR: planos globais G1, G2, G3
-- Gk = união deduplicada dos índices Pk das 20 consultas (ver ../indexacao/planos_indexacao.sql).
-- Diferença para os experimentos principais (02–04): aqui todos os índices da estratégia k
-- coexistem enquanto as 20 consultas são medidas, como numa implantação real do plano;
-- ao final de cada Gk todos os índices são removidos. Mesmo protocolo (1 + 20 execuções).
-- ==============================================================================

SELECT count(*) AS indices_experimentais_antes FROM bench.indices_experimentais();
CALL bench.executar_cenario('G1', 20, 1);
CALL bench.executar_cenario('G2', 20, 1);
CALL bench.executar_cenario('G3', 20, 1);
SELECT cenario, count(*) FILTER (WHERE NOT aquecimento) AS medicoes_validas
FROM bench.medicao WHERE cenario LIKE 'G%' GROUP BY cenario ORDER BY cenario;
SELECT count(*) AS indices_experimentais_depois FROM bench.indices_experimentais();
