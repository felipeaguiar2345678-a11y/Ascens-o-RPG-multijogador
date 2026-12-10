extends RefCounted

const GERADOR_EQUIPAMENTOS = preload("res://scripts/gerador_equipamentos_criaturas.gd")
## Ecologia independente dos oito fenômenos celestes; espécies virtuais e imutáveis para encontros noturnos.
const PERFIS_LUNARES := {
 "lua_cheia":{"raridade":"raro","multiplicador":0.18,"biomas":["bosque","planicie","cordilheira"],"ecossistemas":["floresta_arcana","central","montanhas_geladas"],"perigo":28},
 "superlua":{"raridade":"lendaria","multiplicador":0.035,"biomas":["cordilheira","dunas"],"ecossistemas":["montanhas_geladas","deserto_ancestral"],"perigo":48},
 "lua_azul":{"raridade":"mitico","multiplicador":0.012,"biomas":["bosque","aurelia"],"ecossistemas":["floresta_arcana","imperio"],"perigo":52},
 "aurora_arcana":{"raridade":"mitico","multiplicador":0.01,"biomas":["bosque","cordilheira"],"ecossistemas":["floresta_arcana","montanhas_gelidas"],"perigo":58},
 "lua_negra":{"raridade":"mitico","multiplicador":0.008,"biomas":["pantano","dunas"],"ecossistemas":["sombras","deserto_ancestral"],"perigo":62},
 "lua_de_sangue":{"raridade":"lendario","multiplicador":0.012,"biomas":["pantano","planicie"],"ecossistemas":["sombras","central"],"perigo":56},
 "eclipse":{"raridade":"unico","multiplicador":0.002,"biomas":["cordilheira","pantano"],"ecossistemas":["montanhas_gelidas","sombras"],"perigo":85},
 "chuva_de_estrelas":{"raridade":"raro","multiplicador":0.025,"biomas":["cordilheira","planicie","aurelia"],"ecossistemas":["montanhas_gelidas","central","imperio"],"perigo":38}
}
## Sorteio no começo de cada noite. Percentuais independentes do respawn dos exemplares.
## A soma fica abaixo de 100%; o restante representa uma noite sem fenômeno especial.
const CHANCES_POR_NOITE := {
 "lua_cheia":14.0,
 "superlua":2.0,
 "lua_azul":3.0,
 "aurora_arcana":3.0,
 "lua_negra":1.2,
 "lua_de_sangue":2.0,
 "eclipse":0.30,
 "chuva_de_estrelas":2.5
}

const CHEFES_LUNARES := {
 "lua_cheia":{"id":"chefe_alfa_luar","nome":"Alfa das Mil Pegadas","habilidade":"uivo_convocador","sinal":"uivos_distantes_em_coro"},
 "superlua":{"id":"chefe_colosso_superlua","nome":"Colosso do Firmamento","habilidade":"ruptura_tectonica","sinal":"tremores_e_fendas_luminosas"},
 "lua_azul":{"id":"chefe_oraculo_abissal","nome":"Oráculo das Marés Azuis","habilidade":"mare_invertida","sinal":"rios_fluindo_contra_a_corrente"},
 "aurora_arcana":{"id":"chefe_raposa_coroa","nome":"Raposa Coroada das Auroras","habilidade":"labirinto_cromatico","sinal":"auroras_visiveis_entre_arvores"},
 "lua_negra":{"id":"chefe_aracnideo_soberano","nome":"Soberano do Véu","habilidade":"teia_de_silencio","sinal":"insetos_e_aves_subitamente_silenciosos"},
 "lua_de_sangue":{"id":"chefe_cervo_carmesim","nome":"Rei da Caçada Rubra","habilidade":"marca_sanguinea","sinal":"vegetacao_com_veios_carmesins"},
 "eclipse":{"id":"lunar_leviata_eclipse","nome":"Leviatã do Eclipse","habilidade":"ruptura_do_firmamento","sinal":"sombras_apontando_para_o_ceu"},
 "chuva_de_estrelas":{"id":"chefe_fenix_meteorica","nome":"Fênix do Primeiro Impacto","habilidade":"chuva_de_fragmentos","sinal":"pedras_aquecidas_caindo_do_ceu"}
}

const ATAQUES_LUNARES := {
 "lua_cheia":["uivo_prateado","investida_lunar","cerco_da_matilha"],
 "superlua":["passo_tectonico","punho_da_superlua","onda_de_falhas"],
 "lua_azul":["oraculo_de_mare","lanca_azul","mare_invertida"],
 "aurora_arcana":["rastro_cromatico","labareda_auroral","dobra_de_espectro"],
 "lua_negra":["teia_sem_luz","passo_entre_sombras","silencio_predatorio"],
 "lua_de_sangue":["galope_sanguineo","chifres_coagulados","marca_sanguinea"],
 "eclipse":["devorar_luz","ruptura_do_firmamento","pulso_do_vazio"],
 "chuva_de_estrelas":["chuva_de_faiscas","renascer_estelar","queda_de_fragmentos"]
}

