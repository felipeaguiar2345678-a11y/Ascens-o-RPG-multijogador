extends SceneTree

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")


func _falhar(mensagem: String, mapa: Node) -> void:
	push_error(mensagem)
	if is_instance_valid(mapa):
		mapa.queue_free()
	quit(1)


func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var script_mapa := load("res://scripts/interface_mapa_mundo.gd") as Script
	if script_mapa == null:
		push_error("HUD do mapa não compilou.")
		quit(1)
		return
	var mapa: Control = script_mapa.new() as Control
	if mapa == null:
		push_error("A interface do mapa precisa ser um Control.")
		quit(1)
		return

	if not mapa.has_method("configurar") or not mapa.has_method("_desenhar_motivos_biomas") or not mapa.has_method("_desenhar_marcas_cartograficas"):
		push_error("A interface do mapa não expõe configuração e desenho cartográfico dos biomas.")
		mapa.free()
		quit(1)
		return

	# O mapa aberto e o minimapa devem representar a mesma geografia ativa:
	# apenas Floresta Arcana e Aurélia. Continentes futuros permanecem ocultos.
	var continentes_ativos: Array = mapa.call("obter_continentes_cartograficos_ativos")
	var ids_continentes: Array[String] = []
	for continente in continentes_ativos:
		ids_continentes.append(str(continente.get("id", "")))
	if ids_continentes != ["ocidente", "imperio"]:
		_falhar("A cartografia da mini versão deve mostrar somente Floresta Arcana e Aurélia: %s." % [ids_continentes], mapa)
		return

	var rotulos_ativos: Array = mapa.call("obter_rotulos_cartograficos_ativos")
	var nomes_rotulos: Array[String] = []
	for rotulo in rotulos_ativos:
		nomes_rotulos.append(str(rotulo.get("texto", "")))
	var rotulos_esperados: Array[String] = [
		"FLORESTA ARCANA", "AURÉLIA", "CLAREIRA INICIAL", "LAGO AURÉLIA", "MAR ETERNO"
	]
	if nomes_rotulos != rotulos_esperados:
		_falhar("O mapa deve rotular apenas áreas ativas e o Mar Eterno: %s." % [nomes_rotulos], mapa)
		return

	# O rótulo do Mar Eterno precisa estar sobre água navegável, não sobre
	# uma massa continental reservada à versão final.
	var posicao_mar := Vector2(1750.0, 700.0)
	if not GEOMETRIA.posicao_no_mar_navegavel_mini_versao(posicao_mar):
		_falhar("A posição cartográfica do Mar Eterno não pertence ao oceano navegável da mini versão.", mapa)
		return

	# Simula o enquadramento de 1280×720 usado na captura: nenhuma placa pode
	# desaparecer silenciosamente por ultrapassar a máscara circular do mapa.
	var centro_cartografico := Vector2(1280.0 * 0.54, 720.0 * 0.50)
	var raio_cartografico := minf(1280.0, 720.0) * 0.435
	var escala_cartografica := raio_cartografico / GEOMETRIA.RAIO_TERRA
	for rotulo in rotulos_ativos:
		var caixa_rotulo: Rect2 = mapa.call(
			"obter_caixa_rotulo_cartografico",
			str(rotulo.get("texto", "")),
			rotulo.get("posicao", Vector2.ZERO),
			centro_cartografico,
			escala_cartografica,
			Vector2.ZERO,
			raio_cartografico
		)
		if caixa_rotulo.size.x <= 0.0 or caixa_rotulo.size.y <= 0.0:
			_falhar("O rótulo %s fica fora da máscara circular do mapa." % str(rotulo.get("texto", "")), mapa)
			return

	var motivos_relevo: Array[Vector2] = mapa.call("obter_pontos_relevo_cartografico_ativo")
	if motivos_relevo.size() < 8:
		_falhar("A floresta precisa manter detalhes cartográficos próprios após ocultar territórios futuros.", mapa)
		return
	for ponto_relevo in motivos_relevo:
		if not GEOMETRIA.posicao_na_mini_versao(ponto_relevo):
			_falhar("Um motivo de relevo foi colocado fora da área terrestre liberada: %s." % [ponto_relevo], mapa)
			return
	mapa.configurar(null, {})
	root.add_child(mapa)
	await process_frame

	# HUD compacto: relógio independente à esquerda, minimapa reduzido e botão abaixo.
	var centro_minimapa: Vector2 = mapa.call("_centro_minimapa")
	var raio_minimapa: float = float(mapa.call("_raio_minimapa"))
	var caixa_relogio: Rect2 = mapa.call("_caixa_relogio_compacto")
	var caixa_botao: Rect2 = mapa.call("_caixa_botao_mapa")
	if raio_minimapa > 34.0 or centro_minimapa.x <= caixa_relogio.end.x or caixa_botao.position.y <= centro_minimapa.y + raio_minimapa or caixa_botao.size.distance_to(Vector2(32.0, 32.0)) > 0.01:
		push_error("O HUD deve manter relógio à esquerda, minimapa reduzido e atalho cartográfico circular abaixo.")
		mapa.queue_free()
		quit(1)
		return

	# O mostrador e os ponteiros precisam acompanhar todas as fases do ciclo acelerado.
	var casos_horario := [
		{"segundos": 0, "hora": "06:00", "minutos": 360.0},
		{"segundos": 3600, "hora": "12:00", "minutos": 720.0},
		{"segundos": 7200, "hora": "18:00", "minutos": 1080.0},
		{"segundos": 7800, "hora": "19:00", "minutos": 1140.0},
		{"segundos": 8400, "hora": "20:00", "minutos": 1200.0},
		{"segundos": 9600, "hora": "00:00", "minutos": 1440.0},
		{"segundos": 10800, "hora": "04:00", "minutos": 240.0},
		{"segundos": 11700, "hora": "05:00", "minutos": 300.0},
		{"segundos": 12600, "hora": "06:00", "minutos": 360.0}
	]
	for caso in casos_horario:
		var contexto := {"segundoNoCiclo": caso.segundos, "duracaoCicloSegundos": 12600}
		var hora_calculada := str(mapa.call("_calcular_hora_mostrador", contexto))
		var minutos_calculados := float(mapa.call("_minutos_desde_meia_noite", contexto))
		if hora_calculada != str(caso.hora) or not is_equal_approx(minutos_calculados, float(caso.minutos)):
			push_error("Relógio do minimapa incorreto em %s segundos: %s / %s minutos." % [caso.segundos, hora_calculada, minutos_calculados])
			mapa.queue_free()
			quit(1)
			return
	mapa.call("_abrir_mapa")
	await process_frame
	mapa.call("_fechar_mapa")
	await process_frame
	mapa.queue_free()
	await process_frame
	print("TESTE DO MAPA-MÚNDI: minimapa circular, desenho e navegação abrir/fechar aprovados.")
	quit(0)
