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
,
	"anfibio": {
		"nome": "Anfíbio",
		"plano_corporal": "anfibio_de_dupla_locomocao",
		"locomocao": ["nadar", "saltar", "escalar_rocha", "respirar_fora_dagua"],
		"apendices": ["membranas", "guelras", "lingua_projetil"],
		"rig": "anfibio_hibrido",
		"escala": 0.9,
		"paleta": ["pele_umida", "membrana", "muco", "pigmento"]
	},
	"aviano": {
		"nome": "Aviano",
		"plano_corporal": "corpo_aereo_com_estrutura_ovariana",
		"locomocao": ["voar", "planar", "mergulhar", "pousar"],
		"apendices": ["asas", "penas", "garras_aereas", "bico"],
		"rig": "aviano_asa_dupla",
		"escala": 1.25,
		"paleta": ["penas", "plumagem", "bico", "brilho"]
	},
	"serpentino": {
		"nome": "Serpentino",
		"plano_corporal": "corpo_axial_longo_sem_membros",
		"locomocao": ["ondular", "escalar", "enrolar", "planar"],
		"apendices": ["corpo_articulado", "crista", "presas"],
		"rig": "serpente_axial",
		"escala": 1.6,
		"paleta": ["escamas", "placas", "veneno", "crista"]
	},
	"gelatinoso": {
		"nome": "Gelatinoso e amorfo",
		"plano_corporal": "massa_viscoelastica_sem_esqueleto",
		"locomocao": ["pulsar", "escorrer", "dividir", "absorver"],
		"apendices": ["pseudopodes", "nucleos", "vesiculas"],
		"rig": "gelatina_procedural",
		"escala": 1.0,
		"paleta": ["gel", "nucleo", "bolhas", "fluido"]
	},
	"fungoide": {
		"nome": "Fungoide",
		"plano_corporal": "micelio_colonial_com_corpos_frutiferos",
		"locomocao": ["expandir_micelio", "brotar", "liberar_esporos", "contrair"],
		"apendices": ["hifas", "chapeus", "esporangios", "raizes"],
		"rig": "micelio_colonial",
		"escala": 1.3,
		"paleta": ["micelio", "esporos", "fungo", "luminescencia"]
	},
	"cristalino": {
		"nome": "Cristalino",
		"plano_corporal": "estrutura_facetada_com_nucleos_geometricos",
		"locomocao": ["deslizar", "flutuar_fragmentos", "recompor", "refratar"],
		"apendices": ["laminas", "prismas", "fragmentos_orbitais"],
		"rig": "cristal_articulado",
		"escala": 1.7,
		"paleta": ["cristal", "reflexo", "refracao", "energia"]
	},
	"subterraneo": {
		"nome": "Subterrâneo",
		"plano_corporal": "corpo_cavador_com_membros_de_escavacao",
		"locomocao": ["cavar", "nadar_em_solo", "romper_superficie", "escalar_tunel"],
		"apendices": ["garras_escavadoras", "placas_cegas", "antenas_sensiveis"],
		"rig": "escavador_segmentado",
		"escala": 1.4,
		"paleta": ["quitina", "terra", "pedra", "muco"]
	},
	"parasitario": {
		"nome": "Parasita e simbionte",
		"plano_corporal": "organismo_dependente_ou_acoplavel",
		"locomocao": ["aderir", "infiltrar", "saltar_hospedeiro", "contrair"],
		"apendices": ["ganchos", "ventosas", "filamentos", "mandibulas"],
		"rig": "parasita_flexivel",
		"escala": 0.45,
		"paleta": ["quitina", "tecido", "biofluido", "esporos"]
	},
	"enxame": {
		"nome": "Enxame coletivo",
		"plano_corporal": "multiplos_individuos_com_inteligencia_coletiva",
		"locomocao": ["agrupar", "dispersar", "orbitar", "formar_massa"],
		"apendices": ["unidades_individuais", "nuvem", "nucleo_coletivo"],
		"rig": "enxame_multiagente",
		"escala": 2.2,
		"paleta": ["unidades", "poeira", "luz", "particulas"]
	},
	"quimerico": {
		"nome": "Quimérico",
		"plano_corporal": "mosaico_de_anatomias_de_especies",
		"locomocao": ["alternar_posturas", "investida", "voar_ou_rastejar"],
		"apendices": ["membros_hibridos", "cabecas_mutaveis", "caudas_mistas"],
		"rig": "quimera_modular",
		"escala": 1.8,
		"paleta": ["materiais_mistos", "cicatrizes", "placas", "energia"]
	},
	"morto_vivo": {
		"nome": "Morto-vivo",
		"plano_corporal": "anatomia_reanimada_com_partes_degradadas",
		"locomocao": ["cambalear", "rastejar", "recompor", "levitar"],
		"apendices": ["ossos_expostos", "tecido_degradado", "correntes"],
		"rig": "morto_vivo_articulado",
		"escala": 1.0,
		"paleta": ["osso", "tecido", "cinzas", "energia_necrotica"]
	},
	"elemental": {
		"nome": "Elemental",
		"plano_corporal": "corpo_formado_por_elemento_em_movimento",
		"locomocao": ["fluir", "irromper", "dispersar", "reconstituir"],
		"apendices": ["chamas", "jatos", "fragmentos", "nucleo_elemental"],
		"rig": "elemental_dinamico",
		"escala": 1.6,
		"paleta": ["fogo", "agua", "vento", "terra", "raio"]
	},
	"demonico": {
		"nome": "Demoníaco",
		"plano_corporal": "anatomia_predatoria_com_marcas_sobrenaturais",
		"locomocao": ["andar", "saltar", "teleporte_curto", "planar"],
		"apendices": ["chifres", "asas", "garras", "cauda"],
		"rig": "demonico_hibrido",
		"escala": 1.5,
		"paleta": ["pele", "carvao", "energia_infernal", "osso"]
	},
	"celestial": {
		"nome": "Celestial",
		"plano_corporal": "anatomia_sagrada_com_estruturas_luminosas",
		"locomocao": ["flutuar", "voar", "manifestar", "teleporte"],
		"apendices": ["aneis_luminosos", "asas_de_luz", "halo", "fragmentos"],
		"rig": "celestial_manifestado",
		"escala": 2.0,
		"paleta": ["luz", "ouro", "prisma", "energia"]
	},
	"aracnideo": {
		"nome": "Aracnídeo",
		"plano_corporal": "cefalotorax_com_oito_membros_articulados",
		"locomocao": ["caminhar_oito_membros", "tecer", "escalar", "saltar"],
		"apendices": ["queliceras", "pedipalpos", "fiandeiras", "oito_patas"],
		"rig": "aracnideo_oito_membros",
		"escala": 1.2,
		"paleta": ["quitina", "seda", "veneno", "pelos"]
	},
	"moluscoide": {
		"nome": "Moluscoide",
		"plano_corporal": "corpo_mole_com_concha_ou_manto",
		"locomocao": ["rastejar", "nadar", "contrair", "ancorar"],
		"apendices": ["manto", "concha", "tentaculos_curto", "sifao"],
		"rig": "molusco_flexivel",
		"escala": 1.1,
		"paleta": ["concha", "madreperola", "muco", "pigmento"]
	}

	,"crustaceo": {
		"nome": "Crustáceo",
		"plano_corporal": "exoesqueleto_rigido_com_cefalotorax_e_abdomen",
		"locomocao": ["andar_lateral", "cavar", "nadar", "pinçar"],
		"apendices": ["quelas", "carapaca", "antenas", "pleopodes"],
		"rig": "crustaceo_articulado",
		"escala": 1.25,
		"paleta": ["quitina", "carapaca", "perola", "sal"]
	},
	"equinodermo": {
		"nome": "Equinodermo",
		"plano_corporal": "simetria_radial_com_placas_e_pes_ambulacrais",
		"locomocao": ["rastejar_radial", "aderir", "rolar", "regenerar"],
		"apendices": ["espinhos", "bracos_radiais", "ventosas", "placas"],
		"rig": "radial_equinodermo",
		"escala": 1.15,
		"paleta": ["calcario", "espinhos", "muco", "pigmento"]
	},
	"vermiforme": {
		"nome": "Vermiforme",
		"plano_corporal": "corpo_alongado_anular_sem_esqueleto_rigido",
		"locomocao": ["peristaltismo", "cavar", "ancorar", "contrair"],
		"apendices": ["aneis_musculares", "cerdas", "mandibulas", "segmentos"],
		"rig": "vermiforme_axial",
		"escala": 1.35,
		"paleta": ["quitina", "muco", "terra", "tecido"]
	},
	"cefalopode": {
		"nome": "Cefalópode",
		"plano_corporal": "manto_hidrodinamico_com_bracos_preenseis",
		"locomocao": ["propulsao_a_jato", "nadar", "ancorar", "camuflar"],
		"apendices": ["bracos_preenseis", "ventosas", "sifao", "manto"],
		"rig": "cefalopode_tentacular",
		"escala": 1.3,
		"paleta": ["cromatoforos", "madreperola", "muco", "bioluminescencia"]
	},
	"mimetico": {
		"nome": "Mimético",
		"plano_corporal": "organismo_camaleonico_com_forma_de_objeto",
		"locomocao": ["imitar_objetos", "desdobrar", "emboscar", "recolher"],
		"apendices": ["placas_falsas", "mandibulas_ocultas", "membros_retrateis"],
		"rig": "mimetico_transformavel",
		"escala": 1.0,
		"paleta": ["material_imitado", "tecido_vivo", "pigmento", "fluido"]
	},
	"armadura_viva": {
		"nome": "Armadura viva",
		"plano_corporal": "conjunto_de_placas_ocas_animadas_por_nucleo",
		"locomocao": ["montar_placas", "marchar", "desmontar", "flutuar_pecas"],
		"apendices": ["elmo", "guanteletes", "grevas", "laminas"],
		"rig": "armadura_modular_viva",
		"escala": 1.2,
		"paleta": ["metal", "runas", "oxido", "energia"]
	},
	"umbral": {
		"nome": "Umbral",
		"plano_corporal": "sombra_densa_com_volume_inconstante",
		"locomocao": ["fundir_com_sombra", "esticar", "saltar_entre_areas_escuras", "dissipar"],
		"apendices": ["garras_de_sombra", "mantos", "espinhos_negros", "olhos"],
		"rig": "sombra_volumetrica",
		"escala": 1.4,
		"paleta": ["escuridao", "fumaça", "violeta", "brilho_ocular"]
	},
	"oni": {
		"nome": "Oni e ogro ancestral",
		"plano_corporal": "bipede_maciço_com_cranio_e_mandibula_proeminentes",
		"locomocao": ["marchar", "saltar_pesado", "golpear", "investir"],
		"apendices": ["chifres", "presas", "bracos_maciços", "cauda_opcional"],
		"rig": "humanoide_oni",
		"escala": 1.9,
		"paleta": ["pele", "chifres", "tinta_ritual", "osso"]
	},
	"construto_arcano": {
		"nome": "Construto arcano",
		"plano_corporal": "geometria_artificial_sustentada_por_sigilos",
		"locomocao": ["levitar", "reconfigurar", "deslizar", "teleporte_curto"],
		"apendices": ["aneis_runicos", "sigilos", "modulos_flutuantes", "nucleo"],
		"rig": "geometrico_arcano",
		"escala": 1.6,
		"paleta": ["pedra", "metal", "runa", "energia"]
	},
	"relicario_vivo": {
		"nome": "Relicário vivo",
		"plano_corporal": "organismo_envolto_em_estrutura_reliquiaria",
		"locomocao": ["arrastar_estrutura", "abrir_santuario", "desdobrar", "flutuar"],
		"apendices": ["portas_vivas", "correntes", "relicias", "membros_ocultos"],
		"rig": "relicario_articulado",
		"escala": 1.5,
		"paleta": ["pedra_entalhada", "metal_oxidado", "tecido", "luz_interna"]
	},
	"mecanico_organico": {
		"nome": "Mecânico-orgânico",
		"plano_corporal": "anatomia_hibrida_de_tecido_e_engrenagens",
		"locomocao": ["marcha_mecanica", "impulso", "sobrecarga", "reconfigurar_membros"],
		"apendices": ["pistoes", "cabos", "membros_articulados", "valvulas"],
		"rig": "biomecanico_hibrido",
		"escala": 1.35,
		"paleta": ["metal", "tecido", "oleo", "energia"]
	},
	"colmeia": {
		"nome": "Colmeia viva",
		"plano_corporal": "organismo_coletivo_com_castas_e_camara_nucleo",
		"locomocao": ["marchar_em_formacao", "escavar", "voar_em_nuvem", "reagrupar"],
		"apendices": ["castas", "celulas", "asas", "mandibulas"],
		"rig": "colonia_hierarquica",
		"escala": 2.0,
		"paleta": ["cera", "quitina", "resina", "bioluminescencia"]
	}

	,"reptiliano": {
		"nome": "Réptil ancestral",
		"plano_corporal": "quadrupede_escamado_com_centro_de_massa_baixo",
		"locomocao": ["rastejar", "correr_em_burst", "nadar", "aquecer"],
		"apendices": ["cauda_musculosa", "escamas", "crista_dorsal", "garras"],
		"rig": "reptiliano_quadrupede",
		"escala": 1.2,
		"paleta": ["escamas", "placas", "pigmento", "queratina"]
	},
	"mamiferoide": {
		"nome": "Mamífero monstruoso",
		"plano_corporal": "mamifero_com_massa_muscular_e_articulacoes_flexiveis",
		"locomocao": ["quadrupede", "bipede", "salto", "escalada"],
		"apendices": ["pelagem", "presas", "garras", "cauda"],
		"rig": "mamifero_flexivel",
		"escala": 1.15,
		"paleta": ["pelagem", "pele", "chifres", "olhos"]
	},
	"sanguineo": {
		"nome": "Entidade sanguínea",
		"plano_corporal": "massa_hematica_coesa_com_estrutura_interna_variavel",
		"locomocao": ["fluir", "coagular", "fragmentar", "recompor"],
		"apendices": ["laminas_coaguladas", "tentaculos", "nucleo_pulsante"],
		"rig": "fluido_coeso_procedural",
		"escala": 1.1,
		"paleta": ["hemoglobina", "coagulo", "brilho", "fluido"]
	},
	"onirico": {
		"nome": "Entidade onírica",
		"plano_corporal": "anatomia_de_sonho_com_proporcoes_instaveis",
		"locomocao": ["flutuar", "dobrar_corpo", "surgir", "desvanecer"],
		"apendices": ["membros_desproporcionais", "mascaras", "fitas_de_nevoa"],
		"rig": "onirico_deformavel",
		"escala": 1.3,
		"paleta": ["nevoa", "prisma", "poeira_luminosa", "sombra"]
	},
	"metamorfico": {
		"nome": "Metamórfico",
		"plano_corporal": "corpo_em_estagios_de_transformacao_anatomica",
		"locomocao": ["locomocao_larval", "encasular", "romper_casulo", "adaptar"],
		"apendices": ["casulo", "membros_emergentes", "placas_em_formacao"],
		"rig": "metamorfose_multifase",
		"escala": 1.0,
		"paleta": ["quitina", "tecido_novo", "secrecao", "pigmento"]
	},
	"aquatico": {
		"nome": "Aquático nadador",
		"plano_corporal": "corpo_hidrodinamico_com_eixo_de_nado",
		"locomocao": ["nado_continuo", "jato_curto", "mergulho", "salto_dagua"],
		"apendices": ["nadadeiras", "barbatanas", "guelras", "cauda_propulsora"],
		"rig": "aquatico_hidrodinamico",
		"escala": 1.4,
		"paleta": ["escamas", "pele_umida", "muco", "bioluminescencia"]
	},
	"coralino": {
		"nome": "Coralino colonial",
		"plano_corporal": "colonia_de_polipos_com_esqueleto_calcario",
		"locomocao": ["expandir_colonia", "recolher_polipos", "brotar", "liberar_nuvem"],
		"apendices": ["polipos", "ramos_calcarios", "filamentos", "celulas"],
		"rig": "colonia_coralina",
		"escala": 1.7,
		"paleta": ["calcario", "coral", "anemona", "bioluminescencia"]
	},
	"maquina": {
		"nome": "Máquina autônoma",
		"plano_corporal": "chassi_articulado_com_modulos_mecanicos_substituiveis",
		"locomocao": ["esteiras", "pernas_mecanicas", "rodas", "propulsores"],
		"apendices": ["ferramentas", "canhoes_fantasticos", "sensores", "bracos_modulares"],
		"rig": "maquina_modular",
		"escala": 1.3,
		"paleta": ["metal", "ceramica", "luzes", "desgaste"]
	},
	"ossuario": {
		"nome": "Ossuário",
		"plano_corporal": "esqueleto_agregado_com_ossos_de_multiplas_especies",
		"locomocao": ["montar_esqueleto", "desarticular", "rolar", "recompor"],
		"apendices": ["ossos_suspensos", "costelas", "cranios", "vertebras"],
		"rig": "ossuario_modular",
		"escala": 1.6,
		"paleta": ["osso", "marfim", "poeira", "energia_necrotica"]
	},
	"predador_planador": {
		"nome": "Predador planador",
		"plano_corporal": "corpo_arboricola_com_membranas_de_planagem",
		"locomocao": ["escalar", "planar", "mergulhar", "agarrar"],
		"apendices": ["membranas_laterais", "garras_curvas", "cauda_direcional"],
		"rig": "planador_membranoso",
		"escala": 1.05,
		"paleta": ["pele", "membrana", "pelagem", "camuflagem"]
	}

}

