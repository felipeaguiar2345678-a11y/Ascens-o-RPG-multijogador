extends RefCounted
## Amostragem determinística de altura usada tanto pela malha 3D quanto pela autoridade do servidor.
## Mantém a mesma semente, frequência, tipo e perfil de ruído do gerenciador regional.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")

var _ruido := FastNoiseLite.new()

func _init() -> void:
	_ruido.seed = 25072026
	_ruido.frequency = 0.018
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.fractal_octaves = 3
	_ruido.fractal_gain = 0.42


func obter_altura(posicao_local_3d: Vector3) -> float:
	if not is_finite(posicao_local_3d.x) or not is_finite(posicao_local_3d.z):
		return 0.0
	var mundo_2d := COORDENADAS.local_3d_para_mundo_2d(posicao_local_3d)
	var contexto: Dictionary = AMBIENTES.obter_contexto(mundo_2d)
	var ruido := _ruido.get_noise_2d(mundo_2d.x, mundo_2d.y)
	return _calcular_altura_por_contexto(contexto, ruido)


func _calcular_altura_por_contexto(contexto: Dictionary, ruido: float) -> float:
	if contexto.is_empty():
		return ruido * 0.16
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var habitat := str(contexto.get("habitat", ""))
	var terreno := str(contexto.get("terreno", ""))
	if terreno == "aquatico" or bool(contexto.get("agua", false)):
		return -0.24 + ruido * 0.075
	match ecossistema:
		"montanhas_gelidas":
			return 0.48 + absf(ruido) * 0.92 + ruido * 0.28
		"deserto_ancestral":
			return 0.10 + ruido * 0.22
		"floresta_arcana":
			return 0.06 + ruido * 0.30
		"sombras":
			return -0.02 + ruido * (0.20 if habitat == "lama" else 0.26)
		"imperio":
			return ruido * 0.09
		"mar_eternal":
			return -0.18 + ruido * 0.08
		"central":
			return ruido * 0.18
	return ruido * 0.16