const PISTAS_AMBIENTAIS := {
 "lua_cheia":["uivos_distantes","pegadas_prateadas","ramos_arranhados"],
 "superlua":["tremores_leves","pedras_fendidas","poeira_suspensa"],
 "lua_azul":["agua_luminosa","cristais_azuis","ecos_sob_a_agua"],
 "aurora_arcana":["poeira_cromatica","folhas_iridescentes","luzes_migratorias"],
 "lua_negra":["silencio_da_fauna","teias_sem_reflexo","zonas_de_luz_ausente"],
 "lua_de_sangue":["vegetacao_carmesi","rastros_vermelhos","animais_em_fuga"],
 "eclipse":["sombras_distorcidas","queda_abrupta_de_temperatura","cicatriz_no_firmamento"],
 "chuva_de_estrelas":["fragmentos_aquecidos","crateras_recentes","trilhas_de_faiscas"]
}

## Determinístico por dia global: todos os jogadores recebem o mesmo resultado.
static func sortear_eventos_inicio_noite(semente_mundo: int, dia_mundo: int) -> Array:
 if semente_mundo <= 0 or dia_mundo <= 0:
  return []
 var rng := RandomNumberGenerator.new()
 rng.seed = int(hash("%d|%d|ecologia_lunar_noite" % [semente_mundo, dia_mundo]))
 var rolagem := rng.randf() * 100.0
 var acumulado := 0.0
 for evento_id in CHANCES_POR_NOITE:
  acumulado += float(CHANCES_POR_NOITE[evento_id])
  if rolagem < acumulado:
   return [str(evento_id)]
 return []

static func probabilidade_noite(evento_id: String) -> float:
 return clampf(float(CHANCES_POR_NOITE.get(evento_id, 0.0)), 0.0, 100.0)

static func obter_chefe_lunar(evento_id: String) -> Dictionary:
 return CHEFES_LUNARES.get(evento_id, {}).duplicate(true)

static func obter_ataques_lunares(evento_id: String) -> Array:
 return ATAQUES_LUNARES.get(evento_id, []).duplicate(true)

## Contrato de arena dos chefes: sinais, perigos e contrajogo são próprios de cada fenômeno.
static func obter_perfil_arena_lunar(evento_id: String) -> Dictionary:
 var perfis := {
  "lua_cheia":{"id":"arena_cacada_prateada","tema":"clareira_de_rastros","perigo":"trilhas_de_perseguicao","sinal":"marcas_prateadas_acendem_antes_da_investida","contrajogo":"romper_linha_de_visao_entre_rochas_e_arvores","duracaoAvisoTurnos":1,"alvo":"faixa_de_perseguicao"},
  "superlua":{"id":"arena_falha_tectonica","tema":"planalto_fraturado","perigo":"fendas_tectonicas","sinal":"rachaduras_luminosas_delimitam_o_impacto","contrajogo":"sair_das_faixas_marcadas_antes_do_abalo","duracaoAvisoTurnos":1,"alvo":"corredor_linear"},
  "lua_azul":{"id":"arena_mare_invertida","tema":"santuario_de_cristal_azul","perigo":"pulso_de_mare_arcana","sinal":"runas_azuis_convergem_para_a_zona_que_sera_atingida","contrajogo":"interromper_o_foco_ou_abandonar_a_zona_rúnica","duracaoAvisoTurnos":1,"alvo":"zona_runica"},
  "aurora_arcana":{"id":"arena_labirinto_auroral","tema":"bosque_de_luzes_vivas","perigo":"corredores_de_ilusao","sinal":"faixas_cromaticas_mostram_o_caminho_falso","contrajogo":"seguir_a_sombra_real_e_evitar_imagens_duplicadas","duracaoAvisoTurnos":1,"alvo":"corredor_enganoso"},
  "lua_negra":{"id":"arena_veu_sem_luz","tema":"ruinas_de_sombra","perigo":"bolso_de_escuridao","sinal":"a_luz_se_retrai_da_area_que_sera_selada","contrajogo":"sair_da_area_escura_ou_usar_luz_arcana","duracaoAvisoTurnos":1,"alvo":"zona_de_silencio"},
  "lua_de_sangue":{"id":"arena_cacada_rubra","tema":"vale_da_vegetacao_carmesi","perigo":"marca_de_cacada","sinal":"veios_vermelhos_pulsam_sob_o_alvo_marcado","contrajogo":"quebrar_a_linha_de_carga_e_alternar_agressor","duracaoAvisoTurnos":1,"alvo":"alvo_marcado"},
  "eclipse":{"id":"arena_firmamento_partido","tema":"cratera_sob_o_eclipse","perigo":"distorcao_de_gravidade_e_luz","sinal":"anel_de_sombra_se_fecha_na_regiao_ameacada","contrajogo":"atravessar_a_abertura_do_anel_antes_do_colapso","duracaoAvisoTurnos":1,"alvo":"anel_de_colapso"},
  "chuva_de_estrelas":{"id":"arena_campo_de_fragmentos","tema":"planicie_de_impactos_celestes","perigo":"fragmentos_meteoricos","sinal":"pontos_incandescentes_marcam_as_crateras_iminentes","contrajogo":"mover_se_para_areas_sem_marcadores","duracaoAvisoTurnos":1,"alvo":"multiplas_zonas"}
 }
 return perfis.get(evento_id, {}).duplicate(true)

