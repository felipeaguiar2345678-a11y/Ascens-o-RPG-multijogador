extends CanvasLayer
## Camada de renderização do mundo 2.5D, acima do canvas antigo e abaixo do HUD.
## Começa oculta: não cobre o mapa principal nem altera a simulação até ativação explícita.

const CAMINHO_PILOTO_25D := "res://scenes/prototipo_clareira_25d.tscn"
const REGISTRO_ENTIDADES = preload("res://scripts/registro_entidades_visuais_25d.gd")

@export var resolucao_viewport := Vector2i(1280, 720)
@export var iniciar_oculta := true

var viewport_mundo: SubViewport
var piloto: Node3D
var _ator_autoritativo: Node2D
var _jogadores_remotos_pendentes: Dictionary = {}
var _criaturas_persistentes_pendentes: Dictionary = {}
var _contexto_visual_pendente: Dictionary = {}
var _tem_contexto_visual_pendente := false
var _registro_entidades_visuais = REGISTRO_ENTIDADES.new()
var _geracoes_entidades_visuais: Dictionary = {}


func _ready() -> void:
	name = "ApresentacaoMundo25D"
	layer = 1
	visible = not iniciar_oculta
	var container := SubViewportContainer.new()
	container.name = "ContainerVisual25D"
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	add_child(container)

	viewport_mundo = SubViewport.new()
	viewport_mundo.name = "ViewportMundo25D"
	viewport_mundo.size = Vector2i(maxi(640, resolucao_viewport.x), maxi(360, resolucao_viewport.y))
	viewport_mundo.transparent_bg = false
	viewport_mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	container.add_child(viewport_mundo)

	if visible and not _criar_piloto():
		visible = false
		_aplicar_estado_visual(false)


func _process(_delta: float) -> void:
	# A camada pode permanecer oculta até a ativação; descarte referências
	# inválidas mesmo nesse período, antes de tentar registrar os atores.
	for id_remoto in _jogadores_remotos_pendentes.keys():
		var registro: Dictionary = _jogadores_remotos_pendentes[id_remoto]
		var origem_objeto: Object = instance_from_id(int(registro.get("origem_id", 0)))
		if not is_instance_valid(origem_objeto) or not (origem_objeto is Node2D):
			_registro_entidades_visuais.remover("jogador:" + str(id_remoto), int(registro.get("geracao", 0)))
			_jogadores_remotos_pendentes.erase(id_remoto)
	for id_criatura in _criaturas_persistentes_pendentes.keys():
		var registro_criatura: Dictionary = _criaturas_persistentes_pendentes[id_criatura]
		var origem_criatura: Object = instance_from_id(int(registro_criatura.get("origem_id", 0)))
		if not is_instance_valid(origem_criatura) or not (origem_criatura is Node2D):
			_registro_entidades_visuais.remover("criatura:" + str(id_criatura), int(registro_criatura.get("geracao", 0)))
			_criaturas_persistentes_pendentes.erase(id_criatura)
	_registro_entidades_visuais.limpar_invalidos()


func _criar_piloto() -> bool:
	if is_instance_valid(piloto):
		return true
	if not is_instance_valid(viewport_mundo):
		return false
	var cena_piloto := load(CAMINHO_PILOTO_25D) as PackedScene
	if cena_piloto == null:
		push_error("A cena do piloto 2.5D não pôde ser carregada.")
		return false
	var nova_instancia := cena_piloto.instantiate() as Node3D
	if nova_instancia == null:
		push_error("A apresentação 2.5D não conseguiu instanciar o piloto Node3D.")
		return false
	viewport_mundo.add_child(nova_instancia)
	# Não permitir que uma camada opaca cubra o mapa 2D se a cena não
	# disponibilizar sua câmera. A ativação só é confirmada após validar renderização.
	if viewport_mundo.get_camera_3d() == null:
		nova_instancia.queue_free()
		push_error("A apresentação 2.5D não possui câmera ativa; mantendo o mapa 2D.")
		return false
	piloto = nova_instancia
	if _tem_contexto_visual_pendente:
		piloto.call("atualizar_contexto_visual", _contexto_visual_pendente)
	_aplicar_estado_visual(visible)
	if is_instance_valid(_ator_autoritativo):
		if not conectar_ator_jogador_2d(_ator_autoritativo):
			push_error("Não foi possível conectar o personagem autoritativo à apresentação 2.5D.")
	for id in _jogadores_remotos_pendentes.keys():
		var registro: Dictionary = _jogadores_remotos_pendentes[id]
		var origem_objeto: Object = instance_from_id(int(registro.get("origem_id", 0)))
		if is_instance_valid(origem_objeto) and origem_objeto is Node2D:
			piloto.call("registrar_jogador_remoto_2d", str(id), origem_objeto, registro.get("perfil", {}))
		else:
			_registro_entidades_visuais.remover("jogador:" + str(id), int(registro.get("geracao", 0)))
			_jogadores_remotos_pendentes.erase(id)
	for id in _criaturas_persistentes_pendentes.keys():
		var registro_criatura: Dictionary = _criaturas_persistentes_pendentes[id]
		var origem_objeto: Object = instance_from_id(int(registro_criatura.get("origem_id", 0)))
		if is_instance_valid(origem_objeto) and origem_objeto is Node2D:
			piloto.call("registrar_criatura_persistente_2d", str(id), origem_objeto)
		else:
			_registro_entidades_visuais.remover("criatura:" + str(id), int(registro_criatura.get("geracao", 0)))
			_criaturas_persistentes_pendentes.erase(id)
	return true

