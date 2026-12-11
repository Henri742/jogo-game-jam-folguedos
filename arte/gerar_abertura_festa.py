# Abertura 3D do Fuá do Boi: arraial de São João DE DIA, em diorama de papel recortado.
# Roteiro (devagar, um acontecimento por vez): o Boi dança com o chapéu de Guerreiro na cabeça; uma faísca da
# fogueira acende um foguete sem querer; a câmera segue o foguete subindo e estourando; corta pro Boi, que se
# espanta, e o chapéu cai da cabeça dele; o Boi foge derrubando a barraca; o chapéu, no chão, ganha vida;
# a Mestra se espanta e fala com ele; o Chapéu corre atrás do Boi (o Boi já sumiu: os dois não aparecem juntos).
# Recortes (PNG): godot --path . --script res://tools/recortes.gd
# Rodar:  blender --background --factory-startup --python arte/gerar_abertura_festa.py -- [--previa PASTA]
# Saída: quadros PNG em PASTA_QUADROS; depois o ffmpeg faz arte/abertura.ogv (ver o fim deste arquivo).
import bpy, json, math, os, random, sys
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RECORTES = os.path.join(AQUI, "abertura_recortes")
FPS = 24
DURACAO = 30.0
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PREVIA = args[args.index("--previa") + 1] if "--previa" in args else None
QUADROS = args[args.index("--quadros") + 1] if "--quadros" in args else os.path.join(AQUI, "abertura_quadros")
random.seed(3)

# legendas: [segundo, chave em Tema.TEXTOS, duração]; sons: [segundo, nome do Musica.sfx]
# tempos casados com a narração gravada (audio/voz/abertura_N.ogg): a fala da Mestra tem ~6 s
LEGENDAS = [[0.3, "abertura_1", 5.9], [6.3, "abertura_2", 4.1], [10.5, "abertura_3", 4.7],
            [17.4, "abertura_4", 3.4], [20.9, "abertura_5", 6.2], [27.2, "abertura_6", 2.6]]
SONS = [[6.6, "mugido_curto"], [9.4, "traco"], [10.2, "pulo"], [12.6, "crac"], [13.6, "mugido"], [14.2, "poof"], [15.3, "poof"],
        [18.4, "brilho"], [19.0, "pulo"], [20.4, "pulo"], [26.4, "pulo"], [27.0, "pulo"]]


def f(seg):
    return int(round(seg * FPS)) + 1


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.context.scene
sc.render.fps = FPS
sc.frame_start, sc.frame_end = 1, f(DURACAO)
# --de/--ate (segundos): renderiza só um trecho, por cima dos quadros que já existem
if "--de" in args:
    sc.frame_start = f(float(args[args.index("--de") + 1]))
if "--ate" in args:
    sc.frame_end = f(float(args[args.index("--ate") + 1]))
sc.render.resolution_x, sc.render.resolution_y = 1280, 592
for motor in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        sc.render.engine = motor
        break
    except TypeError:
        pass
sc.eevee.taa_render_samples = 16
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "None"


# ------------------------------------------------------------------ materiais

def mat_cor(nome, cor, emite=0.0, rug=0.8):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Roughness"].default_value = rug
    if emite:
        b.inputs["Emission Color"].default_value = (*cor, 1)
        b.inputs["Emission Strength"].default_value = emite
    return m


def mat_recorte(arquivo, brilho=0.35):
    m = bpy.data.materials.new(arquivo)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(RECORTES, arquivo + ".png"))
    tex.interpolation = "Cubic"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(tex.outputs["Color"], b.inputs["Emission Color"])  # papel pintado aparece mesmo à noite
    b.inputs["Emission Strength"].default_value = brilho
    nt.links.new(tex.outputs["Alpha"], b.inputs["Alpha"])
    b.inputs["Roughness"].default_value = 0.9
    if hasattr(m, "surface_render_method"):
        m.surface_render_method = "DITHERED"
    else:
        m.blend_method = "CLIP"
    return m, tex.image.size[:]