## Revela sinais graduais; nunca inclui coordenadas nem ID do ponto de surgimento.
static func gerar_pista_ambiental(evento_id: String, estagio: int, semente: int) -> Dictionary:
 var pistas: Array = PISTAS_AMBIENTAIS.get(evento_id, [])
 if pistas.is_empty() or semente <= 0:
  return {}
 var indice := clampi(estagio, 0, pistas.size() - 1)
 var rng := RandomNumberGenerator.new()
 rng.seed = int(hash("%s|%d|%d|pista" % [evento_id, semente, indice]))
 return {"eventoId":evento_id,"estagio":indice + 1,"pista":str(pistas[indice]),"intensidade":0.25 + 0.25 * float(indice),"localizacaoRevelada":false,"sementePista":rng.randi()}

## id, nome, família visual, elemento, rank, raridade, vida, ataque, defesa, agilidade, magia, partes, habilidades, recompensa
const ESPECIES := {
 "lua_cheia":[
  ["lunar_lobo_prateado","Lobo do Luar Prateado","mamiferoide","arcano","A","raro",460,74,38,92,42,["pelagem_lunar","presas","garras","cauda"],["uivo_prateado","investida_lunar"],"presa_do_luar"],
  ["lunar_cervo_reflexos","Cervo dos Sete Reflexos","celestial","arcano","S","epico",720,92,64,110,88,["galhadas_prismaticas","cascos_luminosos","pelagem_lunar"],["salto_entre_luzes","galhada_refletora"],"galhada_prismatica"],
  ["lunar_lince_prateado","Lince das Sombras Prateadas","mamiferoide","arcano","S","epico",980,138,82,188,105,["pelagem_lunar","presas","garras","orelhas_lunares"],["salto_prateado","rasgo_da_matilha"],"garra_do_lince_lunar"],
 ],
 "superlua":[
  ["lunar_tita_ancestral","Titã da Superlua","gigante","terra","SS","lendario",4800,310,290,35,180,["pele_petrea","ossos_colossais","nucleo_ancestral"],["passo_tectonico","punho_da_superlua"],"fragmento_titanico"],
  ["lunar_draco_alvorada","Draco da Alvorada Antiga","draconico","fogo","SS","lendario",3900,345,220,78,260,["escamas_ancestrais","chifres_dourados","garras_draconicas","membranas_alares"],["sopro_primordial","mergulho_das_montanhas"],"escama_da_superlua"],
  ["lunar_basilisco_tectonico","Basilisco das Falhas Celestes","draconico","terra","SS","lendario",5600,385,360,52,230,["escamas_ancestrais","chifres_dourados","garras_draconicas","crista_petrea"],["tremor_de_crista","sopro_de_magma_lunar"],"escama_do_basilisco"],
 ],
 "lua_azul":[
  ["lunar_oraculo_azul","Oráculo da Lua Azul","celestial","arcano","SS","mitico",2600,210,155,105,430,["olhos_azuis","aneis_runicos","manto_estelar"],["oraculo_de_mare","lanca_azul"],"cristal_da_lua_azul"],
  ["lunar_serpente_azul","Serpente das Marés Celestes","serpentino","agua","S","mitico",1900,175,130,150,310,["escamas_azuladas","crista_celeste","presas_de_mare"],["espiral_celeste","jato_azul"],"escama_celeste"],
  ["lunar_raia_oracular","Raia Oracular das Águas Suspensas","abissal","agua","SS","mitico",3150,225,195,175,470,["membranas_azuis","barbatanas_luminosas","nucleo_etereo","olhos_azuis"],["pulso_de_mare","lanca_de_agua_celeste"],"membrana_oracular"],
 ],
 "aurora_arcana":[
  ["lunar_raposa_aurora","Raposa das Nove Auroras","mamiferoide","arcano","SS","mitico",2200,190,145,220,390,["pelagem_aurora","nove_caudas","presas_arcanas"],["rastro_cromatico","labareda_auroral"],"pelo_da_aurora"],
  ["lunar_manta_aurora","Manta Celeste da Aurora","abissal","agua","SS","mitico",2800,205,180,130,360,["membranas_aurorais","barbatanas_luminosas","nucleo_etereo"],["onda_de_cores","mergulho_auroral"],"membrana_auroral"],
  ["lunar_grifo_iridescente","Grifo das Sete Cores","aviano","arcano","SS","mitico",3650,295,235,205,420,["penas_aurorais","bico_cristalino","garras","asas_iridescentes"],["mergulho_cromatico","rajada_de_espectro"],"pena_do_grifo_auroral"],
 ],
 "lua_negra":[
  ["lunar_aracnideo_umbra","Aracnídeo do Véu Negro","aracnideo","sombra","SS","mitico",3100,275,205,165,320,["quitina_negra","glandula_umbral","fiandeiras_sombrias","oito_patas"],["teia_sem_luz","passo_entre_sombras"],"quitina_do_veu"],
  ["lunar_cavaleiro_vazio","Cavaleiro do Vazio Lunar","armadura_viva","sombra","SSS","mitico",5200,350,410,70,290,["placas_do_vazio","elmo_sem_rosto","nucleo_negro"],["corte_silencioso","muralha_noturna"],"placa_do_vazio"],
  ["lunar_viuva_do_veu","Viúva do Véu Sem Estrelas","aracnideo","sombra","SSS","mitico",4200,340,280,190,390,["quitina_negra","glandula_umbral","fiandeiras_sombrias","oito_patas"],["teia_de_gravidade","mordida_silenciosa"],"glandula_da_viuva"],
 ],
 "lua_de_sangue":[
  ["lunar_cervo_rubro","Cervo Rubro da Caçada","sanguineo","sombra","SS","lendario",3500,330,190,185,245,["galhadas_coaguladas","coracao_pulsante","casco_rubro"],["galope_sanguineo","chifres_coagulados"],"coracao_rubro"],
  ["lunar_morcego_carmesim","Morcego Carmesim","aviano","sombra","S","lendario",2400,255,130,210,220,["asas_carmesim","presas_sanguineas","olhos_vermelhos"],["eco_sanguineo","mergulho_carmesim"],"asa_carmesim"],
  ["lunar_javali_carmim","Javali Carmesim da Guerra Antiga","sanguineo","sombra","SS","lendario",3900,375,250,125,210,["presas_carmesins","coracao_pulsante","couro_rubro","casco_rubro"],["investida_coagulada","frenesi_de_sangue"],"presa_do_javali_carmim"],
 ],
 "eclipse":[
  ["lunar_leviata_eclipse","Leviatã do Eclipse","cosmico","sombra","SSS","unico",18000,920,760,95,1100,["escamas_do_eclipse","olho_singular","aneis_orbitais","nucleo_do_vazio"],["devorar_luz","ruptura_do_firmamento","pulso_do_vazio"],"fragmento_do_eclipse"],
  ["lunar_guardiao_umbra","Guardião da Última Sombra","umbral","sombra","SSS","unico",14500,810,900,60,980,["armadura_umbral","chifres_do_eclipse","nucleo_sombrio"],["sentenca_da_escuridao","manto_terminal"],"nucleo_da_ultima_sombra"],
  ["lunar_serafim_eclipsado","Serafim Eclipsado","umbral","sombra","SSS","unico",16200,880,840,145,1250,["armadura_umbral","asas_de_sombra","olhos","nucleo_sombrio"],["asa_do_apagamento","juizo_do_vazio"],"pena_do_serafim_eclipsado"],
 ],
 "chuva_de_estrelas":[
  ["lunar_fenix_estelar","Fênix dos Fragmentos Estelares","aviano","arcano","S","raro",1150,145,95,170,210,["penas_estelares","bico_cristalino","nucleo_de_estrela"],["chuva_de_faiscas","renascer_estelar"],"pena_estelar"],
  ["lunar_golem_meteorico","Golem Meteórico","cristalino","terra","SS","epico",2900,245,350,42,190,["placas_meteoricas","cristais_de_impacto","nucleo_estelar"],["queda_de_meteorito","onda_de_crateras"],"cristal_meteorico"],
  ["lunar_quimera_cometaria","Quimera Cometária","cristalino","fogo","SS","epico",3450,315,290,110,270,["placas_meteoricas","cristais_de_impacto","nucleo_estelar","garras"],["impacto_cometario","estouro_de_fragmentos"],"cristal_da_quimera"]
 ]
}

