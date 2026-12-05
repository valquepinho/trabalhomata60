# Análise de desempenho – ScienceReview (Marco 2)

Todos os números deste documento foram calculados a partir das medições brutas em `R1/`, `R2/` e `R3/` (arquivos `medicoes_brutas.csv`) e conferidos com as visões estatísticas do PostgreSQL (`bench.vw_speedup`, criadas por `../experimentos/06_consolidar_resultados.sql`).

## 1. Protocolo e ambiente

- Cenários principais: BASELINE, P1, P2 e P3 (scripts `01`–`04`), cada um com as 20 consultas × 20 repetições medidas + 1 aquecimento descartado por consulta.
- Medida: `Execution Time` de `EXPLAIN (ANALYZE, BUFFERS, TIMING OFF, FORMAT JSON)`, no servidor, em ms, gravado sem arredondamento (`double precision`).
- Baseline: somente os 33 índices que sustentam PRIMARY KEY/UNIQUE (lista em `R1/indices_baseline.csv`). Em P1–P3, para cada consulta são criados apenas os índices do plano daquela consulta, o procedimento verifica que os índices experimentais presentes são exatamente esses (`indices_experimentais_durante_medicoes.csv`), mede e os remove antes da consulta seguinte. Ao final de cada cenário restam 0 índices experimentais.
- Sem `enable_seqscan = off` ou qualquer ajuste de parâmetros: configuração padrão do PostgreSQL.
- Ambiente: PostgreSQL 16.16 (Debian 16.16-1.pgdg13+1); shared_buffers = 128 MB; work_mem = 4 MB; random_page_cost = 4; jit = on; max_parallel_workers_per_gather = 2; banco de 23 MB. Host: notebook Intel Core i5-12450H (CPU híbrida, 4 núcleos P + 4 E, 12 threads), 16 GB RAM, Windows 11, Docker Desktop (WSL2, 12 vCPUs, 7,6 GB). Containers de outro projeto permaneceram em execução (carga de fundo medida ≈ 13% de um núcleo).
- Execução oficial **R1** (declarada antes da coleta) e duas réplicas independentes **R2** e **R3** (banco recriado do zero a cada rodada), cada uma com os cenários complementares G1–G3 (planos globais) e BASELINE_CONTROLE (baseline repetido ao final). Todos os arquivos foram executados no modo do pgAdmin (cada arquivo enviado como uma única requisição). Execuções com versões anteriores dos scripts foram descartadas por motivos técnicos identificados antes das rodadas finais (autovacuum das tabelas de medição durante a coleta; COMMIT dentro do procedimento e VACUUM incompatíveis com a execução de arquivo inteiro no pgAdmin; testes executados depois do VACUUM) ou por mudança do código medido na revisão pós-auditoria (gatilhos, consultas Q09/Q40/Q48/Q50 e planos Q09-P2/Q50-P2/P3), e estão preservadas em `trabalho/execucao_preliminar_0/`, `trabalho/execucoes_protocolo_v1/`, `trabalho/execucoes_protocolo_v2/` e `trabalho/execucoes_protocolo_v3_testes_apos_vacuum/`. Os resultados abaixo correspondem exatamente aos scripts finais da pasta `entrega/`.

Medições válidas (excluídos os aquecimentos):

| Rodada | BASELINE | P1 | P2 | P3 | Subtotal principal | G1 | G2 | G3 | Controle |
|---|---|---|---|---|---|---|---|---|---|
| R1 | 400 | 400 | 400 | 400 | 1600 | 400 | 400 | 400 | 400 |
| R2 | 400 | 400 | 400 | 400 | 1600 | 400 | 400 | 400 | 400 |
| R3 | 400 | 400 | 400 | 400 | 1600 | 400 | 400 | 400 | 400 |

Total: 9600 medições válidas (1.600 por rodada nos cenários principais).

Duração da execução R1 por cenário: BASELINE 02:19:27–02:20:06; P1 02:20:08–02:20:13; P2 02:20:15–02:20:20; P3 02:20:21–02:20:27; G1 02:20:28–02:20:34; G2 02:20:34–02:20:39; G3 02:20:39–02:20:45; BASELINE_CONTROLE 02:20:46–02:21:24 (UTC).

## 2. Resultados da execução oficial R1