def recorte(arquivo, altura, pos, brilho=0.35, nome=None):
    """Plano em pé (virado pra câmera, -Y), base no chão, com o PNG recortado."""
    m, (w, h) = mat_recorte(arquivo, brilho)
    larg = altura * w / h
    bpy.ops.mesh.primitive_plane_add(size=1)
    o = bpy.context.object
    o.name = nome or arquivo
    for v in o.data.vertices:  # de pé, com a origem no pé
        x, y = v.co.x, v.co.y
        v.co = Vector((x * larg, 0, (y + 0.5) * altura))
    o.location = pos
    o.data.materials.append(m)
    sol = o.modifiers.new("papel", "SOLIDIFY")  # papelão: um pouquinho de espessura
    sol.thickness = 0.015
    return o


def chave(o, quadro, **props):
    for k, v in props.items():
        setattr(o, k, v)
        o.keyframe_insert(k, frame=quadro)


def driver(o, caminho, indice, expr):
    d = o.driver_add(caminho, indice).driver
    d.type = "SCRIPTED"
    d.expression = expr


# ------------------------------------------------------------------ céu, chão e luzes

mundo = bpy.data.worlds.new("dia")
sc.world = mundo
mundo.use_nodes = True
bg = mundo.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.55, 0.78, 0.98, 1)
bg.inputs["Strength"].default_value = 1.0

bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 20, 0))
chao = bpy.context.object
chao.data.materials.append(mat_cor("terreiro", (0.32, 0.19, 0.1)))

bpy.ops.mesh.primitive_uv_sphere_add(radius=3.0, location=(16, 60, 24))
sol_ceu = bpy.context.object
sol_ceu.data.materials.append(mat_cor("sol", (1.0, 0.85, 0.3), emite=4.0))
ceu = mat_cor("nuvem", (1, 1, 1), emite=0.6)
for i in range(9):  # nuvens de papel
    bpy.ops.mesh.primitive_uv_sphere_add(radius=random.uniform(2.0, 3.5), location=(random.uniform(-40, 40), 62, random.uniform(14, 30)))
    bpy.context.object.scale = (2.2, 0.3, 0.8)
    bpy.context.object.data.materials.append(ceu)

bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-25)))
luar = bpy.context.object
luar.data.energy = 3.5
luar.data.color = (1.0, 0.95, 0.85)

# fogueira: recorte + luz alaranjada que tremula
fogo = recorte("fogueira", 1.5, (0.2, 7.0, 0), brilho=1.4)
bpy.ops.object.light_add(type="POINT", location=(0.2, 6.6, 1.0))
luz_fogo = bpy.context.object
luz_fogo.data.color = (1.0, 0.55, 0.2)
luz_fogo.data.shadow_soft_size = 0.6
driver(luz_fogo.data, "energy", -1, "200 + 60*sin(frame*0.9) + 40*sin(frame*2.3)")
driver(fogo, "scale", 2, "1 + 0.05*sin(frame*1.7)")

# ------------------------------------------------------------------ arraial

cores_fita = [(0.91, 0.15, 0.17), (0.11, 0.44, 0.85), (0.97, 0.76, 0.1), (0.11, 0.6, 0.3), (0.93, 0.35, 0.6), (0.98, 0.5, 0.1)]
mats_fita = [mat_cor("fita%d" % i, c, emite=0.25) for i, c in enumerate(cores_fita)]
lampada = mat_cor("lampada", (1.0, 0.85, 0.45), emite=18.0)
madeira = mat_cor("madeira", (0.4, 0.25, 0.13))