const PALAVRAS_CHAVE := {
	"golem": "golem", "construct": "golem", "construto": "golem", "colosso": "golem",
	"humanoid": "humanoide", "humanoide": "humanoide", "orc": "humanoide", "troll": "humanoide",
	"alien": "alien", "extraterrestre": "alien", "biomecanico": "alien",
	"abissal": "abissal", "profundezas": "abissal", "tentaculo": "abissal", "kraken": "abissal", "leviata": "abissal",
	"gigante": "gigante", "tita": "gigante", "titan": "gigante",
	"inseto": "insetoide", "besouro": "insetoide", "insetoide": "insetoide", "aranha": "aracnideo",
	"dragao": "draconico", "dracon": "draconico", "wyvern": "draconico",
	"vegetal": "vegetal", "arvore": "vegetal", "floral": "vegetal", "raiz": "vegetal",
	"espectral": "espectral", "espirito": "espectral", "fantasma": "espectral",
	"cosmico": "cosmico", "eldritch": "cosmico",
	"anfibio": "anfibio", "sapo": "anfibio", "salamandra": "anfibio",
	"ave": "aviano", "passaro": "aviano", "griff": "aviano", "harpia": "aviano",
	"serpente": "serpentino", "cobra": "serpentino", "naga": "serpentino",
	"gelatina": "gelatinoso", "geleia": "gelatinoso", "slime": "gelatinoso", "amorfo": "gelatinoso",
	"fungo": "fungoide", "micelio": "fungoide", "cogumelo": "fungoide",
	"cristalino": "cristalino", "prisma": "cristalino",
	"subterraneo": "subterraneo", "escavador": "subterraneo", "verme": "subterraneo",
	"parasita": "parasitario", "simbionte": "parasitario",
	"enxame": "enxame", "colonia": "enxame",
	"quimera": "quimerico", "hibrido": "quimerico",
	"morto-vivo": "morto_vivo", "zumbi": "morto_vivo", "lich": "morto_vivo", "necrotico": "morto_vivo",
	"elemental": "elemental", "lava": "elemental", "tempestade": "elemental",
	"demonio": "demonico", "infernal": "demonico",
	"celestial": "celestial", "serafim": "celestial", "querubim": "celestial",
	"aracnideo": "aracnideo", "escorpiao": "aracnideo",
	"molusco": "moluscoide", "polvo": "cefalopode", "lula": "cefalopode",
	"caranguejo": "crustaceo", "lagosta": "crustaceo", "crustaceo": "crustaceo",
	"estrela-do-mar": "equinodermo", "ouriço-do-mar": "equinodermo", "equinodermo": "equinodermo",
	"minhoca": "vermiforme", "verme_anular": "vermiforme", "sanguessuga": "vermiforme",
	"mimetico": "mimetico", "mimico": "mimetico", "bau_mimico": "mimetico", "imitador": "mimetico",
	"armadura_viva": "armadura_viva", "armadura viva": "armadura_viva", "armadura animada": "armadura_viva",
	"umbral": "umbral", "sombra_viva": "umbral", "sombrio": "umbral",
	"oni": "oni", "ogro_ancestral": "oni",
	"construto_arcano": "construto_arcano", "construto arcano": "construto_arcano", "golem_runico": "construto_arcano", "golem runico": "construto_arcano",
	"relicario": "relicario_vivo", "santuario_vivo": "relicario_vivo",
	"mecanico_organico": "mecanico_organico", "bio mecanico": "mecanico_organico",
	"colmeia": "colmeia", "rainha_da_colonia": "colmeia",
	"reptil": "reptiliano", "lagarto": "reptiliano", "crocodilo": "reptiliano",
	"mamifero": "mamiferoide", "urso": "mamiferoide", "felino": "mamiferoide",
	"sanguineo": "sanguineo", "sangue": "sanguineo", "sangue_vivo": "sanguineo",
	"onirico": "onirico", "pesadelo": "onirico",
	"metamorfico": "metamorfico", "casulo": "metamorfico", "larva": "metamorfico",
	"aquatico": "aquatico", "nadador": "aquatico", "tubarao": "aquatico",
	"coralino": "coralino", "coral": "coralino",
	"maquina": "maquina", "automato": "maquina", "robo": "maquina",
	"ossuario": "ossuario", "esqueleto_agregado": "ossuario",
	"planador": "predador_planador", "morcego_planador": "predador_planador"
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


static func _normalizar_texto(valor: String) -> String:
	var texto := valor.to_lower()
	var pares := {
		"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a",
		"é": "e", "è": "e", "ê": "e", "ë": "e",
		"í": "i", "ì": "i", "î": "i", "ï": "i",
		"ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
		"ú": "u", "ù": "u", "û": "u", "ü": "u",
		"ç": "c"
	}
	for origem in pares:
		texto = texto.replace(str(origem), str(pares[origem]))
	return texto


static func resolver_familia(dados: Dictionary) -> String:
	var declarada := _normalizar_texto(str(dados.get("familiaVisualId", "")).strip_edges())
	if FAMILIAS.has(declarada):
		return declarada
	var texto := _normalizar_texto(" ".join([
		str(dados.get("especieId", "")),
		str(dados.get("nome", "")),
		str(dados.get("tipoCorpo", "")),
		str(dados.get("anatomia", ""))
	]))
	var palavras := PALAVRAS_CHAVE.keys()
	palavras.sort_custom(func(a, b): return str(a).length() > str(b).length())
	for palavra in palavras:
		if texto.contains(_normalizar_texto(str(palavra))):
			return str(PALAVRAS_CHAVE[palavra])
	return "bestial"