Tempo médio ± desvio padrão amostral (ms, n = 20) e speedup S = média(baseline)/média(plano). Marcações (exploratórias): **↑**/**↓** diferença detectada pelo teste de Welch (|t| > 2,093); **=** plano de execução idêntico ao do baseline (nenhum índice do plano foi usado). *Melhor observado* = cenário de menor tempo médio, com o baseline concorrendo; não implica superioridade estatisticamente demonstrada.

| Consulta | Linhas | Baseline (ms) | P1 (ms) | S P1 | P2 (ms) | S P2 | P3 (ms) | S P3 | Melhor observado |
|---|---|---|---|---|---|---|---|---|---|
| Q03 | 250 | 4.415 ± 0.620 | 4.817 ± 1.012 | 0.92 = | 4.839 ± 1.088 | 0.91 = | 4.630 ± 0.777 | 0.95 = | BASELINE |
| Q05 | 2267 | 4.460 ± 0.551 | 4.232 ± 0.422 | 1.05 = | 4.436 ± 1.048 | 1.01  | 5.482 ± 1.673 | 0.81 ↓= | P1 (plano idêntico ao baseline) |
| Q06 | 136 | 2.716 ± 0.644 | 1.778 ± 0.127 | 1.53 ↑ | 1.779 ± 0.169 | 1.53 ↑ | 1.706 ± 0.105 | 1.59 ↑ | P3 |
| Q09 | 157 | 5.162 ± 0.628 | 5.777 ± 1.459 | 0.89 = | 5.573 ± 0.656 | 0.93 = | 5.311 ± 1.015 | 0.97 = | BASELINE |
| Q11 | 250 | 1.136 ± 0.191 | 0.698 ± 0.048 | 1.63 ↑ | 0.698 ± 0.040 | 1.63 ↑ | 1.059 ± 0.193 | 1.07 = | P2 |
| Q17 | 97 | 2.359 ± 0.413 | 1.742 ± 0.413 | 1.35 ↑ | 1.555 ± 0.189 | 1.52 ↑ | 2.460 ± 1.760 | 0.96 = | P2 |
| Q21 | 97 | 0.902 ± 0.145 | 0.600 ± 0.045 | 1.50 ↑ | 0.729 ± 0.402 | 1.24  | 1.096 ± 0.344 | 0.82 ↓= | P1 |
| Q23 | 250 | 1.304 ± 0.309 | 0.661 ± 0.111 | 1.97 ↑ | 0.629 ± 0.106 | 2.07 ↑ | 0.647 ± 0.107 | 2.01 ↑ | P2 |
| Q25 | 500 | 1.600 ± 0.453 | 1.611 ± 0.400 | 0.99  | 1.056 ± 0.063 | 1.51 ↑ | 0.996 ± 0.130 | 1.61 ↑ | P3 |
| Q27 | 97 | 2.234 ± 0.880 | 2.421 ± 0.665 | 0.92 = | 0.671 ± 0.014 | 3.33 ↑ | 2.052 ± 0.108 | 1.09 = | P2 |
| Q31 | 1817 | 5.368 ± 0.501 | 5.853 ± 0.784 | 0.92 ↓= | 6.184 ± 1.394 | 0.87 ↓= | 5.173 ± 0.274 | 1.04 = | P3 (plano idêntico ao baseline) |
| Q33 | 835 | 3.590 ± 1.690 | 2.597 ± 0.497 | 1.38 ↑= | 2.692 ± 0.626 | 1.33 ↑= | 2.283 ± 0.082 | 1.57 ↑= | P3 (plano idêntico ao baseline) |
| Q35 | 1032 | 3.926 ± 0.885 | 3.571 ± 0.741 | 1.10 = | 4.131 ± 1.322 | 0.95 = | 3.462 ± 0.487 | 1.13 = | P3 (plano idêntico ao baseline) |
| Q38 | 333 | 5.148 ± 0.640 | 5.304 ± 0.990 | 0.97 = | 5.008 ± 0.395 | 1.03 = | 4.474 ± 0.631 | 1.15 ↑ | P3 |
| Q39 | 143 | 0.975 ± 0.112 | 0.830 ± 0.102 | 1.17 ↑ | 0.693 ± 0.031 | 1.41 ↑ | 0.651 ± 0.205 | 1.50 ↑ | P3 |
| Q40 | 5000 | 1463.023 ± 52.665 | 33.608 ± 3.083 | 43.53 ↑ | 24.371 ± 2.189 | 60.03 ↑ | 23.849 ± 1.277 | 61.34 ↑ | P3 |
| Q46 | 1558 | 90.090 ± 6.502 | 13.182 ± 0.492 | 6.83 ↑ | 12.647 ± 1.153 | 7.12 ↑ | 15.066 ± 3.035 | 5.98 ↑ | P2 |
| Q48 | 982 | 9.175 ± 1.238 | 10.975 ± 1.804 | 0.84 ↓= | 10.958 ± 2.391 | 0.84 ↓= | 11.937 ± 3.429 | 0.77 ↓= | BASELINE |
| Q49 | 185 | 6.577 ± 1.748 | 6.076 ± 1.464 | 1.08 = | 5.900 ± 1.627 | 1.11 = | 5.477 ± 0.567 | 1.20 ↑= | P3 (plano idêntico ao baseline) |
| Q50 | 60 | 6.227 ± 0.556 | 6.040 ± 0.330 | 1.03 = | 7.215 ± 2.592 | 0.86  | 5.916 ± 0.446 | 1.05  | P3 (diferença não detectada) |

Consultas em que o baseline teve o menor tempo médio (nenhum plano o superou em média): Q03, Q09, Q48.


### 2.1 Speedup médio e desvio padrão por plano (métricas do barema)

Média aritmética e desvio padrão amostral dos 20 speedups individuais de cada plano; a média geométrica e a mediana são acrescentadas porque a média aritmética de razões é dominada por valores extremos (Q40).

| Rodada | Plano | Speedup médio ± dp | Média geométrica | Mediana | Mín.–máx. | Beneficiadas (S>1) | Prejudicadas (S<1) | Ganho (expl.) | Perda (expl.) | Média ± dp sem Q40 |
|---|---|---|---|---|---|---|---|---|---|---|
| R1 | P1 | 3.581 ± 9.492 | 1.503 | 1.091 | 0.84–43.53 | 13 | 7 | 9 | 2 | 1.478 ± 1.332 |
| R1 | P2 | 4.561 ± 13.132 | 1.651 | 1.286 | 0.84–60.03 | 14 | 6 | 10 | 2 | 1.642 ± 1.451 |
| R1 | P3 | 4.432 ± 13.442 | 1.515 | 1.111 | 0.77–61.34 | 14 | 6 | 9 | 3 | 1.436 ± 1.148 |
| R1 | Controle | 1.069 ± 0.185 | 1.055 | 1.010 | 0.83–1.55 | 12 | 8 | 8 | 2 | 1.073 ± 0.190 |
| R2 | P1 | 3.197 ± 8.659 | 1.320 | 0.980 | 0.76–39.72 | 9 | 11 | 7 | 4 | 1.275 ± 1.076 |
| R2 | P2 | 4.206 ± 11.904 | 1.543 | 1.106 | 0.79–54.40 | 13 | 7 | 9 | 1 | 1.564 ± 1.486 |
| R2 | P3 | 4.241 ± 12.774 | 1.456 | 1.034 | 0.80–58.30 | 12 | 8 | 6 | 0 | 1.396 ± 1.160 |
| R2 | Controle | 0.972 ± 0.173 | 0.957 | 0.994 | 0.65–1.42 | 9 | 11 | 3 | 4 | 0.969 ± 0.178 |
| R3 | P1 | 3.363 ± 9.245 | 1.376 | 1.112 | 0.68–42.39 | 13 | 7 | 9 | 3 | 1.310 ± 1.074 |
| R3 | P2 | 4.194 ± 11.990 | 1.558 | 1.268 | 0.58–54.90 | 14 | 6 | 12 | 5 | 1.526 ± 1.189 |
| R3 | P3 | 4.076 ± 11.862 | 1.457 | 1.083 | 0.80–54.14 | 12 | 8 | 6 | 4 | 1.441 ± 1.396 |
| R3 | Controle | 0.931 ± 0.178 | 0.915 | 0.931 | 0.68–1.28 | 5 | 15 | 3 | 8 | 0.928 ± 0.182 |

A linha *Controle* compara o baseline com o baseline repetido ao final da mesma rodada: idealmente S = 1. Na média das 20 consultas o controle ficou em 1,07, 0,97 e 0,93 (R1, R2, R3), sem deriva sistemática; porém, consulta a consulta, a razão variou de 0,65 a 1,55, o que dá a ordem de grandeza da variação entre execuções de um mesmo cenário neste ambiente.

## 3. Reprodutibilidade (R1, R2, R3) e veredito por consulta e plano

Critério adotado (exploratório): **ganho consistente nas três rodadas** = plano diferente do baseline e diferença detectada pelo teste de Welch nas três réplicas; **plano idêntico ao baseline** = o otimizador não usou nenhum índice do plano, de modo que a diferença de tempo observada é compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices; **não conclusivo** = o plano muda, mas o efeito não se repete nas três réplicas. Exigir consistência em três rodadas reduz falsos positivos, mas não é uma correção formal para comparações múltiplas (60 comparações por rodada). A coluna *Controle* mostra a faixa de S entre baseline e baseline repetido (ruído entre execuções) para a consulta. As formas dos planos (operadores, relações e índices) das 320 combinações cenário × consulta foram idênticas nas três réplicas; as diferenças entre réplicas são, portanto, de tempo e não de plano.

| Consulta | Plano | S R1 | S R2 | S R3 | Controle (mín–máx) | Veredito |
|---|---|---|---|---|---|---|
| Q03 | P1 | 0.92 | 0.88 | 1.15 | 0.84–0.99 | plano idêntico ao baseline |
| Q03 | P2 | 0.91 | 0.91 | 0.85 | 0.84–0.99 | plano idêntico ao baseline |
| Q03 | P3 | 0.95 | 0.90 | 1.21 | 0.84–0.99 | plano idêntico ao baseline |
| Q05 | P1 | 1.05 | 0.76 | 0.89 | 0.68–1.07 | plano idêntico ao baseline |
| Q05 | P2 | 1.01 | 1.06 | 0.75 | 0.68–1.07 | não conclusivo |
| Q05 | P3 | 0.81 | 0.92 | 0.91 | 0.68–1.07 | plano idêntico ao baseline |
| Q06 | P1 | 1.53 | 0.97 | 0.96 | 0.73–1.12 | não conclusivo |
| Q06 | P2 | 1.53 | 1.21 | 1.38 | 0.73–1.12 | ganho consistente nas três rodadas |
| Q06 | P3 | 1.59 | 0.87 | 0.96 | 0.73–1.12 | não conclusivo |
| Q09 | P1 | 0.89 | 0.82 | 0.68 | 0.86–1.00 | plano idêntico ao baseline |
| Q09 | P2 | 0.93 | 0.79 | 0.84 | 0.86–1.00 | plano idêntico ao baseline |
| Q09 | P3 | 0.97 | 0.95 | 0.80 | 0.86–1.00 | plano idêntico ao baseline |
| Q11 | P1 | 1.63 | 1.36 | 1.21 | 0.68–1.18 | ganho consistente nas três rodadas |
| Q11 | P2 | 1.63 | 1.34 | 1.21 | 0.68–1.18 | ganho consistente nas três rodadas |
| Q11 | P3 | 1.07 | 0.95 | 1.09 | 0.68–1.18 | plano idêntico ao baseline |
| Q17 | P1 | 1.35 | 1.22 | 1.38 | 0.65–1.32 | ganho consistente nas três rodadas |
| Q17 | P2 | 1.52 | 1.15 | 1.81 | 0.65–1.32 | não conclusivo |
| Q17 | P3 | 0.96 | 1.14 | 1.30 | 0.65–1.32 | plano idêntico ao baseline |
| Q21 | P1 | 1.50 | 1.23 | 1.26 | 0.83–1.06 | ganho consistente nas três rodadas |
| Q21 | P2 | 1.24 | 1.78 | 1.82 | 0.83–1.06 | não conclusivo |
| Q21 | P3 | 0.82 | 1.04 | 1.08 | 0.83–1.06 | plano idêntico ao baseline |
| Q23 | P1 | 1.97 | 1.35 | 1.01 | 0.91–1.55 | não conclusivo |
| Q23 | P2 | 2.07 | 1.15 | 1.45 | 0.91–1.55 | não conclusivo |
| Q23 | P3 | 2.01 | 1.38 | 1.13 | 0.91–1.55 | não conclusivo |
| Q25 | P1 | 0.99 | 1.80 | 1.22 | 0.82–1.42 | não conclusivo |
| Q25 | P2 | 1.51 | 2.08 | 1.24 | 0.82–1.42 | ganho consistente nas três rodadas |
| Q25 | P3 | 1.61 | 2.24 | 1.08 | 0.82–1.42 | não conclusivo |
| Q27 | P1 | 0.92 | 0.83 | 1.13 | 0.93–1.05 | plano idêntico ao baseline |
| Q27 | P2 | 3.33 | 3.30 | 3.27 | 0.93–1.05 | ganho consistente nas três rodadas |
| Q27 | P3 | 1.09 | 0.80 | 0.83 | 0.93–1.05 | plano idêntico ao baseline |
| Q31 | P1 | 0.92 | 1.01 | 1.33 | 0.99–1.28 | plano idêntico ao baseline |
| Q31 | P2 | 0.87 | 0.86 | 1.39 | 0.99–1.28 | plano idêntico ao baseline |
| Q31 | P3 | 1.04 | 1.09 | 1.31 | 0.99–1.28 | plano idêntico ao baseline |
| Q33 | P1 | 1.38 | 0.80 | 1.14 | 0.83–1.30 | plano idêntico ao baseline |
| Q33 | P2 | 1.33 | 0.91 | 0.58 | 0.83–1.30 | plano idêntico ao baseline |
| Q33 | P3 | 1.57 | 1.01 | 0.99 | 0.83–1.30 | plano idêntico ao baseline |
| Q35 | P1 | 1.10 | 0.88 | 0.97 | 1.15–1.20 | plano idêntico ao baseline |
| Q35 | P2 | 0.95 | 1.04 | 1.30 | 1.15–1.20 | plano idêntico ao baseline |
| Q35 | P3 | 1.13 | 1.03 | 0.94 | 1.15–1.20 | plano idêntico ao baseline |
| Q38 | P1 | 0.97 | 0.97 | 1.09 | 0.82–1.09 | plano idêntico ao baseline |
| Q38 | P2 | 1.03 | 1.00 | 1.04 | 0.82–1.09 | plano idêntico ao baseline |
| Q38 | P3 | 1.15 | 1.36 | 1.23 | 0.82–1.09 | ganho consistente nas três rodadas |
| Q39 | P1 | 1.17 | 0.97 | 0.98 | 0.67–1.22 | não conclusivo |
| Q39 | P2 | 1.41 | 1.20 | 1.44 | 0.67–1.22 | ganho consistente nas três rodadas |
| Q39 | P3 | 1.50 | 2.01 | 2.47 | 0.67–1.22 | ganho consistente nas três rodadas |
| Q40 | P1 | 43.53 | 39.72 | 42.39 | 1.00–1.02 | ganho consistente nas três rodadas |
| Q40 | P2 | 60.03 | 54.40 | 54.90 | 1.00–1.02 | ganho consistente nas três rodadas |
| Q40 | P3 | 61.34 | 58.30 | 54.14 | 1.00–1.02 | ganho consistente nas três rodadas |
| Q46 | P1 | 6.83 | 5.59 | 5.69 | 0.93–0.95 | ganho consistente nas três rodadas |
| Q46 | P2 | 7.12 | 7.19 | 5.79 | 0.93–0.95 | ganho consistente nas três rodadas |
| Q46 | P3 | 5.98 | 5.92 | 7.02 | 0.93–0.95 | ganho consistente nas três rodadas |
| Q48 | P1 | 0.84 | 0.99 | 0.95 | 0.72–1.06 | plano idêntico ao baseline |
| Q48 | P2 | 0.84 | 0.98 | 0.85 | 0.72–1.06 | plano idêntico ao baseline |
| Q48 | P3 | 0.77 | 0.91 | 0.87 | 0.72–1.06 | plano idêntico ao baseline |
| Q49 | P1 | 1.08 | 0.77 | 0.80 | 0.70–1.18 | plano idêntico ao baseline |
| Q49 | P2 | 1.11 | 0.84 | 0.84 | 0.70–1.18 | plano idêntico ao baseline |
| Q49 | P3 | 1.20 | 0.90 | 1.00 | 0.70–1.18 | plano idêntico ao baseline |
| Q50 | P1 | 1.03 | 1.06 | 1.02 | 0.93–1.03 | plano idêntico ao baseline |
| Q50 | P2 | 0.86 | 0.94 | 1.13 | 0.93–1.03 | não conclusivo |
| Q50 | P3 | 1.05 | 1.11 | 1.17 | 0.93–1.03 | não conclusivo |

Resumo dos 60 pares consulta × plano: ganho consistente nas três rodadas: 16; não conclusivo: 13; plano idêntico ao baseline: 31.

## 4. Evidências dos planos de execução (R1)

Índices do plano usados pelo otimizador / criados, buffers lidos (shared hit + read) na 1ª medição e operadores de acesso. Planos completos em JSON: `R1/planos_execucao/` (`*_medicao_1.json` com TIMING OFF e `*_evidencia_timing.json` com tempo por nó). Índices com Index Only Scan tiveram `Heap Fetches = 0` (mapa de visibilidade atualizado pelo VACUUM da carga).

| Consulta | Cenário | Índices usados | Buffers | Operadores |
|---|---|---|---|---|
| Q03 | P1 | 0/1 | 135 | Aggregate → Sort → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) |
| Q03 | P2 | 0/2 | 135 | Aggregate → Sort → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) |
| Q03 | P3 | 0/3 | 135 | Aggregate → Sort → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) |
| Q03 | BASELINE | - | 135 | Aggregate → Sort → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) |
| Q05 | P1 | 0/2 | 246 | Aggregate → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q05 | P2 | 1/3 | 181 | Aggregate → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q05_p2_rev_submetida hf=0) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q05 | P3 | 0/3 | 246 | Aggregate → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q05 | BASELINE | - | 246 | Aggregate → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q06 | P1 | 1/1 | 135 | Sort → Aggregate → Merge Join → Index Scan(pk_instituicao) → Sort → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Bitmap Heap Scan(tbl_submissao) → Bitmap Index Scan(idx_q06_p1_sub_status) |
| Q06 | P2 | 1/1 | 94 | Sort → Aggregate → Merge Join → Index Scan(pk_instituicao) → Sort → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Index Only Scan(idx_q06_p2_sub_aceita hf=0) |
| Q06 | P3 | 1/3 | 94 | Sort → Aggregate → Merge Join → Index Scan(pk_instituicao) → Sort → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Index Only Scan(idx_q06_p3_sub_aceita hf=0) |
| Q06 | BASELINE | - | 179 | Sort → Aggregate → Merge Join → Index Scan(pk_instituicao) → Sort → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_submissao) |
| Q09 | P1 | 0/2 | 814 | Aggregate → Sort → Nested Loop → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Index Scan(pk_instituicao) |
| Q09 | P2 | 0/3 | 814 | Aggregate → Sort → Nested Loop → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Index Scan(pk_instituicao) |
| Q09 | P3 | 0/3 | 814 | Aggregate → Sort → Nested Loop → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Index Scan(pk_instituicao) |
| Q09 | BASELINE | - | 814 | Aggregate → Sort → Nested Loop → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_escreve) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Index Scan(pk_instituicao) |
| Q11 | P1 | 1/1 | 799 | Aggregate → Nested Loop → Hash Join → Seq Scan(tbl_comite) → Index Only Scan(idx_q11_p1_atrib_recusada hf=0) → Index Scan(pk_pessoa) |
| Q11 | P2 | 1/1 | 801 | Aggregate → Nested Loop → Hash Join → Seq Scan(tbl_comite) → Index Only Scan(idx_q11_p2_atrib_status_rev hf=0) → Index Scan(pk_pessoa) |
| Q11 | P3 | 0/2 | 861 | Aggregate → Nested Loop → Hash Join → Seq Scan(tbl_comite) → Seq Scan(tbl_atribuicao_revisao) → Index Scan(pk_pessoa) |
| Q11 | BASELINE | - | 861 | Aggregate → Nested Loop → Hash Join → Seq Scan(tbl_comite) → Seq Scan(tbl_atribuicao_revisao) → Index Scan(pk_pessoa) |
| Q17 | P1 | 1/2 | 202 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Bitmap Heap Scan(tbl_revisao) → Bitmap Index Scan(idx_q17_p1_rev_recomendacao) |
| Q17 | P2 | 1/1 | 164 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q17_p2_rev_aceitar hf=0) |
| Q17 | P3 | 0/3 | 241 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) |
| Q17 | BASELINE | - | 241 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) |
| Q21 | P1 | 1/2 | 123 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Merge Join → Index Scan(pk_submissao) → Sort → Bitmap Heap Scan(tbl_atribuicao_revisao) → Bitmap Index Scan(idx_q21_p1_atrib_origem) |
| Q21 | P2 | 1/2 | 61 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Merge Join → Index Scan(pk_submissao) → Index Only Scan(idx_q21_p2_atrib_auto hf=0) |
| Q21 | P3 | 0/2 | 121 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Merge Join → Index Scan(pk_submissao) → Sort → Seq Scan(tbl_atribuicao_revisao) |
| Q21 | BASELINE | - | 121 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Merge Join → Index Scan(pk_submissao) → Sort → Seq Scan(tbl_atribuicao_revisao) |
| Q23 | P1 | 1/1 | 123 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Bitmap Heap Scan(tbl_versao_submissao) → Bitmap Index Scan(idx_q23_p1_versao_tipo) |
| Q23 | P2 | 1/1 | 96 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Index Only Scan(idx_q23_p2_versao_docadic hf=0) |
| Q23 | P3 | 1/2 | 98 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Index Only Scan(idx_q23_p3_versao_tipo_sub hf=0) |
| Q23 | BASELINE | - | 197 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_submissao) → Seq Scan(tbl_versao_submissao) |
| Q25 | P1 | 1/1 | 203 | Aggregate → Merge Join → Index Scan(pk_submissao) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Bitmap Heap Scan(tbl_revisao) → Bitmap Index Scan(idx_q25_p1_rev_nota) |
| Q25 | P2 | 1/1 | 125 | Aggregate → Merge Join → Index Scan(pk_submissao) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q25_p2_rev_sem_nota hf=0) |
| Q25 | P3 | 2/3 | 91 | Aggregate → Merge Join → Index Only Scan(idx_q25_p3_sub_titulo hf=0) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q25_p3_rev_sem_nota hf=0) |
| Q25 | BASELINE | - | 200 | Aggregate → Merge Join → Index Scan(pk_submissao) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) |
| Q27 | P1 | 0/2 | 208 | Aggregate → Hash Join → Seq Scan(tbl_edicao) → Hash Join → Seq Scan(tbl_submissao) → Seq Scan(tbl_trilha) |
| Q27 | P2 | 2/2 | 228 | Aggregate → Merge Join → Nested Loop → Index Scan(pk_trilha) → Index Only Scan(idx_q27_p2_edicao_nr_cob hf=0) → Index Only Scan(idx_q27_p2_sub_trilha_reg hf=0) |
| Q27 | P3 | 0/1 | 208 | Aggregate → Hash Join → Seq Scan(tbl_edicao) → Hash Join → Seq Scan(tbl_submissao) → Seq Scan(tbl_trilha) |
| Q27 | BASELINE | - | 208 | Aggregate → Hash Join → Seq Scan(tbl_edicao) → Hash Join → Seq Scan(tbl_submissao) → Seq Scan(tbl_trilha) |
| Q31 | P1 | 0/2 | 227 | Aggregate → Aggregate → Aggregate → Seq Scan(tbl_atribuicao_revisao) → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q31 | P2 | 0/1 | 227 | Aggregate → Aggregate → Aggregate → Seq Scan(tbl_atribuicao_revisao) → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q31 | P3 | 0/3 | 227 | Aggregate → Aggregate → Aggregate → Seq Scan(tbl_atribuicao_revisao) → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q31 | BASELINE | - | 227 | Aggregate → Aggregate → Aggregate → Seq Scan(tbl_atribuicao_revisao) → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q33 | P1 | 0/1 | 158 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) |
| Q33 | P2 | 0/2 | 158 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) |
| Q33 | P3 | 0/2 | 158 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) |
| Q33 | BASELINE | - | 158 | Aggregate → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) |
| Q35 | P1 | 0/1 | 237 | Aggregate → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_submissao) |
| Q35 | P2 | 0/1 | 237 | Aggregate → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_submissao) |
| Q35 | P3 | 0/2 | 237 | Aggregate → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_submissao) |
| Q35 | BASELINE | - | 237 | Aggregate → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_submissao) |
| Q38 | P1 | 0/1 | 627 | WindowAgg → Sort → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_comite) → Hash Join → Nested Loop → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Memoize → Index Scan(pk_trilha) → Seq Scan(tbl_revisao) |
| Q38 | P2 | 0/2 | 627 | WindowAgg → Sort → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_comite) → Hash Join → Nested Loop → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Memoize → Index Scan(pk_trilha) → Seq Scan(tbl_revisao) |
| Q38 | P3 | 1/3 | 272 | WindowAgg → Sort → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_comite) → Hash Join → Merge Join → Index Scan(pk_trilha) → Index Only Scan(idx_q38_p3_sub_trilha_cob hf=0) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) |
| Q38 | BASELINE | - | 627 | WindowAgg → Sort → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_comite) → Hash Join → Nested Loop → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Memoize → Index Scan(pk_trilha) → Seq Scan(tbl_revisao) |
| Q39 | P1 | 1/1 | 116 | WindowAgg → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Index Only Scan(idx_q39_p1_versao_sub_tipo hf=0) → Seq Scan(tbl_submissao) |
| Q39 | P2 | 1/1 | 99 | WindowAgg → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Index Only Scan(idx_q39_p2_versao_final hf=0) → Seq Scan(tbl_submissao) |
| Q39 | P3 | 2/2 | 19 | WindowAgg → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Index Only Scan(idx_q39_p3_versao_final hf=0) → Index Only Scan(idx_q39_p3_sub_aceita hf=0) |
| Q39 | BASELINE | - | 197 | WindowAgg → Merge Join → Index Scan(pk_trilha) → Sort → Hash Join → Seq Scan(tbl_versao_submissao) → Seq Scan(tbl_submissao) |
| Q40 | P1 | 3/3 | 40344 | Nested Loop → Seq Scan(tbl_topico) → Memoize → Index Scan(pk_trilha) → Aggregate → Index Only Scan(idx_q40_p1_aborda_topico hf=0) → Aggregate → Sort → Nested Loop → Bitmap Heap Scan(tabela_imp_tem_interesse) → Bitmap Index Scan(idx_q40_p1_interesse_topico) → Index Scan(idx_q40_p1_comite_pessoa) |
| Q40 | P2 | 3/3 | 35363 | Nested Loop → Seq Scan(tbl_topico) → Memoize → Index Scan(pk_trilha) → Aggregate → Index Only Scan(idx_q40_p2_aborda_topico hf=0) → Aggregate → Nested Loop → Index Only Scan(idx_q40_p2_interesse_top_pess hf=0) → Index Scan(idx_q40_p2_comite_pessoa) |
| Q40 | P3 | 3/4 | 35363 | Nested Loop → Seq Scan(tbl_topico) → Memoize → Index Scan(pk_trilha) → Aggregate → Index Only Scan(idx_q40_p3_aborda_topico hf=0) → Aggregate → Nested Loop → Index Only Scan(idx_q40_p3_interesse_top_pess hf=0) → Index Scan(idx_q40_p3_comite_pessoa) |
| Q40 | BASELINE | - | 315343 | Nested Loop → Seq Scan(tbl_topico) → Memoize → Index Scan(pk_trilha) → Aggregate → Seq Scan(tbl_aborda) → Aggregate → Sort → Nested Loop → Seq Scan(tabela_imp_tem_interesse) → Index Scan(uq_comite_trilha_pessoa_funcao) |
| Q46 | P1 | 1/1 | 21146 | WindowAgg → Sort → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Seq Scan(tbl_revisao) → Nested Loop → Nested Loop → Index Scan(idx_q46_p1_sub_trilha_status) → Bitmap Heap Scan(tbl_atribuicao_revisao) → Bitmap Index Scan(uq_atribuicao_sub_revisor_rodada) → Index Scan(uq_revisao_atribuicao) |
| Q46 | P2 | 2/2 | 19392 | WindowAgg → Sort → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q46_p2_sub_aceita hf=0) → Seq Scan(tbl_revisao) → Nested Loop → Nested Loop → Index Only Scan(idx_q46_p2_sub_rejeitada hf=0) → Bitmap Heap Scan(tbl_atribuicao_revisao) → Bitmap Index Scan(uq_atribuicao_sub_revisor_rodada) → Index Scan(uq_revisao_atribuicao) |
| Q46 | P3 | 2/2 | 17988 | WindowAgg → Sort → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Seq Scan(tbl_revisao) → Nested Loop → Nested Loop → Index Scan(idx_q46_p3_sub_trilha_status) → Bitmap Heap Scan(tbl_atribuicao_revisao) → Bitmap Index Scan(uq_atribuicao_sub_revisor_rodada) → Index Only Scan(idx_q46_p3_rev_atrib_nota hf=0) |
| Q46 | BASELINE | - | 34629 | WindowAgg → Sort → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_submissao) → Seq Scan(tbl_revisao) → Nested Loop → Nested Loop → Seq Scan(tbl_submissao) → Bitmap Heap Scan(tbl_atribuicao_revisao) → Bitmap Index Scan(uq_atribuicao_sub_revisor_rodada) → Index Scan(uq_revisao_atribuicao) |
| Q48 | P1 | 0/1 | 426 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_submissao) → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) |
| Q48 | P2 | 0/3 | 426 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_submissao) → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) |
| Q48 | P3 | 0/3 | 426 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_submissao) → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) |
| Q48 | BASELINE | - | 426 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_submissao) → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_pessoa) → Hash Join → Seq Scan(tbl_vinculo_institucional) → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_comite) |
| Q49 | P1 | 0/2 | 225 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) → Seq Scan(tbl_submissao) |
| Q49 | P2 | 0/3 | 225 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) → Seq Scan(tbl_submissao) |
| Q49 | P3 | 0/4 | 225 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) → Seq Scan(tbl_submissao) |
| Q49 | BASELINE | - | 225 | Aggregate → Sort → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_escreve) → Seq Scan(tbl_vinculo_institucional) → Seq Scan(tbl_instituicao) → Seq Scan(tbl_submissao) |
| Q50 | P1 | 0/2 | 393 | Aggregate → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Aggregate → WindowAgg → Sort → Aggregate → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q50 | P2 | 1/2 | 328 | Aggregate → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Aggregate → WindowAgg → Sort → Aggregate → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q50_p2_rev_sub_nota hf=0) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q50 | P3 | 1/4 | 328 | Aggregate → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Aggregate → WindowAgg → Sort → Aggregate → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Index Only Scan(idx_q50_p3_rev_sub_nota hf=0) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |
| Q50 | BASELINE | - | 393 | Aggregate → Hash Join → Hash Join → Hash Join → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Aggregate → WindowAgg → Sort → Aggregate → Hash Join → Seq Scan(tbl_atribuicao_revisao) → Seq Scan(tbl_revisao) → Seq Scan(tbl_comite) → Seq Scan(tbl_pessoa) |

## 5. Interpretação por consulta

- **Q03** – Nenhum índice foi usado em P1–P3: sem filtro, o otimizador mantém Seq Scan + Hash Join nas três tabelas (135 buffers em todos os cenários). S entre 0,85–1,21: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q05** – Filtro pouco seletivo (82%). P1 e P3 não alteram o plano; P2 troca o Seq Scan de revisão por Index Only Scan no índice parcial das SUBMETIDA (buffers 246 → 181), mas o tempo quase não muda (S de P2: 0,75–1,06; não conclusivo): o custo dominante são as junções hash sobre ~4.000 linhas.
- **Q06** – P1 usa Bitmap Scan no status; P2 e P3 usam Index Only Scan no índice parcial das ACEITA (179 → 94 buffers). S de P2: 1,21–1,53 (ganho consistente nas três rodadas); S de P3: 0,87–1,59 (não conclusivo).
- **Q09** – Plano idêntico ao baseline nos três planos (Seq Scans e Hash Joins sobre todas as linhas; o vínculo vigente na data da atribuição é filtrado na própria junção). S entre 0,68–0,97: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q11** – Filtro seletivo (5%). P1 (parcial com INCLUDE) e P2 (composto status + revisor) substituem o Seq Scan com filtro por Index Only Scan nas 250 entradas (S: P1 1,21–1,63, ganho consistente nas três rodadas; P2 1,21–1,63, ganho consistente nas três rodadas). A leitura evitada é de apenas ~60 páginas e o custo restante (junções, 250 buscas na PK de pessoa) domina. P3 não é usado.
- **Q17** – P1 usa Bitmap Scan em recomendação e P2 o índice parcial espelhando o predicado (Index Only Scan, 241 → 164 buffers); P3 não é usado. S de P1/P2: 1,15–1,81 (P1 ganho consistente nas três rodadas; P2 não conclusivo).
- **Q21** – P1 (Bitmap Scan na origem) e P2 (índice parcial das AUTOMATICA por ce_submissao) reduzem a leitura de atribuições; P2 entrega as 500 linhas já ordenadas e elimina o Sort (121 → 61 buffers). S: P1 1,23–1,50 (ganho consistente nas três rodadas); P2 1,24–1,82 (não conclusivo). P3 não é escolhido.
- **Q23** – P1 (Bitmap) e P2/P3 (Index Only Scan, 197 → ~97 buffers) leem só 5% da maior tabela. S: P1 1,01–1,97 (não conclusivo); P2 1,15–2,07 (não conclusivo); P3 1,13–2,01 (não conclusivo).
- **Q25** – P2 usa o parcial `nota_geral IS NULL` (Index Only Scan, 200 → 125 buffers); P3 acrescenta cobertura do título (91 buffers). S: P1 0,99–1,80 (não conclusivo); P2 1,24–2,08 (ganho consistente nas três rodadas); P3 1,08–2,24 (não conclusivo).
- **Q27** – Só P2 muda o plano: o índice composto (ce_trilha, dt_registro) é percorrido em ordem (Index Only Scan, 27 buffers em vez das 90 páginas da tabela) e unido por Merge Join à trilha; S de 3,27–3,33 (ganho consistente nas três rodadas). P1 (dt_registro) e P3 (BRIN em dt_registro) não são usados: a faixa depende do prazo de cada trilha, logo um índice apenas na data não restringe a busca.
- **Q31** – Plano idêntico ao baseline nos três planos: 92% das atribuições são ativas e todas são agregadas duas vezes; Seq Scan + HashAggregate continua mais barato que os índices parciais. S entre 0,86–1,39: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q33** – Plano idêntico ao baseline nos três planos (o índice parcial cobre 92% da tabela). S entre 0,58–1,57: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q35** – Plano idêntico ao baseline nos três planos (82% das revisões). S entre 0,88–1,30: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q38** – P3 cobre a cadeia trilha → submissão: o Nested Loop com Memoize dá lugar a Merge Join com Index Only Scan (627 → 272 buffers); S de 1,15–1,36 (ganho consistente nas três rodadas). P1 e P2 não alteram o plano.
- **Q39** – P3 combina o parcial das versões FINAL com o parcial de cobertura das submissões ACEITA: dois Index Only Scans (197 → 19 buffers); S de 1,50–2,47 (ganho consistente nas três rodadas). P1 (composto submissão + tipo): 0,97–1,17 (não conclusivo); P2: 1,20–1,44 (ganho consistente nas três rodadas).
- **Q40** – Maior ganho da suíte. No baseline, as duas subconsultas correlacionadas fazem Seq Scan para cada um dos 5.000 tópicos (~300 mil buffers por execução). Com índice em ce_topico, cada execução vira busca em B-tree: P1 39,72–43,53×; P2 e P3 (composto ce_topico, ce_pessoa, Index Only Scan) 54,14–61,34×. O índice extra de P3 em tbl_topico não é usado, por isso P2 ≈ P3.
- **Q46** – A subconsulta `< ANY` é executada uma vez por parecer de trabalho aceito; no baseline cada execução faz Seq Scan em tbl_submissao. Os três planos indexam a trilha/status das submissões (composto ou parcial) e reduzem cada execução a uma busca por índice: S de 5,59–7,19.
- **Q48** – Plano idêntico ao baseline nos três planos: o EXISTS vira semijunção hash sobre todas as linhas, e os índices de cobertura não são escolhidos. S entre 0,77–0,99: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q49** – Plano idêntico ao baseline nos três planos (sem filtro; leitura completa de quatro tabelas). S entre 0,77–1,20: diferença compatível com a variabilidade experimental, sem evidência de ganho atribuível aos índices.
- **Q50** – P2 e P3 usam o índice parcial das revisões SUBMETIDA com nota (Index Only Scan), mas a agregação e o RANK sobre ~2.500 médias continuam. S: P2 0,86–1,13 (não conclusivo); P3 1,05–1,17 (não conclusivo). P1 não altera o plano.

## 6. Planos globais (análise complementar)

G1, G2 e G3 criam de uma só vez todos os índices da estratégia (19, 34 e 42 índices) e medem as 20 consultas com todos presentes, como numa implantação real. Métricas por rodada:

| Rodada | Plano | Speedup médio ± dp | Média geométrica | Mediana | Beneficiadas | Prejudicadas |
|---|---|---|---|---|---|---|
| R1 | G1 | 3.508 ± 9.399 | 1.430 | 1.239 | 12 | 8 |
| R1 | G2 | 4.545 ± 12.111 | 1.738 | 1.342 | 16 | 4 |
| R1 | G3 | 4.374 ± 12.334 | 1.536 | 1.154 | 13 | 7 |
| R2 | G1 | 3.430 ± 9.182 | 1.397 | 1.115 | 15 | 5 |
| R2 | G2 | 4.324 ± 11.558 | 1.654 | 1.248 | 17 | 3 |
| R2 | G3 | 4.122 ± 11.628 | 1.392 | 1.045 | 11 | 9 |
| R3 | G1 | 3.330 ± 8.722 | 1.391 | 1.137 | 12 | 8 |
| R3 | G2 | 4.552 ± 12.431 | 1.636 | 1.256 | 16 | 4 |
| R3 | G3 | 4.538 ± 13.147 | 1.504 | 1.221 | 15 | 5 |

Os planos globais reproduzem os grandes ganhos de Q40 e Q46 (os índices responsáveis estão presentes). Maior média geométrica: G2 (R1), G2 (R2), G2 (R3). Como os índices de uma consulta podem servir a outra, os planos globais não isolam o efeito de cada índice e por isso não substituem os experimentos principais.

## 7. Ameaças à validade

- **Escala:** tabelas de 5.000 linhas (28–103 páginas) cabem em memória; a maioria das consultas leva 1–10 ms, faixa em que a variação do sistema (agendamento entre núcleos P e E da CPU híbrida, WSL2/Docker Desktop, sincronização do OneDrive, containers de outro projeto) é da mesma ordem dos efeitos dos índices.
- **Variação entre execuções:** o desvio padrão dentro de um cenário subestima a variação entre cenários executados em momentos diferentes (ver o baseline de controle).
- **Inferência:** o teste de Welch e o IC95% são exploratórios. As 20 execuções de um cenário são consecutivas e não totalmente independentes (estado de cache, frequência da CPU, agendamento), e há 60 comparações por rodada sem correção para comparações múltiplas. Por isso o veredito combina as três réplicas com a forma do plano, e as métricas principais continuam sendo o speedup médio e o desvio padrão.
- **Cache quente:** após o aquecimento, todas as páginas estão em `shared_buffers` (shared read = 0); os resultados não representam leitura de disco. Não é possível limpar o cache do sistema operacional pelo pgAdmin.
- **Medição:** `EXPLAIN ANALYZE` mede só o executor no servidor (sem planejamento, rede e envio das linhas ao cliente); TIMING OFF reduz, mas não elimina, a sobrecarga de instrumentação.
- **Dados sintéticos:** distribuições determinísticas (fórmulas modulares) podem favorecer correlações que não ocorrem em dados reais (ex.: subestimativas de cardinalidade em Q09 e Q49).
