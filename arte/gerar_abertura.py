# Abertura do jogo em vídeo, feita no Blender (toon com contorno, igual ao jogo):
# 1) à noite, a Ruthe termina o desenho a lápis; larga o lápis e pega a caneta sem querer: risco de tinta!
#    Tenta a borracha, só mancha; desiste, deixa a mancha e cai no sono   2) zoom na cabeça: entra no sonho
# 3) na mesa, a Borracha e o Apontador ganham vida e brigam pelo lápis: CRAC!
# 4) o Apontador rabisca a página e mergulha nela; a Borracha e a caneta PIC vão atrás.
#
# Montar a cena (brinquedos de arte/personagens.blend, Ruthe de arte/ruthe.blend, móveis de arte/moveis.blend):
#   blender --background --factory-startup --python arte/gerar_abertura.py [-- --previa PASTA]
#   -> arte/abertura.blend      (abre no Blender e dá play)
#   -> arte/abertura_tempos.json (legendas e sons; o Godot sincroniza por ele)
#   --previa PASTA: também renderiza uns quadros-chave em PASTA pra conferir.
# Renderizar e converter pro Godot (vídeo Theora .ogv):
#   blender --background arte/abertura.blend --render-anim
#   ffmpeg -y -framerate 24 -i arte/abertura_quadros/%04d.png -c:v libtheora -q:v 8 arte/abertura.ogv

import json
import math
import os
import random
import sys

import bpy
from bpy_extras import anim_utils
from mathutils import Euler, Matrix, Quaternion, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from blender_util import Malha, _principled, _sock, chanfro, lin, limpar_cena, material, vazio  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FPS = 24
LARG, ALT = 1280, 592  # só a faixa entre as tarjas pretas da tela do Godot (720 - 2 * 64)
FOV = 2 * math.atan(math.tan(math.radians(24)) * ALT / 720)  # o mesmo enquadramento da câmera de 48° do Godot


def G(x, y, z):
    """Posição em coordenadas do Godot (Y pra cima; a Ruthe olha pra -Z) -> Blender."""
    return Vector((x, -z, y))


def GT(x, y, z):
    """Tamanho de caixa do Godot -> Blender."""
    return (x, z, y)


MESA = 0.75                       # altura do tampo
TOPO = MESA + 0.008               # em cima da página do caderno
S = 0.05                          # escala dos brinquedos (~5,5 cm)
PAGINA = G(0.24, MESA, -1.72)     # centro da página direita (x, y)
LAPIS_X = 0.38                    # onde a Ruthe larga o lápis (ao alcance da mão dela)
BRIGA = 1.50                      # y onde os brinquedos brigam
DESLOCA = Vector((LAPIS_X - 0.62, BRIGA - 1.58, 0))  # a briga veio pra cá: as câmeras dela vêm junto
TINTA, GRAFITE = (0.08, 0.22, 0.85), (0.33, 0.33, 0.37)
VERMELHO, AZUL = (1.0, 0.13, 0.2), (0.08, 0.38, 1.0)
PAUTA, MARGEM, CONTORNO = (0.55, 0.72, 0.92), (0.92, 0.35, 0.38), (0.08, 0.08, 0.1)
NOITE = (0.36, 0.4, 0.68)         # tom da sombra no quarto (azul de noite)
SONHO = (0.68, 0.56, 0.88)        # tom da sombra dentro do sonho (lilás)
CONTORNO_M = 0.003                # contorno = 0,3% da distância da câmera (~2,4 px)

# ---------------------------------------------------------------- roteiro (segundos)

PASSOS, PASSO = 34, 0.05  # rabisco do Apontador: 34 traços


def _roteiro():
    """Segundos de cada acontecimento. Devagar: cada fala tem tempo de ser lida (e dublada) antes da próxima."""
    # a Ruthe termina o desenho a lápis, larga o lápis e pega a caneta sem querer: risco de tinta!
    # Tenta a borracha, só mancha; desiste, boceja, se espreguiça e cai no sono, devagar
    t = {"solta_l": 6.4, "pega_c": 8.8, "risco": 9.6, "ops": 10.4, "solta_c": 13.0, "pega_b": 14.4,
         "esfrega_b": 15.4, "desiste": 20.4, "solta_b": 21.6, "boceja": 26.2, "espreguica": 27.0, "cochilo": 31.6}
    t["zoom"] = t["cochilo"] + 5.0
    t["sonho"] = t["cochilo"] + 6.2
    t["corte"] = t["cochilo"] + 11.8
    t["vida_b"] = t["corte"] + 3.9
    t["vida_a"] = t["vida_b"] + 2.9  # "Primeiro acordou a Borracha. Depois... o Apontador."
    t["briga"] = t["vida_a"] + 2.0
    t["puxa"] = t["briga"] + 4.5
    t["crac"] = t["puxa"] + 5.4
    t["pega"] = t["crac"] + 0.3
    t["risada"] = t["crac"] + 2.6
    t["salto_a"] = t["risada"] + 6.0
    t["rabisco"] = t["salto_a"] + 0.6
    t["rabisco_fim"] = t["rabisco"] + PASSOS * PASSO
    t["mergulho_a"] = t["rabisco_fim"] + 0.5
    t["pic"] = t["mergulho_a"] + 3.2
    t["salto_b"] = t["pic"] + 2.8
    t["mergulho_b"] = t["salto_b"] + 0.6
    t["final"] = t["mergulho_b"] + 3.8
    t["fim"] = t["final"] + 1.05
    return t


T = _roteiro()
QUADROS = round(T["fim"] * FPS)


def _textos():
    """Textos das legendas, lidos de scripts/tema.gd (pra calcular quanto tempo cada uma fica na tela)."""
    import re
    tema = open(os.path.join(AQUI, "..", "scripts", "tema.gd"), encoding="utf-8").read()
    return dict(re.findall(r'"(quarto_\w+)": "([^"]*)"', tema))


def leitura(texto):
    """Tempo confortável pra ler (e falar) a legenda."""
    return max(2.6, 1.3 + 0.075 * len(texto))


# [segundo, chave]; a duração vem do tamanho do texto. Quem fala: Tema.QUEM_FALA.
FALAS = [[0.3, "quarto_1"], [T["solta_l"], "quarto_1a"], [T["ops"] + 0.2, "quarto_1b"], [T["pega_b"], "quarto_1e"],
         [T["esfrega_b"] + 2.6, "quarto_1c"], [T["solta_b"], "quarto_1d"], [T["boceja"] + 0.2, "quarto_1f"],
         [T["cochilo"] + 1.4, "quarto_2c"], [T["cochilo"] + 5.4, "quarto_2"], [T["corte"] - 1.0, "quarto_2b"],
         [T["vida_b"], "quarto_2d"], [T["briga"] + 0.4, "quarto_3"], [T["puxa"] + 0.2, "quarto_3b"],
         [T["puxa"] + 2.8, "quarto_3c"], [T["crac"], "quarto_4"], [T["risada"], "quarto_5"],
         [T["salto_a"] + 0.4, "quarto_5b"], [T["pic"], "quarto_6"], [T["salto_b"] + 0.4, "quarto_7"]]


def legendas():
    textos = _textos()
    out = []
    for i, (a, chave) in enumerate(FALAS):
        dur = leitura(textos[chave])
        prox = FALAS[i + 1][0] if i + 1 < len(FALAS) else T["fim"]
        assert a + dur <= prox + 1e-6, f"legenda {chave} ({a:.1f}+{dur:.1f}) passa da próxima ({prox:.1f})"
        out.append([a, chave, dur])
    return out


def janela(chave):
    """(início, fim) em que a legenda está na tela."""
    return next((a, a + d) for a, c, d in legendas() if c == chave)


# quando a boca da Ruthe mexe (as falas dela; a última é ela resmungando dormindo, bem de leve)
RUTHE_FALA = [janela(k) + (1.0,) for k in ("quarto_1a", "quarto_1b", "quarto_1e", "quarto_1c", "quarto_1d")]
RUTHE_FALA.append(janela("quarto_2c") + (0.35,))


def boca_ruthe(t):
    """Quanto a boca abre falando (0..1): sílabas irregulares, fecha no fim de cada fala."""
    for a, b, forca in RUTHE_FALA:
        if a + 0.1 <= t < b - 0.5:
            silaba = 0.5 + 0.5 * math.sin(t * 15.0) * (0.75 + 0.25 * math.sin(t * 4.7))
            return silaba * forca * suave(fase(t, a + 0.1, 0.15)) * (1 - suave(fase(t, b - 0.8, 0.3)))
    return 0.0


def deixas():
    """Legendas (chaves de Tema.TEXTOS) e sons (Musica.sfx) com o segundo em que entram."""
    sons = [[T["solta_l"], "clique"], [T["pega_c"], "clique"], [T["solta_c"], "clique"], [T["pega_b"], "clique"],
            [T["esfrega_b"] + 0.3, "mancha"], [T["solta_b"], "clique"],
            [T["sonho"], "sonho"], [T["vida_b"], "brilho"], [T["vida_b"] + 0.24, "pulo"], [T["vida_a"], "brilho"],
            [T["vida_a"] + 0.24, "pulo"], [T["crac"], "crac"], [T["risada"], "risada"], [T["salto_a"], "pulo"],
            [T["salto_a"] + 0.6, "pouso"], [T["rabisco_fim"], "risada"], [T["mergulho_a"], "poof"],
            [T["pic"], "brilho"], [T["salto_b"], "pulo"], [T["mergulho_b"], "poof"]]
    sons += [[T["rabisco"] + (i - 1) * PASSO, "traco"] for i in range(4, PASSOS + 1, 4)]
    sons += [[T["risco"] + i * 0.15, "traco"] for i in range(4)]
    sons += [[0.3 + i * 0.55, "traco"] for i in range(int((T["solta_l"] - 0.9) / 0.55))]  # terminando o desenho
    sons += [[T["esfrega_b"] + i * 0.3, "apagar"] for i in range(int((T["desiste"] - T["esfrega_b"]) / 0.3))]
    # Borracha e Apontador falam na língua deles (resmungos); a legenda traduz
    for quem, janelas in (("borracha", SOM_B), ("apontador", SOM_A)):
        n = 0
        for a, b in janelas:
            for k in range(max(1, int((b - a - 0.3) / 1.0))):
                n += 1
                sons.append([a + 0.1 + k * 1.0, f"fala_{quem}_{n % 3 + 1}"])
    return {"duracao": round(T["fim"], 3), "fps": FPS,
            "legendas": [[round(a, 3), b, round(c, 3)] for a, b, c in legendas()],
            "sons": sorted([round(a, 3), b] for a, b in sons)}


# ---------------------------------------------------------------- curvas de tempo

def fase(t, t0, dur):
    if dur <= 0:
        return 1.0 if t >= t0 else 0.0
    return min(1.0, max(0.0, (t - t0) / dur))


def suave(k):
    return 0.5 - 0.5 * math.cos(math.pi * k)


def elastico(k):  # TRANS_ELASTIC + EASE_OUT do Godot
    if k <= 0.0:
        return 0.0
    if k >= 1.0:
        return 1.0
    return 2 ** (-10 * k) * math.sin((k - 0.075) * math.tau / 0.3) + 1


def volta_dentro(k):  # TRANS_BACK + EASE_IN
    return k * k * (2.70158 * k - 1.70158)


def lerp(a, b, k):
    return a + (b - a) * k


def seguir(eventos, t, vel=20.0):
    """Valor que persegue o alvo do último evento [(t, alvo)] (como o lerp por quadro do Godot)."""
    ini, alvo = eventos[0]
    v = alvo
    for te, a in eventos[1:]:
        if te > t:
            break
        v = alvo + (v - alvo) * math.exp(-vel * (te - ini))
        ini, alvo = te, a
    return alvo + (v - alvo) * math.exp(-vel * max(0.0, t - ini))


def salto(de, para, t, t0, dur=0.6, altura=0.05):
    k = fase(t, t0, dur)
    return de.lerp(para, k) + Vector((0, 0, math.sin(k * math.pi) * altura))


# ---------------------------------------------------------------- gravação das chaves

class Gravador:
    """Guarda o valor de cada canal em todo quadro e grava como chaves lineares, só onde muda."""

    def __init__(self):
        self.canais = {}
        self.quats = []

    def canal(self, idb, caminho, n=1):
        for i in range(n):
            self.canais.setdefault((idb, caminho, i if n > 1 else -1), [])

    def objeto(self, ob, loc=False, rot=False, esc=False):
        if loc:
            self.canal(ob, "location", 3)
        if rot:
            ob.rotation_mode = "QUATERNION"
            self.canal(ob, "rotation_quaternion", 4)
            self.quats.append([ob, None])
        if esc:
            self.canal(ob, "scale", 3)

    def amostrar(self):
        for par in self.quats:  # mesmo giro, sinal trocado: escolhe o mais perto do quadro anterior
            q = par[0].rotation_quaternion
            if par[1] is not None and q.dot(par[1]) < 0:
                par[0].rotation_quaternion = -q
            par[1] = par[0].rotation_quaternion.copy()
        for (idb, caminho, i), vals in self.canais.items():
            v = idb.path_resolve(caminho)
            vals.append(float(v[i]) if i >= 0 else float(v))

    def gravar(self):
        n_chaves = 0
        for (idb, caminho, i), vals in self.canais.items():
            n = len(vals)
            manter = [k for k in range(n) if k in (0, n - 1) or not (vals[k - 1] == vals[k] == vals[k + 1])]
            if len(manter) == 2 and vals[0] == vals[-1]:
                continue  # parado o tempo todo: fica com o valor, sem chave
            idb.keyframe_insert(caminho, index=i, frame=1)
            ad = idb.animation_data
            fc = anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot).fcurves.find(caminho, index=max(i, 0))
            kp = fc.keyframe_points
            kp.add(len(manter) - len(kp))
            co = []
            for k in manter:
                co += [k + 1, vals[k]]
            kp.foreach_set("co", co)
            for p in kp:
                p.interpolation = "LINEAR"
            fc.update()
            n_chaves += len(manter)
        return n_chaves


