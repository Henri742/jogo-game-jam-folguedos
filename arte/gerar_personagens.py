# Modela a Borracha, o Apontador e as duas metades do lápis no Blender,
# assa as texturas, confere (QA) e exporta um .glb por personagem pro Godot.
#
# Rodar (da pasta do projeto):
#   blender --background --factory-startup --python arte/gerar_personagens.py
#   ... -- --rapido      (pula bake, QA e prévia: só modela e exporta)
#
# Cada peça tem a origem na junta onde o Godot pendura ela (ombro, punho, quadril, tornozelo,
# ponta quebrada do lápis). As peças do rosto são filhas do corpo e o
# Godot liga/desliga ou mexe nelas pra fazer as expressões:
#   <p>olho_E/D (escala = piscar) > <p>pupila_E/D (posição = olhar) > <p>brilho_E/D
#   <p>sobrancelha_E/D (rotação/altura), <p>boca_* (só uma visível), <p>olhoX_E/D (desmaio)
# p = "b_" na Borracha, "a_" no Apontador. Frente do rosto = -Y; anda pra +X; Z pra cima.

import math
import os
import random
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

from blender_util import (PASTA, Malha, aplicar_modificadores, arco, assar_cor, chanfro,  # noqa: E402
                          contorno_curva, limpar_cena, material, material_pontilhado, material_ruido, vazio)

RAPIDO = "--rapido" in sys.argv
random.seed(7)
M = {}

# alturas (iguais às do Godot: personagens.gd)
B_CORPO_Z, B_OMBRO_Z, B_QUADRIL_Z = 0.32, 0.66, 0.34
A_CORPO_Z, A_OMBRO_Z, A_QUADRIL_Z = 0.20, 0.42, 0.20
TORNOZELO_Z = 0.12


def criar_materiais():
    M.update(
        olho=material("M_OlhoBranco", (0.98, 0.98, 0.97), 0.3),
        preto=material("M_Pupila", (0.03, 0.03, 0.04), 0.2),
        brilho=material("M_Brilho", (1.0, 1.0, 1.0), 0.1),
        iris_b=material("M_IrisBorracha", (0.47, 0.26, 0.1), 0.3),
        iris_a=material("M_IrisApontador", (0.9, 0.07, 0.09), 0.3),
        sobr_b=material("M_SobrancelhaBorracha", (0.1, 0.08, 0.1), 0.6),
        sobr_a=material("M_SobrancelhaApontador", (0.17, 0.17, 0.21), 0.45),
        boca=material("M_Boca", (0.22, 0.05, 0.08), 0.6),
        lingua=material("M_Lingua", (0.93, 0.38, 0.45), 0.5),
        dente=material("M_Dente", (0.98, 0.97, 0.93), 0.3),
        linha=material("M_Linha", (0.1, 0.08, 0.1), 0.6),
        membro=material("M_Membro", (0.07, 0.065, 0.08), 0.5),
        luva_b=material("M_LuvaBranca", (0.97, 0.97, 0.96), 0.6),
        punho_b=material("M_PunhoBranco", (0.88, 0.88, 0.9), 0.6),
        luva_a=material("M_LuvaPreta", (0.1, 0.1, 0.12), 0.45),
        punho_a=material("M_PunhoPreto", (0.22, 0.22, 0.25), 0.45),
        sola=material("M_Sola", (0.97, 0.97, 0.95), 0.7),
        tenis_azul=material("M_TenisAzul", (0.13, 0.33, 0.92), 0.6),
        tenis_preto=material("M_TenisPreto", (0.09, 0.09, 0.11), 0.55),
        vermelho=material("M_DetalheVermelho", (0.96, 0.15, 0.2), 0.5),
        borr_azul=material_ruido("M_BorrachaAzul", (0.12, 0.4, 0.97), rug=0.85, escala=(90, 90, 90), forca=0.07,
                                 cor2=(0.08, 0.3, 0.8), escala2=3.5, mancha=0.45),
        borr_verm=material_ruido("M_BorrachaVermelha", (0.97, 0.18, 0.24), rug=0.85, escala=(90, 90, 90), forca=0.07,
                                 cor2=(0.8, 0.12, 0.18), escala2=3.5, mancha=0.45),
        aluminio=material_ruido("M_Aluminio", (0.8, 0.82, 0.86), rug=0.35, metal=1.0, escala=(3, 260, 260), forca=0.1),
        serrilha=material_pontilhado("M_Serrilhado", (0.8, 0.82, 0.86), (0.42, 0.43, 0.48), passo=0.026),
        furo=material("M_Furo", (0.13, 0.13, 0.15), 0.6, 0.4),
        aco=material("M_Aco", (0.68, 0.72, 0.78), 0.18, 1.0),
        parafuso=material("M_Parafuso", (0.74, 0.74, 0.77), 0.3, 1.0),
        fenda=material("M_Fenda", (0.15, 0.15, 0.17), 0.5, 0.5),
        pintura=material_ruido("M_PinturaLapis", (1.0, 0.78, 0.08), rug=0.35, escala=(40, 40, 6), forca=0.05),
        madeira=material_ruido("M_MadeiraLapis", (0.93, 0.75, 0.5), rug=0.8, escala=(90, 90, 4), forca=0.13),
        lasca=material("M_Lasca", (0.92, 0.74, 0.5), 0.8),
        grafite=material("M_Grafite", (0.2, 0.2, 0.23), 0.35, 0.4),
        ponteira=material("M_Ponteira", (0.8, 0.8, 0.83), 0.3, 1.0),
        rosa=material("M_BorrachaRosa", (1.0, 0.55, 0.65), 0.9),
    )


