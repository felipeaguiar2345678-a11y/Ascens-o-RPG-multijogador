extends RefCounted
## Estado compartilhado de descobertas e chefes lunares. Persistido pelo host em D1.
const VERSAO := 1
const SISTEMA_ECOLOGIA_LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")
const LIMITE_DESCobERTAS := 2000
const EVENTOS := ["lua_cheia","superlua","lua_azul","aurora_arcana","lua_negra","lua_de_sangue","eclipse","chuva_de_estrelas"]

static func criar_documento() -> Dictionary:
 return {"versao":VERSAO,"noites":{},"descobertas":{},"chefes":{},"pistas":{}}

static func documento_valido(d: Variant) -> bool:
 if not (d is Dictionary) or int(d.get("versao",0)) != VERSAO:
  return false
 for chave in ["noites","descobertas","chefes","pistas"]:
  if not (d.get(chave,{}) is Dictionary):
   return false
 if d.descobertas.size() > LIMITE_DESCobERTAS or d.chefes.size() > EVENTOS.size() * 8:
  return false
 for id in d.chefes:
  var chefe: Variant = d.chefes[id]
  if not (chefe is Dictionary) or str(chefe.get("estado","")) not in ["desconhecido","sinalizado","descoberto","vivo","derrotado"]:
   return false
 return true

static func registrar_noite(d: Dictionary, dia: int, eventos: Array, semente: int) -> Dictionary:
 if not documento_valido(d) or dia < 1 or semente <= 0 or eventos.size() > 1:
  return {}
 var r := d.duplicate(true)
 r.noites[str(dia)] = {"dia":dia,"eventos":eventos.duplicate(true),"semente":semente,"registrado":true}
 return r

static func registrar_pista(d: Dictionary, chefe_id: String, pista: Dictionary, agora_unix: int) -> Dictionary:
 if not documento_valido(d) or chefe_id.is_empty() or pista.is_empty() or agora_unix <= 0:
  return {}
 var r := d.duplicate(true)
 var estado: Dictionary = r.chefes.get(chefe_id, {"estado":"desconhecido","pistas":[]})
 var pistas: Array = estado.get("pistas",[])
 var id_pista := str(pista.get("pista",""))
 if id_pista.is_empty() or pistas.has(id_pista):
  return r
 pistas.append(id_pista)
 estado["pistas"] = pistas.slice(-8)
 if str(estado.get("estado","desconhecido")) not in ["vivo","derrotado"]:
  estado["estado"] = "sinalizado"
 estado["ultimaPistaUnix"] = agora_unix
 estado["localizacaoRevelada"] = false
 r.chefes[chefe_id] = estado
 r.pistas[chefe_id] = {"pista":id_pista,"estagio":int(pista.get("estagio",1)),"localizacaoRevelada":false}
 return r

static func registrar_descoberta(d: Dictionary, criatura_id: String, uid: String, dia: int, agora_unix: int) -> Dictionary:
 if not documento_valido(d) or criatura_id.is_empty() or uid.is_empty() or dia < 1 or agora_unix <= 0:
  return {}
 var r := d.duplicate(true)
 var registro: Dictionary = r.descobertas.get(criatura_id, {"primeiroDia":dia,"primeiraDescobertaUnix":agora_unix,"descobridorUid":uid,"descobridores":[],"totalDescobridores":0})
 var lista: Array = registro.get("descobridores",[])
 if not lista.has(uid):
  lista.append(uid)
  registro["totalDescobridores"] = int(registro.get("totalDescobridores",0)) + 1
 registro["descobridores"] = lista.slice(-100)
 r.descobertas[criatura_id] = registro
 if r.descobertas.size() > LIMITE_DESCobERTAS:
  return {}
 return r

static func atualizar_chefe(d: Dictionary, chefe_id: String, estado_novo: String, agora_unix: int, uid: String = "") -> Dictionary:
 if not documento_valido(d) or chefe_id.is_empty() or estado_novo not in ["sinalizado","descoberto","vivo","derrotado"] or agora_unix <= 0:
  return {}
 var r := d.duplicate(true)
 var estado: Dictionary = r.chefes.get(chefe_id, {})
 estado["estado"] = estado_novo
 estado["atualizadoUnix"] = agora_unix
 if not uid.is_empty():
  estado["ultimoResponsavelUid"] = uid
 if estado_novo == "derrotado":
  estado["derrotadoUnix"] = agora_unix
  estado["exemplarVivo"] = false
  var horas_respawn := 24.0
  for evento_id in SISTEMA_ECOLOGIA_LUNAR.PERFIS_LUNARES:
   var chefe_def: Dictionary = SISTEMA_ECOLOGIA_LUNAR.obter_chefe_lunar(str(evento_id))
   if str(chefe_def.get("id","")) == chefe_id:
    horas_respawn = 72.0 if str(evento_id) == "eclipse" else 24.0
    break
  estado["proximoRespawnUnix"] = agora_unix + roundi(horas_respawn * 3600.0)
 elif estado_novo == "vivo":
  estado["exemplarVivo"] = true
 elif estado_novo in ["sinalizado","descoberto"]:
  estado["exemplarVivo"] = false
 r.chefes[chefe_id] = estado
 return r

static func obter_descoberta(d: Dictionary, criatura_id: String) -> Dictionary:
 if not documento_valido(d):
  return {}
 return d.descobertas.get(criatura_id, {}).duplicate(true)
