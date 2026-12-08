extends RefCounted
## Catálogo global de criaturas fornecidas pela geração confiável do servidor.
## Não contém inimigos predefinidos nem gera criaturas artificiais.
const CAMINHO_PADRAO := "user://dados/criaturas_online.json"
const LIMITE_ARQUIVO := 32 * 1024 * 1024
const SISTEMA_EVOLUCAO = preload("res://scripts/sistema_evolucao_criaturas.gd")
const SISTEMA_ECOLOGIA = preload("res://scripts/sistema_ecologia_criaturas.gd")
const SISTEMA_ECOLOGIA_FAMILIAS = preload("res://scripts/sistema_ecologia_familias_criaturas.gd")
const SISTEMA_MIGRACAO = preload("res://scripts/sistema_migracao_coordenadas.gd")
const SISTEMA_SERPENTE_MUNDO = preload("res://scripts/sistema_serpente_mundo.gd")
const SISTEMA_AMBIENTES_MUNDO = preload("res://scripts/sistema_ambientes_mundo.gd")
const GEOMETRIA_MUNDO = preload("res://scripts/sistema_geometria_mundo.gd")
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
	if not _validar_habilidades_criatura(d, habilidades):
		return false
	if not (tabela_drops is Array) or tabela_drops.size() > 200:
		return false
	var SistemaDrops = preload("res://scripts/sistema_drops.gd")
	if not SistemaDrops.validar_tabela_criatura(tabela_drops):
		return false
	# Defesa em profundidade: o catálogo Godot também aplica o teto de raridade
	# de materiais por rank, mesmo que a resposta tenha vindo de uma fonte remota.
	var indice_rank := RANKS.find(rank)
	var indice_raridade_maxima := mini(indice_rank, 6) # SS/SSS: mundo -> divino.
	for drop_rank in tabela_drops:
		if str(drop_rank.get("categoria", "material")).to_lower() != "material":
			continue
		var indice_raridade_drop := RARIDADES.find(str(drop_rank.get("raridade", "comum")).to_lower())
		if indice_raridade_drop < 0 or indice_raridade_drop > indice_raridade_maxima:
			return false
	# Novos registros com anatomia explícita precisam provar que cada material
	# vem de uma parte real da espécie. Registros antigos sem anatomia continuam legíveis.
	if d.has("anatomia"):
		var anatomia: Variant = d.get("anatomia")
		if not (anatomia is Dictionary):
			return false
		var partes: Variant = anatomia.get("partesCorporais", null)
		if not (partes is Array) or partes.size() < 2 or partes.size() > 24:
			return false
		var partes_validas := {}
		for parte_var in partes:
			var parte := str(parte_var)
			if not SistemaDrops.PARTES_CORPORAIS.has(parte) or partes_validas.has(parte):
				return false
			partes_validas[parte] = true
		for drop in tabela_drops:
			var categoria_drop := str(drop.get("categoria", "material")).to_lower()
			var parte_drop := str(drop.get("parteCorporal", ""))
			if categoria_drop == "material":
				var familia_drop := str(drop.get("familiaMaterialId", ""))
				if parte_drop.is_empty() or not partes_validas.has(parte_drop) or not SistemaDrops.familia_compativel_com_parte(familia_drop, parte_drop):
					return false
			elif not parte_drop.is_empty():
				return false
	for campo_visual in ["imagemId", "iconePath", "detalhePath"]:
		var valor := str(d.get(campo_visual, ""))
		if valor.length() > 512:
			return false
	if d.has("chefe") and not (d["chefe"] is bool):
		return false
	if not SISTEMA_ECOLOGIA.validar_ecologia(d.get("ecologia", null), id):
		return false
	# Espécies novas precisam validar também o vínculo família -> anatomia -> materiais.
	# Registros legados sem famíliaVisualId continuam compatíveis.
	if d.has("familiaVisualId") and not SISTEMA_ECOLOGIA_FAMILIAS.validar_perfil_familia(d):
		return false
	return true

