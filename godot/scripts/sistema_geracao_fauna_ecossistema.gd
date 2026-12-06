extends RefCounted
## Orquestra geração de fauna por ecossistema sem rajadas paralelas de chamadas à IA.
## A execução é sequencial; cada slot é idempotente no cache D1 e no catálogo Godot.
const SISTEMA_VARIACOES = preload("res://scripts/sistema_variacoes_ecossistema.gd")

func gerar_populacao(rede_multiplayer: Node, contexto: Dictionary, quantidade: int = 7) -> Dictionary:
	if rede_multiplayer == null or not is_instance_valid(rede_multiplayer):
		return {"ok":false,"erro":"Servidor de mundo indisponível.","criaturas":[]}
	var plano_resultado := SISTEMA_VARIACOES.criar_plano(contexto, quantidade)
	if not bool(plano_resultado.get("ok", false)):
		return plano_resultado
	var criaturas: Array = []
	var falhas: Array = []
	for parametros in plano_resultado.get("plano", []):
		var resultado: Dictionary = await rede_multiplayer.solicitar_geracao_criatura_servidor(parametros)
		if bool(resultado.get("ok", false)):
			var criatura: Dictionary = resultado.get("criatura", {})
			criaturas.append({
				"id":str(criatura.get("id", "")),
				"nome":str(criatura.get("nome", "")),
				"papelSolicitado":str(parametros.get("papelEcologicoSolicitado", "")),
				"variationSlot":str(parametros.get("variationSlot", "")),
				"cacheStatus":str(resultado.get("cacheStatus", ""))
			})
		else:
			falhas.append({
				"variationSlot":str(parametros.get("variationSlot", "")),
				"erro":str(resultado.get("erro", "Falha sem detalhe."))
			})
			# Não dispara as próximas chamadas se o cache, lease, orçamento ou IA falhar.
			break
	return {
		"ok":falhas.is_empty() and criaturas.size() == plano_resultado.plano.size(),
		"ecossistemaId":str(plano_resultado.get("ecossistemaId", "")),
		"solicitadas":plano_resultado.plano.size(),
		"registradas":criaturas.size(),
		"criaturas":criaturas,
		"falhas":falhas
	}
