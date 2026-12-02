extends Node
class_name RepositorioMundoRemoto
## Cliente servidor-servidor para documentos versionados do mundo global.
## Nunca instanciar no cliente do jogador; a credencial existe somente no host dedicado.

const MAX_DOCUMENTO_BYTES := 900000
const ID_MUNDO_GLOBAL := "ascensao_global"
const CHAVES_DOCUMENTOS := [
	"creatures", "wildlife_groups", "ecological_resources",
	"mimics", "mimic_pity", "cooperative_rooms", "allies", "world_boss",
	"world_clock", "world_events"
]

var endpoint_base := ""
var token_servidor := ""
var identificador_instancia := ""
var token_lease := ""
var lease_ativa := false

static func chave_valida(chave: String) -> bool:
	if CHAVES_DOCUMENTOS.has(chave):
		return true
	if chave.begins_with("character_") and chave.length() == "character_".length() + 64:
		var hash_uid := chave.substr("character_".length())
		for caractere in hash_uid:
			if not "0123456789abcdef".contains(caractere):
				return false
		return true
	if not chave.begins_with("wildlife_groups_") or chave.length() != "wildlife_groups_".length() + 2:
		return false
	return ["00","01","02","03","04","05","06","07","08","09","0a","0b","0c","0d","0e","0f"].has(chave.substr("wildlife_groups_".length()))

static func endpoint_valido(endpoint: String) -> bool:
	if not endpoint.begins_with("https://") or endpoint.length() > 300 or endpoint.contains("\n") or endpoint.contains("\r") or endpoint.contains(" ") or endpoint.contains("\t"):
		return false
	var host := endpoint.substr("https://".length())
	while host.ends_with("/"):
		host = host.substr(0, host.length() - 1)
	if host.is_empty() or host.contains("/") or host.contains("?") or host.contains("#") or host.contains("@") or host.contains(":") or not host.contains(".") or host.begins_with(".") or host.ends_with(".") or host.contains(".."):
		return false
	for rotulo in host.split("."):
		if rotulo.is_empty() or rotulo.length() > 63 or rotulo.begins_with("-") or rotulo.ends_with("-"):
			return false
		for caractere in rotulo:
			if not "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-".contains(caractere):
				return false
	return true

## Distingue falha de transporte de respostas HTTP válidas.
static func transporte_http_valido(resultado_http: int, status: int) -> bool:
	return resultado_http == HTTPRequest.RESULT_SUCCESS and status >= 100 and status <= 599

## Resposta de gravação só confirma commit se corresponder ao mundo/chave e avançar revisão.
static func confirmacao_gravacao_valida(chave: String, documento: Variant, revisao_esperada: int) -> bool:
	if not chave_valida(chave) or not (documento is Dictionary) or revisao_esperada < 0:
		return false
	if str(documento.get("worldId", "")) != ID_MUNDO_GLOBAL or str(documento.get("key", "")) != chave:
		return false
	var revisao: Variant = documento.get("revision", null)
	return (revisao is int or revisao is float) and float(revisao) > revisao_esperada and float(revisao) == floor(float(revisao))

static func payload_valido(payload: Variant) -> bool:
	if not (payload is Dictionary or payload is Array):
		return false
	var serializado := JSON.stringify(payload)
	return serializado.to_utf8_buffer().size() <= MAX_DOCUMENTO_BYTES

## Resposta de leitura precisa representar um documento existente ou uma chave ausente.
## Revisão zero só é válida com payload nulo; revisões positivas exigem conteúdo estruturado.
static func documento_remoto_valido(chave: String, documento: Variant) -> bool:
	if not chave_valida(chave) or not (documento is Dictionary):
		return false
	if str(documento.get("worldId", "")) != ID_MUNDO_GLOBAL or str(documento.get("key", "")) != chave:
		return false
	var revisao: Variant = documento.get("revision", null)
	if not (revisao is int or revisao is float) or float(revisao) < 0.0 or float(revisao) != floor(float(revisao)):
		return false
	var payload: Variant = documento.get("payload", null)
	if int(revisao) == 0:
		return payload == null
	return payload_valido(payload)