static func _combinar_habilidades_lunares(habilidades_base: Array, evento_id: String) -> Array:
 var combinadas: Array = habilidades_base.duplicate(true)
 for ataque in obter_ataques_lunares(evento_id):
  if not combinadas.has(ataque): combinadas.append(ataque)
 return combinadas

## Cada fenômeno ensina o chefe a pressionar uma resposta recorrente do aventureiro.
static func _perfil_tatico_lunar(evento_id: String, habilidade: String, chefe: bool) -> Dictionary:
 var perfis := {
  "lua_cheia":{"perfil":"rastreador","tags":["anti_esquiva"],"estilo":"caçada persistente"},
  "superlua":{"perfil":"impacto","tags":["anti_defesa"],"estilo":"pressão esmagadora"},
  "lua_azul":{"perfil":"interrupcao","tags":["anti_magia"],"estilo":"ruptura arcana"},
  "aurora_arcana":{"perfil":"perseguicao","tags":["anti_esquiva"],"estilo":"perseguição prismática"},
  "lua_negra":{"perfil":"area","tags":["anti_esquiva"],"estilo":"cerco pelas sombras"},
  "lua_de_sangue":{"perfil":"quebra_guarda","tags":["anti_defesa"],"estilo":"execução sanguinária"},
  "eclipse":{"perfil":"anti_magia","tags":["anti_magia","manter_distancia"],"estilo":"supressão do vazio"},
  "chuva_de_estrelas":{"perfil":"impacto","tags":["anti_defesa"],"estilo":"bombardeio meteórico"}
 }
 var perfil: Dictionary = perfis.get(evento_id, {"perfil":"pressao","tags":[],"estilo":"ataque lunar"})
 var texto := habilidade.to_lower()
 var tags: Array = perfil.tags.duplicate(true)
 if texto.contains("area") or texto.contains("onda") or texto.contains("chuva"):
  if not tags.has("anti_esquiva"): tags.append("anti_esquiva")
 if texto.contains("silencio") or texto.contains("selo") or texto.contains("vazio"):
  if not tags.has("anti_magia"): tags.append("anti_magia")
 return {
  "perfilTatico":str(perfil.perfil),
  "tagsTaticas":tags,
  "estiloChefe":str(perfil.estilo) if chefe else ""
 }

