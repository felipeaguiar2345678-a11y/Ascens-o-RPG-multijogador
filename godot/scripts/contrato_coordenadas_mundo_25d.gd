extends RefCounted
## Contrato versionado para a posição espacial autoritativa do mundo 2.5D.
## A versão 3 usa X/Y/Z reais. O formato legado x/y continua sendo aceito
## somente como entrada de migração; o eixo Y legado representa o eixo Z do mundo.
## Este contrato não ativa sozinho a nova autoridade nem altera RPCs existentes.

const VERSAO_ESQUEMA := 3
const VERSAO_LEGADA_2D := 2
const TOLERANCIA_COMPONENTE := 1000000.0


static func posicao_valida(posicao: Vector3) -> bool:
	return (
		is_finite(posicao.x)
		and is_finite(posicao.y)
		and is_finite(posicao.z)
		and absf(posicao.x) <= TOLERANCIA_COMPONENTE
		and absf(posicao.y) <= TOLERANCIA_COMPONENTE
		and absf(posicao.z) <= TOLERANCIA_COMPONENTE
	)


static func criar_snapshot(
	posicao: Vector3,
	rotacao_y: float = 0.0,
	velocidade: Vector3 = Vector3.ZERO
) -> Dictionary:
	if not posicao_valida(posicao) or not is_finite(rotacao_y) or not posicao_valida(velocidade):
		return {}
	return {
		"coordVersion": VERSAO_ESQUEMA,
		"worldX": posicao.x,
		"worldY": posicao.y,
		"worldZ": posicao.z,
		"rotationY": wrapf(rotacao_y, -PI, PI),
		"velocityX": velocidade.x,
		"velocityY": velocidade.y,
		"velocityZ": velocidade.z
	}


static func decodificar_posicao(
	dados: Dictionary,
	amostrar_altura_legada: Callable = Callable()
) -> Dictionary:
	if dados.is_empty():
		return _resultado_invalido("snapshot_vazio")

	var versao := int(dados.get("coordVersion", VERSAO_LEGADA_2D))
	if versao == VERSAO_ESQUEMA:
		if not dados.has("worldX") or not dados.has("worldY") or not dados.has("worldZ"):
			return _resultado_invalido("coordenadas_3d_incompletas")
		var posicao_3d := Vector3(
			float(dados.get("worldX", NAN)),
			float(dados.get("worldY", NAN)),
			float(dados.get("worldZ", NAN))
		)
		var rotacao_3d := float(dados.get("rotationY", 0.0))
		var velocidade_3d := Vector3(
			float(dados.get("velocityX", 0.0)),
			float(dados.get("velocityY", 0.0)),
			float(dados.get("velocityZ", 0.0))
		)
		if not posicao_valida(posicao_3d):
			return _resultado_invalido("coordenadas_3d_invalidas")
		if not is_finite(rotacao_3d) or not posicao_valida(velocidade_3d):
			return _resultado_invalido("orientacao_ou_velocidade_3d_invalidas")
		return {
			"ok": true,
			"posicao": posicao_3d,
			"versao_origem": VERSAO_ESQUEMA,
			"migrado": false,
			"rotacao_y": rotacao_3d,
			"velocidade": velocidade_3d
		}

	if versao != VERSAO_LEGADA_2D and versao != 1:
		return _resultado_invalido("versao_de_coordenadas_nao_suportada")
	if not dados.has("x") or not dados.has("y"):
		return _resultado_invalido("coordenadas_legadas_incompletas")

	var x := float(dados.get("x", NAN))
	var z := float(dados.get("y", NAN))
	if not is_finite(x) or not is_finite(z):
		return _resultado_invalido("coordenadas_legadas_invalidas")

	var altura := 0.0
	if amostrar_altura_legada.is_valid():
		var amostra: Variant = amostrar_altura_legada.call(Vector2(x, z))
		if not (amostra is float or amostra is int):
			return _resultado_invalido("amostra_de_altura_invalida")
		altura = float(amostra)
	elif dados.has("height"):
		altura = float(dados.get("height", 0.0))
	if not is_finite(altura):
		return _resultado_invalido("altura_legada_invalida")

	return {
		"ok": true,
		"posicao": Vector3(x, altura, z),
		"versao_origem": versao,
		"migrado": true,
		"rotacao_y": float(dados.get("rotationY", 0.0)),
		"velocidade": Vector3.ZERO
	}


static func para_formato_legado(posicao: Vector3) -> Dictionary:
	if not posicao_valida(posicao):
		return {}
	return {"x": posicao.x, "y": posicao.z, "height": posicao.y}


static func _resultado_invalido(motivo: String) -> Dictionary:
	return {
		"ok": false,
		"motivo": motivo,
		"posicao": Vector3.ZERO,
		"versao_origem": -1,
		"migrado": false
	}
