# Abertura 3D do Fuá do Boi: arraial de São João à noite, em diorama de papel recortado.
# O Boi dança no terreiro, um foguete estoura, ele se espanta e foge derrubando a barraca;
# a Pastorinha manda o Chapéu atrás dele.
# Recortes (PNG): godot --path . --script res://tools/recortes.gd
# Rodar:  blender --background --factory-startup --python arte/gerar_abertura_festa.py -- [--previa PASTA]
# Saída: quadros PNG em PASTA_QUADROS; depois o ffmpeg faz arte/abertura.ogv (ver o fim deste arquivo).
import bpy, json, math, os, random, sys
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RECORTES = os.path.join(AQUI, "abertura_recortes")
FPS = 24
DURACAO = 22.0
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PREVIA = args[args.index("--previa") + 1] if "--previa" in args else None
QUADROS = args[args.index("--quadros") + 1] if "--quadros" in args else os.path.join(AQUI, "abertura_quadros")
random.seed(3)

# legendas: [segundo, chave em Tema.TEXTOS, duração]; sons: [segundo, nome do Musica.sfx]
LEGENDAS = [[0.4, "abertura_1", 4.4], [5.0, "abertura_2", 3.9], [9.3, "abertura_3", 3.6],
            [13.6, "abertura_4", 4.4], [18.2, "abertura_5", 3.4]]
SONS = [[9.0, "pulo"], [10.0, "crac"], [10.25, "mugido"], [11.7, "poof"], [12.5, "poof"], [18.7, "pulo"], [19.4, "pulo"]]


def f(seg):
    return int(round(seg * FPS)) + 1


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.context.scene
sc.render.fps = FPS
sc.frame_start, sc.frame_end = 1, f(DURACAO)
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

mundo = bpy.data.worlds.new("noite")
sc.world = mundo
mundo.use_nodes = True
bg = mundo.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.012, 0.02, 0.07, 1)
bg.inputs["Strength"].default_value = 1.0

bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 20, 0))
chao = bpy.context.object
chao.data.materials.append(mat_cor("terreiro", (0.32, 0.19, 0.1)))

bpy.ops.mesh.primitive_uv_sphere_add(radius=3.0, location=(16, 60, 22))
lua = bpy.context.object
lua.data.materials.append(mat_cor("lua", (1.0, 0.95, 0.78), emite=6.0))
estrela = mat_cor("estrela", (1, 1, 0.9), emite=12.0)
for i in range(160):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=random.uniform(0.05, 0.14), subdivisions=1,
                                          location=(random.uniform(-60, 60), 62, random.uniform(6, 42)))
    bpy.context.object.data.materials.append(estrela)

bpy.ops.object.light_add(type="SUN", rotation=(math.radians(60), 0, math.radians(-25)))
luar = bpy.context.object
luar.data.energy = 0.6
luar.data.color = (0.6, 0.7, 1.0)

# fogueira: recorte + luz alaranjada que tremula
fogo = recorte("fogueira", 1.5, (0.2, 7.0, 0), brilho=1.4)
bpy.ops.object.light_add(type="POINT", location=(0.2, 6.6, 1.0))
luz_fogo = bpy.context.object
luz_fogo.data.color = (1.0, 0.55, 0.2)
luz_fogo.data.shadow_soft_size = 0.6
driver(luz_fogo.data, "energy", -1, "900 + 250*sin(frame*0.9) + 150*sin(frame*2.3)")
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

chapeu = recorte("chapeu", 1.25, (-1.6, 3.2, 0), nome="chapeu")
chapeu_susto = recorte("chapeu_susto", 1.25, (-1.6, 3.2, 0), nome="chapeu_susto")
boi = recorte("boi", 1.5, (1.8, 4.6, 0), nome="boi")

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

# câmera: chega no arraial, aproxima do Boi, segue a fuga, volta no Chapéu, abre pro caminho
for seg, pos, olho in [
        (0.0, (0, -16, 6.0), (0, 8, 2.0)),
        (4.8, (-0.5, -7.5, 2.6), (0, 6, 1.4)),
        (8.8, (1.2, -1.6, 1.4), (1.8, 4.6, 0.9)),
        (10.4, (2.0, -2.4, 1.8), (2.6, 4.6, 1.2)),
        (12.8, (7.0, -4.5, 2.2), (11.0, 4.4, 1.0)),
        (13.6, (-1.6, -0.4, 1.1), (-1.6, 3.2, 0.8)),
        (18.0, (-1.4, -0.9, 1.2), (-1.4, 3.2, 0.8)),
        (21.8, (3.0, -12.0, 4.5), (8.0, 6.0, 1.5))]:
    chave(cam, f(seg), location=pos)
    chave(alvo, f(seg), location=olho)
for o in (cam, alvo):  # corte seco do Boi pro Chapéu: sem deslizar entre 12.8 e 13.6
    for fc in o.animation_data.action.fcurves if hasattr(o.animation_data.action, "fcurves") else []:
        for kp in fc.keyframe_points:
            if abs(kp.co.x - f(12.8)) < 1:
                kp.interpolation = "CONSTANT"

# Chapéu e Boi dançando no terreiro (0-9 s)
for q in range(1, f(9.0), 3):
    t = q / FPS
    chave(chapeu, q, location=(-1.6, 3.2, abs(math.sin(t * 5.0)) * 0.22))
    chave(boi, q, location=(1.8 + math.sin(t * 1.5) * 0.4, 4.6, abs(math.sin(t * 4.2)) * 0.3),
          rotation_euler=(0, math.sin(t * 4.2) * 0.12, 0))