## Converte as assinaturas da espécie em padrões que o motor de combate consegue anunciar e resolver.
static func _criar_padroes_ataque_lunar(habilidades: Array, evento_id: String, chefe: bool = false) -> Array:
 var resultado: Array = []
 var escala: Array = [2.15, 1.85, 1.55] if chefe else [1.20, 1.35, 1.50]
 for indice in range(habilidades.size()):
  var habilidade: String = str(habilidades[indice])
  if habilidade.is_empty():
   continue
  var nome: String = habilidade.replace("_", " ").capitalize()
  var aviso: String = "A criatura lunar reúne energia para %s! Prepare sua defesa ou esquiva." % nome
  if habilidade.contains("investida") or habilidade.contains("galope") or habilidade.contains("mergulho") or habilidade.contains("impacto"):
   aviso = "O corpo de %s se inclina para um avanço devastador: %s!" % ["o chefe" if chefe else "a criatura", nome]
  elif habilidade.contains("teia") or habilidade.contains("silencio") or habilidade.contains("sombra"):
   aviso = "As sombras se fecham; %s prepara %s. Não perca o movimento!" % ["o chefe" if chefe else "a criatura", nome]
  elif habilidade.contains("mare") or habilidade.contains("agua") or habilidade.contains("lanca"):
   aviso = "A água ao redor se ergue e se concentra: %s está chegando!" % nome
  elif habilidade.contains("eclipse") or habilidade.contains("vazio") or habilidade.contains("firmamento") or habilidade.contains("luz"):
   aviso = "A luz da arena vacila. %s prepara %s!" % ["o chefe" if chefe else "a criatura", nome]
  var tatico := _perfil_tatico_lunar(evento_id, habilidade, chefe)
  # Um único golpe-assinatura pune o hábito repetido; os demais preservam opções de leitura.
  if indice > 0:
   # Os padrões secundários não devem punir hábitos do jogador; "pressao"
   # também é um perfil anti-defesa e, portanto, não é neutro.
   tatico["perfilTatico"] = ""
   tatico["tagsTaticas"] = []
  var permite_quebra := (chefe and indice == 0) or (not chefe and indice == habilidades.size() - 1)
  var turnos_carga := 1
  var resistencia_quebra := 65
  if chefe and indice == 0:
   turnos_carga = 3 if evento_id == "eclipse" else 2
   var resistencias_evento := {"lua_cheia":105,"superlua":155,"lua_azul":125,"aurora_arcana":120,"lua_negra":145,"lua_de_sangue":135,"eclipse":190,"chuva_de_estrelas":115}
   resistencia_quebra = int(resistencias_evento.get(evento_id, 120))
  elif chefe:
   turnos_carga = 1
   resistencia_quebra = 90
  resultado.append({
   "id": habilidade,
   "nome": nome,
   "danoMultiplicador": float(escala[mini(indice, escala.size() - 1)]),
   "turnosCarga": turnos_carga,
   "permiteQuebra": permite_quebra,
   "resistenciaQuebra": resistencia_quebra,
   "aviso": aviso,
   "parteAtaque": "nucleo",
   "animacaoId": "lunar_" + habilidade,
   "perfilImpacto": "impacto_lunar",
   "eventoCeleste": evento_id,
   "ataqueChefe": chefe,
   "perfilTatico": str(tatico.get("perfilTatico", "pressao")),
   "tagsTaticas": tatico.get("tagsTaticas", []),
   "estiloChefe": str(tatico.get("estiloChefe", ""))
  })
 return resultado

static func criar_contexto_lunar(periodo: String, evento: Dictionary, dia_mundo: int) -> Dictionary:
 var ids: Array = evento.get("eventos", []) if evento.get("eventos", []) is Array else []
 if ids.is_empty() and str(evento.get("id","nenhum")) != "nenhum": ids = str(evento.get("id","")).split("+", false)
 var ativos: Array = []
 for id in ids:
  if PERFIS_LUNARES.has(str(id)): ativos.append(str(id))
 return {"diaMundo":dia_mundo,"periodo":periodo,"noturno":periodo in ["crepusculo","noite","madrugada"],"eventosAtivos":ativos,"perfis":PERFIS_LUNARES}

static func criatura_disponivel_no_evento(criatura: Dictionary, periodo: String, contexto: Dictionary = {}) -> bool:
 var exclusivo := str(criatura.get("eventoCelesteExclusivo","")).strip_edges()
 var somente := bool(criatura.get("somenteDuranteEventoLunar",false)) or not exclusivo.is_empty()
 if not somente: return true
 if periodo not in ["crepusculo","noite","madrugada"]: return false
 var ativos: Array = contexto.get("eventosAtivos",[]) if contexto.get("eventosAtivos",[]) is Array else []
 return not exclusivo.is_empty() and ativos.has(exclusivo)

static func calcular_peso_aparicao(criatura: Dictionary, contexto: Dictionary, bioma: String) -> float:
 if not criatura_disponivel_no_evento(criatura,str(contexto.get("periodo","dia")),contexto): return 0.0
 var exclusivo := str(criatura.get("eventoCelesteExclusivo",""))
 if exclusivo.is_empty(): return 1.0
 var perfil: Dictionary = PERFIS_LUNARES.get(exclusivo,{})
 if perfil.is_empty() or not perfil.biomas.has(bioma): return 0.0
 var mecanica := obter_mecanica_evento(exclusivo)
 var peso := float(perfil.multiplicador) * float(mecanica.get("multiplicadorEncontro", 1.0))
 var ecossistemas: Array = perfil.get("ecossistemas", [])
 if not ecossistemas.has(str(contexto.get("ecossistemaId", contexto.get("ecosistemaId", "")))):
  return 0.0
 return clampf(peso, 0.00001, 1.0)

