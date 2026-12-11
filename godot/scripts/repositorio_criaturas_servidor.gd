extends RefCounted
## Catálogo global de criaturas fornecidas pela geração confiável do servidor.
## Não contém inimigos predefinidos nem gera criaturas artificiais.
const CAMINHO_PADRAO := "user://dados/criaturas_online.json"
const LIMITE_ARQUIVO := 32 * 1024 * 1024
const SISTEMA_EVOLUCAO = preload("res://scripts/sistema_evolucao_criaturas.gd")
const SISTEMA_VARIANTES = preload("res://scripts/sistema_variantes_criaturas.gd")
const SISTEMA_ECOLOGIA = preload("res://scripts/sistema_ecologia_criaturas.gd")
const SISTEMA_MIGRACAO = preload("res://scripts/sistema_migracao_coordenadas.gd")
const SISTEMA_SERPENTE_MUNDO = preload("res://scripts/sistema_serpente_mundo.gd")
const SISTEMA_AMBIENTES_MUNDO = preload("res://scripts/sistema_ambientes_mundo.gd")
const RANKS := ["E", "D", "C", "B", "A", "S", "SS", "SSS"]
const RARIDADES := ["comum", "incomum", "raro", "epico", "lendario", "mitico", "divino", "transcendente", "unico"]
const ECOSSISTEMAS := ["montanhas_gelidas", "floresta_arcana", "imperio", "central", "sombras", "deserto_ancestral", "mar_eternal"]

var caminho_arquivo: String

func _init(caminho: String = CAMINHO_PADRAO) -> void:
	caminho_arquivo = caminho

func registrar_criatura_gerada(criatura: Dictionary) -> Dictionary:
	criatura = SISTEMA_SERPENTE_MUNDO.preparar_criatura_gerada(criatura)
	if not validar_criatura(criatura):
		return {"ok":false,"erro":"Dados da criatura gerada são inválidos."}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {"ok":false,"erro":"Catálogo inválido; registro bloqueado para proteger os dados."}
	var criaturas: Dictionary = banco.get("criaturas", {})
	var id := str(criatura.get("id", ""))
	if criaturas.has(id):
		return {"ok":false,"erro":"Já existe uma criatura registrada com esse identificador.","duplicada":true}
	var registro := SISTEMA_EVOLUCAO.preparar(criatura)
	registro["versao"] = maxi(1, int(registro.get("versao", 1)))
	registro["descobertaGlobal"] = false
	registro["totalDescobertas"] = 0
	registro["totalDerrotas"] = 0
	criaturas[id] = registro
	banco["criaturas"] = criaturas
	var estatisticas: Dictionary = banco.get("estatisticas", {})
	estatisticas[id] = {
		"primeiroDescobridorUid":"",
		"primeiraDescobertaUnix":0,
		"primeiroDerrotadorUid":"",
		"primeiraDerrotaUnix":0,
		"jogadoresQueDescobriram":[],
		"derrotasPorJogador":{}
	}
	banco["estatisticas"] = estatisticas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível persistir a criatura."}
	return {"ok":true,"criatura":registro.duplicate(true)}

