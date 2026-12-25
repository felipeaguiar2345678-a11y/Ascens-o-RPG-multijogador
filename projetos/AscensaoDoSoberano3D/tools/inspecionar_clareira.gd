extends SceneTree

const CENA_MUNDO := "res://scenes/3d/mundo_3d.tscn"
const PASTA_SAIDA := "res://_capturas_inspecao"

var _mundo: Node3D
var _camera: Camera3D
var _alvo := Vector3(40.0, 0.0, 40.0)


func _initialize() -> void:
    call_deferred("_executar")


func _executar() -> void:
    root.size = Vector2i(1600, 900)
    var cena := load(CENA_MUNDO) as PackedScene
    if cena == null:
        push_error("Nao foi possivel carregar a cena do mundo 3D.")
        quit(2)
        return

    _mundo = cena.instantiate() as Node3D
    if _mundo == null:
        push_error("A cena nao instancia um Node3D.")
        quit(2)
        return
    root.add_child(_mundo)
    _mundo.set_process(false)
    _mundo.set_physics_process(false)

    # Aguarda o _ready do mundo criar terreno, dados e malhas da vegetacao.
    for _i in range(4):
        await process_frame

    var dados_chunks: Dictionary = _mundo.get("_dados_vegetacao_chunks")
    if dados_chunks.is_empty():
        push_error("Os dados de vegetacao nao foram preparados.")
        quit(3)
        return

    # Forca temporariamente os 16 setores sem alterar a regra de streaming do jogo.
    for z in range(4):
        for x in range(4):
            var setor := Vector2i(x, z)
            var chunks_terreno: Dictionary = _mundo.get("_chunks_terreno")
            if not chunks_terreno.has(setor):
                _mundo.call("_criar_chunk_terreno", setor)
            _mundo.call("_criar_vegetacao_chunk", setor)

    var jogador: Node3D = _mundo.get("jogador")
    if is_instance_valid(jogador):
        jogador.visible = false
        jogador.set_process(false)
        jogador.set_physics_process(false)

    var controles := _mundo.get_node_or_null("InterfaceControles3D")
    if controles != null:
        controles.visible = false

    var altura_centro: float = _mundo.call("altura_terreno", 40.0, 40.0)
    _alvo = Vector3(40.0, altura_centro, 40.0)

    _camera = Camera3D.new()
    _camera.name = "CameraInspecaoAutomatica"
    _camera.current = true
    _camera.fov = 62.0
    _mundo.add_child(_camera)

    var pasta_absoluta := ProjectSettings.globalize_path(PASTA_SAIDA)
    DirAccess.make_dir_recursive_absolute(pasta_absoluta)

    # Aerea ortografica: enquadra o quadrado inteiro com pequena margem.
    _camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    _camera.size = 116.0
    _camera.global_position = Vector3(40.0, altura_centro + 125.0, 40.0)
    _camera.look_at(_alvo, Vector3.FORWARD)
    await _salvar_vista(pasta_absoluta, "01_aerea_completa.png")

    # Vistas de borda corrigidas: a camera fica FORA do platô, mais alta,
    # e mira a queda. Isso evita o enquadramento quase horizontal da versao anterior.
    _camera.projection = Camera3D.PROJECTION_PERSPECTIVE
    var vistas := [
        {
            "nome": "02_norte.png",
            "pos": Vector3(40.0, altura_centro + 42.0, -82.0),
            "alvo": Vector3(40.0, -11.0, -36.0)
        },
        {
            "nome": "03_sul.png",
            "pos": Vector3(40.0, altura_centro + 42.0, 162.0),
            "alvo": Vector3(40.0, -11.0, 80.0)
        },
        {
            "nome": "04_leste.png",
            "pos": Vector3(162.0, altura_centro + 42.0, 40.0),
            "alvo": Vector3(80.0, -11.0, 40.0)
        },
        {
            "nome": "05_oeste.png",
            "pos": Vector3(-82.0, altura_centro + 42.0, 40.0),
            "alvo": Vector3(0.0, -11.0, 40.0)
        }
    ]
    for vista in vistas:
        _camera.global_position = vista["pos"]
        _camera.look_at(vista["alvo"], Vector3.UP)
        await _salvar_vista(pasta_absoluta, vista["nome"])

    # Perspectiva baixa no centro para avaliar a escala percebida pelo jogador.
    _camera.global_position = Vector3(40.0, altura_centro + 3.0, 61.0)
    _camera.look_at(Vector3(40.0, altura_centro + 1.6, 40.0), Vector3.UP)
    await _salvar_vista(pasta_absoluta, "06_perspectiva_jogador.png")

    var quantidade_terreno: Dictionary = _mundo.get("_chunks_terreno")
    var quantidade_vegetacao: Dictionary = _mundo.get("_chunks_vegetacao")
    print("INSPECAO CONCLUIDA: terreno=%d/16 vegetacao=%d/16" % [
        quantidade_terreno.size(), quantidade_vegetacao.size()
    ])
    print("CAPTURAS: " + pasta_absoluta)
    quit(0)


func _salvar_vista(pasta: String, nome: String) -> void:
    for _i in range(3):
        await process_frame
    await create_timer(0.35).timeout
    var imagem := root.get_texture().get_image()
    if imagem == null or imagem.is_empty():
        push_error("Viewport vazio ao capturar " + nome)
        return
    var caminho := pasta.path_join(nome)
    var erro := imagem.save_png(caminho)
    if erro != OK:
        push_error("Falha ao salvar %s: %s" % [nome, error_string(erro)])
    else:
        print("CAPTURA: %s (%dx%d)" % [caminho, imagem.get_width(), imagem.get_height()])
