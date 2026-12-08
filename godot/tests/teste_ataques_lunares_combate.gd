extends SceneTree

const COMBATE = preload("res://scripts/sistema_combate.gd")
const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")

func _initialize() -> void:
	_validar_catalogo_por_fenomeno()
	_validar_telegrago_e_resolucao()
	_validar_fases_do_chefe()
	_validar_identidade_tatica_por_fenomeno()
	print("OK: padrões lunares, telegráficos e fases de chefes.")
	quit(0)

func _validar_catalogo_por_fenomeno() -> void:
	for evento_id in LUNAR.PERFIS_LUNARES.keys():
		var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento_id]
		var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":[str(evento_id)]}
		var criaturas: Array = LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]),str(perfil.biomas[0]),contexto)
		if criaturas.size() != 4:
			_falhar("Fenômeno deve oferecer três espécies e um chefe: "+str(evento_id))
			return
		for criatura in criaturas:
			var padroes: Array = criatura.get("padroesAtaque",[])
			if padroes.size() < 2:
				_falhar("Criatura lunar sem padrões de ataque utilizáveis: "+str(criatura.get("id","")))
				return
			for padrao in padroes:
				if not padrao is Dictionary or str(padrao.get("aviso","")).is_empty() or float(padrao.get("danoMultiplicador",0.0)) < 1.0:
					_falhar("Padrão lunar precisa ter telegráfico e multiplicador válido.")
					return

func _validar_telegrago_e_resolucao() -> void:
	var inimigo := {
		"id":"teste_lunar",
		"nome":"Predador Lunar",
		"vida":1000,
		"vidaMaxima":1000,
		"rank":"SS",
		"ataque":100,
		"poderMagico":0,
		"mana":0,
		"padroesAtaque":[{"id":"rasgo_lunar","nome":"Rasgo Lunar","danoMultiplicador":1.5,"aviso":"O predador prepara um rasgo luminoso!","parteAtaque":"nucleo","animacaoId":"lunar_rasgo"}],
		"turnoAtaqueEspecial":0
	}
	var historico: Array = []
	var primeiro: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if bool(primeiro.get("preparando",false)):
		_falhar("Ataque especial não deve ignorar o intervalo inicial.")
		return
	var segundo: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if not bool(segundo.get("preparando",false)) or str(segundo.get("id","")) != "rasgo_lunar":
		_falhar("Ataque especial não foi anunciado no turno previsto.")
		return
	if historico.is_empty() or not str(historico.back()).contains("prepara"):
		_falhar("O jogador não recebeu aviso antes do golpe.")
		return
	inimigo["ataqueEspecialPreparando"] = segundo.duplicate(true)
	var terceiro: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if bool(terceiro.get("preparando",true)) or str(terceiro.get("id","")) != "rasgo_lunar":
		_falhar("O golpe anunciado não foi resolvido após a janela defensiva.")
		return

func _validar_fases_do_chefe() -> void:
	var chefe := {
		"id":"chefe_lunar_teste",
		"nome":"Soberano do Véu",
		"vida":650,
		"vidaMaxima":1000,
		"rank":"SSS",
		"ataque":200,
		"poderMagico":0,
		"mana":0,
		"chefeMundial":true,
		"eventoCelesteExclusivo":"lua_negra",
		"faseLunarChefe":1,
		"padroesAtaque":[{"id":"corte_do_veu","nome":"Corte do Véu","danoMultiplicador":1.5,"aviso":"O véu se abre!","parteAtaque":"nucleo"}],
		"turnoAtaqueEspecial":0
	}
	var historico: Array = []
	COMBATE._obter_ataque_especial_para_impacto(chefe,historico)
	if int(chefe.get("faseLunarChefe",1)) != 2:
		_falhar("Chefe não entrou na segunda fase ao perder 35% da vida.")
		return
	chefe["vida"] = 300
	COMBATE._obter_ataque_especial_para_impacto(chefe,historico)
	if int(chefe.get("faseLunarChefe",1)) != 3:
		_falhar("Chefe não entrou na fase final abaixo de 35% da vida.")
		return
	if not historico.any(func(item): return str(item).contains("Apogeu")):
		_falhar("Transição para a fase final não foi anunciada.")
		return

