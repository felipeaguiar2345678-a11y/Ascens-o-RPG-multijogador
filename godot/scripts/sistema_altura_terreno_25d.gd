extends RefCounted
## Amostragem determinística de altura usada tanto pela malha 3D quanto pela autoridade do servidor.
## Mantém a mesma semente, frequência, tipo e perfil de ruído do gerenciador regional.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")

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
	return _calcular_altura_por_contexto(contexto, ruido, mundo_2d)


func _calcular_altura_por_contexto(contexto: Dictionary, ruido: float, mundo: Vector2) -> float:
	if contexto.is_empty():
		return ruido * 0.16
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var habitat := str(contexto.get("habitat", ""))
	var terreno := str(contexto.get("terreno", ""))
	var e_agua := terreno == "aquatico" or bool(contexto.get("agua", false))
	var peso_lagoa_pantano := AMBIENTES.peso_agua_pantano(mundo) if ecossistema == "sombras" else 0.0
	var altura_perfil: float
	if e_agua:
		altura_perfil = -0.24 + ruido * 0.075
	else:
		match ecossistema:
			"montanhas_gelidas":
				altura_perfil = 0.48 + absf(ruido) * 0.92 + ruido * 0.28
			"deserto_ancestral":
				altura_perfil = 0.10 + ruido * 0.22
			"floresta_arcana":
				altura_perfil = 0.06 + ruido * 0.30
			"sombras":
				altura_perfil = -0.02 + ruido * (0.20 if habitat == "lama" else 0.26)
			"imperio":
				altura_perfil = ruido * 0.09
			"mar_eternal":
				altura_perfil = -0.24 + ruido * 0.075
			"central":
				altura_perfil = ruido * 0.18
			_:
				altura_perfil = ruido * 0.16

	# Replica a transição costeira usada pela malha regional. Lagos, rios e
	# pântanos mantêm seus perfis; somente oceano aberto e litoral continental
	# participam da mistura gradual entre água e terra.
	if ecossistema == "sombras" and peso_lagoa_pantano > 0.0:
		var altura_lama := -0.02 + ruido * 0.20
		var altura_agua_pantano := -0.24 + ruido * 0.075
		return lerpf(altura_lama, altura_agua_pantano, peso_lagoa_pantano)
	if e_agua and habitat != "mar_aberto" and ecossistema != "mar_eternal":
		return altura_perfil
	var distancia_costa := GEOMETRIA.distancia_assinada_a_costa(mundo)
	if not is_finite(distancia_costa) or absf(distancia_costa) >= 80.0:
		return altura_perfil
	var peso_terra := smoothstep(-80.0, 80.0, distancia_costa)
	var altura_mar := -0.24 + ruido * 0.075
	var altura_terra := ruido * 0.18 if e_agua else altura_perfil
	return lerpf(altura_mar, altura_terra, peso_terra)
