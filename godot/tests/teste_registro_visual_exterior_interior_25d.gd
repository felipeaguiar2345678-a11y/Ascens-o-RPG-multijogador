extends SceneTree

const REGISTRO = preload("res://scripts/registro_entidades_visuais_25d.gd")
const INTERIOR = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const EXTERIOR = preload("res://scripts/apresentacao_mundo_25d.gd")


func _initialize() -> void:
	var registro = REGISTRO.new()
	var interior = INTERIOR.new()
	interior.estabelecimento_id = "aurelia_ferraria"
	interior.definir_registro_entidades_visuais(registro)
	var ator := Node2D.new()
	var ator_substituto := Node2D.new()

	if not interior._registrar_entidade_visual("jogador:1", ator, {"racaId": "humano"}):
		_falhar("Não registrou o ator local no registro compartilhado.")
		return
	var primeiro: Dictionary = registro.obter_registro("jogador:1")
	if primeiro.get("ambiente_id", "") != "interior:aurelia_ferraria":
		_falhar("O registro não identificou o ambiente interior.")
		return
	var geracao_inicial := int(primeiro.get("geracao", 0))
	if not interior._registrar_entidade_visual("jogador:1", ator, {"racaId": "elfo"}):
		_falhar("Snapshot do mesmo ator no interior falhou.")
		return
	var repetido: Dictionary = registro.obter_registro("jogador:1")
	if int(repetido.get("geracao", 0)) != geracao_inicial:
		_falhar("Snapshot repetido incrementou a geração do ator.")
		return
	if repetido.get("perfil_visual", {}).get("racaId", "") != "elfo":
		_falhar("O perfil visual não foi atualizado no registro compartilhado.")
		return

	if not interior._registrar_entidade_visual("jogador:1", ator_substituto):
		_falhar("A substituição da origem visual falhou.")
		return
	var substituido: Dictionary = registro.obter_registro("jogador:1")
	if int(substituido.get("geracao", 0)) != geracao_inicial + 1:
		_falhar("A substituição não avançou exatamente uma geração.")
		return
	interior._remover_entidade_visual("jogador:1")
	if not registro.obter_registro("jogador:1").is_empty():
		_falhar("A desmontagem não removeu a entrada do interior.")
		return

	print("TESTE DE REGISTRO COMPARTILHADO 2.5D: ambiente, idempotência, troca de origem e remoção aprovados.")
	interior.free()
	ator.free()
	ator_substituto.free()

	# Simula a passagem do mesmo peer pelo interior e o retorno ao exterior.
	var exterior = EXTERIOR.new()
	var ator_exterior := Node2D.new()
	var avatar_interior := Node2D.new()
	if not exterior.registrar_jogador_remoto_2d("42", ator_exterior, {"nome": "Viajante"}):
		_falhar("Não registrou o jogador no exterior antes da transição.")
		return
	var registro_compartilhado = exterior.obter_registro_entidades_visuais_25d()
	var geracao_exterior := int(registro_compartilhado.obter_registro("jogador:42").get("geracao", 0))
	var interior_transicao = INTERIOR.new()
	interior_transicao.estabelecimento_id = "aurelia_biblioteca"
	interior_transicao.definir_registro_entidades_visuais(registro_compartilhado)
	if not interior_transicao._registrar_entidade_visual("jogador:42", avatar_interior):
		_falhar("Não registrou a representação do peer dentro do interior.")
		return
	interior_transicao._remover_entidade_visual("jogador:42")
	exterior.revalidar_registros_exteriores()
	var retorno_remoto: Dictionary = registro_compartilhado.obter_registro("jogador:42")
	if retorno_remoto.is_empty():
		_falhar("A reconciliação não reabriu o registro do mesmo peer.")
		return
	var retorno: Dictionary = registro_compartilhado.obter_registro("jogador:42")
	if int(retorno.get("geracao", 0)) <= geracao_exterior:
		_falhar("O retorno ao exterior reutilizou uma geração visual antiga.")
		return
	if registro_compartilhado.obter_origem("jogador:42") != ator_exterior:
		_falhar("O retorno ao exterior não restaurou a origem autoritativa.")
		return

	var criatura_exterior := Node2D.new()
	var proxy_criatura_interior := Node2D.new()
	if not exterior.registrar_criatura_persistente_2d("teste-criatura", criatura_exterior):
		_falhar("Não registrou a criatura no exterior.")
		return
	var interior_criatura = INTERIOR.new()
	interior_criatura.estabelecimento_id = "aurelia_biblioteca"
	interior_criatura.definir_registro_entidades_visuais(registro_compartilhado)
	if not interior_criatura._registrar_entidade_visual("criatura:teste-criatura", proxy_criatura_interior):
		_falhar("Não registrou o proxy da criatura no ambiente interior.")
		return
	interior_criatura._remover_entidade_visual("criatura:teste-criatura")
	exterior.revalidar_registros_exteriores()
	if registro_compartilhado.obter_origem("criatura:teste-criatura") != criatura_exterior:
		_falhar("A reconciliação não restaurou a criatura no exterior.")
		return

	# O protagonista local também conserva a identidade ao alternar ambientes.
	var protagonista := Node2D.new()
	if not exterior.conectar_ator_jogador_2d(protagonista):
		_falhar("O protagonista local não foi registrado no exterior.")
		return
	var id_local := "jogador:" + str(exterior.multiplayer.get_unique_id())
	var geracao_local_exterior := int(registro_compartilhado.obter_registro(id_local).get("geracao", 0))
	var interior_local = INTERIOR.new()
	interior_local.estabelecimento_id = "aurelia_estalagem"
	interior_local.definir_registro_entidades_visuais(registro_compartilhado)
	if not interior_local._registrar_entidade_visual(id_local, protagonista):
		_falhar("O mesmo protagonista não foi ligado ao ambiente interior.")
		return
	interior_local._remover_entidade_visual(id_local)
	if not exterior.conectar_ator_jogador_2d(protagonista):
		_falhar("O protagonista não foi reconectado ao exterior.")
		return
	var registro_local_retorno: Dictionary = registro_compartilhado.obter_registro(id_local)
	if int(registro_local_retorno.get("geracao", 0)) <= geracao_local_exterior:
		_falhar("A identidade local reutilizou a geração anterior à transição.")
		return
	if registro_compartilhado.obter_origem(id_local) != protagonista:
		_falhar("O protagonista não manteve o mesmo ator autoritativo após a transição.")
		return

	print("TESTE DE REGISTRO COMPARTILHADO 2.5D: peer remoto, protagonista local, ambiente, idempotência, retorno e remoção aprovados.")
	interior_criatura.free()
	interior_local.free()
	interior_transicao.free()
	exterior.free()
	interior.free()
	ator_exterior.free()
	avatar_interior.free()
	criatura_exterior.free()
	proxy_criatura_interior.free()
	protagonista.free()
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE REGISTRO COMPARTILHADO 2.5D: " + mensagem)
	quit(1)
