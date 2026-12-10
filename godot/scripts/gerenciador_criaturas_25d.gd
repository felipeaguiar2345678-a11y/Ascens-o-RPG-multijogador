extends Node3D
## Projeção 3D de criaturas persistentes e indivíduos de grupos selvagens.
## A identidade, posição, vida e comportamento continuam vindo do servidor.
## Os modelos geométricos deste adaptador são marcadores temporários, não arte final.

const ENTIDADE_INTERAGIVEL = preload("res://scripts/entidade_interagivel_3d.gd")
const PONTE_COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const CATALOGO_FAMILIAS = preload("res://scripts/catalogo_familias_criaturas_25d.gd")
const CRIATURA_VISUAL_2D = preload("res://scripts/criatura_errante_visual.gd")

@export var pixels_por_unidade := 20.0
@export var origem_mundo := Vector2(1190.0, 1400.0)

var terreno: Node3D
var entidades: Dictionary = {}
var dados_por_id: Dictionary = {}


func configurar_terreno(gerenciador: Node3D) -> void:
	terreno = gerenciador


func receber_criaturas_persistentes(lista: Array) -> void:
	var presentes: Dictionary = {}
	for bruto in lista:
		if not bruto is Dictionary:
			continue
		var dados: Dictionary = bruto
		var id := str(dados.get("id", "")).strip_edges()
		if id.is_empty():
			continue
		presentes[id] = true
		_atualizar_entidade(id, dados, "especie")
	_remover_ausentes("especie", presentes)


func receber_posicoes_criaturas(atualizacoes: Array) -> void:
	for bruto in atualizacoes:
		if not bruto is Dictionary:
			continue
		var atualizacao: Dictionary = bruto
		var id := str(atualizacao.get("id", atualizacao.get("criaturaId", ""))).strip_edges()
		if id.is_empty() or not dados_por_id.has(id):
			continue
		var dados: Dictionary = dados_por_id.get(id, {}).duplicate(true)
		var posicao_3d: Variant = _ler_posicao_3d(atualizacao)
		if posicao_3d is Vector3:
			dados["posicao3D"] = posicao_3d
			dados.erase("posicao")
		else:
			var posicao: Variant = atualizacao.get("posicao", null)
			if posicao is Vector2:
				dados["posicao"] = posicao
				dados.erase("posicao3D")
			elif posicao is Dictionary:
				dados["posicao"] = Vector2(float(posicao.get("x", 0.0)), float(posicao.get("y", 0.0)))
				dados.erase("posicao3D")
		if atualizacao.has("comportamento"):
			dados["comportamento"] = str(atualizacao["comportamento"])
		_atualizar_entidade(id, dados, "especie")


func receber_grupos_selvagens(lista: Array) -> void:
	var presentes: Dictionary = {}
	for bruto in lista:
		if not bruto is Dictionary:
			continue
		var dados: Dictionary = bruto
		var id := str(dados.get("id", dados.get("individuoId", ""))).strip_edges()
		if id.is_empty() or bool(dados.get("morto", false)):
			continue
		presentes[id] = true
		_atualizar_entidade(id, dados, "individuo")
	_remover_ausentes("individuo", presentes)


func receber_posicoes_grupos_selvagens(atualizacoes: Array) -> void:
	for bruto in atualizacoes:
		if not bruto is Dictionary:
			continue
		var atualizacao: Dictionary = bruto
		var id := str(atualizacao.get("individuoId", atualizacao.get("id", ""))).strip_edges()
		if id.is_empty() or not dados_por_id.has(id):
			continue
		var dados: Dictionary = dados_por_id.get(id, {}).duplicate(true)
		var posicao_3d: Variant = _ler_posicao_3d(atualizacao)
		var posicao: Variant = atualizacao.get("posicao", null)
		if posicao_3d is Vector3:
			dados["posicao3D"] = posicao_3d
			dados.erase("posicao")
		elif posicao is Vector2:
			dados["posicao"] = posicao
			dados.erase("posicao3D")
		elif posicao is Dictionary:
			dados["posicao"] = Vector2(float(posicao.get("x", 0.0)), float(posicao.get("y", 0.0)))
			dados.erase("posicao3D")
		if atualizacao.has("comportamento"):
			dados["comportamento"] = str(atualizacao["comportamento"])
		_atualizar_entidade(id, dados, "individuo")


