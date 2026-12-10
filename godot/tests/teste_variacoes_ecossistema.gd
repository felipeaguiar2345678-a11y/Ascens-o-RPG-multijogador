extends SceneTree

const SistemaVariacoes = preload("res://scripts/sistema_variacoes_ecossistema.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var floresta := {
		"ecosystemId":"floresta_arcana","biome":"bosque","habitat":"floresta",
		"terreno":"terrestre","agua":false,"rank":"E","danger":20
	}
	var primeiro := SistemaVariacoes.criar_plano(floresta, 7)
	if not bool(primeiro.get("ok", false)):
		_falhar("Não criou o plano terrestre da floresta.")
		return
	var plano: Array = primeiro.get("plano", [])
	if plano.size() != 7:
		_falhar("O plano da floresta não produziu sete perfis.")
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
		if str(entrada.get("habitat", "")) != "floresta" or bool(entrada.get("isBoss", true)) or papel.contains("aquatico"):
			_falhar("O plano terrestre incluiu perfil aquático ou alterou o habitat.")
			return
	var contexto_mapa := SistemaVariacoes.criar_plano({
		"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta",
		"terreno":"terrestre","agua":false,"rank":"E","perigoBase":20
	}, 3)
	if not bool(contexto_mapa.get("ok", false)) or str(contexto_mapa.get("bioma", "")) != "bosque":
		_falhar("Não aceitou os nomes canônicos do contexto do mapa.")
		return
	var repetido := SistemaVariacoes.criar_plano(floresta, 7)
	if plano != repetido.get("plano", []):
		_falhar("O plano não é determinístico; cache D1 perderia estabilidade.")
		return
	var agua_doce := SistemaVariacoes.criar_plano({
		"ecosystemId":"central","biome":"lago_agua_doce","habitat":"agua_doce",
		"terreno":"aquatico","agua":true,"rank":"C","danger":15
	}, 5)
	if not bool(agua_doce.get("ok", false)) or str(agua_doce.plano[0].papelEcologicoSolicitado) != "aquatico":
		_falhar("O plano de água doce não usou perfis aquáticos.")
		return
	for entrada_aquatica in agua_doce.plano:
		if not str(entrada_aquatica.papelEcologicoSolicitado).contains("aquatico"):
			_falhar("O plano de água doce incluiu perfil terrestre.")
			return
	var mar := SistemaVariacoes.criar_plano({
		"ecosystemId":"mar_eternal","biome":"oceano","habitat":"mar_aberto",
		"terreno":"aquatico","agua":true,"rank":"C","danger":45
	}, 7)
	if not bool(mar.get("ok", false)) or str(mar.plano[0].papelEcologicoSolicitado) != "pelagico":
		_falhar("O plano marinho não começou com perfil próprio do oceano.")
		return
	var mar_terrestre := SistemaVariacoes.criar_plano({
		"ecosystemId":"mar_eternal","biome":"oceano","habitat":"mar_aberto",
		"terreno":"terrestre","agua":false,"rank":"C","danger":45
	})
	if bool(mar_terrestre.get("ok", false)):
		_falhar("Aceitou fauna terrestre no Mar Eterno.")
		return
	var floresta_aquatica := SistemaVariacoes.criar_plano({
		"ecosystemId":"floresta_arcana","biome":"bosque","habitat":"floresta",
		"terreno":"aquatico","agua":true,"rank":"E","danger":20
	})
	if bool(floresta_aquatica.get("ok", false)):
		_falhar("Aceitou perfis aquáticos em ecossistema sem catálogo aquático.")
		return
	if bool(SistemaVariacoes.criar_plano({"ecosystemId":"bioma_inexistente","biome":"x","habitat":"x","rank":"E","danger":1}).get("ok", false)):
		_falhar("Aceitou ecossistema desconhecido.")
		return
	print("OK: perfis determinísticos respeitam ecossistema e terreno aquático/terrestre.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