## Cria e registra uma espécie própria somente após estabilidade reprodutiva comprovada.
func registrar_especie_emergente(especie_base_id: String, linhagem_id: String, individuo_referencia: Dictionary, registro_linhagem: Dictionary) -> Dictionary:
	if especie_base_id.is_empty() or linhagem_id.is_empty() or not bool(registro_linhagem.get("especieEmergente", false)):
		return {"ok":false,"erro":"A linhagem ainda não comprovou estabilidade genética."}
	var geracoes: Array = registro_linhagem.get("geracoesObservadas", [])
	var reprodutoras: Array = registro_linhagem.get("geracoesReprodutoras", [])
	var pares: Array = registro_linhagem.get("paresReprodutivos", [])
	if not (geracoes.has(1) and geracoes.has(2) and geracoes.has(3) and reprodutoras.has(1) and reprodutoras.has(2) and pares.size() >= 2):
		return {"ok":false,"erro":"As evidências de reprodução contínua são insuficientes."}
	var id_novo := "especie_linhagem_" + str(hash(linhagem_id))
	var existente := obter_criatura(id_novo)
	if not existente.is_empty():
		return {"ok":true,"duplicada":true,"criatura":existente}
	var base := obter_criatura(especie_base_id)
	if base.is_empty():
		return {"ok":false,"erro":"Espécie ancestral indisponível para formar a nova definição."}
	var nova := base.duplicate(true)
	nova["id"] = id_novo
	nova["nome"] = (str(base.get("nome", "Espécie")) + " Emergente").substr(0, 64)
	nova["descricao"] = "Nova espécie independente originada da linhagem híbrida " + linhagem_id + ". Sua identidade biológica foi consolidada após gerações sucessivas e reprodução comprovada."
	nova["ecologia"] = base.get("ecologia", {}).duplicate(true)
	var ecologia: Dictionary = nova["ecologia"]
	ecologia["grupoReprodutivoId"] = id_novo
	var territorio: Dictionary = ecologia.get("territorio", {}).duplicate(true)
	territorio["grupoId"] = id_novo + "_grupo"
	ecologia["territorio"] = territorio
	nova["ecologia"] = ecologia
	var atributos: Dictionary = individuo_referencia.get("atributos", {})
	for campo in ["vidaMaxima", "ataque", "defesa", "manaMaxima", "agilidade", "poderMagico"]:
		if atributos.has(campo):
			nova[campo] = maxi(1, int(atributos[campo])) if campo == "vidaMaxima" else maxi(0, int(atributos[campo]))
	var habilidades: Array = []
	for potencial in individuo_referencia.get("habilidadesHibridasPotenciais", []):
		var dados: Dictionary = potencial.get("habilidade", {})
		if dados.is_empty():
			dados = potencial.duplicate(true)
		if not str(dados.get("id", "")).is_empty() and habilidades.size() < 100:
			habilidades.append(dados)
	if not habilidades.is_empty():
		nova["habilidades"] = habilidades
	nova["linhagemGenetica"] = {
		"linhagemOrigemId":linhagem_id,
		"especiesAncestrais":registro_linhagem.get("ancestralidade", []).duplicate(true),
		"geracoesComprovadas":geracoes.duplicate(true),
		"individuosObservados":int(registro_linhagem.get("nascimentosObservados", 0)),
		"assinaturaFenotipica":str(individuo_referencia.get("assinaturaFenotipica", "")),
		"perfilGenetico":individuo_referencia.get("perfilGenetico", {}).duplicate(true)
	}
	nova["identidadeBiologica"] = "especie_independente"
	nova["especieEmergente"] = true
	var resultado := registrar_criatura_gerada(nova)
	if not bool(resultado.get("ok", false)):
		return resultado
	return {"ok":true,"duplicada":false,"criatura":resultado.get("criatura", {}).duplicate(true)}

func validar_criatura(d: Dictionary) -> bool:
	var id := str(d.get("id", "")).strip_edges()
	var nome := str(d.get("nome", "")).strip_edges()
	var descricao := str(d.get("descricao", "")).strip_edges()
	var rank := str(d.get("rank", "")).to_upper()
	var raridade := str(d.get("raridade", "")).to_lower()
	var nivel := int(d.get("nivel", 0))
	var vida := int(d.get("vidaMaxima", 0))
	var ataque := int(d.get("ataque", 0))
	var defesa := int(d.get("defesa", 0))
	var mana := int(d.get("manaMaxima", 0))
	var agilidade := int(d.get("agilidade", 0))
	var poder_magico := int(d.get("poderMagico", 0))
	var experiencia := int(d.get("experienciaBase", -1))
	var perigo := int(d.get("perigo", -1))
	var ecossistema := str(d.get("ecossistemaId", ""))
	var bioma := str(d.get("bioma", "")).strip_edges()
	var habitat := str(d.get("habitat", "")).strip_edges()
	var habilidades = d.get("habilidades", [])
	var tabela_drops = d.get("tabelaDrops", [])
	if id.is_empty() or id.length() > 128 or not id.is_valid_filename():
		return false
	if nome.length() < 2 or nome.length() > 64 or descricao.is_empty() or descricao.length() > 2000:
		return false
	if not RANKS.has(rank) or not RARIDADES.has(raridade):
		return false
	if nivel < 1 or nivel > 100000 or vida < 1 or vida > 100000000:
		return false
	if ataque < 0 or defesa < 0 or mana < 0 or agilidade < 0 or poder_magico < 0:
		return false
	if experiencia < 0 or perigo < 0 or perigo > 100:
		return false
	if not ECOSSISTEMAS.has(ecossistema) or bioma.is_empty() or habitat.is_empty():
		return false
	if not (habilidades is Array) or habilidades.size() > 100:
		return false
	for habilidade in habilidades:
		if not (habilidade is Dictionary) or str(habilidade.get("id", "")).strip_edges().is_empty():
			return false
	if not (tabela_drops is Array) or tabela_drops.size() > 200:
		return false
	var SistemaDrops = preload("res://scripts/sistema_drops.gd")
	if not SistemaDrops.validar_tabela(tabela_drops):
		return false
	for campo_visual in ["imagemId", "iconePath", "detalhePath"]:
		var valor := str(d.get(campo_visual, ""))
		if valor.length() > 512:
			return false
	if d.has("chefe") and not (d["chefe"] is bool):
		return false
	if not SISTEMA_ECOLOGIA.validar_ecologia(d.get("ecologia", null), id):
		return false
	return true

