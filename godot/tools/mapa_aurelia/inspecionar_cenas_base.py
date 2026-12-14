"""Inspeciona duas cenas GLB completas sem alterar os arquivos de origem.

Entradas:
  _imports/mapa_aurelia/medieval_mmo_starter_realm.glb
  _imports/mapa_aurelia/forest_trees_starter_scene.glb

Saídas:
  _imports/mapa_aurelia/_inspecao_bases/aurelia_base_cidade.png
  _imports/mapa_aurelia/_inspecao_bases/base_floresta.png
  _imports/mapa_aurelia/_inspecao_bases/inspecao_bases.blend

Executar:
  blender -b --python /opt/ascensao-3d/godot/tools/mapa_aurelia/inspecionar_cenas_base.py
"""
import bpy
import os
from mathutils import Vector

BASE = "/opt/ascensao-3d/_imports/mapa_aurelia"
OUT = os.path.join(BASE, "_inspecao_bases")
os.makedirs(OUT, exist_ok=True)

SOURCES = [
    ("medieval_mmo_starter_realm.glb", "aurelia_base_cidade.png"),
    ("forest_trees_starter_scene.glb", "base_floresta.png"),
]

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

def render_asset(filename, output):
    path = os.path.join(BASE, filename)
    if not os.path.isfile(path):
        raise FileNotFoundError("GLB não encontrado: " + path)

    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    bpy.context.view_layer.update()

    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("O GLB não contém malhas: " + filename)

    corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    hi = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    center = (lo + hi) * 0.5
    size = hi - lo
    largest = max(size.x, size.y, size.z)
    if largest <= 0:
        raise RuntimeError("Dimensões inválidas: " + filename)

    bpy.ops.object.camera_add()
    cam = bpy.context.object
    cam.name = "Camera_Inspecao"
    direction = Vector((1.25, -1.65, 1.35)).normalized()
    cam.location = center + direction * largest * 2.0
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = largest * 1.35
    bpy.context.scene.camera = cam

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "WORLD"
    scene.display.shading.show_specular_highlight = True
    scene.display.shading.show_outline = False
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = os.path.join(OUT, output)
    bpy.ops.render.render(write_still=True)

    print("INSPECAO_OK:", output)
    print("  Malhas:", len(meshes))
    print("  Dimensoes aproximadas (m): %.2f x %.2f x %.2f" % (size.x, size.y, size.z))
    print("  Arquivo:", scene.render.filepath)

def main():
    for source, output in SOURCES:
        render_asset(source, output)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "inspecao_bases.blend"))
    print("INSPECAO_BASES_CONCLUIDA")

if __name__ == "__main__":
    main()
