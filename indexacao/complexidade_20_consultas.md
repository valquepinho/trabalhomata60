# Seleção e complexidade das 20 consultas otimizadas – ScienceReview (Marco 2)

## 1. Critérios de seleção (10 intermediárias + 10 avançadas)

As 20 consultas são as selecionadas pelo grupo (Q03, Q05, Q06, Q09, Q11, Q17, Q21, Q23, Q25, Q27;
Q31, Q33, Q35, Q38, Q39, Q40, Q46, Q48, Q49, Q50), mantidas após validação semântica e corrigidas quando
necessário (ver `../consultas/catalogo_consultas.md`). Critérios:
1. **Requisitos nucleares** – revisão e governança: conflitos de interesse (Q09, Q48), carga e engajamento
   do comitê (Q05, Q11, Q31, Q33), prazos (Q27, Q38), qualidade e consistência das avaliações (Q17, Q25,
   Q35, Q46, Q50), versões (Q23, Q39), cobertura temática (Q40) e indicadores institucionais (Q03, Q06, Q49).
2. **Diversidade de padrões de acesso** – filtros por igualdade muito ou pouco seletivos, faixa temporal,
   IS NULL, LEFT JOIN com HAVING, anti-junção (NOT EXISTS), semijunção (EXISTS), subconsulta escalar
   correlacionada, comparação quantificada (< ANY), CTE com janela (RANK, COUNT OVER).
3. **Potencial de estudo de indexação** – FKs sem índice automático (o PostgreSQL só indexa PK/UNIQUE),
   filtros sem índice, subconsultas executadas repetidamente e ordenações.

## 2. Hipóteses usadas na análise de complexidade

- n = 5.000 linhas por tabela (28 a 103 páginas de 8 KB; banco de ≈ 22 MB, inteiramente em `shared_buffers`
  após o aquecimento – custo dominado por CPU, não por E/S).
- Custos assintóticos esperados dos operadores do PostgreSQL: varredura sequencial O(n); Hash Join
  O(|R| + |S|) com tabela hash na memória (`work_mem` = 4 MB basta para todas as consultas); Nested Loop
  com índice O(|externa| · log|interna|); Merge Join O(|R| + |S|) mais as ordenações O(k log k);
  HashAggregate O(k); GroupAggregate exige entrada ordenada; subconsulta correlacionada (SubPlan)
  O(|externa| · custo da interna).
- As cardinalidades e seletividades abaixo foram medidas no banco populado (`02_povoamento.sql`).
  "Plano baseline" = plano efetivamente escolhido pelo otimizador sem índices de otimização (R1).
- O otimizador é baseado em custo: com tabelas pequenas ele frequentemente prefere Seq Scan + Hash Join
  mesmo existindo índice; o comportamento "esperado com índices" abaixo é hipótese, e o efetivamente
  observado está em `../resultados/analise_resultados.md`.

## 3. Descrição individual

Legenda: **J** = junções; **Sel.** = seletividade do filtro principal; **Agr./Ord.** = agregações e
ordenações; **Gargalo** = operação dominante no baseline.

### Intermediárias

**Q03 – Autores distintos por instituição.** J: 2 (escreve → vínculo pela FK ce_vinculo → instituição),
equijunções. Sem filtro: lê 5.000 autorias (4.500 com vínculo). Agr.: COUNT(DISTINCT) por instituição
(250 grupos) – exige ordenação por grupo (GroupAggregate após Sort de 4.500 linhas). Plano baseline:
Seq Scan ×3 + 2 Hash Join + Sort + GroupAggregate. Custo ≈ O(n) + O(n log n) do Sort. Gargalo: ler as três
tabelas inteiras e ordenar. Com índices: como não há filtro, índices em ce_vinculo só ajudariam via
Index Only Scan ordenado; a expectativa é ganho pequeno ou nulo.

