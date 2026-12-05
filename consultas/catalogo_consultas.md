# Catálogo das 50 consultas – ScienceReview (Marco 2)

Fonte executável: `consultas_50.sql`. Número de linhas retornadas medido no banco populado (`../banco/02_povoamento.sql`), PostgreSQL 16.

Critérios: intermediária = ≥ 3 tabelas e ≥ 2 operações entre {JOIN, GROUP BY, WINDOW, COUNT}; avançada = ≥ 3 tabelas e ≥ 3 operações entre {SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT}. Os requisitos (RF) seguem a numeração citada no relatório do grupo; o documento de requisitos do Marco 1 não estava disponível para conferência textual.

| ID | Categoria | Sel. | Título | Requisitos | Tabelas | Operações | Linhas |
|---|---|---|---|---|---|---|---|
| Q01 | Intermediária |  | Painel de submissões por evento, edição e trilha | RF2, RF6 | 4 | JOIN, GROUP BY, COUNT | 97 |
| Q02 | Intermediária |  | Inscritos por edição e país de origem | RF1, RF3 | 4 | JOIN, GROUP BY, COUNT | 200 |
| Q03 | Intermediária | ✔ | Autores distintos por instituição | RF5, RF42 (xv) | 3 | JOIN, GROUP BY, COUNT | 250 |
| Q04 | Intermediária |  | Composição do comitê por trilha e função | RF4, RF14 | 3 | JOIN, GROUP BY, WINDOW, COUNT | 194 |
| Q05 | Intermediária | ✔ | Revisões concluídas por revisor | RF42 (iii) | 4 | JOIN, GROUP BY, COUNT | 2267 |
| Q06 | Intermediária | ✔ | Instituições com mais trabalhos aceitos | RF5, RF42 (xii) | 4 | JOIN, GROUP BY, COUNT | 136 |
| Q07 | Intermediária |  | Nota média dos pareceres por trilha | RF25 | 4 | JOIN, GROUP BY, COUNT | 97 |
| Q08 | Intermediária |  | Versões enviadas por tipo em cada trilha | RF11, RF12, RF35, RF36 | 3 | JOIN, GROUP BY, COUNT | 382 |
| Q09 | Intermediária | ✔ | Conflitos potenciais por instituição (revisor e autor) | RF18, RF42 (viii) | 5 | JOIN, GROUP BY, COUNT | 157 |
| Q10 | Intermediária |  | Ranking dos tópicos mais demandados em cada trilha | RF9 | 3 | JOIN, GROUP BY, WINDOW, COUNT | 582 |
| Q11 | Intermediária | ✔ | Convites de revisão recusados por pessoa | RF15, RF42 (iii) | 3 | JOIN, GROUP BY, COUNT | 250 |
| Q12 | Intermediária |  | Oferta de expertise por tópico | RF9, RF10 | 3 | JOIN, GROUP BY, COUNT | 776 |
| Q13 | Intermediária |  | Tempo médio de resposta aos convites por revisor | RF15 | 3 | JOIN, GROUP BY, COUNT | 2347 |
| Q14 | Intermediária |  | Distribuição das notas por trilha | RF25 | 4 | JOIN, GROUP BY, WINDOW, COUNT | 970 |
| Q15 | Intermediária |  | Pesquisadores por instituição (vínculo vigente) | RF5, RF20 | 3 | JOIN, GROUP BY, COUNT | 250 |
| Q16 | Intermediária |  | Pesquisadores com mais de uma afiliação | RF5, RF20 | 3 | JOIN, GROUP BY, COUNT | 500 |
| Q17 | Intermediária | ✔ | Pareceres com recomendação de aceite por trilha | RF26, RF42 (xi) | 4 | JOIN, GROUP BY, COUNT | 97 |
| Q18 | Intermediária |  | Revisores alocados segundo a modalidade de anonimato | RF13, RF39 | 3 | JOIN, GROUP BY, COUNT | 3 |
| Q19 | Intermediária |  | Revisões em andamento por revisor e prazo mais próximo | RF37, RF42 (vi) | 6 | JOIN, GROUP BY, COUNT | 300 |
| Q20 | Intermediária |  | Convites pendentes por trilha | RF15 | 3 | JOIN, GROUP BY, COUNT | 97 |
| Q21 | Intermediária | ✔ | Atribuições automáticas por trilha | RF16 | 3 | JOIN, GROUP BY, COUNT | 97 |
| Q22 | Intermediária |  | Versões por submissão e ordem de envio na trilha | RF11, RF12 | 3 | JOIN, GROUP BY, WINDOW, COUNT | 3750 |
| Q23 | Intermediária | ✔ | Documentos adicionais por submissão | RF36 | 3 | JOIN, GROUP BY, COUNT | 250 |
| Q24 | Intermediária |  | Inscritos por edição que submeteram trabalho | RF3, RF6 | 5 | JOIN, GROUP BY, COUNT | 25 |
| Q25 | Intermediária | ✔ | Submissões com pareceres ainda sem nota | RF25, RF42 (vi) | 3 | JOIN, GROUP BY, COUNT | 500 |
| Q26 | Intermediária |  | Concordância entre recomendações e decisão final | RF26, RF31 | 3 | JOIN, GROUP BY, COUNT | 6 |
| Q27 | Intermediária | ✔ | Submissões no dia do prazo final por trilha e edição | RF37, RF42 (xiii) | 3 | JOIN, GROUP BY, COUNT | 97 |
| Q28 | Intermediária |  | Submissões sob cada coordenador de trilha | RF4, RF14 | 4 | JOIN, GROUP BY, COUNT | 97 |
| Q29 | Intermediária |  | Submissões por mês com total acumulado por evento | RF6, RF37 | 4 | JOIN, GROUP BY, WINDOW, COUNT | 50 |
| Q30 | Intermediária |  | Pareceres submetidos por instituição do revisor | RF5, RF42 (iii) | 5 | JOIN, GROUP BY, COUNT | 240 |
| Q31 | Avançada | ✔ | Revisores com carga acima da média global | RF17, RF42 (iv) | 3 | JOIN, GROUP BY, COUNT, SUBCONSULTA | 1817 |
| Q32 | Avançada |  | Revisores acima da média de carga da própria trilha | RF17, RF42 (iv) | 4 | SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT | 1817 |
| Q33 | Avançada | ✔ | Submissões com falta de revisores alocados | RF13, RF42 (v) | 3 | JOIN, GROUP BY, COUNT | 835 |
| Q34 | Avançada |  | Candidatos a revisor para submissões com déficit | RF10, RF13, RF16, RF18 | 8 | SUBCONSULTA, JOIN, GROUP BY, COUNT | 835 |
| Q35 | Avançada | ✔ | Divergência alta entre notas de uma mesma submissão | RF42 (x) | 3 | JOIN, GROUP BY, COUNT | 1032 |
| Q36 | Avançada |  | Submissões com média destoante da trilha | RF25, RF42 (x) | 3 | SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT | 367 |
| Q37 | Avançada |  | Três revisores mais rápidos de cada trilha | RF17, RF37 | 4 | SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT | 323 |
| Q38 | Avançada | ✔ | Pareceres entregues após o prazo de revisão da trilha | RF37, RF42 (vi) | 6 | JOIN, WINDOW, COUNT | 333 |
| Q39 | Avançada | ✔ | Aceitos ainda sem versão final (camera-ready) | RF35, RF42 (xiv) | 3 | JOIN, SUBCONSULTA, WINDOW, COUNT | 143 |
| Q40 | Avançada | ✔ | Cobertura temática do comitê por tópico | RF9, RF10, RF42 (vii) | 5 | JOIN, SUBCONSULTA, COUNT | 5000 |
| Q41 | Avançada |  | Tópicos com demanda e sem nenhum revisor interessado | RF9, RF10, RF42 (vii) | 5 | JOIN, SUBCONSULTA, GROUP BY, COUNT | 194 |
| Q42 | Avançada |  | Instituições com taxa de aceitação acima da geral | RF5, RF42 (xii) | 4 | JOIN, GROUP BY, COUNT, SUBCONSULTA | 105 |
| Q43 | Avançada |  | Decisões contrárias à maioria dos pareceres | RF26, RF31 | 4 | SUBCONSULTA, JOIN, GROUP BY, COUNT | 494 |
| Q44 | Avançada |  | Membros ativos do comitê sem nenhuma atribuição | RF14, RF17 | 4 | JOIN, SUBCONSULTA, WINDOW, COUNT | 2403 |
| Q45 | Avançada |  | Trilha com maior taxa de rejeição em cada edição | RF2, RF31 | 4 | SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT | 26 |
| Q46 | Avançada | ✔ | Pareceres de aceitos com nota inferior a algum rejeitado da trilha | RF31 | 3 | JOIN, SUBCONSULTA, WINDOW, COUNT | 1558 |
| Q47 | Avançada |  | Atribuições a especialistas no tema da submissão | RF10, RF16 | 6 | JOIN, SUBCONSULTA, GROUP BY, COUNT | 97 |
| Q48 | Avançada | ✔ | Submissões com revisor designado do mesmo país e de outra instituição | RF5, RF18 | 6 | JOIN, GROUP BY, COUNT, SUBCONSULTA | 982 |
| Q49 | Avançada | ✔ | Instituições sem nenhum trabalho rejeitado | RF5, RF42 (xii, xv) | 4 | JOIN, GROUP BY, COUNT | 185 |
| Q50 | Avançada | ✔ | Revisores que avaliaram as submissões mais bem ranqueadas | RF42 (iii, xi) | 4 | JOIN, GROUP BY, WINDOW, COUNT, SUBCONSULTA | 60 |

