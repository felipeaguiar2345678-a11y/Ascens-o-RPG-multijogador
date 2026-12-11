extends RefCounted
## Sequência curta de conversa opcional da viajante da Clareira.
## Não cria missão, não concede recompensa e não bloqueia a exploração.

static func avancar(etapa_atual: int) -> Dictionary:
	match etapa_atual:
		0:
			return {
				"continuar": true,
				"etapa": 1,
				"texto": "VIAJANTE DA CLAREIRA\nAurélia fica além da Floresta Arcana. Há quem tente seguir o curso do riacho; outros preferem observar as formações rochosas e encontrar sua própria passagem.\n\nNão existe uma rota marcada. A mata recompensa quem observa.",
				"botao": "Perguntar sobre a floresta"
			}
		1:
			return {
				"continuar": true,
				"etapa": 2,
				"texto": "VIAJANTE DA CLAREIRA\nMais ao norte, a mata fica fechada e o terreno muda depois das chuvas. O som dos rios, os pássaros e as pedras antigas podem revelar lugares escondidos.\n\nNão precisa seguir conselho algum. A floresta está aberta para quem quiser explorá-la.",
				"botao": "Perguntar por que ela viaja"
			}
		2:
			return {
				"continuar": true,
				"etapa": 3,
				"texto": "VIAJANTE DA CLAREIRA\nViajo para conhecer lugares que ainda não aparecem nos mapas. Cada parada rende uma história diferente.\n\nTalvez nossos caminhos se cruzem outra vez.",
				"botao": "Encerrar conversa"
			}
		_:
			return {"continuar": false, "etapa": 0}
