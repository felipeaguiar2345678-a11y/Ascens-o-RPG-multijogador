extends SceneTree

const BIBLIOTECA = preload("res://scripts/sistema_conhecimento_biblioteca.gd")

func _initialize() -> void:
	var livros := BIBLIOTECA.listar_livros()
	if livros.size() != 3:
		_falhar("A biblioteca deve disponibilizar três volumes iniciais.")
		return
	if BIBLIOTECA.pesquisar("colossal").size() != 1 or str(BIBLIOTECA.pesquisar("colossal")[0].get("id", "")) != "bestiario_floresta":
		_falhar("A pesquisa por criaturas colossais deve encontrar o bestiário.")
		return
	if BIBLIOTECA.pesquisar("eclipse").size() != 1 or str(BIBLIOTECA.pesquisar("eclipse")[0].get("id", "")) != "astros_mareas":
		_falhar("A pesquisa por eclipse deve encontrar o volume de astros.")
		return
	if BIBLIOTECA.pesquisar("termo_inexistente").size() != 0:
		_falhar("Termos sem correspondência não podem retornar livros aleatórios.")
		return
	if BIBLIOTECA.pesquisar("").size() != 3:
		_falhar("Pesquisa vazia deve listar os volumes disponíveis.")
		return
	print("OK: catálogo da biblioteca lista e pesquisa seus três volumes.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