## Valida metadados estruturados sem quebrar espécies antigas que só possuem id/nome.
## Quando a espécie declara anatomia, toda parte usada pela habilidade deve existir nela.
func _validar_habilidades_criatura(criatura: Dictionary, habilidades: Array) -> bool:
	var anatomia_bruta: Variant = criatura.get("anatomia", {})
	if criatura.has("anatomia") and not (anatomia_bruta is Dictionary):
		return false
	var partes_validas: Dictionary = {}
	if anatomia_bruta is Dictionary:
		var partes_brutas: Variant = anatomia_bruta.get("partesCorporais", [])
		if not (partes_brutas is Array):
			return false
		for parte in partes_brutas:
			partes_validas[str(parte)] = true
	var ids: Dictionary = {}
	var alcances := ["contato", "curto", "linha", "area", "salto", "mergulho", "projetil", "controle_espaco"]
	for habilidade in habilidades:
		if not (habilidade is Dictionary):
			return false
		var id := str(habilidade.get("id", "")).strip_edges()
		if id.is_empty() or id.length() > 96 or not id.is_valid_filename() or ids.has(id):
			return false
		ids[id] = true
		for campo_texto in ["animacaoId", "perfilImpacto", "prioridadeComportamental"]:
			if habilidade.has(campo_texto):
				var valor := str(habilidade.get(campo_texto, "")).strip_edges()
				if valor.is_empty() or valor.length() > 96:
					return false
		if habilidade.has("tipoAlcance"):
			var alcance := str(habilidade.get("tipoAlcance", "")).to_lower()
			if not alcances.has(alcance):
				return false
		if habilidade.has("parteAtaque"):
			var parte_ataque := str(habilidade.get("parteAtaque", "")).strip_edges()
			if parte_ataque.is_empty() or (criatura.has("anatomia") and not partes_validas.has(parte_ataque)):
				return false
		if habilidade.has("partesNecessarias"):
			var requisitos: Variant = habilidade.get("partesNecessarias")
			if not (requisitos is Array) or requisitos.size() > 8:
				return false
			var requisitos_vistos: Dictionary = {}
			for requisito in requisitos:
				var parte := str(requisito).strip_edges()
				if parte.is_empty() or requisitos_vistos.has(parte):
					return false
				if criatura.has("anatomia") and not partes_validas.has(parte):
					return false
				requisitos_vistos[parte] = true
		for campo_numerico in ["tempoPreparacao", "custoVigor", "recuperacao"]:
			if habilidade.has(campo_numerico):
				var valor_bruto: Variant = habilidade.get(campo_numerico)
				if not (valor_bruto is int or valor_bruto is float):
					return false
				var valor := float(valor_bruto)
				if not is_finite(valor) or valor < 0.0 or valor > 100000.0:
					return false
		if habilidade.has("estadosPermitidos"):
			var estados: Variant = habilidade.get("estadosPermitidos")
			if not (estados is Array) or estados.size() > 12:
				return false
			for estado in estados:
				var estado_id := str(estado).strip_edges()
				if estado_id.is_empty() or estado_id.length() > 64:
					return false
	return true

## Valida o centro e o perímetro do território contra a geografia jogável atual.
## Água pode ocupar lago/rio dentro de terra ativa ou mar navegável; terra exige continente ativo.
## A amostragem evita aprovar territórios cujo centro é correto, mas cuja borda invade outro bioma.
static func validar_territorio_ecologico_no_mundo(centro: Vector2, raio: float, especie: Dictionary) -> bool:
	if not is_finite(raio) or raio < 20.0 or raio > 180.0 or especie.is_empty():
		return false
	var amostras: Array[Vector2] = [centro]
	for indice in range(16):
		var angulo := TAU * float(indice) / 16.0
		amostras.append(centro + Vector2(cos(angulo), sin(angulo)) * raio)
	for ponto in amostras:
		var contexto: Dictionary = SISTEMA_AMBIENTES_MUNDO.obter_contexto(ponto)
		if contexto.is_empty() or GEOMETRIA_MUNDO.posicao_em_terra_reservada(ponto):
			return false
		var agua := bool(contexto.get("agua", false))
		var em_terra_ativa := GEOMETRIA_MUNDO.posicao_na_mini_versao(ponto)
		var no_mar_navegavel := GEOMETRIA_MUNDO.posicao_no_mar_navegavel_mini_versao(ponto)
		if agua:
			if not em_terra_ativa and not no_mar_navegavel:
				return false
		elif not em_terra_ativa:
			return false
		if not SISTEMA_AMBIENTES_MUNDO.contexto_corresponde_a_especie(contexto, especie):
			return false
	return true

