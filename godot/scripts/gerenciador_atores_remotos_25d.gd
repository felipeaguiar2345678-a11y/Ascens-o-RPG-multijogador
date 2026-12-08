extends Node3D
## Apresentação dos jogadores remotos no espaço 3D.
## Recebe somente snapshots já validados pela autoridade multiplayer.
## A interpolação usa o relógio monotônico local de chegada, sem confiar no relógio do cliente remoto.

const CONTRATO_ESPACIAL = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")

@export_range(0.02, 0.5, 0.01) var atraso_interpolacao := 0.12
@export_range(2, 16, 1) var maximo_amostras_por_jogador := 8
@export_range(1.0, 30.0, 0.5) var velocidade_correcao := 12.0
@export_range(2.0, 100.0, 1.0) var distancia_reinicio_trajetoria := 14.0

var _atores: Dictionary = {}
var _tempo_local := 0.0
var _perfis_visuais_pendentes: Dictionary = {}


func _process(delta: float) -> void:
	_tempo_local += delta
	for id_variant in _atores.keys():
		var registro: Dictionary = _atores[id_variant]
		var ator: Node3D = registro.get("ator")
		if not is_instance_valid(ator):
			_atores.erase(id_variant)
			continue
		var amostras: Array = registro.get("amostras", [])
		if amostras.is_empty():
			continue
		var alvo_tempo := _tempo_local - atraso_interpolacao
		var posicao_alvo: Vector3 = amostras[0]["posicao"]
		var rotacao_alvo := float(amostras[0]["rotacao"])
		if amostras.size() >= 2:
			var anterior: Dictionary = amostras[0]
			var seguinte: Dictionary = amostras[1]
			if alvo_tempo >= float(seguinte["tempo"]):
				while amostras.size() > 2 and alvo_tempo >= float(amostras[1]["tempo"]):
					amostras.pop_front()
				anterior = amostras[0]
				seguinte = amostras[1]
			var duracao := maxf(0.0001, float(seguinte["tempo"]) - float(anterior["tempo"]))
			var fator := clampf((alvo_tempo - float(anterior["tempo"])) / duracao, 0.0, 1.0)
			var posicao_anterior: Vector3 = anterior["posicao"]
			var posicao_seguinte: Vector3 = seguinte["posicao"]
			var velocidade_anterior: Vector3 = anterior.get("velocidade", Vector3.ZERO)
			var velocidade_seguinte: Vector3 = seguinte.get("velocidade", Vector3.ZERO)
			posicao_alvo = _interpolar_posicao_hermite(
				posicao_anterior,
				posicao_seguinte,
				velocidade_anterior,
				velocidade_seguinte,
				duracao,
				fator
			)
			rotacao_alvo = _interpolar_angulo(float(anterior["rotacao"]), float(seguinte["rotacao"]), fator)
		var suavizacao := 1.0 - exp(-velocidade_correcao * delta)
		ator.position = ator.position.lerp(posicao_alvo, suavizacao)
		ator.rotation.y = _interpolar_angulo(ator.rotation.y, rotacao_alvo, suavizacao)


func receber_snapshot(id_jogador: int, snapshot: Dictionary) -> bool:
	if id_jogador <= 0:
		return false
	var decodificado: Dictionary = CONTRATO_ESPACIAL.decodificar_posicao(snapshot)
	if not bool(decodificado.get("ok", false)) or bool(decodificado.get("migrado", false)):
		return false
	var registro: Dictionary = _atores.get(id_jogador, {})
	var primeiro_snapshot := registro.is_empty()
	if primeiro_snapshot:
		registro = {"ator": _criar_apresentacao(id_jogador), "amostras": []}
		if _perfis_visuais_pendentes.has(id_jogador):
			_aplicar_perfil_no_registro(registro, _perfis_visuais_pendentes[id_jogador])
	var amostras: Array = registro["amostras"]
	var amostra := {
		"tempo": _tempo_local,
		"posicao": decodificado["posicao"],
		"rotacao": float(decodificado.get("rotacao_y", 0.0)),
		"velocidade": decodificado.get("velocidade", Vector3.ZERO)
	}
	var ator: Node3D = registro.get("ator")
	var reiniciar_trajetoria := primeiro_snapshot
	if not amostras.is_empty():
		var ultima_posicao: Vector3 = amostras.back().get("posicao", Vector3.ZERO)
		reiniciar_trajetoria = ultima_posicao.distance_to(amostra["posicao"]) > distancia_reinicio_trajetoria
	if reiniciar_trajetoria:
		# Primeiro estado e teleporte/reentrada não devem interpolar desde a origem
		# nem desenhar uma trajetória fictícia atravessando o mapa.
		amostras.clear()
		if is_instance_valid(ator):
			ator.position = amostra["posicao"]
			ator.rotation.y = amostra["rotacao"]
	if not amostras.is_empty() and _tempo_local <= float(amostras.back()["tempo"]):
		amostras[amostras.size() - 1] = amostra
	else:
		amostras.append(amostra)
	while amostras.size() > maximo_amostras_por_jogador:
		amostras.pop_front()
	registro["amostras"] = amostras
	_atores[id_jogador] = registro
	return true


