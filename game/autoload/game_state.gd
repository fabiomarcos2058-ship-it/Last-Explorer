extends Node
## Estado persistente da exploração: horário, inventário, descobertas, portas, itens coletados.
## Salvo em JSON (user://saves/slot_N.json).

signal notify(text: String)
signal inventory_changed
signal discovery_added(id: String)
signal pauta_changed

const TIMES := [
	{id = "manha", name = "Manhã", hour = 7.5},
	{id = "meio_dia", name = "Meio-dia", hour = 12.2},
	{id = "tarde", name = "Tarde", hour = 15.8},
	{id = "entardecer", name = "Entardecer", hour = 18.6},
	{id = "noite", name = "Noite", hour = 22.0},
	{id = "madrugada", name = "Madrugada", hour = 3.4},
]

const SPAWNS := [
	{id = "rua", name = "Avenida Superior (rua)", pos = Vector3(-20, 0.2, -2), yaw = 0.0},
	{id = "banco", name = "Frente do Banco Van Blarcom", pos = Vector3(-44, 0.2, 3.0), yaw = PI},
	{id = "arcade", name = "Frente do Edifício Arcade", pos = Vector3(60, 0.2, 2.0), yaw = PI},
	{id = "bosque", name = "Trilha do bosque", pos = Vector3(150, 0.2, 14.0), yaw = PI},
]

var time_index: int = 4
var spawn_index: int = 0
var inventory: Array = []          # [{id, name, desc}]
var discoveries: Dictionary = {}   # id -> {title, text, cat, t}
var doors: Dictionary = {}         # door_id -> open (bool)
var collected: Dictionary = {}     # pickup_id -> true
var flags: Dictionary = {}         # flags gerais (terror, segredos)
var photos: int = 0
var battery: float = 1.0           # carga das pilhas da lanterna (0..1)
var spare_batteries: int = 1      # pilhas reserva na mochila
var pauta: Array = []              # ids da pauta de fotos (ver Pauta)
var playtime: float = 0.0
var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var has_save_position: bool = false
var loading_from_save: bool = false


func _process(delta: float) -> void:
	if get_tree().current_scene and get_tree().current_scene.name == "Game" and not get_tree().paused:
		playtime += delta


func new_game(t: int, s: int) -> void:
	time_index = t
	spawn_index = s
	inventory.clear()
	discoveries.clear()
	doors.clear()
	collected.clear()
	flags.clear()
	photos = 0
	battery = 1.0
	spare_batteries = 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	pauta = Pauta.generate(rng)
	playtime = 0.0
	has_save_position = false
	loading_from_save = false


func time_info() -> Dictionary:
	return TIMES[clampi(time_index, 0, TIMES.size() - 1)]


func is_dark_time() -> bool:
	return time_index >= 3


# ------------------------------------------------------------------ inventário

func add_item(id: String, item_name: String, desc: String) -> void:
	inventory.append({id = id, name = item_name, desc = desc})
	inventory_changed.emit()
	notify.emit("Pegou: %s" % item_name)


func has_item(id: String) -> bool:
	for it in inventory:
		if it.id == id:
			return true
	return false


# ------------------------------------------------------------------ descobertas

func discover(id: String, title: String, text: String, cat: String = "Local") -> bool:
	if discoveries.has(id):
		return false
	discoveries[id] = {title = title, text = text, cat = cat, t = playtime}
	discovery_added.emit(id)
	notify.emit("Registro: %s" % title)
	_check_pauta(id)
	return true


# ------------------------------------------------------------------ pauta de fotos

func pauta_items() -> Array:
	var out := pauta.duplicate()
	if pauta_final_unlocked():
		out.append(Pauta.FINAL)
	return out


func pauta_done_count() -> int:
	var n := 0
	for id in pauta:
		if Pauta.is_done(str(id), discoveries):
			n += 1
	return n


func pauta_final_unlocked() -> bool:
	return not pauta.is_empty() and pauta_done_count() >= pauta.size()


func pauta_complete() -> bool:
	return pauta_final_unlocked() and Pauta.is_done(Pauta.FINAL, discoveries)


func _check_pauta(new_id: String) -> void:
	if pauta.is_empty():
		return
	for id in pauta_items():
		var sid := str(id)
		var key := "foto_" + sid
		var hit := new_id == key or (sid == Pauta.ANOMALY and new_id in ["foto_silhueta", "foto_aparicao"])
		if not hit:
			continue
		pauta_changed.emit()
		if sid == Pauta.FINAL:
			notify.emit("Pauta completa.")
		else:
			notify.emit("Pauta: %d/%d  —  %s" % [pauta_done_count(), pauta.size(), Pauta.info(sid).title])
			if pauta_final_unlocked():
				notify.emit("Nova foto na pauta: %s (J)" % Pauta.FINAL_INFO.title)
		return


# ------------------------------------------------------------------ salvar / carregar

func save_path(slot: int) -> String:
	return "user://saves/slot_%d.json" % slot


func save_game(slot: int = 0) -> bool:
	DirAccess.make_dir_recursive_absolute("user://saves")
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player_pos = player.global_position
		player_yaw = player.rotation.y
	var data := {
		version = 1, time_index = time_index, spawn_index = spawn_index,
		inventory = inventory, discoveries = discoveries, doors = doors,
		collected = collected, flags = flags, photos = photos, playtime = playtime, pauta = pauta, battery = battery, spare_batteries = spare_batteries,
		player = [player_pos.x, player_pos.y, player_pos.z, player_yaw],
		saved_at = Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(save_path(slot), FileAccess.WRITE)
	if f == null:
		notify.emit("Falha ao salvar.")
		return false
	f.store_string(JSON.stringify(data, "\t"))
	notify.emit("Progresso salvo.")
	return true


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(save_path(slot))


func load_game(slot: int = 0) -> bool:
	if not has_save(slot):
		return false
	var txt := FileAccess.get_file_as_string(save_path(slot))
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	time_index = int(data.get("time_index", 4))
	spawn_index = int(data.get("spawn_index", 0))
	inventory = data.get("inventory", [])
	discoveries = data.get("discoveries", {})
	doors = data.get("doors", {})
	collected = data.get("collected", {})
	flags = data.get("flags", {})
	photos = int(data.get("photos", 0))
	pauta = data.get("pauta", [])
	battery = float(data.get("battery", 1.0))
	spare_batteries = int(data.get("spare_batteries", 1))
	if pauta.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		pauta = Pauta.generate(rng)
	playtime = float(data.get("playtime", 0.0))
	var p: Array = data.get("player", [0, 0, 0, 0])
	player_pos = Vector3(p[0], p[1], p[2])
	player_yaw = float(p[3])
	has_save_position = true
	loading_from_save = true
	return true


func save_info(slot: int = 0) -> String:
	if not has_save(slot):
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path(slot)))
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	var t: int = int(data.get("time_index", 0))
	# "2026-12-08T20:26:11" -> "08/12 20:26"
	var sa := str(data.get("saved_at", ""))
	if sa.length() >= 16 and sa[10] == "T":
		sa = "%s/%s %s" % [sa.substr(8, 2), sa.substr(5, 2), sa.substr(11, 5)]
	return "%s  ·  %s  ·  %d registros" % [sa, TIMES[clampi(t, 0, 5)].name, (data.get("discoveries", {}) as Dictionary).size()]
