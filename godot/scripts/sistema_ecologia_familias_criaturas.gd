extends RefCounted
## Define a ecologia de cada família: frequência por habitat, atributos e
## materiais obtidos de partes corporais reais. A seleção é determinística por slot.
const CATALOGO_FAMILIAS = preload("res://scripts/catalogo_familias_criaturas_25d.gd")
const SISTEMA_DROPS = preload("res://scripts/sistema_drops.gd")
const CHANCES_DROP_BASE := [0.42, 0.28, 0.16]

const GRUPO_POR_FAMILIA := {
	"bestial":"quadrupede", "mamiferoide":"quadrupede", "reptiliano":"reptiliano",
	"golem":"construto", "construto_arcano":"arcano", "cristalino":"cristal",
	"humanoide":"humanoide", "oni":"humanoide", "gigante":"gigante",
	"alien":"alien", "anfibio":"anfibio", "parasitario":"parasita", "quimerico":"quimera", "metamorfico":"metamorfico",
	"abissal":"tentaculo", "moluscoide":"tentaculo", "cefalopode":"tentaculo", "aquatico":"aquatico",
	"crustaceo":"carapaca", "equinodermo":"radial", "insetoide":"carapaca", "aracnideo":"aracnideo",
	"draconico":"draconico", "aviano":"aviano", "predador_planador":"aviano", "serpentino":"serpentino",
	"vegetal":"vegetal", "fungoide":"fungo", "coralino":"colonia", "colmeia":"colonia",
	"espectral":"sombrio", "ossuario":"ossuario", "morto_vivo":"ossuario", "demonico":"sombrio", "celestial":"arcano",
	"cosmico":"cosmico", "elemental":"elemental", "umbral":"sombrio", "onirico":"onirico",
	"gelatinoso":"gelatina", "sanguineo":"gelatina", "vermiforme":"vermiforme", "subterraneo":"escavador",
	"enxame":"enxame", "mimetico":"mimetico", "armadura_viva":"construto",
	"relicario_vivo":"construto", "mecanico_organico":"mecanico", "maquina":"mecanico"
}

## Pesos relativos, não percentuais fixos. A chance percentual real é calculada
## dentro do conjunto compatível com o habitat de cada slot.
const PESO_BASE := {
	"bestial":24, "golem":4, "humanoide":8, "alien":1, "abissal":1,
	"gigante":1, "insetoide":15, "draconico":2, "vegetal":12, "espectral":3,
	"cosmico":0.15, "anfibio":7, "aviano":9, "serpentino":7, "gelatinoso":5,
	"fungoide":9, "cristalino":2, "subterraneo":6, "parasitario":3, "enxame":4,
	"quimerico":0.8, "morto_vivo":4, "elemental":2, "demonico":1.2, "celestial":0.5,
	"aracnideo":11, "moluscoide":2, "crustaceo":2, "equinodermo":1,
	"vermiforme":5, "cefalopode":1.5, "mimetico":1.2, "armadura_viva":1.5,
	"umbral":1.2, "oni":2, "construto_arcano":1, "relicario_vivo":0.6,
	"mecanico_organico":1.2, "colmeia":3, "reptiliano":12, "mamiferoide":18,
	"sanguineo":0.7, "onirico":0.5, "metamorfico":1.1, "aquatico":2,
	"coralino":0.8, "maquina":1, "ossuario":2, "predador_planador":4
}

