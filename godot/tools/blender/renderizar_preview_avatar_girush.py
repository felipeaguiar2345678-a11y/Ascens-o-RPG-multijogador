"""Renderiza uma prévia de inspeção do GLB Girush sem alterar o modelo exportado."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def argumentos():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(raw)


def mirar(objeto, alvo):
    direcao = Vector(alvo) - objeto.location
    objeto.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()


def main():
    args = argumentos()
    origem = Path(args.input).resolve()
    destino = Path(args.output).resolve()
    if not origem.is_file():
        raise RuntimeError(f"GLB não encontrado: {origem}")
    destino.parent.mkdir(parents=True, exist_ok=True)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(origem))

    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("O GLB não contém malhas para renderizar.")

    pontos = []
    for obj in meshes:
        for canto in obj.bound_box:
            pontos.append(obj.matrix_world @ Vector(canto))
    minimo = Vector((min(p.x for p in pontos), min(p.y for p in pontos), min(p.z for p in pontos)))
    maximo = Vector((max(p.x for p in pontos), max(p.y for p in pontos), max(p.z for p in pontos)))
    centro = (minimo + maximo) * 0.5
    altura = maximo.z - minimo.z
    largura = maximo.x - minimo.x
    profundidade = maximo.y - minimo.y
    escala = max(altura, largura, profundidade, 1.0)

    # Piso de estúdio, abaixo dos pés, sem modificar as malhas do avatar.
    bpy.ops.mesh.primitive_plane_add(size=escala * 8.0, location=(centro.x, centro.y, minimo.z - escala * 0.025))
    piso = bpy.context.object
    piso.name = "Preview_Studio_Floor"
    mat_piso = bpy.data.materials.new("Preview_Matte_Floor")
    mat_piso.diffuse_color = (0.035, 0.045, 0.065, 1.0)
    mat_piso.use_nodes = True
    bsdf = mat_piso.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.035, 0.045, 0.065, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.92
    piso.data.materials.append(mat_piso)

    bpy.ops.object.camera_add(location=centro + Vector((escala * 2.6, -escala * 4.8, escala * 1.25)))
    camera = bpy.context.object
    camera.name = "Preview_Inspection_Camera"
    mirar(camera, centro + Vector((0, 0, altura * 0.03)))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(altura * 1.22, largura * 1.9, escala * 1.15)
    # O enquadramento ortográfico usa uma câmera distante; ampliar o clipping evita
    # que modelos grandes fiquem totalmente fora do plano de recorte.
    camera.data.clip_start = max(0.001, escala * 0.0001)
    camera.data.clip_end = escala * 30.0
    bpy.context.scene.camera = camera

    def area_luz(nome, deslocamento, energia, tamanho, cor):
        bpy.ops.object.light_add(type="AREA", location=centro + Vector(deslocamento) * escala)
        luz = bpy.context.object
        luz.name = nome
        # O GLB do Girush usa dimensões próximas de 190 unidades. Como as luzes e a câmera são posicionadas proporcionalmente à escala do modelo, a potência também precisa crescer quadraticamente para manter a mesma exposição.
        fator_escala_luz = max(1.0, (escala / 2.0) ** 2)
        luz.data.energy = energia * fator_escala_luz
        luz.data.shape = "DISK"
        luz.data.size = tamanho * escala
        luz.data.color = cor
        mirar(luz, centro + Vector((0, 0, altura * 0.1)))

    area_luz("Key_Softbox", ( -3.0, -4.0, 4.0), 950, 2.8, (1.0, 0.82, 0.68))
    area_luz("Fill_Softbox", ( 3.5, -2.0, 1.8), 650, 3.0, (0.62, 0.78, 1.0))
    area_luz("Rim_Softbox", ( 0.5, 3.0, 3.2), 1100, 2.2, (0.75, 0.85, 1.0))

    scene = bpy.context.scene
    # Eevee renderiza os nós Principled BSDF e os mapas de textura juntos.
    # Workbench TEXTURE ignorava a cor do material do cabelo (sem imagem),
    # deixando-o branco mesmo quando o material tinha pigmento escuro.
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 1200
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("Preview_Studio_World")
    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get("Background")
    if background:
        background.inputs["Color"].default_value = (0.22, 0.25, 0.32, 1.0)
        background.inputs["Strength"].default_value = 0.35
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.65
    scene.render.filepath = str(destino)
    scene.camera.data.lens = 50
    bpy.ops.render.render(write_still=True)

    if not destino.is_file() or destino.stat().st_size < 20000:
        raise RuntimeError("A imagem de inspeção não foi gerada corretamente.")
    print(f"PREVIEW_RENDERED={destino} SIZE={destino.stat().st_size} HEIGHT={altura:.3f} WIDTH={largura:.3f} DEPTH={profundidade:.3f}")


if __name__ == "__main__":
    main()
