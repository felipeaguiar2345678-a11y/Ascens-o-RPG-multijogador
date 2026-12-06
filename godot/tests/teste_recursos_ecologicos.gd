extends SceneTree
const Recursos = preload("res://scripts/sistema_recursos_ecologicos.gd")
const RepositorioRecursos = preload("res://scripts/repositorio_recursos_ecologicos_servidor.gd")

class CatalogoCriaturasTeste:
	extends RefCounted
	func listar_todas_as_criaturas_catalogadas() -> Array:
		return [{
			"ecologia": {
				"recursosAmbientais": [{
					"id":"frutos_da_floresta","capacidade":100.0,"quantidadeInicial":20.0,
					"recuperacaoPorDia":10.0,"consumoPorIndividuoDia":2.0,
					"especiesConsumidoras":["cervo_florestal"]
				}]
			}
		}]

class CatalogoCompartilhadoTeste:
	extends RefCounted
	var parametros_incompativeis := false
	func listar_todas_as_criaturas_catalogadas() -> Array:
		var segunda_capacidade := 120.0 if parametros_incompativeis else 100.0
		return [
			{"id":"cervo","ecologia":{"recursosAmbientais":[{"id":"flora_compartilhada","capacidade":100.0,"quantidadeInicial":50.0,"recuperacaoPorDia":10.0,"consumoPorIndividuoDia":2.0,"especiesConsumidoras":["cervo"]}]}},
			{"id":"coelho","ecologia":{"recursosAmbientais":[{"id":"flora_compartilhada","capacidade":segunda_capacidade,"quantidadeInicial":50.0,"recuperacaoPorDia":10.0,"consumoPorIndividuoDia":2.0,"especiesConsumidoras":["coelho"]}]}}
		]

