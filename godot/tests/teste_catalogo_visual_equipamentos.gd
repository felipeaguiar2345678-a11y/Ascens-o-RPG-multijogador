extends SceneTree

const Catalogo = preload("res://scripts/catalogo_visual_equipamentos.gd")
const Sistema = preload("res://scripts/sistema_equipamentos.gd")
const InterfaceInventario = preload("res://scripts/interface_inventario_equipamentos.gd")
const MolduraRaridade = preload("res://scripts/moldura_raridade_equipamento.gd")

func _initialize() -> void:
	var cor_mitica: Color = InterfaceInventario.cor_moldura_raridade("mitica")
	if cor_mitica.r < 0.75 or cor_mitica.g > 0.45 or cor_mitica.b > 0.5:
		_falhar("A moldura Mítica deve ser vermelha.")
		return
	if InterfaceInventario.cor_moldura_raridade("lendaria").r < 0.65:
		_falhar("A moldura Lendária perdeu sua identidade dourada.")
		return
	if InterfaceInventario.cor_moldura_raridade("mundial").r < 0.8:
		_falhar("A moldura Mundial perdeu sua base clara de distorção.")
		return
	if not MolduraRaridade.raridade_tem_glitch("Mundial") or MolduraRaridade.raridade_tem_glitch("Mítica"):
		_falhar("Somente a raridade Mundial deve ativar o glitch pulsante.")
		return
	var moldura_mundial := MolduraRaridade.new()
	moldura_mundial.configurar("mundial", Vector2(44, 44))
	root.add_child(moldura_mundial)
	if not moldura_mundial.is_processing():
		_falhar("A moldura Mundial não iniciou sua animação.")
		return
	var moldura_comum := MolduraRaridade.new()
	moldura_comum.configurar("comum", Vector2(44, 44))
	root.add_child(moldura_comum)
	if moldura_comum.is_processing():
		_falhar("A moldura Comum está executando animação desnecessária.")
		return
	moldura_mundial.queue_free()
	moldura_comum.queue_free()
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
