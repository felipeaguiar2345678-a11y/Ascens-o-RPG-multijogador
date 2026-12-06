extends RefCounted
## Plano estável de diversidade para povoar ecossistemas com espécies distintas.
## Cada slot gera uma identidade persistente no cache D1; repetir o plano não cobra IA novamente.
const PERFIS_POR_ECOSSISTEMA := {
	"floresta_arcana": ["herbivoro","predador","insetoide","arboricola","noturno","necrófago","elite"],
	"central": ["herbivoro","predador","pequeno","aquatico","noturno","necrófago","elite"],
	"montanhas_gelidas": ["herbivoro","predador","escalador","voador","noturno","necrófago","elite"],
	"imperio": ["urbano","subterraneo","predador","necrófago","noturno","raro","elite"],
	"sombras": ["anfibio","predador","venenoso","necrófago","noturno","emboscador","elite"],
	"deserto_ancestral": ["escavador","herbivoro","predador","carcaceiro","noturno","venenoso","elite"],
	"mar_eternal": ["pelagico","recifal","predador","abissal","noturno","necrófago","elite"]
}
const MAXIMO_PERFIS := 7

static func criar_plano(contexto: Dictionary, quantidade: int = MAXIMO_PERFIS) -> Dictionary:
	var ecossistema := str(contexto.get("ecosystemId", "")).strip_edges()
	var bioma := str(contexto.get("biome", "")).strip_edges()
	var habitat := str(contexto.get("habitat", "")).strip_edges()
	var rank := str(contexto.get("rank", "E")).to_upper()
	var perigo := int(contexto.get("danger", 1))
	if not PERFIS_POR_ECOSSISTEMA.has(ecossistema):
		return {"ok":false,"erro":"Ecossistema sem perfis de diversidade cadastrados."}
	if bioma.is_empty() or habitat.is_empty() or not ["E","D","C","B","A","S","SS","SSS"].has(rank) or perigo < 1 or perigo > 100:
		return {"ok":false,"erro":"Contexto de geração inválido."}
	var perfis: Array = PERFIS_POR_ECOSSISTEMA[ecossistema]
	var limite := clampi(quantidade, 1, mini(MAXIMO_PERFIS, perfis.size()))
	var plano: Array = []
	for indice in range(limite):
		var papel := str(perfis[indice])
		var slot := "fauna_" + papel + "_" + ("%02d" % indice)
		plano.append({
			"ecosystemId":ecossistema,
			"biome":bioma,
			"habitat":habitat,
			"variationSlot":slot,
			"rank":rank,
			"danger":perigo,
			"isBoss":false,
			"bossChance":0.0,
			"papelEcologicoSolicitado":papel
		})
	return {"ok":true,"ecossistemaId":ecossistema,"bioma":bioma,"habitat":habitat,"plano":plano}

static func listar_perfis(ecossistema_id: String) -> Array:
	return PERFIS_POR_ECOSSISTEMA.get(ecossistema_id, []).duplicate(true)
