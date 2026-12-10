# Apoio pros scripts do Blender deste projeto (personagens, quarto, vídeo).
# Coordenadas do Blender: Z pra cima, -Y = de frente pra câmera do jogo, +X = pra onde o personagem anda.
# (o glTF converte: Blender (x, y, z) -> Godot (x, z, -y))

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

PASTA = os.path.dirname(os.path.abspath(__file__))
SKILLS = os.path.expanduser(r"~\.claude\plugins\cache\blender-skills-local\blender-skills-local\1.0.0-local\skills")
for _s in ("blender-asset-qa", "blender-retopology-uv", "blender-texture-baking", "blender-export-pipelines",
           "blender-stylized-npr"):
    sys.path.insert(0, os.path.join(SKILLS, _s, "scripts"))


def lin(c):
    """sRGB 0-1 -> linear (cores de material do Blender são lineares)."""
    return tuple((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


def limpar_cena():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    for colecao in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.node_groups, bpy.data.curves):
        for d in list(colecao):
            colecao.remove(d)


# ---------------------------------------------------------------- materiais

def _sock(colecao, ident):
    """Soquete pelo identificador (o nó Mix tem vários soquetes com o mesmo nome: A/B float, vetor, cor)."""
    return next(s for s in colecao if s.identifier == ident)


def _principled(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def material(nome, cor, rug=0.6, metal=0.0, alfa=1.0):
    """Material liso (cor sRGB). Reaproveita se já existir."""
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    b = _principled(m)
    b.inputs["Base Color"].default_value = (*lin(cor), 1.0)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    if alfa < 1.0:
        b.inputs["Alpha"].default_value = alfa
        m.surface_render_method = "BLENDED"
    m.diffuse_color = (*lin(cor), alfa)
    return m


def material_ruido(nome, cor, rug=0.6, metal=0.0, escala=(60, 60, 60), forca=0.08, cor2=None, escala2=4.0, mancha=0.0):
    """Material com textura procedural (pra ser assada em imagem):
    grão fino (ruído esticado por `escala` = riscos de metal escovado) e manchas grandes opcionais de `cor2`."""
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    nt = m.node_tree
    b = _principled(m)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapa = nt.nodes.new("ShaderNodeMapping")
    mapa.inputs["Scale"].default_value = escala
    nt.links.new(coord.outputs["Object"], mapa.inputs["Vector"])
    ruido = nt.nodes.new("ShaderNodeTexNoise")
    ruido.inputs["Scale"].default_value = 1.0
    ruido.inputs["Detail"].default_value = 6.0
    nt.links.new(mapa.outputs["Vector"], ruido.inputs["Vector"])
    # cor * (1 +- forca)
    rampa = nt.nodes.new("ShaderNodeValToRGB")
    rampa.color_ramp.elements[0].position = 0.3
    rampa.color_ramp.elements[1].position = 0.7
    escuro = tuple(max(0.0, c * (1.0 - forca)) for c in cor)
    claro = tuple(min(1.0, c * (1.0 + forca)) for c in cor)
    rampa.color_ramp.elements[0].color = (*lin(escuro), 1)
    rampa.color_ramp.elements[1].color = (*lin(claro), 1)
    nt.links.new(ruido.outputs["Fac"], rampa.inputs["Fac"])
    saida = rampa.outputs["Color"]
    if cor2 is not None and mancha > 0.0:
        r2 = nt.nodes.new("ShaderNodeTexNoise")
        r2.inputs["Scale"].default_value = escala2
        r2.inputs["Detail"].default_value = 3.0
        nt.links.new(coord.outputs["Object"], r2.inputs["Vector"])
        corte = nt.nodes.new("ShaderNodeMapRange")
        corte.inputs["From Min"].default_value = 0.55
        corte.inputs["From Max"].default_value = 0.72
        corte.inputs["To Max"].default_value = mancha
        nt.links.new(r2.outputs["Fac"], corte.inputs["Value"])
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        nt.links.new(corte.outputs["Result"], _sock(mix.inputs, "Factor_Float"))
        nt.links.new(saida, _sock(mix.inputs, "A_Color"))
        _sock(mix.inputs, "B_Color").default_value = (*lin(cor2), 1)
        saida = _sock(mix.outputs, "Result_Color")
    nt.links.new(saida, b.inputs["Base Color"])
    m.diffuse_color = (*lin(cor), 1.0)
    return m


def material_pontilhado(nome, cor, cor_ponto, passo=0.03, rug=0.4, metal=1.0):
    """Serrilhado de apontador: grade regular de pontinhos (losangos) em X/Y do objeto."""
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    nt = m.node_tree
    b = _principled(m)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coord.outputs["Object"], sep.inputs["Vector"])

    def onda(saida):
        mul = nt.nodes.new("ShaderNodeMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = math.tau / passo
        nt.links.new(saida, mul.inputs[0])
        s = nt.nodes.new("ShaderNodeMath")
        s.operation = "SINE"
        nt.links.new(mul.outputs[0], s.inputs[0])
        return s.outputs[0]

    prod = nt.nodes.new("ShaderNodeMath")
    prod.operation = "MULTIPLY"
    nt.links.new(onda(sep.outputs["X"]), prod.inputs[0])
    nt.links.new(onda(sep.outputs["Y"]), prod.inputs[1])
    faixa = nt.nodes.new("ShaderNodeMapRange")
    faixa.inputs["From Min"].default_value = 0.35
    faixa.inputs["From Max"].default_value = 0.55
    nt.links.new(prod.outputs[0], faixa.inputs["Value"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(faixa.outputs["Result"], _sock(mix.inputs, "Factor_Float"))
    _sock(mix.inputs, "A_Color").default_value = (*lin(cor), 1)
    _sock(mix.inputs, "B_Color").default_value = (*lin(cor_ponto), 1)
    nt.links.new(_sock(mix.outputs, "Result_Color"), b.inputs["Base Color"])
    m.diffuse_color = (*lin(cor), 1.0)
    return m


def material_madeira(nome, cor, cor_veio, escala=40.0):
    """Madeira de lápis: anéis ao longo do eixo Z com distorção (veio)."""
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    nt = m.node_tree
    b = _principled(m)
    b.inputs["Roughness"].default_value = 0.75
    coord = nt.nodes.new("ShaderNodeTexCoord")
    onda = nt.nodes.new("ShaderNodeTexWave")
    onda.wave_type = "RINGS"
    onda.rings_direction = "Z"
    onda.inputs["Scale"].default_value = escala
    onda.inputs["Distortion"].default_value = 6.0
    onda.inputs["Detail"].default_value = 3.0
    nt.links.new(coord.outputs["Object"], onda.inputs["Vector"])
    rampa = nt.nodes.new("ShaderNodeValToRGB")
    rampa.color_ramp.elements[0].color = (*lin(cor), 1)
    rampa.color_ramp.elements[1].color = (*lin(cor_veio), 1)
    rampa.color_ramp.elements[1].position = 0.9
    nt.links.new(onda.outputs["Fac"], rampa.inputs["Fac"])
    nt.links.new(rampa.outputs["Color"], b.inputs["Base Color"])
    m.diffuse_color = (*lin(cor), 1.0)
    return m


# ---------------------------------------------------------------- malhas

class Malha:
    """Acumula formas num bmesh, cada uma com o seu material."""

    def __init__(self, nome):
        self.nome = nome
        self.bm = bmesh.new()
        self.mats = []

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _marcar(self, verts, mat, suave=True):
        mi = self._mi(mat)
        faces = set()
        for v in verts:
            faces.update(v.link_faces)
        for f in faces:
            f.material_index = mi
            f.smooth = suave
        return faces

    def caixa(self, c, t, mat, rot=Matrix(), suave=False):
        r = bmesh.ops.create_cube(self.bm, size=1.0, matrix=Matrix.Translation(Vector(c)) @ rot @ Matrix.Diagonal((*t, 1)))
        return self._marcar(r["verts"], mat, suave)

    def esfera(self, c, raios, mat, rot=Matrix(), seg=24, aneis=12):
        r = bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=aneis, radius=1.0,
                                      matrix=Matrix.Translation(Vector(c)) @ rot @ Matrix.Diagonal((*raios, 1)))
        return self._marcar(r["verts"], mat)

    def cilindro(self, c, r1, r2, alt, mat, rot=Matrix(), seg=24, suave=True):
        """Cilindro/cone no eixo Z (r1 embaixo, r2 em cima), centrado em c."""
        r = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=alt,
                                  matrix=Matrix.Translation(Vector(c)) @ rot)
        faces = self._marcar(r["verts"], mat, suave)
        for f in faces:  # tampas retas ficam com sombreamento chapado
            if abs(f.normal.z) > 0.99 and r1 == r2:
                f.smooth = False
        return faces

    def torno(self, perfil, mat, m=Matrix(), lados=24, suave=True):
        """Revolução em torno de Z. perfil = [(raio, z)]; raio 0 fecha a ponta."""
        bm, mi = self.bm, self._mi(mat)
        aneis = []
        for (r, z) in perfil:
            if r < 1e-7:
                aneis.append([bm.verts.new(m @ Vector((0, 0, z)))])
            else:
                aneis.append([bm.verts.new(m @ Vector((math.cos(math.tau * k / lados) * r,
                                                       math.sin(math.tau * k / lados) * r, z))) for k in range(lados)])
        faces = []
        for a, b in zip(aneis, aneis[1:]):
            for k in range(lados):
                k1 = (k + 1) % lados
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    faces.append(bm.faces.new((a[0], b[k], b[k1])))
                elif len(b) == 1:
                    faces.append(bm.faces.new((a[k], b[0], a[k1])))
                else:
                    faces.append(bm.faces.new((a[k], b[k], b[k1], a[k1])))
        for f in faces:
            f.material_index = mi
            f.smooth = suave
        return faces

    def capsula(self, a, b, ra, rb, mat, aneis=5, lados=16):
        """Cápsula de `a` (raio ra) até `b` (raio rb)."""
        a, b = Vector(a), Vector(b)
        eixo = b - a
        L = eixo.length
        perfil = []
        for i in range(aneis + 1):
            t = -math.pi / 2 + (math.pi / 2) * i / aneis
            perfil.append((math.cos(t) * ra, math.sin(t) * ra))
        for i in range(1, aneis + 1):
            t = (math.pi / 2) * i / aneis
            perfil.append((math.cos(t) * rb, L + math.sin(t) * rb))
        rot = Vector((0, 0, 1)).rotation_difference(eixo.normalized()).to_matrix().to_4x4()
        return self.torno(perfil, mat, Matrix.Translation(a) @ rot, lados=lados)

    def tubo(self, pontos, r, mat, r_fim=None, r_meio=None, lados=14):
        """Tubo liso por uma lista de pontos. Raio vai de r (início) a r_fim (fim), passando por r_meio."""
        r_fim = r if r_fim is None else r_fim
        n = len(pontos) - 1

        def raio(t):
            if r_meio is None:
                return r + (r_fim - r) * t
            return (r + (r_meio - r) * t * 2) if t < 0.5 else (r_meio + (r_fim - r_meio) * (t - 0.5) * 2)

        for i in range(n):
            self.capsula(pontos[i], pontos[i + 1], raio(i / n), raio((i + 1) / n), mat, aneis=3, lados=lados)

    def toro(self, c, R, r, mat, rot=Matrix(), seg=32, lados=12):
        bm, mi = self.bm, self._mi(mat)
        m = Matrix.Translation(Vector(c)) @ rot
        vs = []
        for i in range(seg):
            a = math.tau * i / seg
            vs.append([bm.verts.new(m @ Vector(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a),
                                                r * math.sin(b)))) for b in (math.tau * j / lados for j in range(lados))])
        for i in range(seg):
            for j in range(lados):
                f = bm.faces.new((vs[i][j], vs[(i + 1) % seg][j], vs[(i + 1) % seg][(j + 1) % lados], vs[i][(j + 1) % lados]))
                f.material_index = mi
                f.smooth = True

    def prisma(self, contorno, a, b, mat, eixo="z", suave=False):
        """Contorno 2D fechado extrudado ao longo de `eixo`, de a até b.
        eixo z: contorno em (x, y) | eixo x: contorno em (y, z) | eixo y: contorno em (x, z)."""
        bm, mi = self.bm, self._mi(mat)

        def p3(u, v, w):
            return {"z": (u, v, w), "x": (w, u, v), "y": (u, w, v)}[eixo]

        base = [bm.verts.new(p3(u, v, a)) for (u, v) in contorno]
        topo = [bm.verts.new(p3(u, v, b)) for (u, v) in contorno]
        n = len(contorno)
        faces = [bm.faces.new(list(reversed(base))), bm.faces.new(topo)]
        for i in range(n):
            j = (i + 1) % n
            faces.append(bm.faces.new((base[i], base[j], topo[j], topo[i])))
        for f in faces:
            f.material_index = mi
            f.smooth = suave
        return faces

    def placa(self, contorno_xz, y, espessura, mat):
        """Forma plana (boca, dente...) desenhada no plano XZ, saindo da face em -Y por `espessura`."""
        bm, mi = self.bm, self._mi(mat)
        tras = [bm.verts.new((x, y, z)) for (x, z) in contorno_xz]
        frente = [bm.verts.new((x, y - espessura, z)) for (x, z) in contorno_xz]
        n = len(contorno_xz)
        faces = [bm.faces.new(list(reversed(tras))), bm.faces.new(frente)]
        for i in range(n):
            j = (i + 1) % n
            faces.append(bm.faces.new((tras[i], tras[j], frente[j], frente[i])))
        for f in faces:
            f.material_index = mi
            f.smooth = False
        return faces

    def objeto(self, pai=None, loc=(0, 0, 0), colecao=None):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        me = bpy.data.meshes.new(self.nome)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.nome, me)
        (colecao or bpy.context.scene.collection).objects.link(ob)
        ob.parent = pai
        ob.location = loc
        return ob


