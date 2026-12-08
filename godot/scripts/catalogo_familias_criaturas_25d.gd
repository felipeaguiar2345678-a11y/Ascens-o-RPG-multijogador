extends RefCounted
## Biblioteca de identidade anatômica para espécies do mundo 2.5D.
## Não cria modelos falsos: descreve o contrato visual que cada modelo final deverá cumprir.

const FAMILIAS := {
	"bestial": {
		"nome": "Bestial",
		"plano_corporal": "quadrupede_ou_bipede_organico",
		"locomocao": ["andar", "correr", "saltar", "investida"],
		"apendices": ["cauda", "membros_articulados"],
		"rig": "quadrupede_flexivel",
		"escala": 1.0,
		"paleta": ["pele", "pelagem", "chifres"]
	},
	"golem": {
		"nome": "Golem e construto",
		"plano_corporal": "massa_elemental_com_nucleos_e_placas",
		"locomocao": ["passos_pesados", "arrastar", "montar_corpo"],
		"apendices": ["placas", "nucleo", "fragmentos_flutuantes"],
		"rig": "construto_segmentado",
		"escala": 1.8,
		"paleta": ["rocha", "cristal", "metal", "energia"]
	},
	"humanoide": {
		"nome": "Humanoide monstruoso",
		"plano_corporal": "bipede_com_variacao_de_proporcoes",
		"locomocao": ["andar", "correr", "escalar", "lutar"],
		"apendices": ["bracos", "pernas", "cabeca", "apendices_raciais"],
		"rig": "humanoide",
		"escala": 1.0,
		"paleta": ["pele", "escamas", "carapaca", "tecido"]
	},
	"alien": {
		"nome": "Organismo alienígena",
		"plano_corporal": "assimetrico_exoesqueleto_ou_biomecanico",
		"locomocao": ["rastejar", "aderir", "contorcer", "impulso"],
		"apendices": ["membros_extras", "antenas", "mandibulas"],
		"rig": "organico_multimembro",
		"escala": 1.15,
		"paleta": ["quitina", "biofluido", "bioluminescencia", "metal_vivo"]
	},
	"abissal": {
		"nome": "Criatura abissal",
		"plano_corporal": "aquatico_flexivel_ou_tentacular",
		"locomocao": ["nadar", "ondular", "flutuar", "arrastar"],
		"apendices": ["tentaculos", "nadadeiras", "barbilhoes", "luzes_biologicas"],
		"rig": "aquatico_flexivel",
		"escala": 1.5,
		"paleta": ["carne_abissal", "bioluminescencia", "osso", "muco"]
	},
	"gigante": {
		"nome": "Gigante e titã",
		"plano_corporal": "humanoide_ou_quadrupede_em_escala_colossal",
		"locomocao": ["passos_colossais", "impacto_no_solo", "giro_amplo"],
		"apendices": ["membros_maciços", "armadura_natural"],
		"rig": "gigante_segmentado",
		"escala": 3.5,
		"paleta": ["pele", "rocha", "cicatrizes", "energia"]
	},
	"insetoide": {
		"nome": "Insetoide",
		"plano_corporal": "exoesqueleto_segmentado",
		"locomocao": ["caminhar_multiperna", "escalar", "voar", "cavar"],
		"apendices": ["seis_ou_mais_membros", "antenas", "asas", "ferrão"],
		"rig": "insetoide_segmentado",
		"escala": 1.0,
		"paleta": ["quitina", "asas", "veneno", "placas"]
	},
	"draconico": {
		"nome": "Dracônico",
		"plano_corporal": "reptiliano_com_variantes_alares",
		"locomocao": ["andar", "voar", "rastejar", "planar"],
		"apendices": ["cauda", "asas", "chifres", "garras"],
		"rig": "draconico",
		"escala": 2.0,
		"paleta": ["escamas", "membrana", "chifres", "elemento"]
	},
	"vegetal": {
		"nome": "Organismo vegetal",
		"plano_corporal": "raizes_talos_folhas_e_flores_predatorias",
		"locomocao": ["enraizar", "deslocar_raizes", "abrir_corola", "chicotear"],
		"apendices": ["raizes", "cipos", "folhas", "esporos"],
		"rig": "vegetal_flexivel",
		"escala": 1.4,
		"paleta": ["casca", "folhagem", "seiva", "esporos"]
	},
	"espectral": {
		"nome": "Entidade espectral",
		"plano_corporal": "forma_energetica_variavel",
		"locomocao": ["flutuar", "desmaterializar", "teleporte_curto"],
		"apendices": ["membros_fumaca", "fragmentos", "aura"],
		"rig": "espectral_deformavel",
		"escala": 1.1,
		"paleta": ["energia", "bruma", "luz", "sombra"]
	},
	"cosmico": {
		"nome": "Entidade cósmica",
		"plano_corporal": "geometria_nao_euclidiana",
		"locomocao": ["flutuar", "distorcer_espaco", "manifestar_apendices"],
		"apendices": ["aneis_orbitais", "membros_impossiveis", "fragmentos"],
		"rig": "procedural_cosmico",
		"escala": 4.0,
		"paleta": ["vazio", "nebulosa", "estrelas", "energia"]
	}
}

const PALAVRAS_CHAVE := {
	"golem": "golem", "construct": "golem", "construto": "golem", "colosso": "golem",
	"humanoid": "humanoide", "humanoide": "humanoide", "orc": "humanoide", "troll": "humanoide",
	"alien": "alien", "extraterrestre": "alien", "biomecanico": "alien",
	"abissal": "abissal", "tentaculo": "abissal", "kraken": "abissal", "leviata": "abissal",
	"gigante": "gigante", "tita": "gigante", "titan": "gigante",
	"inseto": "insetoide", "aranha": "insetoide", "besouro": "insetoide", "insetoide": "insetoide",
	"dragao": "draconico", "dracon": "draconico", "wyvern": "draconico",
	"vegetal": "vegetal", "arvore": "vegetal", "floral": "vegetal", "raiz": "vegetal",
	"espectral": "espectral", "espirito": "espectral", "fantasma": "espectral",
	"cosmico": "cosmico", "eldritch": "cosmico", "celestial": "cosmico"
}


static func listar_familias() -> Array[String]:
	var resultado: Array[String] = []
	for id in FAMILIAS.keys():
		resultado.append(str(id))
	resultado.sort()
	return resultado


static func obter_perfil(familia_id: String) -> Dictionary:
	if not FAMILIAS.has(familia_id):
		return {}
	return (FAMILIAS[familia_id] as Dictionary).duplicate(true)


static func resolver_familia(dados: Dictionary) -> String:
	var declarada := str(dados.get("familiaVisualId", "")).strip_edges().to_lower()
	if FAMILIAS.has(declarada):
		return declarada
	var texto := " ".join([
		str(dados.get("especieId", "")),
		str(dados.get("nome", "")),
		str(dados.get("tipoCorpo", "")),
		str(dados.get("anatomia", ""))
	]).to_lower()
	for palavra in PALAVRAS_CHAVE:
		if texto.contains(str(palavra)):
			return str(PALAVRAS_CHAVE[palavra])
	return "bestial"