## Cada fenômeno tem uma regra ecológica distinta; não são apenas skins ou bônus genéricos.
static func obter_mecanica_evento(evento_id: String) -> Dictionary:
 var mecanicas := {
  "lua_cheia":{"tipo":"cacada_em_matilha","multiplicadorEncontro":1.25,"limiteGrupo":5,"densidadeMaxima":0.42,"respawnHoras":18.0,"agressividade":1.15,"modificadorAtaque":1.08,"modificadorAgilidade":1.12,"dropEspecial":1.15,"rastro":"pegadas_prateadas"},
  "superlua":{"tipo":"despertar_titanico","multiplicadorEncontro":0.72,"limiteGrupo":1,"densidadeMaxima":0.06,"respawnHoras":120.0,"agressividade":1.25,"modificadorAtaque":1.2,"modificadorDefesa":1.25,"dropEspecial":1.5,"rastro":"fraturas_tectonicas"},
  "lua_azul":{"tipo":"ressonancia_arcana","multiplicadorEncontro":0.88,"limiteGrupo":2,"densidadeMaxima":0.08,"respawnHoras":96.0,"agressividade":0.9,"modificadorMagia":1.35,"modificadorMana":1.4,"dropEspecial":1.45,"rastro":"cristais_azuis"},
  "aurora_arcana":{"tipo":"migracao_auroral","multiplicadorEncontro":1.05,"limiteGrupo":3,"densidadeMaxima":0.12,"respawnHoras":72.0,"agressividade":0.85,"modificadorAgilidade":1.3,"modificadorMagia":1.2,"dropEspecial":1.35,"rastro":"poeira_cromatica"},
  "lua_negra":{"tipo":"emboscada_umbral","multiplicadorEncontro":0.68,"limiteGrupo":2,"densidadeMaxima":0.04,"respawnHoras":168.0,"agressividade":1.4,"modificadorAtaque":1.25,"modificadorAgilidade":1.2,"dropEspecial":1.6,"rastro":"zonas_sem_luz"},
  "lua_de_sangue":{"tipo":"cacada_sanguinaria","multiplicadorEncontro":0.92,"limiteGrupo":3,"densidadeMaxima":0.07,"respawnHoras":144.0,"agressividade":1.55,"modificadorAtaque":1.3,"modificadorDefesa":0.9,"dropEspecial":1.7,"rastro":"vegetacao_carmesi"},
  "eclipse":{"tipo":"manifestacao_unica","multiplicadorEncontro":0.22,"limiteGrupo":1,"densidadeMaxima":0.005,"respawnHoras":72.0,"agressividade":1.8,"modificadorAtaque":1.45,"modificadorDefesa":1.4,"modificadorMagia":1.5,"dropEspecial":2.0,"rastro":"cicatriz_do_firmamento"},
  "chuva_de_estrelas":{"tipo":"queda_meteorica","multiplicadorEncontro":1.1,"limiteGrupo":2,"densidadeMaxima":0.1,"respawnHoras":48.0,"agressividade":1.0,"modificadorAtaque":1.12,"modificadorDefesa":1.18,"dropEspecial":1.55,"rastro":"fragmentos_estelares"}
 }
 return mecanicas.get(evento_id, {}).duplicate(true)

## Anexa regras do evento à ficha gerada para o servidor e para os snapshots persistentes.
static func aplicar_mecanica_lunar(criatura: Dictionary) -> Dictionary:
 var resultado := criatura.duplicate(true)
 var evento_id := str(resultado.get("eventoCelesteExclusivo", ""))
 if evento_id.is_empty():
  return resultado
 var mecanica := obter_mecanica_evento(evento_id)
 if mecanica.is_empty() or not validar_catalogo_lunar(resultado):
  return {}
 resultado["ecologiaLunar"] = mecanica
 resultado["periodoAtividade"] = "noturna"
 resultado["exclusivaNoturna"] = true
 resultado["somenteDuranteEventoLunar"] = true
 resultado["capacidadePopulacionalLunar"] = float(mecanica.get("densidadeMaxima", 0.01))
 resultado["intervaloRespawnHorasLunar"] = float(mecanica.get("respawnHoras", 168.0))
 resultado["limiteGrupoLunar"] = int(mecanica.get("limiteGrupo", 1))
 resultado["multiplicadorDropLunar"] = float(mecanica.get("dropEspecial", 1.0))
 return resultado

## Evita que o mesmo exemplar único reapareça enquanto seu ciclo de retorno não terminou.
static func pode_reaparecer(estado: Dictionary, agora_unix: int, evento_id: String) -> bool:
 var mecanica := obter_mecanica_evento(evento_id)
 if mecanica.is_empty(): return false
 var proximo := int(estado.get("proximoRespawnUnix", 0))
 if proximo > agora_unix: return false
 if evento_id == "eclipse" and bool(estado.get("exemplarVivo", false)): return false
 return true

