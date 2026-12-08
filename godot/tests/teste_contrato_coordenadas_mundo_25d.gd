extends SceneTree
## Testa o contrato de coordenadas 3D e a leitura segura de salvamentos 2D.

const CONTRATO = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var posicao_original := Vector3(1190.25, 7.75, 1520.5)
	var velocidade_original := Vector3(2.0, -0.5, 4.0)
	var snapshot := CONTRATO.criar_snapshot(posicao_original, 1.25, velocidade_original)
	if snapshot.is_empty() or int(snapshot.get("coordVersion", -1)) != 3:
		_falhar("O contrato não gerou um snapshot espacial versão 3.")
		return

	var leitura := CONTRATO.decodificar_posicao(snapshot)
	if not bool(leitura.get("ok", false)):
		_falhar("O snapshot 3D válido não foi decodificado.")
		return
	var posicao_lida: Vector3 = leitura.get("posicao", Vector3.ZERO)
	if posicao_lida.distance_to(posicao_original) > 0.0001:
		_falhar("O round-trip 3D alterou uma das três coordenadas.")
		return
	var velocidade_lida: Vector3 = leitura.get("velocidade", Vector3.ZERO)
	if velocidade_lida.distance_to(velocidade_original) > 0.0001:
		_falhar("O round-trip 3D alterou a velocidade.")
		return
	if bool(leitura.get("migrado", true)):
		_falhar("Um snapshot 3D atual foi marcado incorretamente como legado.")
		return

	var legado := {"x": 1250.0, "y": 1430.0}
	var migracao := CONTRATO.decodificar_posicao(
		legado,
		func(plano: Vector2) -> float:
			return 3.5 + plano.x * 0.001 - plano.y * 0.0005
	)
	var altura_esperada := 3.5 + 1250.0 * 0.001 - 1430.0 * 0.0005
	if not bool(migracao.get("ok", false)):
		_falhar("Um salvamento legado x/y válido não foi aceito.")
		return
	var posicao_migrada: Vector3 = migracao.get("posicao", Vector3.ZERO)
	if posicao_migrada.distance_to(Vector3(1250.0, altura_esperada, 1430.0)) > 0.0001:
		_falhar("A migração não preservou X/Z nem aplicou a altura amostrada.")
		return
	if not bool(migracao.get("migrado", false)):
		_falhar("A origem legada não foi identificada como migração.")
		return

	var legado_sem_amostra := CONTRATO.decodificar_posicao(legado)
	var posicao_legada_sem_altura: Vector3 = legado_sem_amostra.get("posicao", Vector3.ZERO)
	if not bool(legado_sem_amostra.get("ok", false)) or posicao_legada_sem_altura.y != 0.0:
		_falhar("O fallback legado sem amostra de terreno não é determinístico.")
		return

	var reversao := CONTRATO.para_formato_legado(posicao_original)
	if float(reversao.get("x", -1.0)) != posicao_original.x or float(reversao.get("y", -1.0)) != posicao_original.z:
		_falhar("A projeção de compatibilidade perdeu X/Z.")
		return

	if not CONTRATO.criar_snapshot(Vector3(NAN, 0.0, 0.0)).is_empty():
		_falhar("O contrato aceitou coordenada não finita.")
		return
	if bool(CONTRATO.decodificar_posicao({"coordVersion": 3, "worldX": 1.0, "worldZ": 2.0}).get("ok", true)):
		_falhar("O contrato aceitou snapshot 3D incompleto.")
		return
	if bool(CONTRATO.decodificar_posicao({"coordVersion": 99, "x": 1.0, "y": 2.0}).get("ok", true)):
		_falhar("O contrato aceitou versão desconhecida.")
		return

	print("OK: contrato 3D versionado, round-trip X/Y/Z, migração 2D com altura, compatibilidade e rejeição de dados inválidos.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CONTRATO ESPACIAL 2.5D: " + mensagem)
	quit(1)