# foguete sobe e estoura
bpy.ops.mesh.primitive_cylinder_add(radius=0.05, depth=0.4, location=(4.5, 7.5, 0.3))
foguete = bpy.context.object
foguete.data.materials.append(mat_cor("foguete", (1, 0.7, 0.3), emite=30.0))
chave(foguete, f(8.9), location=(4.5, 7.5, 0.3), scale=(1, 1, 1))
chave(foguete, f(9.9), location=(3.4, 6.5, 7.5), scale=(1, 1, 1))
chave(foguete, f(10.0), scale=(0, 0, 0))
for i in range(36):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=0.09, subdivisions=1, location=(3.4, 6.5, 7.5))
    fa = bpy.context.object
    fa.data.materials.append(mats_fita[i % len(mats_fita)] if i % 2 else lampada)
    d = Vector((random.uniform(-1, 1), random.uniform(-0.4, 0.4), random.uniform(-1, 1))).normalized() * random.uniform(1.8, 3.0)
    chave(fa, f(9.95), scale=(0, 0, 0), location=(3.4, 6.5, 7.5))
    chave(fa, f(10.0), scale=(1, 1, 1))
    chave(fa, f(11.2), location=Vector((3.4, 6.5, 7.5)) + d - Vector((0, 0, 0.8)), scale=(0.4, 0.4, 0.4))
    chave(fa, f(11.6), scale=(0, 0, 0))
bpy.ops.object.light_add(type="POINT", location=(3.4, 6.0, 7.0))
clarao = bpy.context.object
clarao.data.color = (1, 0.8, 0.5)
chave(clarao.data, f(9.95), energy=0.0)
chave(clarao.data, f(10.05), energy=12000.0)
chave(clarao.data, f(11.0), energy=0.0)

# o Boi se espanta (pulo) e dispara pra direita, aos pinotes
chave(boi, f(9.0), location=(1.8, 4.6, 0), rotation_euler=(0, 0, 0))
chave(boi, f(10.1), location=(1.8, 4.6, 0))
chave(boi, f(10.45), location=(1.9, 4.6, 1.1), rotation_euler=(0, -0.35, 0))
chave(boi, f(10.8), location=(2.2, 4.6, 0), rotation_euler=(0, 0, 0))
for q in range(f(10.8), f(13.4), 2):
    k = (q - f(10.8)) / (f(13.4) - f(10.8))
    chave(boi, q, location=(2.2 + k * 14.0, 4.6, abs(math.sin(k * 18)) * 0.45),
          rotation_euler=(0, math.sin(k * 18) * 0.18, 0))
# a barraca e o varal da frente vão ao chão quando ele passa
chave(barraca_cai, f(11.6), rotation_euler=(0, 0, 0), location=(6.0, 4.4, 0))
chave(barraca_cai, f(12.3), rotation_euler=(math.radians(-8), math.radians(78), 0), location=(6.4, 4.2, 0.2))
chave(varal_cai, f(12.3), location=(0, 6.0, 5.0))
chave(varal_cai, f(13.0), location=(0, 6.0, 2.2), rotation_euler=(0, math.radians(9), 0))

# Chapéu: susto, ouve a Pastorinha, e corre atrás do Boi
chave(chapeu, f(9.9), hide_render=False, hide_viewport=False)
chave(chapeu, f(10.0), hide_render=True, hide_viewport=True)
chave(chapeu_susto, 1, hide_render=True, hide_viewport=True)
chave(chapeu_susto, f(10.0), hide_render=False, hide_viewport=False)
chave(chapeu_susto, f(17.9), hide_render=False, hide_viewport=False)
chave(chapeu_susto, f(18.0), hide_render=True, hide_viewport=True)
chave(chapeu, f(18.0), hide_render=False, hide_viewport=False, location=(-1.6, 3.2, 0))
chave(chapeu_susto, f(10.0), location=(-1.6, 3.2, 0))
chave(chapeu_susto, f(10.3), location=(-1.6, 3.2, 0.5))
chave(chapeu_susto, f(10.6), location=(-1.6, 3.2, 0))
for q in range(f(18.6), f(21.8), 2):
    k = (q - f(18.6)) / (f(21.8) - f(18.6))
    chave(chapeu, q, location=(-1.6 + k * 16.0, 3.2 + k * 1.5, abs(math.sin(k * 16)) * 0.4))
# a Mestra vem pra perto pra falar com ele
chave(mestra, f(13.4), location=(-3.6, 5.0, 0))
chave(mestra, f(14.2), location=(-2.6, 3.6, 0))

# ------------------------------------------------------------------ deixas pro Godot e render

with open(os.path.join(AQUI, "abertura_tempos.json"), "w", encoding="utf-8") as arq:
    json.dump({"duracao": DURACAO, "fps": FPS, "legendas": LEGENDAS, "sons": SONS}, arq, indent=1)

if PREVIA:
    os.makedirs(PREVIA, exist_ok=True)
    sc.render.image_settings.file_format = "PNG"
    for seg in (2.0, 7.5, 10.1, 11.9, 15.0, 20.0):
        sc.frame_set(f(seg))
        sc.render.filepath = os.path.join(PREVIA, "previa_%04.1f.png" % seg)
        bpy.ops.render.render(write_still=True)
else:
    os.makedirs(QUADROS, exist_ok=True)
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.join(QUADROS, "")
    bpy.ops.render.render(animation=True)
# ffmpeg -y -framerate 24 -i QUADROS/%04d.png -vf "fade=out:st=21.4:d=0.6:color=white" -c:v libtheora -q:v 8 arte/abertura.ogv
