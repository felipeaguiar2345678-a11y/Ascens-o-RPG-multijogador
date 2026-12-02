extends ColorRect
## Camada de iluminação do cenário. Fica acima do mundo e abaixo do HUD.

var contexto: Dictionary = {"periodo":"dia","eventoCeleste":{"id":"nenhum"}}
var cor_atual := Color(0, 0, 0, 0)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = cor_atual
	set_process(true)

func atualizar_contexto(novo_contexto: Dictionary) -> void:
	contexto = novo_contexto.duplicate(true)

func _process(delta: float) -> void:
	var periodo := str(contexto.get("periodo", "dia"))
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum"))
	var alvo := Color(0, 0, 0, 0)
	match periodo:
		"crepusculo":
			alvo = Color("#6f321d", 0.12)
		"noite":
			alvo = Color("#101b45", 0.48)
		"madrugada":
			alvo = Color("#1d315e", 0.38)
	if "eclipse" in evento_id:
		alvo = alvo.lerp(Color("#090d20", 0.62), 0.72)
	elif "lua_de_sangue" in evento_id:
		alvo = alvo.lerp(Color("#501b27", 0.30), 0.42)
	var peso := 1.0 - exp(-delta / 4.0)
	cor_atual = cor_atual.lerp(alvo, peso)
	color = cor_atual