Totais: 30 intermediárias, 20 avançadas; 20 selecionadas (10 + 10).

## Q01 – Painel de submissões por evento, edição e trilha

- **Categoria:** Intermediária
- **Objetivo:** Totalizar as submissões de cada trilha, separando aceitas, rejeitadas e em andamento.
- **Requisitos associados:** RF2, RF6
- **Justificativa:** Apoia a coordenação no acompanhamento do volume e do estado do ciclo de submissão de cada trilha.
- **Tabelas (4):** `tbl_evento`, `tbl_edicao`, `tbl_trilha`, `tbl_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 97

```sql
SELECT ev.sg_evento, ed.cp_id_edicao, ed.nr_edicao, t.cp_id_trilha, t.nm_trilha,
       COUNT(s.cp_id_submissao) AS total_submissoes,
       COUNT(CASE WHEN s.status_submissao = 'ACEITA' THEN 1 END) AS aceitas,
       COUNT(CASE WHEN s.status_submissao = 'REJEITADA' THEN 1 END) AS rejeitadas,
       COUNT(CASE WHEN s.status_submissao IN ('SUBMETIDA', 'EM_REVISAO') THEN 1 END) AS em_andamento
FROM tbl_evento ev
INNER JOIN tbl_edicao ed ON ed.ce_evento = ev.cp_id_evento
INNER JOIN tbl_trilha t ON t.ce_edicao = ed.cp_id_edicao
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
GROUP BY ev.sg_evento, ed.cp_id_edicao, ed.nr_edicao, t.cp_id_trilha, t.nm_trilha
ORDER BY ev.sg_evento, t.cp_id_trilha;
```

## Q02 – Inscritos por edição e país de origem

- **Categoria:** Intermediária
- **Objetivo:** Contar as pessoas inscritas em cada edição, por país.
- **Requisitos associados:** RF1, RF3
- **Justificativa:** Indicador de alcance internacional de cada edição a partir do cadastro único de pessoas.
- **Tabelas (4):** `tabela_imp_se_inscreve`, `tbl_edicao`, `tbl_evento`, `tbl_pessoa`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 200

```sql
SELECT ed.cp_id_edicao, ev.sg_evento, EXTRACT(YEAR FROM ed.dt_inicio) AS ano_edicao,
       p.pais_pessoa, COUNT(*) AS inscritos
FROM tabela_imp_se_inscreve i
INNER JOIN tbl_edicao ed ON ed.cp_id_edicao = i.ce_edicao
INNER JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = i.ce_pessoa
GROUP BY ed.cp_id_edicao, ev.sg_evento, ed.dt_inicio, p.pais_pessoa
ORDER BY ed.cp_id_edicao, inscritos DESC;
```

## Q03 – Autores distintos por instituição

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar os autores distintos de cada instituição, segundo o vínculo declarado na autoria.
- **Requisitos associados:** RF5, RF42 (xv)
- **Justificativa:** Indicador de produção por instituição; usa o vínculo vigente no momento da submissão (tbl_escreve.ce_vinculo), e não qualquer vínculo histórico da pessoa.
- **Tabelas (3):** `tbl_escreve`, `tbl_vinculo_institucional`, `tbl_instituicao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Junção pelo vínculo declarado (ce_vinculo) em vez de todos os vínculos da pessoa; agrupamento por identificador.
- **Linhas retornadas:** 250

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT e.ce_pessoa) AS total_autores
FROM tbl_escreve e
INNER JOIN tbl_vinculo_institucional v ON v.cp_id_vinculo = e.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao;
```

## Q04 – Composição do comitê por trilha e função

- **Categoria:** Intermediária
- **Objetivo:** Contar membros ativos por trilha e função, com o total de membros da edição.
- **Requisitos associados:** RF4, RF14
- **Justificativa:** Permite verificar se cada trilha tem coordenação e membros suficientes para a demanda.
- **Tabelas (3):** `tbl_comite`, `tbl_trilha`, `tbl_edicao`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 194

```sql
SELECT ed.cp_id_edicao, EXTRACT(YEAR FROM ed.dt_inicio) AS ano_edicao, t.cp_id_trilha, t.nm_trilha,
       c.funcao, COUNT(*) AS membros,
       SUM(COUNT(*)) OVER (PARTITION BY ed.cp_id_edicao) AS membros_na_edicao
FROM tbl_comite c
INNER JOIN tbl_trilha t ON t.cp_id_trilha = c.ce_trilha
INNER JOIN tbl_edicao ed ON ed.cp_id_edicao = t.ce_edicao
WHERE c.situacao = 'ATIVO'
GROUP BY ed.cp_id_edicao, ed.dt_inicio, t.cp_id_trilha, t.nm_trilha, c.funcao
ORDER BY ed.cp_id_edicao, t.cp_id_trilha, c.funcao;
```

## Q05 – Revisões concluídas por revisor

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar os pareceres efetivamente submetidos por cada pessoa do comitê.
- **Requisitos associados:** RF42 (iii)
- **Justificativa:** Mede a contribuição de cada revisor; o agrupamento é pelo identificador da pessoa (há homônimos).
- **Tabelas (4):** `tbl_pessoa`, `tbl_comite`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Agrupamento por cp_id_pessoa (nomes homônimos eram somados).
- **Linhas retornadas:** 2267

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(rev.cp_id_revisao) AS revisoes_concluidas
FROM tbl_pessoa p
INNER JOIN tbl_comite com ON p.cp_id_pessoa = com.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON com.cp_id_comite = atr.ce_revisor
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.status_revisao = 'SUBMETIDA'
GROUP BY p.cp_id_pessoa, p.nm_pessoa;
```

## Q06 – Instituições com mais trabalhos aceitos

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Ordenar as instituições pelo número de submissões aceitas de seus autores.
- **Requisitos associados:** RF5, RF42 (xii)
- **Justificativa:** Indicador de produção aceita por instituição; COUNT(DISTINCT) evita contar duas vezes a mesma submissão quando há mais de um autor da mesma instituição.
- **Tabelas (4):** `tbl_submissao`, `tbl_escreve`, `tbl_vinculo_institucional`, `tbl_instituicao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Vínculo declarado na autoria; COUNT(DISTINCT) contra contagem inflada; agrupamento por id; ORDER BY para o 'mais'.
- **Linhas retornadas:** 136

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT s.cp_id_submissao) AS trabalhos_aceitos
FROM tbl_submissao s
INNER JOIN tbl_escreve e ON s.cp_id_submissao = e.ce_submissao
INNER JOIN tbl_vinculo_institucional v ON v.cp_id_vinculo = e.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
WHERE s.status_submissao = 'ACEITA'
GROUP BY i.cp_id_instituicao, i.nm_instituicao
ORDER BY trabalhos_aceitos DESC, i.cp_id_instituicao;
```

## Q07 – Nota média dos pareceres por trilha

- **Categoria:** Intermediária
- **Objetivo:** Calcular número de pareceres, nota média, mínima e máxima por trilha.
- **Requisitos associados:** RF25
- **Justificativa:** Permite comparar o rigor de avaliação entre trilhas; considera apenas revisões submetidas.
- **Tabelas (4):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 97

```sql
SELECT t.cp_id_trilha, t.nm_trilha, COUNT(r.cp_id_revisao) AS pareceres,
       ROUND(AVG(r.nota_geral), 2) AS nota_media, MIN(r.nota_geral) AS nota_min, MAX(r.nota_geral) AS nota_max
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
WHERE r.status_revisao = 'SUBMETIDA'
GROUP BY t.cp_id_trilha, t.nm_trilha;
```

## Q08 – Versões enviadas por tipo em cada trilha

- **Categoria:** Intermediária
- **Objetivo:** Contar versões e submissões distintas por tipo de versão em cada trilha.
- **Requisitos associados:** RF11, RF12, RF35, RF36
- **Justificativa:** Acompanha o fluxo de arquivos (inicial, revisada, final, documentos adicionais) por trilha.
- **Tabelas (3):** `tbl_trilha`, `tbl_submissao`, `tbl_versao_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 382

```sql
SELECT t.cp_id_trilha, t.nm_trilha, v.tp_versao, COUNT(*) AS versoes,
       COUNT(DISTINCT v.ce_submissao) AS submissoes
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_versao_submissao v ON v.ce_submissao = s.cp_id_submissao
GROUP BY t.cp_id_trilha, t.nm_trilha, v.tp_versao
ORDER BY t.cp_id_trilha, v.tp_versao;
```

## Q09 – Conflitos potenciais por instituição (revisor e autor)

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por instituição, as atribuições em que o revisor tinha, na data da atribuição, vínculo com a mesma instituição declarada pelo autor da submissão.
- **Requisitos associados:** RF18, RF42 (viii)
- **Justificativa:** Detecta conflitos de interesse institucionais no momento em que a revisão foi atribuída: usa o vínculo do revisor vigente na data da atribuição (início <= data e término nulo ou >= data) e o vínculo declarado na autoria, contando cada atribuição uma única vez.
- **Tabelas (5):** `tbl_atribuicao_revisao`, `tbl_comite`, `tbl_vinculo_institucional`, `tbl_escreve`, `tbl_instituicao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Revisor: vínculo vigente na data da atribuição (não apenas dt_fim nula); autor: vínculo declarado; COUNT(DISTINCT); agrupamento por id.
- **Linhas retornadas:** 157

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT atr.cp_id_atribuicao) AS potenciais_conflitos
FROM tbl_atribuicao_revisao atr
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_vinculo_institucional vi_rev
        ON vi_rev.ce_pessoa = com.ce_pessoa
       AND vi_rev.dt_inicio <= CAST(atr.dt_atribuicao AS DATE)
       AND (vi_rev.dt_fim IS NULL OR vi_rev.dt_fim >= CAST(atr.dt_atribuicao AS DATE))