func configurar(url_override: String = "", token_override: String = "") -> bool:
	endpoint_base = url_override if not url_override.is_empty() else OS.get_environment("ASCENSAO_WORLD_STORAGE_URL")
	token_servidor = token_override if not token_override.is_empty() else OS.get_environment("ASCENSAO_WORLD_STORAGE_TOKEN")
	while endpoint_base.ends_with("/"):
		endpoint_base = endpoint_base.substr(0, endpoint_base.length() - 1)
	return endpoint_valido(endpoint_base) and token_servidor.length() >= 32 and token_servidor.length() <= 512

func esta_configurado() -> bool:
	return endpoint_valido(endpoint_base) and token_servidor.length() >= 32 and token_servidor.length() <= 512

## Identidade efêmera do host. O token de lease nunca é enviado aos clientes do jogo.
func criar_identidade_lease() -> bool:
	var crypto := Crypto.new()
	var bytes_dono := crypto.generate_random_bytes(16)
	var bytes_lease := crypto.generate_random_bytes(32)
	if bytes_dono.size() != 16 or bytes_lease.size() != 32:
		return false
	identificador_instancia = "server_" + bytes_dono.hex_encode()
	token_lease = bytes_lease.hex_encode()
	return true

func adquirir_lease(ttl_segundos: int = 30) -> Dictionary:
	var resultado := await _executar_lease("acquire", ttl_segundos)
	lease_ativa = bool(resultado.get("ok", false))
	return resultado

func renovar_lease(ttl_segundos: int = 30) -> Dictionary:
	var resultado := await _executar_lease("renew", ttl_segundos)
	lease_ativa = bool(resultado.get("ok", false))
	return resultado

func liberar_lease() -> Dictionary:
	if identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Identidade de lease não foi criada."}
	var resultado := await _executar_rota("POST", "/api/server/lease", JSON.stringify({
		"action":"release","ownerId":identificador_instancia,"leaseToken":token_lease
	}))
	lease_ativa = false
	return resultado

func _executar_lease(acao: String, ttl_segundos: int) -> Dictionary:
	if not esta_configurado() or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Cliente remoto ou identidade de lease não configurados."}
	return await _executar_rota("POST", "/api/server/lease", JSON.stringify({
		"action":acao,"ownerId":identificador_instancia,"leaseToken":token_lease,"ttlSeconds":ttl_segundos
	}))

func carregar_documento(chave: String) -> Dictionary:
	if not esta_configurado() or not chave_valida(chave):
		return {"ok":false,"erro":"Persistência remota não configurada ou chave inválida."}
	var resposta := await _executar("GET", chave, "")
	if not bool(resposta.get("ok", false)):
		return resposta
	var documento: Variant = resposta.get("dados", {})
	if not documento_remoto_valido(chave, documento):
		return {"ok":false,"erro":"Resposta remota inválida ou inconsistente."}
	return {"ok":true,"revisao":int(documento.get("revision", 0)),"payload":documento.get("payload", null)}

func salvar_documento(chave: String, payload: Variant, revisao_esperada: int) -> Dictionary:
	if not esta_configurado() or not chave_valida(chave) or revisao_esperada < 0 or not payload_valido(payload):
		return {"ok":false,"erro":"Persistência remota não configurada ou documento inválido."}
	if not lease_ativa or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Gravação bloqueada: esta instância não possui a lease do mundo global."}
	var corpo := JSON.stringify({"expectedRevision":revisao_esperada,"payload":payload})
	var resposta := await _executar("PUT", chave, corpo)
	if int(resposta.get("status", 0)) == 409:
		var dados_conflito: Dictionary = resposta.get("dados", {})
		return {"ok":false,"conflito":true,"revisaoAtual":int(dados_conflito.get("currentRevision", -1)),"erro":"O documento global foi alterado por outro processo."}
	if not bool(resposta.get("ok", false)):
		return resposta
	var dados: Variant = resposta.get("dados", {})
	if not confirmacao_gravacao_valida(chave, dados, revisao_esperada):
		return {"ok":false,"erro":"A persistência não confirmou o mundo, a chave e a nova revisão gravada."}
	return {"ok":true,"revisao":int(dados.get("revision", -1))}

