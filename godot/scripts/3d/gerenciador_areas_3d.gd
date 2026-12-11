extends Node
## Transição de áreas 3D sob demanda. Mantém apenas a cena atual na árvore.
## A autoridade multiplayer deverá validar a instância/área antes de confirmar a entrada.

signal transicao_iniciada(area_id: String)
signal transicao_concluida(area_id: String)
signal transicao_falhou(motivo: String)

const AREAS_INTERIORES := {
	"ferreiro": "res://scenes/3d/interiores/ferreiro.tscn",
	"curandeiro": "res://scenes/3d/interiores/curandeiro.tscn",
	"biblioteca": "res://scenes/3d/interiores/biblioteca.tscn",
	"estalagem": "res://scenes/3d/interiores/estalagem.tscn",
	"comerciante": "res://scenes/3d/interiores/comerciante.tscn",
	"guilda": "res://scenes/3d/interiores/guilda.tscn",
	"armazem": "res://scenes/3d/interiores/armazem.tscn",
	"residencia": "res://scenes/3d/interiores/residencia.tscn"
}
const CENA_EXTERNA := "res://scenes/3d/mundo_3d.tscn"

var _carregando := false
var _area_pendente := ""
var _cena_pendente := ""
var _retorno_externo: Dictionary = {}
var _restaurar_retorno := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().scene_changed.connect(_ao_trocar_cena)

func entrar(area_id: String, jogador: CharacterBody3D) -> bool:
	if _carregando or not is_instance_valid(jogador):
		return false
	if not AREAS_INTERIORES.has(area_id):
		transicao_falhou.emit("Estabelecimento desconhecido: " + area_id)
		return false
	var caminho: String = AREAS_INTERIORES[area_id]
	if not ResourceLoader.exists(caminho):
		transicao_falhou.emit("Interior ainda não instalado: " + area_id)
		return false
	_retorno_externo = {
		"posicao": jogador.global_position,
		"rotacao": jogador.global_rotation,
		"regiao": jogador.regiao_atual,
		"cena_externa": get_tree().current_scene.scene_file_path
	}
	_area_pendente = area_id
	_cena_pendente = caminho
	if not _iniciar_carregamento(caminho):
		_retorno_externo.clear()
		return false
	return true

func sair_para_exterior() -> bool:
	if _carregando or _retorno_externo.is_empty():
		return false
	_restaurar_retorno = true
	_area_pendente = "aurelia"
	var caminho_externo := str(_retorno_externo.get("cena_externa", CENA_EXTERNA))
	if caminho_externo.is_empty() or not ResourceLoader.exists(caminho_externo):
		transicao_falhou.emit("A cena externa de retorno não está disponível.")
		_restaurar_retorno = false
		return false
	_cena_pendente = caminho_externo
	if not _iniciar_carregamento(caminho_externo):
		_restaurar_retorno = false
		return false
	return true

func _iniciar_carregamento(caminho: String) -> bool:
	var erro := ResourceLoader.load_threaded_request(caminho, "PackedScene", true)
	if erro != OK:
		transicao_falhou.emit("Não foi possível iniciar o carregamento: " + caminho)
		_limpar_pendente()
		return false
	_carregando = true
	transicao_iniciada.emit(_area_pendente)
	return true

func _process(_delta: float) -> void:
	if not _carregando:
		return
	var progresso: Array = []
	var estado := ResourceLoader.load_threaded_get_status(_cena_pendente, progresso)
	if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if estado != ResourceLoader.THREAD_LOAD_LOADED:
		transicao_falhou.emit("Falha ao carregar a área: " + _cena_pendente)
		_limpar_pendente()
		return
	var cena := ResourceLoader.load_threaded_get(_cena_pendente) as PackedScene
	if cena == null:
		transicao_falhou.emit("O recurso carregado não é uma PackedScene.")
		_limpar_pendente()
		return
	var erro_troca := get_tree().change_scene_to_packed(cena)
	if erro_troca != OK:
		transicao_falhou.emit("Falha ao trocar para a área carregada.")
		_limpar_pendente()
		return
	_carregando = false

func _ao_trocar_cena() -> void:
	if _area_pendente.is_empty():
		return
	if _restaurar_retorno:
		var cena_atual := get_tree().current_scene
		if is_instance_valid(cena_atual) and cena_atual.has_method("restaurar_jogador_apos_interior"):
			cena_atual.call_deferred("restaurar_jogador_apos_interior", _retorno_externo)
		_retorno_externo.clear()
		_restaurar_retorno = false
	transicao_concluida.emit(_area_pendente)
	_area_pendente = ""
	_cena_pendente = ""

func _limpar_pendente() -> void:
	_carregando = false
	_area_pendente = ""
	_cena_pendente = ""
	_restaurar_retorno = false