static func listar_criaturas_lunares(ecossistema_id: String, bioma: String, contexto: Dictionary) -> Array:
 var resultado: Array = []
 if not bool(contexto.get("noturno",false)): return resultado
 var ativos: Array = contexto.get("eventosAtivos",[]) if contexto.get("eventosAtivos",[]) is Array else []
 for evento_id in ativos:
  var id_evento := str(evento_id)
  var perfil: Dictionary = PERFIS_LUNARES.get(id_evento,{})
  if perfil.is_empty() or not perfil.ecossistemas.has(ecossistema_id) or not perfil.biomas.has(bioma): continue
  for d in ESPECIES.get(id_evento,[]):
   var partes_visuais: Array = d[11].duplicate(true)
   var materiais := _materiais_anatomicos(str(d[2]))
   if not partes_visuais.has("nucleo"): partes_visuais.append("nucleo")
   var tabela_drops: Array = []
   for indice in range(materiais.size()):
    var material: Dictionary = materiais[indice]
    var parte := str(material.parte)
    if not partes_visuais.has(parte): partes_visuais.append(parte)
    tabela_drops.append({"itemId":"drop_"+str(d[0])+"_"+str(indice),"nome":str(material.nome),"categoria":"material","familiaMaterialId":str(material.familia),"parteCorporal":parte,"raridade":str(d[5]),"chance":[0.58,0.42,0.30][indice],"quantidadeMinima":1,"quantidadeMaxima":1})
   tabela_drops.append({"itemId":str(d[13]),"nome":str(d[13]).replace("_"," ").capitalize(),"categoria":"material","familiaMaterialId":"essencia_arcana","parteCorporal":"nucleo","raridade":str(d[5]),"chance":0.12,"quantidadeMinima":1,"quantidadeMaxima":1})
   var ficha_lunar := {
    "id":str(d[0]),"nome":str(d[1]),"descricao":"Espécie exclusiva de "+id_evento.replace("_"," ")+". Só deixa seu esconderijo durante este fenômeno celeste.",
    "ecossistemaId":ecossistema_id,"bioma":bioma,"habitat":_habitat_por_bioma(bioma),"perigo":int(perfil.perigo),
    "rank":str(d[4]),"raridade":str(d[5]),"familiaVisualId":str(d[2]),"elemento":str(d[3]),
    "categoria":"criatura_lunar","eventoCelesteExclusivo":id_evento,"somenteDuranteEventoLunar":true,
    "periodoAtividade":"noturna","exclusivaNoturna":true,"vidaMaxima":int(d[6]),"vida":int(d[6]),
    "ataque":int(d[7]),"defesa":int(d[8]),"agilidade":int(d[9]),"poderMagico":int(d[10]),
    "anatomia":{"partesCorporais":partes_visuais,"rig":str(d[2])},
    "tabelaDrops":tabela_drops,"habilidades":_combinar_habilidades_lunares(d[12], id_evento),"padroesAtaque":_criar_padroes_ataque_lunar(d[12], id_evento),"ataquesLunares":obter_ataques_lunares(id_evento),"padraoCombateLunar":str(obter_mecanica_evento(id_evento).get("tipo","")),"recompensaLunarExclusiva":str(d[13]),
    "chanceAparicaoPercentual":float(perfil.multiplicador)*100.0
   }
   resultado.append(aplicar_mecanica_lunar(ficha_lunar))
  # Cada fenômeno possui um chefe próprio, distinto das espécies comuns da noite.
  var chefe_def: Dictionary = obter_chefe_lunar(id_evento)
  if not chefe_def.is_empty() and not resultado.is_empty():
   var chefe: Dictionary = resultado.back().duplicate(true)
   chefe["id"] = str(chefe_def.id)
   chefe["nome"] = str(chefe_def.nome)
   chefe["descricao"] = "Chefe exclusivo de "+id_evento.replace("_"," ")+". Sua presença é anunciada por sinais ambientais graduais."
   chefe["categoria"] = "chefe_mundial"
   chefe["chefe"] = true
   chefe["chefeMundial"] = true
   chefe["rank"] = "SSS"
   chefe["raridade"] = "unico" if id_evento == "eclipse" else "mitico"
   chefe["vidaMaxima"] = maxi(int(chefe.get("vidaMaxima", 1000)) * 3, 5000)
   chefe["vida"] = chefe["vidaMaxima"]
   chefe["ataque"] = maxi(int(chefe.get("ataque", 100)) * 2, 250)
   chefe["defesa"] = maxi(int(chefe.get("defesa", 100)) * 2, 200)
   chefe["habilidades"] = obter_ataques_lunares(id_evento)
   chefe["padroesAtaque"] = _criar_padroes_ataque_lunar(obter_ataques_lunares(id_evento), id_evento, true)
   chefe["eventoCelesteExclusivo"] = id_evento
   chefe["habilidadeAssinatura"] = str(chefe_def.habilidade)
   chefe["sinalAmbiental"] = str(chefe_def.sinal)
   chefe["perfilArenaLunar"] = obter_perfil_arena_lunar(id_evento)
   chefe["estadoChefeGlobalId"] = str(chefe_def.id)
   chefe["recompensaLunarExclusiva"] = str(chefe_def.id)+"_reliquia"
   chefe["tabelaDrops"] = chefe.get("tabelaDrops", []).duplicate(true)
   chefe["tabelaDrops"].append({"itemId":str(chefe_def.id)+"_reliquia","nome":"Relíquia de "+str(chefe_def.nome),"categoria":"material","familiaMaterialId":"essencia_arcana","parteCorporal":"nucleo","raridade":"unico" if id_evento == "eclipse" else "mitico","chance":0.08,"quantidadeMinima":1,"quantidadeMaxima":1})
   var projeto_armadura := GERADOR_EQUIPAMENTOS.criar_entrada_drop(chefe, 1, int(hash(str(chefe_def.id))), "armadura")
   if not projeto_armadura.is_empty():
    projeto_armadura["categoria"] = "equipamento"
    projeto_armadura["chance"] = 0.035 if id_evento == "eclipse" else 0.06
    chefe["tabelaDrops"].append(projeto_armadura)
   var projeto_arma := GERADOR_EQUIPAMENTOS.criar_entrada_drop(chefe, 1, int(hash(str(chefe_def.id)+"_arma")), "arma")
   if not projeto_arma.is_empty():
    projeto_arma["categoria"] = "equipamento"
    projeto_arma["chance"] = 0.02 if id_evento == "eclipse" else 0.04
    chefe["tabelaDrops"].append(projeto_arma)
   chefe["eventoCelesteExclusivo"] = id_evento
   resultado.append(aplicar_mecanica_lunar(chefe))
 return resultado