const GRUPOS_POR_HABITAT := {
	"floresta":["anfibio","onirico","quadrupede","reptiliano","humanoide","carapaca","aracnideo","draconico","aviano","serpentino","vegetal","fungo","parasita","quimera","sombrio","gelatina","vermiforme","enxame","metamorfico","aviano"],
	"montanha":["cosmico","onirico","quadrupede","reptiliano","humanoide","construto","cristal","gigante","draconico","aviano","serpentino","elemental","arcano","escavador","ossuario","mecanico"],
	"caverna":["onirico","construto","cristal","alien","parasita","carapaca","aracnideo","vermiforme","escavador","sombrio","ossuario","gelatina","mimetico","mecanico","arcano","quimera"],
	"ruinas":["cosmico","onirico","humanoide","construto","arcano","mecanico","ossuario","sombrio","mimetico","alien","parasita","quimera","gigante","enxame"],
	"deserto":["quadrupede","reptiliano","humanoide","carapaca","aracnideo","serpentino","elemental","escavador","vermiforme","parasita","draconico","aviano","gigante"],
	"aquatico":["anfibio","aquatico","tentaculo","carapaca","radial","anfibio","gelatina","abissal","colonia","serpentino"],
	"qualquer":["anfibio","quadrupede","reptiliano","humanoide","construto","cristal","alien","gigante","carapaca","aracnideo","draconico","aviano","serpentino","vegetal","fungo","sombrio","cosmico","anfibio","gelatina","parasita","enxame","quimera","ossuario","elemental","arcano","vermiforme","escavador","mimetico","mecanico","colonia","aquatico","tentaculo","radial","onirico","metamorfico","mimetico"]
}

