extends RefCounted
## Regras independentes para cada fenômeno lunar. Exclusivos só existem durante a noite do evento correspondente.
const PERFIS_LUNARES := {
	"lua_cheia":{"familia":"lunar","raridade":"rara","multiplicador":0.18,"biomas":["floresta_umida","clareira","montanha"]},
	"superlua":{"familia":"ancestral","raridade":"lendaria","multiplicador":0.035,"biomas":["montanha_gelida","ruinas_ancestrais"]},
	"lua_azul":{"familia":"arcana_lunar","raridade":"mitica","multiplicador":0.012,"biomas":["floresta_arcana","ruinas_arcanas"]},
	"aurora_arcana":{"familia":"aurora","raridade":"mitica","multiplicador":0.01,"biomas":["floresta_arcana","montanha_gelida"]},
	"lua_negra":{"familia":"umbral_lunar","raridade":"mitica","multiplicador":0.008,"biomas":["caverna_subterranea","ruinas_sombrias"]},
	"lua_de_sangue":{"familia":"sanguinaria","raridade":"lendaria","multiplicador":0.012,"biomas":["floresta_sombria","clareira"]},
	"eclipse":{"familia":"eclipse","raridade":"unico","multiplicador":0.002,"biomas":["ruinas_ancestrais","caverna_subterranea"]},
	"chuva_de_estrelas":{"familia":"estelar","raridade":"rara","multiplicador":0.025,"biomas":["montanha","clareira","ruinas_arcanas"]}
}

static func criar_contexto_lunar(periodo: String, evento: Dictionary, dia_mundo: int) -> Dictionary:
	var ids: Array = evento.get("eventos", []) if evento.get("eventos", []) is Array else []
	if ids.is_empty() and str(evento.get("id", "nenhum")) != "nenhum":
		ids = str(evento.get("id", "")).split("+", false)
	var ativos: Array = []
	for id in ids:
		if PERFIS_LUNARES.has(str(id)):
			ativos.append(str(id))
	return {"diaMundo":dia_mundo,"periodo":periodo,"noturno":periodo in ["crepusculo","noite","madrugada"],"eventosAtivos":ativos,"perfis":PERFIS_LUNARES}

static func criatura_disponivel_no_evento(criatura: Dictionary, periodo: String, contexto: Dictionary = {}) -> bool:
	var exclusivo := str(criatura.get("eventoCelesteExclusivo", "")).strip_edges()
	var somente_lua := bool(criatura.get("somenteDuranteEventoLunar", false)) or not exclusivo.is_empty()
	if not somente_lua:
		return true
	if periodo not in ["crepusculo","noite","madrugada"]:
		return false
	var eventos: Array = contexto.get("eventosAtivos", []) if contexto.get("eventosAtivos", []) is Array else []
	return not exclusivo.is_empty() and eventos.has(exclusivo)

static func calcular_peso_aparicao(criatura: Dictionary, contexto: Dictionary, bioma: String) -> float:
	if not criatura_disponivel_no_evento(criatura, str(contexto.get("periodo", "dia")), contexto):
		return 0.0
	var exclusivo := str(criatura.get("eventoCelesteExclusivo", ""))
	if exclusivo.is_empty():
		return 1.0
	var perfil: Dictionary = PERFIS_LUNARES.get(exclusivo, {})
	if perfil.is_empty():
		return 0.0
	var biomas: Array = perfil.get("biomas", [])
	if not biomas.is_empty() and not biomas.has(bioma):
		return 0.0
	return float(perfil.get("multiplicador", 0.0))

static func validar_catalogo_lunar(criatura: Dictionary) -> bool:
	var exclusivo := str(criatura.get("eventoCelesteExclusivo", ""))
	if exclusivo.is_empty():
		return not bool(criatura.get("somenteDuranteEventoLunar", false))
	if not PERFIS_LUNARES.has(exclusivo):
		return false
	return bool(criatura.get("somenteDuranteEventoLunar", false)) and str(criatura.get("periodoAtividade", "")) == "noturna"
