extends RefCounted
class_name GeradorEquipamentosCriaturas

## Gera equipamento determinístico a partir da identidade anatômica e elemental da criatura.
## O servidor sorteia a raridade; o cliente nunca escolhe a recompensa.
const CatalogoGerados = preload("res://scripts/catalogo_equipamentos_gerados.gd")
static var CACHE: Dictionary = {}

const ELEMENTOS := {
	"fogo": {"material":"escama ígnea","prefixo":"Flamejante","atributo":"forca","efeito":"brasas"},
	"gelo": {"material":"cristal glacial","prefixo":"Glacial","atributo":"inteligencia","efeito":"congelamento"},
	"veneno": {"material":"quitina tóxica","prefixo":"Peçonhento","atributo":"agilidade","efeito":"veneno"},
	"raio": {"material":"núcleo elétrico","prefixo":"Tempestuoso","atributo":"agilidade","efeito":"eletricidade"},
	"terra": {"material":"minério pétreo","prefixo":"Rochedo","atributo":"vitalidade","efeito":"impacto"},
	"arcano": {"material":"cristal arcano","prefixo":"Rúnico","atributo":"inteligencia","efeito":"energia_arcana"},
	"sombra": {"material":"essência umbral","prefixo":"Umbral","atributo":"espirito","efeito":"dreno"},
	"agua": {"material":"pérola abissal","prefixo":"Abissal","atributo":"espirito","efeito":"maré"},
	"gelatina": {"material":"gel viscoso de slime","prefixo":"Gelatinoso","atributo":"vitalidade","efeito":"lentidao_viscosa","familiaVisual":"gel_translucido"}
}

const FORMAS := {
	"arma": {"nome":"Lâmina","tipo":"arma","categoria":"fisica","slot":"mao_principal","maos":1,"dano":10},
	"armadura": {"nome":"Couraça","tipo":"armadura","categoria":"medio","slot":"torso","defesa":6,"peso":2},
	"escudo": {"nome":"Égide","tipo":"escudo","categoria":"medio","slot":"mao_secundaria","defesa":7},
	"acessorio": {"nome":"Relicário","tipo":"acessorio","categoria":"reliquia","slot":"bracelete","bonus":{}}
}

## Probabilidade condicional de raridade quando um equipamento é gerado.
## Criaturas fracas mantêm uma chance real, mas minúscula, de World: E=0,2% e A=0,5%.
## Cada linha soma 100%; rank melhora a distribuição sem bloquear raridades altas.
const DISTRIBUICAO_RARIDADE := {
	"E": {"comum":0.600,"incomum":0.220,"raro":0.120,"epico":0.045,"lendario":0.010,"mitico":0.003,"world":0.002},
	"D": {"comum":0.520,"incomum":0.230,"raro":0.140,"epico":0.070,"lendario":0.025,"mitico":0.0125,"world":0.0025},
	"C": {"comum":0.440,"incomum":0.240,"raro":0.160,"epico":0.100,"lendario":0.035,"mitico":0.022,"world":0.003},
	"B": {"comum":0.360,"incomum":0.230,"raro":0.180,"epico":0.130,"lendario":0.055,"mitico":0.041,"world":0.004},
	"A": {"comum":0.280,"incomum":0.210,"raro":0.190,"epico":0.160,"lendario":0.080,"mitico":0.075,"world":0.005},
	"S": {"comum":0.220,"incomum":0.200,"raro":0.190,"epico":0.180,"lendario":0.100,"mitico":0.100,"world":0.010},
	"SS": {"comum":0.180,"incomum":0.180,"raro":0.190,"epico":0.180,"lendario":0.120,"mitico":0.125,"world":0.025},
	"SSS": {"comum":0.150,"incomum":0.170,"raro":0.180,"epico":0.180,"lendario":0.130,"mitico":0.140,"world":0.050}
}
const RARIDADES := ["comum", "incomum", "raro", "epico", "lendario", "mitico", "world"]

