# -*- coding: utf-8 -*-
"""Gera os diagramas do ScienceReview (Marco 2) a partir desta fonte editável:
  modelo_conceitual_chen.{svg,pdf,png} – notação de Chen/Heuser (estilo BrModelo): entidades (retângulos),
      relacionamentos (losangos), entidades associativas (losango dentro de retângulo), atributos
      (círculos; identificador preenchido) e cardinalidades (mín, máx).
  modelo_logico.{svg,pdf,png} – tabelas, colunas, PK/FK/UQ, refletindo entrega/banco/01_schema.sql.
Uso: python gerar_diagramas.py   (requer matplotlib)"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Rectangle, Polygon, Circle, FancyBboxPatch  # noqa: E402

AQUI = Path(__file__).resolve().parent
AZUL = "#1F3864"

# =============================================================================== CONCEITUAL
ENT = {  # nome: (x, y, largura, associativa?)
    "Evento": (2.2, 21, 2.4, False),
    "Edição": (8.6, 21, 2.4, False),
    "Trilha": (17, 21, 2.4, False),
    "Tópico": (17, 14, 2.4, False),
    "Pessoa": (8, 11, 2.4, False),
    "Instituição": (3.2, 3.2, 2.8, False),
    "Vínculo\nInstitucional": (3.2, 8, 3.0, True),
    "Participação\nno Comitê": (12.5, 16.6, 3.2, True),
    "Autoria": (17, 8.5, 3.0, True),
    "Submissão": (26.5, 11, 2.8, False),
    "Artigo": (31.5, 15.5, 2.4, False),
    "Versão": (26.5, 3.6, 2.4, False),
    "Atribuição\nde Revisão": (20.5, 4.8, 3.2, True),
    "Revisão": (28.5, -0.8, 2.4, False),
    # relacionamentos N:M padronizados como entidades associativas (tabela_imp_se_inscreve, tbl_aborda,
    # tabela_imp_tem_interesse): mesma semântica, sem duplicar o relacionamento
    "Inscrição": (6.8, 16.2, 2.6, True),
    "Interesse": (12.5, 12.6, 2.6, True),
    "Aborda": (21.6, 12.6, 2.6, True),
}
H = 1.15  # altura das caixas

REL = {  # nome: (x, y)
    "organiza": (5.4, 21), "possui": (12.8, 21), "contém": (17, 17.6), "registrada em": (22.5, 17.4),
    "origina": (29.4, 13.4), "possui versão": (26.5, 7.3), "envia": (14.5, 2.2),
    "adiciona": (12.4, 8.1), "declara": (10.2, 5.4), "resulta em": (24.0, -0.8),
}

# Ligações: (A, B, rótulo junto a A, rótulo junto a B[, pontos intermediários]). Rótulos só junto a entidades.
# Convenção de Heuser: o rótulo (mín,máx) junto à entidade E indica quantas instâncias de E se associam a UMA
# instância do outro lado do relacionamento. Em entidades associativas, os rótulos ficam junto às entidades
# originais do relacionamento N:M (ex.: Pessoa (0,n) – Participação – (0,n) Trilha).
LIG = [
    ("Evento", "organiza", "(1,1)", None), ("organiza", "Edição", None, "(0,n)"),
    ("Edição", "possui", "(1,1)", None), ("possui", "Trilha", None, "(0,n)"),
    ("Trilha", "contém", "(1,1)", None), ("contém", "Tópico", None, "(0,n)"),
    ("Pessoa", "Inscrição", "(0,n)", None), ("Inscrição", "Edição", None, "(0,n)"),
    ("Pessoa", "Participação\nno Comitê", "(0,n)", None), ("Participação\nno Comitê", "Trilha", None, "(0,n)"),
    ("Pessoa", "Interesse", "(0,n)", None), ("Interesse", "Tópico", None, "(0,n)"),
    ("Trilha", "registrada em", "(1,1)", None), ("registrada em", "Submissão", None, "(0,n)"),
    ("Tópico", "Aborda", "(0,n)", None), ("Aborda", "Submissão", None, "(0,n)"),
    ("Artigo", "origina", "(1,1)", None), ("origina", "Submissão", None, "(0,n)"),
    ("Pessoa", "Autoria", "(1,n)*", None), ("Autoria", "Submissão", None, "(0,n)"),
    ("Pessoa", "adiciona", "(1,1)", None), ("adiciona", "Autoria", None, "(0,n)"),
    ("Vínculo\nInstitucional", "declara", "(0,1)", None), ("declara", "Autoria", None, "(0,n)"),
    ("Pessoa", "Vínculo\nInstitucional", "(0,n)", None), ("Vínculo\nInstitucional", "Instituição", None, "(0,n)"),
    ("Submissão", "possui versão", "(1,1)", None), ("possui versão", "Versão", None, "(0,n)"),
    ("Pessoa", "envia", "(1,1)", None), ("envia", "Versão", None, "(0,n)"),
    ("Participação\nno Comitê", "Atribuição\nde Revisão", "(0,n)", None, [(14.2, 13.2), (14.2, 6.6)]), ("Atribuição\nde Revisão", "Versão", None, "(0,n)"),
    ("Atribuição\nde Revisão", "resulta em", "(1,1)", None), ("resulta em", "Revisão", None, "(0,1)"),
]

ATR = {  # entidade: (ângulo inicial, passo, raio, [(nome, identificador?)])
    "Evento": (60, 38, 1.9, [("cp_id_evento", 1), ("sg_evento", 0), ("nm_evento", 0), ("ds_evento", 0)]),
    "Edição": (60, 32, 1.9, [("cp_id_edicao", 1), ("nr_edicao", 0), ("dt_inicio", 0), ("dt_fim", 0)]),
    "Trilha": ([165, 143, 121, 99, 77, 55, 33, 11, -11, -58, 200], None, 2.6, [("cp_id_trilha", 1), ("nm_trilha", 0), ("ds_trilha", 0), ("tp_anonimato", 0),
                               ("nr_revisores_desejado", 0), ("dt_fim_registro", 0), ("dt_fim_submissoes", 0),
                               ("dt_fim_revisoes", 0), ("dt_fim_replica", 0), ("dt_fim_decisao", 0),
                               ("dt_fim_versao_final", 0)]),
    "Tópico": ([238, 280, 320], None, 1.9, [("cp_id_topico", 1), ("nm_topico", 0), ("ds_topico", 0)]),
    "Pessoa": ([145, 168, 191, 240, 275], None, 2.0, [("cp_id_pessoa", 1), ("nm_pessoa", 0), ("email_principal", 0), ("cd_orcid", 0),
                              ("pais_pessoa", 0)]),
    "Instituição": ([-30, 0, 24, 50, 145, 178], None, 2.0, [("cp_id_instituicao", 1), ("nm_instituicao", 0), ("sg_instituicao", 0),
                                   ("pais_instituicao", 0), ("cidade_instituicao", 0), ("uf_instituicao", 0)]),
    "Vínculo\nInstitucional": (130, 45, 1.9, [("cp_id_vinculo", 1), ("dt_inicio", 0), ("dt_fim", 0)]),
    "Participação\nno Comitê": ([100, 135, 170, 205, 268], None, 2.2, [("cp_id_comite", 1), ("funcao", 0), ("situacao", 0),
                                               ("dt_inicio", 0), ("dt_fim", 0)]),
    "Autoria": (40, 30, 1.9, [("nr_ordem_autor", 0), ("in_responsavel", 0), ("dt_inclusao", 0)]),
    "Submissão": ([-45, -20, 3, 24, 70, 95], None, 2.3, [("cp_id_submissao", 1), ("titulo_submissao", 0), ("resumo_submissao", 0),
                                ("idioma_submissao", 0), ("dt_registro", 0), ("status_submissao", 0)]),
    "Artigo": (35, -35, 1.8, [("cp_id_artigo", 1), ("titulo_artigo", 0), ("idioma_artigo", 0), ("dt_criacao", 0)]),
    "Versão": (75, -28, 2.3, [("cp_id_versao", 1), ("nr_versao", 0), ("tp_versao", 0), ("dt_envio", 0),
                              ("nm_arquivo", 0), ("ds_localizacao_arquivo", 0), ("hash_arquivo", 0)]),
    "Atribuição\nde Revisão": (0, 30, 2.1, [("cp_id_atribuicao", 1), ("nr_rodada", 0), ("dt_atribuicao", 0),
                                              ("tp_origem_atribuicao", 0), ("status_atribuicao", 0), ("dt_resposta", 0)]),
    "Revisão": (60, -30, 2.2, [("cp_id_revisao", 1), ("dt_inicio", 0), ("dt_submissao", 0), ("status_revisao", 0),
                               ("nota_geral", 0), ("recomendacao", 0), ("comentario_autores", 0),
                               ("comentario_confidencial", 0)]),
}
ATR["Interesse"] = (265, 0, 1.5, [("nivel_expertise", 0)])


def pos(n):
    if n in ENT:
        return ENT[n][0], ENT[n][1]
    return REL[n]


def borda(n, x2, y2):
    """Ponto na borda da forma n na direção de (x2, y2)."""
    import math
    x, y = pos(n)
    dx, dy = x2 - x, y2 - y
    d = math.hypot(dx, dy) or 1
    if n in ENT:
        w = ENT[n][2] / 2
        h = H / 2 if not ENT[n][3] else H * 0.75
        t = min(w / abs(dx) if dx else 1e9, h / abs(dy) if dy else 1e9)
        return x + dx * t, y + dy * t
    rw, rh = 1.35, 0.55  # losango
    t = 1 / (abs(dx) / rw + abs(dy) / rh) if (dx or dy) else 0
    return x + dx * t, y + dy * t


def conceitual():
    import math
    fig, ax = plt.subplots(figsize=(36, 25))
    ax.set_xlim(-1.5, 34.5)
    ax.set_ylim(-4.6, 25.4)
    ax.set_aspect("equal")
    ax.axis("off")
    def rotulo(ponto, outro, texto):
        vx, vy = outro[0] - ponto[0], outro[1] - ponto[1]
        d = math.hypot(vx, vy) or 1
        cx, cy = ponto[0] + vx / d * 0.75, ponto[1] + vy / d * 0.75
        ax.text(cx + (-vy / d) * 0.32, cy + (vx / d) * 0.32, texto, fontsize=11, ha="center", va="center",
                color="#B00020", zorder=6, bbox=dict(fc="white", ec="none", pad=0.5))

    for item in LIG:
        a, b, card_a, card_b = item[:4]
        via = item[4] if len(item) > 4 else []
        xa, ya = pos(a)
        xb, yb = pos(b)
        p1 = borda(a, *(via[0] if via else (xb, yb)))
        p2 = borda(b, *(via[-1] if via else (xa, ya)))
        pts = [p1] + list(via) + [p2]
        ax.plot([q[0] for q in pts], [q[1] for q in pts], color="black", lw=1.2, zorder=1)
        if card_a:
            assert a in ENT
            rotulo(p1, pts[1], card_a)
        if card_b:
            assert b in ENT
            rotulo(p2, pts[-2], card_b)
    for n, (x, y, w, assoc) in ENT.items():
        if assoc:
            ax.add_patch(Rectangle((x - w / 2, y - H * 0.75), w, H * 1.5, fc="#FFF7E6", ec=AZUL, lw=1.8, zorder=3))
            ax.add_patch(Polygon([(x - w / 2 + 0.12, y), (x, y + H * 0.7), (x + w / 2 - 0.12, y), (x, y - H * 0.7)],
                                 closed=True, fc="#FFFFFF", ec=AZUL, lw=1.2, zorder=4))
            ax.text(x, y, n, ha="center", va="center", fontsize=11.5, fontweight="bold", zorder=5, color=AZUL)
        else:
            ax.add_patch(Rectangle((x - w / 2, y - H / 2), w, H, fc="#DCE6F2", ec=AZUL, lw=1.8, zorder=3))
            ax.text(x, y, n, ha="center", va="center", fontsize=13, fontweight="bold", zorder=5, color=AZUL)
    for n, (x, y) in REL.items():
        ax.add_patch(Polygon([(x - 1.35, y), (x, y + 0.55), (x + 1.35, y), (x, y - 0.55)], closed=True,
                             fc="#F2F2F2", ec="black", lw=1.2, zorder=3))
        ax.text(x, y, n, ha="center", va="center", fontsize=10.5, style="italic", zorder=5)
    for dic in (ATR,):
        for n, (a0, passo, r, attrs) in dic.items():
            x, y = pos(n)
            for i, (nome, ident) in enumerate(attrs):
                ang = math.radians(a0[i] if isinstance(a0, list) else a0 + i * passo)
                bx, by = borda(n, x + math.cos(ang) * 10, y + math.sin(ang) * 10)
                ex, ey = bx + math.cos(ang) * (r - 1.0), by + math.sin(ang) * (r - 1.0)
                ax.plot([bx, ex], [by, ey], color="#444444", lw=0.8, zorder=2)
                ax.add_patch(Circle((ex, ey), 0.13, fc="black" if ident else "white", ec="black", lw=0.9, zorder=4))
                ha = "left" if math.cos(ang) >= 0.2 else ("right" if math.cos(ang) <= -0.2 else "center")
                va = "bottom" if math.sin(ang) > 0.6 else ("top" if math.sin(ang) < -0.6 else "center")
                ox = 0.22 * (1 if ha == "left" else -1 if ha == "right" else 0)
                oy = 0.2 * (1 if va == "bottom" else -1 if va == "top" else 0)
                ax.text(ex + ox, ey + oy, nome, fontsize=9.5, ha=ha, va=va, zorder=5)
    ax.text(-1.2, 25.1, "ScienceReview – Modelo Conceitual (notação de Chen/Heuser) – Marco 2",
            fontsize=20, fontweight="bold", color=AZUL, va="top")
    ax.text(-1.2, 24.4, "Retângulo: entidade | losango: relacionamento | losango dentro de retângulo: entidade "
            "associativa | ● identificador, ○ atributo | (mín,máx) junto à entidade E = nº de instâncias de E por instância "
            "do outro lado",
            fontsize=12, va="top")
    ax.text(-1.2, -4.4, "O ano da edição não é atributo armazenado (derivado de dt_inicio – normalização [N1]). "
            "Restrições entre relacionamentos não representáveis no diagrama: revisor do comitê da trilha da submissão (RN1) "
            "e tópico da trilha da submissão (RN2), garantidas por gatilhos [M4]; revisor ≠ autor (RN3), regra de aplicação.\n(1,n)* em Autoria: ao menos um autor por submissão é regra de negócio (RF7), "
            "verificada em 03_validacao.sql, não garantida por restrição declarativa. Unicidades de negócio (no esquema): "
            "uma edição por evento e ano; nome de trilha por edição;\num artigo por trilha; nº de versão por submissão; "
            "nome de tópico por trilha; um revisor por submissão e rodada; um parecer por atribuição; ordem de autoria e um "
            "responsável por submissão. A submissão da atribuição é derivada da versão avaliada (redundância controlada [R2] "
            "no lógico).\nDiagrama gerado por script (gerar_diagramas.py); não é arquivo do BrModelo.",
            fontsize=11.5, va="bottom", style="italic")
    for ext in ("svg", "pdf", "png"):
        fig.savefig(AQUI / ("modelo_conceitual_chen." + ext), dpi=200 if ext == "png" else None, bbox_inches="tight")
    plt.close(fig)


# =============================================================================== LÓGICO
TAB = {  # tabela: (x, y, [colunas (nome, tipo, marcador)])
    "tbl_evento": (0, 22, [("cp_id_evento", "BIGINT", "PK"), ("sg_evento", "VARCHAR(20)", "UQ"),
                           ("nm_evento", "VARCHAR(200)", ""), ("ds_evento", "VARCHAR(1000)", "")]),
    "tbl_edicao": (9, 22, [("cp_id_edicao", "BIGINT", "PK"), ("ce_evento", "BIGINT", "FK"),
                             ("nr_edicao", "INTEGER", ""), ("dt_inicio", "DATE", ""), ("dt_fim", "DATE", "")]),
    "tbl_trilha": (18, 22, [("cp_id_trilha", "BIGINT", "PK"), ("ce_edicao", "BIGINT", "FK"),
                            ("nm_trilha", "VARCHAR(150)", ""), ("ds_trilha", "VARCHAR(1000)", ""),
                            ("tp_anonimato", "VARCHAR(50)", ""), ("nr_revisores_desejado", "SMALLINT", ""),
                            ("dt_fim_registro", "DATE", ""), ("dt_fim_submissoes", "DATE", ""),
                            ("dt_fim_revisoes", "DATE", ""), ("dt_fim_replica", "DATE", ""),
                            ("dt_fim_decisao", "DATE", ""), ("dt_fim_versao_final", "DATE", "")]),
    "tbl_topico": (27, 22, [("cp_id_topico", "BIGINT", "PK"), ("ce_trilha", "BIGINT", "FK"),
                            ("nm_topico", "VARCHAR(150)", ""), ("ds_topico", "VARCHAR(1000)", "")]),
    "tabela_imp_se_inscreve": (0, 14.5, [("ce_edicao", "BIGINT", "PK FK"), ("ce_pessoa", "BIGINT", "PK FK")]),
    "tbl_comite": (9, 14, [("cp_id_comite", "BIGINT", "PK"), ("ce_trilha", "BIGINT", "FK"),
                             ("ce_pessoa", "BIGINT", "FK"), ("dt_inicio", "DATE", ""), ("dt_fim", "DATE", ""),
                             ("funcao", "VARCHAR(100)", ""), ("situacao", "VARCHAR(50)", "")]),
    "tbl_aborda": (27, 14.5, [("ce_submissao", "BIGINT", "PK FK"), ("ce_topico", "BIGINT", "PK FK")]),
    "tabela_imp_tem_interesse": (36, 22, [("ce_pessoa", "BIGINT", "PK FK"), ("ce_topico", "BIGINT", "PK FK"),
                                            ("nivel_expertise", "SMALLINT", "")]),
    "tbl_pessoa": (0, 9.5, [("cp_id_pessoa", "BIGINT", "PK"), ("nm_pessoa", "VARCHAR(200)", ""),
                            ("email_principal", "VARCHAR(254)", "UQ"), ("cd_orcid", "VARCHAR(19)", "UQ"),
                            ("pais_pessoa", "CHAR(2)", "")]),
    "tbl_submissao": (18, 10.5, [("cp_id_submissao", "BIGINT", "PK"), ("ce_artigo", "BIGINT", "FK"),
                                 ("ce_trilha", "BIGINT", "FK"), ("titulo_submissao", "VARCHAR(500)", ""),
                                 ("resumo_submissao", "VARCHAR(2000)", ""), ("idioma_submissao", "CHAR(2)", ""),
                                 ("dt_registro", "TIMESTAMP", ""), ("status_submissao", "VARCHAR(50)", "")]),
    "tbl_artigo": (27, 9, [("cp_id_artigo", "BIGINT", "PK"), ("titulo_artigo", "VARCHAR(500)", ""),
                           ("idioma_artigo", "CHAR(2)", ""), ("dt_criacao", "TIMESTAMP", "")]),
    "tbl_escreve": (9, 6.5, [("ce_submissao", "BIGINT", "PK FK"), ("ce_pessoa", "BIGINT", "PK FK"),
                               ("nr_ordem_autor", "SMALLINT", "UQ"), ("in_responsavel", "BOOLEAN", ""),
                               ("ce_vinculo", "BIGINT", "FK*"), ("ce_adicionado_por", "BIGINT", "FK"),
                               ("dt_inclusao", "TIMESTAMP", "")]),
    "tbl_vinculo_institucional": (0, 3, [("cp_id_vinculo", "BIGINT", "PK"), ("ce_pessoa", "BIGINT", "FK"),
                                         ("ce_instituicao", "BIGINT", "FK"), ("dt_inicio", "DATE", ""),
                                         ("dt_fim", "DATE", "")]),
    "tbl_instituicao": (0, -2.5, [("cp_id_instituicao", "BIGINT", "PK"), ("nm_instituicao", "VARCHAR(200)", ""),
                                  ("sg_instituicao", "VARCHAR(30)", ""), ("pais_instituicao", "CHAR(2)", ""),
                                  ("cidade_instituicao", "VARCHAR(100)", ""), ("uf_instituicao", "CHAR(2)", "")]),
    "tbl_versao_submissao": (18, 2.5, [("cp_id_versao", "BIGINT", "PK"), ("ce_submissao", "BIGINT", "FK"),
                                       ("nr_versao", "INTEGER", ""), ("tp_versao", "VARCHAR(50)", ""),
                                       ("dt_envio", "TIMESTAMP", ""), ("ce_responsavel_envio", "BIGINT", "FK"),
                                       ("nm_arquivo", "VARCHAR(255)", ""), ("ds_localizacao_arquivo", "VARCHAR(500)", ""),
                                       ("hash_arquivo", "VARCHAR(128)", "")]),
    "tbl_atribuicao_revisao": (27, 3.5, [("cp_id_atribuicao", "BIGINT", "PK"), ("ce_submissao", "BIGINT", "FK*"),
                                         ("ce_revisor", "BIGINT", "FK"), ("ce_versao", "BIGINT", "FK*"),
                                         ("nr_rodada", "SMALLINT", ""), ("dt_atribuicao", "TIMESTAMP", ""),
                                         ("tp_origem_atribuicao", "VARCHAR(50)", ""),
                                         ("status_atribuicao", "VARCHAR(50)", ""), ("dt_resposta", "TIMESTAMP", "")]),
    "tbl_revisao": (36, 10, [("cp_id_revisao", "BIGINT", "PK"), ("ce_atribuicao", "BIGINT", "FK UQ"),
                               ("dt_inicio", "TIMESTAMP", ""), ("dt_submissao", "TIMESTAMP", ""),
                               ("status_revisao", "VARCHAR(50)", ""), ("nota_geral", "SMALLINT", ""),
                               ("recomendacao", "VARCHAR(50)", ""), ("comentario_autores", "VARCHAR(4000)", ""),
                               ("comentario_confidencial", "VARCHAR(4000)", "")]),
}
# (tabela filha, coluna(s) FK, tabela pai, rótulo junto à filha, rótulo junto ao pai[, pontos intermediários])
# Rótulo junto à filha = nº de linhas filhas por linha pai; junto ao pai = nº de linhas pai por linha filha
# ((1,1) se a FK é NOT NULL; (0,1) se a FK admite nulo). Conferidas com pg_constraint (25 FKs).
FKS = [
    ("tbl_edicao", "ce_evento", "tbl_evento", "(0,n)", "(1,1)"),
    ("tbl_trilha", "ce_edicao", "tbl_edicao", "(0,n)", "(1,1)"),
    ("tbl_topico", "ce_trilha", "tbl_trilha", "(0,n)", "(1,1)"),
    ("tabela_imp_se_inscreve", "ce_edicao", "tbl_edicao", "(0,n)", "(1,1)"),
    ("tabela_imp_se_inscreve", "ce_pessoa", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_comite", "ce_trilha", "tbl_trilha", "(0,n)", "(1,1)"),
    ("tbl_comite", "ce_pessoa", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_aborda", "ce_submissao", "tbl_submissao", "(0,n)", "(1,1)"),
    ("tbl_aborda", "ce_topico", "tbl_topico", "(0,n)", "(1,1)"),
    ("tabela_imp_tem_interesse", "ce_pessoa", "tbl_pessoa", "(0,n)", "(1,1)", [(39.2, 22.9), (-0.5, 22.9), (-0.5, 7.0)]),
    ("tabela_imp_tem_interesse", "ce_topico", "tbl_topico", "(0,n)", "(1,1)"),
    ("tbl_submissao", "ce_artigo", "tbl_artigo", "(0,n)", "(1,1)"),
    ("tbl_submissao", "ce_trilha", "tbl_trilha", "(0,n)", "(1,1)"),
    ("tbl_escreve", "ce_submissao", "tbl_submissao", "(0,n)", "(1,1)"),
    ("tbl_escreve", "ce_pessoa", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_escreve", "ce_adicionado_por", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_escreve", "(ce_vinculo, ce_pessoa)", "tbl_vinculo_institucional", "(0,n)", "(0,1)"),
    ("tbl_vinculo_institucional", "ce_pessoa", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_vinculo_institucional", "ce_instituicao", "tbl_instituicao", "(0,n)", "(1,1)"),
    ("tbl_versao_submissao", "ce_submissao", "tbl_submissao", "(0,n)", "(1,1)"),
    ("tbl_versao_submissao", "ce_responsavel_envio", "tbl_pessoa", "(0,n)", "(1,1)"),
    ("tbl_atribuicao_revisao", "ce_revisor", "tbl_comite", "(0,n)", "(1,1)"),
    ("tbl_atribuicao_revisao", "(ce_versao, ce_submissao)", "tbl_versao_submissao", "(0,n)", "(1,1)"),
    ("tbl_atribuicao_revisao", "ce_submissao", "tbl_submissao", "(0,n)", "(1,1)"),
    ("tbl_revisao", "ce_atribuicao (UNIQUE)", "tbl_atribuicao_revisao", "(0,1)", "(1,1)"),
]
assert len(FKS) == 25
LW, LH = 6.4, 0.42


def caixa(t):
    x, y, cols = TAB[t]
    return x, y - LH * (len(cols) + 1), LW, LH * (len(cols) + 1)  # x, y0, w, h (y = topo)


def logico():
    import math
    fig, ax = plt.subplots(figsize=(38, 25))
    ax.set_xlim(-0.8, 43.0)
    ax.set_ylim(-6.5, 24.6)
    ax.set_aspect("equal")
    ax.axis("off")
    cores = plt.get_cmap("tab20")
    pares = {}
    for k, fk in enumerate(FKS):
        filha, col, pai, card_f, card_p = fk[:5]
        via = fk[5] if len(fk) > 5 else []
        # FKs paralelas entre o mesmo par de tabelas são deslocadas para não se sobreporem
        rep = pares.get((filha, pai), 0)
        pares[(filha, pai)] = rep + 1
        desl = 0.45 * rep
        xf, yf, wf, hf = caixa(filha)
        xp, yp, wp, hp = caixa(pai)
        cf = via[-1] if via else (xf + wf / 2, yf + hf / 2)
        cp = via[0] if via else (xp + wp / 2, yp + hp / 2)

        def ponto(x, y, w, h, alvo):
            dx, dy = alvo[0] - (x + w / 2), alvo[1] - (y + h / 2)
            t = min((w / 2) / abs(dx) if dx else 1e9, (h / 2) / abs(dy) if dy else 1e9)
            return x + w / 2 + dx * t, y + h / 2 + dy * t
        p1 = ponto(xf, yf, wf, hf, cp)
        p2 = ponto(xp, yp, wp, hp, cf)
        if desl:
            vx, vy = p2[0] - p1[0], p2[1] - p1[1]
            d = math.hypot(vx, vy) or 1
            nx, ny = -vy / d * desl, vx / d * desl
            p1, p2 = (p1[0] + nx, p1[1] + ny), (p2[0] + nx, p2[1] + ny)
        cor = cores(k % 20)
        caixa_txt = dict(fc="white", ec="none", pad=0.3)
        if via:
            pts = [p1] + list(via)
            ax.plot([q[0] for q in pts], [q[1] for q in pts], color=cor, lw=1.3, zorder=1)
            ax.text(p1[0] + 0.5, p1[1] + 0.3, card_f, fontsize=8.5, color=cor, zorder=2, bbox=caixa_txt)
            ax.text(-0.45, 15.0, col, fontsize=7.5, color=cor, rotation=90, ha="center", va="center", zorder=2,
                    bbox=caixa_txt)
            p1 = via[-1]
        ax.annotate("", xy=p2, xytext=p1, arrowprops=dict(arrowstyle="-|>", color=cor, lw=1.3, mutation_scale=16),
                    zorder=1)
        if not via:
            mx, my = p1[0] + (p2[0] - p1[0]) * 0.16, p1[1] + (p2[1] - p1[1]) * 0.16
            ax.text(mx, my, card_f, fontsize=8.5, color=cor, ha="center", va="center", zorder=2, bbox=caixa_txt)
            mx, my = p1[0] + (p2[0] - p1[0]) * 0.5, p1[1] + (p2[1] - p1[1]) * 0.5
            ax.text(mx, my, col, fontsize=7.5, color=cor, ha="center", va="center", zorder=2, style="italic",
                    bbox=caixa_txt)
        mx, my = p1[0] + (p2[0] - p1[0]) * 0.86, p1[1] + (p2[1] - p1[1]) * 0.86
        ax.text(mx, my, card_p, fontsize=8.5, color=cor, ha="center",
                va="center", zorder=2, bbox=dict(fc="white", ec="none", pad=0.3))
    for t, (x, y, cols) in TAB.items():
        x0, y0, w, h = caixa(t)
        ax.add_patch(FancyBboxPatch((x0, y0), w, h, boxstyle="square,pad=0", fc="white", ec=AZUL, lw=1.5, zorder=3))
        ax.add_patch(Rectangle((x0, y - LH), w, LH, fc=AZUL, ec=AZUL, zorder=4))
        ax.text(x0 + 0.12, y - LH / 2, t, color="white", fontsize=11, fontweight="bold", va="center", zorder=5)
        for i, (c, tipo, m) in enumerate(cols):
            yy = y - LH * (i + 1.5)
            ax.text(x0 + 0.12, yy, m, fontsize=8.5, va="center", color="#B00020", fontweight="bold", zorder=5)
            ax.text(x0 + 1.15, yy, c, fontsize=9.5, va="center", zorder=5,
                    fontweight="bold" if "PK" in m else "normal")
            ax.text(x0 + w - 0.1, yy, tipo, fontsize=8.5, va="center", ha="right", color="#555555", zorder=5)
    ax.text(-0.6, 24.4, "ScienceReview – Modelo Lógico Relacional normalizado (3FN) – espelha entrega/banco/01_schema.sql",
            fontsize=20, fontweight="bold", color=AZUL, va="top")
    ax.text(-0.6, 23.7, "Setas: FK (filha → pai), com o nome da coluna. Rótulo junto à filha = nº de linhas filhas por linha "
            "pai; junto ao pai = nº de linhas pai por linha filha ((0,1) = FK que admite nulo). PK = chave primária; "
            "UQ = participa de UNIQUE; FK* = FK composta.", fontsize=12, va="top")
    ax.text(-0.6, -6.2, "Outras restrições: UNIQUE (ce_evento, ano de dt_inicio) em tbl_edicao [N1]; índice único parcial "
            "de autor responsável [N3]; UNIQUE (ce_submissao, ce_revisor, nr_rodada); 24 CHECK de domínio e de prazos; "
            "visão vw_edicao expõe o ano derivado.\nSuperchaves UNIQUE exigidas como alvo das FKs compostas: "
            "(cp_id_vinculo, ce_pessoa) [N2] e (cp_id_versao, ce_submissao) [R2]. Gatilhos [M4] garantem RN1 e RN2.",
            fontsize=11.5, va="bottom", style="italic")
    for ext in ("svg", "pdf", "png"):
        fig.savefig(AQUI / ("modelo_logico." + ext), dpi=200 if ext == "png" else None, bbox_inches="tight")
    plt.close(fig)


if __name__ == "__main__":
    conceitual()
    logico()
    print("diagramas gerados em", AQUI)