def barraca(x, y, nome):
    """Barraca de palha 3D: balcão, quatro paus e telhado de duas águas listrado."""
    raiz = bpy.data.objects.new(nome, None)
    sc.collection.objects.link(raiz)
    raiz.location = (x, y, 0)
    pecas = []
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.5))
    balcao = bpy.context.object
    balcao.scale = (2.4, 1.0, 1.0)
    balcao.data.materials.append(mats_fita[1])
    pecas.append(balcao)
    for sx in (-1.1, 1.1):
        bpy.ops.mesh.primitive_cylinder_add(radius=0.06, depth=2.2, location=(sx, 0, 1.1))
        bpy.context.object.data.materials.append(madeira)
        pecas.append(bpy.context.object)
    for lado in (-1, 1):
        for k in range(4):  # telhado listrado em quatro faixas
            bpy.ops.mesh.primitive_cube_add(size=1, location=(-0.9 + k * 0.6, lado * 0.42, 2.4))
            t = bpy.context.object
            t.scale = (0.6, 0.95, 0.05)
            t.rotation_euler = (math.radians(-32 * lado), 0, 0)
            t.data.materials.append(mats_fita[0] if k % 2 == 0 else mat_cor("palha", (0.95, 0.88, 0.7)))
            pecas.append(t)
    for p in pecas:
        p.parent = raiz
    return raiz


barraca(-6.5, 9.0, "barraca_esq")
barraca(7.5, 11.0, "barraca_fundo")
barraca_cai = barraca(6.0, 4.4, "barraca_cai")  # a que o Boi derruba

for x, y in [(-12, 16), (-8.5, 19), (11, 18), (14.5, 15), (-15, 12)]:
    c = recorte("coqueiro", random.uniform(5.0, 6.5), (x, y, 0), brilho=0.15)
    driver(c, "rotation_euler", 1, "0.03*sin(frame*0.05 + %f)" % x)

# varais de bandeirola com lampadinhas, balançando no vento
varais = []
for k, (y, z) in enumerate([(3.0, 4.6), (6.0, 5.0), (9.5, 5.4)]):
    raiz = bpy.data.objects.new("varal%d" % k, None)
    sc.collection.objects.link(raiz)
    raiz.location = (0, y, z)
    for i in range(41):
        x = -14 + i * 0.7
        cai = -0.9 * (1 - (x / 14.0) ** 2)  # barriga do cordão
        bpy.ops.mesh.primitive_plane_add(size=1, location=(x, 0, cai - 0.25))
        b = bpy.context.object
        b.data.vertices[0].co = Vector((-0.28, 0, 0.25))
        b.data.vertices[1].co = Vector((0.28, 0, 0.25))
        b.data.vertices[2].co = Vector((0, 0, -0.3))
        b.data.vertices[3].co = Vector((0, 0, -0.3))
        b.data.materials.append(mats_fita[(i + k) % len(mats_fita)])
        b.parent = raiz
        driver(b, "rotation_euler", 0, "0.35*sin(frame*0.12 + %f)" % (i * 0.7 + k))
        if i % 3 == 0:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(x + 0.35, 0, cai + 0.02))
            bpy.context.object.data.materials.append(lampada)
            bpy.context.object.parent = raiz
    varais.append(raiz)
varal_cai = varais[1]

# ------------------------------------------------------------------ personagens

mestra = recorte("pastorinha_mestra", 1.5, (-3.6, 5.0, 0))
contra = recorte("pastorinha_contra", 1.5, (-5.2, 5.6, 0))
for i, p in enumerate((mestra, contra)):
    driver(p, "location", 2, "abs(sin(frame*0.2 + %d))*0.18" % (i * 2))
    driver(p, "rotation_euler", 1, "0.08*sin(frame*0.2 + %d)" % (i * 2))


def oval(nome, cor, y, esc):
    bpy.ops.mesh.primitive_circle_add(vertices=24, radius=0.5, fill_type="NGON")
    o = bpy.context.object
    o.name = nome
    for v in o.data.vertices:  # em pé, virado pra câmera
        v.co = Vector((v.co.x * esc, 0, v.co.y * esc))
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = cor
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs[0], out.inputs[0])
    o.data.materials.append(m)
    o.location.y = y
    return o