## A troca só é confirmada quando ambas as revisões retornam para os perfis corretos.
static func confirmacao_troca_valida(revisoes: Variant, chave_a: String, revisao_a: int, chave_b: String, revisao_b: int) -> bool:
	if not (revisoes is Dictionary) or revisoes.size() != 2 or chave_a == chave_b or revisao_a < 1 or revisao_b < 1:
		return false
	var nova_a: Variant = revisoes.get(chave_a, null)
	var nova_b: Variant = revisoes.get(chave_b, null)
	return nova_a is int and nova_b is int and int(nova_a) > revisao_a and int(nova_b) > revisao_b

## Confirma dois perfis em uma única transação D1. Repetir o mesmo ID é idempotente.
func salvar_troca_personagens_atomica(transacao_id: String, chave_a: String, payload_a: Dictionary, revisao_a: int, chave_b: String, payload_b: Dictionary, revisao_b: int) -> Dictionary:
	if not esta_configurado() or not lease_ativa or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Troca global bloqueada: lease do mundo indisponível."}
	if transacao_id.length() != 32 or not transacao_id.is_valid_hex_number(false):
		return {"ok":false,"erro":"Identificador de transação inválido."}
	if not chave_valida(chave_a) or not chave_valida(chave_b) or chave_a == chave_b or revisao_a < 1 or revisao_b < 1:
		return {"ok":false,"erro":"Perfis ou revisões inválidos para a troca."}
	if not payload_valido(payload_a) or not payload_valido(payload_b):
		return {"ok":false,"erro":"Snapshot de personagem excede o limite ou é inválido."}
	var corpo := JSON.stringify({
		"transactionId":transacao_id,
		"playerA":{"key":chave_a,"expectedRevision":revisao_a,"payload":payload_a},
		"playerB":{"key":chave_b,"expectedRevision":revisao_b,"payload":payload_b}
	})
	var resposta := await _executar_rota("POST", "/api/server/character-trade", corpo)
	if not bool(resposta.get("ok", false)):
		return {"ok":false,"erro":str(resposta.get("erro","Falha na transação bilateral.")),"status":int(resposta.get("status",0))}
	var dados: Variant = resposta.get("dados", {})
	if not (dados is Dictionary):
		return {"ok":false,"erro":"A transação retornou confirmação inválida."}
	var revisoes: Variant = dados.get("revisions", null)
	if not confirmacao_troca_valida(revisoes, chave_a, revisao_a, chave_b, revisao_b):
		return {"ok":false,"erro":"A transação não confirmou as duas revisões dos perfis corretos."}
	return {"ok":true,"revisaoA":int(revisoes[chave_a]),"revisaoB":int(revisoes[chave_b]),"replayed":bool(dados.get("replayed",false))}


## Exige confirmação exata dos recursos e dos 16 fragmentos de fauna.
static func confirmacao_ciclo_valida(revisoes: Variant, documentos: Array) -> bool:
	if not (revisoes is Dictionary) or revisoes.size() != 17 or documentos.size() != 17:
		return false
	var esperadas := {}
	for documento in documentos:
		if not (documento is Dictionary):
			return false
		var chave := str(documento.get("key", ""))
		var revisao_esperada: Variant = documento.get("expectedRevision", null)
		if esperadas.has(chave) or not (revisao_esperada is int) or int(revisao_esperada) < 0:
			return false
		if chave != "ecological_resources" and not (chave.begins_with("wildlife_groups_") and chave_valida(chave)):
			return false
		esperadas[chave] = int(revisao_esperada)
	if not esperadas.has("ecological_resources"):
		return false
	for indice in range(16):
		var chave_fauna := "wildlife_groups_%02x" % indice
		if not esperadas.has(chave_fauna):
			return false
	for chave in esperadas:
		var nova: Variant = revisoes.get(chave, null)
		if not (nova is int or nova is float):
			return false
		var nova_numero := float(nova)
		if nova_numero < 0.0 or not is_equal_approx(nova_numero, floor(nova_numero)):
			return false
		if nova_numero <= float(esperadas[chave]):
			return false
	return true

