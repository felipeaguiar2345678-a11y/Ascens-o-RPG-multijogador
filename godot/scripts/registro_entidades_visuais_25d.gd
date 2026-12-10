extends RefCounted
## Registro de identidade e ciclo de vida das representações visuais 2.5D.
## Não cria entidades, não simula movimento e não substitui o estado autoritativo.

var _registros: Dictionary = {}


var _geracoes: Dictionary = {}


func proxima_geracao(id_entidade: String) -> int:
	var id := id_entidade.strip_edges()
	if id.is_empty():
		return 0
	var proxima := int(_geracoes.get(id, 0)) + 1
	_geracoes[id] = proxima
	return proxima


func registrar(
	id_entidade: String,
	origem: Object,
	geracao: int,
	ambiente_id: String = "",
	perfil_visual: Dictionary = {}
) -> bool:
	var id := id_entidade.strip_edges()
	if id.is_empty() or geracao < 1 or not is_instance_valid(origem):
		return false
	if _registros.has(id):
		var atual: Dictionary = _registros[id]
		var geracao_atual := int(atual.get("geracao", 0))
		if geracao < geracao_atual:
			return false
		if geracao == geracao_atual:
			var origem_atual: WeakRef = atual.get("origem")
			if origem_atual == null or origem_atual.get_ref() != origem:
				return false
	_registros[id] = {
		"origem": weakref(origem),
		"geracao": geracao,
		"ambiente_id": ambiente_id.strip_edges(),
		"perfil_visual": perfil_visual.duplicate(true)
	}
	return true


func remover(id_entidade: String, geracao: int) -> bool:
	var id := id_entidade.strip_edges()
	if not _registros.has(id):
		return false
	var registro: Dictionary = _registros[id]
	if int(registro.get("geracao", 0)) != geracao:
		return false
	_registros.erase(id)
	return true


func atualizar_perfil(id_entidade: String, geracao: int, perfil_visual: Dictionary) -> bool:
	var id := id_entidade.strip_edges()
	if not _registros.has(id):
		return false
	var registro: Dictionary = _registros[id]
	if int(registro.get("geracao", 0)) != geracao:
		return false
	registro["perfil_visual"] = perfil_visual.duplicate(true)
	_registros[id] = registro
	return true


func atualizar_ambiente(id_entidade: String, geracao: int, ambiente_id: String) -> bool:
	var id := id_entidade.strip_edges()
	if not _registros.has(id):
		return false
	var registro: Dictionary = _registros[id]
	if int(registro.get("geracao", 0)) != geracao:
		return false
	registro["ambiente_id"] = ambiente_id.strip_edges()
	_registros[id] = registro
	return true


func obter_origem(id_entidade: String) -> Object:
	var registro: Dictionary = _registros.get(id_entidade.strip_edges(), {})
	var origem_ref: Variant = registro.get("origem")
	if origem_ref is WeakRef:
		var origem: Object = origem_ref.get_ref()
		if is_instance_valid(origem):
			return origem
	return null


func obter_registro(id_entidade: String) -> Dictionary:
	var id := id_entidade.strip_edges()
	if not _registros.has(id):
		return {}
	var registro: Dictionary = _registros[id]
	var origem_ref: Variant = registro.get("origem")
	if not (origem_ref is WeakRef) or not is_instance_valid(origem_ref.get_ref()):
		_registros.erase(id)
		return {}
	return {
		"geracao": int(registro.get("geracao", 0)),
		"ambiente_id": str(registro.get("ambiente_id", "")),
		"perfil_visual": registro.get("perfil_visual", {}).duplicate(true)
	}


func listar_ids(ambiente_id: String = "") -> Array[String]:
	limpar_invalidos()
	var resultado: Array[String] = []
	var filtro := ambiente_id.strip_edges()
	for chave in _registros.keys():
		var registro: Dictionary = _registros[chave]
		if filtro.is_empty() or str(registro.get("ambiente_id", "")) == filtro:
			resultado.append(str(chave))
	resultado.sort()
	return resultado


func limpar_invalidos() -> int:
	var removidos := 0
	for chave in _registros.keys():
		var registro: Dictionary = _registros[chave]
		var origem_ref: Variant = registro.get("origem")
		if not (origem_ref is WeakRef) or not is_instance_valid(origem_ref.get_ref()):
			_registros.erase(chave)
			removidos += 1
	return removidos


func quantidade() -> int:
	limpar_invalidos()
	return _registros.size()