# ---------------------------------------------------------------- formas 2D (plano XZ)

def elipse(cx, cz, rx, rz, n=28):
    return [(cx + rx * math.cos(math.tau * i / n), cz + rz * math.sin(math.tau * i / n)) for i in range(n)]


def ret_redondo(x0, z0, x1, z1, r, n=4):
    pts = []
    for (cx, cz, a0) in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return pts


def camada(k):
    """Profundidade (y) da camada k de um adesivo no rosto: 0 = fundo, colado 3 mm à frente da face."""
    return -0.003 - 0.008 * k


def adesivo(m, contorno, k, mat, esp=None):
    m.placa(contorno, camada(k), esp or (0.008 if k == 0 else 0.006), mat)


# ---------------------------------------------------------------- rosto

def olho(pre, lado, pai, centro, raios, iris_mat, iris_r, pup_r):
    m = Malha(f"{pre}olho_{lado}")
    m.esfera((0, 0, 0), raios, M["olho"], seg=32, aneis=16)
    ob = m.objeto(pai, centro)
    f = -raios[1]
    p = Malha(f"{pre}pupila_{lado}")
    p.esfera((0, f - 0.003, 0), (iris_r, 0.007, iris_r * 1.12), iris_mat, seg=28, aneis=10)
    p.esfera((0, f - 0.009, 0), (pup_r[0], 0.004, pup_r[1]), M["preto"], seg=20, aneis=8)
    pup = p.objeto(ob)
    b = Malha(f"{pre}brilho_{lado}")
    b.esfera((iris_r * 0.38, f - 0.013, iris_r * 0.45), (iris_r * 0.3, 0.003, iris_r * 0.3), M["brilho"], seg=12, aneis=6)
    b.objeto(pup)
    return ob


def sobrancelha(pre, lado, pai, centro, comp, alt, mat, prof):
    pts = arco((-comp / 2, 0), (comp / 2, 0), alt * 0.3, n=9)
    esp = [alt * (0.65 + 0.35 * i / 8) for i in range(9)]  # mais grossa na ponta de dentro (perto do nariz)
    if lado == "D":
        esp.reverse()
    m = Malha(f"{pre}sobrancelha_{lado}")
    m.placa(contorno_curva(pts, esp), prof / 2, prof, mat)
    ob = m.objeto(pai, centro)
    chanfro(ob, 0.006, 2)
    return ob


def olho_desmaio(pre, lado, pai, centro, tam):
    m = Malha(f"{pre}olhoX_{lado}")
    for a in (0.785, -0.785):
        rot = [(x * math.cos(a) - z * math.sin(a), x * math.sin(a) + z * math.cos(a))
               for (x, z) in ret_redondo(-tam, -0.016, tam, 0.016, 0.012)]
        adesivo(m, rot, 0 if a > 0 else 1, M["linha"])
    ob = m.objeto(pai, centro)
    return ob


def linhas_dentes(nome, pai, xs, z0, z1, x0, x1, k):
    """Riscos entre os dentes (sem contorno no Godot: o nome termina em _linha)."""
    m = Malha(nome + "_linha")
    for x in xs:
        adesivo(m, [(x - 0.003, z0), (x + 0.003, z0), (x + 0.003, z1), (x - 0.003, z1)], k, M["linha"], 0.003)
    adesivo(m, [(x0, -0.003), (x1, -0.003), (x1, 0.003), (x0, 0.003)], k, M["linha"], 0.003)
    return m.objeto(pai)