## Confirma recursos e os 16 fragmentos da fauna em uma única transação D1.
## O identificador deve ser estável durante retries do mesmo ciclo.
func salvar_ciclo_ecologico_atomico(transacao_id: String, payload_recursos: Dictionary, revisao_recursos: int, documentos_fauna: Array) -> Dictionary:
	if not esta_configurado() or not lease_ativa or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Ciclo ecológico bloqueado: lease do mundo indisponível."}
	if transacao_id.length() != 32 or not transacao_id.is_valid_hex_number(false):
		return {"ok":false,"erro":"Identificador do ciclo ecológico inválido."}
	if revisao_recursos < 0 or not payload_valido(payload_recursos) or documentos_fauna.size() != 16:
		return {"ok":false,"erro":"Snapshot de recursos ou quantidade de fragmentos inválida."}
	var documentos: Array = [{
		"key":"ecological_resources",
		"expectedRevision":revisao_recursos,
		"payload":payload_recursos
	}]
	var chaves_vistas := {}
	for documento in documentos_fauna:
		if not (documento is Dictionary):
			return {"ok":false,"erro":"Documento de fauna inválido."}
		var chave := str(documento.get("key", ""))
		var revisao := int(documento.get("expectedRevision", -1))
		var payload: Variant = documento.get("payload", null)
		if not chave_valida(chave) or not chave.begins_with("wildlife_groups_") or chaves_vistas.has(chave) or revisao < 0 or not payload_valido(payload):
			return {"ok":false,"erro":"Fragmento de fauna inválido ou duplicado: " + chave}
		chaves_vistas[chave] = true
		documentos.append({"key":chave,"expectedRevision":revisao,"payload":payload})
	for indice in range(16):
		var chave_esperada := "wildlife_groups_%02x" % indice
		if not chaves_vistas.has(chave_esperada):
			return {"ok":false,"erro":"Fragmento obrigatório ausente: " + chave_esperada}
	var corpo := JSON.stringify({"transactionId":transacao_id,"documents":documentos})
	var resposta := await _executar_rota("POST", "/api/server/world-cycle", corpo)
	if not bool(resposta.get("ok", false)):
		return {"ok":false,"erro":str(resposta.get("erro","Falha ao confirmar ciclo ecológico.")),"status":int(resposta.get("status",0)),"conflito":int(resposta.get("status",0)) == 409}
	var dados: Variant = resposta.get("dados", {})
	if not (dados is Dictionary):
		return {"ok":false,"erro":"A transação ecológica retornou confirmação inválida."}
	var revisoes: Variant = dados.get("revisions", null)
	var documentos_esperados: Array = [{"key":"ecological_resources","expectedRevision":revisao_recursos}]
	for documento in documentos_fauna:
		documentos_esperados.append(documento)
	if not confirmacao_ciclo_valida(revisoes, documentos_esperados):
		var diagnostico := "tipo_revisoes=" + type_string(typeof(revisoes))
		if revisoes is Dictionary:
			for chave in revisoes:
				diagnostico += " | " + str(chave) + "=" + str(revisoes[chave]) + " (" + type_string(typeof(revisoes[chave])) + ")"
		var esperadas_debug := ""
		for documento_debug in documentos_esperados:
			if documento_debug is Dictionary:
				esperadas_debug += " | " + str(documento_debug.get("key", "")) + "=" + str(documento_debug.get("expectedRevision", null))
		push_error("DIAGNOSTICO CICLO D1: " + diagnostico + " | esperadas=" + esperadas_debug + " | resposta=" + JSON.stringify(dados))
		return {"ok":false,"erro":"A transação não confirmou os 17 documentos e suas revisões corretas."}
	return {"ok":true,"revisaoRecursos":int(revisoes["ecological_resources"]),"revisoesFauna":revisoes,"replayed":bool(dados.get("replayed",false))}