GR = Gravador()
VIS = []          # objetos cuja visibilidade é decidida quadro a quadro
ESCONDER = set()  # o que fica escondido no quadro atual


def esconder(ob, arvore=True):
    ESCONDER.add(ob)
    if arvore:
        ESCONDER.update(ob.children_recursive)


def ver(ob):
    """Registra o objeto e os filhos pra visibilidade por quadro."""
    for o in [ob] + list(ob.children_recursive):
        if o not in VIS:
            VIS.append(o)
            GR.canal(o, "hide_render")


# ---------------------------------------------------------------- materiais

def mat(nome, cor, rug=0.75, metal=0.0, alfa=1.0):
    return material("ab_" + nome, cor, rug, metal, alfa)


def emissivo(nome, cor, forca=1.0):
    m = bpy.data.materials.get("ab_" + nome)
    if m:
        return m
    m = bpy.data.materials.new("ab_" + nome)
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*lin(cor), 1)
    em.inputs["Strength"].default_value = forca
    nt.links.new(em.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return m


class Nos:
    """Atalhos pra montar materiais procedurais."""

    def __init__(self, nt):
        self.nt = nt

    def n(self, tipo, **props):
        no = self.nt.nodes.new(tipo)
        for k, v in props.items():
            setattr(no, k, v)
        return no

    def _por(self, soquete, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.nt.links.new(v, soquete)
        else:
            soquete.default_value = v

    def m(self, op, a, b=0.0, limitar=False):
        no = self.n("ShaderNodeMath", operation=op, use_clamp=limitar)
        self._por(no.inputs[0], a)
        self._por(no.inputs[1], b)
        return no.outputs[0]

    def mix(self, fator, a, b):
        no = self.n("ShaderNodeMix", data_type="RGBA")
        self._por(_sock(no.inputs, "Factor_Float"), fator)
        self._por(_sock(no.inputs, "A_Color"), a)
        self._por(_sock(no.inputs, "B_Color"), b)
        return _sock(no.outputs, "Result_Color")

    def xyz(self, saida):
        sep = self.n("ShaderNodeSeparateXYZ")
        self.nt.links.new(self.n("ShaderNodeTexCoord").outputs[saida], sep.inputs[0])
        return sep.outputs


def cor4(c):
    return (*lin(c), 1.0)


def mat_pagina():
    """Folha pautada: linhas azuis a cada 2,1 cm e a margem vermelha perto da espiral."""
    m = bpy.data.materials.new("ab_pagina")
    b = _principled(m)
    b.inputs["Roughness"].default_value = 0.9
    g = Nos(m.node_tree)
    x, y, _ = g.xyz("Object")
    faixa = g.m("LESS_THAN", g.m("FRACT", g.m("MULTIPLY", g.m("ADD", y, 0.1306), 1 / 0.021)), 0.06)
    dentro = g.m("MULTIPLY", g.m("LESS_THAN", g.m("ABSOLUTE", g.m("ADD", y, 0.004)), 0.128),
                 g.m("LESS_THAN", g.m("ABSOLUTE", x), 0.11))
    margem = g.m("MULTIPLY", g.m("LESS_THAN", g.m("ABSOLUTE", g.m("ADD", x, 0.08)), 0.0009),
                 g.m("LESS_THAN", g.m("ABSOLUTE", y), 0.15))
    cor = g.mix(g.m("MULTIPLY", faixa, dentro), cor4((0.99, 0.99, 0.97)), cor4(PAUTA))
    m.node_tree.links.new(g.mix(margem, cor, cor4(MARGEM)), b.inputs["Base Color"])
    return m


def mat_transparente(nome, cor_saida):
    """Emissão misturada com transparente pelo valor do nó 'alfa' (animado)."""
    m = bpy.data.materials.new("ab_" + nome)
    nt = m.node_tree
    nt.nodes.clear()
    g = Nos(nt)
    alfa = g.n("ShaderNodeValue", name="alfa")
    em = g.n("ShaderNodeEmission")
    g._por(em.inputs["Color"], cor_saida(g))
    mx = g.n("ShaderNodeMixShader")
    nt.links.new(alfa.outputs[0], mx.inputs[0])
    nt.links.new(g.n("ShaderNodeBsdfTransparent").outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], g.n("ShaderNodeOutputMaterial").inputs["Surface"])
    m.surface_render_method = "BLENDED"
    return m


def mat_veu():
    return mat_transparente("veu", lambda g: g.n("ShaderNodeRGB", name="cor").outputs[0])


def mat_redemoinho():
    """O redemoinho do sonho (o mesmo do shader antigo da abertura no Godot)."""
    def cor(g):
        forca = g.n("ShaderNodeValue", name="forca").outputs[0]
        tempo = g.n("ShaderNodeValue", name="tempo").outputs[0]
        x, y, _ = g.xyz("Generated")
        u = g.m("MULTIPLY", g.m("SUBTRACT", x, 0.5), LARG / ALT)
        v = g.m("SUBTRACT", y, 0.5)
        r = g.m("SQRT", g.m("ADD", g.m("MULTIPLY", u, u), g.m("MULTIPLY", v, v)))
        a = g.m("ARCTAN2", v, u)
        s = g.m("SINE", g.m("ADD", g.m("SUBTRACT", g.m("MULTIPLY", r, 38.0), g.m("MULTIPLY", tempo, 5.0)),
                            g.m("MULTIPLY", a, 3.0)))
        c = g.mix(g.m("ADD", g.m("MULTIPLY", s, 0.5), 0.5), cor4((0.78, 0.62, 1.0)), cor4((0.62, 0.86, 1.0)))
        centro = g.n("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP", clamp=True)
        g._por(centro.inputs["Value"], r)
        centro.inputs["From Min"].default_value, centro.inputs["From Max"].default_value = 0.35, 0.0
        c = g.mix(g.m("MULTIPLY", centro.outputs["Result"], forca), c, (1, 1, 1, 1))
        g.alfa_calc = g.m("ADD", g.m("MULTIPLY", forca, g.m("ADD", g.m("MULTIPLY", s, 0.45), 0.55)),
                          g.m("MULTIPLY", g.m("MAXIMUM", g.m("SUBTRACT", forca, 0.55), 0.0), 2.5), limitar=True)
        return c

    m = mat_transparente("redemoinho", cor)
    nt = m.node_tree
    alfa = nt.nodes["alfa"]
    calc = next(n for n in nt.nodes if n.type == "MATH" and n.use_clamp)
    mx = next(n for n in nt.nodes if n.type == "MIX_SHADER")
    nt.links.new(calc.outputs[0], mx.inputs[0])
    nt.nodes.remove(alfa)
    return m


# ---------------------------------------------------------------- quarto

QUARTO = []  # malhas do cenário (toon de cenário)


def caixa(m, tam_g, pos_g, material_, rot=Matrix()):
    m.caixa(G(*pos_g), GT(*tam_g), material_, rot)


def cil(m, topo, base, alt, pos_g, material_, seg=24):
    """Cilindro em pé (como o Modelos.cilindro do Godot: raio de cima, raio de baixo)."""
    m.cilindro(G(*pos_g), base, topo, alt, material_, seg=seg)


def fechar(m, largura_chanfro=0.004, pai=None, loc=(0, 0, 0)):
    ob = m.objeto(pai, loc)
    if largura_chanfro:
        chanfro(ob, largura_chanfro, 2)
    QUARTO.append(ob)
    return ob


def quarto():
    rng = random.Random(3)
    tabuas = [mat(f"tabua{i}", tuple(c * f for c in (0.55, 0.36, 0.22))) for i, f in enumerate((0.9, 1.0, 1.1))]
    m = Malha("assoalho")
    for i in range(14):
        caixa(m, (0.43, 0.04, 6), (-3 + i * 0.44, -0.02, 0), tabuas[rng.randrange(3)])
    fechar(m, 0.006)
    parede, branco = mat("parede", (0.55, 0.72, 0.82)), mat("branco", (0.96, 0.96, 0.93))
    m = Malha("paredes")
    caixa(m, (6, 1.2, 0.08), (0, 0.6, -2.2), parede)
    caixa(m, (6, 0.9, 0.08), (0, 2.55, -2.2), parede)
    caixa(m, (2.55, 0.9, 0.08), (-1.775, 1.65, -2.2), parede)
    caixa(m, (2.55, 0.9, 0.08), (1.775, 1.65, -2.2), parede)
    caixa(m, (0.08, 3, 6), (-2.6, 1.5, 0), mat("parede_lado", (0.5, 0.66, 0.76)))
    caixa(m, (6, 0.1, 0.03), (0, 0.05, -2.15), branco)  # rodapé
    caixa(m, (0.03, 0.1, 6), (-2.55, 0.05, 0), branco)
    fechar(m)
    m = Malha("janela")  # batente, cruz e peitoril
    for x in (-0.5, 0.5):
        caixa(m, (0.06, 0.96, 0.1), (x, 1.65, -2.15), branco)
    for y in (1.18, 2.12):
        caixa(m, (1.06, 0.06, 0.1), (0, y, -2.15), branco)
    caixa(m, (0.03, 0.9, 0.04), (0, 1.65, -2.17), branco)
    caixa(m, (0.95, 0.03, 0.04), (0, 1.65, -2.17), branco)
    caixa(m, (1.2, 0.04, 0.2), (0, 1.15, -2.08), branco)
    fechar(m)
    # céu, lua e estrelas: brilham sozinhos (fora do toon)
    m = Malha("ceu")
    caixa(m, (1.0, 0.95, 0.02), (0, 1.65, -2.4), emissivo("ceu", (0.08, 0.12, 0.3)))
    m.esfera(G(0.25, 1.9, -2.38), (0.09, 0.09, 0.09), emissivo("lua", (1.0, 0.95, 0.78), 1.1), seg=32, aneis=16)
    for _ in range(16):
        m.esfera(G(rng.uniform(-0.45, 0.45), rng.uniform(1.22, 2.08), -2.385), (0.005,) * 3,
                 emissivo("estrela", (1.0, 1.0, 0.9), 1.2), seg=8, aneis=4)
    m.objeto()
    m = Malha("cortinas")
    caixa(m, (1.7, 0.012, 0.012), (0, 2.25, -2.08), mat("metal", (0.75, 0.75, 0.78), 0.3, 0.8))
    cortina = mat("cortina", (0.88, 0.38, 0.32))
    for lado in (-1, 1):
        for k in range(6):
            cil(m, 0.035, 0.045, 1.2, (lado * (0.6 + k * 0.055), 1.64, -2.07 + (k % 2) * 0.02), cortina, seg=14)
    fechar(m, 0)
    m = Malha("quadro")  # um desenho da Ruthe na parede: sol e casinha
    caixa(m, (0.5, 0.4, 0.03), (-1.4, 1.7, -2.15), mat("moldura", (0.45, 0.3, 0.2)))
    caixa(m, (0.44, 0.34, 0.01), (-1.4, 1.7, -2.13), mat("papel", (0.98, 0.97, 0.92)))
    m.cilindro(G(-1.28, 1.79, -2.123), 0.05, 0.05, 0.005, mat("sol", (1.0, 0.75, 0.15)),
               rot=Matrix.Rotation(math.pi / 2, 4, "X"), seg=24)
    caixa(m, (0.12, 0.1, 0.005), (-1.48, 1.62, -2.123), mat("vermelho", VERMELHO))
    fechar(m, 0.003)
    m = Malha("tapete")
    cil(m, 0.75, 0.75, 0.012, (0.3, 0.006, -0.55), mat("tapete1", (0.95, 0.82, 0.4)), seg=64)
    cil(m, 0.6, 0.6, 0.014, (0.3, 0.007, -0.55), mat("tapete2", (0.95, 0.65, 0.35)), seg=64)
    m.esfera(G(1.05, 0.11, 0.25), (0.11,) * 3, mat("vermelho", VERMELHO), seg=32, aneis=16)  # bola
    fechar(m, 0)


def estante():
    ox, oz = -2.36, -0.75
    mad = mat("estante", (0.92, 0.88, 0.8))
    prof, larg = 0.34, 0.9
    alturas = [0.06, 0.48, 0.9, 1.32, 1.785]
    m = Malha("estante")
    for lado in (-1, 1):
        caixa(m, (prof, 1.8, 0.03), (ox, 0.9, oz + lado * larg / 2), mad)
    caixa(m, (0.015, 1.8, larg), (ox - prof / 2, 0.9, oz), mat("estante_fundo", (0.81, 0.77, 0.7)))
    for y in alturas:
        caixa(m, (prof, 0.03, larg), (ox, y, oz), mad)
    caixa(m, (0.02, 0.06, larg), (ox + prof / 2, 0.03, oz), mat("estante_rodape", (0.74, 0.7, 0.64)))
    fechar(m)
    cores = [VERMELHO, AZUL, (0.95, 0.75, 0.2), (0.3, 0.7, 0.4), (0.6, 0.35, 0.7), (0.9, 0.5, 0.2)]
    capas = [mat(f"livro{i}", c) for i, c in enumerate(cores)]
    etiquetas = [mat(f"etiqueta{i}", tuple(x + (1 - x) * 0.5 for x in c)) for i, c in enumerate(cores)]
    rng = random.Random(11)
    m = Malha("livros")
    for s in range(3):
        base = alturas[s] + 0.015
        z = -larg / 2 + 0.03
        limite = larg / 2 - (0.2 if s == 1 else 0.04)
        while z < limite:
            w, h, p = rng.uniform(0.025, 0.05), rng.uniform(0.22, 0.34), rng.uniform(0.2, 0.26)
            k = rng.randrange(len(cores))
            lx = prof / 2 - p / 2 - 0.02
            caixa(m, (p, h, w), (ox + lx, base + h / 2, oz + z + w / 2), capas[k])
            caixa(m, (0.004, h * 0.12, w * 0.8), (ox + lx + p / 2, base + h * 0.7, oz + z + w / 2), etiquetas[k])
            z += w + 0.004
        if s == 1:  # um deitado no espaço que sobrou
            caixa(m, (0.22, 0.04, 0.16), (ox, base + 0.02, oz + larg / 2 - 0.1), mat("livro_deitado", (0.3, 0.5, 0.85)))
    fechar(m, 0.003)
    m = Malha("enfeites")
    escuro = mat("base_escura", (0.3, 0.25, 0.2))
    m.esfera(G(ox + 0.02, 1.32 + 0.14, oz + 0.3), (0.08,) * 3, mat("globo", (0.3, 0.55, 0.9)), seg=32, aneis=16)
    cil(m, 0.04, 0.05, 0.04, (ox + 0.02, 1.32 + 0.035, oz + 0.3), escuro)
    cil(m, 0.04, 0.03, 0.12, (ox + 0.02, 1.8 + 0.06, oz - 0.25), mat("trofeu", (0.95, 0.8, 0.2), 0.35, 0.6))
    cil(m, 0.05, 0.05, 0.02, (ox + 0.02, 1.8 + 0.01, oz - 0.25), escuro)
    fechar(m, 0)


def anexar(arquivo, filtro):
    """Objetos de outro .blend da pasta arte (sem os scripts dele: o Blender roda com --factory-startup)."""
    with bpy.data.libraries.load(os.path.join(AQUI, arquivo), link=False) as (de, para):
        para.objects = [n for n in de.objects if filtro(n)]
    obs = {o.name: o for o in para.objects if o is not None}
    for o in obs.values():
        bpy.context.scene.collection.objects.link(o)
    return obs


CADEIRA_Y = 1.28  # a cadeira encostada na mesa


def moveis():
    """Cama, criado-mudo, mesa e cadeira (CC0 do Blend Swap: arte/importar_moveis.py, arte/LICENCAS_MODELOS.txt)."""
    obs = anexar("moveis.blend", lambda n: n.startswith("m_"))
    mesa_, cad, cama_, criado = obs["m_mesa"], obs["m_cadeira"], obs["m_cama"], obs["m_criado"]
    dx, dy, dz = mesa_["dims"]
    mesa_.location, mesa_.scale = (0, 1.8, 0), (1.6 / dx, 0.7 / dy, MESA / dz)  # o tampo do caderno
    cad.location, cad.rotation_euler, cad.scale = (0, CADEIRA_Y, 0), (0, 0, math.pi), (1.2,) * 3  # de frente pra mesa, alta pra ela alcançar
    cama_.location, cama_.rotation_euler, cama_.scale = (1.8, 1.05, 0), (0, 0, -math.pi / 2), (0.78,) * 3  # cabeceira na parede
    criado.location, criado.rotation_euler = (2.62, 1.92, 0), (0, 0, math.pi)
    QUARTO.extend(obs.values())


def abajur():
    """Abajur articulado; a luz fica dentro da cúpula, apontada pro meio da mesa."""
    o = G(-0.55, MESA, -1.98)
    verde, metal = mat("abajur", (0.2, 0.55, 0.42), 0.4), mat("metal", (0.75, 0.75, 0.78), 0.3, 0.8)
    j1, j2 = o + Vector((0.0, -0.09, 0.3)), o + Vector((0.1, -0.2, 0.42))
    eixo = (o + Vector((0.3, -0.38, 0.0)) - j2).normalized()
    m = Malha("abajur")
    m.cilindro(o + Vector((0, 0, 0.0125)), 0.09, 0.08, 0.025, verde, seg=40)
    m.capsula(o + Vector((0, 0, 0.02)), j1, 0.01, 0.01, metal)
    m.esfera(j1, (0.018,) * 3, verde)
    m.capsula(j1, j2, 0.01, 0.01, metal)
    m.esfera(j2, (0.017,) * 3, verde)
    rot = Vector((0, 0, 1)).rotation_difference(eixo).to_matrix().to_4x4()
    m.torno([(0.0, -0.012), (0.026, -0.012), (0.036, 0.02), (0.1, 0.13), (0.104, 0.14), (0.098, 0.14)], verde,
            Matrix.Translation(j2) @ rot, lados=40)
    fechar(m, 0)
    centro = j2 + eixo * 0.1
    lamp = Malha("lampada")
    lamp.esfera(centro, (0.028,) * 3, emissivo("lampada", (1.0, 0.92, 0.7), 2.0), seg=20, aneis=10)
    ob = lamp.objeto()
    ob.visible_shadow = False
    luz(  # luz quente do abajur
        "luz_abajur", centro + eixo * 0.02, 9.0, (1.0, 0.86, 0.62))


def luz(nome, pos, watts, cor=(1, 1, 1), raio=0.01):
    d = bpy.data.lights.new(nome, "POINT")
    d.energy, d.color, d.shadow_soft_size = watts, cor, raio
    d.use_shadow = True
    ob = bpy.data.objects.new(nome, d)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    return ob


def objetos_da_mesa():
    # copo de lápis de cor (apontados de verdade)
    o = G(-0.25, MESA, -2.0)
    m = Malha("copo")
    m.cilindro(o + Vector((0, 0, 0.05)), 0.036, 0.04, 0.1, mat("copo", (0.95, 0.5, 0.25)), seg=32)
    madeira = mat("madeira_lapis", (0.95, 0.8, 0.58))
    for i, c in enumerate([VERMELHO, AZUL, (0.2, 0.7, 0.3), (0.95, 0.8, 0.1), (0.6, 0.3, 0.7)]):
        rot = Matrix.Rotation(math.sin(i * 2.1) * 0.15, 4, "X") @ Matrix.Rotation(-math.cos(i * 1.7) * 0.15, 4, "Y")
        base = Matrix.Translation(o + Vector((math.cos(i * 1.3) * 0.018, -math.sin(i * 1.3) * 0.018, 0.04))) @ rot
        cor = mat(f"lapis_cor{i}", c)
        m.cilindro(base @ Vector((0, 0, 0.075)), 0.0055, 0.0055, 0.15, cor, rot=rot, seg=6)
        m.cilindro(base @ Vector((0, 0, 0.159)), 0.0055, 0.0015, 0.018, madeira, rot=rot, seg=12)
        m.cilindro(base @ Vector((0, 0, 0.1705)), 0.0015, 0.0002, 0.005, cor, rot=rot, seg=8)
    fechar(m, 0)
    m = Malha("coisas_da_mesa")  # livros, caneca, régua e bloquinho
    for i, c in enumerate(((0.3, 0.45, 0.8), (0.9, 0.4, 0.35), (0.95, 0.8, 0.35))):
        caixa(m, (0.22, 0.035, 0.16), (0.6, MESA + 0.018 + i * 0.036, -2.0 + i * 0.006), mat(f"livro_mesa{i}", c))
    branco = mat("caneca", (0.95, 0.95, 0.95))
    cm = G(-0.32, MESA, -1.66)
    m.cilindro(cm + Vector((0, 0, 0.0425)), 0.032, 0.035, 0.085, branco, seg=32)
    m.toro(cm + Vector((0.04, 0, 0.045)), 0.0225, 0.0045, branco, rot=Matrix.Rotation(math.pi / 2, 4, "X"))
    caixa(m, (0.3, 0.003, 0.03), (0.45, MESA + 0.0015, -1.95), mat("regua", (0.85, 0.85, 0.3)))
    caixa(m, (0.07, 0.008, 0.07), (0.75, MESA + 0.004, -1.72), mat("bloquinho", (1.0, 0.9, 0.3)))
    fechar(m, 0.002)
    # caderno aberto: capa, duas páginas pautadas e a espiral
    m = Malha("caderno_capa")
    caixa(m, (0.48, 0.004, 0.33), (0.12, MESA + 0.002, -1.72), mat("capa", (0.2, 0.3, 0.6)))
    fechar(m, 0.0015)
    pagina = mat_pagina()
    for lado in (-1, 1):
        m = Malha("pagina_E" if lado < 0 else "pagina_D")
        m.caixa((0, 0, 0), (0.23, 0.31, 0.004), pagina)
        ob = fechar(m, 0.001, loc=G(0.12 + lado * 0.12, MESA + 0.006, -1.72))
        ob.scale.x = lado  # a margem fica sempre do lado da espiral
    m = Malha("espiral")
    for i in range(12):
        m.toro(G(0.12, MESA + 0.009, -1.86 + i * 0.025), 0.007, 0.0012, mat("metal", (0.75, 0.75, 0.78), 0.3, 0.8),
               rot=Matrix.Rotation(math.pi / 2, 4, "X"), seg=16, lados=6)
    fechar(m, 0)


def linha(nome, pontos, largura, material_, pai, fechada=False):
    """Traço de tinta/grafite em cima da página (curva achatada, sem luz)."""
    cu = bpy.data.curves.new(nome, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = largura / 2
    cu.bevel_resolution = 1
    sp = cu.splines.new("POLY")
    sp.points.add(len(pontos) - 1)
    for p, (x, y) in zip(sp.points, pontos):
        p.co = (x, y, 0.0, 1.0)
    sp.use_cyclic_u = fechada
    cu.materials.append(material_)
    ob = bpy.data.objects.new(nome, cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = pai
    ob.scale.z = 0.3
    return ob


def pontos_rabisco():
    pts = []
    for i in range(PASSOS + 1):
        a = math.tau * 1.8 * i / PASSOS
        r = 0.006 + 0.028 * i / PASSOS
        pts.append((-0.03 + math.cos(a) * r, 0.02 + math.sin(a) * r * 0.8))
    return pts


RABISCO = pontos_rabisco()


RISCO = [(-0.1, -0.115), (-0.07, -0.07), (-0.05, -0.095), (-0.01, -0.045)]  # a caneta sem querer: atravessa a casinha
ALTURA_BORRACHA = 0.014  # do meio da borracha (em pé na mão) até a folha


def desenhos():
    """O desenho da Ruthe (sol e casinha), o risco de caneta, a mancha e o rabisco do Apontador."""
    folha = vazio("folha", None, (PAGINA.x, PAGINA.y, TOPO + 0.0004))
    tinta = emissivo("tinta_linha", TINTA)
    sol = [(0.05 + math.cos(a) * 0.018, 0.09 + math.sin(a) * 0.018) for a in (math.tau * i / 16 for i in range(16))]
    linha("desenho_sol", sol, 0.0022, tinta, folha, fechada=True)
    for i in range(8):
        a = math.tau * i / 8
        linha(f"desenho_raio{i}", [(0.05 + math.cos(a) * 0.025, 0.09 + math.sin(a) * 0.025),
                                   (0.05 + math.cos(a) * 0.035, 0.09 + math.sin(a) * 0.035)], 0.0022, tinta, folha)
    linha("desenho_casa", [(-0.07, -0.1), (-0.07, -0.06), (-0.045, -0.035), (-0.02, -0.06), (-0.02, -0.1)],
          0.0022, tinta, folha, fechada=True)
    # o risco de caneta (atravessa a casinha) e a mancha que a borracha faz em cima dele
    risco = linha("risco_errado", RISCO, 0.0024, tinta, folha)
    risco.data.bevel_factor_mapping_start = risco.data.bevel_factor_mapping_end = "SEGMENTS"
    GR.canal(risco.data, "bevel_factor_start")
    GR.canal(risco.data, "bevel_factor_end")
    m = Malha("mancha_linha")
    m.cilindro((0, 0, 0), 0.034, 0.03, 0.0005, mat("mancha", (0.3, 0.45, 0.95), alfa=0.55), seg=11)
    mancha = m.objeto(folha, (-0.055, -0.08, -0.0002))
    GR.objeto(mancha, esc=True)
    ver(mancha)
    rab = linha("rabisco", RABISCO, 0.0025, emissivo("grafite_linha", GRAFITE), folha)
    rab.data.bevel_factor_mapping_end = "SEGMENTS"
    rab.data.bevel_factor_end = 0.0
    GR.canal(rab.data, "bevel_factor_end")
    return folha, rab, risco, mancha


# ---------------------------------------------------------------- PIC

BRINQUEDOS = []  # malhas dos brinquedos (toon de personagem)


def pic(nome):
    """Caneta PIC (esferográfica): ponta na origem, cresce em +Z."""
    raiz = vazio(nome)
    m = Malha(nome + "_corpo")
    m.esfera((0, 0, 0), (0.014,) * 3, mat("prata", (0.7, 0.7, 0.72), 0.2, 0.8), seg=12, aneis=6)
    m.cilindro((0, 0, 0.04), 0.012, 0.032, 0.08, mat("bico", (0.82, 0.82, 0.86), 0.25, 0.8), seg=16)
    m.cilindro((0, 0, 0.19), 0.034, 0.1, 0.22, mat("branco_pic", (0.97, 0.97, 0.97)), seg=6)
    tinta = mat("tinta", TINTA, 0.35)
    m.cilindro((0, 0, 1.045), 0.035, 0.035, 1.45, tinta, seg=12)  # carga
    m.cilindro((0, 0, 2.06), 0.085, 0.08, 0.16, tinta, seg=24)  # tampa
    BRINQUEDOS.append(m.objeto(raiz))
    v = Malha(nome + "_vidro")
    v.cilindro((0, 0, 1.15), 0.1, 0.1, 1.7, mat("vidro_pic", (0.8, 0.9, 1.0), 0.08, 0.0, 0.45), seg=6, suave=False)
    BRINQUEDOS.append(v.objeto(raiz))
    # marca: pílula laranja com PIC preto, grosso e inclinado (a mesma do HUD do jogo)
    sl = Malha(nome + "_selo")
    sl.caixa((0, 0, 0), (0.12, 0.03, 0.42), mat("laranja_pic", (1.0, 0.58, 0.05)))
    selo = sl.objeto(raiz, (0, -0.098, 1.3))
    BRINQUEDOS.append(selo)
    cu = bpy.data.curves.new(nome + "_marca", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y = "PIC", 0.13, "CENTER", "CENTER"
    cu.shear, cu.offset = 0.25, 0.006
    cu.materials.append(emissivo("preto_marca", (0.02, 0.02, 0.03)))
    tx = bpy.data.objects.new(nome + "_marca", cu)
    bpy.context.scene.collection.objects.link(tx)
    tx.parent = raiz
    tx.location = (0, -0.115, 1.3)
    tx.rotation_euler = (math.pi / 2, -math.pi / 2, 0)
    return raiz


# ---------------------------------------------------------------- personagens (de personagens.blend)

# de lado, como no jogo (scripts/personagens.gd): frente = +X, braços e pernas nas laterais (±Y),
# rosto levado da face da câmera (-Y) pra frente; o Apontador vira o bloco (furo de apontar atrás)
PERS = {"borracha": {"pre": "b_", "corpo": 0.32, "ombro": (0.255, 0.66), "punho": 0.33, "quadril": (0.12, 0.34),
                     "caixa": (0.31, 0.23), "girar": False},
        "apontador": {"pre": "a_", "corpo": 0.2, "ombro": (0.305, 0.42), "punho": 0.31, "quadril": (0.15, 0.22),
                      "caixa": (0.37, 0.28), "girar": True}}
LAPIS_GIRO, LAPIS_PEGA = -0.45, 0.2  # lápis em pé na mão (scripts/personagens.gd)
TORNOZELO = 0.12


def carregar_pecas():
    with bpy.data.libraries.load(os.path.join(AQUI, "personagens.blend"), link=False) as (de, para):
        para.objects = [n for n in de.objects if not n.endswith("_previa")]
    return {o.name: o for o in para.objects if o is not None}


def copiar(ob, pai, mapa, loc=None, rot=(0, 0, 0)):
    """Cópia da peça e dos filhos (malhas compartilhadas). Com loc, zera o transform no pai."""
    c = ob.copy()
    bpy.context.scene.collection.objects.link(c)
    c.parent = pai
    if loc is not None:
        c.matrix_parent_inverse = Matrix()
        c.location, c.rotation_euler, c.scale = loc, rot, (1, 1, 1)
    mapa[ob.name] = c
    for f in ob.children:
        copiar(f, c, mapa)
    if c.type == "MESH":
        BRINQUEDOS.append(c)
    return c


# expressões: sobrancelha (ângulo, altura), abertura do olho, bocas por preferência (scripts/rosto.gd)
EXPRESSOES = {
    "normal": [0.24, -0.006, 0.9, ["sorriso", "dentes"]],
    "malvado": [0.5, -0.022, 0.85, ["dentes", "sorriso"]],
    "bravo": [0.46, -0.026, 0.78, ["brava"]],
    "esforco": [0.4, -0.02, 0.5, ["brava"]],
    "feliz": [-0.08, 0.018, 1.0, ["aberta", "risada"]],
    "risada": [0.08, 0.0, 0.4, ["risada", "aberta"]],
    "susto": [-0.26, 0.035, 1.15, ["o"]],
    "concentrado": [0.32, -0.016, 0.75, ["reta", "brava"]],
    "grito": [0.44, -0.024, 1.0, ["aberta", "risada"]],
}
BOCA_FALA = ("aberta", "o", "risada")  # falando, a boca abre e fecha


class Rosto:
    """O mesmo rosto do jogo (scripts/rosto.gd), mas calculado direto pro tempo t."""

    def __init__(self, mapa, corpo_orig, pre, eventos, olhares, semente, falas=()):
        self.olhos = [mapa[f"{pre}olho_{l}"] for l in "ED"]
        self.pupilas = [mapa[f"{pre}pupila_{l}"] for l in "ED"]
        self.sobr = [mapa[f"{pre}sobrancelha_{l}"] for l in "ED"]
        self.sobr_z = [s.location.z for s in self.sobr]
        self.olhos_x = [mapa[f"{pre}olhoX_{l}"] for l in "ED"]  # olho de desmaio: não aparece na abertura
        self.bocas = {f.name[len(pre) + 5:]: mapa[f.name] for f in corpo_orig.children if f.name.startswith(pre + "boca_")}
        self.eventos, self.olhares, self.falas = eventos, olhares, falas
        rng = random.Random(semente)
        self.piscadas, t = [], 1.5
        while t < T["fim"]:
            self.piscadas.append(t)
            t += rng.uniform(1.8, 4.5)
        for o in self.olhos + self.sobr:
            GR.objeto(o, esc=o in self.olhos, rot=o in self.sobr, loc=o in self.sobr)
        for p in self.pupilas:
            GR.objeto(p, loc=True)

    def pose(self, t):
        atual = [e for e in self.eventos if e[0] <= t][-1][1]
        ang, alt, abre = (seguir([(te, EXPRESSOES[n][i]) for te, n in self.eventos], t, 14.0) for i in range(3))
        olhar = [seguir([(te, o[i]) for te, o in self.olhares], t, 14.0) for i in range(2)]
        piscada = 1.0
        for b in self.piscadas:
            if 0.0 <= t - b < 0.14:
                piscada = abs(t - b - 0.07) / 0.07
        for o in self.olhos_x:
            esconder(o)
        boca = next(b for b in EXPRESSOES[atual][3] if b in self.bocas)
        if any(a <= t < b for a, b in self.falas) and int(t * 8.5) % 2 == 0:
            boca = next(b for b in BOCA_FALA if b in self.bocas and b != boca)
        for nome, ob in self.bocas.items():
            if nome != boca:
                esconder(ob)
        for i, lado in enumerate((-1.0, 1.0)):
            self.olhos[i].scale = (1, 1, max(0.06, abre * piscada))
            self.pupilas[i].location = (olhar[0] * 0.026, 0.0, olhar[1] * 0.022)
            self.sobr[i].rotation_quaternion = Euler((0, -ang * lado, 0)).to_quaternion()
            self.sobr[i].location.z = self.sobr_z[i] + alt


class Brinquedo:
    """Borracha ou Apontador vivo, montado como no jogo (scripts/personagens.gd)."""

    def __init__(self, tipo, pecas, expressoes, olhares, semente, falas=()):
        p = PERS[tipo]
        self.raiz = vazio(tipo + "_vivo")
        mapa = {}
        corpo_orig = pecas[tipo + "_corpo"]
        self.girar = p["girar"]
        pai = self.raiz
        if self.girar:  # bloco virado: o furo de apontar fica atrás
            pai = vazio(tipo + "_giro", self.raiz, (0, 0, p["corpo"]))
            pai.rotation_euler.z = math.pi
        self.corpo = copiar(corpo_orig, pai, mapa, loc=(0, 0, 0 if self.girar else p["corpo"]))
        # o rosto (que no modelo olha pra câmera, -Y) vai pra frente
        sg = -1.0 if self.girar else 1.0
        piv = vazio(tipo + "_rosto", self.corpo, (sg * (p["caixa"][0] - p["caixa"][1]), 0, 0))
        piv.rotation_euler.z = sg * math.pi / 2
        for o in list(self.corpo.children):
            if o is not piv and o.name.startswith(p["pre"]):
                o.parent = piv
        self.bracos, self.pernas = [], []
        for s in (-1, 1):  # [0] do lado de lá, [1] do lado da câmera (-Y)
            b = vazio(f"{tipo}_ombro{'E' if s < 0 else 'D'}", self.raiz, (0, -s * p["ombro"][0], p["ombro"][1]))
            copiar(pecas[tipo + "_braco"], b, mapa, loc=(0, 0, 0))
            copiar(pecas[tipo + "_luva"], b, mapa, loc=(0, 0, -p["punho"]))
            self.bracos.append(b)
        for s in (-1, 1):
            q = vazio(f"{tipo}_quadril{'E' if s < 0 else 'D'}", self.raiz, (0, -s * p["quadril"][0], p["quadril"][1]))
            copiar(pecas[tipo + "_perna"], q, mapa, loc=(0, 0, 0))
            copiar(pecas[tipo + "_tenis"], q, mapa, loc=(0, 0, TORNOZELO - p["quadril"][1]))
            self.pernas.append(q)
        self.rosto = Rosto(mapa, corpo_orig, p["pre"], expressoes, olhares, semente, falas)
        arma = "lapis_borracha" if tipo == "borracha" else "lapis_grafite"
        # como espada: sai do punho na direção do braço (com o braço erguido, aponta pra cima; antes ficava
        # em pé na mão e, com o braço levantado, atravessava o corpo e o rosto)
        punho = 0.36 if tipo == "borracha" else 0.34
        self.arma = copiar(pecas[arma], self.bracos[1], {}, loc=(0, -0.03, -punho + 0.04), rot=(0, math.pi, 0))
        GR.objeto(self.raiz, loc=True, rot=True, esc=True)
        GR.objeto(self.corpo, rot=True, esc=True)
        for o in self.bracos + self.pernas:
            GR.objeto(o, rot=True)
        ver(self.raiz)

    def membros(self, t, bracos, pernas, inclina, estica):
        for b, a in zip(self.bracos, bracos):
            b.rotation_quaternion = Euler((0, -a, 0)).to_quaternion()
        for q, a in zip(self.pernas, pernas):
            q.rotation_quaternion = Euler((0, -a, 0)).to_quaternion()
        self.corpo.rotation_quaternion = Euler((0, inclina if self.girar else -inclina, 0)).to_quaternion()
        respira = math.sin(t * 3.4 + len(self.raiz.name)) * (1.0 - estica)
        self.corpo.scale = (1 - 0.012 * respira - 0.08 * estica, 1 - 0.012 * respira - 0.08 * estica,
                            1 + 0.024 * respira + 0.18 * estica)


def objeto_parado(pecas, nome, pre, loc, rot, escala, altura):
    """A borracha/apontador antes de ganhar vida: só o corpo, sem rosto."""
    raiz = vazio(nome + "_objeto", None, loc)
    raiz.rotation_euler, raiz.scale = rot, (escala,) * 3
    mapa = {}
    corpo = copiar(pecas[nome + "_corpo"], raiz, mapa, loc=(0, 0, altura))
    for o in corpo.children_recursive:
        if o.name.startswith(pre):
            o.hide_render = True
            BRINQUEDOS.remove(o) if o in BRINQUEDOS else None
            bpy.data.objects.remove(o)
    GR.objeto(raiz, esc=True)
    ver(raiz)
    return raiz


# ---------------------------------------------------------------- Ruthe (arte/ruthe.blend, de arte/preparar_ruthe.py)

RUTHE_OBJS = []
RUTHE_ESC = 1.25  # o modelo tem 1,32 m (braço curto de desenho); um pouco maior, ela alcança a mesa
SENTA = 0.03      # quanto o Master_Torso desce (unidades do rig; medido: o quadril fica no assento)
RUTHE = Vector((0.0, CADEIRA_Y + 0.02, 0.0))  # o rig fica no chão, embaixo do assento
# mão: eixos do osso (Y pros dedos, Z pras costas da mão, X = Y×Z; na direita o polegar fica em -X), em metros
PEGA_D = Vector((-0.018, 0.085, -0.022))                 # onde a mão direita prende o que segura
EIXO_CANETA = Vector((0.05, 0.75, -0.66)).normalized()  # da pega pra ponta, como quem escreve
NA_PINCA = Vector((0.0, 0.016, -0.02))  # a borracha fica na ponta dos dedos (aparece, não some no punho)
PONTA = 0.032                                            # da pega até a ponta do lápis/caneta
METADE_LAPIS = 0.043                                     # do meio do lápis até a ponta


def giro_mao(dedos, palma):
    """Giro (mundo) do osso da mão: Y pros dedos, Z pras costas da mão."""
    y, n = Vector(dedos).normalized(), Vector(palma)
    z = -(n - y * n.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed().to_quaternion()


ESCREVE = giro_mao((-0.35, 0.8, -0.45), (-0.65, 0.15, -0.75))
PEGA = giro_mao((-0.1, 0.75, -0.65), (-0.05, 0.45, -0.9))
APAGA = giro_mao((-0.25, 0.9, -0.3), (0.0, 0.25, -1.0))
SOLTA = giro_mao((-0.3, 0.9, -0.15), (0.05, 0.1, -1.0))
CADERNO = giro_mao((0.4, 0.9, -0.08), (0.0, 0.05, -1.0))
DORME_D = giro_mao((-1.0, 0.2, -0.02), (0.0, 0.0, -1.0))
DORME_E = giro_mao((1.0, 0.15, -0.02), (0.0, 0.0, -1.0))
CIMA_D = giro_mao((0.75, 0.0, 0.65), (0.0, 1.0, 0.1))  # espreguiçando em V: dedos pra fora e pra cima
CIMA_E = giro_mao((-0.75, 0.0, 0.65), (0.0, 1.0, 0.1))
# dobra dos dedos (indicador, médio, anelar, mindinho, polegar): 0 esticado, 1 fechado
DEDOS_CANETA = (0.45, 0.65, 0.85, 0.9, 0.5)
DEDOS_PINCA = (0.5, 0.55, 0.7, 0.75, 0.55)
DEDOS_SOLTOS = (0.2, 0.25, 0.3, 0.35, 0.15)
DEDOS_ABERTOS = (0.05, 0.05, 0.08, 0.1, 0.0)
DEDOS = ("Index", "Middle", "Ring", "Pinky", "Thumb")
ABRE_OLHO = 0.03  # pálpebra de cima aberta (EyelidSwichtTop.y)


def mundo_para_rig(rig, pos, giro=None, osso=None):
    """Matriz do osso (espaço do rig) com a posição/giro dados no mundo."""
    a = rig.matrix_world.inverted()
    m = (a.to_3x3().normalized() @ giro.to_matrix()).to_4x4() if giro else osso.bone.matrix_local.copy()
    m.translation = a @ pos
    return m


class Ruthe:
    def __init__(self):
        obs = anexar("ruthe.blend", lambda n: n.startswith("Ruthe_"))
        self.rig = self.raiz = rig = obs["Ruthe_Rig"]
        if rig.animation_data:
            rig.animation_data.action = None  # o teste de rosto do arquivo original não entra
        rig.location, rig.rotation_euler, rig.scale = RUTHE, (0, 0, math.pi), (RUTHE_ESC,) * 3  # de frente pra mesa
        RUTHE_OBJS.extend(o for o in obs.values() if o.type == "MESH")
        # olhos: a casca de fora (córnea, "Retine") no original é vidro; opaca, deixava o olho todo preto.
        # Alfa < 1 faz o toon() manter transparente. A íris clareia um pouco: no quarto escuro parecia preta.
        for m in bpy.data.materials:
            b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
            if b and m.name.startswith("ru_Retine"):
                b.inputs["Alpha"].default_value = 0.0
            elif b and m.name.startswith("ru_Iris"):
                b.inputs["Base Color"].default_value = (0.34, 0.16, 0.05, 1)
        pb = rig.pose.bones
        for lado in "LR":
            pb[f"HandMark_IK/FK.{lado}"]["*IK/FK"] = 1  # braços por IK (o arquivo vem em FK)
        nomes = ["Master_Torso", "SpineBase", "Chest", "Neck", "Head", "EyesContMaster", "JawIk"]
        nomes += [f"{o}.{lado}" for lado in "LR" for o in ("HandIK", "ElbowTargetIK", "LegIK", "EyelidSwichtTop",
                                                         "EyelidSwichtDown")]
        nomes += [f"F_{d}_{k}.{lado}" for lado in "LR" for d in DEDOS for k in (1, 2, 3)]
        for n in nomes:
            b = pb[n]
            b.rotation_mode = "QUATERNION"
            GR.canal(rig, f'pose.bones["{n}"].location', 3)
            GR.canal(rig, f'pose.bones["{n}"].rotation_quaternion', 4)
            GR.quats.append([b, None])
        bpy.context.view_layer.update()
        self.pega_d, self.giro_d = Vector(), Quaternion()
        ver(rig)

    def mao(self, lado, pulso, giro, cotovelo, dedos):
        pb = self.rig.pose.bones
        pb[f"HandIK.{lado}"].matrix = mundo_para_rig(self.rig, pulso, giro)
        pb[f"ElbowTargetIK.{lado}"].matrix = mundo_para_rig(self.rig, cotovelo, osso=pb[f"ElbowTargetIK.{lado}"])
        for d, c in zip(DEDOS, dedos):
            for k, a in ((3, 1.2), (2, 1.4), (1, 0.9)):  # da base pra ponta
                pb[f"F_{d}_{k}.{lado}"].rotation_quaternion = Quaternion((1, 0, 0), -a * c * (0.6 if d == "Thumb" else 1.0))

    def pose(self, t):
        pb = self.rig.pose.bones
        d = suave(fase(t, T["cochilo"], 4.0))  # cai no sono devagar
        # bocejo (boca bem aberta, cabeça pra trás, olhos fechados) e, junto, espreguiça com os braços pra cima
        bo = suave(fase(t, T["boceja"], 0.8)) * (1 - suave(fase(t, T["boceja"] + 2.4, 0.9)))
        es = suave(fase(t, T["espreguica"], 1.2)) * (1 - suave(fase(t, T["espreguica"] + 1.8, 1.0)))
        # antes do bocejo endireita, levanta a cabeça e tira os olhos da folha (dá pra ver os olhos abertos)
        levanta = suave(fase(t, T["boceja"] - 2.0, 1.0)) * (1 - d)
        respira = math.sin(t * lerp(2.2, 1.2, d))
        pega, giro, dedos = mao_direita(t)
        self.pega_d, self.giro_d = pega, giro
        alcance = min(max((pega.x - 0.25) / 0.25, 0.0), 1.0) * (1 - d)  # as coisas do lado direito ficam mais longe
        pb["Master_Torso"].location = (-0.04 * alcance, -SENTA, 0)  # escorrega um pouco pro lado pra alcançar
        inclina = lerp(0.5 + 0.15 * alcance, 0.9, d) + respira * 0.012 - max(0.42 * es, 0.32 * levanta)  # endireita
        pb["SpineBase"].rotation_quaternion = Quaternion((1, 0, 0), inclina * 0.7)
        pb["Chest"].rotation_quaternion = Quaternion((1, 0, 0), inclina * 0.5) @ Quaternion((0, 1, 0), -0.3 * alcance)
        # "ops!": olha pra caneta e balança a cabeça; desistindo, um suspiro de lado
        nao = math.sin(math.pi * fase(t, T["ops"], 0.7)) * math.sin((t - T["ops"]) * 20) * 0.2
        suspiro = math.sin(math.pi * fase(t, T["desiste"], 1.0)) * 0.15
        pb["Neck"].rotation_quaternion = Quaternion((1, 0, 0), lerp(0.15, 0.1, d) - 0.2 * bo)
        pb["Head"].rotation_quaternion = (Quaternion((0, 1, 0), nao - 0.2 * alcance - 0.9 * d)
                                          @ Quaternion((1, 0, 0), lerp(0.35 - suspiro, 0.2, d) - 0.5 * bo - 0.45 * levanta
                                                       + respira * 0.01 * (1 - d))
                                          @ Quaternion((0, 0, 1), -0.35 * d + suspiro * 0.5))
        pb["EyesContMaster"].location = (0, -0.09 * (1 - d) * (1 - es) * (1 - levanta), 0)  # olha pra folha
        fala = boca_ruthe(t)
        pb["JawIk"].location = (0, -0.065 * bo - 0.022 * fala, -0.015 * bo)
        fechado = (t % 3.7) < 0.13 or d > 0.65 or bo > 0.45
        for lado in "LR":
            # neste rig a pálpebra em 0 fica fechada; aberta é pra cima (até 0,043)
            pb[f"EyelidSwichtTop.{lado}"].location = (0, -0.008 if fechado else ABRE_OLHO, 0)
            pb[f"EyelidSwichtDown.{lado}"].location = (0, -0.01 if fechado else 0.0, 0)
            # sentada: os pés ficam pendurados pra frente
            pe = Vector((0.1 if lado == "R" else -0.1, RUTHE.y + 0.4, 0.3))
            pb[f"LegIK.{lado}"].matrix = mundo_para_rig(self.rig, pe, osso=pb[f"LegIK.{lado}"])
        # mão direita: o que a história manda; a esquerda segura o caderno. Dormindo, as duas cruzadas na mesa.
        # Espreguiçando, abre os braços em V (o braço é curto: em cima da cabeça parecia mão na cabeça).
        # A câmera fica de frente nessa hora (caminho_camera), pra ver o V e o bocejo.
        arco = math.sin(math.pi * es) * 0.13  # sobe/desce abrindo pro lado: a mão não passa raspando no cabelo
        pulso = pega - giro @ PEGA_D
        pulso = pulso.lerp(Vector((-0.1, 1.6, MESA + 0.035)), d).lerp(Vector((0.36, 1.38, 1.24)), es) + Vector((arco, 0, 0))
        self.mao("R", pulso, giro.slerp(DORME_D, d).slerp(CIMA_D, es),
                 Vector((0.6, 1.0, 0.55)).lerp(Vector((0.6, 1.65, 0.9)), d).lerp(Vector((0.5, 1.2, 0.9)), es),
                 tuple(lerp(lerp(a, b, d), c, es) for a, b, c in zip(dedos, DEDOS_SOLTOS, DEDOS_ABERTOS)))
        caderno = Vector((-0.04, 1.6, MESA + 0.032 + 0.002 * respira * (1 - d)))
        self.mao("L", caderno.lerp(Vector((0.08, 1.6, MESA + 0.035)), d).lerp(Vector((-0.36, 1.38, 1.24)), es) - Vector((arco, 0, 0)),
                 CADERNO.slerp(DORME_E, d).slerp(CIMA_E, es),
                 Vector((-0.55, 1.1, 0.55)).lerp(Vector((-0.6, 1.6, 0.9)), d).lerp(Vector((-0.5, 1.2, 0.9)), es),
                 tuple(lerp(lerp(a, b, d), c, es) for a, b, c in zip(DEDOS_ABERTOS, DEDOS_SOLTOS, DEDOS_ABERTOS)))

    def centro_cabeca(self):
        bpy.context.view_layer.update()
        return self.rig.matrix_world @ self.rig.pose.bones["Head"].matrix @ Vector((0, 0.1, 0))


# ---------------------------------------------------------------- partículas (faíscas, cavacos, poeira do sonho)

def bolinhas(nome, n, raio, material_, semente):
    m = Malha(nome)
    m.esfera((0, 0, 0), (raio,) * 3, material_, seg=10, aneis=5)
    ob0 = m.objeto()
    obs = [ob0] + [ob0.copy() for _ in range(n - 1)]
    for o in obs[1:]:
        bpy.context.scene.collection.objects.link(o)
    rng = random.Random(semente)
    for o in obs:
        o.visible_shadow = False
        GR.objeto(o, loc=True, esc=True)
        ver(o)
    return obs, rng


def direcao(rng, abertura):
    """Direção aleatória num cone em volta de +Z."""
    a = math.radians(abertura) * math.sqrt(rng.random())
    b = rng.uniform(0, math.tau)
    return Vector((math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a)))


class Particulas:
    def __init__(self):
        self.faiscas, rng = bolinhas("faisca", 20, 0.0018, emissivo("faisca", (0.7, 0.85, 1.0), 3.0), 5)
        self.f_dados = [(direcao(rng, 70), rng.uniform(0.04, 0.15), rng.uniform(0, 0.08)) for _ in self.faiscas]
        self.poeira, rng = bolinhas("poeira", 40, 0.0008, emissivo("poeira", (1.0, 0.9, 0.6), 2.5), 9)
        centro = G(0.45, MESA + 0.06, -1.58 - 0.05)
        self.p_dados = [(centro + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.15, 0.15), rng.uniform(-0.05, 0.05))),
                         direcao(rng, 30) * rng.uniform(0.005, 0.02), rng.uniform(0, 3)) for _ in self.poeira]
        m = Malha("cavaco")
        m.caixa((0, 0, 0), (0.004, 0.0015, 0.0015), mat("cavaco", (0.93, 0.75, 0.5)))
        ob0 = m.objeto()
        self.cavacos = [ob0] + [ob0.copy() for _ in range(23)]
        rng = random.Random(7)
        self.c_dados = []
        for o in self.cavacos:
            if o is not ob0:
                bpy.context.scene.collection.objects.link(o)
            GR.objeto(o, loc=True, rot=True)
            ver(o)
            self.c_dados.append((direcao(rng, 80) * rng.uniform(0.2, 0.5), direcao(rng, 180), math.radians(rng.uniform(-720, 720))))
        self.surtos = []

    def pose(self, t, crac_pos):
        for i, o in enumerate(self.faiscas):
            visivel = False
            for t0, p, n in self.surtos:
                d, vel, atraso = self.f_dados[i]
                idade = t - t0 - atraso
                if i < n and 0.0 <= idade < 0.8:
                    visivel = True
                    o.location = p + Vector((0, 0, 0.01)) + d * vel * idade
                    o.scale = (1 - idade / 0.8,) * 3
            if not visivel:
                esconder(o)
        for o, (base, vel, fase0) in zip(self.poeira, self.p_dados):
            if t < T["corte"]:
                esconder(o)
                continue
            idade = (t - T["corte"] + fase0) % 3.0
            o.location = base + vel * idade
            o.scale = (math.sin(math.pi * idade / 3.0),) * 3
        chao = MESA + 0.0008
        for o, (v, eixo, giro) in zip(self.cavacos, self.c_dados):
            if t < T["crac"]:
                esconder(o)
                continue
            # pousa na mesa: z0 + vz*t - 1.25 t² = chão
            pousa = (v.z + math.sqrt(v.z ** 2 + 5.0 * (crac_pos.z - chao))) / 2.5
            idade = min(t - T["crac"], pousa)
            o.location = crac_pos + v * idade + Vector((0, 0, -1.25 * idade * idade))
            o.rotation_quaternion = Quaternion(eixo, giro * idade)


# ---------------------------------------------------------------- câmera e telas por cima (redemoinho e véu)

def criar_camera():
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    cd = cam.data
    cd.sensor_fit = "VERTICAL"
    cd.angle_y = FOV
    cd.clip_start, cd.clip_end = 0.004, 30.0
    cd.dof.use_dof = True
    cd.dof.aperture_fstop = 4.0
    cam["contorno"] = 1.0
    GR.objeto(cam, loc=True, rot=True)
    GR.canal(cam, '["contorno"]')
    GR.canal(cd, "dof.focus_distance")
    telas = {}
    for nome, d, material_ in (("redemoinho", 0.03, mat_redemoinho()), ("veu", 0.025, mat_veu())):
        h = 2 * d * math.tan(FOV / 2) * 1.04
        w = h * LARG / ALT
        me = bpy.data.meshes.new(nome)
        me.from_pydata([(-w / 2, -h / 2, -d), (w / 2, -h / 2, -d), (w / 2, h / 2, -d), (-w / 2, h / 2, -d)], [], [(0, 1, 2, 3)])
        me.materials.append(material_)
        ob = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = cam
        ob.visible_shadow = False
        telas[nome] = material_.node_tree
    for nt, no in ((telas["redemoinho"], "forca"), (telas["redemoinho"], "tempo"), (telas["veu"], "alfa")):
        GR.canal(nt, f'nodes["{no}"].outputs[0].default_value')
    GR.canal(telas["veu"], 'nodes["cor"].outputs[0].default_value', 3)
    return cam, telas


def caminho_camera(ruthe):
    ruthe.pose(T["zoom"])
    c = ruthe.centro_cabeca()
    rosto = c + Vector((0.42, 0.28, -0.04))  # na frente, do lado pra onde o rosto dormindo está virado
    return [
        (0.0, 0.0, G(1.8, 1.4, 0.0), G(0.0, 0.9, -1.45)),
        (0.0, 2.2, G(0.85, 1.1, -1.62), G(0.0, 0.9, -1.32)),
        (T["solta_l"] - 0.6, 1.2, Vector((0.68, 1.2, 1.08)), Vector((0.3, 1.6, MESA + 0.03))),  # a mão, a página e a mesa
        (T["solta_b"] + 0.3, 2.4, G(0.85, 1.1, -1.62), G(0.0, 0.9, -1.32)),
        (T["boceja"] - 2.2, 1.8, Vector((0.3, 1.95, 1.04)), Vector((0.0, 1.4, 1.06))),  # de frente, na altura dos olhos
        (T["espreguica"] - 0.4, 1.2, Vector((0.45, 1.98, 1.3)), Vector((0.0, 1.36, 1.1))),  # sobe: os braços em V
        (T["espreguica"] + 2.4, 3.0, G(0.85, 1.1, -1.62), G(0.0, 0.9, -1.32)),
        (T["zoom"], 1.6, rosto, c),
        (T["sonho"], 1.3, c.lerp(rosto, 0.45), c),
        (T["corte"], 0.0, G(LAPIS_X + 0.05, MESA + 0.05, -BRIGA + 0.22), G(LAPIS_X, MESA + 0.02, -BRIGA)),
        (T["corte"], 2.5, G(LAPIS_X, MESA + 0.04, -BRIGA + 0.2), G(LAPIS_X, MESA + 0.022, -BRIGA)),
        (T["risada"], 1.2, DESLOCA + Vector((0.6, 1.36, MESA + 0.06)), Vector((LAPIS_X - 0.02, BRIGA + 0.01, MESA + 0.025))),
        (T["salto_a"], 0.8, Vector((0.36, 1.46, MESA + 0.09)), Vector((0.3, PAGINA.y - 0.02, TOPO + 0.01))),
        (T["pic"], 1.0, DESLOCA + Vector((0.6, 1.36, MESA + 0.07)), Vector((LAPIS_X, BRIGA + 0.01, MESA + 0.035))),
        (T["salto_b"], 0.6, Vector((0.36, 1.46, MESA + 0.09)), Vector((0.3, PAGINA.y - 0.02, TOPO + 0.01))),
        (T["mergulho_b"], 1.0, Vector((PAGINA.x, PAGINA.y - 0.02, TOPO + 0.3)), Vector((PAGINA.x, PAGINA.y, TOPO))),
        (T["final"], 0.9, Vector((PAGINA.x, PAGINA.y - 0.001, TOPO + 0.02)), Vector((PAGINA.x, PAGINA.y, TOPO))),
    ]


def camera_em(caminho, t):
    def valor(i, tt):
        t0, dur, pos, alvo = caminho[i]
        if i == 0:
            return pos, alvo
        p0, a0 = valor(i - 1, t0)
        k = suave(fase(tt, t0, dur))
        return p0.lerp(pos, k), a0.lerp(alvo, k)
    return valor(max(j for j, c in enumerate(caminho) if c[0] <= t), t)


# ---------------------------------------------------------------- a cena toda

class Abertura:
    def __init__(self):
        limpar_cena()
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_EEVEE"
        quarto()
        estante()
        moveis()
        abajur()
        objetos_da_mesa()
        luz("luz_rosto", Vector((0.37, 1.7, 1.13)), 8.0, (1.0, 0.88, 0.75), 0.05)  # luz da folha no rosto da Ruthe
        # sol do sonho: só acende depois do corte (deixa o mundo dos brinquedos claro)
        self.luz_sonho = bpy.data.objects.new("sol_sonho", bpy.data.lights.new("sol_sonho", "SUN"))
        bpy.context.scene.collection.objects.link(self.luz_sonho)
        self.luz_sonho.data.color, self.luz_sonho.data.angle = (1.0, 0.95, 0.9), 0.05
        self.luz_sonho.rotation_euler = Vector((0.4, 0.7, -0.8)).to_track_quat("-Z", "Y").to_euler()
        GR.canal(self.luz_sonho.data, "energy")
        self.folha, self.rabisco, self.risco, self.mancha = desenhos()
        self.ruthe = Ruthe()
        pecas = carregar_pecas()
        self.obj_b = objeto_parado(pecas, "borracha", "b_", Vector((HX0, BRIGA - 0.02, MESA + 0.235 * S)),
                                   (-math.pi / 2, 0, 1.3), S, 0.32)
        GR.objeto(self.obj_b, loc=True, rot=True)
        self.obj_b_rest = (self.obj_b.location.copy(), self.obj_b.rotation_quaternion.copy())
        self.obj_a = objeto_parado(pecas, "apontador", "a_", Vector((LAPIS_X - 0.11, BRIGA + 0.01, MESA - 0.2 * S * 1.1)),
                                   (0, 0, 0.3), S * 1.1, 0.2)
        # lápis inteiro deitado: metade da borracha pra +X (lado da Borracha), grafite pro Apontador
        self.lapis = vazio("lapis_inteiro", None, (LAPIS_X, BRIGA, MESA + 0.075 * S))
        self.lapis.rotation_euler, self.lapis.scale = (0, -math.pi / 2, 0), (S,) * 3
        self.lado_b = copiar(pecas["lapis_borracha"], self.lapis, {}, loc=(0, 0, 0), rot=(0, -math.pi, 0))
        self.lado_g = copiar(pecas["lapis_grafite"], self.lapis, {}, loc=(0, 0, 0))
        # inteiro até o CRAC: a forma "inteiro" achata a ponta lascada das metades (elas se encostam em z = 0)
        for o in (self.lado_b, self.lado_g):
            if o.data.shape_keys is None:
                o.shape_key_add(name="Basis")
            for v in o.shape_key_add(name="inteiro").data:
                if v.co.z < 0.025:  # as lascas vão de -0,022 a +0,022 em volta da quebra
                    v.co.z = 0.0
            GR.canal(o.data.shape_keys, 'key_blocks["inteiro"].value')
        GR.objeto(self.lapis, loc=True, rot=True)
        self.lapis_rest = self.lapis.rotation_quaternion.copy()
        for o in (self.lado_b, self.lado_g):
            GR.objeto(o, loc=True, rot=True)
        ver(self.lapis)
        self.heroi = Brinquedo("borracha", pecas, EXPR_B, OLHAR_B, 1, FALAS_B)
        self.vilao = Brinquedo("apontador", pecas, EXPR_A, OLHAR_A, 2, FALAS_A)
        self.pic = pic("pic_mesa")
        GR.objeto(self.pic, loc=True, rot=True, esc=True)
        ver(self.pic)
        self.part = Particulas()
        self.part.surtos = [(T["vida_b"], self.obj_b.matrix_basis @ Vector((0, 0, 0.63)), 14),
                            (T["vida_a"], self.obj_a.matrix_basis @ Vector((0, 0, 0.5)), 14),
                            (T["mergulho_a"], vilao_pos(T["mergulho_a"]), 20), (T["mergulho_b"], heroi_pos(T["mergulho_b"]), 20)]
        self.cam, self.telas = criar_camera()
        self.caminho = caminho_camera(self.ruthe)
        self.mundo_e_render()

    # ------------------------------------------------ por quadro

    def pose(self, t):
        ESCONDER.clear()
        self.ruthe.pose(t)
        if t >= T["corte"]:  # no sonho a Ruthe não aparece (nem faz sombra)
            esconder(self.ruthe.raiz)
        self.pose_brinquedos(t)
        crac_pos = Vector((LAPIS_X + math.sin(T["crac"] * 11) * 0.004, BRIGA, MESA + 0.75 * S))
        self.part.pose(t, crac_pos)
        self.pose_camera(t)
        for o in VIS:
            o.hide_render = o in ESCONDER

    def pose_mesa(self, t):
        """Antes do sono: o risco de caneta, a mancha da borracha e o que está na mão da Ruthe."""
        self.risco.data.bevel_factor_end = fase(t, T["risco"], 0.6)
        k = fase(t, T["esfrega_b"] + 0.2, T["desiste"] - T["esfrega_b"] - 0.4)  # a mancha fica (ela desiste)
        self.mancha.scale = (max(1e-4, 1.3 * k), max(1e-4, k), 1)
        if k <= 0.0:
            esconder(self.mancha)
        pega, giro = self.ruthe.pega_d, self.ruthe.giro_d
        eixo = giro @ EIXO_CANETA  # da pega pra ponta
        # borracha: da mesa pra mão, esfrega em pé e volta pra mesa (deitada no lugar da briga)
        pos, rot = self.obj_b_rest
        de_pe = Euler((-math.pi / 2, 0, 0.3)).to_quaternion()
        if t < T["pega_b"]:
            self.obj_b.location, self.obj_b.rotation_quaternion = Vector(B_INICIO), rot
        elif t < T["solta_b"]:
            k = suave(fase(t, T["pega_b"], 0.3)) * (1 - suave(fase(t, T["solta_b"] - 0.5, 0.5)))
            self.obj_b.location, self.obj_b.rotation_quaternion = pega + giro @ NA_PINCA * k, rot.slerp(de_pe, k)
        else:
            self.obj_b.location, self.obj_b.rotation_quaternion = pos, rot
        # lápis: na mão desenhando; vai deitando enquanto ela larga no lugar da briga
        if t < T["solta_l"]:
            k = suave(fase(t, T["solta_l"] - 0.5, 0.5))
            na_mao = pega + eixo * (PONTA - METADE_LAPIS)
            self.lapis.location = na_mao.lerp(pega, k)
            self.lapis.rotation_quaternion = eixo.to_track_quat("Z", "Y").slerp(self.lapis_rest, k)
            return True
        self.lapis.rotation_quaternion = self.lapis_rest
        return False

    def pose_brinquedos(self, t):
        # objetos parados: incham e somem quando ganham vida
        for ob, t0, esc in ((self.obj_b, T["vida_b"], S), (self.obj_a, T["vida_a"], S * 1.1)):
            k = 1 + 0.2 * fase(t, t0, 0.12) - 1.2 * fase(t, t0 + 0.12, 0.12)
            ob.scale = (esc * max(k, 1e-4),) * 3
            if t >= t0 + 0.24:
                esconder(ob)
        segurando = self.pose_mesa(t)
        # lápis: sobe na puxada, balança no cabo de guerra e parte ao meio no CRAC
        x = LAPIS_X + math.sin(min(max(t, T["puxa"]), T["crac"]) * 11) * 0.004 * (t >= T["puxa"])
        if not segurando:
            self.lapis.location = (x, BRIGA, MESA + 0.075 * S + 0.48 * S * fase(t, T["puxa"], 0.25))  # na altura das mãos dos dois
        k = fase(t, T["crac"], 0.25)
        self.lado_b.location.z, self.lado_g.location.z = -0.4 * k, 0.4 * k
        self.lado_b.rotation_quaternion = Euler((0, -(math.pi - 0.5 * k), 0)).to_quaternion()
        self.lado_g.rotation_quaternion = Euler((0, -0.5 * k, 0)).to_quaternion()
        for o in (self.lado_b, self.lado_g):
            o.data.shape_keys.key_blocks["inteiro"].value = float(t < T["crac"])
        if t >= T["pega"]:
            esconder(self.lapis)
        elif t < T["crac"]:
            for o in self.lapis.children_recursive:
                if o.name.startswith("lasca"):
                    esconder(o)
        self.pose_heroi(t)
        self.pose_vilao(t)
        self.pose_pic(t)
        u = min(max((t - T["rabisco"]) / PASSO + 1, 0.0), PASSOS) if t >= T["rabisco"] else 0.0
        self.rabisco.data.bevel_factor_end = u / PASSOS

    def pose_heroi(self, t):
        h = self.heroi
        t_vivo = T["vida_b"] + 0.24
        if t < t_vivo or t >= T["mergulho_b"] + 0.25:
            esconder(h.raiz)
        e = max(1e-4, elastico(fase(t, t_vivo, 0.45)))
        sx = sz = e
        if t >= T["mergulho_b"]:  # mergulha achatando
            k = fase(t, T["mergulho_b"], 0.25)
            sx, sz = lerp(1.0, 1.3, k), lerp(1.0, 0.05, k)
        h.raiz.location = heroi_pos(t) + Vector((0, 0, pulinho(t, 0.0)))
        h.raiz.rotation_quaternion = Euler((0, 0, OLHA_ESQ)).to_quaternion()  # de lado, pro Apontador
        h.raiz.scale = (sx * S, sx * S, sz * S)
        bracos = [seguir(ev, t) for ev in BRACOS_B]
        h.membros(t, bracos, pernas(t, [(T["briga"], T["briga"] + 0.9)], [T["salto_b"]]), inclinacao(t, 1.0),
                  estica_salto(t, [T["salto_b"]]))
        h.rosto.pose(t)
        if t < T["pega"]:
            esconder(h.arma)

    def pose_vilao(self, t):
        v = self.vilao
        t_vivo = T["vida_a"] + 0.24
        if t < t_vivo or t >= T["mergulho_a"] + 0.25:
            esconder(v.raiz)
        e = max(1e-4, elastico(fase(t, t_vivo, 0.45)))
        vira = suave(fase(t, T["salto_a"], 0.25))  # vira pro caderno no pulo (passa de frente pra câmera)
        sx = sz = e
        if t >= T["mergulho_a"]:
            k = fase(t, T["mergulho_a"], 0.25)
            sx, sz = lerp(1.0, 1.3, k), lerp(1.0, 0.05, k)
        v.raiz.location = vilao_pos(t) + Vector((0, 0, pulinho(t, 1.3)))
        v.raiz.rotation_quaternion = Euler((0, 0, lerp(OLHA_DIR, OLHA_ESQ, vira))).to_quaternion()
        v.raiz.scale = (sx * S * 1.1, sx * S * 1.1, sz * S * 1.1)
        bracos = [seguir(ev, t) for ev in BRACOS_A]
        if T["rabisco"] <= t < T["rabisco_fim"]:  # risca com força
            i = int((t - T["rabisco"]) / PASSO) + 1
            bracos[1] = 1.2 + math.sin(i * 1.3) * 0.3
        andando = [(T["briga"], T["briga"] + 0.9), (T["rabisco"], T["rabisco_fim"])]
        v.membros(t, bracos, pernas(t, andando, [T["salto_a"]]), inclinacao(t, -1.0), estica_salto(t, [T["salto_a"]]))
        v.rosto.pose(t)
        if t < T["pega"]:
            esconder(v.arma)

    def pose_pic(self, t):
        p = self.pic
        ini, rot0 = CANETA_LUGAR, Vector((0, math.pi / 2, math.pi - 0.25))
        k = suave(fase(t, T["pic"], 0.8))
        alvo = Vector((HX2 - 0.02, BRIGA + 0.01, MESA + 0.07 + 0.003 * math.sin((t - T["pic"]) * 5)))
        pos, rot, esc = ini.lerp(alvo, k), rot0.lerp(Vector((0, 0.35, 0)), k), 0.065
        if t >= T["mergulho_b"]:  # mergulha na página atrás da Borracha
            k2 = fase(t, T["mergulho_b"], 0.6)
            de = Vector((HX2 - 0.02, BRIGA + 0.01, MESA + 0.07 + 0.003 * math.sin((T["mergulho_b"] - T["pic"]) * 5)))
            pos = de.lerp(Vector((PAGINA.x, PAGINA.y, TOPO + 0.01)), volta_dentro(k2))
            esc = lerp(0.065, 0.001, k2)
        p.location, p.scale = pos, (esc,) * 3
        p.rotation_quaternion = Euler(rot).to_quaternion()
        if T["pega_c"] <= t < T["solta_c"]:  # na mão da Ruthe, sem querer (achou que era o lápis)
            pega, eixo = self.ruthe.pega_d, self.ruthe.giro_d @ EIXO_CANETA
            k = suave(fase(t, T["pega_c"], 0.4)) * (1 - suave(fase(t, T["solta_c"] - 0.5, 0.5)))
            p.location = ini.lerp(pega + eixo * PONTA, k)
            p.rotation_quaternion = CANETA_GIRO.slerp((-eixo).to_track_quat("Z", "Y"), k)
        if t >= T["mergulho_b"] + 0.6:
            esconder(p)

    def pose_camera(self, t):
        pos, alvo = camera_em(self.caminho, t)
        tremor = max(0.0, 1.0 - (t - T["crac"]) * 2.5) if t >= T["crac"] else 0.0
        if tremor > 0:
            r = random.Random(int(t * FPS))
            alvo = alvo + Vector((r.uniform(-1, 1), 0, r.uniform(-1, 1))) * tremor * 0.006
        self.cam.location = pos
        self.cam.rotation_quaternion = (alvo - pos).to_track_quat("-Z", "Y")
        dist = (alvo - pos).length
        self.cam["contorno"] = dist
        self.cam.data.dof.focus_distance = dist
        rd, veu = self.telas["redemoinho"].nodes, self.telas["veu"].nodes
        rd["tempo"].outputs[0].default_value = t
        rd["forca"].outputs[0].default_value = fase(t, T["sonho"], 1.3) - fase(t, T["corte"], 1.2)
        if t < T["crac"]:
            cor, alfa = (0, 0, 0), 1.0 - fase(t, 0.0, 1.5)
        elif t < T["final"]:
            cor, alfa = (1, 1, 1), 0.8 * (1.0 - fase(t, T["crac"], 0.35))
        else:
            cor, alfa = (1, 1, 1), fase(t, T["final"], 0.9)
        veu["cor"].outputs[0].default_value = (*cor, 1)
        veu["alfa"].outputs[0].default_value = alfa
        self.luz_sonho.data.energy = 3.0 if t >= T["corte"] else 0.0

    # ------------------------------------------------ visual e render

    def mundo_e_render(self):
        sc = bpy.context.scene
        w = bpy.data.worlds.new("Noite")
        if w.node_tree is None:
            w.use_nodes = True
        fundo = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
        fundo.inputs["Color"].default_value = (0.012, 0.015, 0.035, 1)
        sc.world = w
        r = sc.render
        r.resolution_x, r.resolution_y, r.resolution_percentage = LARG, ALT, 100
        r.fps = FPS
        sc.frame_start, sc.frame_end = 1, QUADROS
        r.image_settings.file_format = "PNG"
        r.image_settings.color_mode = "RGB"
        r.filepath = "//abertura_quadros/"
        sc.eevee.taa_render_samples = 24

    def toon(self):
        import toon_setup
        # escala de verdade dos brinquedos (o contorno é calculado em cima dela)
        self.heroi.raiz.scale, self.vilao.raiz.scale, self.pic.scale = (S,) * 3, (S * 1.1,) * 3, (0.065,) * 3
        malhas = lambda lista: [o.name for o in lista if o.type == "MESH" and o.name in bpy.data.objects]
        alfas = {}
        for m in bpy.data.materials:
            b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
            if b and b.inputs["Alpha"].default_value < 0.99:
                alfas[m] = b.inputs["Alpha"].default_value
        comum = dict(lighting="scene", outline=0.001, outline_color=CONTORNO, softness=0.02)
        toon_setup.run(objects=malhas(QUARTO), bands=3, shadow_tint=NOITE, rim=0.12, spec=0.0, **comum)
        toon_setup.run(objects=malhas(RUTHE_OBJS), bands=2, shadow_tint=NOITE, rim=0.2, spec=0.15, **comum)
        toon_setup.run(objects=malhas(BRINQUEDOS + self.part.cavacos), bands=2, shadow_tint=NOITE, rim=0.25, spec=0.3, **comum)
        for m, a in alfas.items():  # vidro (corpo da PIC) continua transparente
            nt = m.node_tree
            out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
            toon = nt.nodes.get("NPR_toon")
            if toon is None:
                continue
            mx = nt.nodes.new("ShaderNodeMixShader")
            mx.inputs[0].default_value = a
            nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mx.inputs[1])
            nt.links.new(toon.outputs[0], mx.inputs[2])
            nt.links.new(mx.outputs[0], out.inputs["Surface"])
            m.surface_render_method = "BLENDED"
        # contorno com espessura constante na tela: acompanha a distância da câmera
        bpy.context.view_layer.update()
        for ob in bpy.data.objects:
            md = ob.modifiers.get("NPR_Outline")
            if md is None:
                continue
            f = fator_contorno(ob.name)
            esc = abs(ob.matrix_world.to_scale().x) or 1.0
            if f == 0:
                ob.modifiers.remove(md)
                continue
            fc = md.driver_add("thickness")
            dr = fc.driver
            dr.type = "SCRIPTED"
            var = dr.variables.new()
            var.name, var.type = "e", "SINGLE_PROP"
            var.targets[0].id, var.targets[0].data_path = self.cam, '["contorno"]'
            dr.expression = f"{CONTORNO_M * f / esc:.6f} * e"
        # dentro do sonho a sombra fica lilás (a troca acontece com o redemoinho cobrindo a tela)
        q = round(T["corte"] * FPS) + 1
        for m in bpy.data.materials:
            no = m.node_tree.nodes.get("NPR_toon") if m.node_tree else None
            if no is None:
                continue
            for quadro, cor in ((q - 1, NOITE), (q, SONHO)):
                no.inputs["Shadow Tint"].default_value = cor4(cor)
                m.node_tree.keyframe_insert(f'nodes["NPR_toon"].inputs[{list(no.inputs).index(no.inputs["Shadow Tint"])}].default_value', frame=quadro)

    def animar(self):
        for f in range(1, QUADROS + 1):
            self.pose((f - 1) / FPS)
            GR.amostrar()
        return GR.gravar()


