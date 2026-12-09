class_name SectorStreamer
extends Node3D
## Carrega/descarrega setores do mundo conforme a distância do jogador.
## Cada setor é um script (extends Sector) registrado em world_registry.gd com sua área (AABB).
## Fluxo: modelos pré-carregados em thread -> setor instanciado -> construção incremental por frames.

signal initial_load_done
signal progress(text: String, ratio: float)

var registry: Array = []
var loaded: Dictionary = {}      # id -> Sector
var pending: Dictionary = {}     # id -> {paths, entry}
var range_mult: float = 1.0
var _timer := 0.0
var _player: Node3D


func _ready() -> void:
	registry = WorldRegistry.SECTORS
	range_mult = float(Settings.get_v("sector_range", 1.0))
	Settings.settings_changed.connect(func(): range_mult = float(Settings.get_v("sector_range", 1.0)))


static func dist_to_box(p: Vector3, center: Vector3, ext: Vector3) -> float:
	var d := (p - center).abs() - ext
	return Vector2(maxf(d.x, 0.0), maxf(d.z, 0.0)).length()


## Carrega tudo que está no alcance de uma posição e espera terminar (tela de carregamento).
func load_initial(pos: Vector3) -> void:
	var todo := []
	for e in registry:
		if dist_to_box(pos, e.center, e.extent) < e.load * range_mult:
			todo.append(e)
	var i := 0
	for e in todo:
		progress.emit("Carregando %s..." % e.name, float(i) / maxf(todo.size(), 1))
		await _load_sector(e, 40)
		i += 1
	progress.emit("Pronto", 1.0)
	initial_load_done.emit()


func _load_sector(e: Dictionary, budget: int) -> void:
	if loaded.has(e.id) or pending.has(e.id):
		return
	if not ResourceLoader.exists(e.script):
		loaded[e.id] = Node3D.new()  # setor ainda não implementado
		return
	var script: Script = load(e.script)
	var models: Array = []
	var sc: Script = script
	while sc:
		models.append_array(sc.get_script_constant_map().get("MODELS", []))
		models.append_array(sc.get_script_constant_map().get("EXTRA_MODELS", []))
		sc = sc.get_base_script()
	var paths := Props.preload_threaded(models)
	pending[e.id] = true
	for m in paths:
		Props.get_scene(m)
		await get_tree().process_frame
	var node: Sector = script.new()
	node.name = "Sector_" + str(e.id)
	node.sector_id = e.id
	node.display_name = e.name
	node.budget_ms = budget
	add_child(node)
	loaded[e.id] = node
	if not node.is_built:
		await node.build_finished
	node.budget_ms = 5
	pending.erase(e.id)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var pos := _player.global_position
	for e in registry:
		var d := dist_to_box(pos, e.center, e.extent)
		var load_d: float = e.load * range_mult
		if d < load_d and not loaded.has(e.id) and not pending.has(e.id):
			_load_sector(e, 5)
			return  # um por vez
		elif d > load_d * 1.4 + 20.0 and loaded.has(e.id) and not pending.has(e.id):
			var n: Node = loaded[e.id]
			loaded.erase(e.id)
			n.queue_free()


func loaded_names() -> String:
	var names := []
	for k in loaded.keys():
		names.append(k)
	return ", ".join(names)