const ATRIBUTOS_POR_GRUPO := {
	"quadrupede":{"vida":1.10,"ataque":1.08,"defesa":1.0,"agilidade":1.08,"poderMagico":0.85,"manaMaxima":0.8},
	"reptiliano":{"vida":1.08,"ataque":1.12,"defesa":1.08,"agilidade":0.98,"poderMagico":0.9,"manaMaxima":0.85},
	"humanoide":{"vida":1.0,"ataque":1.05,"defesa":0.98,"agilidade":1.04,"poderMagico":1.0,"manaMaxima":1.0},
	"gigante":{"vida":1.85,"ataque":1.55,"defesa":1.4,"agilidade":0.58,"poderMagico":0.9,"manaMaxima":0.8},
	"construto":{"vida":1.45,"ataque":1.15,"defesa":1.65,"agilidade":0.68,"poderMagico":1.12,"manaMaxima":1.1},
	"arcano":{"vida":0.92,"ataque":0.95,"defesa":1.12,"agilidade":1.0,"poderMagico":1.65,"manaMaxima":1.7},
	"cristal":{"vida":1.18,"ataque":1.0,"defesa":1.55,"agilidade":0.78,"poderMagico":1.45,"manaMaxima":1.3},
	"alien":{"vida":1.12,"ataque":1.2,"defesa":1.0,"agilidade":1.25,"poderMagico":1.2,"manaMaxima":1.2},
	"parasita":{"vida":0.72,"ataque":0.9,"defesa":0.75,"agilidade":1.5,"poderMagico":1.05,"manaMaxima":1.0},
	"quimera":{"vida":1.35,"ataque":1.3,"defesa":1.18,"agilidade":1.12,"poderMagico":1.15,"manaMaxima":1.12},
	"tentaculo":{"vida":1.15,"ataque":1.08,"defesa":0.92,"agilidade":1.08,"poderMagico":1.35,"manaMaxima":1.3},
	"anfibio":{"vida":1.0,"ataque":0.98,"defesa":0.92,"agilidade":1.22,"poderMagico":1.12,"manaMaxima":1.08},
	"aquatico":{"vida":1.12,"ataque":1.08,"defesa":0.95,"agilidade":1.28,"poderMagico":1.0,"manaMaxima":1.05},
	"carapaca":{"vida":1.12,"ataque":1.02,"defesa":1.5,"agilidade":0.82,"poderMagico":0.82,"manaMaxima":0.8},
	"radial":{"vida":1.08,"ataque":0.9,"defesa":1.35,"agilidade":0.82,"poderMagico":1.05,"manaMaxima":1.0},
	"aracnideo":{"vida":0.95,"ataque":1.12,"defesa":0.98,"agilidade":1.42,"poderMagico":1.05,"manaMaxima":0.95},
	"draconico":{"vida":1.45,"ataque":1.38,"defesa":1.25,"agilidade":1.02,"poderMagico":1.3,"manaMaxima":1.25},
	"aviano":{"vida":0.88,"ataque":1.0,"defesa":0.82,"agilidade":1.65,"poderMagico":1.05,"manaMaxima":1.0},
	"serpentino":{"vida":1.02,"ataque":1.08,"defesa":0.92,"agilidade":1.28,"poderMagico":1.0,"manaMaxima":0.95},
	"vegetal":{"vida":1.28,"ataque":0.92,"defesa":1.18,"agilidade":0.72,"poderMagico":1.25,"manaMaxima":1.2},
	"fungo":{"vida":1.05,"ataque":0.88,"defesa":0.95,"agilidade":0.8,"poderMagico":1.45,"manaMaxima":1.35},
	"sombrio":{"vida":0.95,"ataque":1.2,"defesa":0.85,"agilidade":1.28,"poderMagico":1.4,"manaMaxima":1.3},
	"cosmico":{"vida":1.55,"ataque":1.35,"defesa":1.35,"agilidade":1.0,"poderMagico":1.8,"manaMaxima":1.8},
	"elemental":{"vida":1.0,"ataque":1.15,"defesa":1.0,"agilidade":1.08,"poderMagico":1.6,"manaMaxima":1.55},
	"gelatina":{"vida":1.1,"ataque":0.9,"defesa":1.15,"agilidade":0.92,"poderMagico":1.22,"manaMaxima":1.25},
	"vermiforme":{"vida":1.15,"ataque":1.08,"defesa":1.0,"agilidade":0.85,"poderMagico":0.85,"manaMaxima":0.8},
	"escavador":{"vida":1.25,"ataque":1.12,"defesa":1.18,"agilidade":0.9,"poderMagico":0.82,"manaMaxima":0.8},
	"enxame":{"vida":0.75,"ataque":1.18,"defesa":0.65,"agilidade":1.55,"poderMagico":0.95,"manaMaxima":0.9},
	"ossuario":{"vida":1.12,"ataque":1.0,"defesa":1.15,"agilidade":0.82,"poderMagico":1.2,"manaMaxima":1.15},
	"mimetico":{"vida":1.0,"ataque":1.28,"defesa":1.0,"agilidade":1.12,"poderMagico":1.12,"manaMaxima":1.0},
	"mecanico":{"vida":1.35,"ataque":1.22,"defesa":1.35,"agilidade":0.92,"poderMagico":1.0,"manaMaxima":1.05},
	"colonia":{"vida":1.25,"ataque":0.95,"defesa":1.25,"agilidade":0.72,"poderMagico":1.18,"manaMaxima":1.2},
	"onirico":{"vida":0.88,"ataque":1.0,"defesa":0.82,"agilidade":1.35,"poderMagico":1.7,"manaMaxima":1.6},
	"metamorfico":{"vida":1.08,"ataque":1.1,"defesa":1.08,"agilidade":1.12,"poderMagico":1.0,"manaMaxima":1.0}
}