**Q05 – Revisões concluídas por revisor.** J: 3 (pessoa–comitê–atribuição–revisão). Sel.: status SUBMETIDA
= 82% das revisões (baixa seletividade). Agr.: COUNT por pessoa (2.267 grupos, HashAggregate). Plano
baseline: 4 Seq Scan + 3 Hash Join, O(n). Gargalo: construção das tabelas hash. Com índices: filtro pouco
seletivo e junções que leem quase tudo → Seq Scan continua mais barato; um índice parcial de cobertura em
revisão pode substituir a leitura do heap (Index Only Scan), com ganho limitado.

**Q06 – Instituições com mais trabalhos aceitos.** J: 3. Sel.: ACEITA = 1.004/5.000 (20%). Agr.: COUNT(DISTINCT)
por instituição + ORDER BY do total (dois Sorts). Plano baseline: Seq Scans + Hash Joins + Merge Join com
pk_instituicao + Incremental Sort. Gargalo: varrer `tbl_submissao` (90 páginas) para obter 20%. Com índices:
índice (parcial) no status reduz a leitura de submissões; o restante do plano não muda.

**Q09 – Conflitos potenciais por instituição.** J: 5 (6 referências, duas a `tbl_vinculo_institucional`;
a do revisor com filtro de período – vínculo vigente na data da atribuição).
Filtro de junção entre as duas instituições (vi_rev.ce_instituicao = vi_aut.ce_instituicao), seletivo:
157 instituições/≈ 5% das atribuições. Agr.: COUNT(DISTINCT) (Sort + GroupAggregate). Plano baseline: 6
leituras sequenciais, 4 Hash Joins e um Nested Loop com pk_instituicao; estimativa do otimizador de 16 linhas
contra 157 reais (subestimativa por correlação entre colunas). Custo O(n) por junção. Gargalo: as cinco
tabelas hash sobre conjuntos de 4.500–5.000 linhas. Com índices: só ajudam se o plano passar a Nested Loop
dirigido por índice, o que é improvável quando todas as linhas participam.

**Q11 – Convites recusados por pessoa.** J: 2. Sel.: RECUSADA = 250/5.000 (5%, alta seletividade). Agr.:
HashAggregate (250 grupos). Plano baseline: Seq Scan em atribuição com filtro, Hash Join com comitê,
Nested Loop com pk_pessoa. Gargalo: varrer `tbl_atribuicao_revisao` (64 páginas) para 5% das linhas. Com
índices: índice parcial/composto no status permite ler só as 250 entradas (Index Only Scan) – maior
benefício esperado entre as intermediárias.

**Q17 – Pareceres com recomendação ACEITAR por trilha.** J: 3 (trilha–submissão–atribuição–revisão).
Sel.: ACEITAR e SUBMETIDA = 990/5.000 (19,8%). Agr.: COUNT por trilha (97 grupos, GroupAggregate após
Merge Join com pk_trilha). Gargalo: Seq Scan em revisão e as junções hash. Com índices: índice parcial
espelhando o predicado → Index Only Scan nas 990 entradas; ganho moderado esperado.

**Q21 – Atribuições automáticas por trilha.** J: 2. Sel.: AUTOMATICA = 500/5.000 (10%). Agr.: COUNT por
trilha. Plano baseline: Seq Scan + Sort + Merge Join com pk_submissao + Merge Join com pk_trilha +
GroupAggregate. Gargalo: varredura completa de atribuição e o Sort. Com índices: índice parcial por
ce_submissao para AUTOMATICA entrega as 500 linhas já ordenadas, eliminando o Sort.

**Q23 – Documentos adicionais por submissão.** J: 2. Sel.: DOCUMENTO_ADICIONAL = 250/5.000 (5%). Agr.: COUNT
por submissão (250 grupos). Gargalo: Seq Scan na maior tabela (`tbl_versao_submissao`, 103 páginas). Com
índices: índice simples/parcial em tp_versao reduz a leitura a ~5% das páginas de índice.

**Q25 – Submissões com pareceres sem nota.** J: 2. Sel.: nota nula e não cancelada = 500/5.000 (10%; IS NULL
é indexável em B-tree no PostgreSQL). Agr.: COUNT por submissão (GroupAggregate após Merge Join com
pk_submissao e Sort). Gargalo: Seq Scan em revisão. Com índices: índice parcial `WHERE nota_geral IS NULL`
com INCLUDE do status → Index Only Scan.

