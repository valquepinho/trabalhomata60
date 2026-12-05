-- ==============================================================================
-- ScienceReview – Cenário P3
-- Plano 3 (cobertura INCLUDE / cadeia coberta / BRIN), índices específicos de cada consulta.
-- Pré-requisitos: 02b_vacuum_analyze.sql e 00_preparar_benchmark.sql executados.
-- Executar no Query Tool do pgAdmin ou: psql -d sciencereview_3fn -f 04_plano3.sql
-- Protocolo: para cada uma das 20 consultas, 1 execução de aquecimento (descartada) e 20
-- execuções medidas com EXPLAIN (ANALYZE, BUFFERS, TIMING OFF, FORMAT JSON).
-- Para cada consulta: cria SOMENTE os índices do plano daquela consulta, executa ANALYZE,
-- verifica automaticamente que os índices experimentais presentes são exatamente os do
-- plano, mede e remove os índices (DROP INDEX) antes da consulta seguinte.
-- pgAdmin: abra este arquivo no Query Tool e execute-o inteiro (F5). O cenário roda em uma
-- única transação: em caso de erro tudo é desfeito (nenhum índice permanece) e basta corrigir
-- a causa e executar o arquivo novamente (as medições do cenário são substituídas, nunca somadas).
-- ==============================================================================

-- 1) Pré-condição: nenhum índice experimental (idx_q*/idx_g*) pode existir.
SELECT count(*) AS indices_experimentais_antes FROM bench.indices_experimentais();

-- 2) Execução do cenário (20 consultas x 20 repetições + 1 aquecimento cada).
CALL bench.executar_cenario('P3', 20, 1);

-- Pós-condições: 400 medições válidas e nenhum índice experimental remanescente.
SELECT cenario, count(*) FILTER (WHERE NOT aquecimento) AS medicoes_validas,
       count(DISTINCT consulta) AS consultas
FROM bench.medicao WHERE cenario = 'P3' GROUP BY cenario;
SELECT count(*) AS indices_experimentais_depois FROM bench.indices_experimentais();

-- Resumo do cenário (ms)
SELECT consulta, n, round(media_ms::numeric, 3) AS media_ms, round(dp_ms::numeric, 3) AS dp_ms,
       round(mediana_ms::numeric, 3) AS mediana_ms, linhas_max AS linhas
FROM bench.vw_resumo WHERE cenario = 'P3' ORDER BY consulta;