func aplicar_perfil_visual(id_jogador: int, perfil: Dictionary) -> bool:
	if id_jogador <= 0 or perfil.is_empty():
		return false
	var publico := {}
	for campo in ["nome", "nivel", "vida", "vidaMaxima", "mana", "manaMaxima", "aparenciaId", "sexo", "racaId", "classeId", "anatomiaRacial", "equipamentos"]:
		if perfil.has(campo):
			publico[campo] = perfil[campo]
	if publico.is_empty():
		return false
	_perfis_visuais_pendentes[id_jogador] = publico.duplicate(true)
	var registro: Dictionary = _atores.get(id_jogador, {})
	if not registro.is_empty():
		_aplicar_perfil_no_registro(registro, publico)
		_atores[id_jogador] = registro
	return true


func _aplicar_perfil_no_registro(registro: Dictionary, perfil: Dictionary) -> void:
	var ator: Node3D = registro.get("ator")
	if not is_instance_valid(ator):
		return
	ator.set_meta("perfil_visual_publico", perfil.duplicate(true))
	var nome := str(perfil.get("nome", "Aventureiro")).strip_edges()
	if nome.is_empty():
		nome = "Aventureiro"
	var etiqueta: Label3D = ator.get_node_or_null("Identificacao") as Label3D
	if etiqueta == null:
		etiqueta = Label3D.new()
		etiqueta.name = "Identificacao"
		etiqueta.position = Vector3(0.0, 2.05, 0.0)
		etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.font_size = 28
		etiqueta.pixel_size = 0.004
		etiqueta.outline_size = 5
		ator.add_child(etiqueta)
	etiqueta.text = nome.substr(0, 40)


func remover_jogador(id_jogador: int) -> void:
	_perfis_visuais_pendentes.erase(id_jogador)
	var registro: Dictionary = _atores.get(id_jogador, {})
	var ator: Node3D = registro.get("ator")
	if is_instance_valid(ator):
		ator.queue_free()
	_atores.erase(id_jogador)


func obter_quantidade_atores() -> int:
	return _atores.size()


func _criar_apresentacao(id_jogador: int) -> Node3D:
	var ator := Node3D.new()
	ator.name = "JogadorRemoto_%d" % id_jogador
	ator.set_meta("visual_provisorio", true)
	var corpo := MeshInstance3D.new()
	corpo.name = "VisualTemporario"
	var malha := CapsuleMesh.new()
	malha.radius = 0.34
	malha.height = 1.65
	corpo.mesh = malha
	corpo.position.y = 0.82
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(fposmod(float(id_jogador) * 0.6180339, 1.0), 0.48, 0.88)
	material.roughness = 0.82
	corpo.material_override = material
	ator.add_child(corpo)
	add_child(ator)
	return ator


func _interpolar_posicao_hermite(
	inicial: Vector3,
	final: Vector3,
	velocidade_inicial: Vector3,
	velocidade_final: Vector3,
	duracao: float,
	peso: float
) -> Vector3:
	# Hermite usa as velocidades recebidas para suavizar curvas sem descartar a altura.
	var t := clampf(peso, 0.0, 1.0)
	var t2 := t * t
	var t3 := t2 * t
	var h00 := 2.0 * t3 - 3.0 * t2 + 1.0
	var h10 := t3 - 2.0 * t2 + t
	var h01 := -2.0 * t3 + 3.0 * t2
	var h11 := t3 - t2
	return (
		inicial * h00
		+ velocidade_inicial * (duracao * h10)
		+ final * h01
		+ velocidade_final * (duracao * h11)
	)


func _interpolar_angulo(inicial: float, final: float, peso: float) -> float:
	return inicial + wrapf(final - inicial, -PI, PI) * clampf(peso, 0.0, 1.0)
