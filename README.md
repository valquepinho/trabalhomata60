# ScienceReview – Marco 2 (MATA60 – Bancos de Dados, UFBA)

Grupo: Thiago de Oliveira Menezes Dias, Valque Pinho dos Santos Junior, Vinicius Schedler,
Vitor Renato Santos dos Santos.

Relatório: `Relatorio_Final.pdf` (versão editável: `Relatorio_Final.docx`).

## Mapa da entrega e rubricas do barema

| Rubrica | Onde está |
|---|---|
| P1.Q1 – plano de readequação/normalização fundamentado e associado aos requisitos | `normalizacao/plano_normalizacao.md`; relatório §2 |
| P1.Q2 – novas modelagens conceitual e lógica | `modelagens/` (SVG/PDF/PNG + fonte `gerar_diagramas.py`); relatório §3.2 |
| P1.Q3 – banco corrigido e populado | `banco/01_schema.sql`, `banco/02_povoamento.sql`, `banco/02b_vacuum_analyze.sql`, `banco/03_validacao.sql`, `banco/04_testes_integridade.sql`; relatório §3 |
| P2.Q1/Q2 – 30 intermediárias + 20 avançadas com requisitos e justificativa | `consultas/consultas_50.sql`, `consultas/catalogo_consultas.md`, `consultas/testes_semanticos.sql`; relatório §4 e Anexo A |
| P3.Q1 – 20 selecionadas (10+10), complexidade, 3 planos | `indexacao/complexidade_20_consultas.md`, `indexacao/planos_indexacao.sql`; relatório §5–6 e Anexo B |
| P3.Q2 – baseline e planos, cada consulta ≥ 20 vezes | `experimentos/01`–`04`; medições brutas em `resultados/R1/medicoes_brutas.csv` |
| P3.Q3 – speedup médio e desvio padrão | `experimentos/06_consolidar_resultados.sql`; `resultados/analise_resultados.md`; relatório §8–9 |

## Como reproduzir (somente PostgreSQL 12+ e pgAdmin; testado no PostgreSQL 16.16)

1. Criar o banco `sciencereview_3fn` (UTF8) e abrir o Query Tool (Auto commit ligado, padrão do pgAdmin).
2. Executar `banco/01_schema.sql` e `banco/02_povoamento.sql` (17 tabelas × 5.000 linhas = 85.000).
   Opcionais, neste ponto: `banco/03_validacao.sql` (todas as violações devem ser 0), `banco/04_testes_integridade.sql`
   (14 testes) e `consultas/testes_semanticos.sql` (13 casos que demonstram as correções de Q09, Q30, Q34, Q40, Q41,
   Q48 e Q50) – todos com ok = true; os testes não gravam nada, mas as operações desfeitas deixam versões mortas de
   linhas, por isso devem vir antes do passo seguinte.
3. Executar `banco/02b_vacuum_analyze.sql` (isoladamente). Consultas: `consultas/consultas_50.sql`.
   Cada arquivo pode ser executado inteiro (F5) no Query Tool.
4. Experimentos, um arquivo por vez e nesta ordem:
   `experimentos/00_preparar_benchmark.sql` → `01_baseline.sql` → `02_plano1.sql` → `03_plano2.sql` → `04_plano3.sql`
   → `06_consolidar_resultados.sql`. Complementares (opcionais): `05_planos_globais_complementar.sql`,
   `07_baseline_controle_complementar.sql`.
   Cada cenário mede as 20 consultas com 1 aquecimento + 20 repetições (`EXPLAIN (ANALYZE, BUFFERS, TIMING OFF,
   FORMAT JSON)`); nos planos, cria apenas os índices da consulta em teste, verifica o isolamento e remove os
   índices antes da próxima consulta. Duração: ~1 min no baseline, segundos nos planos.
5. Cada cenário é uma única transação: se falhar, nada fica pela metade. Por segurança, `experimentos/99_recuperacao.sql`
   remove qualquer índice experimental remanescente; depois basta repetir o cenário (as medições são substituídas).

Os resultados ficam nas tabelas/visões do esquema `bench` (`bench.medicao`, `bench.vw_resumo`, `bench.vw_speedup`,
`bench.vw_speedup_plano`, `bench.vw_melhor_plano`, `bench.vw_uso_indices`), exportáveis para CSV pelo pgAdmin.
`bench.vw_melhor_plano` indica o melhor cenário **observado** (menor tempo médio, com o baseline concorrendo) e,
separadamente, o melhor plano indexado; menor média não significa superioridade estatisticamente demonstrada
(o teste de Welch e o IC95% são exploratórios).

## Resultados entregues

- `resultados/R1/` – execução oficial; `R2/`, `R3/` – réplicas independentes (banco recriado do zero). Cada pasta:
  `medicoes_brutas.csv` (cenário, consulta, repetição, tempo em ms sem arredondamento, buffers…), resumos e speedups
  (CSV exportados das visões), `planos_execucao/*.json`, índices presentes durante cada medição, ambiente e `logs/`.
- `resultados/consolidado_*.csv`, `resultados/graficos/`, `resultados/analise_resultados.md`.

## Observações

- SQL com recursos específicos do PostgreSQL (INCLUDE, índices parciais/BRIN/por expressão, PL/pgSQL,
  `generate_series`, `EXPLAIN FORMAT JSON`); não é SQL ANSI estrito.
- Os tempos dependem da máquina; os efeitos grandes (Q40, Q46, Q27-P2, Q39-P3…) e os casos em que o otimizador não
  usa os índices devem se repetir. Ver ameaças à validade no relatório (§9).
- Requisitos (RF) conforme numeração do relatório do grupo; o documento de requisitos do Marco 1 não acompanha esta pasta.
