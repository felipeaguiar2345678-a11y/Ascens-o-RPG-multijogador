extends RefCounted
## Catálogo de leitura e pesquisa da Biblioteca de Aurélia.

const LIVROS := [
	{
		"id": "cronicas_aurelia",
		"titulo": "Crônicas de Aurélia",
		"termos": ["aurelia", "aurélia", "cidade", "historia", "história", "mar", "eterno"],
		"conteudo": "Aurélia cresceu ao redor das antigas rotas da floresta. Suas muralhas protegem viajantes e artesãos que chegam pelo Mar Eterno. Os registros mais antigos mencionam caminhos que desaparecem sob a mata e ruínas anteriores à fundação da cidade."
	},
	{
		"id": "bestiario_floresta",
		"titulo": "Bestiário da Floresta Arcana",
		"termos": ["floresta", "criatura", "criaturas", "porte", "gigante", "colossal", "habitat"],
		"conteudo": "As criaturas variam em porte, anatomia e comportamento conforme o habitat. Seres enormes e colossais ocupam espaço real no mundo e continuam imponentes quando o confronto começa. Observe rastros, distância e mudanças no ambiente antes de se aproximar."
	},
	{
		"id": "astros_mareas",
		"titulo": "Astros e Marés",
		"termos": ["lua", "luas", "eclipse", "noite", "maré", "mares", "marés", "celeste"],
		"conteudo": "A noite amplia os perigos da mata. Luas especiais, eclipses e mudanças celestes alteram encontros, criaturas e descobertas. O ciclo do mundo é compartilhado por todos os aventureiros."
	}
]


static func listar_livros() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for livro in LIVROS:
		resultado.append((livro as Dictionary).duplicate(true))
	return resultado


static func pesquisar(termo: String) -> Array[Dictionary]:
	var consulta := termo.strip_edges().to_lower()
	var resultados: Array[Dictionary] = []
	for livro_var in LIVROS:
		var livro: Dictionary = livro_var
		if consulta.is_empty():
			resultados.append(livro.duplicate(true))
			continue
		var encontrado := str(livro.get("titulo", "")).to_lower().contains(consulta) or str(livro.get("conteudo", "")).to_lower().contains(consulta)
		for palavra_var in livro.get("termos", []):
			var palavra := str(palavra_var).to_lower()
			if consulta in palavra or palavra in consulta:
				encontrado = true
				break
		if encontrado:
			resultados.append(livro.duplicate(true))
	return resultados
