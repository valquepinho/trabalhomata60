# Modelagens – ScienceReview (Marco 2)

| Arquivo | Conteúdo |
|---|---|
| `modelo_conceitual_chen.svg/.pdf/.png` | Modelo conceitual em notação de Chen/Heuser (convenções do BrModelo: entidade, relacionamento, entidade associativa, atributo identificador ●, cardinalidade (mín,máx)) |
| `modelo_logico.svg/.pdf/.png` | Modelo lógico relacional: 17 tabelas, colunas, tipos, PK/FK/UQ, FKs compostas |
| `gerar_diagramas.py` | Fonte editável dos dois diagramas (Python + matplotlib) |

## Por que não há arquivo .brM
Os arquivos do BrModelo não estavam entre os materiais recebidos (apenas `modelologico.pdf`, um print do
modelo lógico antigo) e o BrModelo não está disponível no ambiente de trabalho. Os diagramas foram
reconstruídos a partir de `../banco/01_schema.sql`, em formato vetorial editável (SVG/PDF) e PNG de alta
resolução. **Tarefa manual opcional:** se o professor exigir o arquivo nativo, redesenhar no BrModelo seguindo
estes diagramas (a correspondência com o esquema é 1:1).

## Correspondência com o esquema final
Todo relacionamento N:M implementado por tabela própria é representado como **entidade associativa**
(losango dentro de retângulo, convenção do BrModelo), sem duplicar o relacionamento: Vínculo Institucional,
Inscrição, Participação no Comitê, Autoria, Aborda, Interesse e Atribuição de Revisão. Nenhuma entidade ou
tabela nova foi criada; a semântica e as cardinalidades são as do esquema.

| Tabela (`../banco/01_schema.sql`) | Elemento no conceitual | Liga / relacionamentos | Cardinalidades (Heuser) |
|---|---|---|---|
| `tbl_evento` | Entidade Evento | organiza → Edição | Evento (1,1) – Edição (0,n) |
| `tbl_edicao` | Entidade Edição | organiza; possui → Trilha | Edição (1,1) – Trilha (0,n) |
| `tbl_trilha` | Entidade Trilha | possui; contém → Tópico; registrada em → Submissão | Trilha (1,1) – Tópico (0,n); Trilha (1,1) – Submissão (0,n) |
| `tbl_topico` | Entidade Tópico | contém | — |
| `tbl_pessoa` | Entidade Pessoa | todas as associativas de pessoa; adiciona; envia | — |
| `tbl_instituicao` | Entidade Instituição | Vínculo Institucional | — |
| `tbl_vinculo_institucional` | Entidade associativa Vínculo Institucional | Pessoa – Instituição; declara → Autoria | Pessoa (0,n) – Instituição (0,n); Vínculo (0,1) – Autoria (0,n) |
| `tabela_imp_se_inscreve` | Entidade associativa **Inscrição** | Pessoa – Edição | Pessoa (0,n) – Edição (0,n) |
| `tbl_comite` | Entidade associativa Participação no Comitê | Pessoa – Trilha | Pessoa (0,n) – Trilha (0,n) |
| `tabela_imp_tem_interesse` | Entidade associativa **Interesse** (atributo `nivel_expertise`) | Pessoa – Tópico | Pessoa (0,n) – Tópico (0,n) |
| `tbl_artigo` | Entidade Artigo | origina → Submissão | Artigo (1,1) – Submissão (0,n) |
| `tbl_submissao` | Entidade Submissão | registrada em; origina; possui versão | Submissão (1,1) – Versão (0,n) |
| `tbl_aborda` | Entidade associativa **Aborda** | Submissão – Tópico | Tópico (0,n) – Submissão (0,n) |
| `tbl_escreve` | Entidade associativa Autoria | Pessoa – Submissão; adiciona (quem incluiu); declara | Pessoa (1,n)* – Submissão (0,n); Pessoa (1,1) adiciona – Autoria (0,n) |
| `tbl_versao_submissao` | Entidade Versão | possui versão; envia | Pessoa (1,1) envia – Versão (0,n) |
| `tbl_atribuicao_revisao` | Entidade associativa Atribuição de Revisão | Participação no Comitê – Versão; resulta em | Participação (0,n); Versão (0,n); Atribuição (1,1) – Revisão (0,1) |
| `tbl_revisao` | Entidade Revisão | resulta em | — |

(1,n)* = ao menos um autor por submissão é regra de negócio (RF7), verificada em `03_validacao.sql`.

Observações:
- A Atribuição liga a Participação no Comitê à Versão avaliada; a coluna `ce_submissao` da tabela é a
  redundância controlada [R2] (derivável da versão), por isso não aparece como relacionamento próprio
  no conceitual.
- O ano da edição não é atributo (derivado de `dt_inicio`, [N1]).
- Restrições não representáveis graficamente ficam na nota de rodapé do diagrama: RN1/RN2 (gatilhos [M4]),
  RN3 (regra de aplicação) e as unicidades de negócio declaradas no esquema (uma edição por evento e ano; nome
  de trilha por edição; um artigo por trilha; nº de versão por submissão; nome de tópico por trilha; um revisor
  por submissão e rodada; um parecer por atribuição; ordem de autoria e um responsável por submissão).

## Revisão pontual do conceitual (padronização das entidades associativas)
| Item | Situação anterior | Classificação | Ação |
|---|---|---|---|
| `tbl_escreve` (Autoria) | já era entidade associativa | correto | mantido |
| `tabela_imp_se_inscreve`, `tbl_aborda` | losangos N:M "se inscreve" e "aborda" | diferença de representação (semântica equivalente) | padronizados como entidades associativas Inscrição e Aborda |
| `tabela_imp_tem_interesse` | losango "tem interesse" com atributo `nivel_expertise` | diferença de representação | padronizado como entidade associativa Interesse, mantendo `nivel_expertise` |
| Unicidades de negócio e [R2] | não indicadas no conceitual | lacuna de documentação | incluídas na nota do diagrama |
| Atributos sobre linhas/rótulos (Trilha, Instituição, Pessoa, Tópico, Submissão, Participação) | sobreposições visuais | defeito de layout | reposicionados; rota Participação → Atribuição deslocada |

Esquema SQL, dados, gatilhos, consultas, índices, scripts experimentais e resultados não foram alterados;
o modelo lógico permaneceu idêntico (nenhum problema estrutural encontrado).

## Diferenças em relação ao `modelologico.pdf` anterior
- tbl_submissao: removido `dt_registro` duplicado.
- tbl_revisao: incluídos `nota_geral`, `recomendacao`, `comentario_autores`, `comentario_confidencial`.
- tbl_escreve: incluídos `nr_ordem_autor`, `in_responsavel`, `dt_inclusao`; `ce_escreve_vinculo` → `ce_vinculo`
  (FK composta com `ce_pessoa`).
- tbl_atribuicao_revisao: incluído `nr_rodada`; `origem_atribuicao` → `tp_origem_atribuicao`;
  `ce_atribuicao_versao` → `ce_versao` (FK composta com `ce_submissao`); sem `ce_trilha`.
- tbl_versao_submissao: `dt_upload` → `dt_envio`.
- tabela_imp_tem_interesse: incluído `nivel_expertise`.
- tbl_edicao: sem `ano_edicao`.
- Tipos: datas de eventos/prazos como DATE e instantes como TIMESTAMP (o diagrama antigo usava TIME).
