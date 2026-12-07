extends SceneTree

const Catalogo = preload("res://scripts/catalogo_visual_equipamentos.gd")
const Sistema = preload("res://scripts/sistema_equipamentos.gd")
const InterfaceInventario = preload("res://scripts/interface_inventario_equipamentos.gd")

func _initialize() -> void:
	var cor_mitica: Color = InterfaceInventario.cor_moldura_raridade("mitica")
	if cor_mitica.r < 0.75 or cor_mitica.g > 0.45 or cor_mitica.b > 0.5:
		_falhar("A moldura Mítica deve ser vermelha.")
		return
	if InterfaceInventario.cor_moldura_raridade("lendaria").r < 0.65:
		_falhar("A moldura Lendária perdeu sua identidade dourada.")
		return
	var ids: Array = Catalogo.listar_ids()
	if ids.size() < 80:
		_falhar("O catálogo visual não cobre todos os itens cadastrados. Encontrados: %d" % ids.size())
		return
	for id_bruto in ids:
		var item_id := str(id_bruto)
		if Catalogo.obter_caminho_miniatura(item_id).is_empty():
			_falhar("Item sem caminho de miniatura: " + item_id)
			return
		if Catalogo.obter_caminho_equipado(item_id).is_empty():
			_falhar("Item sem caminho de arte equipada: " + item_id)
			return
		if Sistema.obter(item_id).is_empty():
			_falhar("ID visual sem item correspondente no sistema de equipamentos: " + item_id)
			return
	var armas_iniciais := ["machado_carvalho","espada_madeira","lanca_freixo","adagas_galho","arco_teixo","cajado_raiz","bastao_lunar","bastao_monge","cetro_brotos"]
	for arma_id in armas_iniciais:
		var caminho := Catalogo.obter_caminho_equipado(arma_id)
		if caminho.is_empty() or not ResourceLoader.exists(caminho):
			_falhar("Arma inicial sem arte equipada importável: " + arma_id)
			return
		var escala: float = load("res://scripts/apresentacao_arma.gd").obter_escala_visual(arma_id)
		if escala < 0.3 or escala > 0.6:
			_falhar("Escala visual fora da proporção do personagem: " + arma_id)
			return
	print("TESTE CATÁLOGO VISUAL: %d itens registrados; as %d armas iniciais possuem arte vetorial importável." % [ids.size(), armas_iniciais.size()])
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE CATÁLOGO VISUAL: " + mensagem)
	quit(1)
