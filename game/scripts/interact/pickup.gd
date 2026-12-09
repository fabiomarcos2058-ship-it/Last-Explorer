class_name Pickup
extends StaticBody3D
## Item coletável (camada 4: o raio de interação vê, o jogador não colide).
## Se tiver texto de nota, abre a leitura ao pegar.

var item_id: String = ""
var item_name: String = ""
var desc: String = ""
var model: String = ""
var note: String = ""
var model_scale: float = 1.0


func setup(id: String, n: String, d: String, m: String = "", note_text: String = "", sc: float = 1.0) -> Pickup:
	item_id = id
	item_name = n
	desc = d
	model = m
	note = note_text
	model_scale = sc
	return self


func _ready() -> void:
	if GameState.collected.has(item_id):
		queue_free()
		return
	collision_layer = 4
	collision_mask = 0
	var bb := AABB(Vector3(-0.1, 0, -0.07), Vector3(0.2, 0.03, 0.14))
	if model == "@pilhas":
		_battery_mesh()
		bb = AABB(Vector3(-0.06, 0, -0.05), Vector3(0.12, 0.06, 0.1))
	elif model != "":
		var inst := Props.spawn(self, model, Vector3.ZERO, 0.0, model_scale, false)
		if inst:
			var a := Props.aabb_of(model)
			bb = AABB(a.position * model_scale, a.size * model_scale)
	else:
		# folha de papel / nota
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.21, 0.28)
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.78, 0.74, 0.64)
		m.albedo_texture = Mats.tex("res://assets/textures/polyhaven/worn_plaster_wall/worn_plaster_wall_diff_2k.jpg")
		m.uv1_scale = Vector3(0.15, 0.15, 0.15)
		m.roughness = 0.95
		mi.material_override = m
		mi.position.y = 0.004
		mi.rotation.y = randf() * TAU
		add_child(mi)
		bb = AABB(Vector3(-0.15, 0, -0.15), Vector3(0.3, 0.03, 0.3))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bb.size.max(Vector3(0.18, 0.12, 0.18))
	cs.shape = bs
	cs.position = bb.get_center()
	add_child(cs)
	add_to_group("pickup")


func get_prompt() -> String:
	return "[E] %s %s" % ["Ler" if note != "" else "Pegar", item_name]


func interact(_p: Node) -> void:
	GameState.collected[item_id] = true
	if model == "@pilhas":
		GameState.spare_batteries += 1
		GameState.notify.emit("Pegou: pilhas (%d de reserva)" % GameState.spare_batteries)
		_pickup_sound()
		return
	GameState.add_item(item_id, item_name, desc if note == "" else note)
	if note != "":
		GameState.discover("nota_" + item_id, item_name, note, "Nota")
		var hud := get_tree().get_first_node_in_group("hud")
		if hud:
			hud.show_note(item_name, note)
	_pickup_sound()


func _pickup_sound() -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/sfx/pickup.wav")
	s.volume_db = -8.0
	get_parent().add_child(s)
	s.global_position = global_position
	s.play()
	s.finished.connect(s.queue_free)
	queue_free()


## Duas pilhas grandes (tipo D) deitadas: corpo escuro com faixa dourada.
func _battery_mesh() -> void:
	for i in 2:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.017
		cm.bottom_radius = 0.017
		cm.height = 0.061
		cm.radial_segments = 14
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.08, 0.09) if i == 0 else Color(0.55, 0.38, 0.08)
		m.metallic = 0.5
		m.roughness = 0.45
		mi.material_override = m
		mi.rotation.z = PI * 0.5
		mi.position = Vector3(0, 0.017, -0.02 + i * 0.038)
		add_child(mi)
