extends RefCounted
class_name SistemaIdentidadeArmasOnePiece

const CatalogoArmas = preload("res://scripts/catalogo_armas_one_piece.gd")

## Identidade visual e de combate das armas do catálogo One Piece.
## Técnicas e efeitos são adaptações de jogo; não alteram a história original.
const PERFIS := {
	"kiribachi":{"acabamento":"dente_de_tubarao","material":"aco_serrilhado","cor":"#73b7ad","efeito":"corte_aquatico","passiva":"Mordida do Mar","tecnica":"Rasgo Serrilhado","intensidade":0.42},
	"same_kiri_bocho":{"acabamento":"cutelo_marinho","material":"aco_fosco","cor":"#a8c6c9","efeito":"corte_aquatico","passiva":"Lâmina de Caçador","tecnica":"Corte de Maré","intensidade":0.38},
	"espadas_nakiri":{"acabamento":"duas_laminas_simples","material":"aco_polido","cor":"#b9c8d4","efeito":"corte_duplo","passiva":"Dupla Sincronizada","tecnica":"Cruzamento Nakiri","intensidade":0.4},
	"patas_de_gato":{"acabamento":"garras_curvas","material":"aco_escuro","cor":"#b6d6d0","efeito":"corte_rapido","passiva":"Predador Silencioso","tecnica":"Rasante Felino","intensidade":0.48},
	"daisenso":{"acabamento":"arma_mecanica","material":"metal_industrial","cor":"#d4a46b","efeito":"impacto_metalico","passiva":"Arsenal de Krieg","tecnica":"Disparo de Daisenso","intensidade":0.4},
	"bamboo":{"acabamento":"bambu_laminado","material":"bambu","cor":"#9cae68","efeito":"vento_cortante","passiva":"Leveza de Bambu","tecnica":"Corte Flexível","intensidade":0.34},
	"nonosama_bo":{"acabamento":"bastao_eletrico","material":"metal_dourado","cor":"#f1d36c","efeito":"raio_dourado","passiva":"Condutor de Enel","tecnica":"Descarga do Bastão","intensidade":0.5},
	"sukesan_kakusan":{"acabamento":"par_ornamentado","material":"aco_japones","cor":"#d7b77b","efeito":"corte_duplo","passiva":"Dança dos Guardiões","tecnica":"Cortes Alternados","intensidade":0.4},
	"franken":{"acabamento":"canhao_mecanico","material":"aco_cromado","cor":"#5bc8db","efeito":"impacto_mecanico","passiva":"Engenharia de Combate","tecnica":"Rajada Franky","intensidade":0.45},
	"eisen_whip":{"acabamento":"chicote_segmentado","material":"metal_flexivel","cor":"#a9b8c8","efeito":"chicote_energia","passiva":"Alcance Flexível","tecnica":"Estalo de Eisen","intensidade":0.42},
	"bruiser_axe":{"acabamento":"machado_gigante","material":"ferro_bruto","cor":"#c58e56","efeito":"impacto_pesado","passiva":"Força dos Gigantes","tecnica":"Esmagamento Bruiser","intensidade":0.55},
	"kashu":{"acabamento":"katana_tashigi","material":"aco_polido","cor":"#9ec9d5","efeito":"corte_azul","passiva":"Disciplina da Espadachim","tecnica":"Corte Kashu","intensidade":0.42},
	"yubashiri":{"acabamento":"katana_leve","material":"aco_claro","cor":"#d8e4ee","efeito":"vento_cortante","passiva":"Passo Leve","tecnica":"Brisa de Yubashiri","intensidade":0.48},
	"yamaoroshi":{"acabamento":"katana_pesada","material":"aco_escuro","cor":"#b9a17c","efeito":"corte_pesado","passiva":"Peso de Montanha","tecnica":"Queda da Montanha","intensidade":0.46},
	"shigure":{"acabamento":"katana_chuva","material":"aco_azulado","cor":"#83c6d8","efeito":"corte_chuva","passiva":"Ritmo da Chuva","tecnica":"Cem Gotas","intensidade":0.45},
	"sandai_kitetsu":{"acabamento":"katana_maldicao","material":"aco_carmesim","cor":"#d94e59","efeito":"energia_carmesim","passiva":"Vontade Amaldiçoada","tecnica":"Corte da Maldição","intensidade":0.62},
	"kirisame":{"acabamento":"katana_sereia","material":"aco_marinho","cor":"#59b8c7","efeito":"corte_aquatico","passiva":"Lâmina das Profundezas","tecnica":"Maré Cortante","intensidade":0.48},
	"terry_sword":{"acabamento":"espada_gigante","material":"ferro_antigo","cor":"#c4a77c","efeito":"impacto_pesado","passiva":"Punho dos Gigantes","tecnica":"Golpe Colossal","intensidade":0.52},
	"warabide":{"acabamento":"katana_palha","material":"aco_escuro","cor":"#b8a47a","efeito":"corte_sombrio","passiva":"Presságio de Palha","tecnica":"Corte do Espantalho","intensidade":0.48},
	"kessui":{"acabamento":"arma_prisional","material":"aco_negro","cor":"#a9a9b7","efeito":"impacto_metalico","passiva":"Sentinela de Impel Down","tecnica":"Investida Kessui","intensidade":0.4},
	"soto_muso":{"acabamento":"katana_rio","material":"aco_azul","cor":"#75b9c9","efeito":"corte_onda","passiva":"Fluxo do Rio","tecnica":"Correnteza de Soto","intensidade":0.46},
	"takeru":{"acabamento":"kanabo_yamato","material":"metal_ornamentado","cor":"#8ec9ed","efeito":"impacto_gelado","passiva":"Ímpeto Oni","tecnica":"Trovão de Takeru","intensidade":0.52},
	"mogura":{"acabamento":"tridente_mochi","material":"aco_polido","cor":"#e8c6a3","efeito":"onda_mochi","passiva":"Perfuração Maleável","tecnica":"Perfuração Mogura","intensidade":0.52},
	"napoleon":{"acabamento":"espada_viva","material":"metal_vivo","cor":"#e4b95f","efeito":"aura_homonculus","passiva":"Homie Consciente","tecnica":"Corte Napoleônico","intensidade":0.58},
	"punishers":{"acabamento":"foices_giratorias","material":"aco_negro","cor":"#c7c9d3","efeito":"corte_giratorio","passiva":"Dança do Assassino","tecnica":"Giro dos Punishers","intensidade":0.54},
	"wado_ichimonji":{"acabamento":"katana_branca","material":"aco_puro","cor":"#f2f1e9","efeito":"corte_puro","passiva":"Vontade Herdada","tecnica":"Corte da Promessa","intensidade":0.58,"multiplicador":3.5,"alvo":"alvo"},
	"shusui":{"acabamento":"katana_negra_ornamentada","material":"lamina_negra","cor":"#9b65d4","efeito":"corte_negro","passiva":"Lâmina Negra","tecnica":"Dragão Sombrio","intensidade":0.72,"multiplicador":4.0,"alvo":"linha"},
	"nidai_kitetsu":{"acabamento":"katana_maldicao_superior","material":"aco_carmesim","cor":"#ed4e61","efeito":"energia_carmesim","passiva":"Maldição Ancestral","tecnica":"Ruptura Carmesim","intensidade":0.72,"multiplicador":4.0,"alvo":"alvo"},
	"enma":{"acabamento":"katana_haki_roxo","material":"aco_violeta","cor":"#a66be8","efeito":"haki_roxo","passiva":"Drenagem de Haki","tecnica":"Oni Giri do Rei","intensidade":0.82,"multiplicador":4.2,"alvo":"alvo"},
	"ame_no_habakiri":{"acabamento":"katana_celestial","material":"aco_luminoso","cor":"#8de5db","efeito":"corte_celestial","passiva":"Legado de Oden","tecnica":"Céu Partido","intensidade":0.72,"multiplicador":4.0,"alvo":"linha"},
	"raiu":{"acabamento":"katana_sangue","material":"aco_sangue","cor":"#c83c51","efeito":"corte_sangrento","passiva":"Lâmina Predatória","tecnica":"Chuva Carmesim","intensidade":0.68,"multiplicador":3.9,"alvo":"alvo"},
	"durandal":{"acabamento":"sabre_cavaleiro","material":"aco_dourado","cor":"#f0d48b","efeito":"corte_luminoso","passiva":"Elegância Cavaleiresca","tecnica":"Estocada Real","intensidade":0.65,"multiplicador":3.8,"alvo":"alvo"},
	"soul_solid":{"acabamento":"bengala_gelo","material":"cristal_gelido","cor":"#8ee8f4","efeito":"geada_espiritual","passiva":"Frio da Alma","tecnica":"Concerto Glacial","intensidade":0.72,"multiplicador":3.9,"alvo":"area"},
	"pretzel":{"acabamento":"espada_biscoito","material":"aco_dourado","cor":"#d9a66c","efeito":"corte_crocante","passiva":"Armadura de Biscoito","tecnica":"Lâmina Laminada","intensidade":0.62,"multiplicador":3.8,"alvo":"alvo"},
	"shirauo":{"acabamento":"katana_longa","material":"aco_prateado","cor":"#d7e4ed","efeito":"corte_fino","passiva":"Alcance Elegante","tecnica":"Linha Prateada","intensidade":0.64,"multiplicador":3.8,"alvo":"linha"},
	"oto":{"acabamento":"espada_voadora","material":"aco_escuro","cor":"#b78ce2","efeito":"corte_aereo","passiva":"Dança Aérea","tecnica":"Corte Ascendente","intensidade":0.68,"multiplicador":3.9,"alvo":"linha"},
	"kogarashi":{"acabamento":"espada_voadora_ornamentada","material":"aco_escuro","cor":"#8e83d8","efeito":"corte_aereo","passiva":"Vento Cortante","tecnica":"Vendaval Kogarashi","intensidade":0.7,"multiplicador":3.9,"alvo":"area"},
	"funkfreed":{"acabamento":"espada_elefante","material":"aco_vivo","cor":"#b5a0df","efeito":"impacto_zou","passiva":"Zou Zoan","tecnica":"Investida Elefante","intensidade":0.7,"multiplicador":4.0,"alvo":"linha"},
	"yakuza_kasen":{"acabamento":"katana_gravitacional","material":"aco_negro_dourado","cor":"#b99be8","efeito":"gravidade","passiva":"Peso Gravitacional","tecnica":"Campo de Gravidade","intensidade":0.78,"multiplicador":4.3,"alvo":"area"},
	"espada_rayleigh":{"acabamento":"katana_haki_escuro","material":"aco_premium","cor":"#e4c68c","efeito":"haki_dourado","passiva":"Haki do Rei","tecnica":"Corte do Cavaleiro das Trevas","intensidade":0.78,"multiplicador":4.4,"alvo":"alvo"},
	"espadas_vista":{"acabamento":"par_espadas_florais","material":"aco_polido","cor":"#e98dbb","efeito":"corte_petalas","passiva":"Dança das Lâminas","tecnica":"Tempestade de Pétalas","intensidade":0.76,"multiplicador":4.2,"alvo":"area"},
	"espada_sukiyaki":{"acabamento":"katana_ferreiro","material":"aco_wano","cor":"#d9b77c","efeito":"corte_forjado","passiva":"Tradição de Wano","tecnica":"Forja Perfeita","intensidade":0.7,"multiplicador":4.1,"alvo":"alvo"},
	"gryphon":{"acabamento":"sabre_haki_do_rei","material":"aco_real","cor":"#df334b","efeito":"haki_do_rei","passiva":"Presença do Conquistador","tecnica":"Kamusari","intensidade":0.95,"multiplicador":4.8,"alvo":"linha"},
	"kikoku":{"acabamento":"nodachi_room","material":"aco_cerimonial","cor":"#66c9ed","efeito":"energia_espacial","passiva":"ROOM Permanente","tecnica":"ROOM: Corte Espacial","intensidade":0.95,"multiplicador":4.7,"alvo":"area"},
	"murakumogiri":{"acabamento":"bisento_terremoto","material":"aco_lendario","cor":"#d8e8f2","efeito":"tremor","passiva":"Ressonância Gura Gura","tecnica":"Fúria da Gura Gura","intensidade":1.0,"multiplicador":5.2,"alvo":"area"},
	"ace":{"acabamento":"espada_era_pirata","material":"aco_real","cor":"#e6b86b","efeito":"haki_dourado","passiva":"Vontade de Roger","tecnica":"Vontade do Rei","intensidade":0.95,"multiplicador":5.0,"alvo":"alvo"},
	"shodai_kitetsu":{"acabamento":"katana_maldicao_primordial","material":"aco_carmesim","cor":"#ff3658","efeito":"energia_carmesim","passiva":"Maldição Primordial","tecnica":"Decreto da Shodai","intensidade":1.0,"multiplicador":5.0,"alvo":"area"},
	"yoru":{"acabamento":"kokuto_mihawk","material":"kokuto","cor":"#c6a4f4","efeito":"corte_negro","passiva":"Kokuto Permanente","tecnica":"Corte do Horizonte Negro","intensidade":1.0,"multiplicador":5.4,"alvo":"linha"},
	"tripla_katana":{"acabamento":"santoryu_tres_katanas","material":"aco_triplo","cor":"#d9b5ff","efeito":"corte_triplo","passiva":"Santoryu","tecnica":"Asura: Três Mundos","intensidade":1.0,"multiplicador":5.5,"alvo":"area"}
}

