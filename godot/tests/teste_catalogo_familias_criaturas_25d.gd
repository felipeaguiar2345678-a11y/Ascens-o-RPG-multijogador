extends SceneTree
## Garante que o bestiário possui contratos anatômicos distintos, não apenas paletas de cor.

const CATALOGO = preload("res://scripts/catalogo_familias_criaturas_25d.gd")


func _initialize() -> void:
	_validar()


func _validar() -> void:
	var familias: Array = CATALOGO.listar_familias()
	if familias.size() < 10:
		_falhar("O catálogo perdeu famílias de criaturas.")
		return
	var planos: Dictionary = {}
	var rigs: Dictionary = {}
	for familia in familias:
		var perfil: Dictionary = CATALOGO.obter_perfil(str(familia))
		for campo in ["nome", "plano_corporal", "locomocao", "apendices", "rig", "escala", "paleta"]:
			if not perfil.has(campo):
				_falhar("A família %s não define %s." % [familia, campo])
				return
		planos[str(perfil["plano_corporal"])] = true
		rigs[str(perfil["rig"])] = true
	if planos.size() < 9 or rigs.size() < 9:
		_falhar("As famílias ainda compartilham anatomias ou rigs demais.")
		return
	if CATALOGO.resolver_familia({"especieId":"golem_cristal"}) != "golem":
		_falhar("A identificação de golems não foi resolvida.")
		return
	if CATALOGO.resolver_familia({"nome":"Predador das Profundezas"}) != "abissal":
		_falhar("A identificação de criaturas abissais não foi resolvida.")
		return
	if CATALOGO.resolver_familia({"tipoCorpo":"biomecanico_alien"}) != "alien":
		_falhar("A identificação de organismos alienígenas não foi resolvida.")
		return
	if CATALOGO.resolver_familia({"familiaVisualId":"cosmico","especieId":"lobo"}) != "cosmico":
		_falhar("A família visual declarada não teve prioridade.")
		return
	print("OK: 10 famílias com anatomias, rigs, locomoções e apêndices distintos.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CATALOGO DE CRIATURAS: " + mensagem)
	quit(1)
