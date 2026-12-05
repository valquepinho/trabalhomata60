# Plano de readequação e normalização – ScienceReview (Marco 2)

Artefatos relacionados: `../banco/01_schema.sql` (esquema final), `../banco/02_povoamento.sql` (carga),
`../banco/03_validacao.sql` (verificação), `../modelagens/` (modelos conceitual e lógico).

## 1. Escopo e premissas

- Ponto de partida: `schema_3fn (2).sql`, produzido pelo grupo após o Marco 1 (17 tabelas e 1 visão).
  O DDL original do Marco 1 não estava entre os materiais; as alterações em relação a ele ([N1]–[N4])
  são descritas conforme o relatório do grupo e os comentários do próprio script.
- O professor autorizou entregar o Marco 2 sem corrigir todos os apontamentos do Marco 1, mas a
  normalização é obrigatória (transcrição, 00:04:39). Por isso só foram feitas alterações exigidas pela
  normalização, pela integridade necessária às consultas ou pela correção de inconsistências do esquema.
- Requisitos: os identificadores (RF1…RF44; RF42 com subitens i–xv) são os citados no relatório do
  grupo. O documento de requisitos não estava disponível; o significado de cada RF foi inferido do uso
  no relatório e deve ser conferido pelo grupo.

## 2. Método

Para cada tabela: (1) identificação das chaves candidatas – conjuntos mínimos de atributos que
identificam a tupla –, distinguindo-as das superchaves (conjuntos que contêm uma chave, como
`(cp_id_vinculo, ce_pessoa)`, declarados UNIQUE apenas para servir de alvo a FKs compostas);
(2) levantamento das dependências funcionais (DF) não triviais a partir da semântica do minimundo;
(3) verificação da 1FN (atomicidade, ausência de grupos repetitivos), da 2FN (ausência de dependência
parcial de chave candidata composta) e da 3FN, pela definição de Zaniolo: para toda DF não trivial
X → A, X é superchave **ou** A é atributo primo (pertence a alguma chave candidata). Quando a 3FN é
satisfeita apenas pela segunda condição, a relação viola a Forma Normal de Boyce-Codd (FNBC), o que é
registrado como redundância controlada.

Separamos três tipos de problema, que não devem ser confundidos:

| Tipo | Natureza | Exemplos neste trabalho |
|---|---|---|
| Normalização | DF que causa redundância e anomalias | [N1], [N4] |
| Integridade referencial | FK que não impede combinações inválidas | [N2], RN1–RN3 |
| Regra de negócio / domínio | restrição que nenhuma DF expressa | [N3], CHECKs, ck_trilha_prazos |

## 3. Análise por tabela (esquema final)