## Monta o registro individual sem persistir; usada por nascimentos unitários e em lote.
static func _montar_registro_individual(especie: Dictionary, especie_id: String, individuo_id: String, semente: int, contexto: Dictionary, agora: int) -> Dictionary:
	var contexto_geracao := contexto.duplicate(true)
	if not contexto_geracao.has("bioma"):
		contexto_geracao["bioma"] = str(especie.get("bioma", ""))
	var variante := SISTEMA_VARIANTES.gerar_variante(especie, semente, contexto_geracao)
	if not SISTEMA_VARIANTES.validar_variante(variante):
		return {}
	var atributos_base := {
		"vidaMaxima":int(especie.get("vidaMaxima", 1)),
		"ataque":int(especie.get("ataque", 0)),
		"defesa":int(especie.get("defesa", 0)),
		"manaMaxima":int(especie.get("manaMaxima", 0)),
		"agilidade":int(especie.get("agilidade", 0)),
		"poderMagico":int(especie.get("poderMagico", 0))
	}
	return {
		"id":individuo_id,
		"especieId":especie_id,
		"semente":semente,
		"variante":variante,
		"atributosBase":atributos_base,
		"atributosAtuais":SISTEMA_VARIANTES.aplicar_a_atributos(atributos_base, variante),
		"estadoVida":"vivo",
		"idadeDias":0.0,
		"bioma":str(contexto_geracao.get("bioma", especie.get("bioma", ""))),
		"habitat":str(contexto_geracao.get("habitat", especie.get("habitat", ""))),
		"criadoUnix":agora,
		"ultimaAtualizacaoUnix":agora
	}

## Cria um indivíduo persistente a partir de uma espécie já catalogada.
## Este método deve ser chamado exclusivamente pela autoridade do servidor no nascimento.
func registrar_nascimento_individuo(especie_id: String, individuo_id: String, semente: int, contexto: Dictionary = {}, agora_unix: int = -1) -> Dictionary:
	if individuo_id.is_empty() or individuo_id.length() > 128 or not individuo_id.is_valid_filename():
		return {"ok":false,"erro":"Identificador individual inválido."}
	var especie := obter_criatura(especie_id)
	if especie.is_empty():
		return {"ok":false,"erro":"A espécie-base não existe no catálogo."}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {"ok":false,"erro":"Catálogo inválido; nascimento bloqueado para proteger os dados."}
	var individuos: Dictionary = banco.get("individuos", {})
	if individuos.has(individuo_id):
		return {"ok":false,"erro":"O indivíduo já foi registrado.","duplicado":true}
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	var registro := _montar_registro_individual(especie, especie_id, individuo_id, semente, contexto, agora)
	if registro.is_empty():
		return {"ok":false,"erro":"A variante individual gerada não passou pela validação."}
	individuos[individuo_id] = registro
	banco["individuos"] = individuos
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível persistir o nascimento individual."}
	return {"ok":true,"individuo":registro.duplicate(true)}

## Converte nascimentos calculados pelo simulador em indivíduos persistentes.
## Um único evento grava o lote inteiro atomicamente; repetir evento_id é idempotente.
func registrar_nascimentos_simulados(especie_id: String, evento_id: String, quantidade: int, semente_base: int, contexto: Dictionary = {}, agora_unix: int = -1) -> Dictionary:
	if evento_id.is_empty() or evento_id.length() > 64 or not evento_id.is_valid_filename() or quantidade < 0 or quantidade > 1000:
		return {"ok":false,"erro":"Evento ou quantidade de nascimentos inválidos."}
	if (especie_id + "__" + evento_id + "__" + str(maxi(0, quantidade - 1))).length() > 128:
		return {"ok":false,"erro":"A combinação de espécie e evento excede o limite do identificador individual."}
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {"ok":false,"erro":"Catálogo inválido; lote de nascimentos bloqueado."}
	var criaturas: Dictionary = banco.get("criaturas", {})
	var especie: Dictionary = criaturas.get(especie_id, {})
	if especie.is_empty():
		return {"ok":false,"erro":"A espécie-base não existe no catálogo."}
	var individuos: Dictionary = banco.get("individuos", {})
	var criados := 0
	var existentes := 0
	var ids: Array = []
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	for indice in range(quantidade):
		var individuo_id := especie_id + "__" + evento_id + "__" + str(indice)
		var semente := semente_base + indice
		if individuos.has(individuo_id):
			var existente: Dictionary = individuos[individuo_id]
			if str(existente.get("especieId", "")) != especie_id or int(existente.get("semente", 0)) != semente:
				return {"ok":false,"erro":"Colisão de identidade individual ou semente no evento.","criados":criados,"existentes":existentes}
			existentes += 1
			ids.append(individuo_id)
			continue
		var registro := _montar_registro_individual(especie, especie_id, individuo_id, semente, contexto, agora)
		if registro.is_empty():
			return {"ok":false,"erro":"Uma variante do lote não passou pela validação.","criados":criados,"existentes":existentes}
		individuos[individuo_id] = registro
		criados += 1
		ids.append(individuo_id)
	if criados > 0:
		banco["individuos"] = individuos
		if not _gravar_banco(banco):
			return {"ok":false,"erro":"Não foi possível persistir atomicamente o lote de nascimentos.","criados":0,"existentes":existentes}
	return {"ok":true,"criados":criados,"jaExistentes":existentes,"individuosIds":ids}

