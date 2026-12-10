extends SceneTree

const Repositorio = preload("res://scripts/repositorio_criaturas_servidor.gd")

func _initialize() -> void:
	var caminho := "user://teste_presenca_criatura_mundo.json"
	_limpar(caminho)
	var repositorio = Repositorio.new(caminho)
	var criatura := {
		"id":"criatura_spawn_ia_teste",
		"nome":"Rastejante de Teste",
		"descricao":"Espécie gerada usada para validar aparição e remoção no mapa.",
		"rank":"E","raridade":"comum","nivel":1,
		"vidaMaxima":80,"ataque":8,"defesa":4,"manaMaxima":0,
		"agilidade":7,"poderMagico":0,"experienciaBase":4,"perigo":5,
		"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta",
		"habilidades":[],"tabelaDrops":[{"itemId":"material_tecido_teste","categoria":"material","familiaMaterialId":"tecido","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},{"itemId":"material_osso_teste","categoria":"material","familiaMaterialId":"osso","raridade":"comum","chance":0.25,"quantidadeMinima":1,"quantidadeMaxima":1},{"itemId":"material_essencia_teste","categoria":"material","familiaMaterialId":"essencia_arcana","raridade":"comum","chance":0.1,"quantidadeMinima":1,"quantidadeMaxima":1}],"chefe":false
	}
	var registro := repositorio.registrar_criatura_gerada(criatura)
	if not bool(registro.get("ok", false)):
		var preparada: Dictionary = Repositorio.SISTEMA_SERPENTE_MUNDO.preparar_criatura_gerada(criatura)
		var SistemaDrops = preload("res://scripts/sistema_drops.gd")
		var detalhes := "validacao=" + str(repositorio.validar_criatura(preparada)) + ", drops=" + str(SistemaDrops.validar_tabela_criatura(preparada.get("tabelaDrops", []))) + ", ecologia=" + str(Repositorio.SISTEMA_ECOLOGIA.validar_ecologia(preparada.get("ecologia", null), str(preparada.get("id", "")))) + ", raridade=" + str(preparada.get("raridade", "")) + ", rank=" + str(preparada.get("rank", ""))
		_falhar("Não registrou a espécie gerada: " + str(registro.get("erro", "")) + " | " + detalhes)
		return

	# A criatura precisa aparecer no mapa antes de acumular vitórias sobre jogadores.
	var aparicao := repositorio.registrar_aparicao_mundo("criatura_spawn_ia_teste", Vector2(620.0, 720.0))
	if not bool(aparicao.get("ok", false)):
		_falhar("Não registrou a primeira aparição: " + str(aparicao.get("erro", "")))
		return
	var persistidas := repositorio.listar_criaturas_persistentes()
	if persistidas.size() != 1:
		_falhar("A aparição recém-gerada não entrou no snapshot visual.")
		return
	var posicao: Dictionary = persistidas[0].get("posicaoMundo", {})
	if not is_equal_approx(float(posicao.get("x", -1.0)), 620.0) or not is_equal_approx(float(posicao.get("y", -1.0)), 720.0):
		_falhar("A posição inicial da criatura não foi preservada.")
		return

	# Atualizações válidas substituem a posição; coordenadas fora do mundo são rejeitadas
	# sem apagar nem deslocar a última aparição confirmada.
	var atualizacao := repositorio.registrar_aparicao_mundo("criatura_spawn_ia_teste", Vector2(700.0, 810.0))
	if not bool(atualizacao.get("ok", false)):
		_falhar("Não atualizou uma aparição já existente.")
		return
	var habitat_incorreto := repositorio.registrar_aparicao_mundo("criatura_spawn_ia_teste", Vector2(1200.0, 1520.0))
	if bool(habitat_incorreto.get("ok", false)):
		_falhar("Aceitou a espécie da floresta em uma planície de outro ecossistema.")
		return
	var fora_do_mundo := repositorio.registrar_aparicao_mundo("criatura_spawn_ia_teste", Vector2(2401.0, 810.0))
	if bool(fora_do_mundo.get("ok", false)):
		_falhar("Aceitou uma aparição fora dos limites horizontais do mundo.")
		return
	var fora_vertical := repositorio.registrar_aparicao_mundo("criatura_spawn_ia_teste", Vector2(700.0, 1601.0))
	if bool(fora_vertical.get("ok", false)):
		_falhar("Aceitou uma aparição fora dos limites verticais do mundo.")
		return
	persistidas = repositorio.listar_criaturas_persistentes()
	posicao = persistidas[0].get("posicaoMundo", {})
	if not is_equal_approx(float(posicao.get("x", -1.0)), 700.0) or not is_equal_approx(float(posicao.get("y", -1.0)), 810.0):
		_falhar("Uma coordenada inválida alterou a última posição confirmada.")
		return

	if not repositorio.remover_presenca_mundo("criatura_spawn_ia_teste"):
		_falhar("Não removeu a presença da criatura derrotada.")
		return
	if not repositorio.listar_criaturas_persistentes().is_empty():
		_falhar("A criatura derrotada continuou aparecendo no snapshot do mapa.")
		return

	# Sobreviver a uma derrota de jogador continua tornando a criatura persistente.
	var sobrevivente := repositorio.registrar_vitoria_sobre_jogador(
		"uid_teste", "criatura_spawn_ia_teste", Vector2(630.0, 725.0)
	)
	if not bool(sobrevivente.get("ok", false)) or repositorio.listar_criaturas_persistentes().size() != 1:
		_falhar("A persistência de uma criatura que derrotou um jogador foi quebrada.")
		return

	_limpar(caminho)
	print("TESTE DE APARIÇÃO DE CRIATURA GERADA NO MUNDO: aprovado.")
	quit(0)

func _limpar(caminho: String) -> void:
	for sufixo in ["", ".bak", ".tmp"]:
		var destino: String = caminho + sufixo
		if FileAccess.file_exists(destino):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(destino))

func _falhar(mensagem: String) -> void:
	_falhar_limpeza()
	push_error("TESTE DE APARIÇÃO DE CRIATURA GERADA NO MUNDO: " + mensagem)
	quit(1)

func _falhar_limpeza() -> void:
	_limpar("user://teste_presenca_criatura_mundo.json")