INNER JOIN tbl_escreve esc ON esc.ce_submissao = atr.ce_submissao
INNER JOIN tbl_vinculo_institucional vi_aut ON vi_aut.cp_id_vinculo = esc.ce_vinculo
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = vi_rev.ce_instituicao
WHERE vi_rev.ce_instituicao = vi_aut.ce_instituicao
GROUP BY i.cp_id_instituicao, i.nm_instituicao;
```

## Q10 – Ranking dos tópicos mais demandados em cada trilha

- **Categoria:** Intermediária
- **Objetivo:** Contar submissões por tópico e ordenar os tópicos dentro de cada trilha.
- **Requisitos associados:** RF9
- **Justificativa:** Orienta a formação do comitê pelos temas com maior demanda; RANK preserva empates.
- **Tabelas (3):** `tbl_topico`, `tbl_trilha`, `tbl_aborda`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 582

```sql
SELECT t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico,
       COUNT(ab.ce_submissao) AS submissoes,
       RANK() OVER (PARTITION BY t.cp_id_trilha ORDER BY COUNT(ab.ce_submissao) DESC) AS posicao
FROM tbl_topico tp
INNER JOIN tbl_trilha t ON t.cp_id_trilha = tp.ce_trilha
INNER JOIN tbl_aborda ab ON ab.ce_topico = tp.cp_id_topico
GROUP BY t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico
ORDER BY t.cp_id_trilha, posicao;
```

## Q11 – Convites de revisão recusados por pessoa

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar as atribuições recusadas por membro do comitê.
- **Requisitos associados:** RF15, RF42 (iii)
- **Justificativa:** Apoia a gestão do engajamento dos revisores; agrupamento por identificador da pessoa.
- **Tabelas (3):** `tbl_pessoa`, `tbl_comite`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Agrupamento por cp_id_pessoa.
- **Linhas retornadas:** 250

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS recusas
FROM tbl_pessoa p
INNER JOIN tbl_comite c ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON c.cp_id_comite = atr.ce_revisor
WHERE atr.status_atribuicao = 'RECUSADA'
GROUP BY p.cp_id_pessoa, p.nm_pessoa;
```

## Q12 – Oferta de expertise por tópico

- **Categoria:** Intermediária
- **Objetivo:** Contar interessados por tópico, nível médio de expertise e número de especialistas (nível >= 4).
- **Requisitos associados:** RF9, RF10
- **Justificativa:** Mostra se cada tópico tem revisores qualificados disponíveis.
- **Tabelas (3):** `tbl_topico`, `tbl_trilha`, `tabela_imp_tem_interesse`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 776

```sql
SELECT t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico,
       COUNT(ti.ce_pessoa) AS interessados, ROUND(AVG(ti.nivel_expertise), 2) AS nivel_medio,
       COUNT(CASE WHEN ti.nivel_expertise >= 4 THEN 1 END) AS especialistas
FROM tbl_topico tp
INNER JOIN tbl_trilha t ON t.cp_id_trilha = tp.ce_trilha
INNER JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = tp.cp_id_topico
GROUP BY t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico;
```

## Q13 – Tempo médio de resposta aos convites por revisor

- **Categoria:** Intermediária
- **Objetivo:** Calcular, por pessoa, o número de convites respondidos e o tempo médio entre atribuição e resposta.
- **Requisitos associados:** RF15
- **Justificativa:** Identifica revisores lentos para responder convites, o que atrasa a alocação.
- **Tabelas (3):** `tbl_pessoa`, `tbl_comite`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 2347

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(a.cp_id_atribuicao) AS convites_respondidos,
       AVG(a.dt_resposta - a.dt_atribuicao) AS tempo_medio_resposta
FROM tbl_pessoa p
INNER JOIN tbl_comite c ON c.ce_pessoa = p.cp_id_pessoa
INNER JOIN tbl_atribuicao_revisao a ON a.ce_revisor = c.cp_id_comite
WHERE a.dt_resposta IS NOT NULL
GROUP BY p.cp_id_pessoa, p.nm_pessoa;
```

## Q14 – Distribuição das notas por trilha

- **Categoria:** Intermediária
- **Objetivo:** Montar o histograma de notas de cada trilha com o percentual de cada nota na trilha.
- **Requisitos associados:** RF25
- **Justificativa:** Evidencia trilhas com avaliações concentradas em notas extremas.
- **Tabelas (4):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 970

```sql
SELECT t.cp_id_trilha, t.nm_trilha, r.nota_geral, COUNT(*) AS pareceres,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY t.cp_id_trilha), 1) AS pct_na_trilha
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
WHERE r.status_revisao = 'SUBMETIDA'
GROUP BY t.cp_id_trilha, t.nm_trilha, r.nota_geral
ORDER BY t.cp_id_trilha, r.nota_geral;
```

## Q15 – Pesquisadores por instituição (vínculo vigente)

- **Categoria:** Intermediária
- **Objetivo:** Contar pesquisadores com vínculo vigente e nacionalidades distintas por instituição.
- **Requisitos associados:** RF5, RF20
- **Justificativa:** Retrato atual das instituições; vínculos encerrados (histórico) não são contados.
- **Tabelas (3):** `tbl_instituicao`, `tbl_vinculo_institucional`, `tbl_pessoa`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 250

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, i.pais_instituicao,
       COUNT(v.ce_pessoa) AS pesquisadores, COUNT(DISTINCT p.pais_pessoa) AS nacionalidades
FROM tbl_instituicao i
INNER JOIN tbl_vinculo_institucional v ON v.ce_instituicao = i.cp_id_instituicao AND v.dt_fim IS NULL
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = v.ce_pessoa
GROUP BY i.cp_id_instituicao, i.nm_instituicao, i.pais_instituicao;
```

## Q16 – Pesquisadores com mais de uma afiliação

- **Categoria:** Intermediária
- **Objetivo:** Listar pessoas com mais de um vínculo institucional, com número de instituições e países e período coberto.
- **Requisitos associados:** RF5, RF20
- **Justificativa:** Usa o histórico de afiliações, necessário para avaliar conflitos de interesse passados.
- **Tabelas (3):** `tbl_pessoa`, `tbl_vinculo_institucional`, `tbl_instituicao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 500

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(v.cp_id_vinculo) AS vinculos,
       COUNT(DISTINCT v.ce_instituicao) AS instituicoes, COUNT(DISTINCT i.pais_instituicao) AS paises,
       MIN(v.dt_inicio) AS primeiro_vinculo
FROM tbl_pessoa p
INNER JOIN tbl_vinculo_institucional v ON v.ce_pessoa = p.cp_id_pessoa
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
GROUP BY p.cp_id_pessoa, p.nm_pessoa
HAVING COUNT(v.cp_id_vinculo) > 1;
```

## Q17 – Pareceres com recomendação de aceite por trilha

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por trilha, os pareceres submetidos que recomendam ACEITAR.
- **Requisitos associados:** RF26, RF42 (xi)
- **Justificativa:** Indicador de qualidade percebida por trilha; considera apenas revisões submetidas.
- **Tabelas (4):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Filtro status_revisao = 'SUBMETIDA' (só pareceres concluídos).
- **Linhas retornadas:** 97

```sql
SELECT t.cp_id_trilha, t.nm_trilha, COUNT(r.cp_id_revisao) AS recomendacoes_positivas
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON t.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_atribuicao_revisao a ON s.cp_id_submissao = a.ce_submissao
INNER JOIN tbl_revisao r ON a.cp_id_atribuicao = r.ce_atribuicao
WHERE r.recomendacao = 'ACEITAR'
  AND r.status_revisao = 'SUBMETIDA'
GROUP BY t.cp_id_trilha, t.nm_trilha;
```

## Q18 – Revisores alocados segundo a modalidade de anonimato

- **Categoria:** Intermediária
- **Objetivo:** Comparar, por modalidade de anonimato da trilha, o número médio de revisores ativos por submissão em revisão.
- **Requisitos associados:** RF13, RF39
- **Justificativa:** Verifica se trilhas com regras de anonimato diferentes recebem cobertura de revisão equivalente.
- **Tabelas (3):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 3

```sql
SELECT t.tp_anonimato, COUNT(DISTINCT s.cp_id_submissao) AS submissoes,
       COUNT(a.cp_id_atribuicao) AS atribuicoes_ativas,
       ROUND(1.0 * COUNT(a.cp_id_atribuicao) / COUNT(DISTINCT s.cp_id_submissao), 2) AS revisores_por_submissao
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
WHERE a.status_atribuicao IN ('PENDENTE', 'ACEITA')
GROUP BY t.tp_anonimato;
```

## Q19 – Revisões em andamento por revisor e prazo mais próximo

