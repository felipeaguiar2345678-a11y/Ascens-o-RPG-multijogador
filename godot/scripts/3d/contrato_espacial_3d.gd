extends RefCounted
class_name ContratoEspacial3D

## Contrato serializável da futura simulação autoritativa 3D.
## Não converte nem sobrescreve snapshots legados Vector2.
const VERSAO_ESQUEMA: int = 1
const CAMPOS_OBRIGATORIOS: Array[String] = [
	"schema_version", "region_id", "position", "rotation_y",
	"velocity", "grounded"
]


static func criar_snapshot(
	regiao: String,
	posicao: Vector3,
	rotacao_y: float,
	velocidade: Vector3,
	no_chao: bool
) -> Dictionary:
	if regiao.strip_edges().is_empty():
		return {}
	if not _vetor_finito(posicao) or not _vetor_finito(velocidade) or not is_finite(rotacao_y):
		return {}
	return {
		"schema_version": VERSAO_ESQUEMA,
		"region_id": regiao,
		"position": [posicao.x, posicao.y, posicao.z],
		"rotation_y": rotacao_y,
		"velocity": [velocidade.x, velocidade.y, velocidade.z],
		"grounded": no_chao
	}


static func validar_snapshot(snapshot: Dictionary) -> bool:
	for campo in CAMPOS_OBRIGATORIOS:
		if not snapshot.has(campo):
			return false
	var versao: Variant = snapshot["schema_version"]
	if (typeof(versao) != TYPE_INT and typeof(versao) != TYPE_FLOAT) or not is_finite(float(versao)):
		return false
	if not is_equal_approx(float(versao), float(VERSAO_ESQUEMA)):
		return false
	if typeof(snapshot["region_id"]) != TYPE_STRING or str(snapshot["region_id"]).strip_edges().is_empty():
		return false
	if typeof(snapshot["grounded"]) != TYPE_BOOL:
		return false
	if not _array_vetor_finito(snapshot["position"]) or not _array_vetor_finito(snapshot["velocity"]):
		return false
	var rotacao: Variant = snapshot["rotation_y"]
	if typeof(rotacao) != TYPE_INT and typeof(rotacao) != TYPE_FLOAT:
		return false
	return is_finite(float(rotacao))


static func posicao_de_snapshot(snapshot: Dictionary) -> Vector3:
	if not validar_snapshot(snapshot):
		return Vector3.ZERO
	var p: Array = snapshot["position"]
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


static func velocidade_de_snapshot(snapshot: Dictionary) -> Vector3:
	if not validar_snapshot(snapshot):
		return Vector3.ZERO
	var v: Array = snapshot["velocity"]
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func _array_vetor_finito(valor: Variant) -> bool:
	if typeof(valor) != TYPE_ARRAY:
		return false
	var componentes: Array = valor
	if componentes.size() != 3:
		return false
	for componente in componentes:
		if typeof(componente) != TYPE_INT and typeof(componente) != TYPE_FLOAT:
			return false
		if not is_finite(float(componente)):
			return false
	return true


static func _vetor_finito(valor: Vector3) -> bool:
	return is_finite(valor.x) and is_finite(valor.y) and is_finite(valor.z)
