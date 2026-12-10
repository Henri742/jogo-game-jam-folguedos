# Modela o Léo (o garoto da abertura) em peças, uma por junta do rig.
# Usado pelo vídeo da abertura: arte/gerar_abertura.py importa construir().
# Rodar sozinho:  blender --background --factory-startup --python arte/gerar_leo.py
#                 -> arte/leo.blend e arte/leo_previa.png (montado em pé, pra conferir)
#
# Visual (referências do Léo): cabelo castanho ondulado, olhos castanhos grandes, moletom verde-água
# com cordões brancos, jeans e tênis de cano alto azul e branco.
# Tudo é construído em coordenadas do Godot (Y pra cima, frente = -Z) e convertido pro Blender
# (x, -z, y) no fim. Cada peça tem a origem na junta do rig (ombro, cotovelo, ...).

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PASTA = os.path.dirname(os.path.abspath(__file__))


def lin(c):  # sRGB -> linear (o Blender trabalha em linear)
    return tuple((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


CORES = {
    "pele": (0.98, 0.8, 0.66), "pele_escura": (0.88, 0.62, 0.5), "moletom": (0.2, 0.62, 0.55),
    "moletom_escuro": (0.14, 0.48, 0.43), "jeans": (0.22, 0.32, 0.58), "jeans_escuro": (0.17, 0.25, 0.47),
    "cabelo": (0.36, 0.21, 0.11), "cabelo_escuro": (0.26, 0.15, 0.08), "branco": (0.96, 0.96, 0.96),
    "azul": (0.2, 0.44, 0.9), "boca": (0.55, 0.22, 0.2), "bochecha": (1.0, 0.62, 0.58),
    "iris": (0.47, 0.27, 0.11), "preto": (0.05, 0.04, 0.04), "cilio": (0.2, 0.12, 0.07),
}
MATS = {}


def criar_materiais():
    for nome, c in CORES.items():
        m = bpy.data.materials.get("leo_" + nome) or bpy.data.materials.new("leo_" + nome)
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*lin(c), 1.0)
        b.inputs["Roughness"].default_value = 0.6 if nome.startswith("cabelo") else 0.85
        m.diffuse_color = (*lin(c), 1.0)
        MATS[nome] = m


class Peca:
    """Acumula formas num bmesh, cada uma com o seu material (coordenadas do Godot)."""
    def __init__(self, nome):
        self.nome = nome
        self.bm = bmesh.new()
        self.mats = []

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def torno(self, perfil, mat, m=Matrix(), lados=24):
        """Superfície de revolução em torno de Y. perfil = [(raio, y)], raio 0 nas pontas fecha."""
        bm, mi = self.bm, self._mi(mat)
        aneis = []
        for (r, y) in perfil:
            if r < 1e-6:
                aneis.append([bm.verts.new(m @ Vector((0, y, 0)))])
            else:
                aneis.append([bm.verts.new(m @ Vector((math.cos(math.tau * k / lados) * r, y,
                                                       math.sin(math.tau * k / lados) * r))) for k in range(lados)])
        faces = []
        for a, b in zip(aneis, aneis[1:]):
            for k in range(lados):
                k1 = (k + 1) % lados
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    faces.append(bm.faces.new((a[0], b[k1], b[k])))
                elif len(b) == 1:
                    faces.append(bm.faces.new((a[k], a[k1], b[0])))
                else:
                    faces.append(bm.faces.new((a[k], a[k1], b[k1], b[k])))
        for f in faces:
            f.material_index = mi
            f.smooth = True
        return faces

    def elipsoide(self, centro, raios, mat, rot=Matrix(), aneis=12):
        perfil = [(math.sin(math.pi * i / aneis), -math.cos(math.pi * i / aneis)) for i in range(aneis + 1)]
        m = Matrix.Translation(Vector(centro)) @ rot @ Matrix.Diagonal((*raios, 1.0))
        return self.torno(perfil, mat, m)

    def capsula(self, topo, base, r_topo, r_base, mat, aneis=6, lados=24):
        """Cápsula afinada de `base` até `topo`."""
        a, b = Vector(topo), Vector(base)
        eixo = a - b
        L = eixo.length
        perfil = []
        for i in range(aneis + 1):  # meia esfera de baixo
            t = -math.pi / 2 + (math.pi / 2) * i / aneis
            perfil.append((math.cos(t) * r_base, math.sin(t) * r_base))
        for i in range(1, aneis + 1):  # meia esfera de cima
            t = (math.pi / 2) * i / aneis
            perfil.append((math.cos(t) * r_topo, L + math.sin(t) * r_topo))
        rot = Vector((0, 1, 0)).rotation_difference(eixo.normalized()).to_matrix().to_4x4()
        return self.torno(perfil, mat, Matrix.Translation(b) @ rot, lados)

    def toro(self, centro, R, r, mat, rot=Matrix(), escala=(1, 1, 1), seg=24, lados=10):
        bm, mi = self.bm, self._mi(mat)
        m = Matrix.Translation(Vector(centro)) @ rot @ Matrix.Diagonal((*escala, 1.0))
        vs = []
        for i in range(seg):
            a = math.tau * i / seg
            vs.append([bm.verts.new(m @ Vector(((R + r * math.cos(b)) * math.cos(a), r * math.sin(b),
                                                (R + r * math.cos(b)) * math.sin(a))))
                       for b in (math.tau * j / lados for j in range(lados))])
        for i in range(seg):
            for j in range(lados):
                f = bm.faces.new((vs[i][j], vs[(i + 1) % seg][j], vs[(i + 1) % seg][(j + 1) % lados], vs[i][(j + 1) % lados]))
                f.material_index = mi
                f.smooth = True

    def caixa(self, centro, tam, mat, rot=Matrix()):
        bm, mi = self.bm, self._mi(mat)
        res = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(Vector(centro)) @ rot @ Matrix.Diagonal((*tam, 1.0)))
        for v in res["verts"]:
            for f in v.link_faces:
                f.material_index = mi
                f.smooth = True

    def tubo(self, pontos, r, mat, r_fim=None):
        """Tubo liso por uma lista de pontos (cápsulas emendadas), indo de r até r_fim."""
        r_fim = r if r_fim is None else r_fim
        n = len(pontos) - 1
        for i in range(n):
            ra = r + (r_fim - r) * i / n
            rb = r + (r_fim - r) * (i + 1) / n
            self.capsula(pontos[i + 1], pontos[i], rb, ra, mat, aneis=3, lados=14)

    def objeto(self, subdiv=1):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        for v in self.bm.verts:  # Godot (x, y, z) -> Blender (x, -z, y)
            x, y, z = v.co
            v.co = Vector((x, -z, y))
        me = bpy.data.meshes.new("leo_" + self.nome)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(MATS[m])
        ob = bpy.data.objects.new("leo_" + self.nome, me)
        bpy.context.scene.collection.objects.link(ob)
        if subdiv:
            mod = ob.modifiers.new("suave", "SUBSURF")
            mod.levels = subdiv
            mod.render_levels = subdiv
        return ob