# boca da Mestra falando: oval escuro com contorno em cima do sorriso do recorte (centro do rosto, 0,94 m),
# preso no plano dela (acompanha o pulinho e o balanço); abre e fecha só durante a fala (abertura_5)
boca = bpy.data.objects.new("boca_mestra", None)
bpy.context.collection.objects.link(boca)
boca.parent = mestra
boca.location = (0.0, -0.03, 0.94)
for o in (oval("boca_dentro", (0.33, 0.05, 0.07, 1), 0.0, 1.0), oval("boca_contorno", (0.03, 0.02, 0.02, 1), 0.006, 1.25)):
    o.parent = boca
FALA = (20.95, 27.0)
chave(boca, f(FALA[0]) - 1, scale=(0, 0, 0))
abre = [1.0, 0.45, 0.8, 0.25, 0.9, 0.55, 0.3, 1.0, 0.6]
q = f(FALA[0])
k = 0
while q < f(FALA[1]):
    chave(boca, q, scale=(0.12, 1, 0.07 * abre[k % len(abre)]))
    q += 3
    k += 1
chave(boca, f(FALA[1]), scale=(0, 0, 0))
for fc in boca.animation_data.action.fcurves if hasattr(boca.animation_data.action, "fcurves") else []:
    for kp in fc.keyframe_points:
        kp.interpolation = "CONSTANT"

# o chapéu de Guerreiro: primeiro só o chapéu (na cabeça do Boi), depois o Chapéu vivo
chapeu_parado = recorte("chapeu_parado", 0.42, (0, 0, 0), nome="chapeu_parado")  # só a copa vermelha
chapeu = recorte("chapeu", 1.25, (0.4, 3.0, 0), nome="chapeu")
chapeu_susto = recorte("chapeu_susto", 1.25, (0.4, 3.0, 0), nome="chapeu_susto")
boi = recorte("boi", 1.5, (1.8, 4.6, 0), nome="boi")
boi_susto = recorte("boi_susto", 1.5, (1.8, 4.6, 0), nome="boi_susto")

# alvo da câmera
alvo = bpy.data.objects.new("alvo", None)
sc.collection.objects.link(alvo)
bpy.ops.object.camera_add()
cam = bpy.context.object
sc.camera = cam
cam.data.lens = 35
cam.data.dof.use_dof = True
cam.data.dof.focus_object = alvo
cam.data.dof.aperture_fstop = 2.8
tr = cam.constraints.new("TRACK_TO")
tr.target = alvo
tr.track_axis = "TRACK_NEGATIVE_Z"
tr.up_axis = "UP_Y"

# ------------------------------------------------------------------ animação

def mostra(o, seg, sim):
    chave(o, f(seg), hide_render=not sim, hide_viewport=not sim)


