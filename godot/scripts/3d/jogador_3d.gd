extends CharacterBody3D
class_name JogadorMundo3D

@export var velocidade_coordenadas_antigas: float = 165.0
@export var intervalo_sincronizacao: float = 0.1

var direcao_virtual: Vector2 = Vector2.ZERO
var _tempo_sincronizacao: float = 0.0

@onready var camera_rig: CameraTerceiraPessoa3D = $CameraRig

func _ready() -> void:
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)

func definir_direcao_virtual(direcao: Vector2) -> void:
	direcao_virtual = direcao.limit_length(1.0)

func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if entrada.length_squared() == 0.0:
		entrada = direcao_virtual

	var frente := -camera_rig.camera.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var direita := camera_rig.camera.global_basis.x
	direita.y = 0.0
	direita = direita.normalized()

	var direcao := (direita * entrada.x + frente * -entrada.y).normalized()
	var velocidade_metros := AdaptadorCoordenadas3D.velocidade_2d_para_3d(velocidade_coordenadas_antigas)

	velocity.x = direcao.x * velocidade_metros
	velocity.z = direcao.z * velocidade_metros
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	if RedeMultiplayer.estado == RedeMultiplayer.EstadoConexao.CONECTADO:
		_tempo_sincronizacao += delta
		if _tempo_sincronizacao >= intervalo_sincronizacao:
			_tempo_sincronizacao = 0.0
			RedeMultiplayer.enviar_posicao_jogador(
				AdaptadorCoordenadas3D.mundo_3d_para_2d(global_position)
			)
