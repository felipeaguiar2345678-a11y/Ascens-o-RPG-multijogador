extends SceneTree
## Verifica snapshots, interpolação, perfis visuais públicos e remoção de atores remotos.

const SCRIPT_GERENCIADOR = preload("res://scripts/gerenciador_atores_remotos_25d.gd")
const CONTRATO = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := Node3D.new()
	gerenciador.set_script(SCRIPT_GERENCIADOR)
	root.add_child(gerenciador)
	await process_frame
	if not bool(gerenciador.call("aplicar_perfil_visual", 42, {"nome": "Aventureiro Teste", "nivel": 12, "racaId": "humano", "classeId": "espadachim"})):
		_falhar("O perfil visual público não foi aceito antes do primeiro snapshot.")
		return
	var primeiro := CONTRATO.criar_snapshot(Vector3(2.0, 1.5, 3.0), 0.2, Vector3(1.0, 0.5, 2.0))
	if not bool(gerenciador.call("receber_snapshot", 42, primeiro)):
		_falhar("O primeiro snapshot 3D válido foi rejeitado.")
		return
	if int(gerenciador.call("obter_quantidade_atores")) != 1:
		_falhar("O ator remoto não foi criado.")
		return
	var atores_iniciais: Dictionary = gerenciador.get("_atores")
	var registro_inicial: Dictionary = atores_iniciais.get(42, {})
	var ator_inicial: Node3D = registro_inicial.get("ator")
	if not is_instance_valid(ator_inicial) or ator_inicial.position.distance_to(Vector3(2.0, 1.5, 3.0)) > 0.001:
		_falhar("O primeiro snapshot não posicionou o avatar no local real de entrada.")
		return
	await process_frame
	var segundo := CONTRATO.criar_snapshot(Vector3(4.0, 2.0, 5.0), 0.8, Vector3(2.0, 0.25, 1.0))
	if not bool(gerenciador.call("receber_snapshot", 42, segundo)):
		_falhar("O segundo snapshot 3D válido foi rejeitado.")
		return
	var buffer: Dictionary = gerenciador.get("_atores")
	var buffer_registro: Dictionary = buffer.get(42, {})
	var amostras: Array = buffer_registro.get("amostras", [])
	if amostras.size() < 2:
		_falhar("O buffer não preservou duas amostras em instantes distintos.")
		return
	var primeira_amostra: Dictionary = amostras[0]
	var segunda_amostra: Dictionary = amostras[1]
	if not primeira_amostra.has("velocidade") or not segunda_amostra.has("velocidade"):
		_falhar("O buffer remoto descartou a velocidade 3D dos snapshots.")
		return
	var velocidade_primeira: Vector3 = primeira_amostra.get("velocidade", Vector3.ZERO)
	if velocidade_primeira.distance_to(Vector3(1.0, 0.5, 2.0)) > 0.0001:
		_falhar("A velocidade vertical do primeiro snapshot foi perdida.")
		return
	var velocidade_segunda: Vector3 = segunda_amostra.get("velocidade", Vector3.ZERO)
	if velocidade_segunda.distance_to(Vector3(2.0, 0.25, 1.0)) > 0.0001:
		_falhar("A velocidade tridimensional do segundo snapshot foi perdida.")
		return
	if absf(float(primeira_amostra["rotacao"]) - 0.2) > 0.0001 or absf(float(segunda_amostra["rotacao"]) - 0.8) > 0.0001:
		_falhar("A orientação dos snapshots não foi preservada.")
		return
	var meio: Vector3 = gerenciador.call(
		"_interpolar_posicao_hermite",
		Vector3(0.0, 1.0, 0.0),
		Vector3(2.0, 3.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		1.0,
		0.5
	)
	if absf(meio.y - 2.0) > 0.0001 or absf(meio.x - 1.0) > 0.0001:
		_falhar("A interpolação Hermite não preservou a trajetória espacial intermediária.")
		return
	if bool(gerenciador.call("receber_snapshot", 43, {"coordVersion": 2, "x": 1.0, "y": 2.0})):
		_falhar("Um snapshot legado foi aceito como movimento remoto 3D.")
		return
	if bool(gerenciador.call("receber_snapshot", 44, {"coordVersion": 3, "worldX": NAN, "worldY": 0.0, "worldZ": 0.0})):
		_falhar("Um snapshot com coordenada não finita foi aceito.")
		return
	var buffer_apos_invalidos: Dictionary = gerenciador.get("_atores")
	var registro_apos_invalidos: Dictionary = buffer_apos_invalidos.get(42, {})
	var amostras_apos_invalidos: Array = registro_apos_invalidos.get("amostras", [])
	if amostras_apos_invalidos.size() != 2:
		_falhar("Snapshots inválidos alteraram o buffer do jogador válido.")
		return
	await process_frame
	await process_frame
	var atores: Dictionary = gerenciador.get("_atores")
	var registro: Dictionary = atores.get(42, {})
	var ator: Node3D = registro.get("ator")
	if not is_instance_valid(ator):
		_falhar("A apresentação remota deixou de existir durante a interpolação.")
		return
	if ator.position.x <= 0.0:
		_falhar("A apresentação não avançou em direção à posição recebida.")
		return
	if not ator.has_meta("visual_provisorio"):
		_falhar("A apresentação temporária não foi identificada como provisória.")
		return
	var perfil_aplicado: Dictionary = ator.get_meta("perfil_visual_publico", {})
	if str(perfil_aplicado.get("nome", "")) != "Aventureiro Teste" or ator.get_node_or_null("Identificacao") == null:
		_falhar("O perfil recebido antes do ator não foi aplicado corretamente.")
		return
	if not bool(gerenciador.call("aplicar_perfil_visual", 42, {"nome": "Nome Atualizado", "nivel": 13})):
		_falhar("A atualização do perfil visual foi rejeitada.")
		return
	var etiqueta := ator.get_node("Identificacao") as Label3D
	if etiqueta == null or etiqueta.text != "Nome Atualizado":
		_falhar("A etiqueta não refletiu a atualização do nome.")
		return
	# Um salto de região/teleporte deve zerar a trajetória antiga e evitar
	# interpolação Hermite através de todo o mapa.
	var destino_teleporte := Vector3(45.0, 7.0, -32.0)
	var snapshot_teleporte := CONTRATO.criar_snapshot(destino_teleporte, -1.2, Vector3.ZERO)
	if not bool(gerenciador.call("receber_snapshot", 42, snapshot_teleporte)):
		_falhar("O snapshot espacial após teleporte foi rejeitado.")
		return
	var atores_apos_teleporte: Dictionary = gerenciador.get("_atores")
	var registro_apos_teleporte: Dictionary = atores_apos_teleporte.get(42, {})
	var amostras_apos_teleporte: Array = registro_apos_teleporte.get("amostras", [])
	var ator_apos_teleporte: Node3D = registro_apos_teleporte.get("ator")
	if amostras_apos_teleporte.size() != 1:
		_falhar("O teleporte manteve amostras antigas na trajetória de interpolação.")
		return
	if not is_instance_valid(ator_apos_teleporte) or ator_apos_teleporte.position.distance_to(destino_teleporte) > 0.001:
		_falhar("O avatar remoto não reposicionou imediatamente após teleporte.")
		return
	gerenciador.call("remover_jogador", 42)
	if int(gerenciador.call("obter_quantidade_atores")) != 0:
		_falhar("O ator desconectado permaneceu no mundo.")
		return
	gerenciador.queue_free()
	print("OK: atores remotos 3D, snapshots, entrada sem salto, interpolação, perfis públicos, teleporte sem trajetória falsa, etiqueta e remoção.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE ATORES REMOTOS 2.5D: " + mensagem)
	quit(1)