- **Categoria:** Intermediária
- **Objetivo:** Contar revisões em andamento por revisor e indicar o prazo de revisão mais próximo.
- **Requisitos associados:** RF37, RF42 (vi)
- **Justificativa:** Lista de cobrança de pareceres pendentes, priorizada pelo prazo da trilha.
- **Tabelas (6):** `tbl_revisao`, `tbl_atribuicao_revisao`, `tbl_comite`, `tbl_pessoa`, `tbl_submissao`, `tbl_trilha`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 300

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(r.cp_id_revisao) AS em_andamento,
       MIN(t.dt_fim_revisoes) AS prazo_mais_proximo
FROM tbl_revisao r
INNER JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_submissao s ON s.cp_id_submissao = a.ce_submissao
INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
WHERE r.status_revisao = 'EM_ANDAMENTO'
GROUP BY p.cp_id_pessoa, p.nm_pessoa
ORDER BY prazo_mais_proximo, em_andamento DESC;
```

## Q20 – Convites pendentes por trilha

- **Categoria:** Intermediária
- **Objetivo:** Contar atribuições ainda sem resposta por trilha e a data do convite mais antigo.
- **Requisitos associados:** RF15
- **Justificativa:** Permite à coordenação reenviar convites antigos ou substituir revisores.
- **Tabelas (3):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 97

```sql
SELECT t.cp_id_trilha, t.nm_trilha, COUNT(a.cp_id_atribuicao) AS convites_pendentes,
       MIN(a.dt_atribuicao) AS convite_mais_antigo
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
WHERE a.status_atribuicao = 'PENDENTE'
GROUP BY t.cp_id_trilha, t.nm_trilha
ORDER BY convite_mais_antigo;
```

## Q21 – Atribuições automáticas por trilha

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por trilha, as atribuições geradas pelo algoritmo automático.
- **Requisitos associados:** RF16
- **Justificativa:** Audita o uso da alocação automática; agrupa pelo id da trilha (nomes se repetem entre edições).
- **Tabelas (3):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Agrupamento por cp_id_trilha (nm_trilha não é único).
- **Linhas retornadas:** 97

```sql
SELECT tr.cp_id_trilha, tr.nm_trilha, COUNT(atr.cp_id_atribuicao) AS originadas_automaticamente
FROM tbl_trilha tr
INNER JOIN tbl_submissao s ON tr.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_atribuicao_revisao atr ON s.cp_id_submissao = atr.ce_submissao
WHERE atr.tp_origem_atribuicao = 'AUTOMATICA'
GROUP BY tr.cp_id_trilha, tr.nm_trilha;
```

## Q22 – Versões por submissão e ordem de envio na trilha

- **Categoria:** Intermediária
- **Objetivo:** Contar versões e data do último envio por submissão e ordenar as submissões pelo primeiro envio na trilha.
- **Requisitos associados:** RF11, RF12
- **Justificativa:** Rastreia o histórico de arquivos de cada submissão e a ordem de chegada na trilha.
- **Tabelas (3):** `tbl_submissao`, `tbl_trilha`, `tbl_versao_submissao`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 3750

```sql
SELECT s.cp_id_submissao, s.titulo_submissao, t.cp_id_trilha, t.nm_trilha,
       COUNT(v.cp_id_versao) AS versoes, MAX(v.dt_envio) AS ultimo_envio,
       RANK() OVER (PARTITION BY t.cp_id_trilha ORDER BY MIN(v.dt_envio)) AS ordem_envio_na_trilha
FROM tbl_submissao s
INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_versao_submissao v ON v.ce_submissao = s.cp_id_submissao
GROUP BY s.cp_id_submissao, s.titulo_submissao, t.cp_id_trilha, t.nm_trilha;
```

## Q23 – Documentos adicionais por submissão

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por submissão (com sua trilha), as versões do tipo DOCUMENTO_ADICIONAL.
- **Requisitos associados:** RF36
- **Justificativa:** Controle de anexos suplementares; a trilha é exibida para encaminhamento à coordenação.
- **Tabelas (3):** `tbl_submissao`, `tbl_trilha`, `tbl_versao_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: tbl_trilha passa a contribuir com nm_trilha (antes a junção não era usada); agrupamento por id.
- **Linhas retornadas:** 250

```sql
SELECT s.cp_id_submissao, s.titulo_submissao, tr.nm_trilha, COUNT(v.cp_id_versao) AS docs_adicionais
FROM tbl_submissao s
INNER JOIN tbl_trilha tr ON s.ce_trilha = tr.cp_id_trilha
INNER JOIN tbl_versao_submissao v ON s.cp_id_submissao = v.ce_submissao
WHERE v.tp_versao = 'DOCUMENTO_ADICIONAL'
GROUP BY s.cp_id_submissao, s.titulo_submissao, tr.nm_trilha;
```

## Q24 – Inscritos por edição que submeteram trabalho

- **Categoria:** Intermediária
- **Objetivo:** Contar inscritos por edição e quantos deles são autores de submissão em trilha da mesma edição.
- **Requisitos associados:** RF3, RF6
- **Justificativa:** Mede a participação ativa dos inscritos; LEFT JOIN mantém inscritos sem submissão.
- **Tabelas (5):** `tabela_imp_se_inscreve`, `tbl_edicao`, `tbl_escreve`, `tbl_submissao`, `tbl_trilha`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 25

```sql
SELECT ed.cp_id_edicao, ed.nr_edicao, COUNT(DISTINCT i.ce_pessoa) AS inscritos,
       COUNT(DISTINCT CASE WHEN t.cp_id_trilha IS NOT NULL THEN i.ce_pessoa END) AS inscritos_autores
FROM tabela_imp_se_inscreve i
INNER JOIN tbl_edicao ed ON ed.cp_id_edicao = i.ce_edicao
LEFT JOIN tbl_escreve e ON e.ce_pessoa = i.ce_pessoa
LEFT JOIN tbl_submissao s ON s.cp_id_submissao = e.ce_submissao
LEFT JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha AND t.ce_edicao = i.ce_edicao
GROUP BY ed.cp_id_edicao, ed.nr_edicao;
```

## Q25 – Submissões com pareceres ainda sem nota

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por submissão, as revisões não canceladas que ainda não têm nota.
- **Requisitos associados:** RF25, RF42 (vi)
- **Justificativa:** Lista de cobrança antes do fim da rodada; revisões canceladas não são pendências.
- **Tabelas (3):** `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Exclui revisões CANCELADA; agrupamento por id.
- **Linhas retornadas:** 500

```sql
SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(rev.cp_id_revisao) AS revisoes_sem_nota
FROM tbl_submissao s
INNER JOIN tbl_atribuicao_revisao atr ON s.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.nota_geral IS NULL
  AND rev.status_revisao <> 'CANCELADA'
GROUP BY s.cp_id_submissao, s.titulo_submissao;
```

## Q26 – Concordância entre recomendações e decisão final

- **Categoria:** Intermediária
- **Objetivo:** Cruzar a decisão das submissões decididas com as recomendações dos pareceres.
- **Requisitos associados:** RF26, RF31
- **Justificativa:** Matriz de concordância para auditoria das decisões editoriais.
- **Tabelas (3):** `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 6

```sql
SELECT s.status_submissao, r.recomendacao, COUNT(*) AS pareceres,
       COUNT(DISTINCT s.cp_id_submissao) AS submissoes
FROM tbl_submissao s
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
WHERE r.status_revisao = 'SUBMETIDA'
  AND s.status_submissao IN ('ACEITA', 'REJEITADA')
GROUP BY s.status_submissao, r.recomendacao
ORDER BY s.status_submissao, r.recomendacao;
```

## Q27 – Submissões no dia do prazo final por trilha e edição

- **Categoria:** Intermediária (selecionada para otimização)
- **Objetivo:** Contar, por edição e trilha, as submissões registradas no dia do prazo final.
- **Requisitos associados:** RF37, RF42 (xiii)
- **Justificativa:** Mede o pico de submissões de última hora para dimensionar infraestrutura e prazos.
- **Tabelas (3):** `tbl_edicao`, `tbl_trilha`, `tbl_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Sem alteração (já agrupava por id da trilha).
- **Linhas retornadas:** 97

```sql
SELECT ed.nr_edicao, t.cp_id_trilha, t.nm_trilha, COUNT(s.cp_id_submissao) AS submissoes_ultima_hora
FROM tbl_edicao ed
INNER JOIN tbl_trilha t ON ed.cp_id_edicao = t.ce_edicao
INNER JOIN tbl_submissao s ON t.cp_id_trilha = s.ce_trilha
WHERE s.dt_registro >= t.dt_fim_submissoes
  AND s.dt_registro < t.dt_fim_submissoes + INTERVAL '1' DAY
GROUP BY ed.nr_edicao, t.cp_id_trilha, t.nm_trilha;
```

## Q28 – Submissões sob cada coordenador de trilha

- **Categoria:** Intermediária
- **Objetivo:** Para cada coordenador de trilha, contar submissões da trilha e quantas aguardam decisão.
- **Requisitos associados:** RF4, RF14
- **Justificativa:** Distribui a carga de coordenação; LEFT JOIN mantém trilhas sem submissões.
- **Tabelas (4):** `tbl_comite`, `tbl_pessoa`, `tbl_trilha`, `tbl_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 97

