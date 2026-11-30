extends SceneTree

const Rede = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var rede = Rede.new()
	var fauna := [{"id":"lobo_teste","nome":"Lobo de teste","posicao":Vector2(120.0, 240.0)}]
	var grupos := [{"id":"grupo_teste","individuoId":"lobo_01","nome":"Lobo selvagem","posicao":Vector2(300.0, 420.0)}]

	# Simula os snapshots chegando antes da cena do mundo conectar seus sinais.
	rede._receber_criaturas_persistentes(fauna)
	rede._receber_grupos_selvagens(grupos)

	var fauna_recuperada: Array = rede.obter_criaturas_persistentes_publicas()
	var grupos_recuperados: Array = rede.obter_grupos_selvagens_publicos()
	if fauna_recuperada.size() != 1 or str(fauna_recuperada[0].get("id", "")) != "lobo_teste":
		_falhar(rede, "O snapshot de criaturas persistentes não ficou disponível após a recepção antecipada.")
		return
	if grupos_recuperados.size() != 1 or str(grupos_recuperados[0].get("individuoId", "")) != "lobo_01":
		_falhar(rede, "O snapshot dos grupos selvagens não ficou disponível após a recepção antecipada.")
		return

	# Os getters entregam cópias: a cena não pode alterar o cache de rede.
	fauna_recuperada[0]["nome"] = "Nome alterado pelo cliente"
	grupos_recuperados.clear()
	if str(rede.obter_criaturas_persistentes_publicas()[0].get("nome", "")) != "Lobo de teste":
		_falhar(rede, "A cópia da fauna alterou o cache interno.")
		return
	if rede.obter_grupos_selvagens_publicos().size() != 1:
		_falhar(rede, "A cópia dos grupos alterou o cache interno.")
		return

	print("TESTE DE CACHE DOS SNAPSHOTS DA FAUNA: aprovado.")
	rede.free()
	quit(0)

func _falhar(rede: Node, mensagem: String) -> void:
	push_error("TESTE DE CACHE DOS SNAPSHOTS DA FAUNA: " + mensagem)
	rede.free()
	quit(1)