## Atualiza apenas o território atribuído pelo servidor; a IA nunca escolhe coordenadas.
func atribuir_territorio_ecologico(id: String, territorio: Dictionary) -> Dictionary:
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {"ok":false,"erro":"Catálogo inválido; território não foi alterado."}
	var criaturas: Dictionary = banco.get("criaturas", {})
	if not criaturas.has(id):
		return {"ok":false,"erro":"Espécie não encontrada."}
	var criatura: Dictionary = criaturas[id].duplicate(true)
	var ecologia: Dictionary = criatura.get("ecologia", {}).duplicate(true)
	var atual: Dictionary = ecologia.get("territorio", {})
	if not atual.is_empty():
		return {"ok":true,"duplicado":true,"criatura":criatura}
	if not SISTEMA_ECOLOGIA.validar_ecologia(ecologia, id):
		return {"ok":false,"erro":"Ecologia da espécie é inválida."}
	var novo := territorio.duplicate(true)
	if not (novo.get("centro", {}) is Dictionary):
		return {"ok":false,"erro":"Centro do território inválido."}
	var centro: Dictionary = novo.get("centro", {})
	var x := float(centro.get("x", -1.0))
	var y := float(centro.get("y", -1.0))
	var raio := float(novo.get("raio", 0.0))
	if not is_finite(x) or not is_finite(y) or not is_finite(raio) or x < 0.0 or x > 2400.0 or y < 0.0 or y > 2400.0 or raio < 20.0 or raio > 180.0:
		return {"ok":false,"erro":"Território fora dos limites permitidos."}
	if not validar_territorio_ecologico_no_mundo(Vector2(x, y), raio, criatura):
		return {"ok":false,"erro":"O território não corresponde à ecologia ou atravessa área reservada/inacessível do mundo."}
	novo["grupoId"] = str(novo.get("grupoId", "fauna_" + id)).strip_edges()
	if novo["grupoId"].is_empty() or novo["grupoId"].length() > 160:
		return {"ok":false,"erro":"ID do grupo inválido."}
	ecologia["territorio"] = novo
	criatura["ecologia"] = ecologia
	if not validar_criatura(criatura):
		return {"ok":false,"erro":"A espécie ficou inválida após atribuir o território."}
	criaturas[id] = criatura
	banco["criaturas"] = criaturas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Falha ao persistir o território."}
	return {"ok":true,"criatura":criatura.duplicate(true)}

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

## Reconstrói relações alimentares usando apenas espécies já persistidas.
## O resultado é salvo em lote no catálogo e depois sincronizado pelo servidor com D1.
func reconstruir_relacoes_alimentares() -> Dictionary:
	var banco := _ler_banco()
	if banco.is_empty() and FileAccess.file_exists(caminho_arquivo):
		return {"ok":false,"erro":"Catálogo inválido; rede alimentar não foi alterada."}
	var criaturas: Dictionary = banco.get("criaturas", {})
	var catalogo: Array = []
	for criatura in criaturas.values():
		catalogo.append(criatura.duplicate(true))
	var resultado := SISTEMA_ECOLOGIA.construir_rede_alimentar(catalogo)
	if not bool(resultado.get("ok", false)):
		return resultado
	var atualizadas: Array = resultado.get("criaturas", [])
	var novas: Dictionary = {}
	var alterou := false
	for criatura in atualizadas:
		var id := str(criatura.get("id", ""))
		if id.is_empty() or not validar_criatura(criatura):
			return {"ok":false,"erro":"A rede alimentar produziu uma espécie inválida: " + id}
		var anterior: Dictionary = criaturas.get(id, {})
		if JSON.stringify(anterior.get("ecologia", {})) != JSON.stringify(criatura.get("ecologia", {})):
			alterou = true
		novas[id] = criatura
	if not alterou:
		return {"ok":true,"alterou":false,"relacoesCriadas":int(resultado.get("relacoesCriadas", 0)),"fontesCriadas":int(resultado.get("fontesCriadas", 0))}
	banco["criaturas"] = novas
	if not _gravar_banco(banco):
		return {"ok":false,"erro":"Não foi possível persistir a rede alimentar."}
	return {"ok":true,"alterou":true,"relacoesCriadas":int(resultado.get("relacoesCriadas", 0)),"fontesCriadas":int(resultado.get("fontesCriadas", 0))}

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
	if not (criaturas is Dictionary) or not (estatisticas is Dictionary):
		return false
	if criaturas.size() > 100000 or estatisticas.size() > 100000:
		return false
	var copia: Dictionary = payload.duplicate(true)
	for id_var in copia.criaturas.keys():
		var id := str(id_var)
		var criatura = copia.criaturas[id_var]
		if not (criatura is Dictionary) or str(criatura.get("id", "")) != id or not validar_criatura(criatura):
			push_warning("Catálogo remoto rejeitado por conter criatura inválida: " + id)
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
	return {"versao":1,"versaoCoordenadas":SISTEMA_MIGRACAO.VERSAO_COORDENADAS,"criaturas":{},"estatisticas":{}}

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