```sql
SELECT p.cp_id_pessoa, p.nm_pessoa, t.cp_id_trilha, t.nm_trilha,
       COUNT(s.cp_id_submissao) AS submissoes,
       COUNT(CASE WHEN s.status_submissao IN ('SUBMETIDA', 'EM_REVISAO') THEN 1 END) AS aguardando_decisao
FROM tbl_comite c
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_trilha t ON t.cp_id_trilha = c.ce_trilha
LEFT JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
WHERE c.funcao = 'COORDENADOR_TRILHA'
GROUP BY p.cp_id_pessoa, p.nm_pessoa, t.cp_id_trilha, t.nm_trilha;
```

## Q29 – Submissões por mês com total acumulado por evento

- **Categoria:** Intermediária
- **Objetivo:** Contar submissões por mês de registro e o total acumulado no evento.
- **Requisitos associados:** RF6, RF37
- **Justificativa:** Série temporal para prever a chegada de submissões até o prazo.
- **Tabelas (4):** `tbl_submissao`, `tbl_trilha`, `tbl_edicao`, `tbl_evento`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 50

```sql
SELECT ev.cp_id_evento, ev.sg_evento,
       EXTRACT(YEAR FROM s.dt_registro) AS ano, EXTRACT(MONTH FROM s.dt_registro) AS mes,
       COUNT(*) AS submissoes,
       SUM(COUNT(*)) OVER (PARTITION BY ev.cp_id_evento
                           ORDER BY EXTRACT(YEAR FROM s.dt_registro), EXTRACT(MONTH FROM s.dt_registro)) AS acumulado
FROM tbl_submissao s
INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
INNER JOIN tbl_edicao ed ON ed.cp_id_edicao = t.ce_edicao
INNER JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.cp_id_evento, ev.sg_evento, EXTRACT(YEAR FROM s.dt_registro), EXTRACT(MONTH FROM s.dt_registro)
ORDER BY ev.cp_id_evento, ano, mes;
```

## Q30 – Pareceres submetidos por instituição do revisor

- **Categoria:** Intermediária
- **Objetivo:** Contar pareceres submetidos e revisores distintos pela instituição a que o revisor estava vinculado na data de entrega do parecer.
- **Requisitos associados:** RF5, RF42 (iii)
- **Justificativa:** Reconhece a contribuição institucional ao processo de revisão.
- **Tabelas (5):** `tbl_revisao`, `tbl_atribuicao_revisao`, `tbl_comite`, `tbl_vinculo_institucional`, `tbl_instituicao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 240

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(r.cp_id_revisao) AS pareceres,
       COUNT(DISTINCT c.ce_pessoa) AS revisores
FROM tbl_revisao r
INNER JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
INNER JOIN tbl_vinculo_institucional v
        ON v.ce_pessoa = c.ce_pessoa
       AND v.dt_inicio <= CAST(r.dt_submissao AS DATE)
       AND (v.dt_fim IS NULL OR v.dt_fim >= CAST(r.dt_submissao AS DATE))
INNER JOIN tbl_instituicao i ON i.cp_id_instituicao = v.ce_instituicao
WHERE r.status_revisao = 'SUBMETIDA'
GROUP BY i.cp_id_instituicao, i.nm_instituicao;
```

## Q31 – Revisores com carga acima da média global

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar participações no comitê cuja carga ativa (atribuições pendentes ou aceitas) supera a média entre os revisores com carga ativa.
- **Requisitos associados:** RF17, RF42 (iv)
- **Justificativa:** Controle de sobrecarga; a carga é medida por participação no comitê (ce_revisor), o mesmo nível da média, e convites recusados/removidos não contam como carga.
- **Tabelas (3):** `tbl_pessoa`, `tbl_comite`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT, SUBCONSULTA
- **Origem:** consulta do grupo; correção: Mesmo nível de agregação na consulta e na subconsulta (ce_revisor); só carga ativa; agrupamento por id.
- **Linhas retornadas:** 1817

```sql
SELECT com.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS carga
FROM tbl_pessoa p
INNER JOIN tbl_comite com ON p.cp_id_pessoa = com.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON com.cp_id_comite = atr.ce_revisor
WHERE atr.status_atribuicao IN ('PENDENTE', 'ACEITA')
GROUP BY com.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa
HAVING COUNT(atr.cp_id_atribuicao) > (
    SELECT AVG(carga.q) FROM (
        SELECT COUNT(a2.cp_id_atribuicao) AS q
        FROM tbl_atribuicao_revisao a2
        WHERE a2.status_atribuicao IN ('PENDENTE', 'ACEITA')
        GROUP BY a2.ce_revisor
    ) AS carga
);
```

## Q32 – Revisores acima da média de carga da própria trilha

- **Categoria:** Avançada
- **Objetivo:** Comparar a carga ativa de cada membro com a média dos membros com carga na mesma trilha.
- **Requisitos associados:** RF17, RF42 (iv)
- **Justificativa:** Complementa a Q31 com um critério local (por trilha), mais justo quando as trilhas têm demandas diferentes.
- **Tabelas (4):** `tbl_comite`, `tbl_atribuicao_revisao`, `tbl_trilha`, `tbl_pessoa`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 1817

```sql
WITH carga AS (
    SELECT c.ce_trilha, c.cp_id_comite, c.ce_pessoa, COUNT(a.cp_id_atribuicao) AS qtd
    FROM tbl_comite c
    INNER JOIN tbl_atribuicao_revisao a ON a.ce_revisor = c.cp_id_comite
    WHERE a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    GROUP BY c.ce_trilha, c.cp_id_comite, c.ce_pessoa
), comparada AS (
    SELECT carga.*, AVG(qtd) OVER (PARTITION BY ce_trilha) AS media_trilha
    FROM carga
)
SELECT t.cp_id_trilha, t.nm_trilha, p.cp_id_pessoa, p.nm_pessoa, x.qtd AS carga,
       ROUND(x.media_trilha, 2) AS media_trilha
FROM comparada x
INNER JOIN tbl_trilha t ON t.cp_id_trilha = x.ce_trilha
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = x.ce_pessoa
WHERE x.qtd > x.media_trilha
ORDER BY t.cp_id_trilha, carga DESC;
```

## Q33 – Submissões com falta de revisores alocados

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar submissões em revisão cujo número de atribuições ativas é menor que o desejado pela trilha.
- **Requisitos associados:** RF13, RF42 (v)
- **Justificativa:** Sinaliza onde alocar novos revisores; LEFT JOIN com filtro no ON mantém submissões sem nenhuma atribuição ativa.
- **Tabelas (3):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Restrita a submissões EM_REVISAO (as demais não precisam de revisores); agrupamento por id.
- **Linhas retornadas:** 835

```sql
SELECT tr.cp_id_trilha, tr.nm_trilha, sub.cp_id_submissao, sub.titulo_submissao,
       COUNT(atr.cp_id_atribuicao) AS alocados, tr.nr_revisores_desejado
FROM tbl_trilha tr
INNER JOIN tbl_submissao sub ON tr.cp_id_trilha = sub.ce_trilha
LEFT JOIN tbl_atribuicao_revisao atr
       ON sub.cp_id_submissao = atr.ce_submissao
      AND atr.status_atribuicao IN ('PENDENTE', 'ACEITA')
WHERE sub.status_submissao = 'EM_REVISAO'
GROUP BY tr.cp_id_trilha, tr.nm_trilha, sub.cp_id_submissao, sub.titulo_submissao, tr.nr_revisores_desejado
HAVING COUNT(atr.cp_id_atribuicao) < tr.nr_revisores_desejado;
```

## Q34 – Candidatos a revisor para submissões com déficit

- **Categoria:** Avançada
- **Objetivo:** Para cada submissão em revisão com menos revisores ativos que o desejado, contar membros do comitê da trilha interessados no tópico da submissão, ainda não atribuídos, que não são autores e sem conflito institucional.
- **Requisitos associados:** RF10, RF13, RF16, RF18
- **Justificativa:** Apoia a atribuição (manual ou automática) com candidatos elegíveis; os LEFT JOIN mantêm no resultado as submissões com déficit sem candidatos, inclusive as que não têm tópico cadastrado (0 candidatos).
- **Tabelas (8):** `tbl_submissao`, `tbl_trilha`, `tbl_atribuicao_revisao`, `tbl_aborda`, `tabela_imp_tem_interesse`, `tbl_comite`, `tbl_escreve`, `tbl_vinculo_institucional`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 835

```sql
WITH deficit AS (
    SELECT s.cp_id_submissao, s.ce_trilha,
           t.nr_revisores_desejado - COUNT(a.cp_id_atribuicao) AS faltam
    FROM tbl_submissao s
    INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
    LEFT JOIN tbl_atribuicao_revisao a
           ON a.ce_submissao = s.cp_id_submissao AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
    WHERE s.status_submissao = 'EM_REVISAO'
    GROUP BY s.cp_id_submissao, s.ce_trilha, t.nr_revisores_desejado
    HAVING COUNT(a.cp_id_atribuicao) < t.nr_revisores_desejado
)
SELECT d.cp_id_submissao, d.faltam, COUNT(DISTINCT c.cp_id_comite) AS candidatos_elegiveis
FROM deficit d
LEFT JOIN tbl_aborda ab ON ab.ce_submissao = d.cp_id_submissao
LEFT JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
LEFT JOIN tbl_comite c
       ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = d.ce_trilha AND c.situacao = 'ATIVO'
      AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a2
                      WHERE a2.ce_submissao = d.cp_id_submissao AND a2.ce_revisor = c.cp_id_comite)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e
                      WHERE e.ce_submissao = d.cp_id_submissao AND e.ce_pessoa = c.ce_pessoa)
      AND NOT EXISTS (SELECT 1 FROM tbl_escreve e2
                      INNER JOIN tbl_vinculo_institucional va ON va.cp_id_vinculo = e2.ce_vinculo
                      INNER JOIN tbl_vinculo_institucional vr ON vr.ce_pessoa = c.ce_pessoa AND vr.dt_fim IS NULL
                      WHERE e2.ce_submissao = d.cp_id_submissao AND va.ce_instituicao = vr.ce_instituicao)
GROUP BY d.cp_id_submissao, d.faltam
ORDER BY candidatos_elegiveis, d.cp_id_submissao;
```