func obter_individuo(individuo_id: String) -> Dictionary:
	var banco := _ler_banco()
	var individuos: Dictionary = banco.get("individuos", {})
	var registro: Dictionary = individuos.get(individuo_id, {})
	return registro.duplicate(true)

func listar_individuos_da_especie(especie_id: String, somente_vivos: bool = true) -> Array:
	var banco := _ler_banco()
	var individuos: Dictionary = banco.get("individuos", {})
	var resultado: Array = []
	for individuo_id in individuos:
		var registro = individuos[individuo_id]
		if not (registro is Dictionary) or str(registro.get("especieId", "")) != especie_id:
			continue
		if somente_vivos and str(registro.get("estadoVida", "")) != "vivo":
			continue
		resultado.append(registro.duplicate(true))
	return resultado

static func _validar_registro_individual(individuo_id: String, registro: Variant, criaturas: Dictionary) -> bool:
	if not (registro is Dictionary) or individuo_id.is_empty() or individuo_id.length() > 128 or not individuo_id.is_valid_filename():
		return false
	if str(registro.get("id", "")) != individuo_id:
		return false
	var especie_id := str(registro.get("especieId", ""))
	if not criaturas.has(especie_id):
		return false
	var variante = registro.get("variante", {})
	if not (variante is Dictionary) or not SISTEMA_VARIANTES.validar_variante(variante) or str(variante.get("especieId", "")) != especie_id:
		return false
	if not ["vivo", "morto"].has(str(registro.get("estadoVida", ""))):
		return false
	if not (registro.get("atributosBase", {}) is Dictionary) or not (registro.get("atributosAtuais", {}) is Dictionary):
		return false
	if int(registro.get("criadoUnix", -1)) < 0 or int(registro.get("ultimaAtualizacaoUnix", -1)) < int(registro.get("criadoUnix", -1)):
		return false
	var idade := float(registro.get("idadeDias", -1.0))
	if not is_finite(idade) or idade < 0.0 or idade > 100000.0:
		return false
	return true

func obter_criatura(id: String) -> Dictionary:
	aplicar_evolucao_temporal(id)
	var banco := _ler_banco()
	var criatura: Dictionary = banco.get("criaturas", {}).get(id, {})
	return criatura.duplicate(true)

## Registra que a criatura sobreviveu e derrotou um jogador.
## A criatura continua no catálogo; não é removida ao fim do combate.
func registrar_vitoria_sobre_jogador(uid: String, criatura_id: String, posicao_mundo: Vector2 = Vector2(-1.0, -1.0)) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return {"ok":false,"erro":"Criatura não encontrada no catálogo."}
	var criatura: Dictionary = criaturas[criatura_id]
	var resultado := SISTEMA_EVOLUCAO.registrar_vitoria(criatura, uid)
	if not bool(resultado.get("ok", false)):
		return resultado
	var criatura_atualizada: Dictionary = resultado["criatura"]
	if posicao_mundo.x >= 0.0 and posicao_mundo.y >= 0.0:
		var posicao := {"x":posicao_mundo.x,"y":posicao_mundo.y}
		criatura_atualizada["posicaoMundo"] = posicao.duplicate(true)
		criatura_atualizada["origemMundo"] = posicao.duplicate(true)
		criatura_atualizada["alvoMundo"] = posicao.duplicate(true)
		criatura_atualizada["estadoMundo"] = "vagando"
		criatura_atualizada["presencaMundoAtiva"] = true
		criatura_atualizada["ultimaAtualizacaoMundoUnix"] = int(Time.get_unix_time_from_system())
	criaturas[criatura_id] = criatura_atualizada
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível salvar a evolução da criatura."}
	return {"ok":true,"vitoriasSobreJogadores":int(resultado.get("vitoriasSobreJogadores", 0)),"criatura":criatura_atualizada.duplicate(true)}

## Atualiza a evolução acumulada enquanto a criatura permaneceu viva no mundo.
func aplicar_evolucao_temporal(criatura_id: String, agora_unix: int = -1) -> bool:
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return false
	var criatura: Dictionary = criaturas[criatura_id]
	var resultado := SISTEMA_EVOLUCAO.aplicar_tempo(criatura, agora_unix)
	if not bool(resultado.get("ok", false)):
		return false
	if not bool(resultado.get("alterou", false)):
		return true
	criaturas[criatura_id] = resultado["criatura"]
	banco["criaturas"] = criaturas
	return _gravar_banco(banco)