| Tabela | Chaves candidatas | DFs não triviais relevantes | 1FN | 2FN | 3FN | FNBC |
|---|---|---|---|---|---|---|
| tbl_pessoa | cp_id_pessoa; email_principal (cd_orcid é UNIQUE mas opcional; por admitir nulos não é chave candidata) | cp_id → demais | ✔ | ✔ | ✔ | ✔ |
| tbl_instituicao | cp_id_instituicao | cp_id → demais. Não se assume cidade → uf (há cidades homônimas em UFs/países distintos) | ✔ | ✔ | ✔ | ✔ |
| tbl_vinculo_institucional | cp_id_vinculo; (ce_pessoa, ce_instituicao, dt_inicio) | cp_id → pessoa, instituição, período | ✔ | ✔ | ✔ | ✔ |
| tbl_evento | cp_id_evento; sg_evento | cp_id → demais | ✔ | ✔ | ✔ | ✔ |
| tbl_edicao | cp_id_edicao; (ce_evento, ano(dt_inicio)) | cp_id → ce_evento, nr_edicao, datas | ✔ | ✔ | ✔ | ✔ (após [N1]) |
| tabela_imp_se_inscreve | (ce_edicao, ce_pessoa) | — (só chave) | ✔ | ✔ | ✔ | ✔ |
| tbl_trilha | cp_id_trilha; (ce_edicao, nm_trilha) | cp_id → edição, nome, regras, 6 prazos | ✔ | ✔ | ✔ | ✔ |
| tbl_comite | cp_id_comite; (ce_trilha, ce_pessoa, funcao) | cp_id → trilha, pessoa, função, situação, período | ✔ | ✔ | ✔ | ✔ |
| tbl_artigo | cp_id_artigo | cp_id → título, idioma, criação | ✔ | ✔ | ✔ | ✔ |
| tbl_submissao | cp_id_submissao; (ce_artigo, ce_trilha) | cp_id → artigo, trilha, título/resumo/idioma submetidos, registro, status | ✔ | ✔ | ✔ | ✔ |
| tbl_versao_submissao | cp_id_versao; (ce_submissao, nr_versao) | cp_id → submissão, nº, tipo, envio, arquivo | ✔ | ✔ | ✔ | ✔ |
| tbl_escreve | (ce_submissao, ce_pessoa); (ce_submissao, nr_ordem_autor) | ce_vinculo → ce_pessoa [R1] | ✔ | ✔ | ✔ | ✘ (controlada) |
| tbl_topico | cp_id_topico; (ce_trilha, nm_topico) | cp_id → trilha, nome, descrição | ✔ | ✔ | ✔ | ✔ |
| tbl_aborda | (ce_submissao, ce_topico) | — (após [N4]) | ✔ | ✔ | ✔ | ✔ |
| tabela_imp_tem_interesse | (ce_pessoa, ce_topico) | (ce_pessoa, ce_topico) → nivel_expertise | ✔ | ✔ | ✔ | ✔ |
| tbl_atribuicao_revisao | cp_id_atribuicao; (ce_submissao, ce_revisor, nr_rodada); (ce_versao, ce_revisor, nr_rodada), implicada por ce_versao → ce_submissao | ce_versao → ce_submissao [R2] | ✔ | ✔ | ✔ | ✘ (controlada) |
| tbl_revisao | cp_id_revisao; ce_atribuicao | cp_id → atribuição, datas, status, nota, recomendação, comentários | ✔ | ✔ | ✔ | ✔ |

Observações sobre a 1FN: os seis prazos de `tbl_trilha` não formam grupo repetitivo, pois cada um tem
semântica própria e o conjunto é fixo; `titulo/resumo/idioma_submissao` não dependem de `ce_artigo`
(são o retrato do que foi submetido, que pode diferir da obra), logo não há dependência transitiva
cp_id_submissao → ce_artigo → título. Em `tbl_revisao`, a recomendação não é função da nota (é escolha do
revisor), portanto não há DF nota → recomendação.

## 4. Alterações aplicadas

### [N1] `tbl_edicao`: remoção de `ano_edicao` (normalização – FNBC)
- DF: `dt_inicio → ano_edicao` (o ano é derivado da data).
- **Correção da justificativa do relatório anterior:** como `(ce_evento, ano_edicao)` era chave
  candidata (UNIQUE), `ano_edicao` era atributo primo; logo a DF **não** violava a 3FN pela definição
  formal, e sim a FNBC (`dt_inicio` não é superchave). A remoção continua correta: o atributo derivado
  permitia a anomalia de atualização (alterar `dt_inicio` sem alterar `ano_edicao`).
- Implementação: coluna removida; unicidade evento × ano por índice único sobre expressão
  `uq_edicao_evento_ano (ce_evento, EXTRACT(YEAR FROM dt_inicio))` (recurso do PostgreSQL);
  visão `vw_edicao` expõe o ano calculado. Requisitos: RF1 (série histórica de edições).

### [N4] Remoção de `ce_trilha` de `tbl_aborda` e de `tbl_atribuicao_revisao` (normalização – 2FN/3FN)
- `tbl_aborda(ce_submissao, ce_topico, ce_trilha)`: `ce_submissao → ce_trilha` é dependência parcial da
  chave composta → violação da **2FN** (repetição da trilha a cada tópico da submissão; anomalia de
  atualização se a submissão mudar de trilha).
- `tbl_atribuicao_revisao(..., ce_submissao, ce_trilha)`: `cp_id_atribuicao → ce_submissao → ce_trilha`,
  com `ce_trilha` não primo → dependência transitiva, violação da **3FN**.