def fator_contorno(nome):
    """Como o _largura do Toon do Godot: brilhos e riscos sem contorno, peças do rosto mais finas."""
    if "brilho" in nome or "_linha" in nome or nome.startswith(("faisca", "poeira", "cavaco")):
        return 0.0
    if "pupila" in nome:
        return 0.5
    if any(k in nome for k in ("olho", "boca", "sobrancelha")):
        return 0.7
    return 1.0


# ---------------------------------------------------------------- movimento dos brinquedos

HX0, HX1 = LAPIS_X + 0.08, LAPIS_X + 0.064    # Borracha: onde estava deitada / onde segura o lápis
VX0, VX1 = LAPIS_X - 0.11, LAPIS_X - 0.07     # Apontador
HX2 = HX1 + math.sin(T["crac"] * 11) * 0.004 + 0.025
VX2 = VX1 + math.sin(T["crac"] * 11) * 0.004 - 0.025


# antes do sono, ao alcance da mão direita da Ruthe: a borracha, o lápis (deitado) e a caneta
B_INICIO = (0.16, 1.47, MESA + 0.235 * S)
LAPIS_LUGAR = Vector((LAPIS_X, BRIGA, MESA + 0.075 * S))
CANETA_LUGAR = Vector((LAPIS_X + 0.05, BRIGA + 0.12, MESA + 0.1 * 0.065))  # a ponta (origem da caneta)
CANETA_GIRO = Euler((0, math.pi / 2, math.pi - 0.25)).to_quaternion()  # deitada, com o corpo pro lado dela
CANETA_MEIO = CANETA_LUGAR + CANETA_GIRO @ Vector((0, 0, 0.07))


