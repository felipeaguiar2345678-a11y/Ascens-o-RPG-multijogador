extends CharacterBody2D

@export var velocidade: float = 165.0
var direcao_virtual := Vector2.ZERO
var _tempo_sincronizacao := 0.0
const INTERVALO_SINCRONIZACAO := 0.1
const AVATAR = preload("res://scripts/avatar_personagem.gd")
const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")
const SistemaColisoes = preload("res://scripts/sistema_colisoes_mundo.gd")
var _avatar_personagem: Node2D
var _rede_multiplayer: Node
var _vida_visual_anterior := -1
var modo_interior := false

func _ready() -> void:
	_rede_multiplayer = get_node_or_null("/root/RedeMultiplayer")
	var provisoria := get_node_or_null("FormaProvisoria")
	if provisoria != null:
		provisoria.visible = false
	_avatar_personagem = AVATAR.new()
	_avatar_personagem.name = "AvatarPersonagem"
	add_child(_avatar_personagem)
	var perfil_atual: Dictionary = {}
	if is_instance_valid(_rede_multiplayer):
		var perfil_bruto: Variant = _rede_multiplayer.get("perfil_personagem_atual")
		if perfil_bruto is Dictionary:
			perfil_atual = perfil_bruto
	if not perfil_atual.is_empty():
		_avatar_personagem.configurar(perfil_atual)
		_vida_visual_anterior = int(perfil_atual.get("vida", -1))
		_aplicar_velocidade_por_equipamento(perfil_atual)
	else:
		# O fallback visual mantém o personagem visível durante a conexão inicial.
		_avatar_personagem.configurar({
			"racaId":"humano",
			"sexo":"masculino",
			"aparenciaId":"",
			"anatomiaRacial":{"altura":1.0,"porte":"medio","orelhas":"humanas"},
			"equipamentos":{}
		})
	if is_instance_valid(_rede_multiplayer) and _rede_multiplayer.has_signal("perfil_personagem_recebido"):
		_rede_multiplayer.connect("perfil_personagem_recebido", _atualizar_perfil_visual)

func _atualizar_perfil_visual(perfil: Dictionary) -> void:
	var vida_atual := int(perfil.get("vida", _vida_visual_anterior))
	if is_instance_valid(_avatar_personagem):
		_avatar_personagem.configurar(perfil)
		# A queda de vida confirmada no snapshot do servidor produz reação
		# física no cabelo. A animação nunca decide nem modifica o dano.
		if _vida_visual_anterior >= 0 and vida_atual < _vida_visual_anterior:
			var intensidade := clampf(float(_vida_visual_anterior - vida_atual) / 18.0, 0.35, 3.0)
			_avatar_personagem.reagir_a_dano(intensidade, Vector2(-1.0, -0.35))
	_vida_visual_anterior = vida_atual
	_aplicar_velocidade_por_equipamento(perfil)

func _aplicar_velocidade_por_equipamento(perfil: Dictionary) -> void:
	var base := {
		"forca": int(perfil.get("forca", 5)),
		"inteligencia": int(perfil.get("inteligencia", 5)),
		"agilidade": int(perfil.get("agilidade", 5)),
		"vitalidade": int(perfil.get("vitalidade", 5)),
		"espirito": int(perfil.get("espirito", 5)),
		"vidaMaxima": int(perfil.get("vidaMaxima", 100)),
		"manaMaxima": int(perfil.get("manaMaxima", 50))
	}
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos(base, perfil.get("equipamentos", {}))
	var modificador_racial := float(perfil.get("velocidadePercentual", 100)) / 100.0
	velocidade = 165.0 * float(efetivos.get("velocidadePercentual", 100)) / 100.0 * modificador_racial

func definir_direcao_virtual(direcao: Vector2) -> void:
	direcao_virtual = direcao.limit_length(1.0)


func definir_modo_interior(ativo: bool) -> void:
	modo_interior = ativo
	velocity = Vector2.ZERO
	direcao_virtual = Vector2.ZERO
	_tempo_sincronizacao = 0.0

func _physics_process(_delta: float) -> void:
	var direcao_teclado := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direcao := direcao_teclado if direcao_teclado.length_squared() > 0.0 else direcao_virtual
	velocity = direcao.normalized() * velocidade
	# Antecipação local espelha a validação do servidor e evita correções bruscas.
	var destino_previsto := global_position + velocity * _delta
	if not modo_interior and velocity.length_squared() > 0.0 and not SistemaColisoes.trajeto_valido(global_position, destino_previsto, false, {}, [], true):
		velocity = Vector2.ZERO
	move_and_slide()
	if is_instance_valid(_avatar_personagem):
		_avatar_personagem.definir_movimento(velocity.length() / maxf(velocidade, 1.0), direcao)
	# EstadoConexao.CONECTADO mantém o valor 1 na enumeração do autoload.
	# A busca dinâmica permite carregar a cena isoladamente em testes e ferramentas.
	if is_instance_valid(_rede_multiplayer) and int(_rede_multiplayer.get("estado")) == 1:
		_tempo_sincronizacao += _delta
		if _tempo_sincronizacao >= INTERVALO_SINCRONIZACAO:
			_tempo_sincronizacao = 0.0
			_rede_multiplayer.call("enviar_posicao_jogador", global_position)