## Reavalia a projeção visual após o terreno alterar sua janela regional.
## Os dados persistentes permanecem em memória mesmo quando o nó visual é descarregado.
func atualizar_streaming_regional() -> void:
	for id_bruto in dados_por_id.keys():
		var id := str(id_bruto)
		var dados: Dictionary = dados_por_id[id].duplicate(true)
		var origem := str(dados.get("_origem_visual", "individuo"))
		_atualizar_entidade(id, dados, origem)


func obter_quantidade_entidades() -> int:
	return entidades.size()


func obter_entidade(id: String) -> Node3D:
	return entidades.get(id) as Node3D


func _ler_posicao_3d(dados: Dictionary) -> Variant:
	var bruta: Variant = dados.get("posicao3D", dados.get("position3D", null))
	if bruta is Vector3:
		return bruta if is_finite(bruta.x) and is_finite(bruta.y) and is_finite(bruta.z) else null
	if bruta is Dictionary:
		var x := float(bruta.get("worldX", bruta.get("x", NAN)))
		var y := float(bruta.get("worldY", bruta.get("y", NAN)))
		var z := float(bruta.get("worldZ", bruta.get("z", NAN)))
		if is_finite(x) and is_finite(y) and is_finite(z):
			return Vector3(x, y, z)
	return null


func _atualizar_entidade(id: String, dados: Dictionary, origem: String) -> void:
	var posicao_3d: Variant = _ler_posicao_3d(dados)
	var posicao_bruta: Variant = dados.get("posicao", null)
	var posicao_mundo := Vector2.ZERO
	if posicao_3d == null and posicao_bruta is Vector2:
		posicao_mundo = posicao_bruta
	elif posicao_3d == null and posicao_bruta is Dictionary:
		posicao_mundo = Vector2(float(posicao_bruta.get("x", -1.0)), float(posicao_bruta.get("y", -1.0)))
	elif posicao_3d == null:
		return
	if posicao_3d == null:
		if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
			return
		if posicao_mundo.x < 0.0 or posicao_mundo.y < 0.0 or posicao_mundo.x > 2400.0 or posicao_mundo.y > 2400.0:
			return
	# A lista recebida é autoritativa e pode conter o mundo inteiro; só materializamos
	# nós 3D nas células presentes na janela regional. O registro continua guardado.
	dados["_origem_visual"] = origem
	dados_por_id[id] = dados.duplicate(true)
	if is_instance_valid(terreno) and terreno.has_method("posicao_local_esta_em_regiao_carregada"):
		if not bool(terreno.call("posicao_local_esta_em_regiao_carregada", posicao_3d if posicao_3d is Vector3 else PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade))):
			var visual_antigo := entidades.get(id) as Area3D
			if is_instance_valid(visual_antigo):
				visual_antigo.queue_free()
			entidades.erase(id)
			return
	var entidade := entidades.get(id) as Area3D
	if entidade == null:
		entidade = Area3D.new()
		entidade.name = "Criatura3D_" + id.validate_node_name()
		entidade.set_script(ENTIDADE_INTERAGIVEL)
		entidade.set("identificador_persistente", id)
		entidade.set("tipo_interacao", "criatura")
		entidade.set("raio_interacao", 2.1)
		entidade.set("prioridade_interacao", 5 if bool(dados.get("chefe", false)) else 1)
		entidade.set("dados_publicos", {"origem": origem})
		entidade.set_meta("visual_provisorio", true)
		_criar_marcador_visual(entidade, dados)
		add_child(entidade)
		entidades[id] = entidade
	dados_por_id[id] = dados.duplicate(true)
	entidade.set("dados_publicos", {
		"origem": origem,
		"especieId": str(dados.get("especieId", id)),
		"comportamento": str(dados.get("comportamento", "vagando")),
		"lider": bool(dados.get("lider", false)),
		"familiaVisualId": CATALOGO_FAMILIAS.resolver_familia(dados)
	})
	var familia_id := CATALOGO_FAMILIAS.resolver_familia(dados)
	entidade.set_meta("familia_visual_id", familia_id)
	entidade.set_meta("perfil_visual_criatura", CATALOGO_FAMILIAS.obter_perfil(familia_id))
	_sincronizar_modelo_visual(entidade, dados, familia_id)
	var local: Vector3
	if posicao_3d is Vector3:
		# A posição espacial autoritativa já inclui a altura; não projetar nem
		# consultar o terreno novamente, pois isso apagaria saltos e desníveis.
		local = posicao_3d
	else:
		local = PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade)
		if is_instance_valid(terreno) and terreno.has_method("obter_altura_mundo_3d"):
			local.y = float(terreno.call("obter_altura_mundo_3d", local)) + 0.08
	entidade.position = local
	entidade.set_meta("origem_dados", origem)