def ponto_risco(k):
    """Ponto do risco de caneta na folha em k (0..1), como o bevel por segmentos."""
    n = len(RISCO) - 1
    i = min(int(k * n), n - 1)
    p = Vector(RISCO[i]).lerp(Vector(RISCO[i + 1]), k * n - i)
    return Vector((PAGINA.x + p.x, PAGINA.y + p.y, TOPO + 0.0008))


def escrevendo(ponta):
    return ponta - (ESCREVE @ EIXO_CANETA) * PONTA, ESCREVE, DEDOS_CANETA


def mao_direita(t):
    """Pega (mundo), giro e dedos da mão direita antes do sono: termina o desenho a lápis, larga o lápis,
    pega a caneta sem querer e risca, devolve a caneta, apaga com a borracha (só mancha) e desiste."""
    def desenhando(tt):  # voltinhas no sol e na casinha, levantando entre um traço e outro
        return escrevendo(Vector((PAGINA.x - 0.03 + math.cos(tt * 5.0) * 0.025 + math.sin(tt * 1.3) * 0.02,
                                  PAGINA.y - 0.03 + math.sin(tt * 6.3) * 0.018,
                                  TOPO + 0.0008 + max(0.0, math.sin(tt * 3.1)) * 0.006)))

    def riscando(tt):
        return escrevendo(ponto_risco(fase(tt, T["risco"], 0.6)) + Vector((0, 0, 0.02 * suave(fase(tt, T["ops"], 0.3)))))

    def apagando(tt):
        k = fase(tt, T["esfrega_b"] + 0.2, 0.15) * (1 - fase(tt, T["desiste"] - 0.15, 0.15))
        p = ponto_risco(0.5) + Vector((math.sin(tt * 18) * 0.02 * k, math.cos(tt * 11) * 0.007 * k,
                                       ALTURA_BORRACHA + 0.03 * suave(fase(tt, T["desiste"], 0.4))))
        return p, APAGA, DEDOS_PINCA

    def em(lugar, giro=PEGA, dedos=DEDOS_PINCA):
        return lambda tt: (Vector(lugar), giro, dedos)

    trechos = [(0.0, desenhando), (T["solta_l"] - 0.5, em(LAPIS_LUGAR)), (T["pega_c"] - 0.5, em(CANETA_MEIO)),
               (T["risco"] - 0.4, riscando), (T["solta_c"] - 0.5, em(CANETA_MEIO)), (T["pega_b"] - 0.5, em(B_INICIO)),
               (T["esfrega_b"] - 0.4, apagando), (T["solta_b"] - 0.5, em((HX0, BRIGA - 0.02, MESA + 0.235 * S))),
               (T["solta_b"] + 0.2, em((0.06, 1.56, MESA + 0.03), SOLTA, DEDOS_SOLTOS))]  # longe do apontador
    i = max(j for j, c in enumerate(trechos) if c[0] <= t)
    pos, giro, dedos = trechos[i][1](t)
    if i > 0:
        k = suave(fase(t, trechos[i][0], 0.45))
        p0, g0, d0 = trechos[i - 1][1](t)
        pos, giro, dedos = p0.lerp(pos, k), g0.slerp(giro, k), tuple(lerp(a, b, k) for a, b in zip(d0, dedos))
    return pos, giro, dedos


