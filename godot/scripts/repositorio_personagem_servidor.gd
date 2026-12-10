extends RefCounted
## Armazenamento local do processo dedicado. Nunca é carregado pelo cliente.
## Adequado para desenvolvimento em um único servidor com disco persistente.

const CAMINHO := "user://dados/personagens_online.json"
const CAMINHO_BACKUP := "user://dados/personagens_online.json.bak"
const LIMITE_ARQUIVO := 16 * 1024 * 1024
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")
const SistemaDrops = preload("res://scripts/sistema_drops.gd")
const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")
const Durabilidade = preload("res://scripts/sistema_durabilidade_equipamentos.gd")
const SistemaMigracao = preload("res://scripts/sistema_migracao_coordenadas.gd")
const SistemaHabilidadeInicial = preload("res://scripts/sistema_habilidade_inicial.gd")
const SistemaInvocacoes = preload("res://scripts/sistema_invocacoes.gd")
const SistemaMoedas = preload("res://scripts/sistema_moedas.gd")
const SistemaOficina = preload("res://scripts/sistema_oficina.gd")
const SistemaLojaAurelia = preload("res://scripts/sistema_loja_aurelia.gd")

## IDs de instância são opacos, únicos por cópia física e nunca derivados apenas do itemId.
func _gerar_id_instancia_equipamento(uid: String, item_id: String) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(("%s|%s|%s|%s" % [uid, item_id, str(Time.get_ticks_usec()), str(randi())]).to_utf8_buffer())
	return "eq_" + hash.finish().hex_encode().substr(0, 24)

## Migra pilhas antigas de equipamentos para cópias físicas independentes.
func _normalizar_instancias_inventario(uid: String, inventario_recebido: Array) -> Array:
	var resultado: Array = []
	var ids_usados: Dictionary = {}
	for bruto in inventario_recebido:
		if not (bruto is Dictionary):
			continue
		var item: Dictionary = bruto.duplicate(true)
		var item_id := str(item.get("itemId", ""))
		var definicao := SistemaEquipamentos.obter(item_id)
		if definicao.is_empty():
			resultado.append(item)
			continue
		var quantidade := clampi(int(item.get("quantidade", 1)), 1, 999)
		for indice in range(quantidade):
			var copia := item.duplicate(true)
			var instancia_id := str(copia.get("instanciaId", ""))
			if instancia_id.is_empty() or ids_usados.has(instancia_id):
				instancia_id = _gerar_id_instancia_equipamento(uid, item_id)
			ids_usados[instancia_id] = true
			copia["instanciaId"] = instancia_id
			copia["quantidade"] = 1
			resultado.append(copia)
	return resultado

## Garante que cada slot ativo aponta para uma cópia física distinta.
func _normalizar_instancias_equipadas(uid: String, perfil: Dictionary) -> void:
	var inventario := _normalizar_instancias_inventario(uid, perfil.get("inventario", []))
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	var instancias: Dictionary = perfil.get("instanciasEquipamento", {}).duplicate(true)
	var usadas: Dictionary = {}
	for slot in Durabilidade.SLOTS_DURAVEIS:
		var item_id := str(equipamentos.get(slot, ""))
		if item_id.is_empty():
			instancias.erase(slot)
			continue
		var atual_id := str(instancias.get(slot, ""))
		var encontrada := false
		if not atual_id.is_empty():
			for item in inventario:
				if str(item.get("instanciaId", "")) == atual_id and str(item.get("itemId", "")) == item_id and not usadas.has(atual_id):
					encontrada = true
					break
		if not encontrada:
			atual_id = ""
			for item in inventario:
				var candidato := str(item.get("instanciaId", ""))
				if str(item.get("itemId", "")) == item_id and not usadas.has(candidato):
					atual_id = candidato
					encontrada = true
					break
		if not encontrada:
			atual_id = _gerar_id_instancia_equipamento(uid, item_id)
			inventario.append({"itemId":item_id,"nome":str(SistemaEquipamentos.obter(item_id).get("nome", item_id)),"categoria":"equipamento","raridade":"comum","quantidade":1,"instanciaId":atual_id})
		instancias[slot] = atual_id
		usadas[atual_id] = true
	var historico: Dictionary = perfil.get("durabilidadeInstancias", {}).duplicate(true)
	for slot in Durabilidade.SLOTS_DURAVEIS:
		var item_id := str(equipamentos.get(slot, ""))
		var instancia_id := str(instancias.get(slot, ""))
		if item_id.is_empty() or instancia_id.is_empty():
			continue
		if not historico.has(instancia_id):
			var legado: Variant = perfil.get("durabilidadeEquipamentos", {}).get(slot, {})
			var durabilidade := int(legado.get("atual", 100)) if legado is Dictionary and str(legado.get("itemId", "")) == item_id else 100
			historico[instancia_id] = {"instanciaId":instancia_id,"itemId":item_id,"atual":clampi(durabilidade, 0, 100),"maxima":100}
		var registro: Dictionary = historico[instancia_id].duplicate(true)
		registro["instanciaId"] = instancia_id
		registro["itemId"] = item_id
		historico[instancia_id] = registro
	perfil["inventario"] = inventario
	perfil["instanciasEquipamento"] = instancias
	perfil["durabilidadeInstancias"] = historico
	perfil["durabilidadeEquipamentos"] = Durabilidade.normalizar(perfil.get("durabilidadeEquipamentos", {}), equipamentos, instancias)
	for slot in Durabilidade.SLOTS_DURAVEIS:
		var instancia_id := str(instancias.get(slot, ""))
		if not instancia_id.is_empty() and historico.has(instancia_id):
			perfil["durabilidadeEquipamentos"][slot] = historico[instancia_id].duplicate(true)

## Chave opaca e estável por conta. O UID nunca aparece no nome do documento D1.
static func chave_documento_global(uid: String) -> String:
	if uid.is_empty() or uid.length() > 128 or not uid.is_valid_filename():
		return ""
	var hash := HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK:
		return ""
	hash.update(uid.to_utf8_buffer())
	return "character_" + hash.finish().hex_encode()

## Exporta apenas um perfil validado, nunca o banco local inteiro de todos os jogadores.
func exportar_perfil_persistente(uid: String) -> Dictionary:
	if not _uid_valido(uid):
		return {}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		return {}
	var personagens: Dictionary = banco.get("personagens", {})
	if not personagens.has(uid) or not (personagens[uid] is Dictionary):
		return {}
	var perfil: Dictionary = personagens[uid].duplicate(true)
	if str(perfil.get("uid", "")) != uid or not _snapshot_valido(perfil):
		return {}
	return {"versao":1,"uid":uid,"perfil":perfil}

## D1 é autoritativo após a migração. Só importa snapshots completos e validados
## e nunca aceita um perfil pertencente a outra conta.
func importar_perfil_persistente(uid: String, payload: Variant) -> bool:
	if not _uid_valido(uid) or not (payload is Dictionary) or int(payload.get("versao", 0)) != 1 or str(payload.get("uid", "")) != uid:
		return false
	var perfil: Variant = payload.get("perfil", null)
	if not (perfil is Dictionary) or str(perfil.get("uid", "")) != uid or not _snapshot_valido(perfil):
		return false
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		return false
	var personagens: Dictionary = banco.get("personagens", {}).duplicate(true)
	personagens[uid] = perfil.duplicate(true)
	banco["personagens"] = personagens
	banco["versao"] = 1
	banco["versaoCoordenadas"] = SistemaMigracao.VERSAO_COORDENADAS
	return _gravar_banco(banco)

func carregar_ou_criar(uid: String) -> Dictionary:
	if not _uid_valido(uid):
		return {}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		push_error("Banco local de personagens inválido; entrada bloqueada para evitar sobrescrita.")
		return {}
	var registros: Dictionary = banco.get("personagens", {})
	if registros.has(uid):
		var existente = registros[uid]
		if not (existente is Dictionary) or str(existente.get("uid", "")) != uid:
			return {}
		var perfil_existente: Dictionary = existente.duplicate(true)
		if bool(perfil_existente.get("personagemCriado", false)):
			var antes_migracao := perfil_existente.duplicate(true)
			_normalizar_instancias_equipadas(uid, perfil_existente)
			if perfil_existente != antes_migracao and not salvar(uid, perfil_existente):
				push_error("Não foi possível migrar as identidades individuais dos equipamentos.")
				return {}
		return perfil_existente.duplicate(true)

	var novo := {
		"uid": uid,
		"personagemId": uid,
		"nome": "",
		"personagemCriado": false,
		"nivel": 1,
		"experiencia": 0,
		"vida": 100,
		"vidaMaxima": 100,
		"mana": 50,
		"manaMaxima": 50,
		"forca": 5,
		"inteligencia": 5,
		"agilidade": 5,
		"vitalidade": 5,
		"espirito": 5,
		"pontoMundoId": "clareira_inicial",
		"x": 1190.0,
		"y": 1520.0,
		"pontoRenascimentoId": "clareira_inicial",
		"xRenascimento": 1190.0,
		"yRenascimento": 1520.0,
		"aparenciaId": "",
		"inventario": [],
		"coletaRecursos": {},
		"moedas": SistemaMoedas.criar_saldo_vazio(),
		"missoes": {},
		"missoesConcluidas": {},
		"encontrosRecompensados": [],
		"derrotasCooperativasProcessadas": [],
		"maestriaArmas": {},
		"durabilidadeEquipamentos": {},
		"instanciasEquipamento": {},
		"durabilidadeInstancias": {},
		"equipamentos": {"mao_principal":"","mao_secundaria":"","cabeca":"","torso":"","pernas":"","maos":"","pes":"","costas":"","anel":"","colar":"","bracelete":"","cinto":""},
		"sexo": "", "racaId": "", "classeId": "", "afinidadesFisicas": [], "afinidadesMagicas": [], "anatomiaRacial": {},
		"revisaoServidor": 1
	}
	registros[uid] = novo
	banco["personagens"] = registros
	if not _gravar_banco(banco):
		return {}
	return novo.duplicate(true)