## Cada grupo entrega três materiais de famílias diferentes, sempre associados
## a partes que o validador de anatomia reconhece.
const DROPS_POR_GRUPO := {
	"quadrupede":[["couro","pele","couro"],["osso","ossos","osso"],["garra","garras","garra"]],
	"reptiliano":[["escama","escamas","escama"],["presa","dentes","presa"],["garra","garras","garra"]],
	"humanoide":[["couro","pele","couro"],["osso","ossos","osso"],["presa","dentes","presa"]],
	"gigante":[["couro","pele","couro_colossal"],["osso","ossos","osso_colossal"],["garra","garras","garra_colossal"]],
	"construto":[["carapaca","carapaca","placa"],["cristal","cristais","fragmento"],["essencia_arcana","nucleo","nucleo"]],
	"arcano":[["cristal","cristais","cristal"],["essencia_arcana","nucleo","essencia"],["essencia_elemental","nucleo","fragmento_elemental"]],
	"cristal":[["cristal","cristais","cristal"],["essencia_arcana","nucleo","essencia_cristalina"],["essencia_elemental","nucleo","poeira_elemental"]],
	"alien":[["tecido","tecido_muscular","tecido_xeno"],["veneno","glandulas","secrecao_xeno"],["essencia_arcana","nucleo","nucleo_xeno"]],
	"parasita":[["veneno","glandulas","secrecao_parasitaria"],["tecido","tecido_muscular","tecido_simbionte"],["carapaca","carapaca","placa_parasitaria"]],
	"quimera":[["couro","pele","couro_quimerico"],["osso","ossos","osso_quimerico"],["essencia_arcana","nucleo","essencia_hibrida"]],
	"tentaculo":[["tecido","tecido_muscular","tecido_tentacular"],["essencia_arcana","olhos","olho_abissal"],["veneno","glandulas","muco_toxico"]],
	"anfibio":[["tecido","pele","pele_umida"],["veneno","glandulas","secrecao_anfibia"],["osso","ossos","osso_anfibio"]],
	"aquatico":[["escama","escamas","escama_aquatica"],["tecido","tecido_muscular","carne_aquatica"],["veneno","glandulas","secrecao_aquatica"]],
	"carapaca":[["carapaca","carapaca","placa_quitinosa"],["veneno","glandulas","glandula"],["tecido","tecido_muscular","fibra_quitinosa"]],
	"radial":[["carapaca","carapaca","placa_radial"],["essencia_elemental","nucleo","nucleo_radial"],["tecido","tecido_muscular","fibra_radial"]],
	"aracnideo":[["carapaca","carapaca","quitina_aracnidea"],["veneno","glandulas","veneno_aracnideo"],["tecido","tecido_muscular","seda_viva"]],
	"draconico":[["escama","escamas","escama_draconica"],["chifre","chifres","chifre_draconico"],["garra","garras","garra_draconica"]],
	"aviano":[["tecido","penas","pena"],["osso","ossos","osso_aereo"],["garra","garras","garra_aerea"]],
	"serpentino":[["escama","escamas","escama_serpentina"],["veneno","glandulas","veneno_serpentino"],["couro","pele","couro_serpentino"]],
	"vegetal":[["tecido","pele","fibra_viva"],["essencia_elemental","nucleo","seiva_elemental"],["veneno","glandulas","seiva_toxica"]],
	"fungo":[["tecido","pele","micelio_denso"],["essencia_elemental","nucleo","esporo_arcano"],["veneno","glandulas","toxina_fungica"]],
	"sombrio":[["essencia_arcana","nucleo","essencia_sombria"],["tecido","pele","tecido_umbral"],["osso","ossos","osso_sombrio"]],
	"cosmico":[["essencia_arcana","nucleo","essencia_cosmica"],["cristal","cristais","fragmento_estelar"],["essencia_elemental","nucleo","poeira_nebulosa"]],
	"elemental":[["essencia_elemental","nucleo","essencia_elemental"],["cristal","cristais","cristal_elemental"],["essencia_arcana","olhos","olho_elemental"]],
	"gelatina":[["tecido","tecido_muscular","gel_coeso"],["essencia_arcana","nucleo","nucleo_viscoso"],["veneno","glandulas","secrecao_viva"]],
	"vermiforme":[["tecido","tecido_muscular","fibra_anular"],["carapaca","carapaca","anel_quitinoso"],["veneno","glandulas","secrecao_vermiforme"]],
	"escavador":[["carapaca","carapaca","placa_subterranea"],["veneno","glandulas","secrecao_cavernosa"],["garra","garras","garra_escavadora"]],
	"enxame":[["carapaca","carapaca","quitina_coletiva"],["tecido","tecido_muscular","biomassa_coletiva"],["veneno","glandulas","toxina_coletiva"]],
	"ossuario":[["osso","ossos","osso_ancestral"],["essencia_arcana","nucleo","essencia_necrotica"],["tecido","pele","tecido_reanimado"]],
	"mimetico":[["carapaca","carapaca","placa_mimetica"],["tecido","tecido_muscular","tecido_camaleonico"],["essencia_arcana","nucleo","nucleo_mimetico"]],
	"mecanico":[["carapaca","carapaca","liga_viva"],["cristal","cristais","cristal_condutor"],["essencia_arcana","nucleo","nucleo_mecanico"]],
	"colonia":[["carapaca","carapaca","estrutura_colonial"],["veneno","glandulas","secrecao_colonial"],["tecido","pele","tecido_coletivo"]],
	"onirico":[["essencia_arcana","olhos","poeira_onirica"],["tecido","pele","tecido_dos_sonhos"],["essencia_elemental","nucleo","fragmento_onirico"]],
	"metamorfico":[["tecido","tecido_muscular","tecido_metamorfico"],["carapaca","carapaca","casca_de_casulo"],["veneno","glandulas","secrecao_metamorfica"]]
}