def bocas_borracha(pai, centro):
    pre = "b_"
    obs = []
    # sorriso de lado, confiante (padrão)
    m = Malha(pre + "boca_sorriso")
    pts = arco((-0.085, 0.012), (0.08, 0.035), -0.035, n=11)
    adesivo(m, contorno_curva(pts, [0.014 + 0.016 * math.sin(math.pi * i / 10) for i in range(11)]), 0, M["linha"])
    obs.append(m.objeto(pai, centro))
    # boca aberta (gritando / feliz): D com dentes em cima e língua
    m = Malha(pre + "boca_aberta")
    topo = [(-0.1 + 0.2 * i / 8, 0.035) for i in range(8)]
    baixo = [(0.1 * math.cos(t), 0.035 - 0.105 * math.sin(t)) for t in (math.pi * k / 16 for k in range(16))]
    adesivo(m, topo + baixo, 0, M["boca"])
    ts = [math.pi * (0.2 + 0.6 * k / 10) for k in range(11)]
    lingua = [(0.088 * math.cos(t), 0.035 - 0.092 * math.sin(t)) for t in ts]
    lingua += arco(lingua[-1], lingua[0], 0.02, n=9)[1:-1]
    adesivo(m, lingua, 1, M["lingua"])
    adesivo(m, [(-0.075, 0.029), (0.075, 0.029), (0.075, 0.012), (0.063, 0.005), (-0.063, 0.005), (-0.075, 0.012)],
            1, M["dente"])
    obs.append(m.objeto(pai, centro))
    # dentes cerrados (bravo / esforço)
    m = Malha(pre + "boca_brava")
    adesivo(m, ret_redondo(-0.095, -0.04, 0.095, 0.04, 0.022), 0, M["boca"])
    adesivo(m, ret_redondo(-0.083, -0.029, 0.083, 0.029, 0.014), 1, M["dente"])
    ob = m.objeto(pai, centro)
    linhas_dentes(pre + "boca_brava", ob, (-0.042, 0.0, 0.042), -0.029, 0.029, -0.083, 0.083, 2)
    obs.append(ob)
    # "O" de susto
    m = Malha(pre + "boca_o")
    adesivo(m, elipse(0, -0.005, 0.04, 0.05), 0, M["boca"])
    adesivo(m, elipse(0, -0.028, 0.024, 0.013, 16), 1, M["lingua"])
    obs.append(m.objeto(pai, centro))
    # reta (parado / concentrado)
    m = Malha(pre + "boca_reta")
    adesivo(m, contorno_curva(arco((-0.065, 0), (0.065, 0.004), 0.0, 7), [0.02] * 7), 0, M["linha"])
    obs.append(m.objeto(pai, centro))
    return obs


def bocas_apontador(pai, centro):
    pre = "a_"
    obs = []

    def fileira(m, xs, borda, sinal, alt, k):
        """Dentes pontudos ao longo de uma borda (sinal -1: pendurados no lábio de cima; +1: de baixo)."""
        for x0, x1 in zip(xs, xs[1:]):
            x0, x1 = x0 + 0.003, x1 - 0.003
            xm = (x0 + x1) / 2
            b0, b1, bm = borda(x0) + sinal * 0.006, borda(x1) + sinal * 0.006, borda(xm) + sinal * 0.006
            h0, h1, hm = alt(x0), alt(x1), alt(xm)
            adesivo(m, [(x0, b0), (x1, b1), (x1, b1 + sinal * h1 * 0.55), (xm, bm + sinal * hm),
                        (x0, b0 + sinal * h0 * 0.55)], k, M["dente"])

    # sorrisão cheio de dentes (padrão)
    m = Malha(pre + "boca_dentes")
    W = 0.19
    topo = lambda x: 0.045 - 0.02 * (1 - (x / W) ** 2)  # noqa: E731
    fundo = lambda x: 0.045 - 0.125 * (1 - (x / W) ** 2)  # noqa: E731
    xs = [-W + 2 * W * i / 16 for i in range(17)]
    adesivo(m, [(x, topo(x)) for x in xs] + [(x, fundo(x)) for x in reversed(xs[1:-1])], 0, M["boca"])
    altura = lambda x: topo(x) - fundo(x)  # noqa: E731
    fileira(m, [-0.15 + 0.3 * i / 7 for i in range(8)], topo, -1, lambda x: 0.45 * altura(x), 1)
    fileira(m, [-0.125 + 0.25 * i / 6 for i in range(7)], fundo, 1, lambda x: 0.36 * altura(x), 1)
    obs.append(m.objeto(pai, centro))
    # gargalhada: boca aberta, dentes em cima e embaixo, língua
    m = Malha(pre + "boca_risada")
    W = 0.17
    topo2 = lambda x: 0.07 - 0.015 * (1 - (x / W) ** 2)  # noqa: E731
    fundo2 = lambda x: 0.07 - 0.2 * max(0.0, 1 - (x / W) ** 2) ** 0.7  # noqa: E731
    xs = [-W + 2 * W * i / 20 for i in range(21)]
    adesivo(m, [(x, topo2(x)) for x in xs] + [(x, fundo2(x)) for x in reversed(xs[1:-1])], 0, M["boca"])
    lx = [-0.09 + 0.18 * i / 10 for i in range(11)]
    lingua = [(x, fundo2(x) + 0.008) for x in reversed(lx)]
    lingua += arco(lingua[-1], lingua[0], 0.05, n=11)[1:-1]
    adesivo(m, lingua, 1, M["lingua"])
    fileira(m, [-0.13 + 0.26 * i / 6 for i in range(7)], topo2, -1, lambda x: 0.05, 1)
    fileira(m, [-0.08 + 0.16 * i / 4 for i in range(5)], fundo2, 1, lambda x: 0.035, 2)
    obs.append(m.objeto(pai, centro))
    # dentes cerrados (bravo)
    m = Malha(pre + "boca_brava")
    adesivo(m, ret_redondo(-0.16, -0.05, 0.16, 0.05, 0.03), 0, M["boca"])
    adesivo(m, ret_redondo(-0.148, -0.039, 0.148, 0.039, 0.02), 1, M["dente"])
    ob = m.objeto(pai, centro)
    linhas_dentes(pre + "boca_brava", ob, (-0.1, -0.05, 0.0, 0.05, 0.1), -0.039, 0.039, -0.148, 0.148, 2)
    obs.append(ob)
    # "O" de susto
    m = Malha(pre + "boca_o")
    adesivo(m, elipse(0, -0.01, 0.065, 0.08), 0, M["boca"])
    adesivo(m, elipse(0, -0.05, 0.038, 0.02, 16), 1, M["lingua"])
    obs.append(m.objeto(pai, centro))
    return obs


