extends Node3D
## Paisagem sonora procedural e leve para cada interior de Aurélia.
## Texturas geradas localmente: não dependem de downloads nem de arquivos externos.
@export var estabelecimento_id := ""

const TAXA_AMOSTRAGEM := 22050
const DURACAO_SEGUNDOS := 4.0
const VOLUME_BASE_DB := -20.0

var player_ambiente: AudioStreamPlayer3D


func _ready() -> void:
	if estabelecimento_id.is_empty():
		push_warning("Paisagem sonora sem estabelecimento_id.")
		return
	var perfil := _obter_perfil(estabelecimento_id)
	if perfil.is_empty():
		return
	player_ambiente = AudioStreamPlayer3D.new()
	player_ambiente.name = "SomAmbiente_" + estabelecimento_id
	player_ambiente.stream = _gerar_loop_ambiente(perfil)
	player_ambiente.volume_db = float(perfil.get("volume_db", VOLUME_BASE_DB))
	player_ambiente.pitch_scale = 1.0
	player_ambiente.unit_size = 5.0
	player_ambiente.max_distance = 18.0
	player_ambiente.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player_ambiente.autoplay = true
	add_child(player_ambiente)
	player_ambiente.play()


func _obter_perfil(id: String) -> Dictionary:
	match id:
		"aurelia_ferraria":
			return {"tipo": "forja", "volume_db": -17.0}
		"aurelia_clinica":
			return {"tipo": "curandeiro", "volume_db": -25.0}
		"aurelia_mercado_armas":
			return {"tipo": "armas", "volume_db": -22.0}
		"aurelia_mercado_armaduras":
			return {"tipo": "armaduras", "volume_db": -23.0}
		"aurelia_alquimia":
			return {"tipo": "alquimia", "volume_db": -22.0}
		"aurelia_guilda":
			return {"tipo": "guilda", "volume_db": -26.0}
		"aurelia_biblioteca":
			return {"tipo": "biblioteca", "volume_db": -29.0}
		"aurelia_estalagem":
			return {"tipo": "estalagem", "volume_db": -23.0}
	return {}


func _gerar_loop_ambiente(perfil: Dictionary) -> AudioStreamWAV:
	var total := int(TAXA_AMOSTRAGEM * DURACAO_SEGUNDOS)
	var dados := PackedByteArray()
	dados.resize(total * 2)
	var tipo := str(perfil.get("tipo", ""))
	for indice in range(total):
		var tempo := float(indice) / float(TAXA_AMOSTRAGEM)
		var amostra := _amostra_perfil(tipo, tempo, indice)
		# Fade nas bordas para o loop repetir sem estalo audível.
		var borda := minf(1.0, minf(tempo / 0.08, (DURACAO_SEGUNDOS - tempo) / 0.08))
		amostra = clampf(amostra * borda, -0.92, 0.92)
		dados.encode_s16(indice * 2, int(round(amostra * 32767.0)))
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = TAXA_AMOSTRAGEM
	audio.stereo = false
	audio.data = dados
	audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.loop_begin = 0
	audio.loop_end = total
	return audio


func _amostra_perfil(tipo: String, tempo: float, indice: int) -> float:
	var ruido := _ruido_suave(indice)
	var modulacao := 0.55 + 0.45 * sin(TAU * 0.23 * tempo)
	match tipo:
		"forja":
			var batida := _pulso(tempo, 0.92, 0.055, 0.72) + _pulso(tempo + 0.31, 2.7, 0.035, 0.34)
			var metal := sin(TAU * (690.0 + 90.0 * sin(TAU * 1.7 * tempo)) * tempo) * batida
			return ruido * 0.075 + metal * 0.24 + sin(TAU * 47.0 * tempo) * 0.035
		"curandeiro":
			# Murmúrio distante e ininteligível, sem simular falas reconhecíveis.
			var vozes := sin(TAU * 118.0 * tempo + sin(TAU * 0.7 * tempo)) * 0.10
			vozes += sin(TAU * 173.0 * tempo + sin(TAU * 0.43 * tempo)) * 0.055
			return ruido * 0.035 * modulacao + vozes * modulacao + _pulso(tempo, 2.6, 0.045, 0.10)
		"armas":
			var tilintar := _pulso(tempo, 1.35, 0.025, 0.55)
			return ruido * 0.025 + sin(TAU * 980.0 * tempo) * tilintar * 0.18
		"armaduras":
			var tilintar := _pulso(tempo + 0.4, 2.1, 0.045, 0.5)
			return ruido * 0.035 + sin(TAU * 520.0 * tempo) * tilintar * 0.13
		"alquimia":
			var bolha := _pulso(tempo, 0.73, 0.09, 0.34)
			var tom := sin(TAU * (72.0 + 24.0 * sin(TAU * 0.8 * tempo)) * tempo)
			return ruido * 0.045 + tom * 0.12 + bolha * sin(TAU * 210.0 * tempo) * 0.22
		"guilda":
			var vozes := sin(TAU * 132.0 * tempo + sin(TAU * 0.5 * tempo)) * 0.055
			return ruido * 0.035 * modulacao + vozes * modulacao + _pulso(tempo + 0.2, 3.1, 0.035, 0.08)
		"biblioteca":
			var pagina := _pulso(tempo, 2.35, 0.16, 0.25)
			return ruido * 0.025 + pagina * _ruido_suave(indice + 97) * 0.16
		"estalagem":
			var vozes := sin(TAU * 105.0 * tempo + sin(TAU * 0.62 * tempo)) * 0.075
			var caneca := _pulso(tempo + 0.6, 2.8, 0.025, 0.20)
			return ruido * 0.055 + vozes * modulacao + caneca * sin(TAU * 740.0 * tempo) * 0.10
	return ruido * 0.02


func _pulso(tempo: float, intervalo: float, largura: float, intensidade: float) -> float:
	var fase := fposmod(tempo, intervalo)
	if fase >= largura:
		return 0.0
	var queda := 1.0 - fase / largura
	return queda * queda * intensidade


func _ruido_suave(indice: int) -> float:
	var x := float(indice)
	return (sin(x * 12.9898 + 78.233) * 0.55 + sin(x * 4.1414 + 17.17) * 0.30 + sin(x * 0.731 + 3.7) * 0.15) * 0.5