def pulinho(t, fase0):
    """Pulinhos de raiva enquanto discutem (antes de puxar o lápis)."""
    env = fase(t, T["vida_a"] + 0.8, 0.1) * (1 - fase(t, T["briga"] + 0.1, 0.1))
    return abs(math.sin(t * 9 + fase0)) * 0.12 * S * env


OLHA_ESQ = -(math.pi - 0.6)  # de lado pra -X, um pouco virado pra câmera (-Y)
OLHA_DIR = -0.6              # de lado pra +X


def x_briga(t, x0, x1, recuo):
    if t < T["briga"]:
        return x0
    if t < T["puxa"]:
        return lerp(x0, x1, suave(fase(t, T["briga"], 0.9)))
    if t < T["crac"]:
        return x1 + math.sin(t * 11) * 0.004
    return x1 + math.sin(T["crac"] * 11) * 0.004 + recuo * fase(t, T["crac"], 0.25)


def ponta_rabisco(t):
    u = min(max((t - T["rabisco"]) / PASSO + 1, 0.0), PASSOS)
    i = min(int(u), PASSOS - 1)
    a, b = RABISCO[i], RABISCO[i + 1]
    k = u - i
    return Vector((PAGINA.x + lerp(a[0], b[0], k), PAGINA.y + lerp(a[1], b[1], k), TOPO))