def contorno_curva(pontos_centro, espessuras):
    """Contorno fechado (XZ) de uma faixa grossa ao longo de uma linha: usado pra bocas e sobrancelhas planas."""
    cima, baixo = [], []
    n = len(pontos_centro)
    for i, (x, z) in enumerate(pontos_centro):
        a = pontos_centro[max(i - 1, 0)]
        b = pontos_centro[min(i + 1, n - 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, tz) or 1.0
        nx, nz = -tz / L, tx / L
        e = espessuras[i] / 2
        cima.append((x + nx * e, z + nz * e))
        baixo.append((x - nx * e, z - nz * e))
    return cima + list(reversed(baixo))


def arco(p0, p1, curva, n=9):
    """Pontos (x, z) de p0 a p1 com `curva` de barriga no meio (positivo = pra cima)."""
    pts = []
    for i in range(n):
        t = i / (n - 1)
        pts.append((p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t + curva * (1 - (2 * t - 1) ** 2)))
    return pts


def vazio(nome, pai=None, loc=(0, 0, 0)):
    ob = bpy.data.objects.new(nome, None)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = pai
    ob.location = loc
    ob.empty_display_size = 0.03
    return ob


# ---------------------------------------------------------------- modificadores e acabamento

def chanfro(ob, largura, segmentos=3, angulo=30.0):
    """Bevel de hard-surface (skill blender-hardsurface-modeling): faces planas continuam planas."""
    for f in ob.data.polygons:
        f.use_smooth = True
    md = ob.modifiers.new("Chanfro", "BEVEL")
    md.width = largura
    md.segments = segmentos
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(angulo)
    md.use_clamp_overlap = True
    md.harden_normals = True
    md.miter_outer = "MITER_ARC"
    return md


def aplicar_modificadores(ob):
    """Congela o resultado dos modificadores na malha (pra UV/bake/exportação)."""
    if not ob.modifiers:
        return
    dg = bpy.context.evaluated_depsgraph_get()
    novo = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    antigo = ob.data
    ob.modifiers.clear()
    ob.data = novo
    novo.name = antigo.name
    if antigo.users == 0:
        bpy.data.meshes.remove(antigo)


def assar_cor(ob, res=1024, pasta="//texturas", rug=0.6, metal=0.0, nome_mat=None):
    """UV automático + bake da cor base (skills retopology-uv e texture-baking) e troca
    todos os materiais do objeto por um só, com a textura assada."""
    import bake_maps
    import uv_pack
    aplicar_modificadores(ob)
    r_uv = uv_pack.run(objects=[ob.name], method="smart", res=res, margin_px=8)
    r = bake_maps.run(low=ob.name, maps=["basecolor"], res=res, samples=4, margin_px=8, out=pasta, name=ob.name)
    caminho = next((f for f in _arquivos(r) if f.endswith("_BC.png")), None)
    if caminho is None:
        raise RuntimeError(f"bake sem arquivo: {r}")
    img = bpy.data.images.load(bpy.path.abspath(caminho) if caminho.startswith("//") else caminho, check_existing=True)
    m = bpy.data.materials.new(nome_mat or f"M_{ob.name}")
    nt = m.node_tree
    b = _principled(m)
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    ob.data.materials.clear()
    ob.data.materials.append(m)
    for p in ob.data.polygons:
        p.material_index = 0
    return {"uv": r_uv.get("ok", r_uv), "textura": caminho}


def _arquivos(r):
    """Acha caminhos de arquivo em qualquer lugar do resultado de um script de skill."""
    if isinstance(r, str):
        return [r] if r.lower().endswith(".png") else []
    if isinstance(r, dict):
        return [f for v in r.values() for f in _arquivos(v)]
    if isinstance(r, (list, tuple)):
        return [f for v in r for f in _arquivos(v)]
    return []