func _criar_marcador_visual(entidade: Area3D, dados: Dictionary) -> void:
	# Modelos são recursos locais revisados no projeto; nunca aceitamos URLs ou
	# caminhos arbitrários vindos do estado de rede.
	var caminho_modelo := str(dados.get("modelo3D", dados.get("modeloVisual3D", ""))).strip_edges()
	if caminho_modelo.begins_with("res://assets/criaturas/") and caminho_modelo.get_extension().to_lower() in ["glb", "gltf", "tscn"] and ResourceLoader.exists(caminho_modelo):
		var recurso: Resource = load(caminho_modelo)
		if recurso is PackedScene:
			var instancia := (recurso as PackedScene).instantiate()
			if instancia is Node3D:
				instancia.name = "ModeloEspecie3D"
				var porte_modelo := str(dados.get("porte", "medio")).to_lower()
				var familia_modelo := CATALOGO_FAMILIAS.resolver_familia(dados)
				var escala_modelo := float(CATALOGO_FAMILIAS.obter_perfil(familia_modelo).get("escala", 1.0))
				match porte_modelo:
					"pequeno", "minimo": escala_modelo *= 0.72
					"grande": escala_modelo *= 1.35
					"enorme": escala_modelo *= 1.8
					"gigante": escala_modelo *= 2.5
					"colossal": escala_modelo *= 3.5
				instancia.scale = Vector3.ONE * escala_modelo
				instancia.set_meta("modelo_especie_3d", caminho_modelo)
				entidade.remove_meta("visual_provisorio")
				entidade.add_child(instancia)
				entidade.set_meta("modelo_3d_carregado", caminho_modelo)
				return
	# Sem modelo 3D aprovado, reutiliza a criatura anatômica 2D completa.
	# A textura viva é projetada no espaço 3D; não há cápsula geométrica genérica.
	_criar_projecao_2d_criatura(entidade, dados)


## Atualiza o modelo quando o snapshot autoritativo troca a forma/estágio da criatura.
## O caminho só pode apontar para recursos locais dentro da biblioteca de criaturas.
func _criar_projecao_2d_criatura(entidade: Area3D, dados: Dictionary) -> void:
	var viewport := SubViewport.new()
	viewport.name = "ViewportCriatura25D"
	viewport.size = Vector2i(256, 256)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = true
	entidade.add_child(viewport)

	var palco := Node2D.new()
	palco.name = "PalcoCriatura2D"
	viewport.add_child(palco)

	var criatura := CRIATURA_VISUAL_2D.new() as Node2D
	criatura.name = "CriaturaErranteVisual"
	criatura.set("_mostrar_rotulo", false)
	criatura.set("_habilitar_interacao", false)
	criatura.call("configurar", dados.duplicate(true))
	criatura.position = Vector2(128.0, 128.0)
	palco.add_child(criatura)

	var billboard := Sprite3D.new()
	billboard.name = "ProjecaoCriatura2D"
	billboard.texture = viewport.get_texture()
	billboard.pixel_size = 0.009
	billboard.position = Vector3(0.0, 1.12, 0.0)
	billboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	billboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	billboard.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	billboard.shaded = true
	billboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	billboard.set_meta("origem_visual_2d", criatura)
	entidade.add_child(billboard)
	entidade.set_meta("hash_perfil_visual_2d", hash(dados))
	entidade.set_meta("visual_provisorio", false)


