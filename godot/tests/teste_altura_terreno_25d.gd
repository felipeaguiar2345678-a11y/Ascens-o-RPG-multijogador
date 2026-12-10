extends SceneTree
## Confere que a amostragem do servidor reproduz o mesmo relevo usado pela malha regional.

const GERENCIADOR_TERRAIN = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const AMOSTRADOR = preload("res://scripts/sistema_altura_terreno_25d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var terreno := Node3D.new()
	terreno.set_script(GERENCIADOR_TERRAIN)
	root.add_child(terreno)
	var amostrador = AMOSTRADOR.new()
	await process_frame
	var pontos_mundo := [Vector2(1190.0, 1400.0), Vector2(1190.0, 1520.0), Vector2(700.0, 900.0), Vector2(1600.0, 1100.0), Vector2(900.0, 1450.0)]
	for ponto in pontos_mundo:
		var local := COORDENADAS.mundo_2d_para_local_3d(ponto)
		var altura_malha := float(terreno.call("obter_altura_local_3d", Vector2(local.x, local.z)))
		var altura_servidor := float(amostrador.call("obter_altura", local))
		if absf(altura_malha - altura_servidor) > 0.0001:
			var mundo_servidor := COORDENADAS.local_3d_para_mundo_2d(local)
			var contexto_malha: Dictionary = AMBIENTES.obter_contexto(ponto)
			var contexto_servidor: Dictionary = AMBIENTES.obter_contexto(mundo_servidor)
			var ruido_malha: FastNoiseLite = terreno.get("_ruido")
			var ruido_servidor: FastNoiseLite = amostrador.get("_ruido")
			var amostra_ruido_malha := ruido_malha.get_noise_2d(ponto.x, ponto.y)
			var amostra_ruido_servidor := ruido_servidor.get_noise_2d(mundo_servidor.x, mundo_servidor.y)
			print("ALTURA_DIVERGENTE ponto=", ponto, " local=", local, " mundo_servidor=", mundo_servidor)
			print("ALTURA_DIVERGENTE malha=", altura_malha, " servidor=", altura_servidor)
			print("ALTURA_DIVERGENTE contexto_malha=", contexto_malha, " contexto_servidor=", contexto_servidor)
			print("ALTURA_DIVERGENTE ruido_malha=", amostra_ruido_malha, " ruido_servidor=", amostra_ruido_servidor)
			print("ALTURA_DIVERGENTE costa_malha=", GEOMETRIA.distancia_assinada_a_costa(ponto), " costa_servidor=", GEOMETRIA.distancia_assinada_a_costa(mundo_servidor))
			_falhar("A autoridade calculou altura diferente da malha em " + str(ponto))
			return
	terreno.queue_free()
	print("OK: amostragem determinística do servidor idêntica ao terreno regional em cinco pontos.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE ALTURA TERRENO 3D: " + mensagem)
	quit(1)
