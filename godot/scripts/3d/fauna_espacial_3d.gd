extends Node3D
class_name FaunaEspacial3D

## Âncoras de estado espacial para entidades cuja vida e movimento são decididos
## pelo servidor. Não cria silhuetas substitutas: cada âncora aguarda o modelo
## real da espécie, evitando apresentar um marcador 2D ou um mesh genérico como criatura.

var _entidades: Dictionary = {}


func _process(delta: float) -> void:
	var fator := 1.0 - exp(-12.0 * delta)
	for chave in _entidades.keys():
		var estado: Dictionary = _entidades[chave]
		var referencia_no: Variant = estado.get("node")
		if not is_instance_valid(referencia_no) or not referencia_no is Node3D:
			_entidades.erase(chave)
			continue
		var no := referencia_no as Node3D
		if bool(estado.get("temAlvo", false)):
			no.position = no.position.lerp(estado.get("alvo", no.position), fator)


func substituir_lista(tipo: String, lista: Array) -> void:
	var prefixo := _prefixo(tipo)
	if prefixo.is_empty():
		return
	var presentes: Dictionary = {}
	for dados in lista:
		if not dados is Dictionary:
			continue
		var id := _id_entidade(tipo, dados)
		if id.is_empty():
			continue
		var chave := prefixo + id
		presentes[chave] = true
		_configurar_entidade(chave, tipo, dados)
	for chave in _entidades.keys():
		if str(chave).begins_with(prefixo) and not presentes.has(chave):
			_remover_entidade(str(chave))


func aplicar_atualizacoes(tipo: String, atualizacoes: Array) -> void:
	var prefixo := _prefixo(tipo)
	if prefixo.is_empty():
		return
	for dados in atualizacoes:
		if not dados is Dictionary:
			continue
		var id := _id_entidade(tipo, dados)
		if id.is_empty():
			continue
		var chave := prefixo + id
		if not _entidades.has(chave):
			# Um pacote de movimento pode chegar antes do snapshot confiável.
			_configurar_entidade(chave, tipo, dados)
			continue
		var estado: Dictionary = _entidades[chave]
		var referencia_no: Variant = estado.get("node")
		if not is_instance_valid(referencia_no) or not referencia_no is Node3D:
			continue
		var no := referencia_no as Node3D
		var destino: Variant = _posicao_dos_dados(dados)
		if destino != null:
			estado["alvo"] = _ajustar_altura(destino)
			estado["temAlvo"] = true
		var metadados: Dictionary = no.get_meta("dados", {})
		for campo in ["comportamento", "lider", "identidadeVisual", "estadoMundo", "alvoMundo", "variante", "atributos", "atributosEspecieBase"]:
			if dados.has(campo):
				metadados[campo] = dados[campo]
		no.set_meta("dados", metadados)
		_aplicar_identidade_variante(no, metadados)
		_entidades[chave] = estado


func obter_entidade(tipo: String, id: String) -> Node3D:
	var chave := _prefixo(tipo) + id
	if not _entidades.has(chave):
		return null
	var referencia_no: Variant = _entidades[chave].get("node")
	if not is_instance_valid(referencia_no) or not referencia_no is Node3D:
		return null
	return referencia_no as Node3D


func quantidade(tipo: String = "") -> int:
	if tipo.is_empty():
		return _entidades.size()
	var prefixo := _prefixo(tipo)
	var total := 0
	for chave in _entidades.keys():
		if str(chave).begins_with(prefixo):
			total += 1
	return total


func _configurar_entidade(chave: String, tipo: String, dados: Dictionary) -> void:
	var destino: Variant = _posicao_dos_dados(dados)
	if destino == null:
		return
	var estado: Dictionary = _entidades.get(chave, {})
	var referencia_no: Variant = estado.get("node")
	var no: Node3D
	if is_instance_valid(referencia_no) and referencia_no is Node3D:
		no = referencia_no as Node3D
	else:
		no = Node3D.new()
		no.name = ("Criatura_" if tipo == "criatura" else "Individuo_") + chave.get_slice(":", 1)
		add_child(no)
	var posicao := _ajustar_altura(destino)
	no.position = posicao
	no.set_meta("tipo_fauna", tipo)
	no.set_meta("id_fauna", _id_entidade(tipo, dados))
	no.set_meta("dados", dados.duplicate(true))
	_aplicar_identidade_variante(no, dados)
	_entidades[chave] = {"node": no, "alvo": posicao, "temAlvo": true}


func _aplicar_identidade_variante(no: Node3D, dados: Dictionary) -> void:
	var variante: Variant = dados.get("variante", {})
	if not variante is Dictionary or variante.is_empty():
		return
	if not bool(variante.get("ok", false)):
		return
	var escala := clampf(float(variante.get("escalaRelativa", 1.0)), 0.65, 1.8)
	no.scale = Vector3.ONE * escala
	no.set_meta("raridade_individuo", str(variante.get("raridadeIndividuo", "comum")))
	no.set_meta("tags_visuais_variante", variante.get("tagsVisuais", []).duplicate(true))
	no.set_meta("mutacoes_individuais", variante.get("mutacoes", []).duplicate(true))
	no.set_meta("identidade_variante", str(variante.get("identidadeVariante", "")))


func _posicao_dos_dados(dados: Dictionary) -> Variant:
	# O servidor persiste como posicaoMundo; alguns RPCs antigos publicam posicao.
	for campo in ["posicao", "posicaoMundo"]:
		if dados.has(campo):
			var posicao: Variant = _posicao_espacial(dados[campo])
			if posicao != null:
				return posicao
	# Atualizações enxutas de grupos também podem trazer x/y na raiz.
	return _posicao_espacial(dados)


func _posicao_espacial(valor: Variant) -> Variant:
	if valor is Vector2:
		return AdaptadorCoordenadas3D.mundo_2d_para_3d(valor)
	if valor is Vector3:
		return valor
	if valor is Dictionary and valor.has("x") and valor.has("y"):
		return AdaptadorCoordenadas3D.mundo_2d_para_3d(
			Vector2(float(valor.get("x", 0.0)), float(valor.get("y", 0.0)))
		)
	return null


func _ajustar_altura(posicao: Vector3) -> Vector3:
	var mundo := get_parent()
	if is_instance_valid(mundo) and mundo.has_method("altura_terreno"):
		posicao.y = float(mundo.call("altura_terreno", posicao.x, posicao.z)) + 0.02
	return posicao


func _id_entidade(tipo: String, dados: Dictionary) -> String:
	if tipo == "grupo":
		return str(dados.get("individuoId", dados.get("id", ""))).strip_edges()
	return str(dados.get("id", "")).strip_edges()


func _prefixo(tipo: String) -> String:
	match tipo:
		"criatura":
			return "criatura:"
		"grupo":
			return "grupo:"
	return ""


func _remover_entidade(chave: String) -> void:
	var estado: Dictionary = _entidades.get(chave, {})
	var referencia_no: Variant = estado.get("node")
	if is_instance_valid(referencia_no) and referencia_no is Node3D:
		(referencia_no as Node3D).queue_free()
	_entidades.erase(chave)