func _initialize() -> void:
	var configs := [{
		"id":"frutos_da_floresta","capacidade":100.0,"quantidadeInicial":20.0,
		"recuperacaoPorDia":10.0,"consumoPorIndividuoDia":2.0,
		"especiesConsumidoras":["cervo_florestal","raposa"]
	}]
	if not Recursos.validar_configuracoes(configs):
		_falhar("Configuração ambiental válida foi rejeitada."); return
	var catalogo_compartilhado := CatalogoCompartilhadoTeste.new()
	var repo_compartilhado := RepositorioRecursos.new("user://nao_usado_compartilhado.json", catalogo_compartilhado)
	var pools_compartilhados := repo_compartilhado.obter_configuracoes_compartilhadas()
	if pools_compartilhados.size() != 1 or pools_compartilhados[0].get("especiesConsumidoras", []).size() != 2:
		_falhar("O repositório não consolidou os consumidores de um pool compartilhado."); return
	catalogo_compartilhado.parametros_incompativeis = true
	if not repo_compartilhado.obter_configuracoes_compartilhadas().is_empty():
		_falhar("O repositório aceitou espécies com parâmetros divergentes para o mesmo pool."); return
	var catalogo_amplo := []
	for indice_fonte in range(40):
		catalogo_amplo.append({
			"id":"fonte_habitat_%02d" % indice_fonte,
			"capacidade":100.0,
			"quantidadeInicial":50.0,
			"recuperacaoPorDia":5.0,
			"consumoPorIndividuoDia":1.0,
			"especiesConsumidoras":["especie_%02d" % indice_fonte]
		})
	if not Recursos.validar_configuracoes(catalogo_amplo):
		_falhar("O catálogo rejeitou mais de 32 pools válidos de habitats distintos."); return
	var estado := Recursos.criar_estado(configs, 1000)
	var estado_legado := {"recursos":{"frutos_da_floresta":{"quantidade":12.0,"ultimaAtualizacaoUnix":900}}}
	var configs_migrados := configs.duplicate(true)
	configs_migrados.append({
		"id":"biomassa_aquatica","capacidade":150.0,"quantidadeInicial":100.0,
		"recuperacaoPorDia":12.0,"consumoPorIndividuoDia":2.5,
		"especiesConsumidoras":["peixe_teste"]
	})
	var migracao := Recursos.migrar_estado_configuracoes(estado_legado, configs_migrados, 1000)
	if not bool(migracao.get("ok", false)):
		_falhar("A migração aditiva de fontes ambientais falhou."); return
	var estado_migrado: Dictionary = migracao.get("estado", {})
	if absf(float(estado_migrado.get("recursos", {}).get("frutos_da_floresta", {}).get("quantidade", -1.0)) - 12.0) > 0.001:
		_falhar("A migração não preservou o estoque antigo."); return
	if absf(float(estado_migrado.get("recursos", {}).get("biomassa_aquatica", {}).get("quantidade", -1.0)) - 100.0) > 0.001:
		_falhar("A nova fonte não recebeu o estoque inicial configurado."); return
	var estado_desconhecido := {"recursos":{"fonte_estranha":{"quantidade":1.0,"ultimaAtualizacaoUnix":900}}}
	if bool(Recursos.migrar_estado_configuracoes(estado_desconhecido, configs_migrados, 1000).get("ok", false)):
		_falhar("A migração descartou silenciosamente uma fonte desconhecida."); return
	var proibido := Recursos.consumir_unidades(estado, configs, "frutos_da_floresta", "lobo", 1.0)
	if bool(proibido.get("ok", false)):
		_falhar("Espécie sem dieta declarada consumiu o recurso."); return
	var consumo := Recursos.consumir_unidades(estado, configs, "frutos_da_floresta", "cervo_florestal", 5.0)
	if not bool(consumo.get("ok", false)) or absf(float(consumo["estado"]["recursos"]["frutos_da_floresta"]["quantidade"]) - 15.0) > 0.001:
		_falhar("Consumo autorizado não foi descontado."); return
	var periodo := Recursos.processar_periodo(estado, configs, "cervo_florestal", 5, 87400)
	if not bool(periodo.get("ok", false)):
		_falhar("Avanço do recurso falhou."); return
	var fonte: Dictionary = periodo["estado"]["recursos"]["frutos_da_floresta"]
	if absf(float(fonte["quantidade"]) - 20.0) > 0.001:
		_falhar("Recuperação e consumo do período foram calculados incorretamente."); return
	if float(periodo["disponibilidade"]) < 0.99:
		_falhar("Oferta suficiente não foi reconhecida."); return
	var insuficiente := Recursos.consumir_unidades(estado, configs, "frutos_da_floresta", "raposa", 1000.0)
	if bool(insuficiente.get("ok", false)):
		_falhar("Permitiu consumir mais do que o estoque disponível."); return
	var territorio := {"centro":{"x":100.0,"y":100.0},"raio":20.0}
	var cicatriz := [{"x":100.0,"y":100.0,"raio":100.0,"intensidade":1.0,"criadoUnix":1000,"expiraUnix":87400}]
	var pressao_inicial := Recursos.calcular_pressao_habitat(cicatriz, territorio, 1000)
	if pressao_inicial < 0.99:
		_falhar("A devastação não reduziu a oferta do habitat atingido."); return
	var pressao_distante := Recursos.calcular_pressao_habitat(cicatriz, {"centro":{"x":1000.0,"y":1000.0},"raio":20.0}, 1000)
	if pressao_distante != 0.0:
		_falhar("A devastação afetou o estoque de um habitat distante."); return
	var pressao_recuperacao := Recursos.calcular_pressao_habitat(cicatriz, territorio, 44200)
	if pressao_recuperacao >= pressao_inicial:
		_falhar("A oferta natural não começou a se recuperar com o terreno."); return
	var pressao_expirada := Recursos.calcular_pressao_habitat(cicatriz, territorio, 87400)
	if pressao_expirada != 0.0:
		_falhar("A cicatriz expirada continua reduzindo alimento."); return
	var duplicado := configs.duplicate(true)
	duplicado.append(configs[0].duplicate(true))
	if Recursos.validar_configuracoes(duplicado):
		_falhar("Aceitou duas fontes com o mesmo ID."); return
	var nan_config := configs.duplicate(true)
	nan_config[0]["capacidade"] = NAN
	if Recursos.validar_configuracoes(nan_config):
		_falhar("Aceitou capacidade NaN na configuração."); return
	var nan_recuperacao := configs.duplicate(true)
	nan_recuperacao[0]["recuperacaoPorDia"] = NAN
	if Recursos.validar_configuracoes(nan_recuperacao):
		_falhar("Aceitou recuperação NaN na configuração."); return
	var estado_corrompido := estado.duplicate(true)
	estado_corrompido["recursos"]["frutos_da_floresta"]["quantidade"] = NAN
	if Recursos.validar_estado(estado_corrompido, configs):
		_falhar("Aceitou estoque persistido com quantidade NaN."); return
	var fonte_inesperada := estado.duplicate(true)
	fonte_inesperada["recursos"]["fonte_nao_declarada"] = {"quantidade": 10.0, "ultimaAtualizacaoUnix": 1000}
	if Recursos.validar_estado(fonte_inesperada, configs):
		_falhar("Aceitou fonte ambiental que não existe no catálogo."); return
	if bool(Recursos.processar_periodo(estado_corrompido, configs, "cervo_florestal", 1, 87400).get("ok", false)):
		_falhar("Processou estoque persistido corrompido."); return
	if bool(Recursos.consumir_unidades(estado_corrompido, configs, "frutos_da_floresta", "cervo_florestal", 1.0).get("ok", false)):
		_falhar("Permitiu consumo a partir de estoque corrompido."); return
	# O servidor pode ficar desligado por três dias: os estoques devem
	# recuperar e alimentar a população pelo intervalo real, sem duplicação.
	var caminho_offline := "user://teste_recursos_offline_tres_dias.json"
	for sufixo in ["", ".bak", ".tmp"]:
		var alvo_arquivo: String = caminho_offline + str(sufixo)
		if FileAccess.file_exists(alvo_arquivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(alvo_arquivo))
	var repositorio_offline := RepositorioRecursos.new(caminho_offline, CatalogoCriaturasTeste.new())
	var grupo_consumidor := {"grupoId":"cervos_teste","especieId":"cervo_florestal","territorio":{"centro":{"x":100.0,"y":100.0},"raio":30.0},"individuos":[]}
	for indice in range(5):
		grupo_consumidor["individuos"].append({"vivo":true})
	var inicializacao_offline := repositorio_offline.processar_tick([grupo_consumidor], 1000)
	if not bool(inicializacao_offline.get("ok", false)):
		_falhar("Não inicializou o relógio persistente do recurso offline."); return
	var recuperacao_tres_dias := repositorio_offline.processar_tick([grupo_consumidor], 1000 + 3 * 86400)
	if not bool(recuperacao_tres_dias.get("ok", false)) or absf(float(recuperacao_tres_dias.get("diasProcessados", 0.0)) - 3.0) > 0.001:
		_falhar("O estoque ecológico não recuperou os três dias de ausência."); return
	var estoque_recuperado: Dictionary = recuperacao_tres_dias.get("estoques", {}).get("frutos_da_floresta", {})
	if absf(float(estoque_recuperado.get("quantidade", -1.0)) - 20.0) > 0.001:
		_falhar("A recuperação e o consumo da população durante os três dias foram calculados incorretamente."); return
	# Um mundo sem grupos de fauna ainda precisa recuperar seus recursos pelo tempo real.
	var caminho_sem_fauna := "user://teste_recursos_sem_fauna.json"
	for sufixo_sem_fauna in ["", ".bak", ".tmp"]:
		var alvo_sem_fauna: String = caminho_sem_fauna + str(sufixo_sem_fauna)
		if FileAccess.file_exists(alvo_sem_fauna):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(alvo_sem_fauna))
	var repo_sem_fauna := RepositorioRecursos.new(caminho_sem_fauna, CatalogoCriaturasTeste.new())
	var primeiro_tick_sem_fauna := repo_sem_fauna.processar_tick([], 300000)
	var tick_tres_dias_sem_fauna := repo_sem_fauna.processar_tick([], 300000 + 3 * 86400)
	if not bool(primeiro_tick_sem_fauna.get("ok", false)) or not bool(tick_tres_dias_sem_fauna.get("ok", false)):
		_falhar("O ciclo de recursos falhou sem grupos de fauna."); return
	if absf(float(tick_tres_dias_sem_fauna.get("diasProcessados", 0.0)) - 3.0) > 0.001:
		_falhar("O relógio dos recursos não avançou na ausência de fauna."); return
	var estoque_sem_fauna: Dictionary = tick_tres_dias_sem_fauna.get("estoques", {}).get("frutos_da_floresta", {})
	if absf(float(estoque_sem_fauna.get("quantidade", -1.0)) - 50.0) > 0.001 or int(estoque_sem_fauna.get("ultimaAtualizacaoUnix", -1)) != 300000 + 3 * 86400:
		_falhar("A recuperação ambiental sem fauna não preservou quantidade e timestamp."); return
	for sufixo_limpeza_sem_fauna in ["", ".bak", ".tmp"]:
		var arquivo_limpeza_sem_fauna: String = caminho_sem_fauna + str(sufixo_limpeza_sem_fauna)
		if FileAccess.file_exists(arquivo_limpeza_sem_fauna):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo_limpeza_sem_fauna))
	var repeticao_offline := repositorio_offline.processar_tick([grupo_consumidor], 1000 + 3 * 86400)
	if not bool(repeticao_offline.get("ok", false)) or float(repeticao_offline.get("diasProcessados", -1.0)) != 0.0 or absf(float(repeticao_offline.get("estoques", {}).get("frutos_da_floresta", {}).get("quantidade", -1.0)) - 20.0) > 0.001:
		_falhar("O mesmo intervalo de três dias foi aplicado duas vezes ao estoque."); return
	for sufixo in ["", ".bak", ".tmp"]:
		var alvo_limpeza: String = caminho_offline + str(sufixo)
		if FileAccess.file_exists(alvo_limpeza):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(alvo_limpeza))
	var caminho_estado_vazio := "user://teste_recursos_estado_vazio.json"
	if FileAccess.file_exists(caminho_estado_vazio):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_estado_vazio))
	var texto_estado_vazio := JSON.stringify({"versao": 1, "estado": {}})
	var arquivo_vazio := FileAccess.open(caminho_estado_vazio, FileAccess.WRITE)
	arquivo_vazio.store_string(texto_estado_vazio)
	arquivo_vazio.close()
	var repositorio := RepositorioRecursos.new(caminho_estado_vazio, CatalogoCriaturasTeste.new())
	var processamento_vazio := repositorio.processar_tick([], 2000)
	if bool(processamento_vazio.get("ok", false)):
		_falhar("Reinicializou um arquivo persistido com estado vazio."); return
	var leitura_preservada := FileAccess.open(caminho_estado_vazio, FileAccess.READ)
	var conteudo_preservado := leitura_preservada.get_as_text()
	leitura_preservada.close()
	if conteudo_preservado != texto_estado_vazio:
		_falhar("Sobrescreveu o arquivo ecológico vazio/corrompido."); return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_estado_vazio))

	# O snapshot global deve preservar estoque e timestamp, rejeitando corrupção sem sobrescrever o cache.
	var caminho_global := "user://teste_recursos_global.json"
	for sufixo_global in ["", ".bak", ".tmp"]:
		var arquivo_global := caminho_global + str(sufixo_global)
		if FileAccess.file_exists(arquivo_global):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo_global))
	var repo_global := RepositorioRecursos.new(caminho_global, CatalogoCriaturasTeste.new())
	var snapshot_global := repo_global.exportar_estado_persistente(5000)
	if snapshot_global.is_empty() or not repo_global.importar_estado_persistente(snapshot_global):
		_falhar("Não exportou/importou um snapshot ecológico válido."); return
	var snapshot_invalido := {"versao":1,"estado":{"recursos":{"frutos_da_floresta":{"quantidade":999999.0,"ultimaAtualizacaoUnix":5000}}}}
	if repo_global.importar_estado_persistente(snapshot_invalido):
		_falhar("Aceitou estoque remoto acima da capacidade declarada."); return
	var snapshot_preservado := repo_global.exportar_estado_persistente(5000)
	if float(snapshot_preservado["estado"]["recursos"]["frutos_da_floresta"]["quantidade"]) != 20.0:
		_falhar("Snapshot inválido sobrescreveu o estado ecológico válido."); return
	for sufixo_global_limpeza in ["", ".bak", ".tmp"]:
		var arquivo_global_limpeza := caminho_global + str(sufixo_global_limpeza)
		if FileAccess.file_exists(arquivo_global_limpeza):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo_global_limpeza))


	# Simula troca de host: o snapshot confirmado deve carregar o relógio
	# ecológico, impedindo que o novo host aplique os mesmos três dias novamente.
	var caminho_host_a := "user://teste_recursos_host_a.json"
	var caminho_host_b := "user://teste_recursos_host_b.json"
	for sufixo_host in ["", ".bak", ".tmp"]:
		for caminho_host in [caminho_host_a, caminho_host_b]:
			var alvo_host: String = caminho_host + str(sufixo_host)
			if FileAccess.file_exists(alvo_host):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(alvo_host))
	var host_a := RepositorioRecursos.new(caminho_host_a, CatalogoCriaturasTeste.new())
	var host_b := RepositorioRecursos.new(caminho_host_b, CatalogoCriaturasTeste.new())
	var primeiro_tick_host := host_a.processar_tick([grupo_consumidor], 200000)
	if not bool(primeiro_tick_host.get("ok", false)):
		_falhar("Host A não inicializou os recursos para o teste de migração."); return
	var tick_offline_host := host_a.processar_tick([grupo_consumidor], 200000 + 3 * 86400)
	if not bool(tick_offline_host.get("ok", false)):
		_falhar("Host A não processou os três dias offline antes da migração."); return
	var snapshot_troca_host := host_a.exportar_estado_persistente(200000 + 3 * 86400)
	if snapshot_troca_host.is_empty() or not host_b.importar_estado_persistente(snapshot_troca_host):
		_falhar("O novo host não importou o snapshot ecológico confirmado."); return
	var continuacao_host := host_b.processar_tick([grupo_consumidor], 200000 + 3 * 86400)
	if not bool(continuacao_host.get("ok", false)) or float(continuacao_host.get("diasProcessados", -1.0)) != 0.0:
		_falhar("A troca de host reaplicou o intervalo offline já processado."); return
	var estoque_host_b: Dictionary = continuacao_host.get("estoques", {}).get("frutos_da_floresta", {})
	if absf(float(estoque_host_b.get("quantidade", -1.0)) - float(tick_offline_host.get("estoques", {}).get("frutos_da_floresta", {}).get("quantidade", -2.0))) > 0.001:
		_falhar("A troca de host alterou o estoque ecológico já confirmado."); return
	var timestamp_host_a := int(tick_offline_host.get("estoques", {}).get("frutos_da_floresta", {}).get("ultimaAtualizacaoUnix", -1))
	var timestamp_host_b := int(estoque_host_b.get("ultimaAtualizacaoUnix", -2))
	if timestamp_host_a != 200000 + 3 * 86400 or timestamp_host_b != timestamp_host_a:
		_falhar("A troca de host não preservou exatamente o timestamp confirmado do estoque ecológico."); return
	for sufixo_limpeza_host in ["", ".bak", ".tmp"]:
		for caminho_limpeza_host in [caminho_host_a, caminho_host_b]:
			var alvo_limpeza_host: String = caminho_limpeza_host + str(sufixo_limpeza_host)
			if FileAccess.file_exists(alvo_limpeza_host):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(alvo_limpeza_host))

	print("TESTE DE RECURSOS ECOLÓGICOS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE RECURSOS ECOLÓGICOS: " + mensagem)
	quit(1)