def rosto(pre, corpo, face_y, olho_x, olho_z, olho_r, iris, iris_r, pup_r, sobr, boca_z, bocas):
    """Monta o rosto colado na face -Y do corpo. sobr = (z, comprimento, altura, material, profundidade)."""
    for lado, s in (("E", -1), ("D", 1)):
        centro = (s * olho_x, face_y - olho_r[1] - 0.003, olho_z)
        olho(pre, lado, corpo, centro, olho_r, iris, iris_r, pup_r)
        sz, comp, alt, mat, prof = sobr
        sobrancelha(pre, lado, corpo, (s * olho_x * 1.02, face_y - 0.003 - prof / 2, sz), comp, alt, mat, prof)
        esconder(olho_desmaio(pre, lado, corpo, (s * olho_x, face_y, olho_z), olho_r[0] * 0.8))
    obs = bocas(corpo, (0, face_y, boca_z))
    for ob in obs[1:]:
        esconder(ob)


def esconder(ob):
    """Fica fora da prévia; o Godot é quem decide o que aparece."""
    for o in [ob] + list(ob.children_recursive):
        o.hide_render = True
        o.hide_set(True)


# ---------------------------------------------------------------- membros, luvas e tênis

def membro(nome, comp, r0, r1, loc):
    m = Malha(nome)
    m.capsula((0, 0, 0), (0, 0, -comp), r0, r1, M["membro"], aneis=4, lados=16)
    return m.objeto(None, loc)


LUVA_FURO = 0.13  # do punho até o meio do punho fechado (por onde passa o cabo); igual ao Godot


def luva(nome, cor, punho, loc):
    """Luva de desenho animado fechada, segurando um cabo atravessado (eixo X, pra frente), como
    se segura uma espada: os quatro dedos dobrados em fileira ao longo do cabo, a palma do lado do
    corpo (+Y) e o polegar por cima. Origem no punho; a mão desce em -Z; o cabo passa em (x, 0, -LUVA_FURO)."""
    m = Malha(nome)
    m.torno([(0.0, 0.0), (0.05, 0.0), (0.056, -0.04), (0.0, -0.04)], punho, lados=24)
    m.toro((0, 0, -0.004), 0.05, 0.017, punho, seg=28, lados=10)
    zc, raio = -LUVA_FURO, 0.083  # raio da dobra dos dedos (o lápis na mão tem ~0.06)
    m.esfera((0, 0.05, zc + 0.01), (0.08, 0.05, 0.085), cor)  # palma
    for i, x in enumerate((-0.05, -0.017, 0.017, 0.05)):
        r = 0.025 if i in (1, 2) else 0.023
        pts = [(x, -raio * math.cos(math.radians(a)), zc + raio * math.sin(math.radians(a)))
               for a in (100, 60, 25, -10, -45, -80, -110)]
        m.tubo(pts, r, cor, lados=14)
    m.capsula((0.075, 0.035, zc + 0.075), (0.045, -0.05, zc + 0.095), 0.03, 0.026, cor, aneis=4, lados=14)  # polegar
    return m.objeto(None, loc)


def contorno_pe(n=32):
    pts = []
    for i in range(n):
        a = math.tau * i / n
        c = math.cos(a)
        pts.append((0.03 + 0.125 * c, (0.057 + 0.011 * c) * math.sin(a)))
    return pts


