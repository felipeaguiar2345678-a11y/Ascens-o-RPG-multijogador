extends SceneTree
## Verifica carregamento de criatura 3D e câmera proporcional ao porte.

const PALCO = preload("res://scripts/palco_combate_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var palco := PALCO.new()
	root.add_child(palco)
	await process_frame
	palco.sincronizar_criaturas([{
		"id":"teste_colossal",
		"vida":100,
		"porte":"colossal",
		"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}], "teste_colossal")
	await process_frame
	if palco.quantidade_modelos != 1:
		_falhar("O palco não instanciou o modelo local da criatura.")
		return
	var distancia_colossal := palco.distancia_camera_atual
	if distancia_colossal < 17.0:
		_falhar("A criatura colossal não afastou suficientemente a câmera.")
		return
	palco.sincronizar_criaturas([{
		"id":"teste_pequeno",
		"vida":100,
		"porte":"pequeno",
		"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}], "teste_pequeno")
	await process_frame
	if palco.distancia_camera_atual >= distancia_colossal:
		_falhar("A câmera não aproximou o enquadramento para a criatura pequena.")
		return
	if palco.camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_falhar("O palco de combate não está usando perspectiva.")
		return

	# Espécies sem modelo 3D aprovado devem reutilizar a anatomia do mapa.
	palco.sincronizar_criaturas([{
		"id":"aranha_teste",
		"vida":100,
		"nome":"Aranha Arcana",
		"especieId":"aranha_arcana",
		"porte":"medio",
		"mutacoes":[{"id":"olhos_arcanos"}],
		"identidadeVisual":{"corBase":"#55aadd"}
	}], "aranha_teste")
	await process_frame
	if palco.quantidade_modelos != 1 or palco.quantidade_projecoes != 1:
		_falhar("O combate não criou a projeção anatômica para a espécie sem modelo 3D.")
		return
	var ator_projetado: Node3D = palco.atores.get("aranha_teste") as Node3D
	if ator_projetado == null or ator_projetado.get_node_or_null("ViewportCriaturaCombate25D") == null:
		_falhar("A criatura sem modelo não recebeu seu SubViewport transparente.")
		return
	var billboard := ator_projetado.get_node_or_null("ProjecaoCriaturaCombate") as Sprite3D
	if billboard == null or billboard.texture == null or not billboard.billboard == BaseMaterial3D.BILLBOARD_ENABLED:
		_falhar("A projeção da criatura não está renderizada como billboard 3D.")
		return
	var origem_visual := billboard.get_meta("origem_visual_2d") as Node2D
	if origem_visual == null or origem_visual.get_script() != load("res://scripts/criatura_errante_visual.gd"):
		_falhar("O combate não reutilizou a anatomia visual oficial da criatura.")
		return
	var perfil_atualizado := {
		"id":"aranha_teste",
		"vida":85,
		"nome":"Aranha Arcana",
		"especieId":"aranha_arcana",
		"porte":"medio",
		"mutacoes":[{"id":"olhos_arcanos"},{"id":"carapaca_reforcada"}],
		"identidadeVisual":{"corBase":"#bb66dd"}
	}
	palco.sincronizar_criaturas([perfil_atualizado], "aranha_teste")
	await process_frame
	var billboard_atualizado := ator_projetado.get_node_or_null("ProjecaoCriaturaCombate") as Sprite3D
	if billboard_atualizado == null or billboard_atualizado.get_meta("origem_visual_2d") != origem_visual:
		_falhar("A atualização do snapshot recriou a criatura e interrompeu sua continuidade visual.")
		return
	if str(origem_visual.get("identidade_visual").get("corBase", "")) != "#bb66dd":
		_falhar("A identidade visual autoritativa não foi sincronizada no combate.")
		return
	palco.sincronizar_criaturas([], "")
	await process_frame
	if palco.quantidade_modelos != 0 or palco.quantidade_projecoes != 0:
		_falhar("O palco manteve criaturas projetadas após o snapshot autoritativo vazio.")
		return

	print("OK: combate prioriza modelos 3D e projeta a anatomia 2D das demais espécies, preservando identidade e continuidade.")
	palco.queue_free()
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
