extends SceneTree

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")

const CASOS := [
	{"nome":"Floresta Arcana","posicao":Vector2(900.0, 1320.0),"ecossistema":"floresta_arcana"},
	{"nome":"Deserto Ancestral","posicao":Vector2(600.0, 1700.0),"ecossistema":"deserto_ancestral"},
	{"nome":"Montanhas Gelidas","posicao":Vector2(1630.0, 542.0),"ecossistema":"montanhas_gelidas"},
	{"nome":"Pantano das Sombras","posicao":Vector2(1870.0, 1440.0),"ecossistema":"sombras"},
	{"nome":"Aurelia","posicao":Vector2(1260.0, 1010.0),"ecossistema":"imperio"}
]


func _initialize() -> void:
	var gerenciador = GERENCIADOR.new()
	gerenciador._ready()
	var cores: Array[Color] = []
	for caso: Dictionary in CASOS:
		var contexto: Dictionary = AMBIENTES.obter_contexto(caso["posicao"])
		if str(contexto.get("ecossistemaId", "")) != str(caso["ecossistema"]):
			_falhar("%s não corresponde ao ecossistema esperado." % caso["nome"])
			gerenciador.free()
			return
		var cor: Color = gerenciador._cor_bioma(contexto, caso["posicao"])
		if not is_finite(cor.r) or not is_finite(cor.g) or not is_finite(cor.b):
			_falhar("%s produziu cor de terreno inválida." % caso["nome"])
			gerenciador.free()
			return
		cores.append(cor)
		print("OK: %s recebeu identidade cromática %s." % [caso["nome"], str(cor)])

	for i in range(cores.size()):
		for j in range(i + 1, cores.size()):
			if cores[i].is_equal_approx(cores[j]):
				_falhar("%s e %s receberam a mesma cor-base de terreno." % [CASOS[i]["nome"], CASOS[j]["nome"]])
				gerenciador.free()
				return

	gerenciador.free()
	print("OK: cinco biomas possuem identidades cromáticas distintas.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