def tenis(nome, cabedal, detalhe, loc):
    """Tênis de cano alto. Origem no tornozelo; sola em z = -0.12; bico pra +X."""
    m = Malha(nome)
    pe = contorno_pe()
    base = -TORNOZELO_Z
    m.prisma(pe, base, base + 0.034, M["sola"])
    m.prisma([(x * 1.012 - 0.0004, y * 1.03) for x, y in pe], base + 0.014, base + 0.021, detalhe)  # listra
    m.esfera((0.025, 0, base + 0.036), (0.118, 0.057, 0.062), cabedal)
    m.capsula((-0.025, 0, base + 0.03), (-0.025, 0, -0.004), 0.058, 0.052, cabedal, aneis=4, lados=20)
    m.toro((-0.025, 0, 0.0), 0.05, 0.013, M["sola"], seg=28, lados=10)  # gola acolchoada
    m.esfera((0.105, 0, base + 0.034), (0.058, 0.059, 0.041), M["sola"])  # biqueira
    m.esfera((0.03, 0, -0.03), (0.022, 0.034, 0.045), cabedal, rot=Matrix.Rotation(-0.5, 4, "Y"))  # lingueta
    for x, z in ((0.078, -0.042), (0.055, -0.033), (0.033, -0.03)):  # cadarço
        m.capsula((x, -0.034, z), (x, 0.034, z), 0.009, 0.009, M["sola"], aneis=2, lados=8)
    m.esfera((-0.078, 0, -0.045), (0.024, 0.046, 0.05), detalhe)  # calcanhar
    rot = Matrix.Rotation(math.pi / 2, 4, "X")
    m.cilindro((-0.025, -0.057, -0.04), 0.022, 0.022, 0.008, M["sola"], rot=rot, seg=20)  # selo do tornozelo
    m.cilindro((-0.025, -0.062, -0.04), 0.012, 0.012, 0.006, detalhe, rot=rot, seg=16)
    ob = m.objeto(None, loc)
    chanfro(ob, 0.008, 2)
    return ob


# ---------------------------------------------------------------- personagens

def borracha(X):
    L, P, A = 0.62, 0.46, 0.62
    m = Malha("borracha_corpo")
    bmesh.ops.create_cube(m.bm, size=1.0, matrix=Matrix.Translation((0, 0, A / 2)) @ Matrix.Diagonal((L, P, A, 1)))
    bmesh.ops.bisect_plane(m.bm, geom=m.bm.verts[:] + m.bm.edges[:] + m.bm.faces[:], plane_co=(0, 0, 0),
                           plane_no=(1, 0, 0))
    azul, verm = m._mi(M["borr_azul"]), m._mi(M["borr_verm"])
    for f in m.bm.faces:
        f.material_index = azul if f.calc_center_median().x < 0 else verm
    corpo = m.objeto(None, (X, 0, B_CORPO_Z))
    chanfro(corpo, 0.1, 6)
    rosto("b_", corpo, -P / 2, 0.12, 0.38, (0.088, 0.018, 0.108), M["iris_b"], 0.052, (0.03, 0.034),
          (0.51, 0.15, 0.048, M["sobr_b"], 0.06), 0.17, bocas_borracha)
    partes = [corpo]
    partes.append(membro("borracha_braco", 0.3, 0.032, 0.028, (X + 0.33, 0, B_OMBRO_Z)))
    partes.append(luva("borracha_luva", M["luva_b"], M["punho_b"], (X + 0.33, 0, B_OMBRO_Z - 0.33)))
    partes.append(membro("borracha_perna", B_QUADRIL_Z - TORNOZELO_Z, 0.034, 0.03, (X + 0.13, 0, B_QUADRIL_Z)))
    partes.append(tenis("borracha_tenis", M["tenis_azul"], M["vermelho"], (X + 0.13, 0, TORNOZELO_Z)))
    return partes