# câmera: [segundo, posição, pra onde olha]; cortes secos marcados em CORTES
CAM = [
    (0.0, (0, -16, 6.0), (0, 8, 2.0)),            # o arraial de dia
    (4.6, (0.6, -4.5, 2.2), (1.8, 4.6, 1.3)),     # o Boi dançando com o chapéu
    (8.6, (0.6, -4.0, 2.0), (1.8, 4.6, 1.3)),
    (8.7, (-1.5, 1.6, 1.0), (0.2, 6.6, 0.5)),     # CORTE: a fogueira e o foguete do lado
    (10.4, (-1.5, 1.6, 1.0), (0.4, 6.6, 0.6)),
    (12.6, (-3.0, -2.0, 3.0), (0.9, 7.0, 7.5)),   # segue o foguete subindo até estourar
    (13.4, (-3.0, -2.0, 3.0), (0.9, 7.0, 7.5)),
    (13.5, (0.8, -2.8, 1.7), (1.6, 4.4, 1.3)),    # CORTE: o Boi se espanta e o chapéu cai
    (15.8, (3.5, -3.0, 1.8), (7.0, 4.6, 1.0)),    # o Boi foge
    (16.6, (3.5, -3.0, 1.8), (9.0, 4.6, 1.0)),
    (16.7, (0.5, -0.6, 0.7), (0.4, 3.0, 0.4)),     # CORTE: o chapéu caído no chão
    (20.8, (0.4, -1.6, 1.0), (0.4, 3.0, 0.6)),
    (21.0, (-0.6, -1.5, 1.3), (-0.4, 3.4, 0.8)),  # a Mestra chega e fala com ele
    (25.8, (-0.6, -1.5, 1.3), (-0.2, 3.4, 0.8)),
    (29.8, (6.0, -4.0, 1.6), (9.0, 3.4, 0.8)),    # o Chapéu vai embora atrás do Boi
]
CORTES = [8.6, 13.4, 16.6]
for seg, pos, olho in CAM:
    chave(cam, f(seg), location=pos)
    chave(alvo, f(seg), location=olho)
for o in (cam, alvo):
    acao = o.animation_data.action
    for fc in getattr(acao, "fcurves", []):
        for kp in fc.keyframe_points:
            if any(abs(kp.co.x - f(c)) < 1 for c in CORTES):
                kp.interpolation = "CONSTANT"

# o chapéu na cabeça do Boi (filho dele) enquanto ele dança
chapeu_parado.parent = boi
chave(chapeu_parado, 1, location=(0.58, -0.03, 1.2), rotation_euler=(0, 0, 0))
mostra(chapeu, 1, False)
mostra(chapeu_susto, 1, False)
mostra(boi_susto, 1, False)
for q in range(1, f(13.5), 3):
    t = q / FPS
    chave(boi, q, location=(1.8 + math.sin(t * 1.5) * 0.35, 4.6, abs(math.sin(t * 4.2)) * 0.28),
          rotation_euler=(0, math.sin(t * 4.2) * 0.1, 0))

# o foguete encostado perto da fogueira: a faísca acende o pavio sem querer e ele sobe torto
bpy.ops.mesh.primitive_cylinder_add(radius=0.06, depth=0.45, location=(0.9, 6.6, 0.25))
foguete = bpy.context.object
foguete.data.materials.append(mat_cor("foguete", (0.85, 0.15, 0.15)))
chave(foguete, 1, location=(0.9, 6.6, 0.25), rotation_euler=(0, math.radians(-25), 0))
chave(foguete, f(10.2), location=(0.9, 6.6, 0.25), rotation_euler=(0, math.radians(-25), 0))
chave(foguete, f(11.4), location=(0.6, 6.9, 4.0), rotation_euler=(0, math.radians(-8), 0))
chave(foguete, f(12.6), location=(0.9, 7.0, 7.5), rotation_euler=(0, math.radians(10), 0))
chave(foguete, f(12.65), scale=(1, 1, 1))
chave(foguete, f(12.7), scale=(0, 0, 0))
faisca = mat_cor("faisca", (1, 0.75, 0.3), emite=25.0)
bpy.ops.mesh.primitive_ico_sphere_add(radius=0.08, subdivisions=1, location=(0.6, 6.6, 0.1))
pavio = bpy.context.object  # faísca que pula da fogueira pro pavio
pavio.data.materials.append(faisca)
chave(pavio, f(9.2), location=(0.25, 6.9, 0.9), scale=(0, 0, 0))
chave(pavio, f(9.3), scale=(1, 1, 1))
chave(pavio, f(10.1), location=(0.95, 6.6, 0.3), scale=(1, 1, 1))
chave(pavio, f(10.2), scale=(0, 0, 0))
for k in range(18):  # rastro de fogo do foguete subindo
    bpy.ops.mesh.primitive_ico_sphere_add(radius=0.07, subdivisions=1)
    r = bpy.context.object
    r.data.materials.append(faisca)
    t0 = 10.2 + k * 0.13
    chave(r, f(t0) - 1, scale=(0, 0, 0), location=(0.9, 6.6, 0.25))
    pos = Vector((0.9 - 0.3 * min(1, (t0 - 10.2) / 1.2), 6.8, 0.25 + (t0 - 10.2) * 3.1))
    chave(r, f(t0), scale=(1, 1, 1), location=pos)
    chave(r, f(t0 + 0.5), scale=(0, 0, 0), location=pos - Vector((0, 0, 0.4)))
