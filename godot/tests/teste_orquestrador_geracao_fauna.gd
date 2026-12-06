extends SceneTree

const Orquestrador = preload("res://scripts/sistema_geracao_fauna_ecossistema.gd")

class ServidorSimulado:
	extends Node
	var chamadas: Array = []
	var falhar_no_slot := ""
	func solicitar_geracao_criatura_servidor(contexto: Dictionary) -> Dictionary:
		var slot := str(contexto.get("variationSlot", ""))
		chamadas.append(slot)
		if slot == falhar_no_slot:
			return {"ok":false,"erro":"falha simulada"}
		return {"ok":true,"criatura":{"id":"criatura_"+slot,"nome":"Espécie "+slot},"cacheStatus":"hit"}

func _initialize() -> void:
	var servidor := ServidorSimulado.new()
	root.add_child(servidor)
	var contexto := {
		"ecosystemId":"floresta_arcana",
		"biome":"bosque",
		"habitat":"floresta",
		"rank":"E",
		"danger":20
	}
	var orquestrador := Orquestrador.new()
	var resultado: Dictionary = await orquestrador.gerar_populacao(servidor, contexto, 7)
	if not bool(resultado.get("ok", false)) or int(resultado.get("registradas", 0)) != 7:
		_falhar("Não concluiu a população completa usando o servidor.")
		return
	if servidor.chamadas.size() != 7:
		_falhar("Não fez exatamente uma solicitação por slot.")
		return
	servidor.chamadas.clear()
	servidor.falhar_no_slot = "fauna_predador_01"
	var parcial: Dictionary = await orquestrador.gerar_populacao(servidor, contexto, 7)
	if bool(parcial.get("ok", true)) or int(parcial.get("registradas", -1)) != 1 or servidor.chamadas.size() != 2:
		_falhar("Não interrompeu a sequência após falha do Worker.")
		return
	var sem_contexto: Dictionary = await orquestrador.gerar_populacao(servidor, {}, 7)
	if bool(sem_contexto.get("ok", true)):
		_falhar("Aceitou contexto ecológico vazio.")
		return
	print("TESTE DO ORQUESTRADOR DE GERAÇÃO DE FAUNA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DO ORQUESTRADOR DE GERAÇÃO DE FAUNA: " + mensagem)
	quit(1)