const PARTES_POR_GRUPO := {
	"quadrupede":["pele","ossos","garras","presas","cauda"],
	"reptiliano":["escamas","dentes","garras","cauda","crista"],
	"humanoide":["pele","ossos","dentes","garras","chifres"],
	"gigante":["pele","ossos","garras","dentes","chifres"],
	"construto":["carapaca","cristais","nucleo","olhos"],
	"arcano":["cristais","nucleo","olhos","sangue"],
	"cristal":["cristais","nucleo","olhos"],
	"alien":["pele","tecido_muscular","glandulas","nucleo","antenas"],
	"parasita":["pele","tecido_muscular","glandulas","carapaca","veneno"],
	"quimera":["pele","ossos","garras","dentes","nucleo"],
	"tentaculo":["tecido_muscular","tentaculos","olhos","glandulas","veneno"],
	"anfibio":["pele","glandulas","tecido_muscular","ossos","olhos"],
	"aquatico":["escamas","tecido_muscular","glandulas","barbatanas","branquias"],
	"carapaca":["carapaca","glandulas","tecido_muscular","antenas","garras"],
	"radial":["carapaca","nucleo","tecido_muscular","olhos"],
	"aracnideo":["carapaca","glandulas","tecido_muscular","garras","veneno"],
	"draconico":["escamas","chifres","garras","asas","cauda"],
	"aviano":["penas","ossos","garras","asas"],
	"serpentino":["escamas","glandulas","pele","dentes","cauda"],
	"vegetal":["pele","nucleo","glandulas","tecido_muscular","crista"],
	"fungo":["pele","nucleo","glandulas","tecido_muscular","olhos"],
	"sombrio":["nucleo","pele","ossos","olhos","garras"],
	"cosmico":["nucleo","cristais","olhos","sangue","tentaculos"],
	"elemental":["nucleo","cristais","olhos","sangue"],
	"gelatina":["tecido_muscular","nucleo","glandulas","pele","olhos"],
	"vermiforme":["tecido_muscular","carapaca","glandulas","pele","dentes"],
	"escavador":["carapaca","glandulas","garras","antenas","tecido_muscular"],
	"enxame":["carapaca","tecido_muscular","glandulas","asas","antenas"],
	"ossuario":["ossos","nucleo","pele","garras","dentes"],
	"mimetico":["carapaca","tecido_muscular","nucleo","garras","olhos"],
	"mecanico":["carapaca","cristais","nucleo","tecido_muscular","olhos"],
	"colonia":["carapaca","glandulas","pele","nucleo","tecido_muscular"],
	"onirico":["olhos","pele","nucleo","cristais","tentaculos"],
	"metamorfico":["tecido_muscular","carapaca","glandulas","pele","nucleo"]
}