def apontador(X, cortadores):
    L, P, A = 0.74, 0.56, 0.65
    hy, ry, rz = P / 2, 0.17, 0.62
    perfil = [(-hy, 0), (hy, 0), (hy, A), (ry, A), (ry, rz), (-ry, rz), (-ry, A), (-hy, A)]  # (y, z)
    m = Malha("apontador_corpo")
    faces = m.prisma(perfil, -L / 2, L / 2, M["aluminio"], eixo="x")
    serr = m._mi(M["serrilha"])
    for f in faces:  # topo dos trilhos com serrilhado
        if all(abs(v.co.z - A) < 1e-6 for v in f.verts) and all(abs(v.co.y) >= ry - 1e-6 for v in f.verts):
            f.material_index = serr
    corpo = m.objeto(None, (X, 0, A_CORPO_Z))
    chanfro(corpo, 0.012, 2)
    # furo cônico na ponta +X, frisos verticais nas laterais
    c = Malha("cort_furo")
    c.cilindro((0, 0, 0), 0.025, 0.13, 0.38, M["furo"], rot=Matrix.Rotation(math.pi / 2, 4, "Y"), seg=40)
    cortador(c, cortadores, corpo, (0.2, 0, 0.32))
    frisos = Malha("cort_frisos")
    xs_frente = (-0.33, -0.29, 0.29, 0.33)
    xs_tras = [-0.33 + 0.66 * i / 14 for i in range(15)]
    for xs, y in ((xs_frente, -hy), (xs_tras, hy)):
        for x in xs:
            frisos.caixa((x, y, 0.29), (0.014, 0.024, 0.44), M["furo"])
    cortador(frisos, cortadores, corpo)
    booleano(corpo, cortadores)
    # lâmina de aço no topo, presa com parafuso Phillips
    lam = Malha("apontador_lamina")
    lam.prisma([(-0.14, 0.0), (0.12, 0.0), (0.12, 0.018), (-0.115, 0.018)], -0.3, 0.3, M["aco"], eixo="x")
    lamina = lam.objeto(corpo, (0, 0, rz))
    chanfro(lamina, 0.003, 1)
    par = Malha("apontador_parafuso")
    par.torno([(0.0, 0.0), (0.045, 0.0), (0.045, 0.01), (0.04, 0.02), (0.028, 0.027), (0.0, 0.03)], M["parafuso"],
              lados=32)
    parafuso = par.objeto(lamina, (0.02, -0.01, 0.018))
    fenda = Malha("cort_fenda")
    for a in (0, math.pi / 2):
        fenda.caixa((0, 0, 0.03), (0.07, 0.011, 0.02), M["fenda"], rot=Matrix.Rotation(a, 4, "Z"))
    cort_f = bpy.data.collections.new("cort_parafuso")
    bpy.context.scene.collection.children.link(cort_f)
    cortador(fenda, cort_f, parafuso)
    booleano(parafuso, cort_f).use_self = True  # a cruz da fenda são duas caixas que se cruzam
    rosto("a_", corpo, -hy, 0.13, 0.43, (0.085, 0.018, 0.095), M["iris_a"], 0.05, (0.014, 0.034),
          (0.565, 0.17, 0.06, M["sobr_a"], 0.07), 0.2, bocas_apontador)
    partes = [corpo]
    partes.append(membro("apontador_braco", 0.28, 0.034, 0.03, (X + L / 2 + 0.01, 0, A_OMBRO_Z)))
    partes.append(luva("apontador_luva", M["luva_a"], M["punho_a"], (X + L / 2 + 0.01, 0, A_OMBRO_Z - 0.31)))
    partes.append(membro("apontador_perna", A_QUADRIL_Z - TORNOZELO_Z + 0.02, 0.036, 0.032,
                         (X + 0.16, 0, A_QUADRIL_Z + 0.02)))
    partes.append(tenis("apontador_tenis", M["tenis_preto"], M["vermelho"], (X + 0.16, 0, TORNOZELO_Z)))
    return partes


def cortador(malha, colecao, alvo, loc=(0, 0, 0)):
    ob = malha.objeto(None, (0, 0, 0), colecao)
    bpy.context.view_layer.update()
    ob.matrix_world = alvo.matrix_world @ Matrix.Translation(loc)
    ob.display_type = "WIRE"
    ob.hide_render = True
    return ob


def booleano(ob, colecao):
    md = ob.modifiers.new("Corte", "BOOLEAN")
    md.operation = "DIFFERENCE"
    md.operand_type = "COLLECTION"
    md.collection = colecao
    md.solver = "EXACT"
    md.material_mode = "TRANSFER"
    return md


def previa_lado_oposto(partes, soma_x):
    """Cópias espelhadas (braço/luva/perna/tênis do outro lado) só pra prévia: não são exportadas."""
    for p in partes:
        c = bpy.data.objects.new(p.name + "_previa", p.data)
        bpy.context.scene.collection.objects.link(c)
        c.location = (soma_x - p.location.x, p.location.y, p.location.z)
        c.scale.x = -1
        PREVIA.append(c)


PREVIA = []


# ---------------------------------------------------------------- lápis

R_LAPIS = 0.075
APOTEMA = R_LAPIS * math.cos(math.pi / 6)
R_GRAFITE = 0.021
N_ANG = 72  # múltiplo de 6: os cantos do sextavado caem em vértices


def r_hex(t):
    return APOTEMA / math.cos(((t + math.pi / 6) % (math.pi / 3)) - math.pi / 6)