- Consequência (documentada, não escondida): as FKs compostas que usavam `ce_trilha` garantiam
  declarativamente as regras RN1 (revisor do comitê da trilha da submissão) e RN2 (tópico da mesma
  trilha). Após a normalização essas regras não são mais expressas por FK; como a perda de garantia foi
  causada pela própria normalização, ela é restaurada pelos gatilhos [M4] (Seção 4.1).
- Requisitos: RF9, RF15, RF44.

### [M2] Remoção de superchaves órfãs (limpeza de esquema)
`UNIQUE (cp_id_comite, ce_trilha)`, `UNIQUE (cp_id_submissao, ce_trilha)` e `UNIQUE (cp_id_topico, ce_trilha)`
existiam apenas como alvo das FKs compostas eliminadas em [N4]. Como contêm a chave primária, são
superchaves sem valor de integridade; mantinham índices extras (custo de escrita e caminhos de acesso que
distorceriam o baseline do estudo de indexação).

### [N2] FK composta `tbl_escreve (ce_vinculo, ce_pessoa) → tbl_vinculo_institucional` (integridade)
Não é normalização: corrige uma falha de integridade referencial em que o autor podia declarar o vínculo
de outra pessoa (testes E05-I1/E05-U1 relatados pelo grupo). Requer a restrição
`uq_vinculo_id_pessoa UNIQUE (cp_id_vinculo, ce_pessoa)`, que é uma **superchave** (contém a PK
`cp_id_vinculo`), não uma chave candidata mínima: o PostgreSQL exige UNIQUE/PK sobre as colunas referenciadas
por uma FK. O mesmo vale para `uq_versao_id_submissao (cp_id_versao, ce_submissao)`, alvo da FK de [R2]. Com `ce_vinculo` nulo (MATCH SIMPLE), a FK não se aplica:
o autor pode não declarar afiliação. Requisitos: RF5, RF7, RF20.

### [N3] Índice único parcial `uq_escreve_responsavel (ce_submissao) WHERE in_responsavel` (regra de negócio)
Garante no máximo um autor responsável por submissão (RF7). Junto com `uq_escreve_ordem
(ce_submissao, nr_ordem_autor)`, assegura ordem de autoria sem repetição.

### [M3] `ck_trilha_prazos` (domínio/coerência temporal)
Os prazos da trilha devem estar em ordem cronológica (registro ≤ submissões ≤ revisões ≤ réplica;
submissões ≤ decisão ≤ versão final). Requisitos: RF2, RF37.

### 4.1 Regras entre tabelas RN1–RN3 e gatilhos [M4]

| Regra | Afetada pela normalização? | Decisão | Garantia |
|---|---|---|---|
| RN1 – o revisor (participação em `tbl_comite`) pertence ao comitê da trilha da submissão | Sim: era garantida pela FK composta com `ce_trilha` removida em [N4] | restaurar | gatilho `tg_rn1_atribuicao` (INSERT/UPDATE em `tbl_atribuicao_revisao`) |
| RN2 – o tópico abordado pertence à trilha da submissão | Sim: idem, em `tbl_aborda` | restaurar | gatilho `tg_rn2_aborda` (INSERT/UPDATE em `tbl_aborda`) |
| RN1/RN2 do lado referenciado – mudar a trilha de submissão, participação ou tópico já referenciados | Sim | restaurar | gatilhos `tg_trilha_submissao`, `tg_trilha_comite`, `tg_trilha_topico` |
| RN3 – o revisor não é autor da submissão | Não: nenhuma versão do esquema a garantia | manter na aplicação | validação (`03_validacao.sql`); detecção de conflitos por Q09/Q48 |

Justificativas:
- **Por que gatilhos e não FK:** reintroduzir `ce_trilha` desfaria a normalização [N4]; a verificação é
  inter-tabelas e o CHECK do PostgreSQL não consulta outras tabelas. Os gatilhos fazem buscas por chave
  primária, não afetam consultas de leitura e são os mais simples que garantem a regra nos dois lados.
  Limitação conhecida: em transações concorrentes sob READ COMMITTED, gatilhos de verificação não substituem
  totalmente uma FK (seria preciso bloqueio explícito), o que está fora do escopo deste trabalho.