## Atualiza somente o estado de missões do personagem, sempre partindo da revisão mais recente.
## Deve ser chamado exclusivamente pela lógica do servidor após validar os eventos do mundo.
func salvar_missoes(uid: String, missoes: Dictionary) -> Dictionary:
	if not _uid_valido(uid) or not _missoes_validas(missoes):
		return {"ok": false, "erro": "Estado de missões inválido."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok": false, "erro": "Personagem não encontrado."}
	perfil["missoes"] = missoes.duplicate(true)
	if not salvar(uid, perfil):
		return {"ok": false, "erro": "Não foi possível persistir as missões."}
	return {"ok": true, "perfil": perfil.duplicate(true)}

## Atualiza o último ponto seguro após validação de checkpoint pelo servidor.
## Nunca expor esta operação como RPC nem aceitar coordenadas diretamente do cliente.
func atualizar_ponto_renascimento(uid: String, ponto_id: String, x: float, y: float) -> Dictionary:
	var id := ponto_id.strip_edges()
	if not _uid_valido(uid) or id.is_empty() or id.length() > 128 or not id.is_valid_filename():
		return {"ok":false,"erro":"Identificação do ponto de renascimento inválida."}
	if not is_finite(x) or not is_finite(y) or x < 0.0 or x > 2400.0 or y < 0.0 or y > 2400.0:
		return {"ok":false,"erro":"Coordenadas do ponto de renascimento inválidas."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	perfil["pontoRenascimentoId"] = id
	perfil["xRenascimento"] = x
	perfil["yRenascimento"] = y
	perfil["pontoMundoId"] = id
	perfil["x"] = x
	perfil["y"] = y
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível persistir o ponto de renascimento."}
	return {"ok":true,"pontoRenascimentoId":id,"x":x,"y":y,"perfil":perfil.duplicate(true)}

func _missoes_validas(missoes: Dictionary) -> bool:
	if missoes.size() > 200:
		return false
	const status_permitidos := ["em_andamento", "objetivos_concluidos", "recompensada", "recusada", "abandonada"]
	const dificuldades_permitidas := ["facil", "fácil", "media", "média", "dificil", "difícil", "extrema"]
	const campos_permitidos := ["status", "dificuldade", "progresso", "iniciadaEmUnix", "npcId", "titulo", "abandonadaEmUnix", "recompensadaEmUnix"]
	for missao_id in missoes:
		if str(missao_id).strip_edges().is_empty() or str(missao_id).length() > 128 or not (missoes[missao_id] is Dictionary):
			return false
		var registro: Dictionary = missoes[missao_id]
		for campo in registro:
			if not campos_permitidos.has(str(campo)):
				return false
		var status := str(registro.get("status", ""))
		if not status_permitidos.has(status):
			return false
		if registro.has("npcId") and (str(registro["npcId"]).strip_edges().is_empty() or str(registro["npcId"]).length() > 128):
			return false
		if registro.has("titulo") and (str(registro["titulo"]).strip_edges().is_empty() or str(registro["titulo"]).length() > 120):
			return false
		if status in ["em_andamento", "objetivos_concluidos", "recompensada", "abandonada"]:
			var dificuldade := str(registro.get("dificuldade", "")).strip_edges().to_lower()
			if not dificuldades_permitidas.has(dificuldade):
				return false
			var progresso = registro.get("progresso", {})
			if not (progresso is Dictionary) or progresso.is_empty() or progresso.size() > 20:
				return false
			for objetivo_id in progresso:
				if str(objetivo_id).strip_edges().is_empty() or str(objetivo_id).length() > 128:
					return false
				var valor_progresso = progresso[objetivo_id]
				if typeof(valor_progresso) != TYPE_INT and typeof(valor_progresso) != TYPE_FLOAT:
					return false
				var progresso_numerico := float(valor_progresso)
				if not is_finite(progresso_numerico) or progresso_numerico < 0.0 or progresso_numerico > 100000.0 or floor(progresso_numerico) != progresso_numerico:
					return false
			if int(registro.get("iniciadaEmUnix", 0)) <= 0:
				return false
		if status == "abandonada" and int(registro.get("abandonadaEmUnix", 0)) <= 0:
			return false
		if status == "recompensada" and int(registro.get("recompensadaEmUnix", 0)) <= 0:
			return false
	return true

func criar_personagem(uid: String, nome: String, sexo: String, aparencia_id: String, raca_id: String, classe_id: String) -> Dictionary:
	var nome_limpo := nome.strip_edges()
	if not _uid_valido(uid) or nome_limpo.length() < 3 or nome_limpo.length() > 20:
		return {}
	var escolhas := CATALOGO.montar_perfil(sexo, aparencia_id, raca_id, classe_id)
	if escolhas.is_empty():
		return {}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty() or bool(perfil.get("personagemCriado", false)):
		return {}
	perfil["nome"] = nome_limpo
	perfil["personagemCriado"] = true
	for chave in escolhas:
		perfil[chave] = escolhas[chave]
	# Gera uma habilidade inicial no servidor, uma única vez, conforme raça e classe.
	if not bool(perfil.get("habilidadesIniciaisGeradas", false)):
		var habilidade_inicial: Dictionary = SistemaHabilidadeInicial.gerar(escolhas, uid)
		if habilidade_inicial.is_empty():
			return {}
		perfil["habilidades"] = [habilidade_inicial]
		perfil["habilidadeInicialId"] = str(habilidade_inicial.get("id", ""))
		perfil["habilidadesIniciaisGeradas"] = true
		if classe_id == "invocador":
			var invocacao_inicial := SistemaInvocacoes.gerar_inicial(uid)
			if invocacao_inicial.is_empty():
				return {}
			perfil["invocacoes"] = [invocacao_inicial]
			perfil["invocacaoInicialId"] = str(invocacao_inicial.get("id", ""))
			perfil["invocacaoAtivaId"] = str(invocacao_inicial.get("id", ""))
			perfil["invocacaoInicialGerada"] = true
			habilidade_inicial["invocacaoId"] = str(invocacao_inicial.get("id", ""))
			habilidade_inicial["custoMana"] = 5
			perfil["habilidades"] = [habilidade_inicial]
	if not salvar(uid, perfil):
		return {}
	return perfil.duplicate(true)
func salvar(uid: String, snapshot: Dictionary) -> bool:
	if not _uid_valido(uid) or str(snapshot.get("uid", "")) != uid:
		return false
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		return false
	var registros: Dictionary = banco.get("personagens", {})
	var atual: Dictionary = registros.get(uid, {})
	if atual.is_empty():
		return false

	# Impede que um snapshot antigo sobrescreva uma versão mais nova.
	var revisao_atual := int(atual.get("revisaoServidor", 0))
	if int(snapshot.get("revisaoServidor", -1)) != revisao_atual:
		push_error("DIAGNÓSTICO SALVAR: revisão desatualizada; snapshot=%s atual=%s uid=%s" % [str(snapshot.get("revisaoServidor", -1)), str(revisao_atual), uid])
		return false
	# Somente campos conhecidos são persistidos; a revisão é controlada aqui.
	var revisao := revisao_atual + 1
	var salvo := atual.duplicate(true)
	for chave in ["nome", "personagemCriado", "sexo", "racaId", "racaNome", "classeId", "classeNome", "descricaoRaca", "descricaoClasse", "afinidadesFisicas", "afinidadesMagicas", "anatomiaRacial", "nivel", "experiencia", "vida", "vidaMaxima", "mana", "manaMaxima", "forca", "inteligencia", "agilidade", "vitalidade", "espirito", "pontoMundoId", "x", "y", "pontoRenascimentoId", "xRenascimento", "yRenascimento", "aparenciaId", "inventario", "coletaRecursos", "moedas", "missoes", "missoesConcluidas", "equipamentos", "durabilidadeEquipamentos", "instanciasEquipamento", "durabilidadeInstancias", "habilidades", "habilidadeInicialId", "habilidadesIniciaisGeradas", "invocacoes", "invocacaoInicialId", "invocacaoAtivaId", "invocacaoInicialGerada", "tentativasDomesticacao", "encontrosRecompensados", "derrotasCooperativasProcessadas", "maestriaArmas"]:
		if snapshot.has(chave):
			salvo[chave] = snapshot[chave]
	salvo["uid"] = uid
	salvo["revisaoServidor"] = revisao
	if not _snapshot_valido(salvo):
		push_error("DIAGNÓSTICO SALVAR: snapshot inválido; missoes=%s moedas=%s uid=%s" % [str(salvo.get("missoes", {})), str(salvo.get("moedas", {})), uid])
		return false
	registros[uid] = salvo
	banco["personagens"] = registros
	if not _gravar_banco(banco):
		return false
	snapshot["revisaoServidor"] = revisao
	return true


 
## Salva o progresso individual das armas sem aceitar snapshots antigos do personagem.
func salvar_maestria_armas(uid: String, maestrias: Dictionary) -> Dictionary:
	if not _uid_valido(uid) or maestrias.size() > 500:
		return {"ok":false,"erro":"Dados de maestria inválidos."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado para salvar a maestria."}
	perfil["maestriaArmas"] = maestrias.duplicate(true)
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível persistir a maestria da arma."}
	return {"ok":true,"perfil":perfil.duplicate(true)}

## Cada jogador possui três tentativas para cada indivíduo selvagem.
func registrar_tentativa_domesticacao(uid: String, individuo_id: String) -> Dictionary:
	if not _uid_valido(uid) or individuo_id.strip_edges().is_empty():
		return {"ok":false,"erro":"Identificação inválida da criatura."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var tentativas: Dictionary = perfil.get("tentativasDomesticacao", {})
	var usadas := int(tentativas.get(individuo_id, 0))
	if usadas >= SistemaInvocacoes.MAX_TENTATIVAS_DOMESTICACAO:
		return {"ok":false,"erro":"Você já usou as 3 tentativas para essa criatura."}
	usadas += 1
	tentativas[individuo_id] = usadas
	perfil["tentativasDomesticacao"] = tentativas
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível registrar a tentativa."}
	return {"ok":true,"usadas":usadas,"restantes":SistemaInvocacoes.MAX_TENTATIVAS_DOMESTICACAO-usadas,"perfil":perfil.duplicate(true)}

## Domesticação e progressão são operações do servidor; o cliente não escolhe atributos nem chance.
func registrar_domesticacao(uid: String, criatura_catalogada: Dictionary) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var resultado: Dictionary = SistemaInvocacoes.domesticar(perfil, criatura_catalogada)
	if not bool(resultado.get("ok", false)):
		return resultado
	var colecao: Array = perfil.get("invocacoes", [])
	colecao.append(resultado["invocacao"])
	perfil["invocacoes"] = colecao
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a criatura domesticada."}
	resultado["perfil"] = perfil.duplicate(true)
	return resultado

func selecionar_invocacao(uid: String, invocacao_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty():
		return {"ok":false,"erro":"Personagem não encontrado."}
	if not SistemaInvocacoes.selecionar(perfil, invocacao_id):
		return {"ok":false,"erro":"Essa invocação não pertence à sua coleção."}
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a seleção."}
	return {"ok":true,"invocacaoAtivaId":invocacao_id}

func alimentar_invocacao(uid: String, invocacao_id: String, monstro_derrotado: Dictionary) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var perfil: Dictionary = carregar_ou_criar(uid)
	if perfil.is_empty():
		return {"ok":false,"erro":"Personagem não encontrado."}
	var colecao: Array = perfil.get("invocacoes", [])
	for indice in range(colecao.size()):
		if str(colecao[indice].get("id", "")) != invocacao_id:
			continue
		var resultado: Dictionary = SistemaInvocacoes.alimentar(colecao[indice], monstro_derrotado)
		if not bool(resultado.get("ok", false)):
			return resultado
		colecao[indice] = resultado["invocacao"]
		perfil["invocacoes"] = colecao
		if not salvar(uid, perfil):
			return {"ok":false,"erro":"Não foi possível salvar a evolução da invocação."}
		resultado["perfil"] = perfil.duplicate(true)
		return resultado
	return {"ok":false,"erro":"Invocação não encontrada na coleção."}

## Consome um ovo e cria o companheiro em uma única gravação do perfil.
func chocar_ovo(uid: String, item_id: String) -> Dictionary:
	if not _uid_valido(uid) or item_id.strip_edges().is_empty():
		return {"ok":false,"erro":"Identificação do ovo inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	if str(perfil.get("classeId", "")) == "invocador":
		return {"ok":false,"erro":"Invocadores devem domesticar criaturas; ovos são para as demais classes."}
	var inventario: Array = perfil.get("inventario", [])
	var indice_ovo := -1
	for i in range(inventario.size()):
		var item: Dictionary = inventario[i]
		if str(item.get("itemId", "")) == item_id and str(item.get("categoria", "")).to_lower() == "ovo" and int(item.get("quantidade", 0)) > 0:
			indice_ovo = i
			break
	if indice_ovo < 0:
		return {"ok":false,"erro":"Você não possui esse ovo."}
	var ovo: Dictionary = inventario[indice_ovo]
	var resultado := SistemaInvocacoes.chocar_ovo(perfil, ovo)
	if not bool(resultado.get("ok", false)):
		return resultado
	var colecao: Array = perfil.get("invocacoes", [])
	colecao.append(resultado["invocacao"])
	perfil["invocacoes"] = colecao
	var quantidade := int(ovo.get("quantidade", 0)) - 1
	if quantidade <= 0:
		inventario.remove_at(indice_ovo)
	else:
		inventario[indice_ovo]["quantidade"] = quantidade
	perfil["inventario"] = inventario
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a eclosão do ovo."}
	resultado["perfil"] = perfil.duplicate(true)
	return resultado

## Compra atômica na loja de Aurélia. ID, preço e item vêm do catálogo do servidor.
## O cliente nunca envia preço, saldo, descrição nem o item que será gravado.
func comprar_item_loja(uid: String, item_id: String, quantidade: int) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	item_id = item_id.strip_edges()
	var produto := SistemaLojaAurelia.obter_produto(item_id)
	if produto.is_empty():
		return {"ok":false,"erro":"Esse produto não existe na loja de Aurélia."}
	if quantidade < 1 or quantidade > 20:
		return {"ok":false,"erro":"Escolha uma quantidade entre 1 e 20."}
	var categoria := str(produto.get("categoria", ""))
	if categoria in ["arma", "equipamento", "escudo", "acessorio"]:
		if SistemaEquipamentos.obter(item_id).is_empty():
			return {"ok":false,"erro":"O produto não possui definição de equipamento válida."}
	elif categoria == "consumivel":
		var efeito := str(produto.get("efeito", ""))
		var valor_efeito := int(produto.get("valor", 0))
		if efeito not in ["cura", "mana"] or valor_efeito < 1 or valor_efeito > 100:
			return {"ok":false,"erro":"O consumível não possui efeito válido."}
	else:
		return {"ok":false,"erro":"Categoria de produto não permitida na loja."}
	var preco_unitario := int(produto.get("precoBronze", 0))
	var quantidade_por_unidade := int(produto.get("quantidade", 1))
	if preco_unitario < 1 or quantidade_por_unidade < 1:
		return {"ok":false,"erro":"O catálogo da loja contém um produto inválido."}
	var total := preco_unitario * quantidade
	if total <= 0 or total > 2_000_000_000:
		return {"ok":false,"erro":"Valor total da compra inválido."}

	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	if SistemaMoedas.valor_total_em_bronze(saldo) < total:
		return {"ok":false,"erro":"Moedas insuficientes para essa compra."}
	var saldo_atualizado := _deduzir_valor_moedas(saldo, total)
	if saldo_atualizado.is_empty():
		return {"ok":false,"erro":"Não foi possível calcular o troco da compra."}

	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	var modelo: Dictionary = {
		"itemId":item_id,
		"nome":str(produto.get("nome", item_id)),
		"categoria":str(produto.get("categoria", "material")),
		"raridade":str(produto.get("raridade", "comum")),
		"quantidade":quantidade_por_unidade
	}
	for campo in ["efeito", "valor"]:
		if produto.has(campo):
			modelo[campo] = produto[campo]
	_adicionar_item_transferido(inventario, modelo, quantidade_por_unidade * quantidade)
	perfil["moedas"] = saldo_atualizado
	perfil["inventario"] = inventario
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"A compra não foi salva; suas moedas não foram confirmadas como gastas."}
	return {
		"ok":true,
		"perfil":perfil.duplicate(true),
		"produto":modelo.duplicate(true),
		"quantidade":quantidade,
		"precoTotalBronze":total,
		"moedas":saldo_atualizado.duplicate(true)
	}


## Venda de materiais autorizados do inventário para o mercador de Aurélia.
## O servidor define o preço, valida a pilha e grava item removido + crédito no mesmo perfil.
func vender_item_loja(uid: String, item_id: String, quantidade: int) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	item_id = item_id.strip_edges()
	var preco_unitario := SistemaLojaAurelia.preco_venda_unitario(item_id)
	if preco_unitario <= 0:
		return {"ok":false,"erro":"O mercador não compra esse tipo de item."}
	if quantidade < 1 or quantidade > 999:
		return {"ok":false,"erro":"Escolha uma quantidade entre 1 e 999."}

	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var transferencia := _preparar_transferencia_item(perfil, item_id, quantidade)
	if not bool(transferencia.get("ok", false)):
		return {"ok":false,"erro":str(transferencia.get("erro", "Material indisponível."))}
	var modelo: Dictionary = transferencia.get("item", {})
	if str(modelo.get("categoria", "")) != "material":
		return {"ok":false,"erro":"O mercador aceita apenas materiais coletados."}

	var total := preco_unitario * quantidade
	if total <= 0 or total > 2_000_000_000:
		return {"ok":false,"erro":"Valor total da venda inválido."}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	var novo_saldo := _adicionar_valor_moedas(saldo, total)
	if novo_saldo.is_empty():
		return {"ok":false,"erro":"Sua carteira atingiria o limite de saldo."}

	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	_remover_quantidade_item(inventario, modelo, quantidade)
	perfil["inventario"] = inventario
	perfil["moedas"] = novo_saldo
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"A venda não foi salva; nenhum crédito foi confirmado."}
	return {
		"ok":true,
		"perfil":perfil.duplicate(true),
		"item":modelo.duplicate(true),
		"quantidade":quantidade,
		"precoUnitarioBronze":preco_unitario,
		"valorRecebidoBronze":total,
		"moedas":novo_saldo.duplicate(true)
	}


## Saldo de moedas e conversão são operações exclusivas do servidor.
func conceder_moedas(uid: String, denominacao: String, quantidade: int) -> Dictionary:
	if not _uid_valido(uid) or not SistemaMoedas.DENOMINACOES.has(denominacao):
		return {"ok":false,"erro":"Moeda ou conta inválida."}
	if quantidade <= 0 or quantidade > SistemaMoedas.LIMITE_SALDO:
		return {"ok":false,"erro":"Quantidade de moedas inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	var novo_saldo := int(saldo.get(denominacao, 0)) + quantidade
	if novo_saldo > SistemaMoedas.LIMITE_SALDO:
		return {"ok":false,"erro":"O limite dessa moeda seria ultrapassado."}
	saldo[denominacao] = novo_saldo
	perfil["moedas"] = saldo
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar as moedas."}
	return {"ok":true,"moedas":saldo.duplicate(true),"quantidadeRecebida":quantidade,"denominacao":denominacao}

func converter_moedas(uid: String, denominacao_origem: String, quantidade: int) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	if quantidade < 100 or quantidade % 100 != 0:
		return {"ok":false,"erro":"A conversão exige múltiplos de 100 moedas."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var resultado := SistemaMoedas.converter(perfil.get("moedas", {}), denominacao_origem, quantidade)
	if not bool(resultado.get("ok", false)):
		return resultado
	perfil["moedas"] = resultado["moedas"]
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a conversão."}
	resultado["perfil"] = perfil.duplicate(true)
	return resultado


## Conclui e paga uma missão uma única vez por personagem.
## A dificuldade e o valor são processados no servidor; o cliente não escolhe a quantia.
func concluir_missao(uid: String, missao_id: String, dificuldade: String) -> Dictionary:
	var id := missao_id.strip_edges()
	if not _uid_valido(uid) or id.is_empty() or id.length() > 128:
		return {"ok":false,"erro":"Identificação de missão inválida."}
	var chave_dificuldade := dificuldade.strip_edges().to_lower()
	var entrada := SistemaDrops.criar_entrada_moeda_missao(chave_dificuldade)
	if entrada.is_empty():
		return {"ok":false,"erro":"Dificuldade de missão inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var concluidas: Dictionary = perfil.get("missoesConcluidas", {}).duplicate(true)
	if concluidas.has(id):
		return {"ok":false,"duplicada":true,"erro":"Esta missão já foi recompensada."}
	var missoes: Dictionary = perfil.get("missoes", {}).duplicate(true)
	if not missoes.has(id) or not (missoes[id] is Dictionary):
		return {"ok":false,"erro":"A missão não está registrada no personagem."}
	var registro_missao: Dictionary = missoes[id].duplicate(true)
	if str(registro_missao.get("status", "")) != "objetivos_concluidos":
		return {"ok":false,"erro":"Os objetivos da missão ainda não foram concluídos pelo servidor."}
	if str(registro_missao.get("dificuldade", "")).strip_edges().to_lower() != chave_dificuldade:
		return {"ok":false,"erro":"A dificuldade não corresponde à definição aceita pelo servidor."}
	if concluidas.size() >= 10000:
		return {"ok":false,"erro":"Limite de histórico de missões atingido."}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var quantidade := rng.randi_range(int(entrada["quantidadeMinima"]), int(entrada["quantidadeMaxima"]))
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	var novo_total := int(saldo.get("bronze", 0)) + quantidade
	if novo_total > SistemaMoedas.LIMITE_SALDO:
		return {"ok":false,"erro":"Saldo máximo de Bronzhar atingido."}
	saldo["bronze"] = novo_total
	var recibo := {
		"missaoId":id,
		"dificuldade":chave_dificuldade,
		"concluidaEmUnix":int(Time.get_unix_time_from_system()),
		"recompensas":[
			{
				"denominacao":"bronze",
				"nome":SistemaMoedas.nome_com_simbolo("bronze"),
				"quantidade":quantidade
			}
		]
	}
	concluidas[id] = recibo
	registro_missao["status"] = "recompensada"
	registro_missao["recompensadaEmUnix"] = int(recibo["concluidaEmUnix"])
	missoes[id] = registro_missao
	perfil["moedas"] = saldo
	perfil["missoes"] = missoes
	perfil["missoesConcluidas"] = concluidas
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a conclusão da missão."}
	return {
		"ok":true,"missaoId":id,"quantidadeRecebida":quantidade,
		"denominacao":"bronze","nomeMoeda":SistemaMoedas.nome_com_simbolo("bronze"),
		"moedas":saldo.duplicate(true),"perfil":perfil.duplicate(true)
	}

## Registra coleta individual e recompensa no mesmo snapshot do personagem.
## O chamador é o servidor e já validou posição, bioma e definição do ponto.
func registrar_coleta_recurso(uid: String, no_id: String, drop: Dictionary, respawn_segundos: int, agora_unix: int) -> Dictionary:
	if not _uid_valido(uid) or no_id.strip_edges().is_empty() or no_id.length() > 128:
		return {"ok":false,"erro":"Identificação do recurso inválida."}
	var item_id := str(drop.get("itemId", "")).strip_edges()
	var quantidade := int(drop.get("quantidade", 0))
	var raridade := str(drop.get("raridade", ""))
	if item_id.is_empty() or item_id.length() > 128 or quantidade < 1 or quantidade > 999 or respawn_segundos < 60 or respawn_segundos > 86400 or agora_unix <= 0 or not SistemaDrops.RARIDADES.has(raridade):
		return {"ok":false,"erro":"Recompensa de coleta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var coletas: Dictionary = perfil.get("coletaRecursos", {}).duplicate(true)
	if coletas.size() > 512:
		return {"ok":false,"erro":"Registro de coleta atingiu o limite seguro."}
	var ultima := int(coletas.get(no_id, 0))
	if ultima < 0 or agora_unix < ultima:
		return {"ok":false,"erro":"Relógio de coleta inválido."}
	if ultima > 0 and agora_unix - ultima < respawn_segundos:
		return {"ok":false,"erro":"Este recurso ainda está se recuperando."}
	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	var modelo := {
		"itemId":item_id,
		"nome":str(drop.get("nome", item_id)),
		"categoria":"material",
		"raridade":raridade,
		"quantidade":quantidade
	}
	_adicionar_item_transferido(inventario, modelo, quantidade)
	coletas[no_id] = agora_unix
	perfil["inventario"] = inventario
	perfil["coletaRecursos"] = coletas
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a coleta no personagem."}
	return {"ok":true,"perfil":perfil.duplicate(true),"drop":modelo}

func conceder_drops(uid: String, drops: Array) -> bool:
	if not _uid_valido(uid) or drops.is_empty() or drops.size() > 100:
		return false
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return false
	var inventario: Array = perfil.get("inventario", [])
	for drop in drops:
		if not (drop is Dictionary):
			return false
		var item_id := str(drop.get("itemId", "")).strip_edges()
		var quantidade := int(drop.get("quantidade", 0))
		var raridade := str(drop.get("raridade", ""))
		if item_id.is_empty() or item_id.length() > 128 or quantidade < 1 or quantidade > 999:
			return false
		if not SistemaDrops.RARIDADES.has(raridade):
			return false
		if str(drop.get("categoria", "material")) == "moeda":
			var denominacao := str(drop.get("denominacaoMoeda", ""))
			if not SistemaMoedas.DENOMINACOES.has(denominacao):
				return false
			var saldo_moedas := SistemaMoedas.normalizar(perfil.get("moedas", {}))
			var novo_total := int(saldo_moedas.get(denominacao, 0)) + quantidade
			if novo_total > SistemaMoedas.LIMITE_SALDO:
				return false
			saldo_moedas[denominacao] = novo_total
			perfil["moedas"] = saldo_moedas
			continue
		var encontrado := false
		for existente in inventario:
			if str(existente.get("itemId", "")) == item_id and str(existente.get("raridade", "")) == raridade and str(existente.get("origemCriaturaId", "")) == str(drop.get("origemCriaturaId", "")) and str(existente.get("familiaMaterialId", "")) == str(drop.get("familiaMaterialId", "")) and str(existente.get("parteCorporal", "")) == str(drop.get("parteCorporal", "")):
				existente["quantidade"] = int(existente.get("quantidade", 0)) + quantidade
				for campo_origem in ["origemCriaturaNome", "origemEcossistemaId", "origemBioma", "origemHabitat", "chanceDropPercentual"]:
					if drop.has(campo_origem) and not existente.has(campo_origem):
						existente[campo_origem] = drop[campo_origem]
				encontrado = true
				break
		if not encontrado:
			var novo_item := {
				"itemId": item_id, "familiaMaterialId": str(drop.get("familiaMaterialId", "")),
				"nome": str(drop.get("nome", item_id)), "categoria": str(drop.get("categoria", "material")),
				"raridade": raridade, "quantidade": quantidade,
				"origemCriaturaId": str(drop.get("origemCriaturaId", "")),
				"parteCorporal": str(drop.get("parteCorporal", "")),
				"modeloCompanheiro": drop.get("modeloCompanheiro", {})
			}
			for campo_origem in ["origemCriaturaNome", "origemEcossistemaId", "origemBioma", "origemHabitat", "chanceDropPercentual"]:
				if drop.has(campo_origem):
					novo_item[campo_origem] = drop[campo_origem]
			inventario.append(novo_item)
	perfil["inventario"] = inventario
	return salvar(uid, perfil)


## Concessão idempotente: a mesma vitória de mímico nunca duplica a arma no inventário.
func conceder_arma_mimico(uid: String, id_encontro: String, drop: Dictionary) -> bool:
	if not _uid_valido(uid) or id_encontro.strip_edges().is_empty():
		return false
	var item_id := str(drop.get("itemId", "")).strip_edges()
	var raridade := str(drop.get("raridade", "")).to_lower()
	if item_id.is_empty() or not SistemaDrops.RARIDADES.has(raridade):
		return false
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return false
	var processadas: Array = perfil.get("recompensasMimicosProcessadas", [])
	if processadas.has(id_encontro):
		return true
	var inventario: Array = perfil.get("inventario", [])
	var encontrado := false
	for item in inventario:
		if str(item.get("itemId", "")) == item_id and str(item.get("raridade", "")) == raridade:
			item["quantidade"] = int(item.get("quantidade", 0)) + 1
			encontrado = true
			break
	if not encontrado:
		inventario.append({
			"itemId":item_id,
			"nome":str(drop.get("nome", item_id)),
			"categoria":"arma",
			"raridade":raridade,
			"quantidade":1,
			"origemCriaturaId":str(drop.get("origemCriaturaId", "mimico"))
		})
	processadas.append(id_encontro)
	while processadas.size() > 5000:
		processadas.pop_front()
	perfil["inventario"] = inventario
	perfil["recompensasMimicosProcessadas"] = processadas
	return salvar(uid, perfil)

## Fabricação atômica: valida custos, consome materiais e concede o item no mesmo salvamento.
func fabricar_item(uid: String, receita_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	var validacao := SistemaOficina.validar_inventario(inventario, receita_id)
	if not bool(validacao.get("ok", false)):
		return validacao
	var receita: Dictionary = validacao["receita"]
	for material in receita.get("materiais", []):
		if not SistemaOficina.consumir_material(inventario, str(material["familiaMaterialId"]), int(material["quantidade"]), true, str(material.get("raridadeMinima", "comum"))):
			return {"ok":false,"erro":"Não foi possível reservar todos os materiais."}
	var resultado: Dictionary = receita.get("resultado", {}).duplicate(true)
	_adicionar_item_transferido(inventario, resultado, int(resultado.get("quantidade", 1)))
	perfil["inventario"] = inventario
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"A fabricação não foi salva; os materiais não foram confirmados como consumidos."}
	return {"ok":true,"perfil":perfil.duplicate(true),"item":resultado,"nomeReceita":str(receita.get("nome", receita_id))}

## Consome uma poção fora de combate e persiste restauração no perfil.

## Consome uma poção em combate sem alterar os recursos da batalha.
## Vida e mana são controladas pelo estado de combate e salvas ao terminar a luta.
func consumir_consumivel_combate(uid: String, item_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	for i in range(inventario.size()):
		var item: Dictionary = inventario[i]
		if str(item.get("itemId", "")) != item_id or str(item.get("categoria", "")) != "consumivel" or int(item.get("quantidade", 0)) <= 0:
			continue
		var efeito := str(item.get("efeito", ""))
		if efeito not in ["cura", "mana"]:
			return {"ok":false,"erro":"Efeito de poção desconhecido."}
		var percentual := clampi(int(item.get("valor", 0)), 1, 100)
		if percentual <= 0:
			return {"ok":false,"erro":"Poção sem efeito válido."}
		var nome := str(item.get("nome", "Poção"))
		var restante := int(item.get("quantidade", 0)) - 1
		if restante <= 0:
			inventario.remove_at(i)
		else:
			inventario[i]["quantidade"] = restante
		perfil["inventario"] = inventario
		if not salvar(uid, perfil):
			return {"ok":false,"erro":"Não foi possível salvar o consumo da poção."}
		return {"ok":true,"efeito":efeito,"valor":percentual,"nome":nome,"perfil":perfil.duplicate(true)}
	return {"ok":false,"erro":"Essa poção não está na mochila."}

## Tratamento completo da clínica. O preço e a cura são definidos pelo servidor.
func tratar_na_clinica(uid: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var atributos_base := {
		"forca":int(perfil.get("forca",5)),"inteligencia":int(perfil.get("inteligencia",5)),
		"agilidade":int(perfil.get("agilidade",5)),"vitalidade":int(perfil.get("vitalidade",5)),
		"espirito":int(perfil.get("espirito",5)),"vidaMaxima":int(perfil.get("vidaMaxima",100)),
		"manaMaxima":int(perfil.get("manaMaxima",50))
	}
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos(atributos_base, perfil.get("equipamentos", {}), str(perfil.get("classeId", "")))
	var vida_maxima := maxi(1, int(efetivos.get("vidaMaxima", 100)))
	var mana_maxima := maxi(0, int(efetivos.get("manaMaxima", 50)))
	var vida_atual := clampi(int(perfil.get("vida", vida_maxima)), 0, vida_maxima)
	var mana_atual := clampi(int(perfil.get("mana", mana_maxima)), 0, mana_maxima)
	if vida_atual >= vida_maxima and mana_atual >= mana_maxima:
		return {"ok":false,"erro":"Sua vida e mana já estão completas."}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	var preco := 25
	if SistemaMoedas.valor_total_em_bronze(saldo) < preco:
		return {"ok":false,"erro":"Você precisa de 25 Bronzhar para o tratamento completo."}
	var saldo_atualizado := _deduzir_valor_moedas(saldo, preco)
	if saldo_atualizado.is_empty():
		return {"ok":false,"erro":"Não foi possível calcular o pagamento do tratamento."}
	perfil["moedas"] = saldo_atualizado
	perfil["vida"] = vida_maxima
	perfil["mana"] = mana_maxima
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"O tratamento não foi confirmado; nenhum pagamento foi concluído."}
	return {"ok":true,"perfil":perfil.duplicate(true),"precoBronze":preco}

func usar_consumivel(uid: String, item_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	var indice := -1
	var modelo: Dictionary = {}
	for i in range(inventario.size()):
		var item: Dictionary = inventario[i]
		if str(item.get("itemId", "")) == item_id and str(item.get("categoria", "")) == "consumivel" and int(item.get("quantidade", 0)) > 0:
			indice = i
			modelo = item.duplicate(true)
			break
	if indice < 0:
		return {"ok":false,"erro":"Essa poção não está na mochila."}
	var efeito := str(modelo.get("efeito", ""))
	var percentual := clampi(int(modelo.get("valor", 0)), 1, 100)
	var atributos_base := {
		"forca":int(perfil.get("forca",5)),"inteligencia":int(perfil.get("inteligencia",5)),
		"agilidade":int(perfil.get("agilidade",5)),"vitalidade":int(perfil.get("vitalidade",5)),
		"espirito":int(perfil.get("espirito",5)),"vidaMaxima":int(perfil.get("vidaMaxima",100)),
		"manaMaxima":int(perfil.get("manaMaxima",50))
	}
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos(atributos_base, perfil.get("equipamentos", {}), str(perfil.get("classeId", "")))
	var restaurado := 0
	if efeito == "cura":
		var maximo := int(efetivos.get("vidaMaxima", 100))
		restaurado = mini(maximo - int(perfil.get("vida", maximo)), maxi(0, int(round(float(maximo) * float(percentual) / 100.0))))
		if restaurado <= 0:
			return {"ok":false,"erro":"Sua vida já está completa."}
		perfil["vida"] = int(perfil.get("vida", maximo)) + restaurado
	elif efeito == "mana":
		var maximo := int(efetivos.get("manaMaxima", 50))
		restaurado = mini(maximo - int(perfil.get("mana", maximo)), maxi(0, int(round(float(maximo) * float(percentual) / 100.0))))
		if restaurado <= 0:
			return {"ok":false,"erro":"Sua mana já está completa."}
		perfil["mana"] = int(perfil.get("mana", maximo)) + restaurado
	else:
		return {"ok":false,"erro":"Efeito de consumível desconhecido."}
	var restante := int(inventario[indice].get("quantidade", 0)) - 1
	if restante <= 0:
		inventario.remove_at(indice)
	else:
		inventario[indice]["quantidade"] = restante
	perfil["inventario"] = inventario
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar o uso da poção."}
	return {"ok":true,"perfil":perfil.duplicate(true),"restaurado":restaurado,"efeito":efeito}

## Operações chamadas pela lógica autoritativa do servidor; nunca expostas como RPC de cliente.
func equipar_item(uid: String, item_id: String, instancia_solicitada: String = "") -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	_normalizar_instancias_equipadas(uid, perfil)
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	var resultado := SistemaEquipamentos.equipar(equipamentos, item_id, str(perfil.get("classeId", "")))
	if not bool(resultado.get("ok", false)):
		return resultado
	var slot := str(resultado.get("slot", ""))
	var instancias: Dictionary = perfil.get("instanciasEquipamento", {}).duplicate(true)
	var usadas: Dictionary = {}
	for slot_existente in instancias:
		if str(slot_existente) != slot:
			usadas[str(instancias[slot_existente])] = true
	var instancia_escolhida := ""
	var inventario: Array = perfil.get("inventario", [])
	for item in inventario:
		var candidato := str(item.get("instanciaId", ""))
		if str(item.get("itemId", "")) == item_id and not usadas.has(candidato) and (instancia_solicitada.is_empty() or candidato == instancia_solicitada):
			instancia_escolhida = candidato
			break
	if instancia_escolhida.is_empty():
		return {"ok":false,"erro":"Não há uma cópia física livre desse equipamento no inventário."}
	# Apenas peças com desgaste físico mantêm vínculo em instanciasEquipamento.
	# Acessórios (colar, cinto etc.) continuam equipados normalmente, mas não
	# podem entrar no mapa de durabilidade por instância, que aceita só slots duráveis.
	if Durabilidade.SLOTS_DURAVEIS.has(slot):
		instancias[slot] = instancia_escolhida
	else:
		instancias.erase(slot)
	if slot == "mao_principal" and int(SistemaEquipamentos.obter(item_id).get("maos", 1)) == 2:
		instancias.erase("mao_secundaria")
	perfil["equipamentos"] = resultado["equipamentos"]
	perfil["instanciasEquipamento"] = instancias
	_normalizar_instancias_equipadas(uid, perfil)
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar o equipamento."}
	return {"ok":true,"equipamentos":resultado["equipamentos"],"instanciasEquipamento":instancias}

## Grava desgaste recebido do estado de combate validado pelo servidor.
## O cliente nunca pode aumentar durabilidade por esta operação.
func registrar_durabilidade_combate(uid: String, durabilidades_recebidas: Dictionary) -> Dictionary:
	if not _uid_valido(uid) or durabilidades_recebidas.size() > Durabilidade.SLOTS_DURAVEIS.size():
		return {"ok":false,"erro":"Registro de desgaste inválido."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	_normalizar_instancias_equipadas(uid, perfil)
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	var instancias: Dictionary = perfil.get("instanciasEquipamento", {})
	var historico: Dictionary = perfil.get("durabilidadeInstancias", {}).duplicate(true)
	var atuais := Durabilidade.normalizar(perfil.get("durabilidadeEquipamentos", {}), equipamentos, instancias)
	for slot in durabilidades_recebidas:
		if not Durabilidade.SLOTS_DURAVEIS.has(str(slot)) or not equipamentos.has(slot):
			return {"ok":false,"erro":"O combate tentou alterar um espaço inválido."}
		var recebido: Variant = durabilidades_recebidas[slot]
		if not (recebido is Dictionary):
			return {"ok":false,"erro":"Registro de durabilidade malformado."}
		var item_id := str(equipamentos.get(slot, ""))
		var instancia_id := str(instancias.get(slot, ""))
		var anterior: Dictionary = atuais.get(slot, {})
		var valor_novo := int(recebido.get("atual", -1))
		if item_id.is_empty() or instancia_id.is_empty() or str(recebido.get("itemId", "")) != item_id or str(recebido.get("instanciaId", "")) != instancia_id or valor_novo < 0 or valor_novo > int(anterior.get("atual", 100)):
			return {"ok":false,"erro":"Desgaste não corresponde à cópia equipada ou tentou reparar sem ferreiro."}
		atuais[slot]["atual"] = valor_novo
		atuais[slot]["instanciaId"] = instancia_id
		historico[instancia_id] = atuais[slot].duplicate(true)
	perfil["durabilidadeInstancias"] = historico
	perfil["durabilidadeEquipamentos"] = atuais
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível persistir o desgaste do combate."}
	return {"ok":true,"durabilidadeEquipamentos":atuais.duplicate(true),"perfil":perfil.duplicate(true)}

## O ferreiro repara um item equipado cobrando moedas oficiais em Bronzhar.
func reparar_equipamento(uid: String, slot: String) -> Dictionary:
	if not _uid_valido(uid) or not Durabilidade.SLOTS_DURAVEIS.has(slot):
		return {"ok":false,"erro":"Espaço de reparo inválido."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	_normalizar_instancias_equipadas(uid, perfil)
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	var item_id := str(equipamentos.get(slot, ""))
	var item := SistemaEquipamentos.obter(item_id)
	var instancia_id := str(perfil.get("instanciasEquipamento", {}).get(slot, ""))
	if item_id.is_empty() or item.is_empty() or instancia_id.is_empty():
		return {"ok":false,"erro":"Não há uma cópia identificada nesse espaço."}
	var durabilidades := Durabilidade.normalizar(perfil.get("durabilidadeEquipamentos", {}), equipamentos, perfil.get("instanciasEquipamento", {}))
	var historico: Dictionary = perfil.get("durabilidadeInstancias", {}).duplicate(true)
	var estado: Dictionary = historico.get(instancia_id, Durabilidade.obter_estado(durabilidades, slot, item_id, instancia_id)).duplicate(true)
	var custo := Durabilidade.calcular_custo_reparo(item, int(estado.get("atual", 100)))
	if custo <= 0:
		return {"ok":true,"reparado":false,"custoBronze":0,"durabilidadeEquipamentos":durabilidades}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	if SistemaMoedas.valor_total_em_bronze(saldo) < custo:
		return {"ok":false,"erro":"Moedas insuficientes para reparar este equipamento.","custoBronze":custo}
	var novo_saldo := _deduzir_valor_moedas(saldo, custo)
	if novo_saldo.is_empty():
		return {"ok":false,"erro":"Não foi possível calcular o pagamento do reparo."}
	var reparo := Durabilidade.reparar_item(durabilidades, slot, item_id)
	reparo["estado"]["instanciaId"] = instancia_id
	historico[instancia_id] = reparo["estado"].duplicate(true)
	perfil["moedas"] = novo_saldo
	perfil["durabilidadeInstancias"] = historico
	perfil["durabilidadeEquipamentos"] = reparo["registros"]
	perfil["durabilidadeEquipamentos"][slot] = reparo["estado"].duplicate(true)
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"O reparo não foi confirmado; nenhuma moeda deve ser considerada gasta."}
	return {"ok":true,"reparado":true,"itemId":item_id,"custoBronze":custo,"moedas":novo_saldo,"durabilidadeEquipamentos":reparo["registros"],"perfil":perfil.duplicate(true)}

## Repara todos os itens equipados em uma única transação de moedas + perfil.
func reparar_todos_equipamentos(uid: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	_normalizar_instancias_equipadas(uid, perfil)
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	var instancias: Dictionary = perfil.get("instanciasEquipamento", {})
	var historico: Dictionary = perfil.get("durabilidadeInstancias", {}).duplicate(true)
	var durabilidades := Durabilidade.normalizar(perfil.get("durabilidadeEquipamentos", {}), equipamentos, instancias)
	var total := 0
	var reparados: Array[String] = []
	var atualizado := durabilidades.duplicate(true)
	for slot in Durabilidade.SLOTS_DURAVEIS:
		var item_id := str(equipamentos.get(slot, ""))
		if item_id.is_empty():
			continue
		var item := SistemaEquipamentos.obter(item_id)
		var instancia_id := str(instancias.get(slot, ""))
		var estado: Dictionary = historico.get(instancia_id, Durabilidade.obter_estado(atualizado, slot, item_id, instancia_id)).duplicate(true)
		var custo := Durabilidade.calcular_custo_reparo(item, int(estado.get("atual", 100)))
		if custo > 0:
			total += custo
			var reparo := Durabilidade.reparar_item(atualizado, slot, item_id)
			reparo["estado"]["instanciaId"] = instancia_id
			historico[instancia_id] = reparo["estado"].duplicate(true)
			atualizado = reparo["registros"]
			atualizado[slot] = reparo["estado"].duplicate(true)
			reparados.append(slot)
	if total <= 0:
		return {"ok":true,"reparados":[],"custoBronze":0,"durabilidadeEquipamentos":atualizado}
	var saldo := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	if SistemaMoedas.valor_total_em_bronze(saldo) < total:
		return {"ok":false,"erro":"Moedas insuficientes para reparar todo o equipamento.","custoBronze":total}
	var novo_saldo := _deduzir_valor_moedas(saldo, total)
	if novo_saldo.is_empty():
		return {"ok":false,"erro":"Não foi possível calcular o pagamento do reparo completo."}
	perfil["moedas"] = novo_saldo
	perfil["durabilidadeEquipamentos"] = atualizado
	perfil["durabilidadeInstancias"] = historico
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"O reparo completo não foi confirmado."}
	return {"ok":true,"reparados":reparados,"custoBronze":total,"moedas":novo_saldo,"durabilidadeEquipamentos":atualizado,"perfil":perfil.duplicate(true)}

func desequipar_slot(uid: String, slot: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Conta inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var resultado := SistemaEquipamentos.desequipar(perfil.get("equipamentos", {}), slot)
	if not bool(resultado.get("ok", false)):
		return resultado
	perfil["equipamentos"] = resultado["equipamentos"]
	var instancias: Dictionary = perfil.get("instanciasEquipamento", {}).duplicate(true)
	instancias.erase(slot)
	perfil["instanciasEquipamento"] = instancias
	_normalizar_instancias_equipadas(uid, perfil)
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a alteração."}
	return {"ok":true,"equipamentos":resultado["equipamentos"]}


## Persiste recursos ao encerrar um combate.
## Derrota aplica recuperação total; XP e ouro ficam fora desta operação.
func registrar_recursos_combate(uid: String, vida: int, mana: int, derrotado: bool = false) -> bool:
	if not _uid_valido(uid):
		return false
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return false
	var base := {
		"forca": int(perfil.get("forca", 5)),
		"inteligencia": int(perfil.get("inteligencia", 5)),
		"agilidade": int(perfil.get("agilidade", 5)),
		"vitalidade": int(perfil.get("vitalidade", 5)),
		"espirito": int(perfil.get("espirito", 5)),
		"vidaMaxima": int(perfil.get("vidaMaxima", 100)),
		"manaMaxima": int(perfil.get("manaMaxima", 50))
	}
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos(base, perfil.get("equipamentos", {}))
	var vida_maxima := int(efetivos.get("vidaMaxima", base["vidaMaxima"]))
	var mana_maxima := int(efetivos.get("manaMaxima", base["manaMaxima"]))
	perfil["vida"] = vida_maxima if derrotado else clampi(vida, 0, vida_maxima)
	perfil["mana"] = mana_maxima if derrotado else clampi(mana, 0, mana_maxima)
	return salvar(uid, perfil)



## Aplica as penalidades de uma derrota cooperativa uma única vez por encontro.
## A experiência armazenada é acumulada; após a derrota, o personagem mantém metade.
## A perda monetária usa o valor oficial em Bronzhar e devolve troco em moedas menores.
func processar_derrota_cooperativa(uid: String, encontro_id: String) -> Dictionary:
	var id := encontro_id.strip_edges()
	if not _uid_valido(uid) or id.is_empty() or id.length() > 160:
		return {"ok":false,"erro":"Identificação da derrota inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var recibos_recebidos = perfil.get("derrotasCooperativasProcessadas", [])
	if not (recibos_recebidos is Array) or recibos_recebidos.size() > 5000:
		return {"ok":false,"erro":"Histórico de derrotas inválido."}
	var recibos: Array = recibos_recebidos.duplicate()
	if recibos.has(id):
		return {"ok":true,"duplicada":true,"perfil":perfil.duplicate(true)}
	if recibos.size() >= 5000:
		return {"ok":false,"erro":"Limite do histórico de derrotas cooperativas atingido."}
	var experiencia_anterior := maxi(0, int(perfil.get("experiencia", 0)))
	var experiencia_restante := int(floor(float(experiencia_anterior) * 0.5))
	var saldo_anterior := SistemaMoedas.normalizar(perfil.get("moedas", {}))
	var valor_total := SistemaMoedas.valor_total_em_bronze(saldo_anterior)
	var perda_moedas := int(floor(float(valor_total) * 0.2))
	var saldo_resultante := _deduzir_valor_moedas(saldo_anterior, perda_moedas)
	if saldo_resultante.is_empty():
		return {"ok":false,"erro":"Não foi possível calcular a perda monetária sem exceder os limites de saldo."}
	perfil["experiencia"] = experiencia_restante
	perfil["moedas"] = saldo_resultante
	# A derrota retorna o personagem ao último ponto seguro persistido.
	perfil["pontoMundoId"] = str(perfil.get("pontoRenascimentoId", "clareira_inicial"))
	perfil["x"] = float(perfil.get("xRenascimento", 1190.0))
	perfil["y"] = float(perfil.get("yRenascimento", 1520.0))
	recibos.append(id)
	perfil["derrotasCooperativasProcessadas"] = recibos
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível persistir as penalidades da derrota."}
	return {
		"ok":true,
		"duplicada":false,
		"experienciaPerdida":experiencia_anterior - experiencia_restante,
		"experienciaRestante":experiencia_restante,
		"valorMoedasPerdidoEmBronze":perda_moedas,
		"moedas":saldo_resultante.duplicate(true),
		"perfil":perfil.duplicate(true)
	}


## Liquida o prêmio PvP uma única vez, transferindo 20% da carteira comum do derrotado.
## As duas alterações e os recibos são gravados no mesmo snapshot do banco.
func transferir_recompensa_pvp(uid_vencedor: String, uid_derrotado: String, duelo_id: String, vida_vencedor: int = -1, mana_vencedor: int = -1) -> Dictionary:
	var id := duelo_id.strip_edges()
	if not _uid_valido(uid_vencedor) or not _uid_valido(uid_derrotado) or uid_vencedor == uid_derrotado or id.is_empty() or id.length() > 160:
		return {"ok":false,"erro":"Dados inválidos para liquidar o PvP."}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		return {"ok":false,"erro":"Banco de personagens indisponível."}
	var registros: Dictionary = banco.get("personagens", {})
	var vencedor: Dictionary = registros.get(uid_vencedor, {}).duplicate(true)
	var derrotado: Dictionary = registros.get(uid_derrotado, {}).duplicate(true)
	if vencedor.is_empty() or derrotado.is_empty() or not bool(vencedor.get("personagemCriado", false)) or not bool(derrotado.get("personagemCriado", false)):
		return {"ok":false,"erro":"Um dos personagens não foi encontrado."}
	var recibos_vencedor = vencedor.get("duelosPvPProcessados", [])
	var recibos_derrotado = derrotado.get("duelosPvPProcessados", [])
	if not (recibos_vencedor is Array) or not (recibos_derrotado is Array) or recibos_vencedor.size() > 5000 or recibos_derrotado.size() > 5000:
		return {"ok":false,"erro":"Histórico de duelos inválido."}
	if recibos_vencedor.has(id) and recibos_derrotado.has(id):
		return {"ok":true,"duplicada":true,"valorTransferidoEmBronze":0,"perfilVencedor":vencedor,"perfilDerrotado":derrotado}
	if recibos_vencedor.has(id) or recibos_derrotado.has(id):
		return {"ok":false,"erro":"Recibo de duelo inconsistente; liquidação bloqueada."}
	if recibos_vencedor.size() >= 5000 or recibos_derrotado.size() >= 5000:
		return {"ok":false,"erro":"Limite do histórico de duelos atingido."}
	# Recursos finais do duelo são aplicados aos mesmos snapshots da carteira.
	# Assim, recursos, moedas e recibos são confirmados em uma única gravação.
	if vida_vencedor >= 0 or mana_vencedor >= 0:
		var base_vencedor := {"forca":int(vencedor.get("forca",5)),"inteligencia":int(vencedor.get("inteligencia",5)),"agilidade":int(vencedor.get("agilidade",5)),"vitalidade":int(vencedor.get("vitalidade",5)),"espirito":int(vencedor.get("espirito",5)),"vidaMaxima":int(vencedor.get("vidaMaxima",100)),"manaMaxima":int(vencedor.get("manaMaxima",50))}
		var efetivos_vencedor := SistemaEquipamentos.calcular_atributos_efetivos(base_vencedor, vencedor.get("equipamentos", {}))
		var base_derrotado := {"forca":int(derrotado.get("forca",5)),"inteligencia":int(derrotado.get("inteligencia",5)),"agilidade":int(derrotado.get("agilidade",5)),"vitalidade":int(derrotado.get("vitalidade",5)),"espirito":int(derrotado.get("espirito",5)),"vidaMaxima":int(derrotado.get("vidaMaxima",100)),"manaMaxima":int(derrotado.get("manaMaxima",50))}
		var efetivos_derrotado := SistemaEquipamentos.calcular_atributos_efetivos(base_derrotado, derrotado.get("equipamentos", {}))
		vencedor["vida"] = int(efetivos_vencedor.get("vidaMaxima", base_vencedor["vidaMaxima"]))
		vencedor["mana"] = int(efetivos_vencedor.get("manaMaxima", base_vencedor["manaMaxima"]))
		derrotado["vida"] = int(efetivos_derrotado.get("vidaMaxima", base_derrotado["vidaMaxima"]))
		derrotado["mana"] = int(efetivos_derrotado.get("manaMaxima", base_derrotado["manaMaxima"]))
		if vida_vencedor >= 0:
			vencedor["vida"] = clampi(vida_vencedor, 0, int(efetivos_vencedor.get("vidaMaxima", base_vencedor["vidaMaxima"])))
		if mana_vencedor >= 0:
			vencedor["mana"] = clampi(mana_vencedor, 0, int(efetivos_vencedor.get("manaMaxima", base_vencedor["manaMaxima"])))
	var saldo_vencedor := SistemaMoedas.normalizar(vencedor.get("moedas", {}))
	var saldo_derrotado := SistemaMoedas.normalizar(derrotado.get("moedas", {}))
	var valor_total := SistemaMoedas.valor_total_em_bronze(saldo_derrotado)
	var premio := int(floor(float(valor_total) * 0.2))
	var saldo_derrotado_novo := _deduzir_valor_moedas(saldo_derrotado, premio)
	var saldo_vencedor_novo := _adicionar_valor_moedas(saldo_vencedor, premio)
	if saldo_derrotado_novo.is_empty() or saldo_vencedor_novo.is_empty():
		return {"ok":false,"erro":"A carteira não comporta a transferência; nenhum saldo foi alterado."}
	vencedor["moedas"] = saldo_vencedor_novo
	derrotado["moedas"] = saldo_derrotado_novo
	recibos_vencedor.append(id)
	recibos_derrotado.append(id)
	vencedor["duelosPvPProcessados"] = recibos_vencedor
	derrotado["duelosPvPProcessados"] = recibos_derrotado
	vencedor["revisaoServidor"] = int(vencedor.get("revisaoServidor", 0)) + 1
	derrotado["revisaoServidor"] = int(derrotado.get("revisaoServidor", 0)) + 1
	if not _snapshot_valido(vencedor) or not _snapshot_valido(derrotado):
		return {"ok":false,"erro":"A transferência produziria uma carteira inválida."}
	registros[uid_vencedor] = vencedor
	registros[uid_derrotado] = derrotado
	banco["personagens"] = registros
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível gravar a transferência PvP."}
	return {"ok":true,"duplicada":false,"valorTransferidoEmBronze":premio,"perfilVencedor":vencedor.duplicate(true),"perfilDerrotado":derrotado.duplicate(true)}

func _adicionar_valor_moedas(saldo_original: Dictionary, valor_adicionar: int) -> Dictionary:
	var saldo := SistemaMoedas.normalizar(saldo_original)
	var restante := maxi(0, valor_adicionar)
	for indice in range(SistemaMoedas.DENOMINACOES_CONVERSIVEIS.size() - 1, -1, -1):
		if restante <= 0:
			break
		var denominacao: String = SistemaMoedas.DENOMINACOES_CONVERSIVEIS[indice]
		var valor_unidade := int(SistemaMoedas.VALOR_EM_BRONZE[denominacao])
		var espaco := SistemaMoedas.LIMITE_SALDO - int(saldo.get(denominacao, 0))
		var unidades := mini(espaco, int(restante / valor_unidade))
		if unidades > 0:
			saldo[denominacao] = int(saldo[denominacao]) + unidades
			restante -= unidades * valor_unidade
	if restante != 0:
		return {}
	return saldo

## Deduz valor da moeda de maior denominação primeiro; quando necessário,
## quebra uma moeda em 100 unidades da denominação imediatamente inferior.
func _deduzir_valor_moedas(saldo_original: Dictionary, valor_perda: int) -> Dictionary:
	var saldo := SistemaMoedas.normalizar(saldo_original)
	var restante := clampi(valor_perda, 0, SistemaMoedas.valor_total_em_bronze(saldo))
	for indice in range(SistemaMoedas.DENOMINACOES_CONVERSIVEIS.size() - 1, -1, -1):
		if restante <= 0:
			break
		var denominacao: String = SistemaMoedas.DENOMINACOES_CONVERSIVEIS[indice]
		var valor_unidade := int(SistemaMoedas.VALOR_EM_BRONZE[denominacao])
		var quantidade := int(saldo.get(denominacao, 0))
		if quantidade <= 0:
			continue
		var valor_disponivel := quantidade * valor_unidade
		if restante >= valor_disponivel:
			saldo[denominacao] = 0
			restante -= valor_disponivel
			continue
		var unidades_inteiras := int(restante / valor_unidade)
		saldo[denominacao] = quantidade - unidades_inteiras
		restante -= unidades_inteiras * valor_unidade
		if restante > 0:
			if indice <= 0:
				return {}
			saldo[denominacao] = int(saldo[denominacao]) - 1
			var inferior: String = SistemaMoedas.DENOMINACOES_CONVERSIVEIS[indice - 1]
			var saldo_inferior := int(saldo.get(inferior, 0)) + 100
			if saldo_inferior > SistemaMoedas.LIMITE_SALDO:
				return {}
			saldo[inferior] = saldo_inferior
	if restante != 0:
		return {}
	return saldo

## Acrescenta XP calculado pelo servidor sem aceitar valores enviados pelo cliente.
func conceder_experiencia(uid: String, quantidade: int) -> Dictionary:
	if not _uid_valido(uid) or quantidade <= 0 or quantidade > 100000000:
		return {"ok":false,"erro":"Quantidade de experiência inválida."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	perfil["experiencia"] = int(perfil.get("experiencia", 0)) + quantidade
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível salvar a experiência."}
	return {"ok":true,"experienciaConcedida":quantidade,"experienciaTotal":int(perfil.get("experiencia", 0)),"perfil":perfil.duplicate(true)}

## Aplica XP, drops e recursos finais do combate em uma única gravação do perfil.
## O identificador persistido torna a operação idempotente contra repetição/reconexão.
func conceder_recompensa_encontro(uid: String, encontro_id: String, experiencia: int, drops: Array, vida_final: int, mana_final: int) -> Dictionary:
	var id := encontro_id.strip_edges()
	if not _uid_valido(uid) or id.is_empty() or id.length() > 160 or experiencia < 0 or experiencia > 100000000 or drops.size() > 100:
		return {"ok":false,"erro":"Dados da recompensa do encontro inválidos."}
	var perfil := carregar_ou_criar(uid)
	if perfil.is_empty() or not bool(perfil.get("personagemCriado", false)):
		return {"ok":false,"erro":"Personagem não encontrado."}
	var recibos: Array = perfil.get("encontrosRecompensados", []).duplicate()
	if recibos.has(id):
		return {"ok":true,"duplicada":true,"perfil":perfil.duplicate(true)}
	if recibos.size() >= 5000:
		return {"ok":false,"erro":"Limite do histórico de recompensas de encontros atingido."}
	var inventario: Array = perfil.get("inventario", []).duplicate(true)
	var moedas: Dictionary = SistemaMoedas.normalizar(perfil.get("moedas", {}))
	for drop in drops:
		if not (drop is Dictionary):
			return {"ok":false,"erro":"Drop inválido no recibo do encontro."}
		var item_id := str(drop.get("itemId", "")).strip_edges()
		var quantidade := int(drop.get("quantidade", 0))
		var raridade := str(drop.get("raridade", "comum")).to_lower()
		if item_id.is_empty() or item_id.length() > 128 or quantidade < 1 or quantidade > 999 or not SistemaDrops.RARIDADES.has(raridade):
			return {"ok":false,"erro":"Item ou quantidade de drop inválidos."}
		if str(drop.get("categoria", "material")) == "moeda":
			var denominacao := str(drop.get("denominacaoMoeda", ""))
			if not SistemaMoedas.DENOMINACOES.has(denominacao):
				return {"ok":false,"erro":"Denominação de moeda inválida."}
			var novo_total := int(moedas.get(denominacao, 0)) + quantidade
			if novo_total > SistemaMoedas.LIMITE_SALDO:
				return {"ok":false,"erro":"O limite de saldo seria ultrapassado."}
			moedas[denominacao] = novo_total
			continue
		if str(drop.get("categoria", "")) == "equipamento_gerado":
			var equipamento_gerado: Dictionary = drop.get("equipamentoGerado", {}) if drop.get("equipamentoGerado", {}) is Dictionary else {}
			if equipamento_gerado.is_empty() or str(equipamento_gerado.get("id", "")) != item_id:
				return {"ok":false,"erro":"Equipamento gerado sem projeto visual e atributos íntegros."}
			inventario.append({
				"itemId":item_id,"nome":str(drop.get("nome", equipamento_gerado.get("nome", item_id))),
				"categoria":"equipamento_gerado","raridade":raridade,"quantidade":1,
				"origemCriaturaId":str(drop.get("origemCriaturaId", "")),
				"familiaVisualOrigem":str(equipamento_gerado.get("familiaVisualOrigem", "")),
				"silhuetaVisual":str(equipamento_gerado.get("silhuetaVisual", "")),
				"detalhesVisuais":equipamento_gerado.get("detalhesVisuais", []).duplicate(true),
				"equipamentoGerado":equipamento_gerado.duplicate(true)
			})
			continue
		var encontrado := false
		for item_existente in inventario:
			var mesma_origem := str(item_existente.get("origemCriaturaId", "")) == str(drop.get("origemCriaturaId", ""))
			var mesma_familia := str(item_existente.get("familiaMaterialId", "")) == str(drop.get("familiaMaterialId", ""))
			var mesma_parte := str(item_existente.get("parteCorporal", "")) == str(drop.get("parteCorporal", ""))
			if str(item_existente.get("itemId", "")) == item_id and str(item_existente.get("raridade", "")) == raridade and mesma_origem and mesma_familia and mesma_parte:
				item_existente["quantidade"] = int(item_existente.get("quantidade", 0)) + quantidade
				for campo_origem in ["origemCriaturaNome", "origemEcossistemaId", "origemBioma", "origemHabitat", "chanceDropPercentual"]:
					if drop.has(campo_origem) and not item_existente.has(campo_origem):
						item_existente[campo_origem] = drop[campo_origem]
				encontrado = true
				break
		if not encontrado:
			var novo_item := {
				"itemId":item_id, "familiaMaterialId":str(drop.get("familiaMaterialId", "")),
				"nome":str(drop.get("nome", item_id)), "categoria":str(drop.get("categoria", "material")),
				"raridade":raridade, "quantidade":quantidade,
				"origemCriaturaId":str(drop.get("origemCriaturaId", "")),
				"parteCorporal":str(drop.get("parteCorporal", "")),
				"modeloCompanheiro":drop.get("modeloCompanheiro", {})
			}
			for campo_origem in ["origemCriaturaNome", "origemEcossistemaId", "origemBioma", "origemHabitat", "chanceDropPercentual"]:
				if drop.has(campo_origem):
					novo_item[campo_origem] = drop[campo_origem]
			inventario.append(novo_item)
	perfil["experiencia"] = int(perfil.get("experiencia", 0)) + experiencia
	perfil["inventario"] = inventario
	perfil["moedas"] = moedas
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos({"forca":int(perfil.get("forca",5)),"inteligencia":int(perfil.get("inteligencia",5)),"agilidade":int(perfil.get("agilidade",5)),"vitalidade":int(perfil.get("vitalidade",5)),"espirito":int(perfil.get("espirito",5)),"vidaMaxima":int(perfil.get("vidaMaxima",100)),"manaMaxima":int(perfil.get("manaMaxima",50))}, perfil.get("equipamentos", {}))
	perfil["vida"] = clampi(vida_final, 1, int(efetivos.get("vidaMaxima", perfil.get("vidaMaxima", 100))))
	perfil["mana"] = clampi(mana_final, 0, int(efetivos.get("manaMaxima", perfil.get("manaMaxima", 50))))
	recibos.append(id)
	perfil["encontrosRecompensados"] = recibos
	if not salvar(uid, perfil):
		return {"ok":false,"erro":"Não foi possível persistir a recompensa do encontro."}
	return {"ok":true,"duplicada":false,"experienciaConcedida":experiencia,"perfil":perfil.duplicate(true)}


## Troca bilateral: valida os dois inventários e grava ambos os perfis no mesmo arquivo.
## Não aceita moeda, item equipado, quantidade negativa ou metadados vindos do cliente.
func trocar_itens(uid_a: String, uid_b: String, item_a_id: String, quantidade_a: int, item_b_id: String, quantidade_b: int) -> Dictionary:
	if not _uid_valido(uid_a) or not _uid_valido(uid_b) or uid_a == uid_b:
		return {"ok":false,"erro":"Participantes inválidos para a troca."}
	if item_a_id.strip_edges().is_empty() or item_b_id.strip_edges().is_empty() or item_a_id.length() > 128 or item_b_id.length() > 128 or quantidade_a < 1 or quantidade_a > 999 or quantidade_b < 1 or quantidade_b > 999:
		return {"ok":false,"erro":"Itens ou quantidades inválidos."}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(CAMINHO):
		return {"ok":false,"erro":"Banco de personagens indisponível."}
	var registros: Dictionary = banco.get("personagens", {})
	var perfil_a: Dictionary = registros.get(uid_a, {}).duplicate(true)
	var perfil_b: Dictionary = registros.get(uid_b, {}).duplicate(true)
	if perfil_a.is_empty() or perfil_b.is_empty() or not bool(perfil_a.get("personagemCriado", false)) or not bool(perfil_b.get("personagemCriado", false)):
		return {"ok":false,"erro":"Um dos personagens não foi encontrado."}
	var resultado_a := _preparar_transferencia_item(perfil_a, item_a_id, quantidade_a)
	if not bool(resultado_a.get("ok", false)):
		return resultado_a
	var resultado_b := _preparar_transferencia_item(perfil_b, item_b_id, quantidade_b)
	if not bool(resultado_b.get("ok", false)):
		return resultado_b
	var inventario_a: Array = perfil_a.get("inventario", []).duplicate(true)
	var inventario_b: Array = perfil_b.get("inventario", []).duplicate(true)
	_remover_quantidade_item(inventario_a, resultado_a.get("item", {}), quantidade_a)
	_remover_quantidade_item(inventario_b, resultado_b.get("item", {}), quantidade_b)
	_adicionar_item_transferido(inventario_a, resultado_b.get("item", {}), quantidade_b)
	_adicionar_item_transferido(inventario_b, resultado_a.get("item", {}), quantidade_a)
	perfil_a["inventario"] = inventario_a
	perfil_b["inventario"] = inventario_b
	var revisao_a := int(perfil_a.get("revisaoServidor", 0))
	var revisao_b := int(perfil_b.get("revisaoServidor", 0))
	if revisao_a < 1 or revisao_b < 1:
		return {"ok":false,"erro":"Revisão de personagem inválida."}
	perfil_a["revisaoServidor"] = revisao_a + 1
	perfil_b["revisaoServidor"] = revisao_b + 1
	if not _snapshot_valido(perfil_a) or not _snapshot_valido(perfil_b):
		return {"ok":false,"erro":"A troca produziria um inventário inválido."}
	registros[uid_a] = perfil_a
	registros[uid_b] = perfil_b
	banco["personagens"] = registros
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível gravar a troca; nenhum resultado foi confirmado."}
	return {"ok":true,"perfilA":perfil_a.duplicate(true),"perfilB":perfil_b.duplicate(true)}

func _preparar_transferencia_item(perfil: Dictionary, item_id: String, quantidade: int) -> Dictionary:
	var inventario: Array = perfil.get("inventario", [])
	var equipamentos: Dictionary = perfil.get("equipamentos", {})
	if equipamentos.values().has(item_id):
		return {"ok":false,"erro":"Itens equipados precisam ser desequipados antes da troca."}
	for item in inventario:
		if not (item is Dictionary) or str(item.get("itemId", "")) != item_id:
			continue
		var categoria := str(item.get("categoria", "")).to_lower()
		var qtd := int(item.get("quantidade", 0))
		if categoria == "moeda" or qtd < quantidade:
			return {"ok":false,"erro":"Quantidade indisponível para um dos itens."}
		return {"ok":true,"item":item.duplicate(true)}
	return {"ok":false,"erro":"Um dos itens não está no inventário."}

func _remover_quantidade_item(inventario: Array, modelo: Dictionary, quantidade: int) -> void:
	var item_id := str(modelo.get("itemId", ""))
	var raridade := str(modelo.get("raridade", "comum"))
	var categoria := str(modelo.get("categoria", "material"))
	for indice in range(inventario.size() - 1, -1, -1):
		var item: Dictionary = inventario[indice]
		if str(item.get("itemId", "")) != item_id or str(item.get("raridade", "comum")) != raridade or str(item.get("categoria", "material")) != categoria:
			continue
		var restante := int(item.get("quantidade", 0)) - quantidade
		if restante <= 0:
			inventario.remove_at(indice)
		else:
			item["quantidade"] = restante
		return

func _adicionar_item_transferido(inventario: Array, modelo: Dictionary, quantidade: int) -> void:
	var chave_id := str(modelo.get("itemId", ""))
	var raridade := str(modelo.get("raridade", "comum"))
	var categoria := str(modelo.get("categoria", "material"))
	var restante := maxi(0, quantidade)
	# Equipamentos nunca formam pilhas: cada cópia recebe identidade própria.
	if not SistemaEquipamentos.obter(chave_id).is_empty():
		while restante > 0:
			var copia := modelo.duplicate(true)
			copia["quantidade"] = 1
			copia["instanciaId"] = _gerar_id_instancia_equipamento("inventario", chave_id)
			inventario.append(copia)
			restante -= 1
		return
	# Primeiro preenche o espaço livre de todas as pilhas existentes. Não soma
	# diretamente à primeira pilha: cada pilha do inventário tem limite de 999.
	for existente in inventario:
		if str(existente.get("itemId", "")) != chave_id or str(existente.get("raridade", "comum")) != raridade or str(existente.get("categoria", "material")) != categoria:
			continue
		var quantidade_atual := int(existente.get("quantidade", 0))
		var espaco := maxi(0, 999 - quantidade_atual)
		if espaco <= 0:
			continue
		var adicionar := mini(espaco, restante)
		existente["quantidade"] = quantidade_atual + adicionar
		restante -= adicionar
		if restante <= 0:
			return
	# O excedente vira novas pilhas, também limitadas a 999 unidades.
	while restante > 0:
		var novo := modelo.duplicate(true)
		var adicionar := mini(999, restante)
		novo["quantidade"] = adicionar
		inventario.append(novo)
		restante -= adicionar

func _snapshot_valido(d: Dictionary) -> bool:
	var coletas: Variant = d.get("coletaRecursos", {})
	if not (coletas is Dictionary) or coletas.size() > 512:
		return false
	for no_id in coletas:
		var instante := int(coletas[no_id])
		if str(no_id).strip_edges().is_empty() or str(no_id).length() > 128 or instante < 0:
			return false
	var maestrias = d.get("maestriaArmas", {})
	if not (maestrias is Dictionary) or not _maestrias_validas(maestrias):
		return false
	var missoes: Dictionary = d.get("missoes", {})
	if not _missoes_validas(missoes):
		return false
	var moedas: Dictionary = d.get("moedas", SistemaMoedas.criar_saldo_vazio())
	for denominacao in SistemaMoedas.DENOMINACOES:
		var saldo_moeda := int(moedas.get(denominacao, 0))
		if saldo_moeda < 0 or saldo_moeda > SistemaMoedas.LIMITE_SALDO:
			return false
	var nivel := int(d.get("nivel", 0))
	var experiencia := int(d.get("experiencia", -1))
	var vida_maxima := int(d.get("vidaMaxima", 0))
	var vida := int(d.get("vida", -1))
	var mana_maxima := int(d.get("manaMaxima", -1))
	var mana := int(d.get("mana", -1))
	var x := float(d.get("x", -1.0))
	var y := float(d.get("y", -1.0))
	var ponto_renascimento_id := str(d.get("pontoRenascimentoId", "clareira_inicial"))
	var x_renascimento := float(d.get("xRenascimento", 1190.0))
	var y_renascimento := float(d.get("yRenascimento", 1520.0))
	if nivel < 1 or nivel > 10000 or experiencia < 0:
		return false
	var base_recursos := {"forca":int(d.get("forca",5)),"inteligencia":int(d.get("inteligencia",5)),"agilidade":int(d.get("agilidade",5)),"vitalidade":int(d.get("vitalidade",5)),"espirito":int(d.get("espirito",5)),"vidaMaxima":vida_maxima,"manaMaxima":mana_maxima}
	var efetivos_recursos := SistemaEquipamentos.calcular_atributos_efetivos(base_recursos, d.get("equipamentos", {}))
	var vida_maxima_efetiva := int(efetivos_recursos.get("vidaMaxima", vida_maxima))
	var mana_maxima_efetiva := int(efetivos_recursos.get("manaMaxima", mana_maxima))
	if vida_maxima < 1 or vida_maxima > 100000000 or vida < 0 or vida > vida_maxima_efetiva:
		return false
	if mana_maxima < 0 or mana_maxima > 100000000 or mana < 0 or mana > mana_maxima_efetiva:
		return false
	if not is_finite(x) or not is_finite(y):
		return false
	if x < 0.0 or x > 2400.0 or y < 0.0 or y > 2400.0:
		return false
	if ponto_renascimento_id.strip_edges().is_empty() or ponto_renascimento_id.length() > 128 or not ponto_renascimento_id.is_valid_filename():
		return false
	if not is_finite(x_renascimento) or not is_finite(y_renascimento) or x_renascimento < 0.0 or x_renascimento > 2400.0 or y_renascimento < 0.0 or y_renascimento > 2400.0:
		return false
	for atributo in ["forca", "inteligencia", "agilidade", "vitalidade", "espirito"]:
		var valor := int(d.get(atributo, -1))
		if valor < 0 or valor > 1000000:
			return false
	var nome := str(d.get("nome", ""))
	if bool(d.get("personagemCriado", false)) and (nome.strip_edges().length() < 3 or nome.length() > 20):
		return false
	if bool(d.get("personagemCriado", false)) and not CATALOGO.validar(str(d.get("sexo","")), str(d.get("aparenciaId","")), str(d.get("racaId","")), str(d.get("classeId",""))):
		return false
	var equipamentos: Dictionary = d.get("equipamentos", {})
	var durabilidades: Variant = d.get("durabilidadeEquipamentos", {})
	if not (durabilidades is Dictionary) or durabilidades.size() > Durabilidade.SLOTS_DURAVEIS.size():
		return false
	for slot_durabilidade in durabilidades:
		if not Durabilidade.SLOTS_DURAVEIS.has(str(slot_durabilidade)) or not equipamentos.has(slot_durabilidade):
			return false
		var estado_durabilidade: Variant = durabilidades[slot_durabilidade]
		if not (estado_durabilidade is Dictionary):
			return false
		var item_equipado := str(equipamentos.get(slot_durabilidade, ""))
		var durabilidade_atual := int(estado_durabilidade.get("atual", -1))
		var durabilidade_maxima := int(estado_durabilidade.get("maxima", -1))
		if item_equipado.is_empty() or str(estado_durabilidade.get("itemId", "")) != item_equipado or durabilidade_maxima < 1 or durabilidade_maxima > Durabilidade.DURABILIDADE_MAXIMA or durabilidade_atual < 0 or durabilidade_atual > durabilidade_maxima:
			return false
	var instancias_equipadas: Variant = d.get("instanciasEquipamento", {})
	var historico_instancias: Variant = d.get("durabilidadeInstancias", {})
	if not (instancias_equipadas is Dictionary) or instancias_equipadas.size() > Durabilidade.SLOTS_DURAVEIS.size() or not (historico_instancias is Dictionary) or historico_instancias.size() > 2000:
		return false
	var ids_instancias_ativas: Dictionary = {}
	for slot_instancia in instancias_equipadas:
		var instancia_id := str(instancias_equipadas[slot_instancia])
		if not Durabilidade.SLOTS_DURAVEIS.has(str(slot_instancia)) or str(equipamentos.get(slot_instancia, "")).is_empty() or instancia_id.length() < 8 or instancia_id.length() > 64 or ids_instancias_ativas.has(instancia_id):
			return false
		ids_instancias_ativas[instancia_id] = true
	for instancia_id in historico_instancias:
		var registro_instancia: Variant = historico_instancias[instancia_id]
		if not (registro_instancia is Dictionary) or str(registro_instancia.get("instanciaId", "")) != str(instancia_id):
			return false
		var atual_instancia := int(registro_instancia.get("atual", -1))
		var maxima_instancia := int(registro_instancia.get("maxima", -1))
		if str(registro_instancia.get("itemId", "")).is_empty() or maxima_instancia < 1 or maxima_instancia > Durabilidade.DURABILIDADE_MAXIMA or atual_instancia < 0 or atual_instancia > maxima_instancia:
			return false
	if not equipamentos.is_empty():
		for slot in equipamentos:
			if not SistemaEquipamentos.SLOTS.has(str(slot)):
				return false
			var item_id := str(equipamentos[slot])
			if item_id.is_empty():
				continue
			var definicao := SistemaEquipamentos.obter(item_id)
			if definicao.is_empty() or str(definicao.get("slot", "")) != str(slot):
				return false
		var mao_principal := SistemaEquipamentos.obter(str(equipamentos.get("mao_principal", "")))
		if int(mao_principal.get("maos", 1)) == 2 and not str(equipamentos.get("mao_secundaria", "")).is_empty():
			return false
		var secundario := SistemaEquipamentos.obter(str(equipamentos.get("mao_secundaria", "")))
		if not secundario.is_empty() and secundario.get("tipo") != "escudo":
			return false
		if not secundario.is_empty() and not SistemaEquipamentos.CLASSES_CORPO_A_CORPO.has(str(d.get("classeId", ""))):
			return false
	var recibos = d.get("encontrosRecompensados", [])
	if not (recibos is Array) or recibos.size() > 5000:
		return false
	var derrotas_processadas = d.get("derrotasCooperativasProcessadas", [])
	if not (derrotas_processadas is Array) or derrotas_processadas.size() > 5000:
		return false
	var ids_derrotas: Dictionary = {}
	for recibo_derrota in derrotas_processadas:
		if not (recibo_derrota is String) or recibo_derrota.strip_edges().is_empty() or recibo_derrota.length() > 160 or ids_derrotas.has(recibo_derrota):
			return false
		ids_derrotas[recibo_derrota] = true
	var recibos_pvp = d.get("duelosPvPProcessados", [])
	if not (recibos_pvp is Array) or recibos_pvp.size() > 5000:
		return false
	var ids_pvp: Dictionary = {}
	for recibo_pvp in recibos_pvp:
		if not (recibo_pvp is String) or recibo_pvp.strip_edges().is_empty() or recibo_pvp.length() > 160 or ids_pvp.has(recibo_pvp):
			return false
		ids_pvp[recibo_pvp] = true
	var ids_recibos: Dictionary = {}
	for recibo in recibos:
		if not (recibo is String) or recibo.strip_edges().is_empty() or recibo.length() > 160 or ids_recibos.has(recibo):
			return false
		ids_recibos[recibo] = true
	return true

func _maestrias_validas(maestrias: Dictionary) -> bool:
	if maestrias.size() > 500:
		return false
	for arma_id in maestrias:
		var id := str(arma_id).strip_edges()
		var registro = maestrias[arma_id]
		if id.is_empty() or id.length() > 128 or not id.is_valid_filename() or not (registro is Dictionary):
			return false
		var nivel := int(registro.get("nivel", 0))
		var experiencia := int(registro.get("experiencia", -1))
		if nivel < 1 or nivel > 50 or experiencia < 0 or experiencia > 100000000:
			return false
	return true

func _uid_valido(uid: String) -> bool:
	return not uid.is_empty() and uid.length() <= 128 and uid.is_valid_filename()

func _ler_banco() -> Dictionary:
	if FileAccess.file_exists(CAMINHO):
		var principal := _ler_arquivo_banco(CAMINHO)
		if not principal.is_empty():
			return _migrar_coordenadas_banco(principal)
		var backup := _ler_arquivo_banco(CAMINHO_BACKUP)
		if not backup.is_empty():
			push_warning("Banco principal inválido; usando a cópia de segurança.")
			return _migrar_coordenadas_banco(backup)
		return {}
	if FileAccess.file_exists(CAMINHO_BACKUP):
		var backup := _ler_arquivo_banco(CAMINHO_BACKUP)
		return _migrar_coordenadas_banco(backup) if not backup.is_empty() else {}
	return {"versao": 1, "versaoCoordenadas": SistemaMigracao.VERSAO_COORDENADAS, "personagens": {}}

func _migrar_coordenadas_banco(banco: Dictionary) -> Dictionary:
	if int(banco.get("versaoCoordenadas", 0)) >= SistemaMigracao.VERSAO_COORDENADAS:
		return banco
	var personagens: Dictionary = banco.get("personagens", {})
	for uid in personagens.keys():
		if not (personagens[uid] is Dictionary):
			return {}
		var migrado := SistemaMigracao.migrar_perfil_legado(personagens[uid])
		if migrado.is_empty():
			return {}
		personagens[uid] = migrado
	banco["personagens"] = personagens
	banco["versaoCoordenadas"] = SistemaMigracao.VERSAO_COORDENADAS
	if not _gravar_banco(banco):
		push_error("Migração de coordenadas dos personagens não foi persistida; acesso bloqueado.")
		return {}
	return banco

func _ler_arquivo_banco(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null or arquivo.get_length() > LIMITE_ARQUIVO:
		return {}
	var dados = JSON.parse_string(arquivo.get_as_text())
	if not (dados is Dictionary) or int(dados.get("versao", 0)) != 1:
		return {}
	if not (dados.get("personagens", {}) is Dictionary):
		return {}
	return dados

func _gravar_banco(banco: Dictionary) -> bool:
	var diretorio := ProjectSettings.globalize_path("user://dados")
	var caminho_final := ProjectSettings.globalize_path(CAMINHO)
	var caminho_backup := ProjectSettings.globalize_path(CAMINHO_BACKUP)
	var caminho_temporario := caminho_final + ".tmp"
	if DirAccess.make_dir_recursive_absolute(diretorio) != OK and not DirAccess.dir_exists_absolute(diretorio):
		return false
	var arquivo := FileAccess.open(caminho_temporario, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify(banco))
	arquivo.flush()
	var erro_arquivo := arquivo.get_error()
	arquivo.close()
	if erro_arquivo != OK:
		return false
	# Se o arquivo principal estiver corrompido, recupera primeiro o backup válido.
	if FileAccess.file_exists(CAMINHO) and _ler_arquivo_banco(CAMINHO).is_empty() and not _ler_arquivo_banco(CAMINHO_BACKUP).is_empty():
		if DirAccess.remove_absolute(caminho_final) != OK:
			return false
		if DirAccess.rename_absolute(caminho_backup, caminho_final) != OK:
			return false
	# Mantém a última versão válida antes de promover o arquivo temporário.
	if FileAccess.file_exists(CAMINHO):
		if FileAccess.file_exists(CAMINHO_BACKUP):
			if DirAccess.remove_absolute(caminho_backup) != OK:
				return false
		if DirAccess.rename_absolute(caminho_final, caminho_backup) != OK:
			return false
	if DirAccess.rename_absolute(caminho_temporario, caminho_final) != OK:
		if not FileAccess.file_exists(CAMINHO) and FileAccess.file_exists(CAMINHO_BACKUP):
			DirAccess.rename_absolute(caminho_backup, caminho_final)
		return false
	return true
