class_name Door
extends Node3D
## Porta com dobradiça. Nó posicionado na dobradiça, no piso; a folha se estende para +X local.
## Estado salvo em GameState.doors. O diretor de terror pode alterar o estado quando ninguém vê.

var door_id: String = ""
var width: float = 0.86
var height: float = 2.05
var thickness: float = 0.045
var leaf_mat: String = "wood_dark"
var panel_mat: String = "plywood"
var style: String = "panel"     # panel | plain | metal | cabinet | glass
var open_angle: float = 100.0
var swing: float = 1.0           # 1 ou -1 (lado para onde abre)
var locked_key: String = ""
var start_open: float = 0.0      # 0..1 fração aberta inicial
var label_name: String = "porta"

var leaf: AnimatableBody3D
var is_open: bool = false
var _tween: Tween
var _audio: AudioStreamPlayer3D


func setup(id: String, w: float, h: float, opts: Dictionary = {}) -> Door:
	door_id = id
	width = w
	height = h
	for k in opts.keys():
		set(k, opts[k])
	return self


func _ready() -> void:
	leaf = AnimatableBody3D.new()
	leaf.sync_to_physics = false
	leaf.set_meta("surface", "wood")
	add_child(leaf)
	var kit := BuildKit.new(leaf, hash(door_id))
	kit.group = "door"
	kit.grime = false
	var t := thickness
	var mat := leaf_mat
	match style:
		"metal":
			kit.box(Vector3(0, 0.01, -t * 0.5), Vector3(width, height, t * 0.5), mat, "none", false)
		"cabinet":
			kit.box(Vector3(0, 0, -t * 0.5), Vector3(width, height, t * 0.5), mat, "none", false)
		"glass":
			kit.box(Vector3(0, 0.01, -t * 0.5), Vector3(0.1, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(width - 0.1, 0.01, -t * 0.5), Vector3(width, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(0.1, 0.01, -t * 0.5), Vector3(width - 0.1, 0.25, t * 0.5), mat, "none", false)
			kit.box(Vector3(0.1, height - 0.12, -t * 0.5), Vector3(width - 0.1, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(0.1, 0.25, -0.004), Vector3(width - 0.1, height - 0.12, 0.004), "glass_dirty", "none", false)
		_:
			# moldura da folha + almofada de compensado (como as portas do banco)
			var rail := 0.12
			kit.box(Vector3(0, 0.01, -t * 0.5), Vector3(rail, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(width - rail, 0.01, -t * 0.5), Vector3(width, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(rail, 0.01, -t * 0.5), Vector3(width - rail, 0.22, t * 0.5), mat, "none", false)
			kit.box(Vector3(rail, height - 0.16, -t * 0.5), Vector3(width - rail, height, t * 0.5), mat, "none", false)
			kit.box(Vector3(rail, height * 0.46, -t * 0.5), Vector3(width - rail, height * 0.46 + 0.1, t * 0.5), mat, "none", false)
			var pm := panel_mat if style == "panel" else mat
			kit.box(Vector3(rail, 0.22, -t * 0.3), Vector3(width - rail, height * 0.46, t * 0.3), pm, "none", false)
			kit.box(Vector3(rail, height * 0.46 + 0.1, -t * 0.3), Vector3(width - rail, height - 0.16, t * 0.3), pm, "none", false)
	# maçaneta
	if style != "cabinet":
		for s in [-1.0, 1.0]:
			kit.box(Vector3(width - 0.1, 0.95, s * (t * 0.5 + 0.005)), Vector3(width - 0.05, 1.08, s * (t * 0.5 + 0.012)), "rust", "none", false)
			kit.box(Vector3(width - 0.11, 0.99, s * (t * 0.5 + 0.01)), Vector3(width - 0.04, 1.04, s * (t * 0.5 + 0.06)), "metal_plate", "none", false)
	else:
		kit.box(Vector3(width - 0.07, height * 0.5 - 0.05, t * 0.5), Vector3(width - 0.05, height * 0.5 + 0.05, t * 0.5 + 0.03), "metal_plate", "none", false)
	if thickness > 0.2:
		# porta de cofre: volante de 6 raios, aro e trincos
		var c := Vector3(width * 0.55, height * 0.5, -t * 0.5 - 0.06)
		for i in 6:
			var ang := PI * i / 6.0
			kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), ang), c), Vector3(0.8, 0.045, 0.045), "rust", "none", false)
		for i in 16:
			var a2 := TAU * i / 16.0
			kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), a2), c + Vector3(cos(a2), sin(a2), 0) * 0.4), Vector3(0.06, 0.17, 0.05), "rust", "none", false)
		kit.box(Vector3(width * 0.55 - 0.08, height * 0.5 - 0.08, -t * 0.5 - 0.1), Vector3(width * 0.55 + 0.08, height * 0.5 + 0.08, -t * 0.5), "metal_plate", "none", false)
		for yy in [0.35, height * 0.5, height - 0.35]:
			kit.box(Vector3(width - 0.05, yy - 0.05, -0.08), Vector3(width + 0.06, yy + 0.05, 0.08), "metal_plate", "none", false)
	kit.finalize()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, height, maxf(t, 0.04))
	cs.shape = bs
	cs.position = Vector3(width * 0.5, height * 0.5, 0)
	leaf.add_child(cs)
	_audio = AudioStreamPlayer3D.new()
	_audio.position = Vector3(width * 0.5, 1.2, 0)
	_audio.unit_size = 5.0
	add_child(_audio)
	add_to_group("door")
	var saved = GameState.doors.get(door_id, null)
	if saved != null:
		is_open = bool(saved)
		leaf.rotation.y = deg_to_rad(open_angle * swing) if is_open else 0.0
	elif start_open > 0.0:
		is_open = start_open > 0.5
		leaf.rotation.y = deg_to_rad(open_angle * swing * start_open)


func get_prompt() -> String:
	if locked_key != "" and not GameState.has_item(locked_key):
		return "[E] %s (trancada)" % label_name.capitalize()
	return "[E] %s %s" % ["Fechar" if is_open else "Abrir", label_name]


func interact(_player: Node) -> void:
	if locked_key != "" and not GameState.has_item(locked_key):
		_play("res://assets/audio/sfx/locked.wav", -6.0)
		GameState.notify.emit("Está trancada. Talvez haja uma chave em algum lugar.")
		return
	if locked_key != "":
		GameState.flags["unlocked_" + door_id] = true
	set_open(not is_open, true)


func set_open(open: bool, audible: bool = true, speed: float = 1.0) -> void:
	is_open = open
	GameState.doors[door_id] = open
	var target := deg_to_rad(open_angle * swing) if open else 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(leaf, "rotation:y", target, (1.1 if open else 0.8) / speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	if audible:
		if open:
			_play("res://assets/audio/sfx/door_open.wav" if randf() < 0.5 else "res://assets/audio/sfx/door_open_b.wav", -4.0)
		else:
			_tween.tween_callback(_play.bind("res://assets/audio/sfx/door_close.wav", -2.0))


## Usado pelo terror: muda o estado instantaneamente, sem som.
func set_state_silent(open: bool) -> void:
	is_open = open
	GameState.doors[door_id] = open
	leaf.rotation.y = deg_to_rad(open_angle * swing) if open else 0.0


func _play(path: String, db: float) -> void:
	_audio.stream = load(path)
	_audio.volume_db = db
	_audio.pitch_scale = randf_range(0.92, 1.05)
	_audio.play()
