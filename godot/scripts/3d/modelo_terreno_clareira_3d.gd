extends RefCounted
class_name ModeloTerrenoClareira3D

## Fonte única e determinística da altura do terreno da Clareira.
const SEMENTE_TERRENO: int = 73421
var _ruido := FastNoiseLite.new()

func _init() -> void:
	_ruido.seed = SEMENTE_TERRENO
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.frequency = 0.045
	_ruido.fractal_octaves = 4
	_ruido.fractal_lacunarity = 2.0
	_ruido.fractal_gain = 0.42

func altura(x: float, z: float) -> float:
	if not is_finite(x) or not is_finite(z):
		return NAN
	var distancia_centro := Vector2(x - 40.0, z - 40.0).length()
	var ondulacao := _ruido.get_noise_2d(x, z) * 1.35
	var relevo_medio := _ruido.get_noise_2d(x * 3.0 + 173.0, z * 3.0 - 97.0) * 0.32
	var borda := smoothstep(25.0, 56.0, distancia_centro)
	var colinas := _ruido.get_noise_2d(x * 0.42 + 91.0, z * 0.42 - 37.0) * 1.08
	return ondulacao + relevo_medio + borda * (0.38 + colinas)