def arco(p0, p1, curva, n=7):
    """Pontos num arco de p0 a p1 que sobe `curva` no meio (em Y)."""
    pts = []
    for i in range(n):
        t = i / (n - 1)
        p = Vector(p0).lerp(Vector(p1), t)
        p.y += curva * (1 - (2 * t - 1) ** 2)
        pts.append(p)
    return pts


CENTRO_CABECA = Vector((0, 0.15, 0))


def mecha(p, base, ponta, onda, voltas, r0, r1, n=10):
    """Mecha ondulada: sai da base, estufa pra fora da cabeça e ondula de lado até a ponta."""
    base, ponta = Vector(base), Vector(ponta)
    eixo = ponta - base
    fora = ((base + ponta) / 2 - CENTRO_CABECA).normalized()
    lado = eixo.cross(fora).normalized()
    pts = []
    for i in range(n + 1):
        s = i / n
        q = base.lerp(ponta, s) + fora * 0.022 * math.sin(math.pi * s)
        pts.append(q + lado * onda * math.sin(math.tau * voltas * s) * s)
    p.tubo(pts, r0, "cabelo", r1)


def construir():
    """Cria as peças do Léo e devolve {nome: objeto}. Olhos e pálpebras são peças à parte (piscam)."""
    criar_materiais()
    pecas = {}

    p = Peca("quadril")
    p.elipsoide((0, 0.005, 0), (0.15, 0.08, 0.115), "jeans")
    p.toro((0, 0.07, 0), 0.145, 0.014, "jeans_escuro", escala=(1, 1, 0.82))  # cós
    pecas["quadril"] = p.objeto()

    p = Peca("tronco")  # moletom verde-água com capuz caído e cordões brancos
    perfil = [(0.0, -0.005), (0.13, 0.0), (0.15, 0.06), (0.148, 0.16), (0.155, 0.26), (0.165, 0.33), (0.16, 0.38),
              (0.12, 0.42), (0.065, 0.44), (0.0, 0.445)]
    p.torno(perfil, "moletom", Matrix.Diagonal((1, 1, 0.72, 1)), lados=28)
    p.toro((0, 0.025, 0), 0.142, 0.022, "moletom_escuro", escala=(1, 1, 0.74))  # barra canelada
    p.elipsoide((0, 0.1, -0.098), (0.095, 0.05, 0.018), "moletom_escuro")  # bolso canguru
    p.toro((0, 0.43, 0.01), 0.07, 0.025, "moletom_escuro", escala=(1, 1, 0.85))  # gola
    p.toro((0, 0.41, 0.075), 0.085, 0.035, "moletom", rot=Matrix.Rotation(-0.5, 4, "X"), escala=(1, 1, 0.55))  # capuz
    for lado in (-1, 1):  # cordões
        p.capsula((lado * 0.03, 0.4, -0.09), (lado * 0.032, 0.29, -0.116), 0.006, 0.006, "branco")
        p.elipsoide((lado * 0.032, 0.283, -0.117), (0.009, 0.014, 0.009), "branco")
    p.capsula((0, 0.53, 0.005), (0, 0.41, 0.0), 0.046, 0.05, "pele")  # pescoço
    pecas["tronco"] = p.objeto()

    p = Peca("cabeca")
    cranio = p.elipsoide((0, 0.14, 0), (0.125, 0.135, 0.13), "pele", aneis=16)
    for f in cranio:  # queixo mais estreito e pra frente
        for v in f.verts:
            y = v.co.y - 0.14
            if y < -0.02:
                k = min(1.0, (-0.02 - y) / 0.11)
                v.co.x *= 1.0 - 0.16 * k
                if v.co.z < 0:
                    v.co.z *= 1.0 - 0.04 * k
    p.elipsoide((0, 0.108, -0.128), (0.019, 0.023, 0.022), "pele")  # nariz
    for lado in (-1, 1):
        p.elipsoide((lado * 0.124, 0.13, 0.005), (0.018, 0.038, 0.03), "pele", rot=Matrix.Rotation(lado * 0.15, 4, "Y"))
        p.elipsoide((lado * 0.134, 0.13, 0.003), (0.008, 0.024, 0.017), "pele_escura")
        p.elipsoide((lado * 0.072, 0.092, -0.104), (0.02, 0.012, 0.005), "bochecha", rot=Matrix.Rotation(lado * 0.55, 4, "Y"))
        p.tubo(arco((lado * 0.024, 0.218, -0.124), (lado * 0.086, 0.209, -0.1), 0.012, 6), 0.0085, "cabelo_escuro", 0.004)
    p.tubo(arco((-0.03, 0.066, -0.118), (0.03, 0.066, -0.118), -0.014, 7), 0.0045, "boca", 0.0025)  # sorriso
    # cabelo: calota (sem a parte do rosto), nuca e mechas onduladas por cima
    calota = p.elipsoide((0, 0.195, 0.012), (0.14, 0.122, 0.146), "cabelo", aneis=14)
    apagar = {f for f in calota if (f.calc_center_median().y < 0.2 and f.calc_center_median().z < -0.03)
              or f.calc_center_median().y < 0.12}
    bmesh.ops.delete(p.bm, geom=list(apagar), context="FACES")
    p.elipsoide((0, 0.125, 0.04), (0.13, 0.105, 0.105), "cabelo")  # nuca: cobre a parte de trás até o pescoço
    # franja: cai pra frente e pro lado, cobrindo a testa até perto das sobrancelhas
    for base, ponta, onda in (((-0.075, 0.295, -0.07), (-0.108, 0.238, -0.128), 0.012),
                              ((-0.035, 0.31, -0.08), (-0.045, 0.25, -0.146), 0.014),
                              ((0.005, 0.31, -0.082), (0.03, 0.252, -0.148), 0.014),
                              ((0.048, 0.3, -0.076), (0.088, 0.244, -0.136), 0.012),
                              ((0.088, 0.275, -0.06), (0.128, 0.205, -0.098), 0.01)):
        mecha(p, base, ponta, onda, 1.0, 0.04, 0.012)
    # topo e trás: mechas maiores, ondulando pra trás e pros lados
    for base, ponta, onda in (((-0.04, 0.315, -0.03), (-0.1, 0.305, 0.09), 0.016),
                              ((0.035, 0.315, -0.03), (0.085, 0.31, 0.095), 0.016),
                              ((0.0, 0.32, 0.01), (0.0, 0.275, 0.155), 0.018),
                              ((-0.09, 0.285, -0.01), (-0.15, 0.2, 0.06), 0.014),
                              ((0.09, 0.285, -0.01), (0.15, 0.2, 0.06), 0.014),
                              ((-0.06, 0.255, 0.1), (-0.085, 0.13, 0.135), 0.014),
                              ((0.06, 0.255, 0.1), (0.085, 0.13, 0.135), 0.014),
                              ((-0.12, 0.245, -0.035), (-0.138, 0.14, -0.06), 0.01),
                              ((0.12, 0.245, -0.035), (0.138, 0.14, -0.06), 0.01),
                              ((-0.035, 0.2, 0.13), (-0.05, 0.05, 0.12), 0.012),
                              ((0.035, 0.2, 0.13), (0.05, 0.05, 0.12), 0.012)):
        mecha(p, base, ponta, onda, 1.25, 0.045, 0.013)
    pecas["cabeca"] = p.objeto()

    p = Peca("olho")  # olho castanho grande; origem no centro, frente pra -Z
    p.elipsoide((0, 0, 0), (0.034, 0.041, 0.016), "branco")
    p.elipsoide((0, -0.003, -0.011), (0.025, 0.029, 0.008), "iris")
    p.elipsoide((0, -0.004, -0.016), (0.013, 0.015, 0.005), "preto")
    p.elipsoide((0.009, 0.01, -0.0205), (0.0075, 0.0075, 0.003), "branco")
    p.elipsoide((-0.008, -0.013, -0.019), (0.0036, 0.0036, 0.002), "branco")
    p.tubo(arco((-0.035, 0.024, -0.012), (0.037, 0.027, -0.01), 0.016, 7), 0.0038, "cilio", 0.0026)  # cílios de cima
    pecas["olho"] = p.objeto(subdiv=0)

    p = Peca("olho_fechado")  # olho dormindo: um arquinho pra baixo
    p.tubo(arco((-0.034, 0.0, -0.016), (0.034, 0.0, -0.016), -0.013, 7), 0.0042, "cilio", 0.0042)
    pecas["olho_fechado"] = p.objeto(subdiv=0)

    p = Peca("braco")
    p.capsula((0, 0.005, 0), (0, -0.27, 0), 0.047, 0.04, "moletom")
    pecas["braco"] = p.objeto()

    p = Peca("antebraco")
    p.capsula((0, 0.01, 0), (0, -0.155, 0), 0.04, 0.036, "moletom")
    p.toro((0, -0.162, 0), 0.03, 0.011, "moletom_escuro")  # punho canelado
    p.capsula((0, -0.16, 0), (0, -0.245, 0), 0.026, 0.028, "pele")
    pecas["antebraco"] = p.objeto()

    p = Peca("mao")  # mão direita (dedão pro -X); a esquerda é espelhada
    p.elipsoide((0, -0.005, 0), (0.034, 0.042, 0.018), "pele")
    for i, x in enumerate((-0.021, -0.007, 0.007, 0.021)):
        comp = (0.036, 0.042, 0.04, 0.032)[i]
        p.capsula((x * 1.05, -0.04, -0.004), (x * 1.15, -0.04 - comp, -0.016), 0.0085, 0.008, "pele")
    p.capsula((-0.03, -0.005, -0.01), (-0.048, -0.035, -0.022), 0.011, 0.009, "pele")  # dedão
    pecas["mao"] = p.objeto()

    p = Peca("coxa")
    p.capsula((0, 0.02, 0), (0, -0.4, 0), 0.066, 0.054, "jeans")
    pecas["coxa"] = p.objeto()

    p = Peca("canela")
    p.capsula((0, 0.02, 0), (0, -0.34, 0), 0.054, 0.05, "jeans")
    p.toro((0, -0.3, 0), 0.054, 0.014, "jeans_escuro")  # barra dobrada
    pecas["canela"] = p.objeto()

    p = Peca("tenis")  # cano alto azul e branco; origem no tornozelo, ponta do pé pra -Z
    p.caixa((0, -0.072, -0.045), (0.104, 0.03, 0.24), "branco")  # sola
    p.elipsoide((0, -0.04, -0.045), (0.054, 0.046, 0.114), "azul")
    p.elipsoide((0, -0.056, -0.127), (0.051, 0.033, 0.053), "branco")  # biqueira
    p.capsula((0, 0.07, 0.006), (0, -0.04, 0.006), 0.05, 0.055, "azul")  # cano
    p.toro((0, 0.074, 0.006), 0.048, 0.013, "branco")  # gola acolchoada
    p.elipsoide((0, 0.0, -0.05), (0.03, 0.012, 0.06), "branco", rot=Matrix.Rotation(0.5, 4, "X"))  # lingueta
    for lado in (-1, 1):  # estrela/remendo branco do lado do cano
        p.elipsoide((lado * 0.053, 0.0, 0.006), (0.006, 0.022, 0.022), "branco")
    for k in range(4):  # cadarço
        p.caixa((0, 0.035 - k * 0.022, -0.042 - k * 0.012), (0.056, 0.007, 0.01), "branco",
                rot=Matrix.Rotation(0.4, 4, "X"))
    pecas["tenis"] = p.objeto()
    return pecas