for i in range(40):  # estouro colorido
    bpy.ops.mesh.primitive_ico_sphere_add(radius=0.1, subdivisions=1, location=(0.9, 7.0, 7.5))
    fa = bpy.context.object
    fa.data.materials.append(mats_fita[i % len(mats_fita)] if i % 2 else lampada)
    d = Vector((random.uniform(-1, 1), random.uniform(-0.4, 0.4), random.uniform(-1, 1))).normalized() * random.uniform(2.0, 3.2)
    chave(fa, f(12.6), scale=(0, 0, 0), location=(0.9, 7.0, 7.5))
    chave(fa, f(12.7), scale=(1, 1, 1))
    chave(fa, f(13.9), location=Vector((0.9, 7.0, 7.5)) + d - Vector((0, 0, 0.8)), scale=(0.4, 0.4, 0.4))
    chave(fa, f(14.3), scale=(0, 0, 0))
bpy.ops.object.light_add(type="POINT", location=(0.9, 6.5, 7.0))
clarao = bpy.context.object
clarao.data.color = (1, 0.8, 0.5)
chave(clarao.data, f(12.6), energy=0.0)
chave(clarao.data, f(12.7), energy=6000.0)
chave(clarao.data, f(13.6), energy=0.0)

# o Boi se espanta: troca pra cara de susto, pula, e o chapéu voa da cabeça e cai no chão
mostra(boi, 0, True)
mostra(chapeu_parado, 0, True)
for o, sim in ((boi, False), (boi_susto, True)):
    mostra(o, 13.5, sim)
chave(boi_susto, f(13.5), location=(1.8, 4.6, 0), rotation_euler=(0, 0, 0))
chave(boi_susto, f(13.9), location=(1.9, 4.6, 0.6), rotation_euler=(0, -0.35, 0))
chave(boi_susto, f(14.3), location=(2.2, 4.6, 0), rotation_euler=(0, 0, 0))
for q in range(f(14.3), f(16.6), 2):
    k = (q - f(14.3)) / (f(16.6) - f(14.3))
    chave(boi_susto, q, location=(2.2 + k * 14.0, 4.6, abs(math.sin(k * 16)) * 0.45),
          rotation_euler=(0, math.sin(k * 16) * 0.18, 0))
mostra(boi_susto, 16.6, False)  # sumiu: daqui pra frente o Boi não aparece mais
chave(chapeu_parado, f(13.5), location=(0.58, -0.03, 1.2), rotation_euler=(0, 0, 0))
chapeu_parado.keyframe_insert("location", frame=f(13.5))
# o chapéu sai do Boi (vira objeto solto no mundo) e cai rodando até o chão
solto = recorte("chapeu_parado", 0.42, (1.9, 4.6, 1.4), nome="chapeu_solto")
mostra(solto, 1, False)
mostra(chapeu_parado, 13.6, False)
mostra(solto, 13.6, True)
chave(solto, f(13.6), location=(2.0, 4.6, 1.5), rotation_euler=(0, 0, 0))
chave(solto, f(14.0), location=(1.4, 4.0, 1.9), rotation_euler=(0, math.radians(-140), 0))
chave(solto, f(14.6), location=(0.6, 3.3, 0.6), rotation_euler=(0, math.radians(-320), 0))
chave(solto, f(14.8), location=(0.4, 3.0, 0.0), rotation_euler=(0, math.radians(-360), 0))
chave(solto, f(14.95), location=(0.4, 3.0, 0.12))
chave(solto, f(15.1), location=(0.4, 3.0, 0.0))
# a barraca e o varal da frente vão ao chão quando ele passa
chave(barraca_cai, f(15.0), rotation_euler=(0, 0, 0), location=(6.0, 4.4, 0))
chave(barraca_cai, f(15.7), rotation_euler=(math.radians(-8), math.radians(78), 0), location=(6.4, 4.2, 0.2))
chave(varal_cai, f(15.7), location=(0, 6.0, 5.0))
chave(varal_cai, f(16.4), location=(0, 6.0, 2.2), rotation_euler=(0, math.radians(9), 0))

