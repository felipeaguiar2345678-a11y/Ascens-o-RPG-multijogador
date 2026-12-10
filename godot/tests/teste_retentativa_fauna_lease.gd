extends SceneTree

const RedeMultiplayer = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	const intervalo_ms := 900000
	const espera_lease_ms := 30000
	var inicio_servidor_ms := 1000
	var registro_sem_lease := {
		"chave":"floresta_arcana|bosque|floresta",
		"verificadaMs":inicio_servidor_ms,
		"retentativaLeaseMs":inicio_servidor_ms + espera_lease_ms
	}
	if RedeMultiplayer._deve_aguardar_verificacao_fauna(registro_sem_lease, "floresta_arcana|bosque|floresta", inicio_servidor_ms + 29999):
		pass
	else:
		_falhar("Ignorou a janela de espera de 30 segundos após perda da lease."); return
	if RedeMultiplayer._deve_aguardar_verificacao_fauna(registro_sem_lease, "floresta_arcana|bosque|floresta", inicio_servidor_ms + espera_lease_ms):
		_falhar("Não liberou a reavaliação após 30 segundos."); return
	var registro_tentativa_real := {"chave":"floresta_arcana|bosque|floresta","verificadaMs":inicio_servidor_ms}
	if not RedeMultiplayer._deve_aguardar_verificacao_fauna(registro_tentativa_real, "floresta_arcana|bosque|floresta", inicio_servidor_ms + intervalo_ms - 1):
		_falhar("Não respeitou o intervalo normal entre tentativas."); return
	if RedeMultiplayer._deve_aguardar_verificacao_fauna(registro_tentativa_real, "outro_bioma|bosque|floresta", inicio_servidor_ms + 1):
		_falhar("Bloqueou a descoberta de um habitat diferente."); return
	print("TESTE DE RETENTATIVA DA FAUNA APÓS LEASE: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE RETENTATIVA DA FAUNA APÓS LEASE: " + mensagem)
	quit(1)
