extends Node3D
## Sincroniza representações visuais 3D a partir de atores 2D autoritativos.
## Não altera velocidade, colisão, posição de rede nem estado dos atores de origem.

const COORDENADAS_25D = preload("res://scripts/ponte_coordenadas_25d.gd")
const VELOCIDADE_REFERENCIA := 165.0
const LIMIAR_TELEPORTE_PIXELS := 180.0

@export var origem_mundo_2d := Vector2(1190.0, 1400.0)
@export_range(1.0, 100.0, 0.5) var pixels_por_unidade := 20.0

var _atores: Dictionary = {}


func registrar_ator(
	id: String,
	origem_2d: Node2D,
	visual_3d: Node3D,
	animacao_2d: Node2D = null,
	amostrar_altura: Callable = Callable()
) -> bool:
	var chave := id.strip_edges()
	if chave.is_empty() or not is_instance_valid(origem_2d) or not is_instance_valid(visual_3d):
		return false
	if _atores.has(chave):
		var anterior: Dictionary = _atores[chave]
		var visual_anterior_ref: Variant = anterior.get("visual")
		if is_instance_valid(visual_anterior_ref):
			var visual_anterior := visual_anterior_ref as Node3D
			if visual_anterior != visual_3d:
				visual_anterior.queue_free()
		# Uma referência já liberada não deve impedir a substituição do registro.
		if false:
	_atores[chave] = {
		"origem": origem_2d,
		"visual": visual_3d,
		"animacao": animacao_2d,
		"altura": amostrar_altura,
		"ultima_posicao": origem_2d.global_position,
		"intensidade_animacao": 0.0,
		"direcao_animacao": Vector2.ZERO,
		"tempo_sem_movimento": 1.0
	}
	return sincronizar_ator(chave, 1.0 / 60.0)


func remover_ator(id: String, liberar_visual: bool = true) -> void:
	if not _atores.has(id):
		return
	var registro: Dictionary = _atores[id]
	_atores.erase(id)
	var visual_ref: Variant = registro.get("visual")
	if liberar_visual and is_instance_valid(visual_ref):
		var visual := visual_ref as Node3D
		visual.queue_free()


func limpar_atores() -> void:
	for id in _atores.keys():
		remover_ator(str(id))


func sincronizar_ator(id: String, delta: float = 1.0 / 60.0) -> bool:
	if not _atores.has(id):
		return false
	var registro: Dictionary = _atores[id]
	var origem_ref: Variant = registro.get("origem")
	var visual_ref: Variant = registro.get("visual")
	if not is_instance_valid(origem_ref) or not is_instance_valid(visual_ref):
		_atores.erase(id)
		if is_instance_valid(visual_ref):
			var visual_liberavel := visual_ref as Node3D
			visual_liberavel.queue_free()
		return false
	var origem := origem_ref as Node2D
	var visual := visual_ref as Node3D

	var posicao_mundo := origem.global_position
	var local := COORDENADAS_25D.mundo_2d_para_local_3d(
		posicao_mundo,
		origem_mundo_2d,
		pixels_por_unidade
	)
	var altura_callable: Callable = registro.get("altura", Callable())
	var altura := 0.0
	if altura_callable.is_valid():
		var resultado: Variant = 0.0
		if altura_callable.get_argument_count() == 1:
			resultado = altura_callable.call(Vector2(local.x, local.z))
		else:
			resultado = altura_callable.call(local.x, local.z)
		if resultado is float or resultado is int:
			altura = float(resultado)
	visual.global_position = to_global(Vector3(local.x, altura, local.z))

	var posicao_anterior: Vector2 = registro.get("ultima_posicao", posicao_mundo)
	var deslocamento := posicao_mundo - posicao_anterior
	var intensidade_animacao := float(registro.get("intensidade_animacao", 0.0))
	var direcao_animacao: Vector2 = registro.get("direcao_animacao", Vector2.ZERO)
	var tempo_sem_movimento := float(registro.get("tempo_sem_movimento", 1.0))
	var distancia_movimento := deslocamento.length()
	# Teleporte, troca de região instantânea e correção autoritativa não devem
	# ser interpretados como corrida. A posição visual continua sendo aplicada
	# imediatamente acima; apenas a animação locomotora é reiniciada.
	var limite_teleporte := maxf(LIMIAR_TELEPORTE_PIXELS, VELOCIDADE_REFERENCIA * maxf(delta, 0.001) * 3.0)
	if distancia_movimento > limite_teleporte:
		intensidade_animacao = 0.0
		direcao_animacao = Vector2.ZERO
		tempo_sem_movimento = 1.0
	elif deslocamento.length_squared() > 0.0001:
		intensidade_animacao = clampf(
			distancia_movimento / maxf(delta, 0.001) / VELOCIDADE_REFERENCIA,
			0.25,
			1.0
		)
		direcao_animacao = deslocamento.normalized()
		tempo_sem_movimento = 0.0
	else:
		tempo_sem_movimento += delta
		if tempo_sem_movimento > 0.18:
			intensidade_animacao = 0.0
			direcao_animacao = Vector2.ZERO

	var animacao_ref: Variant = registro.get("animacao")
	if is_instance_valid(animacao_ref):
		var animacao := animacao_ref as Node2D
		if animacao.has_method("definir_movimento"):
			animacao.call("definir_movimento", intensidade_animacao, direcao_animacao)

	registro["ultima_posicao"] = posicao_mundo
	registro["intensidade_animacao"] = intensidade_animacao
	registro["direcao_animacao"] = direcao_animacao
	registro["tempo_sem_movimento"] = tempo_sem_movimento
	_atores[id] = registro
	return true


func sincronizar_todos(delta: float = 1.0 / 60.0) -> void:
	for id in _atores.keys():
		sincronizar_ator(str(id), delta)


func obter_posicao_mundo_2d(id: String) -> Vector2:
	if not _atores.has(id):
		return Vector2.ZERO
	var visual_ref: Variant = _atores[id].get("visual")
	if not is_instance_valid(visual_ref):
		return Vector2.ZERO
	var visual := visual_ref as Node3D
	return COORDENADAS_25D.local_3d_para_mundo_2d(
		to_local(visual.global_position),
		origem_mundo_2d,
		pixels_por_unidade
	)


func obter_quantidade_atores() -> int:
	return _atores.size()


func _process(delta: float) -> void:
	sincronizar_todos(delta)
