# Ruthe (a menina da abertura) a partir do modelo "Cori the dreamer" -> arte/ruthe.blend.
# Fica só a personagem: rig, corpo, roupa, olhos e cabelo (a curva do cabelo vira malha, pra ganhar
# contorno no toon). Câmera, luzes, cenário e os scripts embutidos do arquivo original ficam de fora.
# Os materiais viram Principled lisos com a cor de cada um (o toon da abertura lê a "Base Color").
#
#   blender --background --factory-startup --disable-autoexec --python arte/preparar_ruthe.py -- "ARQUIVO.blend"

import os
import sys

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
ORIGEM = sys.argv[sys.argv.index("--") + 1]

# cor de cada material (os originais usam nós de pele/cabelo que o toon não entende)
CORES = {  # lineares (a pele, o cabelo e as sobrancelhas são os do autor; pijama e olhos escolhidos aqui)
    "Skin": (0.89, 0.44, 0.32), "SkinIndoor": (0.8, 0.13, 0.12), "FingerNail": (0.8, 0.3, 0.25),
    "Cloth": (0.45, 0.62, 0.95), "Material.004": (0.08, 0.1, 0.3),
    "HairPrinciped": (0.084, 0.012, 0.008), "NewHair.001": (0.084, 0.012, 0.008), "EyeBrows": (0.12, 0.02, 0.015),
    "Iris": (0.1, 0.04, 0.015), "Pupil": (0.005, 0.005, 0.005), "Retine": (0.005, 0.005, 0.005),
    "Sclera": (0.82, 0.82, 0.82), "Teeth": (0.85, 0.85, 0.83),
}


def cor_original(m):
    """Base Color do Principled do material, se houver (pra registrar o que o autor usou)."""
    if not m.use_nodes:
        return tuple(m.diffuse_color[:3])
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    return tuple(round(v, 3) for v in b.inputs["Base Color"].default_value[:3]) if b else None


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(ORIGEM, link=False) as (de, para):
        para.objects = [n for n in de.objects if n.startswith("Cori_") and "Hair_" not in n]
    sc = bpy.context.scene
    obs = [o for o in para.objects if o is not None]
    for o in obs:
        sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    arm = next(o for o in obs if o.type == "ARMATURE")
    # cabelo: curva com bevel -> malha presa no mesmo osso
    for o in [o for o in obs if o.type == "CURVE"]:
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        me.name = "Ruthe_Cabelo"
        novo = bpy.data.objects.new("Ruthe_Cabelo", me)
        sc.collection.objects.link(novo)
        novo.parent, novo.parent_type, novo.parent_bone = o.parent, o.parent_type, o.parent_bone
        novo.matrix_parent_inverse = o.matrix_parent_inverse.copy()
        novo.matrix_basis = o.matrix_basis.copy()
        bpy.data.objects.remove(o)
    print("CORES ORIGINAIS", {m.name: cor_original(m) for m in bpy.data.materials})
    print("MATERIAIS POR MALHA", {o.name: [s.material.name for s in o.material_slots if s.material] for o in sc.collection.objects})
    for m in list(bpy.data.materials):
        novo = bpy.data.materials.new("ru_" + m.name)
        novo.use_nodes = True
        b = next(n for n in novo.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        cor = CORES.get(m.name, (0.8, 0.8, 0.8))
        b.inputs["Base Color"].default_value = (*cor, 1)
        b.inputs["Roughness"].default_value = 0.6
        novo.diffuse_color = (*cor, 1)
        m.user_remap(novo)
        bpy.data.materials.remove(m)
    for o in sc.collection.objects:
        if o.name.startswith("Cori_"):
            o.name = "Ruthe_" + o.name[5:]
    arm.name = arm.data.name = "Ruthe_Rig"
    for colecao in (bpy.data.texts, bpy.data.cameras, bpy.data.lights, bpy.data.worlds, bpy.data.images):
        for d in list(colecao):
            colecao.remove(d)
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, "ruthe.blend"), compress=True)
    print("RUTHE OK", [(o.name, o.type) for o in sc.collection.objects])


main()