static func validar_catalogo_lunar(criatura: Dictionary) -> bool:
 var exclusivo := str(criatura.get("eventoCelesteExclusivo",""))
 if exclusivo.is_empty(): return not bool(criatura.get("somenteDuranteEventoLunar",false))
 return PERFIS_LUNARES.has(exclusivo) and bool(criatura.get("somenteDuranteEventoLunar",false)) and str(criatura.get("periodoAtividade","")) == "noturna"

static func _habitat_por_bioma(bioma: String) -> String:
 match bioma:
  "bosque": return "floresta"
  "cordilheira": return "altitude"
  "pantano": return "lama"
  "dunas": return "areia"
  "aurelia": return "urbano"
  "rio", "lago_agua_doce", "oceano": return "aquatico"
  _: return bioma

static func _materiais_anatomicos(familia: String) -> Array:
 var perfis := {
  "draconico":[{"parte":"escamas","familia":"escama","nome":"Escama lunar"},{"parte":"chifres","familia":"chifre","nome":"Chifre celeste"},{"parte":"garras","familia":"garra","nome":"Garra astral"}],
  "mamiferoide":[{"parte":"pele","familia":"couro","nome":"Pelagem lunar"},{"parte":"presas","familia":"presa","nome":"Presa prateada"},{"parte":"garras","familia":"garra","nome":"Garra do luar"}],
  "celestial":[{"parte":"olhos","familia":"essencia_arcana","nome":"Prisma ocular"},{"parte":"nucleo","familia":"essencia_elemental","nome":"Núcleo celeste"},{"parte":"cristais","familia":"cristal","nome":"Cristal de luz"}],
  "gigante":[{"parte":"pele","familia":"couro","nome":"Couro ancestral"},{"parte":"ossos","familia":"osso","nome":"Osso colossal"},{"parte":"garras","familia":"garra","nome":"Fragmento de garra titânica"}],
  "serpentino":[{"parte":"escamas","familia":"escama","nome":"Escama das marés"},{"parte":"presas","familia":"presa","nome":"Presa celeste"},{"parte":"nucleo","familia":"essencia_arcana","nome":"Núcleo serpentino"}],
  "abissal":[{"parte":"pele","familia":"couro","nome":"Membrana auroral"},{"parte":"tecido_muscular","familia":"tecido","nome":"Fibra auroral"},{"parte":"nucleo","familia":"essencia_elemental","nome":"Núcleo abissal"}],
  "aracnideo":[{"parte":"carapaca","familia":"carapaca","nome":"Quitina umbral"},{"parte":"glandulas","familia":"veneno","nome":"Glândula de sombra"},{"parte":"garras","familia":"garra","nome":"Quelícera negra"}],
  "armadura_viva":[{"parte":"carapaca","familia":"carapaca","nome":"Placa do vazio"},{"parte":"nucleo","familia":"essencia_arcana","nome":"Núcleo vazio"},{"parte":"cristais","familia":"cristal","nome":"Estilhaço umbral"}],
  "sanguineo":[{"parte":"sangue","familia":"essencia_elemental","nome":"Coágulo rubro"},{"parte":"pele","familia":"couro","nome":"Tecido vital"},{"parte":"nucleo","familia":"essencia_arcana","nome":"Coração cristalizado"}],
  "aviano":[{"parte":"penas","familia":"tecido","nome":"Pena estelar"},{"parte":"ossos","familia":"osso","nome":"Osso aéreo"},{"parte":"garras","familia":"garra","nome":"Garra celeste"}],
  "cosmico":[{"parte":"olhos","familia":"essencia_arcana","nome":"Olho do vazio"},{"parte":"cristais","familia":"cristal","nome":"Cristal cósmico"},{"parte":"nucleo","familia":"essencia_elemental","nome":"Núcleo do eclipse"}],
  "umbral":[{"parte":"olhos","familia":"essencia_arcana","nome":"Olho umbral"},{"parte":"garras","familia":"garra","nome":"Garra da última sombra"},{"parte":"nucleo","familia":"essencia_elemental","nome":"Núcleo sombrio"}],
  "cristalino":[{"parte":"cristais","familia":"cristal","nome":"Cristal meteórico"},{"parte":"nucleo","familia":"essencia_arcana","nome":"Núcleo estelar"},{"parte":"carapaca","familia":"carapaca","nome":"Placa mineral"}]
 }
 return perfis.get(familia,perfis["celestial"]).duplicate(true)
