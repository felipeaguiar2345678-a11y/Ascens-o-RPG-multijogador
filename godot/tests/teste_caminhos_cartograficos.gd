extends SceneTree

const Cartografia = preload("res://scripts/interface_mapa_mundo.gd")

func _initialize() -> void:
	var pontos := PackedVector2Array([
		Vector2(10.0, 20.0),
		Vector2(40.0, 65.0),
		Vector2(82.0, 48.0),
		Vector2(115.0, 90.0)
	])
	var suavizado: PackedVector2Array = Cartografia.suavizar_caminho_cartografico(pontos, 8)
	if suavizado.size() != 25:
		_falhar("O caminho suavizado não gerou a densidade de amostras esperada.")
		return
	if not suavizado[0].is_equal_approx(pontos[0]) or not suavizado[suavizado.size() - 1].is_equal_approx(pontos[pontos.size() - 1]):
		_falhar("A suavização alterou os pontos inicial ou final do curso.")
		return
	for ponto in suavizado:
		if not is_finite(ponto.x) or not is_finite(ponto.y):
			_falhar("A suavização produziu coordenadas não finitas.")
			return
	if Cartografia.suavizar_caminho_cartografico(PackedVector2Array([Vector2.ZERO, Vector2.ONE]), 8).size() != 2:
		_falhar("Caminhos curtos devem permanecer válidos.")
		return
	print("TESTE DE CARTOGRAFIA: cursos suaves, extremos preservados e amostras válidas.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE CARTOGRAFIA: " + mensagem)
	quit(1)