def ponta_quebrada(m, anel0, z_anel0):
    """Fecha a ponta quebrada (z ~ 0): madeira lascada em volta e o miolo de grafite saindo."""
    bm = m.bm
    meio = []
    for k in range(N_ANG):
        t = math.tau * k / N_ANG
        f = 0.62
        meio.append(bm.verts.new((f * r_hex(t) * math.cos(t), f * r_hex(t) * math.sin(t), random.uniform(-0.022, 0.012))))
    graf = [bm.verts.new((R_GRAFITE * math.cos(math.tau * k / N_ANG), R_GRAFITE * math.sin(math.tau * k / N_ANG),
                          -0.006)) for k in range(N_ANG)]
    centro = bm.verts.new((0, 0, -0.014))
    mad, gr = m._mi(M["madeira"]), m._mi(M["grafite"])
    for k in range(N_ANG):
        k1 = (k + 1) % N_ANG
        for a, b, mi in ((anel0, meio, mad), (meio, graf, mad)):
            f = bm.faces.new((a[k], a[k1], b[k1], b[k]))
            f.material_index, f.smooth = mi, False
        f = bm.faces.new((graf[k], graf[k1], centro))
        f.material_index, f.smooth = gr, True


def lascas(pai):
    for i in range(5):
        a = math.tau * i / 5 + random.uniform(-0.3, 0.3)
        r = random.uniform(0.035, 0.06)
        m = Malha(f"lasca{i}")
        comp = random.uniform(0.05, 0.1)
        largura = random.uniform(0.014, 0.022)
        base = [Vector((math.cos(a + d) * largura, math.sin(a + d) * largura, 0)) for d in (-0.9, 0.9)]
        base.append(Vector((math.cos(a + math.pi) * largura * 0.3, math.sin(a + math.pi) * largura * 0.3, 0.004)))
        ponta = Vector((math.cos(a) * 0.012, math.sin(a) * 0.012, -comp))
        vs = [m.bm.verts.new(v) for v in base] + [m.bm.verts.new(ponta)]
        for tri in ((0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)):
            f = m.bm.faces.new([vs[j] for j in tri])
            f.material_index = m._mi(M["lasca"])
        m.objeto(pai, (math.cos(a) * r, math.sin(a) * r, 0.0))


def lapis(nome, apontado, loc):
    """Metade do lápis. Origem na ponta quebrada; cresce em +Z.
    Apontada: o cone corta o sextavado e a tinta amarela termina nas ondinhas (r = min(sextavado, cone))."""
    m = Malha(nome)
    bm = m.bm
    zs = [0.0, 0.05, 0.15, 0.3, 0.45, 0.6]
    z_cone, inclin = 0.6, (R_LAPIS - 0.004) / 0.235
    if apontado:
        z_ap = z_cone + (R_LAPIS - APOTEMA) / inclin  # onde as ondinhas terminam
        zs += [z_cone + (z_ap - z_cone) * i / 30 for i in range(1, 31)]
        z_fim = z_cone + (R_LAPIS - 0.004) / inclin
        zs += [z_ap + (z_fim - z_ap) * i / 24 for i in range(1, 25)]
    else:
        zs += [0.62]

    def r_cone(z):
        return R_LAPIS - max(0.0, z - z_cone) * inclin if apontado else 9.0

    aneis = []
    for i, z in enumerate(zs):
        anel = []
        for k in range(N_ANG):
            t = math.tau * k / N_ANG
            r = min(r_hex(t), r_cone(z))
            zz = z + (random.uniform(-0.01, 0.012) if i == 0 else 0.0)
            anel.append(bm.verts.new((r * math.cos(t), r * math.sin(t), zz)))
        aneis.append(anel)
    pin, mad, gr = m._mi(M["pintura"]), m._mi(M["madeira"]), m._mi(M["grafite"])
    for i in range(len(zs) - 1):
        zc = (zs[i] + zs[i + 1]) / 2
        for k in range(N_ANG):
            k1 = (k + 1) % N_ANG
            f = bm.faces.new((aneis[i][k], aneis[i][k1], aneis[i + 1][k1], aneis[i + 1][k]))
            tc = math.tau * (k + 0.5) / N_ANG
            rc = r_cone(zc)
            if rc <= R_GRAFITE:
                f.material_index, f.smooth = gr, True
            elif r_hex(tc) <= rc + 1e-6:
                f.material_index, f.smooth = pin, False
            else:
                f.material_index, f.smooth = mad, True
    topo = bm.verts.new((0, 0, zs[-1] + (0.003 if apontado else 0.0)))
    for k in range(N_ANG):
        f = bm.faces.new((aneis[-1][k], aneis[-1][(k + 1) % N_ANG], topo))
        f.material_index, f.smooth = (gr, True) if apontado else (pin, False)
    ponta_quebrada(m, aneis[0], 0.0)
    ob = m.objeto(None, loc)
    lascas(ob)
    if not apontado:
        p = Malha("lapis_ponteira")
        perfil = [(0.0, 0.595), (0.074, 0.595), (0.079, 0.598)]
        for z in (0.62, 0.66):
            perfil += [(0.079, z), (0.075, z + 0.004), (0.075, z + 0.008), (0.079, z + 0.012)]
        perfil += [(0.079, 0.712), (0.074, 0.716), (0.0, 0.716)]
        p.torno(perfil, M["ponteira"], lados=36)
        p.objeto(ob)
        b = Malha("lapis_borrachinha")
        b.torno([(0.0, 0.71), (0.071, 0.71), (0.071, 0.80), (0.068, 0.82), (0.06, 0.835), (0.045, 0.844),
                 (0.025, 0.848), (0.0, 0.849)], M["rosa"], lados=36)
        b.objeto(ob)
    return ob


