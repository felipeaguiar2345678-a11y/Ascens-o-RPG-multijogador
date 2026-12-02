extends SceneTree

const Adaptador = preload("res://scripts/sistema_adaptacao_criatura_cache.gd")
const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")

func _initialize() -> void:
	var payload := {
		"id":"criatura_cache_floresta_001",
		"nome":"Guardião das Brumas",
		"descricao":"Uma criatura de teste da Floresta Arcana.",
		"rank":"C",
		"nivel":18,
		"vidaMaxima":420,
		"ataque":32,
		"defesa":21,
		"manaMaxima":55,
		"agilidade":28,
		"poderMagico":44,
		"experienciaBase":90,
		"perigo":25,
		"bioma":"bosque",
		"habitat":"floresta",
		"raridade":"ÉPICO",
		"habilidades":["Sopro das Brumas"],
		"ataques":[{
			"id":"sopro_bruma",
			"nome":"Sopro das Brumas",
			"descricao":"Libera névoa arcana.",
			"tipoDano":"magico",
			"elemento":"arcano",
			"danoBase":20,
			"multiplicador":1.2,
			"custoMana":4,
			"custoManaMinimo":4,
			"custoManaMaximo":4,
			"efeitos":[],
			"duracaoTurnos":0,
			"chanceAplicacao":0,
			"chanceUso":100,
			"turnosCarregamento":0,
			"turnosRecarga":1,
			"podeSerInterrompida":false
		}],
		"drops":[{
			"itemId":"essencia_bruma",
			"nome":"Essência da Bruma",
			"descricao":"Resíduo mágico de uma criatura arcana.",
			"tipo":"MATERIAL",
			"raridade":"ÉPICO",
			"chancePercentual":35.0,
			"garantido":false,
			"quantidadeMinima":1,
			"quantidadeMaxima":2,
			"tipoEquipamento":"",
			"raridadeEquipamento":"",
			"rankEquipamento":"E",
			"nivelRequerido":1,
			"atributos":{
				"strength":0,"intelligence":0,"agility":0,"vitality":0,
				"spirit":0,"physicalDamage":0,"magicalDamage":0,"defense":0
			},
			"efeitoEspecial":""
		}],
		"ecosystemId":"floresta_arcana",
		"chefe":false,
		"imagemId":"",
		"imagemIconeCaminho":"",
		"imagemDetalhadaCaminho":"",
		"versao":1
	}
	var convertida := Adaptador.adaptar(payload)
	if convertida.is_empty():
		_falhar("A ficha JSON válida do cache não foi convertida.")
		return
	if str(convertida.get("ecossistemaId", "")) != "floresta_arcana" or str(convertida.get("habitat", "")) != "floresta":
		_falhar("A adaptação perdeu o ecossistema ou habitat canônico.")
		return
	if str(convertida.get("raridade", "")) != "epico":
		_falhar("A raridade com acento não foi normalizada para o catálogo.")
		return
	var habilidades: Array = convertida.get("habilidades", [])
	if habilidades.size() != 1 or str(habilidades[0].get("id", "")) != "sopro_bruma" or str(habilidades[0].get("categoria", "")) != "magica":
		_falhar("Os ataques do Worker não foram transformados em habilidades utilizáveis.")
		return
	var tabela: Array = convertida.get("tabelaDrops", [])
	if tabela.size() != 1 or not is_equal_approx(float(tabela[0].get("chance", 0.0)), 0.35):
		_falhar("A tabela de drops não preservou a chance percentual.")
		return
	var repositorio = RepositorioCriaturas.new("user://teste_adaptacao_cache_%s.json" % str(Time.get_ticks_usec()))
	if not repositorio.validar_criatura(convertida):
		_falhar("A ficha convertida não passou pela validação real do catálogo Godot.")
		return
	var mundo := payload.duplicate(true)
	mundo["raridade"] = "MUNDO"
	var convertida_mundo := Adaptador.adaptar(mundo)
	if str(convertida_mundo.get("raridade", "")) != "unico":
		_falhar("A raridade MUNDO não foi mapeada para a raridade única do catálogo.")
		return
	var invalida := payload.duplicate(true)
	invalida["nome"] = "N".repeat(80)
	if not Adaptador.adaptar(invalida).is_empty():
		_falhar("O adaptador aceitou um nome acima do limite do catálogo.")
		return
	invalida = payload.duplicate(true)
	invalida["ataques"] = []
	if not Adaptador.adaptar(invalida).is_empty():
		_falhar("O adaptador aceitou espécie sem ataque funcional.")
		return
	print("TESTE DE ADAPTAÇÃO DO CACHE GLOBAL: conversão e validação do catálogo aprovadas.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE ADAPTAÇÃO DO CACHE GLOBAL: " + mensagem)
	quit(1)