# o chapéu caído treme... e ganha vida (troca pro Chapéu de olhos abertos, num pulinho)
for q, dx in ((f(17.0), 0.0), (f(17.2), 0.05), (f(17.4), -0.05), (f(17.6), 0.05), (f(17.8), 0.0)):
    chave(solto, q, location=(0.4 + dx, 3.0, 0.0))
chave(solto, f(18.3), scale=(1, 1, 1))
chave(solto, f(18.45), scale=(1.25, 1.25, 0.8))
mostra(solto, 18.5, False)
mostra(chapeu_susto, 18.5, True)
chave(chapeu_susto, f(18.5), location=(0.4, 3.0, 0.0))
chave(chapeu_susto, f(18.8), location=(0.4, 3.0, 0.5))
chave(chapeu_susto, f(19.1), location=(0.4, 3.0, 0.0))
mostra(chapeu_susto, 20.2, False)
mostra(chapeu, 20.2, True)
chave(chapeu, f(20.2), location=(0.4, 3.0, 0.0))
chave(chapeu, f(20.5), location=(0.4, 3.0, 0.35))
chave(chapeu, f(20.8), location=(0.4, 3.0, 0.0))
chave(chapeu, f(26.2), location=(0.4, 3.0, 0.0))
for q in range(f(26.4), f(29.8), 2):  # corre atrás do Boi
    k = (q - f(26.4)) / (f(29.8) - f(26.4))
    chave(chapeu, q, location=(0.4 + k * 12.0, 3.0 + k * 0.8, abs(math.sin(k * 14)) * 0.4))

# a Mestra chega, leva um susto (pula pra trás) e fala com o Chapéu
chave(mestra, f(19.5), location=(-3.6, 5.0, 0))
chave(mestra, f(20.6), location=(-1.2, 3.4, 0))
chave(mestra, f(21.0), location=(-1.6, 3.5, 0.5))
chave(mestra, f(21.3), location=(-1.8, 3.5, 0))

# ------------------------------------------------------------------ deixas pro Godot e render

with open(os.path.join(AQUI, "abertura_tempos.json"), "w", encoding="utf-8") as arq:
    json.dump({"duracao": DURACAO, "fps": FPS, "legendas": LEGENDAS, "sons": SONS}, arq, indent=1)

if PREVIA:
    os.makedirs(PREVIA, exist_ok=True)
    sc.render.image_settings.file_format = "PNG"
    for seg in (2.0, 6.0, 9.8, 12.0, 13.9, 15.2, 17.5, 19.0, 22.0, 28.0):
        sc.frame_set(f(seg))
        sc.render.filepath = os.path.join(PREVIA, "previa_%04.1f.png" % seg)
        bpy.ops.render.render(write_still=True)
else:
    os.makedirs(QUADROS, exist_ok=True)
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.join(QUADROS, "")
    bpy.ops.render.render(animation=True)
# ffmpeg -y -framerate 24 -i QUADROS/%04d.png -vf "fade=out:st=29.4:d=0.6:color=white" -c:v libtheora -q:v 8 arte/abertura.ogv