## Consulta somente leitura ao cache global de espécies. Nunca inicia geração nem consome orçamento.
static func parametros_cache_criatura_validos(parametros: Dictionary) -> bool:
	var ranks := ["E", "D", "C", "B", "A", "S", "SS", "SSS"]
	var ecossistema := str(parametros.get("ecosistemaId", "")).strip_edges()
	var bioma := str(parametros.get("bioma", "")).strip_edges()
	var habitat := str(parametros.get("habitat", "")).strip_edges()
	var slot := str(parametros.get("variationSlot", "base"))
	var rank := str(parametros.get("rank", ""))
	var perigo: Variant = parametros.get("perigo", null)
	var chefe: Variant = parametros.get("chefe", null)
	var chance_chefe: Variant = parametros.get("bossChance", 0.0)
	if ecossistema.is_empty() or ecossistema.length() > 100 or bioma.is_empty() or bioma.length() > 100:
		return false
	if habitat.is_empty() or habitat.length() > 80 or slot.length() < 1 or slot.length() > 64:
		return false
	if not ranks.has(rank) or not (perigo is int) or int(perigo) < 1 or int(perigo) > 100 or not (chefe is bool):
		return false
	if not (chance_chefe is int or chance_chefe is float) or not is_finite(float(chance_chefe)):
		return false
	if float(chance_chefe) < 0.0 or float(chance_chefe) > float(perigo):
		return false
	if not is_equal_approx(float(chance_chefe) * 100.0, roundf(float(chance_chefe) * 100.0)):
		return false
	for caractere in slot:
		if not ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-".contains(caractere)):
			return false
	return true

func consultar_cache_criatura_global(parametros: Dictionary) -> Dictionary:
	if not esta_configurado() or not lease_ativa or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Consulta de espécies bloqueada: lease global indisponível."}
	if not parametros_cache_criatura_validos(parametros):
		return {"ok":false,"erro":"Parâmetros de habitat ou espécie inválidos."}
	var corpo := JSON.stringify({
		"ecosystemId":str(parametros.get("ecosistemaId", "")),
		"biome":str(parametros.get("bioma", "")),
		"habitat":str(parametros.get("habitat", "")),
		"variationSlot":str(parametros.get("variationSlot", "base")),
		"rank":str(parametros.get("rank", "")),
		"danger":int(parametros.get("perigo", 0)),
		"isBoss":bool(parametros.get("chefe", false)),
		"bossChance":float(parametros.get("bossChance", 0.0))
	})
	var resposta := await _executar_rota("POST", "/api/server/creature-cache", corpo)
	if not lease_ativa:
		return {"ok":false,"erro":"Lease global perdida durante a consulta do cache."}
	var status := int(resposta.get("status", 0))
	if status == 404:
		return {"ok":true,"cache":"miss","criatura":{}}
	if status == 202:
		var pendente: Dictionary = resposta.get("dados", {})
		return {"ok":true,"cache":"generating","retryAfterSeconds":int(pendente.get("retryAfterSeconds", 1))}
	if not bool(resposta.get("ok", false)):
		return {"ok":false,"erro":str(resposta.get("erro", "Falha ao consultar cache global.")),"status":status}
	var dados: Variant = resposta.get("dados", {})
	var criatura: Variant = dados.get("creature", null) if dados is Dictionary else null
	if not (criatura is Dictionary) or str(criatura.get("id", "")).is_empty():
		return {"ok":false,"erro":"O cache retornou uma ficha de criatura inválida."}
	return {"ok":true,"cache":"hit","criatura":criatura.duplicate(true)}

static func validar_zonas_cache_criaturas(zonas: Array) -> bool:
	if zonas.is_empty() or zonas.size() > 16:
		return false
	var habitats := {
		"montanhas_gelidas":{"cordilheira":["altitude"]},
		"floresta_arcana":{"bosque":["floresta"]},
		"imperio":{"aurelia":["urbano"]},
		"central":{"planicie":["planicie"],"lago_agua_doce":["agua_doce"],"rio":["rio"]},
		"sombras":{"pantano":["lama","agua_pantanosa"]},
		"deserto_ancestral":{"dunas":["areia"]},
		"mar_eternal":{"oceano":["mar_aberto"]}
	}
	var vistos := {}
	for zona in zonas:
		if not (zona is Dictionary):
			return false
		var ecossistema := str(zona.get("ecosistemaId", "")).strip_edges()
		var bioma := str(zona.get("bioma", "")).strip_edges()
		var habitat := str(zona.get("habitat", "")).strip_edges()
		if not habitats.has(ecossistema) or not habitats[ecossistema].has(bioma):
			return false
		if not habitats[ecossistema][bioma].has(habitat):
			return false
		var chave := ecossistema + "|" + bioma + "|" + habitat
		if vistos.has(chave):
			return false
		vistos[chave] = true
	return true

