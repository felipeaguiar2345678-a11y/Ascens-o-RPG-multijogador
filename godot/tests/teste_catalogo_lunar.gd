extends SceneTree
const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")
const SELECAO = preload("res://scripts/sistema_selecao_encontros.gd")
const DROPS = preload("res://scripts/sistema_drops.gd")
var _falhou := false
func _initialize() -> void:
 _validar_catalogo()
 _validar_janela_noturna()
 _validar_selecao_real()
 if _falhou:
  quit(1)
  return
 print("OK: 24 espécies lunares, exclusividade por evento e seleção integrada.")
 quit(0)
func _validar_catalogo() -> void:
 var total := 0
 for evento in LUNAR.PERFIS_LUNARES.keys():
  var especies: Array = LUNAR.ESPECIES.get(evento,[])
  if especies.size() != 3:
   _falhar("Cada fenômeno precisa de duas espécies exclusivas: "+str(evento))
  total += especies.size()
  var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":[str(evento)]}
  var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento]
  var geradas := LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]),str(perfil.biomas[0]),contexto)
  if geradas.size() != 4:
   _falhar("Fenômeno não gerou três espécies e um chefe no habitat próprio: "+str(evento))
  for criatura in geradas:
   if not DROPS.validar_tabela_criatura(criatura.get("tabelaDrops",[])):
    _falhar("Drops anatômicos inválidos em "+str(criatura.get("id","")))
   var recompensa := str(criatura.get("recompensaLunarExclusiva",""))
   var possui_recompensa := false
   for drop in criatura.get("tabelaDrops",[]):
    if str(drop.get("itemId","")) == recompensa: possui_recompensa = true
   if not possui_recompensa:
    _falhar("A espécie não possui sua recompensa lunar exclusiva.")
 if total != 24:
  _falhar("O catálogo lunar precisa conter 16 espécies.")
func _validar_janela_noturna() -> void:
 var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":["lua_negra"]}
 var especies := LUNAR.listar_criaturas_lunares("sombras","pantano",contexto)
 if especies.size() != 3:
  _falhar("Lua Negra não disponibilizou duas espécies e seu chefe no Pântano.")
 for criatura in especies:
  if not LUNAR.validar_catalogo_lunar(criatura):
   _falhar("Ficha lunar inválida: "+str(criatura.get("id","")))
  var tabela: Array = criatura.get("tabelaDrops",[])
  if not DROPS.validar_tabela_criatura(tabela):
   _falhar("Tabela de drops anatômicos inválida: "+str(criatura.get("id","")))
  for entrada in tabela:
   if str(entrada.get("categoria","material")) != "material":
    continue
   if not criatura.anatomia.partesCorporais.has(str(entrada.parteCorporal)):
    _falhar("Drop lunar sem parte anatômica compatível.")
  if LUNAR.criatura_disponivel_no_evento(criatura,"dia",contexto):
   _falhar("Criatura lunar ficou disponível durante o dia.")
  if LUNAR.criatura_disponivel_no_evento(criatura,"noite",{"eventosAtivos":["lua_azul"]}):
   _falhar("Criatura apareceu durante fenômeno incorreto.")
func _validar_selecao_real() -> void:
 var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":["lua_cheia"]}
 var noite := SELECAO.selecionar([],"floresta_arcana","bosque",100,false,9281,"noite",Vector2(-1,-1),[],1,"",contexto)
 if noite.is_empty() or str(noite.get("eventoCelesteExclusivo","")) != "lua_cheia":
  _falhar("A seleção real de encontros não incluiu a espécie da Lua Cheia.")
 var dia := SELECAO.selecionar([],"floresta_arcana","bosque",100,false,9281,"dia",Vector2(-1,-1),[],1,"",{"noturno":false,"periodo":"dia","eventosAtivos":["lua_cheia"]})
 if not dia.is_empty():
  _falhar("A seleção de encontros permitiu criatura lunar durante o dia.")
func _falhar(mensagem: String) -> void:
 _falhou = true
 push_error("TESTE ECOLOGIA LUNAR: "+mensagem)
