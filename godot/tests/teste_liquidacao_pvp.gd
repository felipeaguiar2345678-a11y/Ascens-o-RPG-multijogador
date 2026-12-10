extends SceneTree

const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")
const SistemaMoedas = preload("res://scripts/sistema_moedas.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var repositorio = Repositorio.new()
	var sufixo := str(Time.get_ticks_usec())
	var uid_vencedor := "ci_pvp_vencedor_%s" % sufixo
	var uid_derrotado := "ci_pvp_derrotado_%s" % sufixo
	if repositorio.carregar_ou_criar(uid_vencedor).is_empty() or repositorio.carregar_ou_criar(uid_derrotado).is_empty():
		_falhar("Não foi possível criar os perfis de teste.")
		return
	if repositorio.criar_personagem(uid_vencedor, "Vencedor PvP", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não foi possível criar o vencedor.")
		return
	if repositorio.criar_personagem(uid_derrotado, "Derrotado PvP", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não foi possível criar o derrotado.")
		return

	var vencedor := repositorio.carregar_ou_criar(uid_vencedor)
	var derrotado := repositorio.carregar_ou_criar(uid_derrotado)
	vencedor["moedas"] = {"bronze":50,"ferro":0,"ouro":0,"diamante":0,"jade":0,"ankhar":5}
	derrotado["moedas"] = {"bronze":0,"ferro":3,"ouro":0,"diamante":0,"jade":0,"ankhar":7}
	if not repositorio.salvar(uid_vencedor, vencedor) or not repositorio.salvar(uid_derrotado, derrotado):
		_falhar("Não foi possível preparar as carteiras.")
		return

	var valor_inicial_vencedor := SistemaMoedas.valor_total_em_bronze(repositorio.carregar_ou_criar(uid_vencedor).get("moedas", {}))
	var valor_inicial_derrotado := SistemaMoedas.valor_total_em_bronze(repositorio.carregar_ou_criar(uid_derrotado).get("moedas", {}))
	var resultado: Dictionary = repositorio.transferir_recompensa_pvp(uid_vencedor, uid_derrotado, "duelo_teste_%s" % sufixo, 73, 21)
	if not bool(resultado.get("ok", false)) or bool(resultado.get("duplicada", true)):
		_falhar("A primeira liquidação PvP foi recusada.")
		return
	var premio := int(floor(float(valor_inicial_derrotado) * 0.2))
	if int(resultado.get("valorTransferidoEmBronze", -1)) != premio or premio != 60:
		_falhar("O prêmio não corresponde a 20% do valor total da carteira derrotada.")
		return

	var vencedor_salvo := repositorio.carregar_ou_criar(uid_vencedor)
	var derrotado_salvo := repositorio.carregar_ou_criar(uid_derrotado)
	var valor_final_vencedor := SistemaMoedas.valor_total_em_bronze(vencedor_salvo.get("moedas", {}))
	var valor_final_derrotado := SistemaMoedas.valor_total_em_bronze(derrotado_salvo.get("moedas", {}))
	if valor_final_vencedor != valor_inicial_vencedor + premio or valor_final_derrotado != valor_inicial_derrotado - premio:
		_falhar("A transferência não preservou o valor total das duas carteiras.")
		return
	if int(vencedor_salvo.get("moedas", {}).get("ankhar", -1)) != 5 or int(derrotado_salvo.get("moedas", {}).get("ankhar", -1)) != 7:
		_falhar("A liquidação PvP alterou a moeda ancestral especial Ankhar.")
		return
	if int(vencedor_salvo.get("vida", 0)) != 73 or int(vencedor_salvo.get("mana", 0)) != 21:
		_falhar("Vida e mana finais do vencedor não foram persistidas com a liquidação.")
		return
	if not vencedor_salvo.get("duelosPvPProcessados", []).has("duelo_teste_%s" % sufixo) or not derrotado_salvo.get("duelosPvPProcessados", []).has("duelo_teste_%s" % sufixo):
		_falhar("Os recibos não foram persistidos nos dois perfis.")
		return

	var repetida: Dictionary = repositorio.transferir_recompensa_pvp(uid_vencedor, uid_derrotado, "duelo_teste_%s" % sufixo, 1, 1)
	if not bool(repetida.get("ok", false)) or not bool(repetida.get("duplicada", false)):
		_falhar("A repetição da liquidação não foi reconhecida como duplicada.")
		return
	var vencedor_apos_repeticao := repositorio.carregar_ou_criar(uid_vencedor)
	var derrotado_apos_repeticao := repositorio.carregar_ou_criar(uid_derrotado)
	if SistemaMoedas.valor_total_em_bronze(vencedor_apos_repeticao.get("moedas", {})) != valor_final_vencedor or SistemaMoedas.valor_total_em_bronze(derrotado_apos_repeticao.get("moedas", {})) != valor_final_derrotado:
		_falhar("A repetição do duelo transferiu moedas novamente.")
		return
	if bool(repositorio.transferir_recompensa_pvp(uid_vencedor, uid_vencedor, "duelo_invalido").get("ok", false)):
		_falhar("O repositório aceitou um duelo entre o mesmo jogador.")
		return
	var snapshot_recibos_invalidos := vencedor_apos_repeticao.duplicate(true)
	snapshot_recibos_invalidos["duelosPvPProcessados"] = ["duelo_valido", "duelo_valido"]
	if repositorio._snapshot_valido(snapshot_recibos_invalidos):
		_falhar("O repositório aceitou recibos PvP duplicados no snapshot.")
		return
	snapshot_recibos_invalidos["duelosPvPProcessados"] = [""]
	if repositorio._snapshot_valido(snapshot_recibos_invalidos):
		_falhar("O repositório aceitou um recibo PvP vazio.")
		return

	print("TESTE DE LIQUIDAÇÃO PvP: 20%, conversão entre denominações, persistência, recursos finais e idempotência aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE LIQUIDAÇÃO PvP: " + mensagem)
	quit(1)
