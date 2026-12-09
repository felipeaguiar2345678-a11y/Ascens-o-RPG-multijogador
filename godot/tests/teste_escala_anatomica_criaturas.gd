extends SceneTree

const VISUAL_CRIATURA = preload("res://scripts/criatura_errante_visual.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var casos := {
		"minúsculo": 0.52,
		"pequeno": 0.76,
		"médio": 1.0,
		"grande": 1.38,
		"enorme": 1.9,
		"gigante": 2.65,
		"colossal": 3.65
	}
	for porte in casos:
		var obtido := VISUAL_CRIATURA.obter_multiplicador_porte(porte)
		if not is_equal_approx(obtido, float(casos[porte])):
			_falhar("Multiplicador anatômico incorreto para porte: " + porte)
			return

	var dados := {"id":"teste_colosso","nome":"Colosso de Teste","porte":"colossal"}
	var visual_mapa := VISUAL_CRIATURA.new()
	visual_mapa.configurar(dados)
	if not is_equal_approx(visual_mapa.scale.x, 3.65):
		_falhar("Criatura colossal não recebeu a escala correta no mapa.")
		visual_mapa.free()
		return

	var visual_batalha := VISUAL_CRIATURA.new()
	visual_batalha.configurar_visual_combate(dados, 1.7)
	if not is_equal_approx(visual_batalha.scale.x, 3.65 * 1.7):
		_falhar("Batalha não preservou o porte colossal do mesmo indivíduo.")
		visual_mapa.free()
		visual_batalha.free()
		return

	var pequeno := VISUAL_CRIATURA.new()
	pequeno.configurar({"id":"teste_pequeno","porte":"pequeno"})
	if not (pequeno.scale.x < visual_mapa.scale.x):
		_falhar("Criatura pequena não ficou menor que a colossal.")
		visual_mapa.free()
		visual_batalha.free()
		pequeno.free()
		return

	visual_mapa.free()
	visual_batalha.free()
	pequeno.free()
	print("OK: portes distintos e escala colossal compartilhada entre mapa e batalha.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
