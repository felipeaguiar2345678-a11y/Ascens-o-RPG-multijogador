extends SceneTree
const Variantes = preload("res://scripts/sistema_variantes_criaturas.gd")
func _initialize() -> void:
 var especie := {"id":"lobo_arcano","nome":"Lobo arcano"}
 var contexto := {"bioma":"floresta_arcana","noite":true,"faseLunar":"lua_cheia","chanceMutacao":0.8}
 var a := Variantes.gerar_variante(especie, 918273, contexto)
 var b := Variantes.gerar_variante(especie, 918273, contexto)
 if not bool(a.get("ok", false)) or a != b:
  _falhar("A mesma semente não reproduziu a mesma variante."); return
 if not Variantes.validar_variante(a):
  _falhar("Uma variante gerada não passou pela própria validação."); return
 if str(a.get("especieId", "")) != "lobo_arcano":
  _falhar("A variante perdeu a identidade da espécie-base."); return
 if (a.get("mutacoes", []) as Array).size() > Variantes.MAX_MUTACOES:
  _falhar("A variante ultrapassou o limite de mutações."); return
 var atributos := Variantes.aplicar_a_atributos({"vidaMaxima":1000,"ataque":100,"defesa":80,"agilidade":60}, a)
 if int(atributos.get("vidaMaxima", 0)) <= 0 or int(atributos.get("ataque", 0)) <= 0:
  _falhar("A aplicação dos modificadores produziu atributos inválidos."); return
 var identidades := {}
 for semente in range(1, 80):
  var variante := Variantes.gerar_variante(especie, semente, contexto)
  if not bool(variante.get("ok", false)) or not Variantes.validar_variante(variante):
   _falhar("Uma das variantes aleatórias ficou inválida."); return
  identidades[str(variante.get("identidadeVariante", ""))] = true
 if identidades.size() < 2:
  _falhar("Sementes distintas não produziram identidades individuais distintas."); return
 var sem_mutacao := Variantes.gerar_variante(especie, 918273, {"bioma":"planicie","chanceMutacao":0.0})
 if not (sem_mutacao.get("mutacoes", []) as Array).is_empty():
  _falhar("Chance zero ainda produziu mutações."); return
 var invalida := Variantes.gerar_variante({}, 1)
 if bool(invalida.get("ok", false)):
  _falhar("Aceitou espécie sem identificador."); return
 print("TESTE DE VARIANTES INDIVIDUAIS DE CRIATURAS: aprovado.")
 quit(0)
func _falhar(mensagem: String) -> void:
 push_error("TESTE DE VARIANTES INDIVIDUAIS DE CRIATURAS: " + mensagem)
 quit(1)