**Q27 – Submissões no dia do prazo por trilha.** J: 2. Filtro de faixa dependente de coluna de outra tabela
(`s.dt_registro` entre `t.dt_fim_submissoes` e +1 dia): não é sargável isoladamente; seletividade 10%
(500 linhas). Agr.: HashAggregate por trilha. Plano baseline: 3 Seq Scans + 2 Hash Joins, filtro aplicado
após a junção. Gargalo: a junção completa submissão×trilha (5.000 linhas) antes do filtro. Com índices:
índice composto (ce_trilha, dt_registro) permite Nested Loop por trilha com busca por faixa (O(97 · log n));
um índice simples ou BRIN só em dt_registro não serve, pois o limite da faixa varia por trilha.

### Avançadas

**Q31 – Revisores com carga acima da média global.** J: 2 na consulta externa + 1 subconsulta não
correlacionada (InitPlan, executada uma vez) com agregação aninhada. Sel.: atribuições ativas = 92%.
Agr.: HashAggregate externo (1.817 grupos no HAVING), HashAggregate + AVG na subconsulta. Custo O(n) duas
vezes sobre `tbl_atribuicao_revisao`. Gargalo: as duas agregações completas. Com índices: o filtro é pouco
seletivo e todas as linhas são agregadas → Seq Scan + HashAggregate continua competitivo; ganho esperado
pequeno.

**Q33 – Submissões com falta de revisores.** J: 2, sendo uma LEFT JOIN com filtro no ON. Sel.: EM_REVISAO
= 1.128 (22,6%). Agr.: COUNT por submissão + HAVING comparando com coluna da trilha (835 resultados). Plano
baseline: Seq Scans, Hash Join (LEFT) e Merge Join com pk_trilha. Gargalo: ler todas as atribuições
(92% ativas). Com índices: o índice parcial em atribuições ativas cobre 92% da tabela – praticamente o
mesmo volume; ganho esperado nulo.

**Q35 – Divergência de notas.** J: 2. Sel.: SUBMETIDA = 82%. Agr.: MAX, MIN e COUNT por submissão
(HashAggregate, 2.500 grupos candidatos, 1.032 no resultado). Custo O(n). Gargalo: agregação de 4.100
pareceres. Com índices: índice de cobertura com a nota permitiria Index Only Scan, mas com 82% das linhas
o Seq Scan tende a ser escolhido.

**Q38 – Pareceres entregues após o prazo.** J: 5 (6 tabelas). Filtro dependente de coluna de outra tabela
(dt_submissao ≥ dt_fim_revisoes + 1 dia), 333 linhas (8%). WINDOW: COUNT() OVER (PARTITION BY trilha) exige
Sort por trilha. Plano baseline: Hash Joins, Nested Loop com Memoize + pk_trilha (o filtro só pode ser
avaliado após unir revisão e trilha), Sort + WindowAgg. Gargalo: unir as 5.000 revisões às trilhas antes de
filtrar. Com índices: cobertura da cadeia trilha → submissão pode trocar o Nested Loop por Merge Join
ordenado e reduzir buffers.

**Q39 – Aceitos sem versão final.** J: 1 + anti-junção (NOT EXISTS). Sel.: ACEITA = 20%; versões FINAL = 861
(17%). WINDOW: COUNT OVER trilha (Sort). Plano baseline: o NOT EXISTS é transformado em Hash Right Anti Join sobre
um Seq Scan completo de `tbl_versao_submissao` (103 páginas). Custo O(n). Gargalo: ler todas as versões
para obter 17%. Com índices: índice parcial `WHERE tp_versao = 'FINAL'` e índice parcial das aceitas reduzem
o volume lido nos dois lados (Index Only Scan).