# ---------------------------------------------------------------- prévia (toon com contorno)

def previa(objs, arquivo):
    import toon_setup
    sc = bpy.context.scene
    malhas = [o for o in objs if o.type == "MESH" and not o.hide_render]
    r = toon_setup.run(objects=[o.name for o in malhas], bands=2, shadow_tint=(0.62, 0.58, 0.78), rim=0.25,
                       spec=0.3, outline=0.006)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 4.6
    cam.location = (0.3, -8, 1.6)
    cam.rotation_euler = (math.radians(82), 0, 0)
    sc.camera = cam
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1800, 760
    sc.render.film_transparent = False
    mundo = bpy.data.worlds.new("Papel")
    if mundo.node_tree is None:
        mundo.use_nodes = True
    fundo = next(n for n in mundo.node_tree.nodes if n.type == "BACKGROUND")
    fundo.inputs["Color"].default_value = (0.85, 0.83, 0.78, 1)
    sc.world = mundo
    sc.render.filepath = arquivo
    bpy.ops.render.render(write_still=True)
    return r


# ---------------------------------------------------------------- tudo

def main():
    limpar_cena()
    criar_materiais()
    cortadores = bpy.data.collections.new("cortadores")
    bpy.context.scene.collection.children.link(cortadores)

    grupos = {
        "borracha": borracha(-1.05),
        "apontador": apontador(0.45, cortadores),
        "lapis": [lapis("lapis_borracha", False, (1.55, 0, 0.0)), lapis("lapis_grafite", True, (1.8, 0, 0.0))],
    }
    # congela modificadores (chanfros e furos) e joga fora os cortadores
    for ob in list(bpy.data.objects):
        if ob.type == "MESH" and ob.modifiers and not ob.name.startswith("cort_"):
            aplicar_modificadores(ob)
    for col in [c for c in bpy.data.collections if c.name.startswith("cort")]:
        for ob in list(col.all_objects):
            bpy.data.objects.remove(ob)
        bpy.data.collections.remove(col)
    previa_lado_oposto(grupos["borracha"][1:], 2 * -1.05)
    previa_lado_oposto(grupos["apontador"][1:], 2 * 0.45)

    blend = os.path.join(PASTA, "personagens.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    rel = {}
    if not RAPIDO:
        tex = os.path.join(PASTA, "texturas")
        for nome, rug, metal in (("borracha_corpo", 0.85, 0.0), ("apontador_corpo", 0.35, 1.0),
                                 ("lapis_borracha", 0.5, 0.0), ("lapis_grafite", 0.5, 0.0)):
            rel[nome] = assar_cor(bpy.data.objects[nome], res=1024, pasta=tex, rug=rug, metal=metal)
        bpy.ops.wm.save_as_mainfile(filepath=blend)

    import export_asset
    for nome, partes in grupos.items():
        r = export_asset.run(preset="godot", objects=[p.name for p in partes], out=os.path.join(PASTA, nome + ".glb"))
        rel["export_" + nome] = [{k: f[k] for k in ("file", "ok", "kb", "summary") if k in f} for f in r["files"]]
        rel["avisos_" + nome] = r.get("warnings")

    if not RAPIDO:
        import qa_check
        import review_shots
        todos = [o for g in grupos.values() for p in g for o in [p] + list(p.children_recursive) if o.type == "MESH"]
        qa = qa_check.run(objects=[o.name for o in todos], profile="game")
        rel["qa"] = {k: qa[k] for k in qa if k != "objects"} if isinstance(qa, dict) else qa
        rev = os.environ.get("REVISAO", os.path.join(tempfile.gettempdir(), "revisao_personagens"))  # fora do projeto
        for nome, partes in grupos.items():
            obs = [o for p in partes for o in [p] + list(p.children_recursive) if o.type == "MESH" and not o.hide_render]
            r = review_shots.run(objects=[o.name for o in obs], out=os.path.join(rev, nome + ".png"),
                                 mode="material", res=420, views=["front", "three_quarter", "right"])
            rel["revisao_" + nome] = r.get("sheet")
        visiveis = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render]
        rel["previa"] = previa(visiveis, os.path.join(PASTA, "personagens_previa.png"))
    print("RELATORIO", rel)


if __name__ == "__main__":
    main()
