extends SceneTree

const SistemaVariacoes = preload("res://scripts/sistema_variacoes_ecossistema.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var contexto := {
		"ecosystemId":"floresta_arcana",
		"biome":"clareira_inicial",
		"habitat":"clareira",
		"rank":"E",
		"danger":5
	}
	var primeiro := SistemaVariacoes.criar_plano(contexto, 7)
	if not bool(primeiro.get("ok", false)):
		_falhar("Não criou o plano da floresta.")
		return
	var plano: Array = primeiro.get("plano", [])
	if plano.size() != 7:
		_falhar("O plano não produziu sete perfis.")
		return
	var slots := {}
	var papeis := {}
	for entrada in plano:
		var slot := str(entrada.get("variationSlot", ""))
		var papel := str(entrada.get("papelEcologicoSolicitado", ""))
		if slot.is_empty() or slots.has(slot) or papeis.has(papel):
			_falhar("O plano repetiu slot ou papel ecológico.")
			return
		slots[slot] = true
		papeis[papel] = true
		if str(entrada.get("habitat", "")) != "clareira" or bool(entrada.get("isBoss", true)):
			_falhar("O plano alterou o habitat ou marcou espécie comum como chefe.")
			return
	var repetido := SistemaVariacoes.criar_plano(contexto, 7)
	if plano != repetido.get("plano", []):
		_falhar("O plano não é determinístico; cache D1 perderia estabilidade.")
		return
	var mar := SistemaVariacoes.criar_plano({
		"ecosystemId":"mar_eternal","biome":"oceano","habitat":"mar_aberto","rank":"C","danger":25
	}, 5)
	if not bool(mar.get("ok", false)) or str(mar.plano[0].papelEcologicoSolicitado) != "pelagico":
		_falhar("O plano marinho não começou com um perfil próprio do oceano.")
		return
	if bool(SistemaVariacoes.criar_plano({"ecosystemId":"bioma_inexistente","biome":"x","habitat":"x","rank":"E","danger":1}).get("ok", false)):
		_falhar("Aceitou ecossistema desconhecido.")
		return
	print("OK: planos determinísticos com perfis ecológicos distintos por ecossistema.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
