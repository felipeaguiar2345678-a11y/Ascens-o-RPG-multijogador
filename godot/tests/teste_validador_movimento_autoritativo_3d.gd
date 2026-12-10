extends SceneTree
## Garante que o contrato de movimento 3D não confie na velocidade enviada pelo cliente.

const CONTRATO = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")
const VALIDADOR = preload("res://scripts/validador_movimento_autoritativo_3d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var anterior := Vector3.ZERO
	var posicao_valida := Vector3(0.8, 0.1, 0.0)
	var snapshot := CONTRATO.criar_snapshot(posicao_valida, 0.4, Vector3(9999.0, 9999.0, 9999.0))
	var resultado := VALIDADOR.validar_movimento(anterior, snapshot, 100, 8.25)
	if not bool(resultado.get("ok", false)):
		_falhar("Um deslocamento 3D plausível em terreno ativo foi rejeitado.")
		return
	var velocidade_calculada: Vector3 = resultado.get("velocidade_calculada", Vector3.ZERO)
	if velocidade_calculada.distance_to(Vector3(8.0, 1.0, 0.0)) > 0.001:
		_falhar("O servidor reutilizou a velocidade declarada pelo cliente em vez de calculá-la.")
		return
	var projetada: Vector2 = resultado.get("posicao_projetada_2d", Vector2.ZERO)
	if projetada.distance_to(Vector2(1198.0, 1400.0)) > 0.001:
		_falhar("A projeção X/Z não preservou a geografia 2D existente.")
		return

	var teleporte := CONTRATO.criar_snapshot(Vector3(12.0, 0.0, 0.0))
	if bool(VALIDADOR.validar_movimento(anterior, teleporte, 100, 8.25).get("ok", true)):
		_falhar("O validador aceitou teleporte horizontal.")
		return

	var salto_vertical := CONTRATO.criar_snapshot(Vector3(0.0, 8.0, 0.0))
	if bool(VALIDADOR.validar_movimento(anterior, salto_vertical, 100, 8.25).get("ok", true)):
		_falhar("O validador aceitou salto vertical incompatível com o intervalo.")
		return

	var fora_do_mundo := CONTRATO.criar_snapshot(Vector3(1000.0, 0.0, 0.0))
	if bool(VALIDADOR.validar_movimento(anterior, fora_do_mundo, 100, 8.25).get("ok", true)):
		_falhar("O validador aceitou coordenada fora dos limites do mundo.")
		return

	var legado := {"x": 1190.0, "y": 1400.0}
	if bool(VALIDADOR.validar_movimento(anterior, legado, 100, 8.25).get("ok", true)):
		_falhar("O novo endpoint 3D aceitou silenciosamente um pacote legado 2D.")
		return

	var invalido := CONTRATO.criar_snapshot(Vector3(NAN, 0.0, 0.0))
	if bool(VALIDADOR.validar_movimento(anterior, invalido, 100, 8.25).get("ok", true)):
		_falhar("O validador aceitou coordenadas não finitas.")
		return

	print("OK: validação espacial 3D, limites geográficos herdados, velocidade recalculada no servidor e rejeição de teleporte, salto e pacotes legados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE MOVIMENTO AUTORITATIVO 3D: " + mensagem)
	quit(1)
