extends RefCounted
class_name SistemaAmostraRelogioServidor

## Avalia uma troca de quatro timestamps no estilo NTP.
## t1/t4 são Unix ms do cliente; t2/t3 são Unix ms do servidor.
## duracao_cliente_ms vem de ticks monotônicos e mede a ida e volta sem
## depender de ajustes no relógio civil do aparelho.
## offset positivo significa que o relógio do servidor está à frente do cliente.
static func avaliar_amostra(t1_cliente_unix_ms: int, t2_servidor_unix_ms: int, t3_servidor_unix_ms: int, t4_cliente_unix_ms: int, duracao_cliente_ms: int, rtt_maximo_ms: int = 2000) -> Dictionary:
	if t1_cliente_unix_ms <= 0 or t2_servidor_unix_ms <= 0 or t3_servidor_unix_ms <= 0 or t4_cliente_unix_ms <= 0 or duracao_cliente_ms < 0:
		return {"valida": false, "motivo": "timestamps_invalidos"}
	if t4_cliente_unix_ms < t1_cliente_unix_ms:
		return {"valida": false, "motivo": "relogio_cliente_regressivo"}
	if t3_servidor_unix_ms < t2_servidor_unix_ms or rtt_maximo_ms < 0:
		return {"valida": false, "motivo": "ordem_temporal_invalida"}
	var processamento_servidor := t3_servidor_unix_ms - t2_servidor_unix_ms
	var rtt_estimado := duracao_cliente_ms - processamento_servidor
	if rtt_estimado < 0:
		return {"valida": false, "motivo": "duracao_inconsistente"}
	if rtt_estimado > rtt_maximo_ms:
		return {"valida": false, "motivo": "latencia_excessiva", "rttMs": rtt_estimado}
	var deslocamento := int(round(((t2_servidor_unix_ms - t1_cliente_unix_ms) + (t3_servidor_unix_ms - t4_cliente_unix_ms)) / 2.0))
	return {
		"valida": true,
		"rttMs": rtt_estimado,
		"deslocamentoServidorMs": deslocamento,
		"incertezaMs": int(ceil(rtt_estimado / 2.0))
	}

## Escolhe o deslocamento da amostra de menor RTT; não mistura amostras
## com caminhos de rede diferentes por média simples.
static func escolher_melhor_amostra(amostras: Array) -> Dictionary:
	var melhor: Dictionary = {}
	var menor_rtt := 9223372036854775807
	for item in amostras:
		if not (item is Dictionary) or not bool(item.get("valida", false)):
			continue
		var rtt := int(item.get("rttMs", -1))
		if rtt < 0:
			continue
		if rtt < menor_rtt:
			menor_rtt = rtt
			melhor = item.duplicate(true)
	return melhor