## Lista somente espécies prontas no cache global; nunca inicia geração nem reserva orçamento.
func listar_cache_criaturas_global(zonas: Array) -> Dictionary:
	if not esta_configurado() or not lease_ativa or identificador_instancia.is_empty() or token_lease.is_empty():
		return {"ok":false,"erro":"Consulta do cache global bloqueada: lease indisponível."}
	if not validar_zonas_cache_criaturas(zonas):
		return {"ok":false,"erro":"A lista de habitats solicitados é inválida."}
	var corpo := JSON.stringify({"zones":zonas})
	var resposta := await _executar_rota("POST", "/api/server/creature-cache/list", corpo)
	if not lease_ativa:
		return {"ok":false,"erro":"Lease global perdida durante a listagem de espécies."}
	if not bool(resposta.get("ok", false)):
		return {"ok":false,"erro":str(resposta.get("erro", "Falha ao listar espécies do cache.")),"status":int(resposta.get("status", 0))}
	var dados: Variant = resposta.get("dados", {})
	if not (dados is Dictionary):
		return {"ok":false,"erro":"A listagem do cache retornou dados inválidos."}
	var criaturas: Variant = dados.get("creatures", null)
	if not (criaturas is Array) or criaturas.size() > 32:
		return {"ok":false,"erro":"O cache retornou uma lista de espécies inválida."}
	var resultado: Array = []
	var ids := {}
	for criatura in criaturas:
		if not (criatura is Dictionary):
			continue
		var id := str(criatura.get("id", "")).strip_edges()
		if id.is_empty() or ids.has(id):
			continue
		ids[id] = true
		resultado.append(criatura.duplicate(true))
	return {"ok":true,"cache":str(dados.get("cacheStatus", "miss")),"criaturas":resultado}

func _executar(metodo: String, chave: String, corpo: String) -> Dictionary:
	return await _executar_rota(metodo, "/api/server/world-state/" + chave, corpo)

func _executar_rota(metodo: String, rota: String, corpo: String) -> Dictionary:
	var requisicao := HTTPRequest.new()
	requisicao.timeout = 20.0
	add_child(requisicao)
	var cabecalhos := PackedStringArray([
		"Authorization: Bearer " + token_servidor,
		"Content-Type: application/json",
		"User-Agent: AscensaoSoberano-GameServer/1.0"
	])
	if not identificador_instancia.is_empty() and not token_lease.is_empty():
		cabecalhos.append("X-World-Server-ID: " + identificador_instancia)
		cabecalhos.append("X-World-Lease-Token: " + token_lease)
	var verbo := HTTPClient.METHOD_GET if metodo == "GET" else (HTTPClient.METHOD_POST if metodo == "POST" else HTTPClient.METHOD_PUT)
	var erro_inicio := requisicao.request(endpoint_base + rota, cabecalhos, verbo, corpo)
	if erro_inicio != OK:
		requisicao.queue_free()
		return {"ok":false,"erro":"Não foi possível iniciar a conexão com a persistência global."}
	var retorno: Array = await requisicao.request_completed
	requisicao.queue_free()
	var resultado_http := int(retorno[0])
	var status := int(retorno[1])
	if not transporte_http_valido(resultado_http, status):
		return {"ok":false,"status":status,"erro":"Falha de transporte ao consultar a persistência global."}
	var bytes: PackedByteArray = retorno[3]
	var dados = JSON.parse_string(bytes.get_string_from_utf8())
	if not (dados is Dictionary):
		return {"ok":false,"status":status,"erro":"A persistência global retornou uma resposta inválida."}
	if status < 200 or status >= 300:
		return {"ok":false,"status":status,"dados":dados,"erro":str(dados.get("message", dados.get("error", "Falha na persistência global.")))}
	return {"ok":true,"status":status,"dados":dados}
