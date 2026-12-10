# Móveis CC0 do Blend Swap -> arte/moveis.blend (só a geometria, com materiais lisos nossos).
# As texturas dos arquivos originais ficam de fora (umas vêm de bancos de imagem de licença incerta).
# Licenças e autores: arte/LICENCAS_MODELOS.txt
#
#   blender --background --factory-startup --disable-autoexec --python arte/importar_moveis.py -- PASTA
#   PASTA = onde estão warm_bedroom/cuarto-blanco.blend, desk/pcraven_desk.blend e wooden_chair/Wooden Chair.blend
#
# Cada móvel vira uma malha só, com a base no chão (z = 0), centrada em x/y e com a frente pra -Y.

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
PASTA = sys.argv[sys.argv.index("--") + 1]

# nome: (arquivo, objetos, giro em z pra frente ficar em -Y, cores por material original)
MOVEIS = {
    "m_cama": ("warm_bedroom/cuarto-blanco.blend",
               ["colcha", "Cylinder", "Cylinder.001", "Cylinder.002", "Cube.003", "Cube.011", "Cube.012"], None,
               {"Material": (0.93, 0.91, 0.86), "Material.010": (0.42, 0.56, 0.86), "Material.012": (0.95, 0.96, 0.98),
                "Material.027": (0.97, 0.97, 0.95), "Material.030": (0.97, 0.85, 0.55), "Material.031": (0.6, 0.8, 0.65),
                "Material.032": (0.92, 0.92, 0.9), "Material.033": (0.92, 0.8, 0.5), "Material.034": (0.55, 0.75, 0.6)}),
    "m_criado": ("warm_bedroom/cuarto-blanco.blend",
                 ["Cube.002", "Cube.005", "Circle", "Circle.001", "Circle.002", "Cylinder.007", "Cylinder.008"], None,
                 {"Material.019": (0.74, 0.55, 0.36), "Material.007": (0.66, 0.48, 0.3), "Material.018": (0.85, 0.85, 0.82),
                  "Material.020": (0.95, 0.88, 0.7), "Material.021": (0.6, 0.6, 0.62), "Material.022": (0.6, 0.6, 0.62)}),
    "m_mesa": ("desk/pcraven_desk.blend", ["Desk", "Handle - bottom", "Handle - middle", "Handle - top"], None,
               {"Wood.001": (0.8, 0.62, 0.42), "Brass.001": (0.86, 0.72, 0.35), "Brass.002": (0.86, 0.72, 0.35),
                "Brass.003": (0.86, 0.72, 0.35)}),
    "m_cadeira": ("wooden_chair/Wooden Chair.blend", ["chair", "pillow"], None,
                  {"wood": (0.66, 0.46, 0.3), "screw": (0.6, 0.6, 0.62), "screw_in": (0.4, 0.4, 0.42),
                   "pillow": (0.95, 0.72, 0.3)}),
}
CINZA = (0.7, 0.7, 0.7)


def material(nome, cor):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Roughness"].default_value = 0.7
    m.diffuse_color = (*cor, 1)
    return m


def carregar(arquivo, nomes):
    with bpy.data.libraries.load(os.path.join(PASTA, arquivo), link=False) as (de, para):
        para.objects = [n for n in de.objects if n in nomes]
    obs = [o for o in para.objects if o is not None]
    for o in obs:
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    for o in obs:  # sem pai pra não depender dele, mas no mesmo lugar do mundo
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        for md in o.modifiers:
            if md.type == "SUBSURF":
                md.levels = min(md.levels, 1)  # a cadeira vinha com 200 mil vértices
    return obs


def juntar(nome, obs, cores):
    """Malha nova com a geometria avaliada (modificadores aplicados) de todos, no espaço do mundo."""
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    mats = []
    for o in obs:
        ev = o.evaluated_get(dg)
        me = bpy.data.meshes.new_from_object(ev)
        me.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0:
            me.flip_normals()
        base = len(mats)
        nomes = [s.material.name if s.material else "" for s in o.material_slots] or [""]
        for n in nomes:
            mats.append((f"{nome}_{n or 'sem'}", cores.get(n, CINZA)))
        for p in me.polygons:
            p.material_index = base + min(p.material_index, len(nomes) - 1)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    unicos = []
    for n, c in mats:  # junta slots repetidos
        if n not in [u[0] for u in unicos]:
            unicos.append((n, c))
    for n, c in unicos:
        me.materials.append(material(n, c))
    idx = {n: i for i, (n, _) in enumerate(unicos)}
    remap = [idx[n] for n, _ in mats]
    for p in me.polygons:
        p.material_index = remap[p.material_index]
    return me


def frente_por_encosto(me):
    """Cadeira: o encosto (parte alta) fica atrás; devolve o giro em z que põe a frente em -Y."""
    zs = [v.co.z for v in me.vertices]
    alto = max(zs) - 0.25 * (max(zs) - min(zs))
    pts = [v.co for v in me.vertices if v.co.z > alto]
    c = sum(pts, Vector()) / len(pts)
    meio = sum((v.co for v in me.vertices), Vector()) / len(me.vertices)
    atras = Vector((c.x - meio.x, c.y - meio.y)).normalized()
    return math.atan2(atras.x, atras.y)  # leva "atrás" pra +Y


def normalizar(me, giro):
    me.transform(Matrix.Rotation(giro, 4, "Z"))
    xs, ys, zs = ([getattr(v.co, k) for v in me.vertices] for k in "xyz")
    me.transform(Matrix.Translation((-(min(xs) + max(xs)) / 2, -(min(ys) + max(ys)) / 2, -min(zs))))
    me.update()
    return (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    feitos = {}
    for nome, (arquivo, nomes, giro, cores) in MOVEIS.items():
        obs = carregar(arquivo, nomes)
        faltando = set(nomes) - {o.name for o in obs}
        assert not faltando, (nome, faltando)
        me = juntar(nome, obs, cores)
        for o in obs:
            bpy.data.objects.remove(o)
        if nome == "m_cadeira":
            giro = frente_por_encosto(me)
        elif nome == "m_mesa":
            giro = -math.pi / 2  # puxadores em +X -> frente em -Y
        elif nome in ("m_cama", "m_criado"):
            giro = 0.0
        dims = normalizar(me, giro)
        ob = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(ob)
        ob["dims"] = dims
        feitos[nome] = (len(me.vertices), [round(d, 3) for d in dims])
    # só o que é nosso fica no arquivo (nada de texto/script, imagem ou ação dos originais)
    for colecao in (bpy.data.texts, bpy.data.images, bpy.data.actions, bpy.data.node_groups, bpy.data.cameras,
                    bpy.data.lights, bpy.data.curves):
        for d in list(colecao):
            colecao.remove(d)
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, "moveis.blend"), compress=True)
    print("MOVEIS OK", feitos)


main()