func listar_criaturas_do_ecossistema(ecossistema_id: String) -> Array:
	var banco := _ler_banco()
	var ids_para_evoluir: Array = []
	for id in banco.get("criaturas", {}).keys():
		if str(banco["criaturas"][id].get("ecossistemaId", "")) == ecossistema_id:
			ids_para_evoluir.append(str(id))
	for id in ids_para_evoluir:
		aplicar_evolucao_temporal(id)
	banco = _ler_banco()
	var resultado: Array = []
	for criatura in banco.get("criaturas", {}).values():
		if str(criatura.get("ecossistemaId", "")) == ecossistema_id:
			resultado.append(criatura.duplicate(true))
	return resultado


## Consulta o catálogo persistido pelo par de zona e habitat.
## Reutiliza a mesma espécie em todos os encontros; não gera nem duplica registros.
## Habitats alternativos precisam ser declarados pela espécie e o bioma permanece exato.
func listar_criaturas_do_habitat(ecossistema_id: String, bioma: String, habitat: String) -> Array:
	if ecossistema_id.strip_edges().is_empty() or bioma.strip_edges().is_empty() or habitat.strip_edges().is_empty():
		return []
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return []
	var ids_para_evoluir: Array[String] = []
	for id_var in banco.get("criaturas", {}).keys():
		var criatura: Dictionary = banco["criaturas"][id_var]
		if str(criatura.get("ecossistemaId", "")) != ecossistema_id or str(criatura.get("bioma", "")) != bioma:
			continue
		var habitat_base := str(criatura.get("habitat", ""))
		var ecologia: Dictionary = criatura.get("ecologia", {}) if criatura.get("ecologia", {}) is Dictionary else {}
		var alternativos: Array = ecologia.get("habitatsAlternativos", []) if ecologia.get("habitatsAlternativos", []) is Array else []
		if habitat_base == habitat or alternativos.has(habitat):
			ids_para_evoluir.append(str(id_var))
	for id in ids_para_evoluir:
		if not aplicar_evolucao_temporal(id):
			return []
	banco = _ler_banco()
	var resultado: Array = []
	for id in ids_para_evoluir:
		var criatura: Dictionary = banco.get("criaturas", {}).get(id, {})
		if not criatura.is_empty():
			resultado.append(criatura.duplicate(true))
	return resultado


## Lista todas as espécies catalogadas, inclusive as que ainda não derrotaram jogadores.
func listar_todas_as_criaturas_catalogadas() -> Array:
	var resultado: Array = []
	for criatura in _ler_banco().get("criaturas", {}).values():
		resultado.append(criatura.duplicate(true))
	return resultado

## Registra uma aparição temporária no mundo para uma espécie recém-gerada.
## A posição vem exclusivamente do servidor; não exige que a criatura já tenha vencido um jogador.
func registrar_aparicao_mundo(criatura_id: String, posicao_mundo: Vector2) -> Dictionary:
	if criatura_id.is_empty() or not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
		return {"ok":false,"erro":"Identidade ou posição da criatura inválida."}
	if posicao_mundo.x < 0.0 or posicao_mundo.x > 2400.0 or posicao_mundo.y < 0.0 or posicao_mundo.y > 1600.0:
		return {"ok":false,"erro":"A posição da aparição está fora do mapa válido."}
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return {"ok":false,"erro":"A espécie precisa estar registrada antes de aparecer no mundo."}
	var criatura: Dictionary = criaturas[criatura_id].duplicate(true)
	var contexto := SISTEMA_AMBIENTES_MUNDO.obter_contexto(posicao_mundo)
	if contexto.is_empty():
		return {"ok":false,"erro":"A posição não pertence a uma região terrestre válida do mundo."}
	if not SISTEMA_AMBIENTES_MUNDO.contexto_corresponde_a_especie(contexto, criatura):
		return {"ok":false,"erro":"O ambiente informado não corresponde ao ecossistema, bioma e habitat declarados pela espécie."}
	var posicao := {"x":posicao_mundo.x,"y":posicao_mundo.y}
	criatura["posicaoMundo"] = posicao.duplicate(true)
	criatura["origemMundo"] = posicao.duplicate(true)
	criatura["alvoMundo"] = posicao.duplicate(true)
	criatura["estadoMundo"] = "vagando"
	criatura["presencaMundoAtiva"] = true
	criatura["ultimaAtualizacaoMundoUnix"] = int(Time.get_unix_time_from_system())
	criaturas[criatura_id] = criatura
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível persistir a aparição no mundo."}
	return {"ok":true,"criatura":criatura.duplicate(true)}

## Remove apenas a presença de mapa; a ficha, descobertas e estatísticas permanecem no catálogo.
func remover_presenca_mundo(criatura_id: String) -> bool:
	if criatura_id.is_empty():
		return false
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return false
	var criatura: Dictionary = criaturas[criatura_id].duplicate(true)
	if not bool(criatura.get("presencaMundoAtiva", false)):
		return false
	criatura["presencaMundoAtiva"] = false
	criatura.erase("posicaoMundo")
	criatura.erase("origemMundo")
	criatura.erase("alvoMundo")
	criatura.erase("estadoMundo")
	criatura["ultimaAtualizacaoMundoUnix"] = int(Time.get_unix_time_from_system())
	criaturas[criatura_id] = criatura
	banco["criaturas"] = criaturas
	return _gravar_banco(banco)