def heroi_pos(t):
    p = Vector((x_briga(t, HX0, HX1, 0.025), BRIGA - 0.01, MESA))
    if t >= T["salto_b"]:
        p = salto(Vector((HX2, BRIGA - 0.01, MESA)), Vector((PAGINA.x, PAGINA.y - 0.03, TOPO)), t, T["salto_b"])
    return p


def vilao_pos(t):
    p = Vector((x_briga(t, VX0, VX1, -0.025), BRIGA + 0.01, MESA))
    if t >= T["salto_a"]:
        p = salto(Vector((VX2, BRIGA + 0.01, MESA)), ponta_rabisco(T["rabisco"]) + Vector((0.018, -0.01, 0)), t, T["salto_a"])
    if t >= T["rabisco"]:
        p = ponta_rabisco(t) + Vector((0.018, -0.01, 0))
    return p


def pernas(t, andando, saltos):
    """Balanço de andar (como Personagens.animar_pernas) e pernas abertas no ar."""
    env = max([fase(t, a, 0.08) * (1 - fase(t, b - 0.08, 0.08)) for a, b in andando] + [0.0])
    ar = max([math.sin(math.pi * fase(t, s, 0.6)) for s in saltos] + [0.0])
    return [math.sin(t * 16) * 0.7 * lado * env + 0.45 * lado * ar for lado in (1.0, -1.0)]