func _sincronizar_projecao_2d(entidade: Area3D, dados: Dictionary) -> void:
	var billboard := entidade.get_node_or_null("ProjecaoCriatura2D") as Sprite3D
	if billboard == null:
		return
	var criatura := billboard.get_meta("origem_visual_2d") as Node2D
	if not is_instance_valid(criatura):
		return
	var novo_hash := hash(dados)
	if int(entidade.get_meta("hash_perfil_visual_2d", -1)) == novo_hash:
		return
	criatura.call("configurar", dados.duplicate(true))
	entidade.set_meta("hash_perfil_visual_2d", novo_hash)


func _sincronizar_modelo_visual(entidade: Area3D, dados: Dictionary, familia_id: String) -> void:
	var caminho := str(dados.get("modelo3D", dados.get("modeloVisual3D", ""))).strip_edges()
	if caminho.is_empty() or not caminho.begins_with("res://assets/criaturas/"):
		_sincronizar_projecao_2d(entidade, dados)
		return
	if caminho.get_extension().to_lower() not in ["glb", "gltf", "tscn"] or not ResourceLoader.exists(caminho):
		return
	if str(entidade.get_meta("modelo_3d_carregado", "")) == caminho:
		return
	var recurso: Resource = load(caminho)
	if not recurso is PackedScene:
		return
	var instancia := (recurso as PackedScene).instantiate()
	if not instancia is Node3D:
		instancia.queue_free()
		return
	var visual_antigo := entidade.get_node_or_null("VisualProvisorio3D")
	if visual_antigo != null:
		visual_antigo.queue_free()
	var projecao_antiga := entidade.get_node_or_null("ViewportCriatura25D")
	if projecao_antiga != null:
		projecao_antiga.queue_free()
	var billboard_antigo := entidade.get_node_or_null("ProjecaoCriatura2D")
	if billboard_antigo != null:
		billboard_antigo.queue_free()
	entidade.remove_meta("hash_perfil_visual_2d")
	var modelo_antigo := entidade.get_node_or_null("ModeloEspecie3D")
	if modelo_antigo != null:
		modelo_antigo.queue_free()
	var porte := str(dados.get("porte", "")).to_lower()
	var escala := float(CATALOGO_FAMILIAS.obter_perfil(familia_id).get("escala", 1.0))
	match porte:
		"pequeno", "minimo": escala *= 0.72
		"medio": escala *= 1.0
		"grande": escala *= 1.35
		"enorme": escala *= 1.8
		"gigante": escala *= 2.5
		"colossal": escala *= 3.5
	instancia.name = "ModeloEspecie3D"
	instancia.scale = Vector3.ONE * clampf(escala, 0.25, 8.0)
	instancia.set_meta("modelo_especie_3d", caminho)
	entidade.add_child(instancia)
	entidade.set_meta("modelo_3d_carregado", caminho)
	entidade.remove_meta("visual_provisorio")


func _remover_ausentes(origem: String, presentes: Dictionary) -> void:
	# A lista recebida é o snapshot autoritativo daquela origem. Registros sem
	# nó visual também precisam ser removidos quando desaparecem do snapshot;
	# caso contrário, uma criatura morta poderia ressurgir ao recarregar a região.
	for id_bruto in dados_por_id.keys().duplicate():
		var id := str(id_bruto)
		var dados: Dictionary = dados_por_id.get(id, {})
		if str(dados.get("_origem_visual", "")) != origem or presentes.has(id):
			continue
		var entidade := entidades.get(id) as Area3D
		dados_por_id.erase(id)
		entidades.erase(id)
		if is_instance_valid(entidade):
			entidade.queue_free()