## Retorna aparições ativas e sobreviventes que já derrotaram jogadores, sempre com posição persistida.
func listar_criaturas_persistentes() -> Array:
	var banco := _ler_banco()
	var resultado: Array = []
	for criatura in banco.get("criaturas", {}).values():
		var evolucao: Dictionary = criatura.get("evolucao", {})
		var presenca_ativa := bool(criatura.get("presencaMundoAtiva", false))
		if not presenca_ativa and int(evolucao.get("vitoriasSobreJogadores", 0)) <= 0:
			continue
		if not (criatura.get("posicaoMundo", {}) is Dictionary):
			continue
		resultado.append(criatura.duplicate(true))
	return resultado

## Salva várias posições de uma vez para evitar uma gravação por criatura.
func salvar_posicoes_mundo(atualizacoes: Array) -> bool:
	if atualizacoes.is_empty():
		return true
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	for atualizacao in atualizacoes:
		if not (atualizacao is Dictionary):
			continue
		var id := str(atualizacao.get("id", ""))
		if not criaturas.has(id):
			continue
		var posicao = atualizacao.get("posicaoMundo", {})
		var alvo = atualizacao.get("alvoMundo", {})
		var estado_mundo := str(atualizacao.get("estadoMundo", "vagando"))
		if not ["vagando", "fugindo", "cacando", "buscando_habitat", "defendendo_territorio"].has(estado_mundo):
			return false
		if not (posicao is Dictionary) or not (alvo is Dictionary):
			continue
		var x := float(posicao.get("x", -1.0))
		var y := float(posicao.get("y", -1.0))
		var alvo_x := float(alvo.get("x", -1.0))
		var alvo_y := float(alvo.get("y", -1.0))
		if x < 0.0 or x > 2400.0 or y < 0.0 or y > 1600.0 or alvo_x < 0.0 or alvo_x > 2400.0 or alvo_y < 0.0 or alvo_y > 1600.0:
			return false
		var criatura: Dictionary = criaturas[id]
		criatura["posicaoMundo"] = {"x":x,"y":y}
		criatura["alvoMundo"] = {"x":alvo_x,"y":alvo_y}
		criatura["estadoMundo"] = estado_mundo
		criatura["ultimaAtualizacaoMundoUnix"] = int(Time.get_unix_time_from_system())
		criaturas[id] = criatura
	banco["criaturas"] = criaturas
	return _gravar_banco(banco)