## Q35 – Divergência alta entre notas de uma mesma submissão

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar submissões com ao menos dois pareceres submetidos e amplitude de notas >= 3.
- **Requisitos associados:** RF42 (x)
- **Justificativa:** Sinaliza necessidade de discussão no comitê ou de parecer adicional.
- **Tabelas (3):** `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Agrupamento por cp_id_submissao.
- **Linhas retornadas:** 1032

```sql
SELECT sub.cp_id_submissao, sub.titulo_submissao,
       MAX(rev.nota_geral) AS mx, MIN(rev.nota_geral) AS mn,
       MAX(rev.nota_geral) - MIN(rev.nota_geral) AS divergencia
FROM tbl_submissao sub
INNER JOIN tbl_atribuicao_revisao atr ON sub.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
WHERE rev.status_revisao = 'SUBMETIDA'
GROUP BY sub.cp_id_submissao, sub.titulo_submissao
HAVING COUNT(rev.cp_id_revisao) >= 2
   AND MAX(rev.nota_geral) - MIN(rev.nota_geral) >= 3;
```

## Q36 – Submissões com média destoante da trilha

- **Categoria:** Avançada
- **Objetivo:** Listar submissões cuja nota média se afasta mais de 1,5 desvio padrão da média das submissões da trilha.
- **Requisitos associados:** RF25, RF42 (x)
- **Justificativa:** Identifica avaliações atípicas para revisão editorial; a média e o desvio da trilha vêm de funções de janela.
- **Tabelas (3):** `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 367

```sql
WITH medias AS (
    SELECT s.cp_id_submissao, s.ce_trilha, s.status_submissao,
           AVG(r.nota_geral) AS media_sub, COUNT(*) AS pareceres
    FROM tbl_submissao s
    INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
    GROUP BY s.cp_id_submissao, s.ce_trilha, s.status_submissao
)
SELECT x.ce_trilha, x.cp_id_submissao, x.status_submissao, x.pareceres,
       ROUND(x.media_sub, 2) AS media_sub, ROUND(x.media_trilha, 2) AS media_trilha,
       ROUND(x.dp_trilha, 2) AS dp_trilha
FROM (SELECT m.*, AVG(m.media_sub) OVER (PARTITION BY m.ce_trilha) AS media_trilha,
             STDDEV_SAMP(m.media_sub) OVER (PARTITION BY m.ce_trilha) AS dp_trilha
      FROM medias m) x
WHERE x.dp_trilha > 0
  AND ABS(x.media_sub - x.media_trilha) > 1.5 * x.dp_trilha
ORDER BY x.ce_trilha, x.media_sub DESC;
```

## Q37 – Três revisores mais rápidos de cada trilha

- **Categoria:** Avançada
- **Objetivo:** Classificar, em cada trilha, os revisores (com ao menos 2 pareceres) pelo tempo médio entre atribuição e entrega.
- **Requisitos associados:** RF17, RF37
- **Justificativa:** Reconhece revisores ágeis e apoia a escolha de revisores para prazos curtos; RANK mantém empates.
- **Tabelas (4):** `tbl_revisao`, `tbl_atribuicao_revisao`, `tbl_comite`, `tbl_pessoa`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 323

```sql
WITH tempos AS (
    SELECT c.ce_trilha, c.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa, COUNT(*) AS pareceres,
           AVG(r.dt_submissao - a.dt_atribuicao) AS tempo_medio
    FROM tbl_revisao r
    INNER JOIN tbl_atribuicao_revisao a ON a.cp_id_atribuicao = r.ce_atribuicao
    INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
    INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = c.ce_pessoa
    WHERE r.status_revisao = 'SUBMETIDA'
    GROUP BY c.ce_trilha, c.cp_id_comite, p.cp_id_pessoa, p.nm_pessoa
    HAVING COUNT(*) >= 2
)
SELECT x.ce_trilha, x.cp_id_pessoa, x.nm_pessoa, x.pareceres, x.tempo_medio, x.posicao
FROM (SELECT t.*, RANK() OVER (PARTITION BY t.ce_trilha ORDER BY t.tempo_medio) AS posicao
      FROM tempos t) x
WHERE x.posicao <= 3
ORDER BY x.ce_trilha, x.posicao;
```

## Q38 – Pareceres entregues após o prazo de revisão da trilha

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar pareceres submetidos após o dia do prazo de revisões, com o total de atrasos da trilha.
- **Requisitos associados:** RF37, RF42 (vi)
- **Justificativa:** Monitora o cumprimento de prazos; o prazo é uma data, logo o atraso começa no dia seguinte (>= prazo + 1 dia).
- **Tabelas (6):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`, `tbl_comite`, `tbl_pessoa`
- **Operações:** JOIN, WINDOW, COUNT
- **Origem:** consulta do grupo; correção: Removida subconsulta artificial (relia a própria trilha); atraso = após o dia do prazo.
- **Linhas retornadas:** 333

```sql
SELECT tr.cp_id_trilha, tr.nm_trilha, p.cp_id_pessoa, p.nm_pessoa, tr.dt_fim_revisoes, rev.dt_submissao,
       COUNT(rev.cp_id_revisao) OVER (PARTITION BY tr.cp_id_trilha) AS total_atrasos_trilha
FROM tbl_trilha tr
INNER JOIN tbl_submissao sub ON tr.cp_id_trilha = sub.ce_trilha
INNER JOIN tbl_atribuicao_revisao atr ON sub.cp_id_submissao = atr.ce_submissao
INNER JOIN tbl_revisao rev ON atr.cp_id_atribuicao = rev.ce_atribuicao
INNER JOIN tbl_comite com ON atr.ce_revisor = com.cp_id_comite
INNER JOIN tbl_pessoa p ON com.ce_pessoa = p.cp_id_pessoa
WHERE rev.status_revisao = 'SUBMETIDA'
  AND rev.dt_submissao >= tr.dt_fim_revisoes + INTERVAL '1' DAY;
```

## Q39 – Aceitos ainda sem versão final (camera-ready)

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar submissões aceitas sem versão FINAL, com o total de pendências da trilha.
- **Requisitos associados:** RF35, RF42 (xiv)
- **Justificativa:** Cobrança da versão final antes da publicação; anti-junção via NOT EXISTS.
- **Tabelas (3):** `tbl_submissao`, `tbl_trilha`, `tbl_versao_submissao`
- **Operações:** JOIN, SUBCONSULTA, WINDOW, COUNT
- **Origem:** consulta do grupo; correção: Inclui cp_id_submissao na saída.
- **Linhas retornadas:** 143

```sql
SELECT sub.cp_id_submissao, sub.titulo_submissao, tr.nm_trilha,
       COUNT(sub.cp_id_submissao) OVER (PARTITION BY tr.cp_id_trilha) AS total_sem_final_trilha
FROM tbl_submissao sub
INNER JOIN tbl_trilha tr ON sub.ce_trilha = tr.cp_id_trilha
WHERE sub.status_submissao = 'ACEITA'
  AND NOT EXISTS (
      SELECT 1
      FROM tbl_versao_submissao ver
      WHERE ver.ce_submissao = sub.cp_id_submissao
        AND ver.tp_versao = 'FINAL'
  );
```

## Q40 – Cobertura temática do comitê por tópico

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Para cada tópico, comparar a demanda (submissões) com a oferta (membros distintos e ativos do comitê da mesma trilha interessados no tópico).
- **Requisitos associados:** RF9, RF10, RF42 (vii)
- **Justificativa:** Revela tópicos sem revisores qualificados; a oferta considera apenas membros ATIVOS do comitê da trilha do tópico (convidados e inativos não estão disponíveis para revisar).
- **Tabelas (5):** `tbl_topico`, `tbl_trilha`, `tbl_aborda`, `tabela_imp_tem_interesse`, `tbl_comite`
- **Operações:** JOIN, SUBCONSULTA, COUNT
- **Origem:** consulta do grupo; correção: nm_trilha na saída (antes a junção não era usada); oferta restrita a membros ATIVOS do comitê da trilha, sem duplicar pessoas.
- **Linhas retornadas:** 5000

```sql
SELECT tr.cp_id_trilha, tr.nm_trilha, top.cp_id_topico, top.nm_topico,
       (SELECT COUNT(*) FROM tbl_aborda ab WHERE ab.ce_topico = top.cp_id_topico) AS demanda,
       (SELECT COUNT(DISTINCT ti.ce_pessoa)
        FROM tabela_imp_tem_interesse ti
        INNER JOIN tbl_comite c
                ON ti.ce_pessoa = c.ce_pessoa AND c.ce_trilha = top.ce_trilha AND c.situacao = 'ATIVO'
        WHERE ti.ce_topico = top.cp_id_topico) AS oferta
