extends RefCounted
## Variantes individuais determinísticas. Não cria novas espécies.
const MAX_MUTACOES := 3
const RARIDADES_INDIVIDUAIS := [
 {"id":"comum","peso":7600,"multiplicadorAtributos":1.0,"escala":1.0},
 {"id":"incomum","peso":1800,"multiplicadorAtributos":1.04,"escala":1.0},
 {"id":"raro","peso":500,"multiplicadorAtributos":1.10,"escala":1.03},
 {"id":"epico","peso":90,"multiplicadorAtributos":1.18,"escala":1.07},
 {"id":"lendario","peso":9,"multiplicadorAtributos":1.30,"escala":1.12},
 {"id":"mitico","peso":1,"multiplicadorAtributos":1.45,"escala":1.18}
]
const CATALOGO_MUTACOES := [
 {"id":"albino","grupo":"pigmentacao","peso":18,"biomas":[],"tagsVisuais":["pigmento_branco","olhos_claros"],"comportamento":"cauteloso","modificadores":{"defesa":-0.02,"agilidade":0.03}},
 {"id":"melanico","grupo":"pigmentacao","peso":22,"biomas":[],"tagsVisuais":["pigmento_escuro"],"comportamento":"noturno","modificadores":{"agilidade":0.04}},
 {"id":"cristais_arcanos","grupo":"energia","peso":8,"biomas":["floresta_arcana","sombras"],"tagsVisuais":["cristais_arcanos","brilho_sutil"],"comportamento":"arcano","modificadores":{"poderMagico":0.12,"vidaMaxima":-0.03}},
 {"id":"nucleo_fulgurante","grupo":"energia","peso":5,"biomas":["deserto_ancestral","imperio"],"tagsVisuais":["fissuras_luminosas","particulas"],"comportamento":"agressivo","modificadores":{"ataque":0.10,"manaMaxima":0.08}},
 {"id":"pelagem_gelida","grupo":"adaptacao","peso":12,"biomas":["montanhas_geladas"],"tagsVisuais":["pelagem_neve","vapor_frio"],"comportamento":"resistente_frio","modificadores":{"defesa":0.08,"agilidade":-0.02}},
 {"id":"branquias_adaptadas","grupo":"adaptacao","peso":10,"biomas":["mar_eternal"],"tagsVisuais":["branquias","nadadeiras"],"comportamento":"aquatico","modificadores":{"agilidade":0.10}},
 {"id":"carapaca_reforcada","grupo":"estrutura","peso":16,"biomas":[],"tagsVisuais":["placas_adicionais"],"comportamento":"defensivo","modificadores":{"defesa":0.12,"agilidade":-0.04}},
 {"id":"membros_predatorios","grupo":"estrutura","peso":14,"biomas":[],"tagsVisuais":["garras_ou_membros_reforcados"],"comportamento":"cacador","modificadores":{"ataque":0.08,"agilidade":0.06}},
 {"id":"porte_colossal","grupo":"porte","peso":4,"biomas":[],"tagsVisuais":["porte_colossal"],"comportamento":"territorial","modificadores":{"vidaMaxima":0.22,"ataque":0.10,"agilidade":-0.10}},
 {"id":"porte_miniatura","grupo":"porte","peso":9,"biomas":[],"tagsVisuais":["porte_reduzido"],"comportamento":"evasivo","modificadores":{"vidaMaxima":-0.08,"agilidade":0.14}},
 {"id":"olhos_lunares","grupo":"sentidos","peso":7,"biomas":["sombras","floresta_arcana"],"tagsVisuais":["olhos_luminescentes"],"comportamento":"ativo_noite","modificadores":{"agilidade":0.05,"poderMagico":0.06}},
 {"id":"ecos_ancestrais","grupo":"linhagem","peso":2,"biomas":[],"tagsVisuais":["marcas_ancestrais","aura_antiga"],"comportamento":"dominante","modificadores":{"vidaMaxima":0.12,"ataque":0.12,"defesa":0.08}}
]

