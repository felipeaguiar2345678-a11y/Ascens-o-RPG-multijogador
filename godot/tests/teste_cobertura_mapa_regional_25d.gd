extends SceneTree

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const PONTE = preload("res://scripts/ponte_coordenadas_25d.gd")
const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")

const CASOS := [
	{"nome":"Clareira Inicial","posicao":Vector2(1190.0, 1520.0),"ecossistema":"central","habitat":"planicie","terreno":"terrestre"},
	{"nome":"Floresta Arcana","posicao":Vector2(900.0, 1320.0),"ecossistema":"floresta_arcana","habitat":"floresta","terreno":"terrestre"},
	{"nome":"Aurelia","posicao":Vector2(1260.0, 1010.0),"ecossistema":"imperio","habitat":"urbano","terreno":"urbano"},
	{"nome":"Lago de Aurelia","posicao":Vector2(1530.0, 820.0),"ecossistema":"central","habitat":"agua_doce","terreno":"aquatico"},
	{"nome":"Rio principal","posicao":Vector2(1320.0, 1330.0),"ecossistema":"central","habitat":"rio","terreno":"aquatico"},
	{"nome":"Pantano das Sombras","posicao":Vector2(1870.0, 1440.0),"ecossistema":"sombras","habitat":"agua_pantanosa","terreno":"aquatico"},
	{"nome":"Deserto Ancestral","posicao":Vector2(600.0, 1700.0),"ecossistema":"deserto_ancestral","habitat":"areia","terreno":"terrestre"},
	{"nome":"Montanhas Gelidas","posicao":Vector2(1630.0, 542.0),"ecossistema":"montanhas_gelidas","habitat":"altitude","terreno":"terrestre"}
]


func _initialize() -> void:
	var gerenciador = GERENCIADOR.new()
	for caso: Dictionary in CASOS:
		var posicao: Vector2 = caso["posicao"]
		var contexto: Dictionary = AMBIENTES.obter_contexto(posicao)
		if contexto.is_empty():
			_falhar("%s não possui contexto ecológico no mapa autoritativo." % caso["nome"])
			gerenciador.free()
			return
		for campo in ["ecossistemaId", "habitat", "terreno"]:
			var esperado := str(caso["ecossistema"] if campo == "ecossistemaId" else caso[campo])
			if str(contexto.get(campo, "")) != esperado:
				_falhar("%s: %s esperado '%s', recebido '%s'." % [caso["nome"], campo, esperado, str(contexto.get(campo, ""))])
				gerenciador.free()
				return

		# Cada ponto do mapa autoritativo precisa cair em uma região 3D
		# reproduzível e voltar às mesmas coordenadas sem deriva.
		var local: Vector3 = PONTE.mundo_2d_para_local_3d(posicao)
		var restaurada: Vector2 = PONTE.local_3d_para_mundo_2d(local)
		if not restaurada.is_equal_approx(posicao):
			_falhar("%s perdeu precisão na conversão 2D/3D." % caso["nome"])
			gerenciador.free()
			return
		var chave := Vector2i(
			floori(local.x / gerenciador.tamanho_regiao_3d),
			floori(local.z / gerenciador.tamanho_regiao_3d)
		)
		var local_x: float = local.x - float(chave.x) * gerenciador.tamanho_regiao_3d
		var local_z: float = local.z - float(chave.y) * gerenciador.tamanho_regiao_3d
		var amostra: Vector2 = gerenciador._posicao_mundo(chave, local_x, local_z)
		if not amostra.is_equal_approx(posicao):
			_falhar("%s não foi localizado na região 3D correspondente." % caso["nome"])
			gerenciador.free()
			return

		var agua_esperada := str(caso["terreno"]) == "aquatico"
		if gerenciador.contexto_permite_superficie_agua(contexto) != agua_esperada:
			_falhar("%s recebeu classificação incorreta de superfície aquática." % caso["nome"])
			gerenciador.free()
			return
		var altura_terreno: float = gerenciador.calcular_altura_por_contexto(contexto, 0.35)
		var altura_ator: float = gerenciador.obter_altura_local_3d(Vector2(local.x, local.z))
		if not is_finite(altura_ator):
			_falhar("%s não conseguiu consultar a altura regional para o personagem." % caso["nome"])
			gerenciador.free()
			return
		if agua_esperada and altura_ator >= 0.42:
			_falhar("%s posicionaria o personagem acima do plano de água." % caso["nome"])
			gerenciador.free()
			return
		if not is_finite(altura_terreno) or altura_terreno < -0.5 or altura_terreno > 2.0:
			_falhar("%s recebeu altura 3D inválida: %s." % [caso["nome"], str(altura_terreno)])
			gerenciador.free()
			return
		if agua_esperada and altura_terreno >= 0.42:
			_falhar("%s possui terreno submerso acima do plano da água." % caso["nome"])
			gerenciador.free()
			return
		if str(caso["ecossistema"]) == "montanhas_gelidas" and altura_terreno <= 0.48:
			_falhar("Montanhas Gélidas não receberam relevo elevado.")
			gerenciador.free()
			return
		if agua_esperada and gerenciador.contexto_permite_vegetacao(contexto):
			_falhar("%s recebeu vegetação terrestre dentro da água." % caso["nome"])
			gerenciador.free()
			return
		print("OK: %s -> região %s, %s/%s." % [caso["nome"], str(chave), str(contexto.get("ecossistemaId", "")), str(contexto.get("habitat", ""))])

	gerenciador.free()
	print("OK: cobertura ecológica e conversão de coordenadas validadas em 8 áreas do mundo.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