FROM tbl_topico top
INNER JOIN tbl_trilha tr ON top.ce_trilha = tr.cp_id_trilha;
```

## Q41 – Tópicos com demanda e sem nenhum revisor interessado

- **Categoria:** Avançada
- **Objetivo:** Listar tópicos com submissões para os quais nenhum membro ATIVO do comitê da trilha declarou interesse.
- **Requisitos associados:** RF9, RF10, RF42 (vii)
- **Justificativa:** Aponta lacunas de expertise que exigem convite de novos revisores.
- **Tabelas (5):** `tbl_topico`, `tbl_trilha`, `tbl_aborda`, `tabela_imp_tem_interesse`, `tbl_comite`
- **Operações:** JOIN, SUBCONSULTA, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 194

```sql
SELECT t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico, COUNT(ab.ce_submissao) AS submissoes
FROM tbl_topico tp
INNER JOIN tbl_trilha t ON t.cp_id_trilha = tp.ce_trilha
INNER JOIN tbl_aborda ab ON ab.ce_topico = tp.cp_id_topico
WHERE NOT EXISTS (
    SELECT 1
    FROM tabela_imp_tem_interesse ti
    INNER JOIN tbl_comite c
            ON c.ce_pessoa = ti.ce_pessoa AND c.ce_trilha = tp.ce_trilha AND c.situacao = 'ATIVO'
    WHERE ti.ce_topico = tp.cp_id_topico
)
GROUP BY t.cp_id_trilha, t.nm_trilha, tp.cp_id_topico, tp.nm_topico
ORDER BY submissoes DESC, tp.cp_id_topico;
```

## Q42 – Instituições com taxa de aceitação acima da geral

- **Categoria:** Avançada
- **Objetivo:** Listar instituições (com ao menos 3 submissões decididas) cuja taxa de aceitação supera a taxa geral.
- **Requisitos associados:** RF5, RF42 (xii)
- **Justificativa:** Comparação relativa de desempenho institucional; a taxa geral vem de subconsulta escalar.
- **Tabelas (4):** `tbl_instituicao`, `tbl_vinculo_institucional`, `tbl_escreve`, `tbl_submissao`
- **Operações:** JOIN, GROUP BY, COUNT, SUBCONSULTA
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 105

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao,
       COUNT(DISTINCT s.cp_id_submissao) AS decididas,
       COUNT(DISTINCT CASE WHEN s.status_submissao = 'ACEITA' THEN s.cp_id_submissao END) AS aceitas,
       ROUND(1.0 * COUNT(DISTINCT CASE WHEN s.status_submissao = 'ACEITA' THEN s.cp_id_submissao END)
                 / COUNT(DISTINCT s.cp_id_submissao), 3) AS taxa_aceitacao
FROM tbl_instituicao i
INNER JOIN tbl_vinculo_institucional v ON v.ce_instituicao = i.cp_id_instituicao
INNER JOIN tbl_escreve e ON e.ce_vinculo = v.cp_id_vinculo
INNER JOIN tbl_submissao s ON s.cp_id_submissao = e.ce_submissao
WHERE s.status_submissao IN ('ACEITA', 'REJEITADA')
GROUP BY i.cp_id_instituicao, i.nm_instituicao
HAVING COUNT(DISTINCT s.cp_id_submissao) >= 3
   AND 1.0 * COUNT(DISTINCT CASE WHEN s.status_submissao = 'ACEITA' THEN s.cp_id_submissao END)
           / COUNT(DISTINCT s.cp_id_submissao)
       > (SELECT 1.0 * COUNT(CASE WHEN s2.status_submissao = 'ACEITA' THEN 1 END) / COUNT(*)
          FROM tbl_submissao s2
          WHERE s2.status_submissao IN ('ACEITA', 'REJEITADA'))
ORDER BY taxa_aceitacao DESC, i.cp_id_instituicao;
```

## Q43 – Decisões contrárias à maioria dos pareceres

- **Categoria:** Avançada
- **Objetivo:** Listar submissões aceitas com maioria de recomendações REJEITAR, ou rejeitadas com maioria favorável.
- **Requisitos associados:** RF26, RF31
- **Justificativa:** Auditoria de consistência editorial entre pareceres e decisão.
- **Tabelas (4):** `tbl_atribuicao_revisao`, `tbl_revisao`, `tbl_submissao`, `tbl_trilha`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 494

```sql
WITH votos AS (
    SELECT a.ce_submissao, COUNT(*) AS pareceres,
           COUNT(CASE WHEN r.recomendacao IN ('ACEITAR', 'ACEITAR_COM_RESSALVAS') THEN 1 END) AS favoraveis,
           COUNT(CASE WHEN r.recomendacao = 'REJEITAR' THEN 1 END) AS contrarios
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
    GROUP BY a.ce_submissao
)
SELECT t.cp_id_trilha, t.nm_trilha, s.cp_id_submissao, s.titulo_submissao, s.status_submissao,
       v.pareceres, v.favoraveis, v.contrarios
FROM tbl_submissao s
INNER JOIN votos v ON v.ce_submissao = s.cp_id_submissao
INNER JOIN tbl_trilha t ON t.cp_id_trilha = s.ce_trilha
WHERE (s.status_submissao = 'ACEITA' AND v.contrarios > v.favoraveis)
   OR (s.status_submissao = 'REJEITADA' AND v.favoraveis > v.contrarios)
ORDER BY t.cp_id_trilha, s.cp_id_submissao;
```

## Q44 – Membros ativos do comitê sem nenhuma atribuição

- **Categoria:** Avançada
- **Objetivo:** Listar membros ativos que nunca receberam atribuição, com o total de ociosos na trilha.
- **Requisitos associados:** RF14, RF17
- **Justificativa:** Equilíbrio de carga: membros ociosos são candidatos naturais para novas alocações.
- **Tabelas (4):** `tbl_comite`, `tbl_trilha`, `tbl_pessoa`, `tbl_atribuicao_revisao`
- **Operações:** JOIN, SUBCONSULTA, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 2403

```sql
SELECT t.cp_id_trilha, t.nm_trilha, p.cp_id_pessoa, p.nm_pessoa, c.funcao,
       COUNT(*) OVER (PARTITION BY t.cp_id_trilha) AS ociosos_na_trilha
FROM tbl_comite c
INNER JOIN tbl_trilha t ON t.cp_id_trilha = c.ce_trilha
INNER JOIN tbl_pessoa p ON p.cp_id_pessoa = c.ce_pessoa
WHERE c.situacao = 'ATIVO'
  AND NOT EXISTS (SELECT 1 FROM tbl_atribuicao_revisao a WHERE a.ce_revisor = c.cp_id_comite)
ORDER BY t.cp_id_trilha, p.cp_id_pessoa;
```

## Q45 – Trilha com maior taxa de rejeição em cada edição

- **Categoria:** Avançada
- **Objetivo:** Em cada edição, identificar a(s) trilha(s) com maior proporção de rejeições entre as submissões decididas.
- **Requisitos associados:** RF2, RF31
- **Justificativa:** Indicador de seletividade das trilhas; RANK mantém empates na primeira posição.
- **Tabelas (4):** `tbl_trilha`, `tbl_submissao`, `tbl_edicao`, `tbl_evento`
- **Operações:** SUBCONSULTA, JOIN, GROUP BY, WINDOW, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 26

```sql
WITH taxa AS (
    SELECT t.ce_edicao, t.cp_id_trilha, t.nm_trilha, COUNT(*) AS decididas,
           COUNT(CASE WHEN s.status_submissao = 'REJEITADA' THEN 1 END) AS rejeitadas
    FROM tbl_trilha t
    INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
    WHERE s.status_submissao IN ('ACEITA', 'REJEITADA')
    GROUP BY t.ce_edicao, t.cp_id_trilha, t.nm_trilha
)
SELECT ev.sg_evento, ed.cp_id_edicao, x.cp_id_trilha, x.nm_trilha, x.decididas, x.rejeitadas,
       ROUND(x.taxa_rejeicao, 3) AS taxa_rejeicao
FROM (SELECT taxa.*, 1.0 * rejeitadas / decididas AS taxa_rejeicao,
             RANK() OVER (PARTITION BY ce_edicao ORDER BY 1.0 * rejeitadas / decididas DESC) AS posicao
      FROM taxa) x
INNER JOIN tbl_edicao ed ON ed.cp_id_edicao = x.ce_edicao
INNER JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE x.posicao = 1
ORDER BY ed.cp_id_edicao, x.cp_id_trilha;
```

## Q46 – Pareceres de aceitos com nota inferior a algum rejeitado da trilha

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar pareceres submetidos de trabalhos aceitos com nota menor que a de algum parecer de trabalho rejeitado na mesma trilha, com o total de casos por trilha.
- **Requisitos associados:** RF31
- **Justificativa:** Audita possíveis inconsistências editoriais; considera apenas pareceres submetidos dos dois lados.
- **Tabelas (3):** `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_revisao`
- **Operações:** JOIN, SUBCONSULTA, WINDOW, COUNT
- **Origem:** consulta do grupo; correção: Somente pareceres SUBMETIDA nos dois lados; ids na saída.
- **Linhas retornadas:** 1558