static func _categoria_habitat(contexto: Dictionary) -> String:
	var texto := " ".join([
		str(contexto.get("ecossistemaId", contexto.get("ecosystemId", ""))),
		str(contexto.get("bioma", contexto.get("biome", ""))),
		str(contexto.get("habitat", "")),
		str(contexto.get("terreno", ""))
	]).to_lower()
	var aquatico := bool(contexto.get("agua", false)) and ("mar_eternal" in texto or "oceano" in texto or "marinho" in texto or "recife" in texto)
	if aquatico:
		return "aquatico"
	if "deserto" in texto or "duna" in texto or "arido" in texto:
		return "deserto"
	if "montanha" in texto or "gelido" in texto or "neve" in texto or "penhasco" in texto:
		return "montanha"
	if "caverna" in texto or "mina" in texto or "subterr" in texto or "tunel" in texto:
		return "caverna"
	if "ruina" in texto or "imperio" in texto or "urbano" in texto or "cidade" in texto:
		return "ruinas"
	if bool(contexto.get("agua", false)):
		return "aquatico"
	return "floresta"


static func selecionar_familia(contexto: Dictionary) -> Dictionary:
	var categoria := _categoria_habitat(contexto)
	var grupos: Array = GRUPOS_POR_HABITAT.get(categoria, GRUPOS_POR_HABITAT["floresta"])
	var candidatos: Array = []
	var peso_total := 0.0
	var familias_excluidas: Array = contexto.get("familiasExcluidas", []) if contexto.get("familiasExcluidas", []) is Array else []
	for familia in PESO_BASE:
		if familias_excluidas.has(str(familia)):
			continue
		var grupo := str(GRUPO_POR_FAMILIA.get(familia, ""))
		if grupo.is_empty() or not grupos.has(grupo):
			continue
		var peso := float(PESO_BASE[familia])
		if categoria == "aquatico" and familia in ["abissal","cefalopode","coralino","equinodermo","moluscoide"]:
			peso *= 0.35
		if bool(contexto.get("noturno", false)) and familia in ["espectral","morto_vivo","umbral","onirico","sanguineo"]:
			peso *= 2.2
		if bool(contexto.get("noturno", false)) and familia in ["aviano","predador_planador"]:
			peso *= 0.65
		if categoria == "floresta" and familia in ["cosmico","celestial","relicario_vivo","onirico"]:
			peso *= 0.25
		if categoria == "deserto" and familia in ["anfibio","fungoide","vegetal"]:
			peso *= 0.35
		if categoria == "montanha" and familia in ["gigante","draconico","aviano","cristalino"]:
			peso *= 1.8
		if categoria == "caverna" and familia in ["subterraneo","vermiforme","aracnideo","cristalino","golem"]:
			peso *= 1.8
		if categoria == "ruinas" and familia in ["armadura_viva","mimetico","morto_vivo","maquina","relicario_vivo"]:
			peso *= 1.8
		if peso <= 0.0:
			continue
		candidatos.append({"id":str(familia),"peso":peso})
		peso_total += peso
	if candidatos.is_empty() or peso_total <= 0.0:
		return {}
	var semente_texto := "%s|%s|%s|%s|%s|%s" % [
		str(contexto.get("ecossistemaId", contexto.get("ecosystemId", ""))),
		str(contexto.get("bioma", contexto.get("biome", ""))),
		str(contexto.get("habitat", "")),
		str(contexto.get("variationSlot", "")),
		str(contexto.get("sementeEcologia", 0)),
		str(contexto.get("noturno", false))
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(semente_texto.hash())
	var rolagem := rng.randf() * peso_total
	var acumulado := 0.0
	for candidato in candidatos:
		acumulado += float(candidato["peso"])
		if rolagem <= acumulado:
			var id := str(candidato["id"])
			var grupo := str(GRUPO_POR_FAMILIA[id])
			return {
				"familiaVisualId":id,
				"grupoAnatomico":grupo,
				"pesoRelativo":float(candidato["peso"]),
				"chanceAparicaoPercentual":snappedf(float(candidato["peso"]) / peso_total * 100.0, 0.01),
				"categoriaHabitat":categoria,
				"modificadoresAtributos":ATRIBUTOS_POR_GRUPO.get(grupo, {}).duplicate(true),
				"partesCorporais":PARTES_POR_GRUPO.get(grupo, []).duplicate(true),
				"materiaisEsperados":DROPS_POR_GRUPO.get(grupo, []).duplicate(true)
			}
	return {}


static func aplicar_perfil(criatura: Dictionary, contexto: Dictionary = {}) -> Dictionary:
	var dados := criatura.duplicate(true)
	var familia := str(contexto.get("familiaVisualPreferida", dados.get("familiaVisualId", ""))).strip_edges().to_lower()
	if not CATALOGO_FAMILIAS.FAMILIAS.has(familia):
		familia = CATALOGO_FAMILIAS.resolver_familia(dados)
	if not CATALOGO_FAMILIAS.FAMILIAS.has(familia):
		return {}
	var grupo := str(GRUPO_POR_FAMILIA.get(familia, "quadrupede"))
	var atributos: Dictionary = ATRIBUTOS_POR_GRUPO.get(grupo, {}).duplicate(true)
	if not bool(dados.get("atributosFamiliaAplicados", false)):
		for atributo in atributos:
			var base := float(dados.get(atributo, 0))
			if atributo in ["vida","ataque","defesa","agilidade","poderMagico","manaMaxima"] and base > 0.0:
				dados[atributo] = maxi(1, roundi(base * float(atributos[atributo])))
		if dados.has("vidaMaxima") and float(dados.get("vidaMaxima", 0)) > 0.0:
			dados["vidaMaxima"] = maxi(1, roundi(float(dados["vidaMaxima"]) * float(atributos.get("vida", 1.0))))
		dados["atributosFamiliaAplicados"] = true
	dados["modificadoresAtributosFamilia"] = atributos.duplicate(true)
	dados["familiaVisualId"] = familia
	dados["grupoAnatomico"] = grupo
	dados["chanceAparicaoPercentual"] = float(contexto.get("chanceAparicaoPercentual", dados.get("chanceAparicaoPercentual", 0.0)))
	var anatomia: Dictionary = dados.get("anatomia", {}).duplicate(true) if dados.get("anatomia", {}) is Dictionary else {}
	var partes_originais: Array = anatomia.get("partesCorporais", []).duplicate(true) if anatomia.get("partesCorporais", []) is Array else []
	var partes: Array = []
	# Partes que sustentam os materiais da família vêm primeiro.
	for parte in PARTES_POR_GRUPO.get(grupo, []):
		if not partes.has(parte):
			partes.append(parte)
	# Habilidades continuam anatomicamente válidas após a normalização.
	var habilidades: Array = dados.get("habilidades", []) if dados.get("habilidades", []) is Array else []
	for habilidade in habilidades:
		if not (habilidade is Dictionary):
			continue
		var parte_ataque := str(habilidade.get("parteAtaque", ""))
		if not parte_ataque.is_empty() and not partes.has(parte_ataque):
			partes.append(parte_ataque)
		var partes_necessarias: Array = habilidade.get("partesNecessarias", []) if habilidade.get("partesNecessarias", []) is Array else []
		for parte_necessaria in partes_necessarias:
			if not partes.has(str(parte_necessaria)):
				partes.append(str(parte_necessaria))
	for parte_original in partes_originais:
		if not partes.has(str(parte_original)):
			partes.append(str(parte_original))
	if partes.size() > 24:
		return {}
	anatomia["partesCorporais"] = partes
	anatomia["grupoAnatomico"] = grupo
	dados["anatomia"] = anatomia
	var tabela: Array = dados.get("tabelaDrops", []).duplicate(true) if dados.get("tabelaDrops", []) is Array else []
	var raridade_por_rank := {"E":"comum","D":"incomum","C":"raro","B":"epico","A":"lendario","S":"mitico","SS":"divino","SSS":"divino"}
	var raridade_material := str(raridade_por_rank.get(str(dados.get("rank","E")).to_upper(), "comum"))
	var modelos_drop: Array = DROPS_POR_GRUPO.get(grupo, [])
	while tabela.size() > 197:
		var indice_remocao := -1
		for indice in range(tabela.size() - 1, -1, -1):
			var entrada_existente: Variant = tabela[indice]
			if entrada_existente is Dictionary and str(entrada_existente.get("categoria", "material")).to_lower() == "material":
				indice_remocao = indice
				break
		if indice_remocao < 0:
			return {}
		tabela.remove_at(indice_remocao)
	for indice_drop in range(modelos_drop.size()):
		var modelo_drop: Array = modelos_drop[indice_drop]
		var familia_material := str(modelo_drop[0])
		var parte := str(modelo_drop[1])
		var sufixo := str(modelo_drop[2])
		var atributo_por_material := {
			"couro":"vida", "tecido":"vida", "osso":"defesa", "carapaca":"defesa",
			"escama":"defesa", "cristal":"poderMagico", "essencia_arcana":"poderMagico",
			"essencia_elemental":"poderMagico", "veneno":"poderMagico", "garra":"ataque",
			"presa":"ataque", "chifre":"ataque"
		}
		var atributo_relevante := str(atributo_por_material.get(familia_material, "vida"))
		var multiplicador_atributo := clampf(float(atributos.get(atributo_relevante, 1.0)), 0.65, 1.8)
		var chance_base := float(CHANCES_DROP_BASE[indice_drop])
		var chance_anatomica := clampf(chance_base * (0.75 + multiplicador_atributo * 0.25), 0.01, 0.95)
		var quantidade_maxima := clampi(1 + roundi(multiplicador_atributo * 2.0), 2, 5)
		var item_id := "material_%s_%s" % [familia, sufixo]
		var ja_existe := false
		for entrada in tabela:
			if entrada is Dictionary and str(entrada.get("itemId", "")) == item_id:
				ja_existe = true
				break
		if ja_existe:
			continue
		tabela.append({
			"itemId":item_id,
			"nome":sufixo.replace("_"," ").capitalize() + " de " + str(dados.get("nome","Criatura")),
			"categoria":"material",
			"familiaMaterialId":familia_material,
			"parteCorporal":parte,
			"raridade":raridade_material,
			"chance":chance_anatomica,
			"quantidadeMinima":1,
			"quantidadeMaxima":quantidade_maxima
		})
	dados["tabelaDrops"] = tabela
	return dados


static func validar_perfil_familia(criatura: Dictionary) -> bool:
	var familia := str(criatura.get("familiaVisualId", ""))
	if not CATALOGO_FAMILIAS.FAMILIAS.has(familia):
		return false
	var grupo := str(GRUPO_POR_FAMILIA.get(familia, ""))
	if grupo.is_empty() or not ATRIBUTOS_POR_GRUPO.has(grupo) or not DROPS_POR_GRUPO.has(grupo) or not PARTES_POR_GRUPO.has(grupo):
		return false
	var anatomia: Dictionary = criatura.get("anatomia", {}) if criatura.get("anatomia", {}) is Dictionary else {}
	var partes: Array = anatomia.get("partesCorporais", []) if anatomia.get("partesCorporais", []) is Array else []
	for drop in criatura.get("tabelaDrops", []):
		if not (drop is Dictionary) or str(drop.get("categoria","material")) != "material":
			continue
		var parte := str(drop.get("parteCorporal",""))
		if not partes.has(parte):
			return false
	return true