def inclinacao(t, _lado):
    """Os dois se jogam pra trás no cabo de guerra e se endireitam depois do CRAC."""
    if t < T["puxa"]:
        return 0.0
    p = math.sin(min(t, T["crac"]) * 11)
    base = (0.18 + 0.05 * p * _lado) * fase(t, T["puxa"], 0.15)
    return base * (1 - fase(t, T["crac"], 0.3))


def estica_salto(t, saltos):
    return max([math.sin(math.pi * fase(t, s, 0.6)) for s in saltos] + [0.0])


# o braço com o lápis nunca fica abaixo de ~1,1 (63°): pendurado, o lápis espetava a mesa
# cabo de guerra: a Borracha puxa com a mão do lado de lá (a outra fica baixa, pra não tapar o rosto)
BRACOS_B = [[(0, 0.0), (T["puxa"], 0.5), (T["pega"], 0.3), (T["pic"], 0.4), (T["salto_b"], 2.6)],
            [(0, 0.0), (T["puxa"], 1.25), (T["pega"], 1.1), (T["pic"], 1.7), (T["pic"] + 1.6, 1.1), (T["salto_b"], 2.6)]]
BRACOS_A = [[(0, 0.0), (T["puxa"], 1.9), (T["risada"], 0.3), (T["salto_a"], 2.4), (T["rabisco"], 0.3), (T["rabisco_fim"], 2.2)],
            [(0, 0.0), (T["puxa"], 1.9), (T["pega"], 1.1), (T["risada"], 2.4), (T["rabisco_fim"], 2.4)]]
