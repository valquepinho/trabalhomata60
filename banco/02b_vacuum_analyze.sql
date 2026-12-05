-- ScienceReview – executar logo após 02_povoamento.sql, isoladamente (VACUUM não roda dentro de
-- transação nem em script com vários comandos no pgAdmin).
-- Atualiza as estatísticas do otimizador e o mapa de visibilidade (necessário para Index Only Scan
-- sem acesso ao heap). Os scripts de experimento verificam se este passo foi feito.
VACUUM ANALYZE;