static func listar_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in PERFIS.keys():
		ids.append(str(id))
	ids.sort()
	return ids

static func obter_perfil(arma_id: String) -> Dictionary:
	var id := arma_id.strip_edges().to_lower()
	if not PERFIS.has(id):
		return {}
	var perfil: Dictionary = PERFIS[id].duplicate(true)
	perfil["armaId"] = id
	perfil["raridade"] = str(CatalogoArmas.obter(id).get("raridade", "comum"))
	perfil["especial"] = perfil["raridade"] in ["lendaria", "mitica", "suprema"]
	return perfil

static func obter_tecnica_suprema(arma_id: String) -> Dictionary:
	var perfil := obter_perfil(arma_id)
	if perfil.is_empty() or not bool(perfil.get("especial", false)):
		return {}
	var raridade := str(perfil.get("raridade", "lendaria"))
	var alvo := str(perfil.get("alvo", "alvo"))
	if alvo == "linha":
		alvo = "alvo"
	elif alvo == "area":
		alvo = "todos"
	return {
		"nome":str(perfil.get("tecnica", "Técnica Suprema")),
		"raridade":raridade,
		"efeito":str(perfil.get("efeito", "corte")),
		"elemento":str(perfil.get("efeito", "corte")),
		"corAssinatura":str(perfil.get("cor", "#d8e4ee")),
		"acabamento":str(perfil.get("acabamento", "")),
		"material":str(perfil.get("material", "")),
		"passiva":str(perfil.get("passiva", "")),
		"tecnica":str(perfil.get("tecnica", "")),
		"multiplicador":float(perfil.get("multiplicador", 3.5)),
		"alvo":alvo,
		"descricao":"Técnica exclusiva de %s. %s." % [str(CatalogoArmas.obter(arma_id).get("nome", arma_id)), str(perfil.get("passiva", ""))]
	}