## Compartilha o mesmo registro de identidade entre exterior e interiores.
func obter_registro_entidades_visuais_25d():
	return _registro_entidades_visuais


func conectar_ator_jogador_2d(ator: Node2D) -> bool:
	if not is_instance_valid(ator):
		return false
	_ator_autoritativo = ator
	var multiplayer_api := get_multiplayer()
	var peer_id := multiplayer_api.get_unique_id() if is_instance_valid(multiplayer_api) else ator.get_multiplayer_authority()
	if peer_id <= 0:
		return false
	var id_visual := "jogador:" + str(peer_id)
	var registro_atual: Dictionary = _registro_entidades_visuais.obter_registro(id_visual)
	if _registro_entidades_visuais.obter_origem(id_visual) != ator or str(registro_atual.get("ambiente_id", "")) != "exterior":
		var geracao := _proxima_geracao_entidade_visual(id_visual)
		if not _registro_entidades_visuais.registrar(id_visual, ator, geracao, "exterior"):
			return false
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("conectar_ator_jogador_2d", ator))



func registrar_jogador_remoto_2d(id_jogador: String, ator: Node2D, perfil: Dictionary = {}) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not is_instance_valid(ator):
		return false
	var origem_id := ator.get_instance_id()
	var chave_registro := "jogador:" + id
	# Snapshots repetidos da mesma origem não criam uma nova geração nem
	# conectam outro callback tree_exiting.
	if _jogadores_remotos_pendentes.has(id):
		var atual: Dictionary = _jogadores_remotos_pendentes[id]
		var origem_atual: Object = instance_from_id(int(atual.get("origem_id", 0)))
		if is_instance_valid(origem_atual) and origem_atual == ator:
			var geracao_atual := int(atual.get("geracao", 0))
			atual["perfil"] = perfil.duplicate(true)
			_jogadores_remotos_pendentes[id] = atual
			if not _registro_entidades_visuais.atualizar_perfil(chave_registro, geracao_atual, perfil):
				# O mesmo jogador pode ter recebido outra geração ao trocar de
				# ambiente. Reabre o vínculo exterior sem trocar sua origem.
				var geracao_reaberta := _proxima_geracao_entidade_visual(chave_registro)
				if not _registro_entidades_visuais.registrar(chave_registro, ator, geracao_reaberta, "exterior", perfil):
					return false
				atual["geracao"] = geracao_reaberta
				_jogadores_remotos_pendentes[id] = atual
				var callback_reabertura := _ao_sair_origem_jogador_remoto.bind(id, origem_id, geracao_reaberta)
				if not ator.tree_exiting.is_connected(callback_reabertura):
					ator.tree_exiting.connect(callback_reabertura, CONNECT_ONE_SHOT)
			if is_instance_valid(piloto):
				return bool(piloto.call("atualizar_perfil_jogador_remoto_2d", id, perfil))
			return true
	var geracao := _proxima_geracao_entidade_visual(chave_registro)
	if not _registro_entidades_visuais.registrar(chave_registro, ator, geracao, "exterior", perfil):
		return false
	_jogadores_remotos_pendentes[id] = {"origem_id": origem_id, "geracao": geracao, "perfil": perfil.duplicate(true)}
	# A remoção é vinculada à origem e à geração; uma saída antiga não pode
	# apagar a representação de uma reconexão mais recente.
	var callback_novo := _ao_sair_origem_jogador_remoto.bind(id, origem_id, geracao)
	if not ator.tree_exiting.is_connected(callback_novo):
		ator.tree_exiting.connect(callback_novo, CONNECT_ONE_SHOT)
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("registrar_jogador_remoto_2d", id, ator, perfil))