VA, VB, PU, CR = T["vida_a"], T["vida_b"], T["puxa"], T["crac"]
J3B, J3C, J5, J6 = janela("quarto_3b"), janela("quarto_3c"), janela("quarto_5"), janela("quarto_6")
# cabo de guerra: a Borracha grita "é meu!" (J3B), o Apontador responde (J3C), os dois fazendo força
EXPR_B = [(0, "normal"), (VB + 0.24, "susto"), (VB + 1.0, "feliz"), (VA + 0.3, "susto"), (VA + 0.8, "bravo"),
          (VA + 1.2, "grito"), (T["briga"], "bravo"), (T["briga"] + 0.35, "grito"), (T["briga"] + 1.2, "bravo"),
          (PU, "esforco"), (J3B[0], "grito"), (J3B[1] - 0.2, "esforco"), (J3C[0] + 0.6, "bravo"), (J3C[0] + 1.4, "esforco"),
          (CR, "susto"), (CR + 0.8, "bravo"), (T["pic"], "grito"), (J6[1], "concentrado"), (T["salto_b"], "grito")]
EXPR_A = [(0, "malvado"), (VA + 0.24, "susto"), (VA + 0.8, "malvado"), (VA + 1.2, "risada"), (T["briga"], "malvado"),
          (T["briga"] + 0.4, "grito"), (T["briga"] + 1.2, "malvado"), (PU, "esforco"), (PU + 0.6, "malvado"),
          (PU + 1.4, "esforco"), (J3C[0], "grito"), (J3C[1] - 0.4, "esforco"), (CR, "susto"), (CR + 0.6, "malvado"),
          (T["risada"], "risada"), (T["salto_a"], "malvado"), (T["rabisco"], "concentrado"), (T["rabisco_fim"], "risada")]
# boca mexendo: os dois discutem, se xingam no cabo de guerra, o Apontador gargalha, a Borracha chama a PIC
FALAS_B = [(VA + 1.2, VA + 1.9), (T["briga"] + 0.35, T["briga"] + 1.0), J3B, J6]
FALAS_A = [(VA + 1.2, VA + 1.8), (T["briga"] + 0.4, T["briga"] + 1.0), J3C, J5, (T["rabisco_fim"], T["rabisco_fim"] + 0.5)]
# resmungos na língua deles (som): só nas falas com legenda, pra não brigar com a voz do narrador
SOM_B, SOM_A = [J3B, J6], [J3C, J5]
# olhares: de lado, um pro outro (x pequeno = não encara a câmera); y = pra cima/baixo
OLHAR_B = [(0, (0.0, 0.0)), (VB + 0.24, (0.3, 0.3)), (VA + 0.3, (0.0, 0.1)), (T["briga"], (0.0, -0.05)),
           (CR, (0.0, 0.5)), (T["risada"], (0.1, 0.2)), (T["salto_a"], (0.2, -0.4)), (T["pic"], (0.1, 0.7)),
           (T["salto_b"], (0.0, -0.6))]
OLHAR_A = [(0, (0.0, 0.0)), (VA + 0.24, (0.3, 0.2)), (VA + 0.6, (0.0, 0.0)), (CR, (0.0, 0.4)),
           (T["risada"], (0.1, 0.5)), (T["rabisco"], (0.0, -0.8))]


# ---------------------------------------------------------------- tudo

def main():
    ab = Abertura()
    ab.toon()
    n = ab.animar()
    bpy.context.scene.frame_set(1)
    blend = os.path.join(AQUI, "abertura.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    with open(os.path.join(AQUI, "abertura_tempos.json"), "w", encoding="utf-8") as f:
        json.dump(deixas(), f, ensure_ascii=False, indent=1)
    print(f"ABERTURA OK: {QUADROS} quadros ({T['fim']:.2f} s), {n} chaves, {len(bpy.data.objects)} objetos")
    if "--previa" in ARGS:
        pasta = ARGS[ARGS.index("--previa") + 1]
        os.makedirs(pasta, exist_ok=True)
        sc = bpy.context.scene
        so = [float(x) for x in ARGS[ARGS.index("--so") + 1].split(",")] if "--so" in ARGS else None
        for seg in so or (1.0, 3.8, 4.7, 6.4, 9.6, 12.4, 15.3, 16.5, 18.4, 19.6, 21.0, 23.0, 25.5, 27.5, 29.4, 31.5):
            sc.frame_set(round(seg * FPS) + 1)
            sc.render.filepath = os.path.join(pasta, f"q{seg:05.2f}.png")
            bpy.ops.render.render(write_still=True)
        sc.render.filepath = "//abertura_quadros/"
        print("PREVIA OK", pasta)


if __name__ == "__main__":
    main()
