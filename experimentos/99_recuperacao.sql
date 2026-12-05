-- ScienceReview – Recuperação após falha: remove todos os índices experimentais (idx_q*, idx_g*).
-- Não altera dados nem medições. Depois, execute novamente o cenário interrompido.
SELECT * FROM bench.indices_experimentais();
CALL bench.limpar_indices();
SELECT count(*) AS indices_experimentais_restantes FROM bench.indices_experimentais();
SELECT * FROM bench.execucao_cenario ORDER BY inicio;