func _ao_sair_origem_jogador_remoto(id_jogador: String, origem_id: int, geracao: int) -> void:
	var registro: Dictionary = _jogadores_remotos_pendentes.get(id_jogador, {})
	if int(registro.get("origem_id", 0)) != origem_id or int(registro.get("geracao", 0)) != geracao:
		return
	_jogadores_remotos_pendentes.erase(id_jogador)
	_registro_entidades_visuais.remover("jogador:" + id_jogador, geracao)
	if is_instance_valid(piloto):
		piloto.call("remover_jogador_remoto_2d", id_jogador)


func _ao_sair_origem_criatura(id_criatura: String, origem_id: int, geracao: int) -> void:
	var registro: Dictionary = _criaturas_persistentes_pendentes.get(id_criatura, {})
	if int(registro.get("origem_id", 0)) != origem_id or int(registro.get("geracao", 0)) != geracao:
		return
	_criaturas_persistentes_pendentes.erase(id_criatura)
	_registro_entidades_visuais.remover("criatura:" + id_criatura, geracao)
	if is_instance_valid(piloto):
		piloto.call("remover_criatura_persistente_2d", id_criatura)


func atualizar_perfil_jogador_remoto_2d(id_jogador: String, perfil: Dictionary) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not _jogadores_remotos_pendentes.has(id):
		return false
	var registro: Dictionary = _jogadores_remotos_pendentes[id]
	registro["perfil"] = perfil.duplicate(true)
	_jogadores_remotos_pendentes[id] = registro
	if not _registro_entidades_visuais.atualizar_perfil("jogador:" + id, int(registro.get("geracao", 0)), perfil):
		return false
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("atualizar_perfil_jogador_remoto_2d", id, perfil))


func remover_jogador_remoto_2d(id_jogador: String) -> void:
	var id := id_jogador.strip_edges()
	if id.is_empty():
		return
	var registro: Dictionary = _jogadores_remotos_pendentes.get(id, {})
	if not registro.is_empty():
		_registro_entidades_visuais.remover("jogador:" + id, int(registro.get("geracao", 0)))
	_jogadores_remotos_pendentes.erase(id)
	if is_instance_valid(piloto):
		piloto.call("remover_jogador_remoto_2d", id)


func registrar_criatura_persistente_2d(id_criatura: String, origem: Node2D) -> bool:
	var id := id_criatura.strip_edges()
	if id.is_empty() or not is_instance_valid(origem):
		return false
	var origem_id := origem.get_instance_id()
	var chave_registro := "criatura:" + id
	# Snapshots ecológicos são frequentes: manter o vínculo enquanto a
	# instância for a mesma evita gerações e sinais duplicados.
	if _criaturas_persistentes_pendentes.has(id):
		var atual: Dictionary = _criaturas_persistentes_pendentes[id]
		var origem_atual: Object = instance_from_id(int(atual.get("origem_id", 0)))
		if is_instance_valid(origem_atual) and origem_atual == origem:
			if _registro_entidades_visuais.obter_origem(chave_registro) == origem:
				return true
			var geracao_reaberta := _proxima_geracao_entidade_visual(chave_registro)
			if not _registro_entidades_visuais.registrar(chave_registro, origem, geracao_reaberta, "exterior"):
				return false
			atual["geracao"] = geracao_reaberta
			_criaturas_persistentes_pendentes[id] = atual
			var callback_reabertura := _ao_sair_origem_criatura.bind(id, origem_id, geracao_reaberta)
			if not origem.tree_exiting.is_connected(callback_reabertura):
				origem.tree_exiting.connect(callback_reabertura, CONNECT_ONE_SHOT)
			if is_instance_valid(piloto):
				return bool(piloto.call("registrar_criatura_persistente_2d", id, origem))
			return true
	var geracao := _proxima_geracao_entidade_visual(chave_registro)
	if not _registro_entidades_visuais.registrar(chave_registro, origem, geracao, "exterior"):
		return false
	_criaturas_persistentes_pendentes[id] = {"origem_id": origem_id, "geracao": geracao}
	var callback_novo := _ao_sair_origem_criatura.bind(id, origem_id, geracao)
	if not origem.tree_exiting.is_connected(callback_novo):
		origem.tree_exiting.connect(callback_novo, CONNECT_ONE_SHOT)
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("registrar_criatura_persistente_2d", id, origem))


