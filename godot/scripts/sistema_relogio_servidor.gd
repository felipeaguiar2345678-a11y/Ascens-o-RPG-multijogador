extends RefCounted
class_name SistemaRelogioServidor

## Converte o tempo monotônico local em uma estimativa do Unix do servidor.
## Os dois relógios só são relacionados no instante em que chega um snapshot.
static func estimar_agora_unix_ms(referencia_servidor_unix_ms: int, referencia_ticks_ms: int, agora_ticks_ms: int) -> int:
	if referencia_servidor_unix_ms <= 0 or referencia_ticks_ms < 0 or agora_ticks_ms < referencia_ticks_ms:
		return -1
	return referencia_servidor_unix_ms + (agora_ticks_ms - referencia_ticks_ms)

## Retorna -1 quando ainda não existe referência válida.
static func calcular_decorrido_evento_ms(evento_unix_ms: int, referencia_servidor_unix_ms: int, referencia_ticks_ms: int, agora_ticks_ms: int) -> int:
	if evento_unix_ms <= 0:
		return -1
	var agora_servidor := estimar_agora_unix_ms(referencia_servidor_unix_ms, referencia_ticks_ms, agora_ticks_ms)
	if agora_servidor <= 0:
		return -1
	return maxi(0, agora_servidor - evento_unix_ms)
