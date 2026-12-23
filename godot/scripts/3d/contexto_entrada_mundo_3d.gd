extends RefCounted
class_name ContextoEntradaMundo3D

## Resolve perfil persistido para um ponto válido da região 3D ativa.
## Aceita o contrato espacial novo e mantém leitura dos campos legados X/Y.
const CATALOGO = preload("res://scripts/3d/catalogo_regioes_3d.gd")
const ADAPTADOR = preload("res://scripts/3d/adaptador_coordenadas_3d.gd")
const REGIAO_PADRAO := "clareira_inicial"
const POSICAO_LEGADA_PADRAO := Vector2(1190.0, 1520.0)


static func resolver(perfil: Dictionary) -> Dictionary:
	var regiao := str(perfil.get("region_id", perfil.get("regiaoAtual", perfil.get("regiao_atual", REGIAO_PADRAO)))).strip_edges()
	if not CATALOGO.regiao_ativa(regiao):
		regiao = REGIAO_PADRAO

	var posicao: Variant = _ler_posicao_espacial(perfil)
	var restaurada := posicao != null
	if posicao == null:
		var legado := _ler_posicao_legada(perfil)
		posicao = ADAPTADOR.mundo_2d_para_3d(legado)
	if not CATALOGO.posicao_dentro_dos_limites(regiao, posicao):
		regiao = REGIAO_PADRAO
		posicao = ADAPTADOR.mundo_2d_para_3d(POSICAO_LEGADA_PADRAO)
		restaurada = false

	var rotacao := float(perfil.get("rotation_y", perfil.get("rotacao_y", 0.0)))
	if not is_finite(rotacao):
		rotacao = 0.0
	return {
		"region_id": regiao,
		"position": posicao,
		"rotation_y": rotacao,
		"restored": restaurada,
	}


static func _ler_posicao_espacial(perfil: Dictionary) -> Variant:
	var valor: Variant = perfil.get("position3d", perfil.get("posicao_3d", perfil.get("posicao3D", null)))
	if valor is Vector3:
		if is_finite(valor.x) and is_finite(valor.y) and is_finite(valor.z):
			return valor
		return null
	if valor is Dictionary:
		if not valor.has("x") or not valor.has("y") or not valor.has("z"):
			return null
		var posicao := Vector3(float(valor["x"]), float(valor["y"]), float(valor["z"]))
		if is_finite(posicao.x) and is_finite(posicao.y) and is_finite(posicao.z):
			return posicao
	if valor is Array and valor.size() == 3:
		var posicao := Vector3(float(valor[0]), float(valor[1]), float(valor[2]))
		if is_finite(posicao.x) and is_finite(posicao.y) and is_finite(posicao.z):
			return posicao
	return null


static func _ler_posicao_legada(perfil: Dictionary) -> Vector2:
	var valor: Variant = perfil.get("posicaoMundo", perfil.get("posicao_mundo", null))
	var x := POSICAO_LEGADA_PADRAO.x
	var y := POSICAO_LEGADA_PADRAO.y
	if valor is Dictionary and valor.has("x") and valor.has("y"):
		x = float(valor["x"])
		y = float(valor["y"])
	elif valor is Vector2:
		x = valor.x
		y = valor.y
	elif perfil.has("x") and perfil.has("y"):
		x = float(perfil["x"])
		y = float(perfil["y"])
	if not is_finite(x) or not is_finite(y) or x < 0.0 or x > 2400.0 or y < 0.0 or y > 2400.0:
		return POSICAO_LEGADA_PADRAO
	return Vector2(x, y)
