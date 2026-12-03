extends SceneTree

const MapaTiled = preload("res://scripts/mapa_tiled_runtime.gd")

func _initialize() -> void:
	var arquivo := FileAccess.open("res://maps/clareira_inicial.tmj", FileAccess.READ)
	if arquivo == null:
		_falhar("Não foi possível abrir clareira_inicial.tmj.")
		return
	var mapa: Variant = JSON.parse_string(arquivo.get_as_text())
	if not mapa is Dictionary:
		_falhar("O mapa Tiled não contém JSON válido.")
		return

	var camadas_floresta := 0
	var objetos_preservados := 0
	var objetos_filtrados := 0
	for camada in mapa.get("layers", []):
		if not camada is Dictionary or str(camada.get("type", "")) != "objectgroup":
			continue
		var nome_camada := str(camada.get("name", ""))
		# O mapa também contém grupos próprios da clareira; este teste mede
		# exclusivamente a filtragem das três camadas da Floresta Arcana.
		if not nome_camada.begins_with("Floresta_Arcana/"):
			continue
		camadas_floresta += 1
		for objeto in camada.get("objects", []):
			if not objeto is Dictionary:
				continue
			var ponto_base := Vector2(
				float(objeto.get("x", 0.0)) + float(objeto.get("width", 0.0)) * 0.5,
				float(objeto.get("y", 0.0))
			)
			if MapaTiled.posicao_pertence_a_floresta_arcana(ponto_base):
				objetos_preservados += 1
			else:
				objetos_filtrados += 1

	if camadas_floresta != 3:
		_falhar("O mapa precisa manter as três camadas autorais da Floresta Arcana.")
		return
	if objetos_preservados < 12 or objetos_filtrados < 20:
		_falhar("O filtro não separou objetos suficientes: mantidos=%d removidos=%d." % [objetos_preservados, objetos_filtrados])
		return

	if not MapaTiled.posicao_pertence_a_floresta_arcana(Vector2(650.0, 1320.0)):
		_falhar("Uma posição interna da Floresta Arcana foi rejeitada.")
		return
	for ponto_fora in [Vector2(650.0, 1740.0), Vector2(1870.0, 1440.0), Vector2(1325.0, 585.0), Vector2(1400.0, 2040.0)]:
		if MapaTiled.posicao_pertence_a_floresta_arcana(ponto_fora):
			_falhar("Uma posição de outro bioma foi aceita como Floresta Arcana: " + str(ponto_fora))
			return

	print("TESTE DE FILTRO TILED: %d objetos mantidos na Floresta Arcana e %d removidos de outros biomas." % [objetos_preservados, objetos_filtrados])
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE FILTRO TILED: " + mensagem)
	quit(1)
