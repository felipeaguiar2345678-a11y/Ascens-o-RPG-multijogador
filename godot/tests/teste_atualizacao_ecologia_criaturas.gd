extends SceneTree

const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const TerritoriosFauna = preload("res://scripts/sistema_territorios_fauna.gd")

func _initialize() -> void:
	var sufixo := str(Time.get_ticks_usec())
	var repositorio = RepositorioCriaturas.new("user://teste_atualizacao_ecologia_" + sufixo + ".json")
	var criatura := {
		"id":"especie_historico_teste",
		"nome":"Sentinela Antiga",
		"descricao":"Espécie de teste para preservar estatísticas históricas.",
		"rank":"C","raridade":"incomum","nivel":14,
		"vidaMaxima":280,"ataque":36,"defesa":22,"manaMaxima":24,
		"agilidade":30,"poderMagico":7,"experienciaBase":45,"perigo":20,
		"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta",
		"habilidades":[{"id":"golpe_raiz","nome":"Golpe de Raiz"}],
		"tabelaDrops":[{"itemId":"fibra_antiga","raridade":"comum","chance":0.4}],
		"chefe":false
	}
	var registro: Dictionary = repositorio.registrar_criatura_gerada(criatura)
	if not bool(registro.get("ok", false)):
		_falhar("Não conseguiu registrar espécie de teste.")
		return
	var descoberta: Dictionary = repositorio.registrar_descoberta("uid_historico_teste", "especie_historico_teste")
	var derrota: Dictionary = repositorio.registrar_derrota("uid_historico_teste", "especie_historico_teste")
	if not bool(descoberta.get("ok", false)) or not bool(derrota.get("ok", false)):
		_falhar("Não conseguiu registrar descoberta e derrota antes da atualização.")
		return
	var antes: Dictionary = repositorio.obter_criatura("especie_historico_teste")
	var estatisticas_antes: Dictionary = repositorio.obter_estatisticas("especie_historico_teste")
	var preparada := TerritoriosFauna.preparar_especie_para_fauna(antes)
	var ecologia: Dictionary = preparada.get("ecologia", {})
	if ecologia.is_empty():
		_falhar("Não conseguiu construir a ecologia padrão.")
		return
	var atualizacao: Dictionary = repositorio.atualizar_ecologia_criatura("especie_historico_teste", ecologia)
	if not bool(atualizacao.get("ok", false)):
		_falhar("Não conseguiu complementar ecologia: " + str(atualizacao.get("erro", "")))
		return
	var depois: Dictionary = repositorio.obter_criatura("especie_historico_teste")
	var estatisticas_depois: Dictionary = repositorio.obter_estatisticas("especie_historico_teste")
	for campo in ["id", "nome", "descricao", "rank", "nivel", "vidaMaxima", "ataque", "defesa", "manaMaxima", "agilidade", "poderMagico", "experienciaBase", "perigo", "ecossistemaId", "bioma", "habitat", "habilidades", "tabelaDrops", "descobertaGlobal", "totalDescobertas", "totalDerrotas"]:
		if depois.get(campo) != antes.get(campo):
			_falhar("A atualização ecológica alterou o campo histórico ou de identidade: " + campo)
			return
	if not bool(depois.get("descobertaGlobal", false)) or int(depois.get("totalDescobertas", 0)) != 1 or int(depois.get("totalDerrotas", 0)) != 1:
		_falhar("Os contadores de descoberta e derrota não foram preservados.")
		return
	for campo in ["primeiroDescobridorUid", "primeiraDescobertaUnix", "primeiroDerrotadorUid", "primeiraDerrotaUnix", "jogadoresQueDescobriram", "derrotasPorJogador"]:
		if estatisticas_depois.get(campo) != estatisticas_antes.get(campo):
			_falhar("O documento de estatísticas foi alterado durante a complementação: " + campo)
			return
	var invalida := ecologia.duplicate(true)
	invalida["populacao"] = {"quantidadeInicial":40,"minima":2,"maxima":10,"nascimentosPorDia":0.1,"mortesPorDia":0.02}
	if bool(repositorio.atualizar_ecologia_criatura("especie_historico_teste", invalida).get("ok", false)):
		_falhar("Aceitou uma população inicial acima da capacidade.")
		return
	print("TESTE DE ATUALIZAÇÃO ECOLÓGICA: histórico de descobertas e derrotas preservado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE ATUALIZAÇÃO ECOLÓGICA: " + mensagem)
	quit(1)
