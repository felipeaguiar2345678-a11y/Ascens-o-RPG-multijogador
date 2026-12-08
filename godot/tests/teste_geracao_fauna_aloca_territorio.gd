extends SceneTree

const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const RepositorioGrupos = preload("res://scripts/repositorio_grupos_criaturas_servidor.gd")
const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var sufixo := str(Time.get_ticks_usec())
	var repositorio_criaturas = RepositorioCriaturas.new("user://teste_fauna_territorio_especies_" + sufixo + ".json")
	var caminho_grupos := "user://teste_fauna_territorio_grupos_" + sufixo + ".json"
	var repositorio_grupos = RepositorioGrupos.new(caminho_grupos, repositorio_criaturas)
	var posicao_referencia := Vector2(400.0, 700.0)
	var contexto := Ambientes.obter_contexto(posicao_referencia)
	if contexto.is_empty() or str(contexto.get("terreno", "")) == "urbano":
		_falhar("O ponto de referência não é um habitat natural válido.")
		return
	var criatura := {
		"id":"fauna_descoberta_" + sufixo,
		"nome":"Fera da Nova Clareira",
		"descricao":"Espécie criada após a descoberta de um habitat.",
		"rank":"E","raridade":"comum","nivel":4,
		"vidaMaxima":100,"ataque":12,"defesa":6,"manaMaxima":0,
		"agilidade":10,"poderMagico":0,"experienciaBase":8,"perigo":20,
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"habilidades":[],"chefe":false,
		"tabelaDrops":[
			{"itemId":"osso_fauna_teste","categoria":"material","familiaMaterialId":"osso","parteCorporal":"ossos","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},
			{"itemId":"couro_fauna_teste","categoria":"material","familiaMaterialId":"couro","parteCorporal":"pele","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},
			{"itemId":"presa_fauna_teste","categoria":"material","familiaMaterialId":"presa","parteCorporal":"presas","raridade":"comum","chance":0.2,"quantidadeMinima":1,"quantidadeMaxima":1}
		],
		"anatomia":{"partesCorporais":["ossos","pele","presas"]},
		"ecologia":{
			"papelEcologico":"herbivoro","dieta":"vegetais",
			"populacao":{"quantidadeInicial":4,"minima":2,"maxima":8,"nascimentosPorDia":1.0,"mortesPorDia":0.2},
			"territorio":{}
		}
	}
	var registrado: Dictionary = repositorio_criaturas.registrar_criatura_gerada(criatura)
	if not bool(registrado.get("ok", false)):
		_falhar("A espécie gerada não entrou no catálogo: " + str(registrado.get("erro", "")))
		return
	var antes: Dictionary = repositorio_criaturas.obter_criatura(str(criatura["id"]))
	if not antes.get("ecologia", {}).get("territorio", {}).is_empty():
		_falhar("A ficha de teste deveria chegar sem território atribuído pela IA.")
		return
	var alocacao: Dictionary = Alocador.alocar_territorios(repositorio_criaturas, repositorio_grupos, 64)
	if not bool(alocacao.get("ok", false)) or int(alocacao.get("atribuídos", 0)) != 1:
		_falhar("O servidor não atribuiu território à espécie gerada: " + str(alocacao.get("erro", alocacao.get("semEspaco", []))))
		return
	var depois: Dictionary = repositorio_criaturas.obter_criatura(str(criatura["id"]))
	var territorio: Dictionary = depois.get("ecologia", {}).get("territorio", {})
	var centro: Dictionary = territorio.get("centro", {})
	if territorio.is_empty() or str(territorio.get("grupoId", "")).is_empty():
		_falhar("O território ecológico não foi persistido na ficha gerada.")
		return
	var centro_posicao := Vector2(float(centro.get("x", -1.0)), float(centro.get("y", -1.0)))
	if not Alocador.validar_candidato(depois, centro_posicao, float(territorio.get("raio", 0.0))):
		_falhar("O território alocado não corresponde ao bioma/habitat real.")
		return
	var grupo: Dictionary = repositorio_grupos.criar_grupo_para_criatura(str(criatura["id"]), 12345, 24)
	if not bool(grupo.get("ok", false)):
		_falhar("A espécie com território válido não formou grupo selvagem: " + str(grupo.get("erro", "")))
		return
	var dados_grupo: Dictionary = grupo.get("grupo", {})
	if str(dados_grupo.get("grupoId", "")) != str(territorio.get("grupoId", "")) or dados_grupo.get("individuos", []).size() != 4:
		_falhar("O grupo não preservou ID, território ou população inicial da espécie.")
		return
	for individuo in dados_grupo.get("individuos", []):
		var posicao_individuo: Dictionary = individuo.get("posicaoMundo", {})
		var ponto_individuo := Vector2(float(posicao_individuo.get("x", -1.0)), float(posicao_individuo.get("y", -1.0)))
		if not Ambientes.contexto_corresponde_a_especie(Ambientes.obter_contexto(ponto_individuo), depois):
			_falhar("Um indivíduo inicial nasceu fora do ecossistema/bioma/habitat declarado.")
			return
	print("OK: espécie gerada após a exploração recebeu território ativo, grupo selvagem e indivíduos posicionados em habitat compatível.")
	for caminho: String in ["user://teste_fauna_territorio_especies_" + sufixo + ".json", caminho_grupos]:
		for extensao: String in ["", ".bak", ".tmp"]:
			var arquivo: String = caminho + extensao
			if FileAccess.file_exists(arquivo):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE FAUNA E TERRITÓRIO: " + mensagem)
	quit(1)
