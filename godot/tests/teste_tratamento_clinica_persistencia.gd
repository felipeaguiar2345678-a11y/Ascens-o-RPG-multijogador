extends SceneTree

const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")
const SistemaMoedas = preload("res://scripts/sistema_moedas.gd")
const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var repositorio = Repositorio.new()
	var uid := "ci_clinica_%s" % str(Time.get_ticks_usec())
	var perfil := repositorio.carregar_ou_criar(uid)
	if perfil.is_empty():
		_falhar("Não criou o perfil de teste.")
		return
	perfil = repositorio.criar_personagem(uid, "Teste Clínica", "masculino", "masc_cabelo_curto", "humano", "guerreiro")
	if perfil.is_empty():
		_falhar("Não criou o personagem de teste.")
		return

	perfil["moedas"] = {"bronze":50,"ferro":0,"ouro":0,"diamante":0,"jade":0}
	perfil["vida"] = 1
	perfil["mana"] = 0
	if not repositorio.salvar(uid, perfil):
		_falhar("Não preparou vida, mana e carteira.")
		return

	var resultado: Dictionary = repositorio.tratar_na_clinica(uid)
	if not bool(resultado.get("ok", false)):
		_falhar("Recusou tratamento válido: " + str(resultado.get("erro", "")))
		return
	var salvo := repositorio.carregar_ou_criar(uid)
	var atributos_base := {
		"forca":int(salvo.get("forca",5)),"inteligencia":int(salvo.get("inteligencia",5)),
		"agilidade":int(salvo.get("agilidade",5)),"vitalidade":int(salvo.get("vitalidade",5)),
		"espirito":int(salvo.get("espirito",5)),"vidaMaxima":int(salvo.get("vidaMaxima",100)),
		"manaMaxima":int(salvo.get("manaMaxima",50))
	}
	var efetivos := SistemaEquipamentos.calcular_atributos_efetivos(atributos_base, salvo.get("equipamentos", {}), str(salvo.get("classeId", "")))
	if int(salvo.get("vida", 0)) != int(efetivos.get("vidaMaxima", 100)) or int(salvo.get("mana", 0)) != int(efetivos.get("manaMaxima", 50)):
		_falhar("O tratamento não restaurou os valores efetivos com equipamentos.")
		return
	if SistemaMoedas.valor_total_em_bronze(salvo.get("moedas", {})) != 25 or int(resultado.get("precoBronze", 0)) != 25:
		_falhar("O preço não foi debitado exatamente uma vez.")
		return

	var sem_necessidade: Dictionary = repositorio.tratar_na_clinica(uid)
	if bool(sem_necessidade.get("ok", false)) or SistemaMoedas.valor_total_em_bronze(repositorio.carregar_ou_criar(uid).get("moedas", {})) != 25:
		_falhar("Cobrou novamente quando vida e mana já estavam completas.")
		return

	var perfil_sem_saldo := repositorio.carregar_ou_criar(uid)
	perfil_sem_saldo["vida"] = 1
	perfil_sem_saldo["moedas"] = SistemaMoedas.criar_saldo_vazio()
	if not repositorio.salvar(uid, perfil_sem_saldo):
		_falhar("Não preparou o cenário sem saldo.")
		return
	var sem_saldo: Dictionary = repositorio.tratar_na_clinica(uid)
	var apos_recusa := repositorio.carregar_ou_criar(uid)
	if bool(sem_saldo.get("ok", false)) or int(apos_recusa.get("vida", 0)) != 1 or SistemaMoedas.valor_total_em_bronze(apos_recusa.get("moedas", {})) != 0:
		_falhar("O tratamento sem saldo alterou recursos ou carteira.")
		return

	print("TESTE DE TRATAMENTO DA CLÍNICA: cura efetiva, débito único, recusa sem saldo e persistência aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TRATAMENTO DA CLÍNICA: " + mensagem)
	quit(1)
