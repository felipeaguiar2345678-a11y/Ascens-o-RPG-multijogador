extends RefCounted
## Plano estável de diversidade por ecossistema e tipo real de terreno.
## Slots são persistentes no cache D1: repetir o plano não gera novas espécies nem cobra IA novamente.
const PERFIS_TERRESTRES := {
	"floresta_arcana":["herbivoro","predador","insetoide","arboricola","noturno","necrofago","elite"],
	"central":["herbivoro","predador","pequeno","noturno","necrofago","raro","elite"],
	"montanhas_gelidas":["herbivoro","predador","escalador","voador","noturno","necrofago","elite"],
	"imperio":["urbano","subterraneo","predador","necrofago","noturno","raro","elite"],
	"sombras":["predador","venenoso","necrofago","noturno","emboscador","anfibio","elite"],
	"deserto_ancestral":["escavador","herbivoro","predador","carcaceiro","noturno","venenoso","elite"]
}
const PERFIS_AQUATICOS := {
	"central":["aquatico","predador_aquatico","noturno_aquatico","necrofago_aquatico","elite_aquatico"],
	"sombras":["anfibio_aquatico","predador_aquatico","venenoso_aquatico","noturno_aquatico","elite_aquatico"],
	"mar_eternal":["pelagico","recifal","predador_aquatico","abissal","noturno_aquatico","necrofago_aquatico","elite_aquatico"]
}
const MAXIMO_PERFIS := 7
const SISTEMA_ECOLOGIA_FAMILIAS = preload("res://scripts/sistema_ecologia_familias_criaturas.gd")

static func criar_plano(contexto: Dictionary, quantidade: int = MAXIMO_PERFIS) -> Dictionary:
	var ecossistema := str(contexto.get("ecosystemId", contexto.get("ecossistemaId", ""))).strip_edges()
	var bioma := str(contexto.get("biome", contexto.get("bioma", ""))).strip_edges()
	var habitat := str(contexto.get("habitat", "")).strip_edges()
	var rank := str(contexto.get("rank", "E")).to_upper()
	var perigo := int(contexto.get("danger", contexto.get("perigoBase", 1)))
	var terreno := str(contexto.get("terreno", ""))
	var agua := bool(contexto.get("agua", terreno == "aquatico"))
	if bioma.is_empty() or habitat.is_empty() or not ["E","D","C","B","A","S","SS","SSS"].has(rank) or perigo < 1 or perigo > 100:
		return {"ok":false,"erro":"Contexto de geração inválido."}
	var perfis: Array = []
	if agua:
		if not PERFIS_AQUATICOS.has(ecossistema):
			return {"ok":false,"erro":"Este ecossistema não possui perfis aquáticos cadastrados."}
		perfis = PERFIS_AQUATICOS[ecossistema]
	else:
		if not PERFIS_TERRESTRES.has(ecossistema):
			return {"ok":false,"erro":"Ecossistema sem perfis terrestres cadastrados."}
		perfis = PERFIS_TERRESTRES[ecossistema]
	if perfis.is_empty():
		return {"ok":false,"erro":"Não há perfis compatíveis com este terreno."}
	var limite := clampi(quantidade, 1, mini(MAXIMO_PERFIS, perfis.size()))
	var plano: Array = []
	var familias_escolhidas := {}
	for indice in range(limite):
		var papel := str(perfis[indice])
		var slot := "fauna_" + papel + "_" + ("%02d" % indice)
		var contexto_familia := contexto.duplicate(true)
		contexto_familia["ecossistemaId"] = ecossistema
		contexto_familia["bioma"] = bioma
		contexto_familia["habitat"] = habitat
		contexto_familia["variationSlot"] = slot
		contexto_familia["agua"] = agua
		contexto_familia["noturno"] = bool(contexto.get("noturno", str(contexto.get("periodo", "dia")) in ["noite", "madrugada"]))
		contexto_familia["familiasExcluidas"] = familias_escolhidas.keys()
		var perfil_familia: Dictionary = SISTEMA_ECOLOGIA_FAMILIAS.selecionar_familia(contexto_familia)
		if perfil_familia.is_empty():
			return {"ok":false,"erro":"Nenhuma família anatômica distinta é compatível com o habitat deste slot."}
		familias_escolhidas[str(perfil_familia.get("familiaVisualId", ""))] = true
		plano.append({
			"ecosystemId":ecossistema,
			"biome":bioma,
			"habitat":habitat,
			"variationSlot":slot,
			"rank":rank,
			"danger":perigo,
			"isBoss":false,
			"bossChance":0.0,
			"papelEcologicoSolicitado":papel,
			"familiaVisualPreferida":str(perfil_familia.get("familiaVisualId", "")),
			"chanceAparicaoPercentual":float(perfil_familia.get("chanceAparicaoPercentual", 0.0)),
			"grupoAnatomicoSolicitado":str(perfil_familia.get("grupoAnatomico", "")),
			"modificadoresAtributosFamilia":perfil_familia.get("modificadoresAtributos", {}).duplicate(true),
			"partesCorporaisEsperadas":perfil_familia.get("partesCorporais", []).duplicate(true),
			"materiaisAnatomicosEsperados":perfil_familia.get("materiaisEsperados", []).duplicate(true)
		})
	return {"ok":true,"ecossistemaId":ecossistema,"bioma":bioma,"habitat":habitat,"terreno":terreno,"agua":agua,"plano":plano}

static func listar_perfis(ecossistema_id: String, agua: bool = false) -> Array:
	var fonte: Dictionary = PERFIS_AQUATICOS if agua else PERFIS_TERRESTRES
	return fonte.get(ecossistema_id, []).duplicate(true)