- **Por que RN3 fica na aplicação:** os requisitos citados no relatório do grupo tratam conflitos de interesse
  (RF18) como algo a **detectar** (Q09, Q48), e a política de impedimento é decisão editorial; o documento de
  requisitos não está disponível para confirmar que a regra deve ser bloqueante. Por isso ela não foi imposta
  pelo banco: `04_testes_integridade.sql` (T14) mostra que a inserção é aceita, e `03_validacao.sql` a detecta.
- **Testes:** `../banco/04_testes_integridade.sql` executa 14 casos (RN1, RN2, troca de trilha, [N1], [N2], [N3],
  [M3], domínio da nota, RN3) em sub-blocos desfeitos; todos com o resultado esperado em R1–R3
  (`../resultados/R*/logs/04_testes_integridade.txt`).

## 5. Redundâncias controladas mantidas (3FN, não FNBC)

| Código | DF | Por que a relação continua em 3FN | Por que foi mantida | Proteção |
|---|---|---|---|---|
| [R1] tbl_escreve.ce_pessoa | ce_vinculo → ce_pessoa | ce_pessoa é primo (PK) | a autoria precisa existir mesmo sem vínculo declarado (ce_vinculo é opcional) | FK composta [N2] |
| [R2] tbl_atribuicao_revisao.ce_submissao | ce_versao → ce_submissao | ce_submissao é primo (chave candidata (ce_submissao, ce_revisor, nr_rodada)) | sustenta a regra "um revisor não recebe a mesma submissão duas vezes na mesma rodada", que precisa de ce_submissao na tabela | FK composta (ce_versao, ce_submissao) → uq_versao_id_submissao |

Eliminar R1/R2 levaria à FNBC, mas perderia restrições declarativas (ou exigiria mais gatilhos). Pela
teoria (decomposição em FNBC nem sempre preserva dependências), manter a 3FN é a escolha usual.

## 6. Anomalias tratadas

| Anomalia | Antes | Depois |
|---|---|---|
| Atualização | alterar `dt_inicio` da edição sem atualizar `ano_edicao`; mudar a trilha de uma submissão exigiria atualizar todas as linhas de `tbl_aborda`/`tbl_atribuicao_revisao` | ano derivado; trilha armazenada apenas em `tbl_submissao` |
| Inserção | autoria com vínculo de outra pessoa; vários autores responsáveis | bloqueadas por [N2] e [N3] |
| Exclusão | — (nenhuma tabela mistura fatos independentes cuja exclusão elimine informação alheia) | — |

## 7. Restrições de integridade do esquema final (contagem no PostgreSQL 16)

17 PRIMARY KEY, 25 FOREIGN KEY (2 compostas), 14 UNIQUE (12 de unicidade de negócio – chaves alternativas, sendo cd_orcid opcional – + 2 superchaves
exigidas por FKs compostas) + 2 índices únicos (expressão e parcial), 24 CHECK, 5 gatilhos [M4], 1 visão. O grafo de FKs é acíclico (consulta recursiva em `03_validacao.sql`), atendendo à
observação do professor sobre ciclos (transcrição, 00:04:39).

## 8. Validação

- `01_schema.sql` executa sem erros em banco vazio (PostgreSQL 16.16).
- `02_povoamento.sql`: 17 tabelas × 5.000 = 85.000 linhas.
- `03_validacao.sql`: 25 regras de domínio e coerência temporal com 0 violações, 0 ciclos de FK.
- `04_testes_integridade.sql`: 14 de 14 casos com o resultado esperado.
- Logs: `../resultados/R1/logs/01_schema.txt`, `02_povoamento.txt`, `03_validacao.txt`, `04_testes_integridade.txt`.

## 9. Rastreabilidade com requisitos (conforme relatório do grupo)

| Intervenção | Requisitos |
|---|---|
| [N1] | RF1 |
| [N2] | RF5, RF7, RF20 |
| [N3] | RF7 |
| [N4] | RF9, RF15, RF44 |
| [R1] | RF5, RF7 |
| [R2] | RF11, RF15 |
| [M3] | RF2, RF37 |
| [M4] (RN1, RN2) | RF9, RF15, RF44 |
| CHECKs de domínio e prazos | RF2, RF4, RF10, RF15, RF25, RF37 |
