extends RefCounted
class_name CatalogoVisualEquipamentos

## Registro visual único para todos os itens equipáveis cadastrados.
## Cada ID possui miniatura própria e, quando aplicável, arte de personagem equipada.
## Arquivos finais serão adicionados em assets/equipamentos; ausência não gera placeholder.

const RECURSOS := {
	"machado_carvalho": {"inventario":"res://assets/equipamentos/machado_carvalho.svg","equipada":"res://assets/equipamentos/machado_carvalho.svg"},
	"espada_madeira": {"inventario":"res://assets/equipamentos/espada_madeira.svg","equipada":"res://assets/equipamentos/espada_madeira.svg"},
	"lanca_freixo": {"inventario":"res://assets/equipamentos/lanca_freixo.svg","equipada":"res://assets/equipamentos/lanca_freixo.svg"},
	"adagas_galho": {"inventario":"res://assets/equipamentos/adagas_galho.svg","equipada":"res://assets/equipamentos/adagas_galho.svg"},
	"arco_teixo": {"inventario":"res://assets/equipamentos/arco_teixo.svg","equipada":"res://assets/equipamentos/arco_teixo.svg"},
	"cajado_raiz": {"inventario":"res://assets/equipamentos/cajado_raiz.svg","equipada":"res://assets/equipamentos/cajado_raiz.svg"},
	"bastao_lunar": {"inventario":"res://assets/equipamentos/bastao_lunar.svg","equipada":"res://assets/equipamentos/bastao_lunar.svg"},
	"bastao_monge": {"inventario":"res://assets/equipamentos/bastao_monge.svg","equipada":"res://assets/equipamentos/bastao_monge.svg"},
	"cetro_brotos": {"inventario":"res://assets/equipamentos/cetro_brotos.svg","equipada":"res://assets/equipamentos/cetro_brotos.svg"},
	"wado_ichimonji": {"inventario":"res://assets/armas_one_piece/wado_ichimonji.svg","equipada":"res://assets/armas_one_piece/wado_ichimonji.svg"},
	"sandai_kitetsu": {"inventario":"res://assets/armas_one_piece/sandai_kitetsu.svg","equipada":"res://assets/armas_one_piece/sandai_kitetsu.svg"},
	"enma": {"inventario":"res://assets/armas_one_piece/enma.svg","equipada":"res://assets/armas_one_piece/enma.svg"},
	"espada_ferro": {"inventario":"res://assets/equipamentos/inventario/espada_ferro.png","equipada":"res://assets/equipamentos/equipados/espada_ferro.png"},
	"machado_batalha": {"inventario":"res://assets/equipamentos/inventario/machado_batalha.png","equipada":"res://assets/equipamentos/equipados/machado_batalha.png"},
	"martelo_guerra": {"inventario":"res://assets/equipamentos/inventario/martelo_guerra.png","equipada":"res://assets/equipamentos/equipados/martelo_guerra.png"},
	"lanca_aco": {"inventario":"res://assets/equipamentos/inventario/lanca_aco.png","equipada":"res://assets/equipamentos/equipados/lanca_aco.png"},
	"adaga_dupla": {"inventario":"res://assets/equipamentos/inventario/adaga_dupla.png","equipada":"res://assets/equipamentos/equipados/adaga_dupla.png"},
	"arco_longo": {"inventario":"res://assets/equipamentos/inventario/arco_longo.png","equipada":"res://assets/equipamentos/equipados/arco_longo.png"},
	"manoplas_combate": {"inventario":"res://assets/equipamentos/inventario/manoplas_combate.png","equipada":"res://assets/equipamentos/equipados/manoplas_combate.png"},
	"foice_arcana": {"inventario":"res://assets/equipamentos/inventario/foice_arcana.png","equipada":"res://assets/equipamentos/equipados/foice_arcana.png"},
	"cajado_runico": {"inventario":"res://assets/equipamentos/inventario/cajado_runico.png","equipada":"res://assets/equipamentos/equipados/cajado_runico.png"},
	"varinha_luz": {"inventario":"res://assets/equipamentos/inventario/varinha_luz.png","equipada":"res://assets/equipamentos/equipados/varinha_luz.png"},
	"orbe_ancestral": {"inventario":"res://assets/equipamentos/inventario/orbe_ancestral.png","equipada":"res://assets/equipamentos/equipados/orbe_ancestral.png"},
	"grimorio_abissal": {"inventario":"res://assets/equipamentos/inventario/grimorio_abissal.png","equipada":"res://assets/equipamentos/equipados/grimorio_abissal.png"},
	"corrente_eterea": {"inventario":"res://assets/equipamentos/inventario/corrente_eterea.png","equipada":"res://assets/equipamentos/equipados/corrente_eterea.png"},
	"espada_runa": {"inventario":"res://assets/equipamentos/inventario/espada_runa.png","equipada":"res://assets/equipamentos/equipados/espada_runa.png"},
	"lanca_tempestade": {"inventario":"res://assets/equipamentos/inventario/lanca_tempestade.png","equipada":"res://assets/equipamentos/equipados/lanca_tempestade.png"},
	"arco_estelar": {"inventario":"res://assets/equipamentos/inventario/arco_estelar.png","equipada":"res://assets/equipamentos/equipados/arco_estelar.png"},
	"escudo_madeira": {"inventario":"res://assets/equipamentos/inventario/escudo_madeira.png","equipada":"res://assets/equipamentos/equipados/escudo_madeira.png"},
	"escudo_aco": {"inventario":"res://assets/equipamentos/inventario/escudo_aco.png","equipada":"res://assets/equipamentos/equipados/escudo_aco.png"},
	"escudo_baluarte": {"inventario":"res://assets/equipamentos/inventario/escudo_baluarte.png","equipada":"res://assets/equipamentos/equipados/escudo_baluarte.png"},
	"escudo_arcano": {"inventario":"res://assets/equipamentos/inventario/escudo_arcano.png","equipada":"res://assets/equipamentos/equipados/escudo_arcano.png"},
	"elmo_couro": {"inventario":"res://assets/equipamentos/inventario/elmo_couro.png","equipada":"res://assets/equipamentos/equipados/elmo_couro.png"},
	"elmo_placas": {"inventario":"res://assets/equipamentos/inventario/elmo_placas.png","equipada":"res://assets/equipamentos/equipados/elmo_placas.png"},
	"peitoral_couro": {"inventario":"res://assets/equipamentos/inventario/peitoral_couro.png","equipada":"res://assets/equipamentos/equipados/peitoral_couro.png"},
	"peitoral_malha": {"inventario":"res://assets/equipamentos/inventario/peitoral_malha.png","equipada":"res://assets/equipamentos/equipados/peitoral_malha.png"},
	"peitoral_placas": {"inventario":"res://assets/equipamentos/inventario/peitoral_placas.png","equipada":"res://assets/equipamentos/equipados/peitoral_placas.png"},
	"calcas_couro": {"inventario":"res://assets/equipamentos/inventario/calcas_couro.png","equipada":"res://assets/equipamentos/equipados/calcas_couro.png"},
	"grevas_aco": {"inventario":"res://assets/equipamentos/inventario/grevas_aco.png","equipada":"res://assets/equipamentos/equipados/grevas_aco.png"},
	"luvas_couro": {"inventario":"res://assets/equipamentos/inventario/luvas_couro.png","equipada":"res://assets/equipamentos/equipados/luvas_couro.png"},
	"manoplas_placas": {"inventario":"res://assets/equipamentos/inventario/manoplas_placas.png","equipada":"res://assets/equipamentos/equipados/manoplas_placas.png"},
	"botas_caminhante": {"inventario":"res://assets/equipamentos/inventario/botas_caminhante.png","equipada":"res://assets/equipamentos/equipados/botas_caminhante.png"},
	"botas_placas": {"inventario":"res://assets/equipamentos/inventario/botas_placas.png","equipada":"res://assets/equipamentos/equipados/botas_placas.png"},
	"manto_arcano": {"inventario":"res://assets/equipamentos/inventario/manto_arcano.png","equipada":"res://assets/equipamentos/equipados/manto_arcano.png"},
	"anel_poder": {"inventario":"res://assets/equipamentos/inventario/anel_poder.png","equipada":"res://assets/equipamentos/equipados/anel_poder.png"},
	"colar_mana": {"inventario":"res://assets/equipamentos/inventario/colar_mana.png","equipada":"res://assets/equipamentos/equipados/colar_mana.png"},
	"bracelete_runa": {"inventario":"res://assets/equipamentos/inventario/bracelete_runa.png","equipada":"res://assets/equipamentos/equipados/bracelete_runa.png"},
	"cinto_viajante": {"inventario":"res://assets/equipamentos/inventario/cinto_viajante.png","equipada":"res://assets/equipamentos/equipados/cinto_viajante.png"},
	"kiribachi": {"inventario":"res://assets/armas_one_piece/kiribachi.svg","equipada":"res://assets/armas_one_piece/kiribachi.svg"},
	"same_kiri_bocho": {"inventario":"res://assets/armas_one_piece/same_kiri_bocho.svg","equipada":"res://assets/armas_one_piece/same_kiri_bocho.svg"},
	"espadas_nakiri": {"inventario":"res://assets/armas_one_piece/espadas_nakiri.svg","equipada":"res://assets/armas_one_piece/espadas_nakiri.svg"},
	"patas_de_gato": {"inventario":"res://assets/armas_one_piece/patas_de_gato.svg","equipada":"res://assets/armas_one_piece/patas_de_gato.svg"},
	"daisenso": {"inventario":"res://assets/armas_one_piece/daisenso.svg","equipada":"res://assets/armas_one_piece/daisenso.svg"},
	"bamboo": {"inventario":"res://assets/armas_one_piece/bamboo.svg","equipada":"res://assets/armas_one_piece/bamboo.svg"},
	"nonosama_bo": {"inventario":"res://assets/armas_one_piece/nonosama_bo.svg","equipada":"res://assets/armas_one_piece/nonosama_bo.svg"},
	"sukesan_kakusan": {"inventario":"res://assets/armas_one_piece/sukesan_kakusan.svg","equipada":"res://assets/armas_one_piece/sukesan_kakusan.svg"},
	"franken": {"inventario":"res://assets/armas_one_piece/franken.svg","equipada":"res://assets/armas_one_piece/franken.svg"},
	"eisen_whip": {"inventario":"res://assets/armas_one_piece/eisen_whip.svg","equipada":"res://assets/armas_one_piece/eisen_whip.svg"},
	"bruiser_axe": {"inventario":"res://assets/armas_one_piece/bruiser_axe.svg","equipada":"res://assets/armas_one_piece/bruiser_axe.svg"},
	"kashu": {"inventario":"res://assets/armas_one_piece/kashu.svg","equipada":"res://assets/armas_one_piece/kashu.svg"},
	"yubashiri": {"inventario":"res://assets/armas_one_piece/yubashiri.svg","equipada":"res://assets/armas_one_piece/yubashiri.svg"},
	"yamaoroshi": {"inventario":"res://assets/armas_one_piece/yamaoroshi.svg","equipada":"res://assets/armas_one_piece/yamaoroshi.svg"},
	"shigure": {"inventario":"res://assets/armas_one_piece/shigure.svg","equipada":"res://assets/armas_one_piece/shigure.svg"},
	"kirisame": {"inventario":"res://assets/armas_one_piece/kirisame.svg","equipada":"res://assets/armas_one_piece/kirisame.svg"},
	"terry_sword": {"inventario":"res://assets/armas_one_piece/terry_sword.svg","equipada":"res://assets/armas_one_piece/terry_sword.svg"},
	"warabide": {"inventario":"res://assets/armas_one_piece/warabide.svg","equipada":"res://assets/armas_one_piece/warabide.svg"},
	"kessui": {"inventario":"res://assets/armas_one_piece/kessui.svg","equipada":"res://assets/armas_one_piece/kessui.svg"},
	"soto_muso": {"inventario":"res://assets/armas_one_piece/soto_muso.svg","equipada":"res://assets/armas_one_piece/soto_muso.svg"},
	"takeru": {"inventario":"res://assets/armas_one_piece/takeru.svg","equipada":"res://assets/armas_one_piece/takeru.svg"},
	"mogura": {"inventario":"res://assets/armas_one_piece/mogura.svg","equipada":"res://assets/armas_one_piece/mogura.svg"},
	"napoleon": {"inventario":"res://assets/armas_one_piece/napoleon.svg","equipada":"res://assets/armas_one_piece/napoleon.svg"},
	"punishers": {"inventario":"res://assets/armas_one_piece/punishers.svg","equipada":"res://assets/armas_one_piece/punishers.svg"},
	"shusui": {"inventario":"res://assets/armas_one_piece/shusui.svg","equipada":"res://assets/armas_one_piece/shusui.svg"},
	"nidai_kitetsu": {"inventario":"res://assets/armas_one_piece/nidai_kitetsu.svg","equipada":"res://assets/armas_one_piece/nidai_kitetsu.svg"},
	"ame_no_habakiri": {"inventario":"res://assets/armas_one_piece/ame_no_habakiri.svg","equipada":"res://assets/armas_one_piece/ame_no_habakiri.svg"},
	"raiu": {"inventario":"res://assets/armas_one_piece/raiu.svg","equipada":"res://assets/armas_one_piece/raiu.svg"},
	"durandal": {"inventario":"res://assets/armas_one_piece/durandal.svg","equipada":"res://assets/armas_one_piece/durandal.svg"},
	"soul_solid": {"inventario":"res://assets/armas_one_piece/soul_solid.svg","equipada":"res://assets/armas_one_piece/soul_solid.svg"},
	"pretzel": {"inventario":"res://assets/armas_one_piece/pretzel.svg","equipada":"res://assets/armas_one_piece/pretzel.svg"},
	"shirauo": {"inventario":"res://assets/armas_one_piece/shirauo.svg","equipada":"res://assets/armas_one_piece/shirauo.svg"},
	"oto": {"inventario":"res://assets/armas_one_piece/oto.svg","equipada":"res://assets/armas_one_piece/oto.svg"},
	"kogarashi": {"inventario":"res://assets/armas_one_piece/kogarashi.svg","equipada":"res://assets/armas_one_piece/kogarashi.svg"},
	"funkfreed": {"inventario":"res://assets/armas_one_piece/funkfreed.svg","equipada":"res://assets/armas_one_piece/funkfreed.svg"},
	"yakuza_kasen": {"inventario":"res://assets/armas_one_piece/yakuza_kasen.svg","equipada":"res://assets/armas_one_piece/yakuza_kasen.svg"},
	"espada_rayleigh": {"inventario":"res://assets/armas_one_piece/espada_rayleigh.svg","equipada":"res://assets/armas_one_piece/espada_rayleigh.svg"},
	"espadas_vista": {"inventario":"res://assets/armas_one_piece/espadas_vista.svg","equipada":"res://assets/armas_one_piece/espadas_vista.svg"},
	"espada_sukiyaki": {"inventario":"res://assets/armas_one_piece/espada_sukiyaki.svg","equipada":"res://assets/armas_one_piece/espada_sukiyaki.svg"},
	"gryphon": {"inventario":"res://assets/armas_one_piece/gryphon.svg","equipada":"res://assets/armas_one_piece/gryphon.svg"},
	"kikoku": {"inventario":"res://assets/armas_one_piece/kikoku.svg","equipada":"res://assets/armas_one_piece/kikoku.svg"},
	"murakumogiri": {"inventario":"res://assets/armas_one_piece/murakumogiri.svg","equipada":"res://assets/armas_one_piece/murakumogiri.svg"},
	"ace": {"inventario":"res://assets/armas_one_piece/ace.svg","equipada":"res://assets/armas_one_piece/ace.svg"},
	"shodai_kitetsu": {"inventario":"res://assets/armas_one_piece/shodai_kitetsu.svg","equipada":"res://assets/armas_one_piece/shodai_kitetsu.svg"},
	"yoru": {"inventario":"res://assets/armas_one_piece/yoru.svg","equipada":"res://assets/armas_one_piece/yoru.svg"},
	"tripla_katana": {"inventario":"res://assets/armas_one_piece/tripla_katana.svg","equipada":"res://assets/armas_one_piece/tripla_katana.svg"},
}

static func obter_caminho_miniatura(item_id: String) -> String:
	var dados: Dictionary = RECURSOS.get(item_id.strip_edges().to_lower(), {})
	return str(dados.get("inventario", ""))

static func obter_caminho_equipado(item_id: String) -> String:
	var dados: Dictionary = RECURSOS.get(item_id.strip_edges().to_lower(), {})
	return str(dados.get("equipada", ""))

static func possui_miniatura(item_id: String) -> bool:
	var caminho := obter_caminho_miniatura(item_id)
	return not caminho.is_empty() and ResourceLoader.exists(caminho)

static func possui_arte_equipada(item_id: String) -> bool:
	var caminho := obter_caminho_equipado(item_id)
	return not caminho.is_empty() and ResourceLoader.exists(caminho)

static func listar_ids() -> Array:
	return RECURSOS.keys()