static func criar_drop(criatura: Dictionary, nivel_jogador: int, semente: int = 0, forma: String = "arma", raridade_forcada: String = "", incluir_world: bool = true) -> Dictionary:
	var raridade := raridade_forcada.to_lower() if not raridade_forcada.is_empty() else sortear_raridade(criatura, semente, incluir_world)
	if raridade.is_empty():
		return {}
	var item := criar_projeto(criatura, nivel_jogador, semente, forma, raridade)
	if item.is_empty():
		return {}
	item["chanceRaridade"] = chance_raridade(criatura, raridade)
	item["rankCriaturaOrigem"] = str(criatura.get("rank", "E")).to_upper()
	item["dropGeradoNoServidor"] = true
	return item


static func sortear_raridade(criatura: Dictionary, semente: int, incluir_world: bool = true) -> String:
	var distribuicao := _distribuicao_para_criatura(criatura)
	if distribuicao.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var total := 1.0 if incluir_world else 1.0 - float(distribuicao.get("world", 0.0))
	var rolagem := rng.randf() * total
	var acumulado := 0.0
	for raridade in RARIDADES:
		if raridade == "world" and not incluir_world:
			continue
		acumulado += float(distribuicao.get(raridade, 0.0))
		if rolagem < acumulado:
			return raridade
	return "world" if incluir_world else "mitico"


static func chance_world_por_rank(criatura: Dictionary) -> float:
	return chance_raridade(criatura, "world")


static func chance_raridade(criatura: Dictionary, raridade: String) -> float:
	var distribuicao := _distribuicao_para_criatura(criatura)
	var chance := float(distribuicao.get(raridade.to_lower(), 0.0))
	if raridade.to_lower() != "world":
		chance /= maxf(0.000001, 1.0 - float(distribuicao.get("world", 0.0)))
	return chance


static func criar_projeto(criatura: Dictionary, nivel_jogador: int, semente: int = 0, forma: String = "arma", raridade_forcada: String = "") -> Dictionary:
	var criatura_id := str(criatura.get("id", "")).strip_edges().to_lower()
	if criatura_id.is_empty() or not FORMAS.has(forma):
		return {}
	var elemento := _resolver_elemento(criatura)
	var rank := str(criatura.get("rank", "E")).to_upper()
	var raridade := raridade_forcada.to_lower() if not raridade_forcada.is_empty() else _raridade_por_rank(rank)
	if not RARIDADES.has(raridade):
		return {}
	var nivel := clampi(nivel_jogador, 1, 100)
	var chave := "%s|%s|%s|%s|%d|%d" % [criatura_id, elemento, forma, raridade, nivel, semente]
	if CACHE.has(chave):
		return CACHE[chave].duplicate(true)
	var traco: Dictionary = ELEMENTOS[elemento]
	var base: Dictionary = FORMAS[forma].duplicate(true)
	var multiplicador := _multiplicador_raridade(raridade)
	var escala := 1.0 + float(nivel - 1) * 0.035
	var atributo := str(traco["atributo"])
	var nome_criatura := str(criatura.get("nome", "Criatura"))
	var nome := "%s %s de %s" % [str(traco["prefixo"]), str(base["nome"]), nome_criatura]
	if raridade == "world":
		nome = "World: %s" % nome
	var id := "gerado_%s_%s_%s_%s_n%d_s%d" % [_slug(criatura_id), elemento, forma, raridade, nivel, semente]
	var item := base.duplicate(true)
	item["id"] = id
	item["nome"] = nome
	item["raridade"] = raridade
	item["nivelRequerido"] = maxi(1, nivel - 2)
	item["origemCriaturaId"] = criatura_id
	item["origemEspecieId"] = str(criatura.get("especieId", criatura_id))
	item["elemento"] = elemento
	item["materialOrigem"] = str(traco["material"])
	item["atributoPrincipal"] = atributo
	item["efeitoEspecial"] = str(traco["efeito"])
	item["familiaVisual"] = str(traco.get("familiaVisual", elemento))
	item["propriedadesAnatomicas"] = _propriedades_anatomicas(elemento, raridade)
	item["sementeProjeto"] = semente
	item["bonus"] = {}
	if forma == "arma":
		item["categoria"] = "hibrida" if elemento in ["fogo","gelo","raio","arcano","sombra","agua","gelatina"] else "fisica"
		item["dano"] = clampi(roundi(float(base["dano"]) * escala * multiplicador), 1, 250)
		item["bonus"] = {atributo: maxi(1, roundi(float(nivel) * 0.08 * multiplicador))}
	elif forma == "armadura" or forma == "escudo":
		item["defesa"] = clampi(roundi(float(base["defesa"]) * escala * multiplicador), 1, 200)
		item["bonus"] = {atributo: maxi(1, roundi(float(nivel) * 0.04 * multiplicador))}
	else:
		item["bonus"] = {atributo: maxi(1, roundi(float(nivel) * 0.10 * multiplicador))}
	item["chaveCache"] = chave
	CACHE[chave] = item.duplicate(true)
	CatalogoGerados.registrar(item)
	return item


