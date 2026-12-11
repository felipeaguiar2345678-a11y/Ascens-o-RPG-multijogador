extends SceneTree

const MODELOS := {
    "building_wayfarer_tavern": ["DoorOpen", "DoorClose", "ShuttersOpen", "ShuttersClose", "SignWind", "RoofInspect"],
    "ancient_oak": ["Wind", "Gust"],
    "neural_09_wayfarer_merchant": ["Idle", "Walk", "Offer", "Welcome"],
    "ashen_direwolf": ["Idle", "Walk", "Run", "Howl"],
    "weapons_01_royal_longsword": ["Attack", "Inspect"],
    "relic_moonwell_portal": ["PortalIdle", "Activate", "Deactivate"]
}

var falhas: Array[String] = []

func _initialize() -> void:
    call_deferred("_executar")

func _executar() -> void:
    print("========== SMOKE TEST DE IMPORTAÇÃO GLB ==========")
    for nome in MODELOS:
        await _validar_modelo(nome, MODELOS[nome])

    if falhas.is_empty():
        print("RESULTADO: APROVADO — 6/6 modelos importados.")
        quit(0)
    else:
        for falha in falhas:
            push_error(falha)
        print("RESULTADO: REPROVADO — %d problema(s)." % falhas.size())
        quit(1)

func _validar_modelo(nome: String, animacoes_esperadas: Array) -> void:
    var caminho := "res://assets/%s.glb" % nome
    var recurso := ResourceLoader.load(caminho)
    if not recurso is PackedScene:
        falhas.append("%s: GLB não foi importado como PackedScene." % nome)
        return

    var instancia: Node = (recurso as PackedScene).instantiate()
    if instancia == null:
        falhas.append("%s: falha ao instanciar PackedScene." % nome)
        return

    root.add_child(instancia)
    await process_frame

    var dados := {
        "malhas": 0,
        "superficies": 0,
        "materiais": 0,
        "texturas": 0,
        "esqueletos": 0,
        "animation_players": 0,
        "animacoes": []
    }
    _inspecionar(instancia, dados)

    var ausentes: Array[String] = []
    for animacao in animacoes_esperadas:
        if not dados["animacoes"].has(animacao):
            ausentes.append(animacao)

    var requer_esqueleto := nome in ["neural_09_wayfarer_merchant", "ashen_direwolf"]
    var problemas: Array[String] = []
    if dados["malhas"] <= 0:
        problemas.append("nenhuma MeshInstance3D")
    if dados["superficies"] <= 0:
        problemas.append("nenhuma superfície de malha")
    if dados["materiais"] <= 0:
        problemas.append("nenhum material")
    if dados["texturas"] <= 0:
        problemas.append("nenhuma textura reconhecida em StandardMaterial3D")
    if dados["animation_players"] <= 0:
        problemas.append("nenhum AnimationPlayer")
    if not ausentes.is_empty():
        problemas.append("animações ausentes: " + ", ".join(ausentes))
    if requer_esqueleto and dados["esqueletos"] <= 0:
        problemas.append("esqueleto não encontrado")

    print("%s | malhas=%d superfícies=%d materiais=%d texturas=%d esqueletos=%d animações=%s" % [
        nome, dados["malhas"], dados["superficies"], dados["materiais"],
        dados["texturas"], dados["esqueletos"], ", ".join(dados["animacoes"])
    ])

    if not problemas.is_empty():
        falhas.append("%s: %s" % [nome, "; ".join(problemas)])

    instancia.queue_free()
    await process_frame

func _inspecionar(no: Node, dados: Dictionary) -> void:
    if no is MeshInstance3D:
        dados["malhas"] += 1
        var malha: Mesh = (no as MeshInstance3D).mesh
        if malha != null:
            for superficie in range(malha.get_surface_count()):
                dados["superficies"] += 1
                var material := (no as MeshInstance3D).get_active_material(superficie)
                if material != null:
                    dados["materiais"] += 1
                    if material is StandardMaterial3D:
                        var padrao := material as StandardMaterial3D
                        if padrao.albedo_texture != null:
                            dados["texturas"] += 1
                        if padrao.normal_texture != null:
                            dados["texturas"] += 1
                        if padrao.roughness_texture != null:
                            dados["texturas"] += 1
                        if padrao.metallic_texture != null:
                            dados["texturas"] += 1
                        if padrao.emission_texture != null:
                            dados["texturas"] += 1

    if no is Skeleton3D:
        dados["esqueletos"] += 1

    if no is AnimationPlayer:
        dados["animation_players"] += 1
        var player := no as AnimationPlayer
        for animacao in player.get_animation_list():
            var nome_animacao := String(animacao)
            if not dados["animacoes"].has(nome_animacao):
                dados["animacoes"].append(nome_animacao)

    for filho in no.get_children():
        _inspecionar(filho, dados)