func registrar_descoberta(uid: String, criatura_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return {"ok":false,"erro":"Criatura não encontrada no catálogo."}
	var criatura: Dictionary = criaturas[criatura_id]
	var estatisticas: Dictionary = banco.get("estatisticas", {})
	var dados: Dictionary = estatisticas.get(criatura_id, _estatistica_vazia())
	var descobridores: Array = dados.get("jogadoresQueDescobriram", [])
	if descobridores.has(uid):
		return {"ok":true,"novaDescoberta":false,"criatura":criatura.duplicate(true)}
	descobridores.append(uid)
	dados["jogadoresQueDescobriram"] = descobridores
	dados["totalDescobertas"] = int(dados.get("totalDescobertas", 0)) + 1
	if str(dados.get("primeiroDescobridorUid", "")).is_empty():
		dados["primeiroDescobridorUid"] = uid
		dados["primeiraDescobertaUnix"] = int(Time.get_unix_time_from_system())
	criatura["descobertaGlobal"] = true
	criatura["totalDescobertas"] = int(dados["totalDescobertas"])
	estatisticas[criatura_id] = dados
	criaturas[criatura_id] = criatura
	banco["estatisticas"] = estatisticas
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível salvar a descoberta."}
	return {"ok":true,"novaDescoberta":true,"criatura":criatura.duplicate(true)}

func registrar_derrota(uid: String, criatura_id: String) -> Dictionary:
	if not _uid_valido(uid):
		return {"ok":false,"erro":"Jogador inválido."}
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return {"ok":false,"erro":"Criatura não encontrada no catálogo."}
	var criatura: Dictionary = criaturas[criatura_id]
	var estatisticas: Dictionary = banco.get("estatisticas", {})
	var dados: Dictionary = estatisticas.get(criatura_id, _estatistica_vazia())
	var derrotas: Dictionary = dados.get("derrotasPorJogador", {})
	derrotas[uid] = int(derrotas.get(uid, 0)) + 1
	dados["derrotasPorJogador"] = derrotas
	dados["totalDerrotas"] = int(dados.get("totalDerrotas", 0)) + 1
	if str(dados.get("primeiroDerrotadorUid", "")).is_empty():
		dados["primeiroDerrotadorUid"] = uid
		dados["primeiraDerrotaUnix"] = int(Time.get_unix_time_from_system())
	criatura["totalDerrotas"] = int(dados["totalDerrotas"])
	estatisticas[criatura_id] = dados
	criaturas[criatura_id] = criatura
	banco["estatisticas"] = estatisticas
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível salvar a derrota."}
	return {"ok":true,"totalDerrotas":int(dados["totalDerrotas"])}


## Registra a derrota de um indivíduo com chave idempotente própria.
## Permite retomar uma batalha cooperativa sem duplicar estatísticas globais após reconexão.
func registrar_derrota_individuo(uid: String, criatura_id: String, individuo_id: String) -> Dictionary:
	if not _uid_valido(uid) or criatura_id.is_empty() or criatura_id.length() > 128 or individuo_id.strip_edges().is_empty() or individuo_id.length() > 160:
		return {"ok":false,"erro":"Identificação de derrota individual inválida."}
	var banco := _ler_banco()
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(criatura_id):
		return {"ok":false,"erro":"Criatura não encontrada no catálogo."}
	var criatura: Dictionary = criaturas[criatura_id]
	var estatisticas: Dictionary = banco.get("estatisticas", {})
	var dados: Dictionary = estatisticas.get(criatura_id, _estatistica_vazia())
	var individuos_registrados: Dictionary = dados.get("derrotasPorIndividuo", {})
	if individuos_registrados.has(individuo_id):
		return {"ok":true,"duplicado":true,"totalDerrotas":int(dados.get("totalDerrotas", 0))}
	if individuos_registrados.size() >= 100000:
		return {"ok":false,"erro":"O histórico de indivíduos derrotados atingiu o limite seguro."}
	individuos_registrados[individuo_id] = uid
	var derrotas: Dictionary = dados.get("derrotasPorJogador", {})
	derrotas[uid] = int(derrotas.get(uid, 0)) + 1
	dados["derrotasPorIndividuo"] = individuos_registrados
	dados["derrotasPorJogador"] = derrotas
	dados["totalDerrotas"] = int(dados.get("totalDerrotas", 0)) + 1
	if str(dados.get("primeiroDerrotadorUid", "")).is_empty():
		dados["primeiroDerrotadorUid"] = uid
		dados["primeiraDerrotaUnix"] = int(Time.get_unix_time_from_system())
	criatura["totalDerrotas"] = int(dados["totalDerrotas"])
	estatisticas[criatura_id] = dados
	criaturas[criatura_id] = criatura
	banco["estatisticas"] = estatisticas
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível salvar a derrota individual."}
	return {"ok":true,"duplicado":false,"totalDerrotas":int(dados["totalDerrotas"])}

func obter_estatisticas(criatura_id: String) -> Dictionary:
	var banco := _ler_banco()
	return banco.get("estatisticas", {}).get(criatura_id, {}).duplicate(true)

func _estatistica_vazia() -> Dictionary:
	return {
		"primeiroDescobridorUid":"",
		"primeiraDescobertaUnix":0,
		"primeiroDerrotadorUid":"",
		"primeiraDerrotaUnix":0,
		"jogadoresQueDescobriram":[],
		"derrotasPorJogador":{},
		"derrotasPorIndividuo":{},
		"totalDescobertas":0,
		"totalDerrotas":0
	}

## Snapshot integral do catálogo para persistência mundial. Mantém espécies, evolução e estatísticas.
## O limite respeita o tamanho máximo aceito pelo documento remoto.
func exportar_estado_persistente() -> Dictionary:
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {}
	var snapshot := banco.duplicate(true)
	if not (snapshot.get("individuos", {}) is Dictionary):
		return {}
	if JSON.stringify(snapshot).to_utf8_buffer().size() > 900000:
		push_error("Catálogo global de criaturas excedeu o limite seguro de 900 KB; gravação remota bloqueada.")
		return {}
	return snapshot

## Restaura somente snapshots completos e validados; nunca substitui catálogo por payload parcial.
func importar_estado_persistente(payload: Variant) -> bool:
	if not (payload is Dictionary) or int(payload.get("versao", 0)) != 1:
		return false
	var criaturas = payload.get("criaturas", null)
	var estatisticas = payload.get("estatisticas", null)
	var individuos = payload.get("individuos", {})
	if not (criaturas is Dictionary) or not (estatisticas is Dictionary) or not (individuos is Dictionary):
		return false
	if criaturas.size() > 100000 or estatisticas.size() > 100000 or individuos.size() > 100000:
		return false
	var copia: Dictionary = payload.duplicate(true)
	# Snapshots legados não tinham registros individuais; normaliza para mapa vazio.
	copia["individuos"] = individuos.duplicate(true)
	for id_var in copia.criaturas.keys():
		var id := str(id_var)
		var criatura = copia.criaturas[id_var]
		if not (criatura is Dictionary) or str(criatura.get("id", "")) != id or not validar_criatura(criatura):
			push_error("Catálogo remoto contém criatura inválida: " + id)
			return false
	for individuo_id_var in copia.individuos.keys():
		var individuo_id := str(individuo_id_var)
		if not _validar_registro_individual(individuo_id, copia.individuos[individuo_id_var], copia.criaturas):
			push_error("Snapshot remoto contém indivíduo inválido: " + individuo_id)
			return false
	for id_var in copia.estatisticas.keys():
		var id := str(id_var)
		var dados = copia.estatisticas[id_var]
		if not copia.criaturas.has(id) or not (dados is Dictionary):
			return false
		if not (dados.get("jogadoresQueDescobriram", []) is Array) or not (dados.get("derrotasPorJogador", {}) is Dictionary) or not (dados.get("derrotasPorIndividuo", {}) is Dictionary):
			return false
	copia = _migrar_coordenadas_banco(copia)
	if copia.is_empty() or JSON.stringify(copia).to_utf8_buffer().size() > 900000:
		return false
	return _gravar_banco(copia)

## Importa um documento global e retorna o snapshot efetivamente persistido localmente.
## O servidor usa esse retorno para comparar o catálogo carregado com a revisão D1.
func importar_estado_persistente_e_obter_snapshot(payload: Variant) -> Dictionary:
	if not importar_estado_persistente(payload):
		return {}
	return exportar_estado_persistente()

func _uid_valido(uid: String) -> bool:
	return not uid.is_empty() and uid.length() <= 128 and uid.is_valid_filename()

func _ler_banco() -> Dictionary:
	var backup := caminho_arquivo + ".bak"
	if FileAccess.file_exists(caminho_arquivo):
		var principal := _ler_arquivo(caminho_arquivo)
		if not principal.is_empty():
			return _migrar_coordenadas_banco(principal)
		var copia := _ler_arquivo(backup)
		if not copia.is_empty():
			push_warning("Catálogo de criaturas inválido; usando backup.")
			return _migrar_coordenadas_banco(copia)
		return {}
	if FileAccess.file_exists(backup):
		var copia := _ler_arquivo(backup)
		return _migrar_coordenadas_banco(copia) if not copia.is_empty() else {}
	return {"versao":1,"versaoCoordenadas":SISTEMA_MIGRACAO.VERSAO_COORDENADAS,"criaturas":{},"estatisticas":{},"individuos":{}}

func _migrar_coordenadas_banco(banco: Dictionary) -> Dictionary:
	if int(banco.get("versaoCoordenadas", 0)) >= SISTEMA_MIGRACAO.VERSAO_COORDENADAS:
		return banco
	var criaturas: Dictionary = banco.get("criaturas", {})
	for id in criaturas.keys():
		if not (criaturas[id] is Dictionary):
			return {}
		var migrada := SISTEMA_MIGRACAO.migrar_criatura_legada(criaturas[id])
		if migrada.is_empty():
			return {}
		criaturas[id] = migrada
	banco["criaturas"] = criaturas
	banco["versaoCoordenadas"] = SISTEMA_MIGRACAO.VERSAO_COORDENADAS
	if not _gravar_banco(banco):
		push_error("Migração de coordenadas das criaturas não foi persistida; catálogo bloqueado.")
		return {}
	return banco

func _ler_arquivo(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null or arquivo.get_length() > LIMITE_ARQUIVO:
		return {}
	var dados = JSON.parse_string(arquivo.get_as_text())
	if not (dados is Dictionary) or int(dados.get("versao", 0)) != 1:
		return {}
	if not (dados.get("criaturas", {}) is Dictionary) or not (dados.get("estatisticas", {}) is Dictionary):
		return {}
	return dados

func _gravar_banco(banco: Dictionary) -> bool:
	var diretorio := caminho_arquivo.get_base_dir()
	var caminho_final := ProjectSettings.globalize_path(caminho_arquivo)
	var caminho_backup := ProjectSettings.globalize_path(caminho_arquivo + ".bak")
	var caminho_temporario := caminho_final + ".tmp"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(diretorio)) != OK and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(diretorio)):
		return false
	var arquivo := FileAccess.open(caminho_temporario, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify(banco))
	arquivo.flush()
	var erro := arquivo.get_error()
	arquivo.close()
	if erro != OK:
		return false
	if FileAccess.file_exists(caminho_arquivo):
		if FileAccess.file_exists(caminho_arquivo + ".bak"):
			if DirAccess.remove_absolute(caminho_backup) != OK:
				return false
		if DirAccess.rename_absolute(caminho_final, caminho_backup) != OK:
			return false
	if DirAccess.rename_absolute(caminho_temporario, caminho_final) != OK:
		if not FileAccess.file_exists(caminho_arquivo) and FileAccess.file_exists(caminho_arquivo + ".bak"):
			DirAccess.rename_absolute(caminho_backup, caminho_final)
		return false
	return true