func _validar_identidade_tatica_por_fenomeno() -> void:
 var perfis_esperados := {
  "lua_cheia":["rastreador","anti_esquiva"],
  "superlua":["impacto","anti_defesa"],
  "lua_azul":["interrupcao","anti_magia"],
  "aurora_arcana":["perseguicao","anti_esquiva"],
  "lua_negra":["area","anti_esquiva"],
  "lua_de_sangue":["quebra_guarda","anti_defesa"],
  "eclipse":["anti_magia","anti_magia"],
  "chuva_de_estrelas":["impacto","anti_defesa"]
 }
 var efeitos_esperados := {
  "lua_cheia":"sangramento",
  "superlua":"impacto_tectonico",
  "lua_azul":"drenar_mana",
  "aurora_arcana":"desorientacao",
  "lua_negra":"drenar_mana",
  "lua_de_sangue":"sangramento",
  "eclipse":"vulnerabilidade_umbral",
  "chuva_de_estrelas":"queimadura"
 }
 for evento_id in perfis_esperados:
  var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento_id]
  var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":[evento_id]}
  var criaturas: Array = LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]),str(perfil.biomas[0]),contexto)
  var chefe: Dictionary = criaturas.back()
  var padroes: Array = chefe.get("padroesAtaque",[])
  if padroes.is_empty():
   _falhar("Chefe lunar sem padrões táticos: "+evento_id)
   return
  var padrao: Dictionary = padroes[0]
  if str(padrao.get("efeitoImpacto","")) != str(efeitos_esperados[evento_id]):
   _falhar("Efeito de impacto incorreto para "+evento_id)
   return
  if padroes.size() > 1 and not str(padroes[1].get("efeitoImpacto","")).is_empty():
   _falhar("Golpes comuns não podem carregar efeito exclusivo do chefe: "+evento_id)
   return
  var alvo_teste := {"vida":1000,"vidaMaxima":1000,"mana":100,"manaMaxima":100}
  COMBATE._aplicar_efeito_lunar_no_jogador(alvo_teste,padrao,100,[])
  if str(efeitos_esperados[evento_id]) in ["drenar_mana","desorientacao"]:
   if int(alvo_teste.mana) >= 100:
    _falhar("O efeito lunar não drenou mana: "+evento_id)
    return
  elif int(alvo_teste.vida) >= 1000:
   _falhar("O efeito lunar não causou efeito de impacto: "+evento_id)
   return
  if str(padrao.get("perfilTatico","")) != str(perfis_esperados[evento_id][0]):
   _falhar("Perfil tático incorreto para "+evento_id)
   return
  var tags: Array = padrao.get("tagsTaticas",[])
  if not tags.has(str(perfis_esperados[evento_id][1])):
   _falhar("Chefe não recebeu a resposta tática esperada: "+evento_id)
   return
  var acao_contrariada := COMBATE.ACAO_ESQUIVAR if str(perfis_esperados[evento_id][1]) == "anti_esquiva" else (COMBATE.ACAO_DEFENDER if str(perfis_esperados[evento_id][1]) == "anti_defesa" else COMBATE.ACAO_MAGIA)
  var criatura_memoria := {"memoriaTaticaJogador":{"acoesRecentes":[acao_contrariada,acao_contrariada,acao_contrariada]}}
  if float(COMBATE._obter_bonus_tatico_ataque(criatura_memoria,padrao)) <= 0.0:
   _falhar("O chefe não reconheceu o hábito repetido do jogador: "+evento_id)
   return
  if padroes.size() > 1 and float(COMBATE._obter_bonus_tatico_ataque(criatura_memoria,padroes[1])) != 0.0:
   _falhar("O contra-ataque deve ser exclusivo do golpe-assinatura: "+evento_id)
   return

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE COMBATE LUNAR: "+mensagem)
	quit(1)