func atualizar_criatura_persistente_2d(id_criatura: String) -> bool:
	if not _criaturas_persistentes_pendentes.has(id_criatura):
		return false
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("atualizar_criatura_persistente_2d", id_criatura))


func remover_criatura_persistente_2d(id_criatura: String) -> void:
	var registro: Dictionary = _criaturas_persistentes_pendentes.get(id_criatura, {})
	if not registro.is_empty():
		_registro_entidades_visuais.remover("criatura:" + id_criatura, int(registro.get("geracao", 0)))
	_criaturas_persistentes_pendentes.erase(id_criatura)
	if is_instance_valid(piloto):
		piloto.call("remover_criatura_persistente_2d", id_criatura)


## Reabre os vínculos externos após uma apresentação interior ser desmontada.
## As origens continuam sendo os atores 2D autoritativos já mantidos pelo mundo.
func revalidar_registros_exteriores() -> void:
	for id_jogador in _jogadores_remotos_pendentes.keys():
		var registro_jogador: Dictionary = _jogadores_remotos_pendentes[id_jogador]
		var origem_jogador: Object = instance_from_id(int(registro_jogador.get("origem_id", 0)))
		if is_instance_valid(origem_jogador) and origem_jogador is Node2D:
			registrar_jogador_remoto_2d(str(id_jogador), origem_jogador, registro_jogador.get("perfil", {}))
	for id_criatura in _criaturas_persistentes_pendentes.keys():
		var registro_criatura: Dictionary = _criaturas_persistentes_pendentes[id_criatura]
		var origem_criatura: Object = instance_from_id(int(registro_criatura.get("origem_id", 0)))
		if is_instance_valid(origem_criatura) and origem_criatura is Node2D:
			registrar_criatura_persistente_2d(str(id_criatura), origem_criatura)


func _proxima_geracao_entidade_visual(chave: String) -> int:
	# A sequência pertence ao registro compartilhado, para que trocas de
	# ambiente e reconexões nunca reutilizem uma geração já consumida.
	var proxima := int(_registro_entidades_visuais.call("proxima_geracao", chave))
	_geracoes_entidades_visuais[chave] = proxima
	return proxima


func atualizar_contexto_visual(contexto: Dictionary) -> void:
	# Guarda o último estado global mesmo quando o piloto ainda não foi criado.
	# Ao ativar a camada, o cenário recebe imediatamente o mesmo ciclo do servidor.
	_contexto_visual_pendente = contexto.duplicate(true)
	_tem_contexto_visual_pendente = true
	if is_instance_valid(piloto):
		piloto.call("atualizar_contexto_visual", _contexto_visual_pendente)


func desconectar_ator_jogador_2d() -> void:
	if is_instance_valid(piloto):
		piloto.call("desconectar_ator_jogador_2d")
	_ator_autoritativo = null


func definir_apresentacao_ativa(ativa: bool) -> void:
	if ativa:
		# Primeiro valida a cena e a câmera; só depois revela a camada.
		# Em caso de falha, o mapa 2D permanece visível e funcional.
		if not _criar_piloto():
			visible = false
			_aplicar_estado_visual(false)
			return
		visible = true
		_aplicar_estado_visual(true)
	else:
		visible = false
		_aplicar_estado_visual(false)


func _aplicar_estado_visual(ativa: bool) -> void:
	if is_instance_valid(viewport_mundo):
		viewport_mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ativa else SubViewport.UPDATE_DISABLED
	if is_instance_valid(piloto) and piloto.has_method("definir_simulacao_visual_ativa"):
		piloto.call("definir_simulacao_visual_ativa", ativa)


## Habilita o terreno por regiões apenas após a cena 2.5D estar pronta.
func definir_mapa_regional_25d(ativo: bool) -> bool:
	if not is_instance_valid(piloto):
		return false
	if not piloto.has_method("ativar_mapa_regional_25d"):
		return false
	return bool(piloto.call("ativar_mapa_regional_25d", ativo))


func obter_posicao_visual_jogador() -> Vector2:
	if not is_instance_valid(piloto):
		return Vector2.ZERO
	return piloto.call("obter_posicao_mundo_2d_do_avatar")
