class_name Drawer
extends AnimatableBody3D
## Gaveta deslizante. Origem no centro inferior traseiro-centralizado da gaveta.

var drawer_id: String = ""
var size: Vector3 = Vector3(1.0, 0.2, 0.45)
var mat: String = "wood_dark"
var is_open := false
var _tween: Tween
var _audio: AudioStreamPlayer3D
var _items: Array = []


func add_item(it: Dictionary) -> void:
	_items.append(it)


func _ready() -> void:
	sync_to_physics = false
	set_meta("surface", "wood")
	var kit := BuildKit.new(self, hash(drawer_id))
	kit.group = "int_drawer"
	kit.grime = false
	var w := size.x
	var h := size.y
	var d := size.z
	var hz := d * 0.5
	# frente
	kit.box(Vector3(-w / 2, 0, hz - 0.02), Vector3(w / 2, h, hz + 0.005), mat, "none", false)
	# caixa
	kit.box(Vector3(-w / 2 + 0.01, 0.0, -hz), Vector3(w / 2 - 0.01, 0.012, hz - 0.02), "plywood", "none", false, 0.7)
	kit.box(Vector3(-w / 2 + 0.01, 0.0, -hz), Vector3(-w / 2 + 0.025, h * 0.8, hz - 0.02), "plywood", "none", false, 0.7)
	kit.box(Vector3(w / 2 - 0.025, 0.0, -hz), Vector3(w / 2 - 0.01, h * 0.8, hz - 0.02), "plywood", "none", false, 0.7)
	kit.box(Vector3(-w / 2 + 0.01, 0.0, -hz), Vector3(w / 2 - 0.01, h * 0.8, -hz + 0.015), "plywood", "none", false, 0.7)
	# puxador
	kit.box(Vector3(-0.07, h * 0.45, hz + 0.005), Vector3(0.07, h * 0.6, hz + 0.03), "rust", "none", false)
	kit.finalize()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.04)
	cs.shape = bs
	cs.position = Vector3(0, h * 0.5, hz - 0.01)
	add_child(cs)
	_audio = AudioStreamPlayer3D.new()
	_audio.unit_size = 3.0
	add_child(_audio)
	for it in _items:
		var pk := Pickup.new()
		pk.setup(it.id, it.name, it.desc, it.get("model", ""), it.get("note", ""))
		pk.position = Vector3(0, 0.02, 0)
		add_child(pk)


func get_prompt() -> String:
	return "[E] %s gaveta" % ("Fechar" if is_open else "Abrir")


func interact(_p: Node) -> void:
	is_open = not is_open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position:z", size.z * 0.62 if is_open else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	_audio.stream = load("res://assets/audio/sfx/drawer_open.wav" if is_open else "res://assets/audio/sfx/drawer_close.wav")
	_audio.volume_db = -6.0
	_audio.play()