static func gerar_variante(especie: Dictionary, semente: int, contexto: Dictionary = {}) -> Dictionary:
 var especie_id := str(especie.get("id", "")).strip_edges()
 if especie_id.is_empty() or especie_id.length() > 128:
  return {"ok":false,"erro":"Espécie-base inválida."}
 var rng := RandomNumberGenerator.new()
 rng.seed = semente
 var raridade := _sortear_ponderado(RARIDADES_INDIVIDUAIS, "peso", rng)
 if raridade.is_empty():
  return {"ok":false,"erro":"Tabela de raridades inválida."}
 var bioma := str(contexto.get("bioma", ""))
 var elegiveis: Array = []
 for mutacao in CATALOGO_MUTACOES:
  var biomas: Array = mutacao.get("biomas", [])
  if biomas.is_empty() or biomas.has(bioma):
   elegiveis.append(mutacao)
 var chance := clampf(float(contexto.get("chanceMutacao", 0.12)), 0.0, 0.8)
 if bool(contexto.get("noite", false)):
  chance += 0.04
 if bool(contexto.get("eclipse", false)):
  chance += 0.12
 if str(contexto.get("faseLunar", "")) == "lua_cheia":
  chance += 0.03
 chance = clampf(chance, 0.0, 0.9)
 var quantidade := 0
 if rng.randf() < chance:
  quantidade = 1
  if rng.randf() < chance * 0.30:
   quantidade = 2
   if rng.randf() < chance * 0.10:
    quantidade = 3
 var mutacoes: Array = []
 var grupos_usados: Dictionary = {}
 for _i in range(mini(quantidade, MAX_MUTACOES)):
  var candidatos: Array = []
  for mutacao in elegiveis:
   if not grupos_usados.has(str(mutacao.get("grupo", ""))):
    candidatos.append(mutacao)
  var escolhida := _sortear_ponderado(candidatos, "peso", rng)
  if escolhida.is_empty():
   break
  mutacoes.append(str(escolhida.get("id", "")))
  grupos_usados[str(escolhida.get("grupo", ""))] = true
 var modificadores: Dictionary = {}
 var tags: Array = []
 var comportamentos: Array = []
 for id_mutacao in mutacoes:
  var definicao := _obter_mutacao(id_mutacao)
  for atributo in definicao.get("modificadores", {}):
   modificadores[atributo] = float(modificadores.get(atributo, 0.0)) + float(definicao["modificadores"][atributo])
  for tag in definicao.get("tagsVisuais", []):
   if not tags.has(tag):
    tags.append(tag)
  var comportamento := str(definicao.get("comportamento", ""))
  if not comportamento.is_empty():
   comportamentos.append(comportamento)
 var escala := float(raridade.get("escala", 1.0))
 if mutacoes.has("porte_colossal"):
  escala *= 1.22
 elif mutacoes.has("porte_miniatura"):
  escala *= 0.78
 return {
  "ok":true,"especieId":especie_id,"sementeVariante":semente,
  "identidadeVariante":especie_id + "#" + str(semente),
  "raridadeIndividuo":str(raridade.get("id", "comum")),
  "multiplicadorRaridade":float(raridade.get("multiplicadorAtributos", 1.0)),
  "escalaRelativa":escala,"mutacoes":mutacoes,"tagsVisuais":tags,
  "comportamentosAdicionais":comportamentos,"modificadoresAtributos":modificadores,
  "contextoGeracao":{"bioma":bioma,"noite":bool(contexto.get("noite", false)),"eclipse":bool(contexto.get("eclipse", false)),"faseLunar":str(contexto.get("faseLunar", ""))}
 }

static func aplicar_a_atributos(atributos_base: Dictionary, variante: Dictionary) -> Dictionary:
 var resultado := atributos_base.duplicate(true)
 var multiplicador := clampf(float(variante.get("multiplicadorRaridade", 1.0)), 1.0, 2.0)
 var modificadores: Dictionary = variante.get("modificadoresAtributos", {})
 for atributo in ["vidaMaxima","ataque","defesa","manaMaxima","agilidade","poderMagico"]:
  if not resultado.has(atributo):
   continue
  var fator := clampf(1.0 + float(modificadores.get(atributo, 0.0)), 0.5, 2.0)
  resultado[atributo] = maxi(1, int(round(float(resultado[atributo]) * multiplicador * fator)))
 return resultado

static func validar_variante(variante: Dictionary) -> bool:
 if not bool(variante.get("ok", false)):
  return false
 if str(variante.get("especieId", "")).is_empty() or str(variante.get("identidadeVariante", "")).is_empty():
  return false
 if not ["comum","incomum","raro","epico","lendario","mitico"].has(str(variante.get("raridadeIndividuo", ""))):
  return false
 var mutacoes: Array = variante.get("mutacoes", [])
 if mutacoes.size() > MAX_MUTACOES:
  return false
 var vistos: Dictionary = {}
 var grupos: Dictionary = {}
 for id in mutacoes:
  var definicao := _obter_mutacao(str(id))
  if definicao.is_empty() or vistos.has(str(id)):
   return false
  var grupo := str(definicao.get("grupo", ""))
  if grupos.has(grupo):
   return false
  vistos[str(id)] = true
  grupos[grupo] = true
 return true

static func _sortear_ponderado(opcoes: Array, campo_peso: String, rng: RandomNumberGenerator) -> Dictionary:
 var total := 0
 for opcao in opcoes:
  if opcao is Dictionary:
   total += maxi(0, int(opcao.get(campo_peso, 0)))
 if total <= 0:
  return {}
 var sorteio := rng.randi_range(1, total)
 for opcao in opcoes:
  if not (opcao is Dictionary):
   continue
  sorteio -= maxi(0, int(opcao.get(campo_peso, 0)))
  if sorteio <= 0:
   return opcao.duplicate(true)
 return {}

static func _obter_mutacao(id: String) -> Dictionary:
 for mutacao in CATALOGO_MUTACOES:
  if str(mutacao.get("id", "")) == id:
   return mutacao
 return {}