static func _resolver_elemento(criatura: Dictionary) -> String:
	var elemento := str(criatura.get("elemento", criatura.get("afinidade", ""))).to_lower()
	if ELEMENTOS.has(elemento):
		return elemento
	var identidade := "%s %s %s %s" % [
		str(criatura.get("id", "")), str(criatura.get("nome", "")),
		str(criatura.get("especieId", "")), str(criatura.get("familia", ""))
	]
	identidade = identidade.to_lower()
	if identidade.contains("slime") or identidade.contains("gelatina"):
		return "gelatina"
	if str(criatura.get("tipo", "")) == "magico":
		return "arcano"
	return "terra"


static func _propriedades_anatomicas(elemento: String, raridade: String) -> Dictionary:
	if elemento == "gelatina":
		var intensidade := 1.0 + float(RARIDADES.find(raridade)) * 0.35
		return {
			"elasticidade": snappedf(intensidade, 0.01),
			"viscosidade": snappedf(intensidade * 0.8, 0.01),
			"translucidez": true,
			"amorteceImpacto": true,
			"efeitoLentidao": true,
			"absorveForma": raridade in ["mitico", "world"]
		}
	return {"herdadoDaCriatura": elemento, "raridadeAmplificaPropriedade": true}


static func _distribuicao_para_criatura(criatura: Dictionary) -> Dictionary:
	var rank := str(criatura.get("rank", "E")).to_upper()
	if not DISTRIBUICAO_RARIDADE.has(rank):
		rank = "E"
	var base: Dictionary = DISTRIBUICAO_RARIDADE[rank]
	var copia := base.duplicate(true)
	var soma := 0.0
	for valor in copia.values():
		soma += float(valor)
	if not is_equal_approx(soma, 1.0):
		return {}
	return copia


static func limpar_cache_sessao() -> void:
	CACHE.clear()


static func _raridade_por_rank(rank: String) -> String:
	match rank:
		"SSS", "SS": return "mitico"
		"S": return "lendario"
		"A", "B": return "epico"
		"C", "D": return "raro"
		_: return "comum"


static func _multiplicador_raridade(raridade: String) -> float:
	match raridade:
		"comum": return 1.0
		"incomum": return 1.10
		"raro": return 1.25
		"epico": return 1.55
		"lendario": return 1.9
		"mitico": return 2.3
		"world": return 3.0
		_: return 1.0


static func _slug(valor: String) -> String:
	var resultado := ""
	for caractere in valor:
		var codigo := caractere.unicode_at(0)
		if (codigo >= 48 and codigo <= 57) or (codigo >= 97 and codigo <= 122) or codigo == 95:
			resultado += caractere
		elif codigo >= 65 and codigo <= 90:
			resultado += caractere.to_lower()
		elif not resultado.ends_with("_"):
			resultado += "_"
	return resultado.trim_prefix("_").trim_suffix("_")
