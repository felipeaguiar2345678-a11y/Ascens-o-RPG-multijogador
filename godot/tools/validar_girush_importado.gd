extends SceneTree
var errors: Array[String] = []
var stats := {"meshes": 0, "surfaces": 0, "materials": 0, "textures": 0, "skeletons": 0, "skeleton_bones": 0, "players": 0, "animations": []}
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var packed := load("res://girush_humanoide.glb") as PackedScene
    if packed == null:
        errors.append("GLB não foi importado como PackedScene.")
    else:
        var instance := packed.instantiate()
        root.add_child(instance)
        await process_frame
        _walk(instance)
        if stats.meshes < 1: errors.append("Nenhuma MeshInstance3D.")
        if stats.surfaces < 1: errors.append("Nenhuma superfície de malha.")
        if stats.skeletons < 1: errors.append("Nenhum Skeleton3D.")
        if stats.skeleton_bones != 65: errors.append("Esperados 65 ossos; encontrados %d." % stats.skeleton_bones)
        if stats.players < 1: errors.append("Nenhum AnimationPlayer.")
        if stats.animations.is_empty(): errors.append("Nenhuma animação importada.")
        for required in ["run", "run_armed", "stand_free"]:
            if not stats.animations.has(required):
                errors.append("Animação obrigatória ausente: %s." % required)
        if stats.animations.has("NONE"):
            errors.append("Ação inválida NONE ainda foi exportada.")
        if stats.materials < 1: errors.append("Nenhum material importado.")
        if stats.textures < 1: errors.append("Nenhuma textura reconhecida.")
        print("GIRUSH_GODOT_STATS ", JSON.stringify(stats))
        instance.queue_free()
        await process_frame
    if errors.is_empty():
        print("GIRUSH_GODOT_IMPORT_OK")
        quit(0)
    else:
        for e in errors: push_error(e)
        print("GIRUSH_GODOT_IMPORT_FAILED ", JSON.stringify(errors))
        quit(1)
func _walk(node: Node) -> void:
    if node is MeshInstance3D:
        stats.meshes += 1
        var mesh := (node as MeshInstance3D).mesh
        if mesh:
            stats.surfaces += mesh.get_surface_count()
            for i in range(mesh.get_surface_count()):
                var mat := (node as MeshInstance3D).get_active_material(i)
                if mat:
                    stats.materials += 1
                    if mat is BaseMaterial3D:
                        var base := mat as BaseMaterial3D
                        if base.albedo_texture: stats.textures += 1
                        if base.normal_texture: stats.textures += 1
                        if base.roughness_texture: stats.textures += 1
                        if base.metallic_texture: stats.textures += 1
    if node is Skeleton3D:
        stats.skeletons += 1
        stats.skeleton_bones = maxi(stats.skeleton_bones, (node as Skeleton3D).get_bone_count())
    if node is AnimationPlayer:
        stats.players += 1
        var player := node as AnimationPlayer
        for anim in player.get_animation_list():
            if not stats.animations.has(String(anim)): stats.animations.append(String(anim))
    for child in node.get_children(): _walk(child)
