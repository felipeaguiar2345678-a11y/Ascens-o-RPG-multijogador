"""Monta um primeiro conjunto arquitetônico de Aurélia a partir dos GLTFs locais.

Uso no VPS:
  cd /opt/ascensao-3d/_imports/mapa_aurelia
  blender -b --python /opt/ascensao-3d/tools/mapa_aurelia/montar_quarteirao_aurelia.py

Entradas esperadas:
  medieval_village/**/glTF/*.gltf
  fantasy_props/**/glTF/*.gltf
  cathedral.glb

Saídas:
  _build_aurelia/quarteirao_aurelia.blend
  _build_aurelia/quarteirao_aurelia.glb
  _build_aurelia/quarteirao_aurelia.png

Não altera nem sobrescreve os arquivos de origem.
"""
import bpy
import os
import math
from mathutils import Vector

BASE = "/opt/ascensao-3d/_imports/mapa_aurelia"
OUT = os.path.join(BASE, "_build_aurelia")
os.makedirs(OUT, exist_ok=True)

def locate(filename):
    if filename == "cathedral.glb":
        p = os.path.join(BASE, filename)
        return p if os.path.isfile(p) else None
    for root, dirs, files in os.walk(BASE):
        if filename in files and ("/_build_aurelia/" not in root):
            return os.path.join(root, filename)
    return None

def import_asset(filename, name, location=(0, 0, 0), rotation=0.0):
    path = locate(filename)
    if not path:
        raise FileNotFoundError("Asset ausente: " + filename)
    before = set(bpy.context.scene.objects)
    if path.lower().endswith(".glb") or path.lower().endswith(".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    else:
        raise ValueError("Formato não suportado: " + path)
    objects = [o for o in bpy.context.scene.objects if o not in before]
    meshes = [o for o in objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("Nenhuma malha em " + filename)
    bpy.context.view_layer.update()
    corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector(tuple(min(v[i] for v in corners) for i in range(3)))
    hi = Vector(tuple(max(v[i] for v in corners) for i in range(3)))
    center = (lo + hi) * 0.5
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    # Reparent while preserving each imported object's world transform.
    for obj in objects:
        world = obj.matrix_world.copy()
        obj.parent = root
        obj.matrix_world = world
    root.location = Vector(location)
    root.rotation_euler.z = rotation
    bpy.context.view_layer.update()
    # Convert the imported world-space bounds center into root-local space.
    # This keeps rotated wall modules centered correctly, without rescaling.
    local_center = root.matrix_world.inverted() @ center
    for obj in objects:
        obj.location -= local_center
    bpy.context.view_layer.update()
    return root, (hi - lo)

def place_wall(filename, name, x, y, z=1.5625, rot=0.0):
    return import_asset(filename, name, (x, y, z), rot)

def build_house(name, center, facade="plaster", prop=None):
    cx, cy = center
    wall = "Wall_Plaster_Straight.gltf" if facade == "plaster" else "Wall_UnevenBrick_Straight.gltf"
    # Four 2 m modules per facade: 8 x 8 m footprint, 3.125 m wall height.
    idx = 0
    for side_y in (-4.0, 4.0):
        for x in (-3.0, -1.0, 1.0, 3.0):
            file = wall
            # A round doorway is deliberately used on the street-facing facade.
            if side_y == -4.0 and x == 1.0:
                file = "Wall_Plaster_Door_Round.gltf"
            place_wall(file, name + "_Parede_%02d" % idx, cx+x, cy+side_y, 1.5625, 0.0)
            idx += 1
    for side_x in (-4.0, 4.0):
        for y in (-3.0, -1.0, 1.0, 3.0):
            file = wall
            if side_x == 4.0 and y == -1.0:
                file = "Wall_Plaster_Window_Wide_Flat.gltf"
            place_wall(file, name + "_Parede_%02d" % idx, cx+side_x, cy+y, 1.5625, math.pi/2)
            idx += 1
    # 2 m floor tiles in a 4 x 4 grid; source meshes remain at native scale.
    for ix in range(4):
        for iy in range(4):
            import_asset("Floor_Brick.gltf", name+"_Piso_%02d_%02d" % (ix,iy),
                         (cx-3.0+ix*2.0, cy-3.0+iy*2.0, 0.0))
    # This roof is 8.25 x 9.683 m, intentionally close to the 8 m wall footprint.
    import_asset("Roof_RoundTiles_6x8.gltf", name+"_Telhado",
                 (cx, cy, 3.125 + 5.672/2))
    if prop == "blacksmith":
        obj, size = import_asset("Anvil.gltf", name+"_Bigorna", (cx-1.0, cy-1.0, 0.0))
        obj.location.z = size.z * 0.5
        obj, size = import_asset("Workbench.gltf", name+"_Bancada", (cx+1.0, cy+1.0, 0.0))
        obj.location.z = size.z * 0.5
    elif prop == "library":
        obj, size = import_asset("Bookcase_2.gltf", name+"_Estante", (cx+2.4, cy+2.8, 0.0))
        obj.location.z = size.z * 0.5
    elif prop == "market":
        obj, size = import_asset("Stall_Empty.gltf", name+"_Banca", (cx, cy-1.5, 0.0))
        obj.location.z = size.z * 0.5

def make_ground():
    bpy.ops.mesh.primitive_plane_add(size=90, location=(0, 0, -0.12))
    ground = bpy.context.object
    ground.name = "Base_de_composicao_temporaria"
    mat = bpy.data.materials.new("Pedra_quente_neutra")
    mat.diffuse_color = (0.30, 0.28, 0.24, 1)
    ground.data.materials.append(mat)

def setup_camera():
    bpy.ops.object.camera_add(location=(0, -52, 58))
    cam = bpy.context.object
    cam.name = "Camera_2_5D_Aurelia"
    target = Vector((0, 5, 3))
    cam.rotation_euler = (target-cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 78
    bpy.context.scene.camera = cam
    bpy.ops.object.light_add(type="AREA", location=(-15, -20, 38))
    light = bpy.context.object
    light.data.energy = 5200
    light.data.shape = "DISK"
    light.data.size = 22
    light.rotation_euler = (Vector((0, 4, 0))-light.location).to_track_quat("-Z", "Y").to_euler()

def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    # Monumental center piece: preserve its imported proportions and materials.
    import_asset("cathedral.glb", "Aurelia_Castelo_Catedral", (0, 17, 0))
    # First street-facing craft/commercial block, with native 2 m wall modules.
    build_house("Ferreiro", (-16, -8), "plaster", "blacksmith")
    build_house("Biblioteca", (0, -8), "brick", "library")
    build_house("Mercado", (16, -8), "plaster", "market")
    # A smaller central paved forecourt between the cathedral and the service row.
    for ix in range(-3, 4):
        for iy in range(-1, 2):
            import_asset("Floor_Brick.gltf", "Praca_Pedra_%02d_%02d" % (ix,iy),
                         (ix*2.0, 3.0+iy*2.0, -0.005))
    make_ground()
    setup_camera()
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = os.path.join(OUT, "quarteirao_aurelia.png")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "quarteirao_aurelia.blend"))
    bpy.ops.render.render(write_still=True)
    # Export only the assembled scene; source archives remain untouched.
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "quarteirao_aurelia.glb"),
                              export_format="GLB", use_selection=True)
    print("AURELIA_BUILD_OK")
    print("BLEND:", os.path.join(OUT, "quarteirao_aurelia.blend"))
    print("PNG:", os.path.join(OUT, "quarteirao_aurelia.png"))
    print("GLB:", os.path.join(OUT, "quarteirao_aurelia.glb"))

if __name__ == "__main__":
    main()