**Q40 – Cobertura temática.** Junção externa tópico–trilha (5.000 linhas) + **duas subconsultas escalares
correlacionadas executadas por tópico** (SubPlan). Sem índice em `ce_topico` (segunda coluna das PKs de
`tbl_aborda` e de `tabela_imp_tem_interesse`), cada execução faz Seq Scan de 5.000 linhas: custo
O(n_tópicos · n_aborda) + O(n_tópicos · (n_interesse + junção com comitê)) ≈ 2 × 25 milhões de visitas a
tuplas (≈ 300 mil buffers por execução). A oferta considera só membros ATIVOS do comitê; como `situacao` não
está no índice único (ce_trilha, ce_pessoa, funcao), a junção com o comitê exige acesso ao heap. Gargalo: as
varreduras repetidas – padrão quadrático. Com índices:
B-tree em `ce_topico` transforma cada execução da subconsulta em busca O(log n) → O(n log n) no total;
maior ganho esperado da suíte.

**Q46 – Aceitos com nota inferior a algum rejeitado.** J: 2 externas + subconsulta correlacionada com
comparação quantificada `< ANY` (não decorrelacionável) contendo 2 junções, executada para cada parecer
de trabalho aceito (1.624 execuções no plano medido). Sel.: REJEITADA = 368 (7%). WINDOW: COUNT OVER trilha. Plano
baseline: SubPlan com Nested Loop cujo lado externo é um Seq Scan de `tbl_submissao` filtrando trilha e
status a cada execução – O(n_aceitos · n_submissões). Gargalo: a varredura repetida de submissões
(≈ 35 mil buffers). Com índices: índice (ce_trilha, status_submissao) ou parcial das rejeitadas reduz cada
execução a uma busca por trilha (≈ 4 linhas) – ganho grande esperado.

**Q48 – Revisor designado do mesmo país e de outra instituição.** J: 3 externas + EXISTS com 3 junções (6 tabelas,
8 referências; só atribuições ativas e vínculo do revisor vigente na data da atribuição). O EXISTS é decorrelacionado pelo otimizador em semijunção hash. Agr.: COUNT(DISTINCT) por
submissão (Sort + GroupAggregate). Custo O(n) com oito tabelas hash. Gargalo: construir as hash das duas
cadeias completas. Com índices: como ambas as cadeias leem quase todas as linhas, índices de cobertura em
pessoa/comitê/vínculo dificilmente serão escolhidos.

**Q49 – Instituições sem trabalho rejeitado.** J: 3. Sem filtro WHERE; o critério está no HAVING
(COUNT condicional = 0). Agr.: COUNT(DISTINCT) por instituição (Sort + GroupAggregate). Estimativa de 22
grupos contra 185 reais. Custo O(n) + O(n log n). Gargalo: leitura completa de quatro tabelas e o Sort. Com
índices: sem filtro, a expectativa é de pouca ou nenhuma melhoria.

**Q50 – Revisores dos trabalhos mais bem ranqueados.** CTE com agregação (AVG das notas não nulas de pareceres
submetidos por submissão, ~2.500 grupos),
função de janela RANK() sobre todas as médias (Sort de 2.500 linhas), subconsulta IN sobre o ranking
(30 submissões com posição ≤ 10, por empates) e consulta externa com 3 junções + COUNT por pessoa. Custo
O(n) + O(k log k). Gargalo: a agregação e o Sort do ranking sobre todas as revisões submetidas. Com índices:
cobertura parcial de revisão (nota das SUBMETIDA) pode evitar acesso ao heap, mas a agregação completa
permanece.

## 4. Planos de indexação

Os três planos de cada consulta estão em `planos_indexacao.sql` (121 índices no total), com o ajuste feito em
relação ao arquivo do grupo registrado no cabeçalho de cada consulta. Estratégia comum:
- **P1 – mínimo necessário:** B-tree simples nas FKs de junção sem índice e/ou na coluna do filtro principal.
- **P2 – seletividade:** índices parciais cujo predicado espelha o da consulta e/ou compostos (filtro + junção).
- **P3 – cobertura/estrutural:** INCLUDE para Index Only Scan, cobertura da cadeia de junção, índice de
  ordem alternativa ou BRIN (Q27).

Como análise complementar, `planos_indexacao.sql` também define três planos **globais** (G1, G2, G3 = união
deduplicada dos índices P1, P2 e P3 das 20 consultas, com 19, 34 e 42 índices), medidos com todos os
índices da estratégia presentes ao mesmo tempo.