def previa():
    """Léo em pé, de frente (Workbench), pra conferir o modelo."""
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    pecas = construir()

    def em_godot(x, y, z):
        return Vector((x, -z, y))

    pos = {"quadril": (0, 0.93, 0), "tronco": (0, 0.97, 0), "cabeca": (0, 1.45, 0)}
    for nome, (x, y, z) in pos.items():
        pecas[nome].location = em_godot(x, y, z)
    for lado in (-1, 1):
        olho = pecas["olho"] if lado > 0 else pecas["olho"].copy()
        if lado < 0:
            bpy.context.scene.collection.objects.link(olho)
        olho.location = em_godot(lado * 0.052, 1.45 + 0.15, -0.11)
        olho.rotation_euler.z = -0.3 * lado
    pecas["olho_fechado"].location = em_godot(0.3, 1.6, 0)  # de lado, só pra ver
    for nome in ("braco", "antebraco", "mao", "coxa", "canela", "tenis"):
        for lado in (-1, 1):
            ob = pecas[nome] if lado > 0 else pecas[nome].copy()
            if lado < 0:
                bpy.context.scene.collection.objects.link(ob)
                if nome == "mao":
                    ob.scale.x = -1
            x = lado * (0.17 if nome in ("braco", "antebraco", "mao") else 0.085)
            y = {"braco": 1.34, "antebraco": 1.08, "mao": 0.82, "coxa": 0.91, "canela": 0.51, "tenis": 0.09}[nome]
            ob.location = em_godot(x, y, 0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.location = (0.75, 2.7, 1.2)
    cam.rotation_euler = (math.radians(88), 0, math.radians(164))
    cam.data.lens = 50
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 700, 900
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PASTA, "leo.blend"))
    sc.render.filepath = os.path.join(PASTA, "leo_previa.png")
    bpy.ops.render.render(write_still=True)
    print("LEO OK")


if __name__ == "__main__":
    previa()