```sql
SELECT s_aceito.ce_trilha, s_aceito.cp_id_submissao, s_aceito.titulo_submissao, r_aceito.nota_geral,
       COUNT(r_aceito.cp_id_revisao) OVER (PARTITION BY s_aceito.ce_trilha) AS qtd_casos_trilha
FROM tbl_submissao s_aceito
INNER JOIN tbl_atribuicao_revisao atr_a ON s_aceito.cp_id_submissao = atr_a.ce_submissao
INNER JOIN tbl_revisao r_aceito ON atr_a.cp_id_atribuicao = r_aceito.ce_atribuicao
WHERE s_aceito.status_submissao = 'ACEITA'
  AND r_aceito.status_revisao = 'SUBMETIDA'
  AND r_aceito.nota_geral < ANY (
      SELECT r_rej.nota_geral
      FROM tbl_submissao s_rej
      INNER JOIN tbl_atribuicao_revisao atr_r ON s_rej.cp_id_submissao = atr_r.ce_submissao
      INNER JOIN tbl_revisao r_rej ON atr_r.cp_id_atribuicao = r_rej.ce_atribuicao
      WHERE s_rej.status_submissao = 'REJEITADA'
        AND r_rej.status_revisao = 'SUBMETIDA'
        AND s_rej.ce_trilha = s_aceito.ce_trilha
  );
```

## Q47 – Atribuições a especialistas no tema da submissão

- **Categoria:** Avançada
- **Objetivo:** Por trilha, contar atribuições ativas e quantas foram para revisores com expertise >= 4 em um tópico da submissão.
- **Requisitos associados:** RF10, RF16
- **Justificativa:** Mede a qualidade da alocação (aderência temática) por trilha.
- **Tabelas (6):** `tbl_trilha`, `tbl_submissao`, `tbl_atribuicao_revisao`, `tbl_comite`, `tbl_aborda`, `tabela_imp_tem_interesse`
- **Operações:** JOIN, SUBCONSULTA, GROUP BY, COUNT
- **Origem:** elaborada nesta etapa para completar o conjunto de 50 consultas.
- **Linhas retornadas:** 97

```sql
SELECT t.cp_id_trilha, t.nm_trilha, COUNT(a.cp_id_atribuicao) AS atribuicoes_ativas,
       COUNT(CASE WHEN EXISTS (
                 SELECT 1
                 FROM tbl_aborda ab
                 INNER JOIN tabela_imp_tem_interesse ti ON ti.ce_topico = ab.ce_topico
                 WHERE ab.ce_submissao = a.ce_submissao
                   AND ti.ce_pessoa = c.ce_pessoa
                   AND ti.nivel_expertise >= 4) THEN 1 END) AS com_especialista
FROM tbl_trilha t
INNER JOIN tbl_submissao s ON s.ce_trilha = t.cp_id_trilha
INNER JOIN tbl_atribuicao_revisao a ON a.ce_submissao = s.cp_id_submissao
INNER JOIN tbl_comite c ON c.cp_id_comite = a.ce_revisor
WHERE a.status_atribuicao IN ('PENDENTE', 'ACEITA')
GROUP BY t.cp_id_trilha, t.nm_trilha;
```

## Q48 – Submissões com revisor designado do mesmo país e de outra instituição

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar submissões com ao menos uma atribuição ativa (PENDENTE ou ACEITA) a revisor do mesmo país do autor e vinculado, na data da atribuição, a instituição diferente da declarada pelo autor.
- **Requisitos associados:** RF5, RF18
- **Justificativa:** Controle de diversidade geográfica sem conflito institucional na alocação de revisores; o controle é feito na designação (antes do parecer), por isso considera atribuições ativas e não exige parecer submetido.
- **Tabelas (6):** `tbl_submissao`, `tbl_escreve`, `tbl_pessoa`, `tbl_vinculo_institucional`, `tbl_atribuicao_revisao`, `tbl_comite`
- **Operações:** JOIN, GROUP BY, COUNT, SUBCONSULTA
- **Origem:** consulta do grupo; correção: Título corrigido (designação, não avaliação); só atribuições ativas; vínculo do revisor vigente na data da atribuição.
- **Linhas retornadas:** 982

```sql
SELECT s.cp_id_submissao, s.titulo_submissao, COUNT(DISTINCT e.ce_pessoa) AS qtd_autores
FROM tbl_submissao s
INNER JOIN tbl_escreve e ON s.cp_id_submissao = e.ce_submissao
INNER JOIN tbl_pessoa p_autor ON e.ce_pessoa = p_autor.cp_id_pessoa
INNER JOIN tbl_vinculo_institucional vi_autor ON e.ce_vinculo = vi_autor.cp_id_vinculo
WHERE EXISTS (
    SELECT 1
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_comite c ON a.ce_revisor = c.cp_id_comite
    INNER JOIN tbl_pessoa p_revisor ON c.ce_pessoa = p_revisor.cp_id_pessoa
    INNER JOIN tbl_vinculo_institucional vi_revisor
            ON p_revisor.cp_id_pessoa = vi_revisor.ce_pessoa
           AND vi_revisor.dt_inicio <= CAST(a.dt_atribuicao AS DATE)
           AND (vi_revisor.dt_fim IS NULL OR vi_revisor.dt_fim >= CAST(a.dt_atribuicao AS DATE))
    WHERE a.ce_submissao = s.cp_id_submissao
      AND a.status_atribuicao IN ('PENDENTE', 'ACEITA')
      AND p_autor.pais_pessoa = p_revisor.pais_pessoa
      AND p_autor.cp_id_pessoa <> p_revisor.cp_id_pessoa
      AND vi_autor.ce_instituicao <> vi_revisor.ce_instituicao
)
GROUP BY s.cp_id_submissao, s.titulo_submissao;
```

## Q49 – Instituições sem nenhum trabalho rejeitado

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Listar instituições cujos autores (vínculo declarado) não têm submissão rejeitada, com o total de submissões.
- **Requisitos associados:** RF5, RF42 (xii, xv)
- **Justificativa:** Indicador de aproveitamento institucional; COUNT(DISTINCT) evita contagem inflada.
- **Tabelas (4):** `tbl_instituicao`, `tbl_vinculo_institucional`, `tbl_escreve`, `tbl_submissao`
- **Operações:** JOIN, GROUP BY, COUNT
- **Origem:** consulta do grupo; correção: Vínculo declarado na autoria; COUNT(DISTINCT); agrupamento por id.
- **Linhas retornadas:** 185

```sql
SELECT i.cp_id_instituicao, i.nm_instituicao, COUNT(DISTINCT s.cp_id_submissao) AS total_submissoes
FROM tbl_instituicao i
INNER JOIN tbl_vinculo_institucional vi ON i.cp_id_instituicao = vi.ce_instituicao
INNER JOIN tbl_escreve e ON e.ce_vinculo = vi.cp_id_vinculo
INNER JOIN tbl_submissao s ON e.ce_submissao = s.cp_id_submissao
GROUP BY i.cp_id_instituicao, i.nm_instituicao
HAVING COUNT(CASE WHEN s.status_submissao = 'REJEITADA' THEN 1 END) = 0;
```

## Q50 – Revisores que avaliaram as submissões mais bem ranqueadas

- **Categoria:** Avançada (selecionada para otimização)
- **Objetivo:** Classificar as submissões pela média das notas (desempate: número de pareceres) e contar, por revisor, os pareceres submetidos para submissões com posição <= 10.
- **Requisitos associados:** RF42 (iii, xi)
- **Justificativa:** Identifica revisores envolvidos nos melhores trabalhos; RANK inclui empates na 10ª posição. O esquema permite parecer SUBMETIDA sem nota, por isso a média usa apenas pareceres com nota: uma submissão sem nenhuma nota não entra no ranking (em ORDER BY ... DESC o PostgreSQL ordena NULL primeiro).
- **Tabelas (4):** `tbl_atribuicao_revisao`, `tbl_revisao`, `tbl_pessoa`, `tbl_comite`
- **Operações:** JOIN, GROUP BY, WINDOW, COUNT, SUBCONSULTA
- **Origem:** consulta do grupo; correção: Ranking só com pareceres SUBMETIDA e com nota (NULL ia para o topo em ORDER BY DESC); desempate explícito; conta só pareceres submetidos; agrupamento por id; junção desnecessária com tbl_submissao removida.
- **Linhas retornadas:** 60

```sql
WITH media_sub AS (
    SELECT a.ce_submissao, AVG(r.nota_geral) AS media, COUNT(*) AS pareceres
    FROM tbl_atribuicao_revisao a
    INNER JOIN tbl_revisao r ON r.ce_atribuicao = a.cp_id_atribuicao
    WHERE r.status_revisao = 'SUBMETIDA'
      AND r.nota_geral IS NOT NULL
    GROUP BY a.ce_submissao
), ranking AS (
    SELECT ce_submissao, RANK() OVER (ORDER BY media DESC, pareceres DESC) AS rk
    FROM media_sub
)
SELECT p.cp_id_pessoa, p.nm_pessoa, COUNT(atr.cp_id_atribuicao) AS avaliou_top10
FROM tbl_pessoa p
INNER JOIN tbl_comite c ON p.cp_id_pessoa = c.ce_pessoa
INNER JOIN tbl_atribuicao_revisao atr ON c.cp_id_comite = atr.ce_revisor
INNER JOIN tbl_revisao r ON r.ce_atribuicao = atr.cp_id_atribuicao AND r.status_revisao = 'SUBMETIDA'
WHERE atr.ce_submissao IN (SELECT ce_submissao FROM ranking WHERE rk <= 10)
GROUP BY p.cp_id_pessoa, p.nm_pessoa;
```
