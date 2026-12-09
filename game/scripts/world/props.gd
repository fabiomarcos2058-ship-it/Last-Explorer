class_name Props
extends RefCounted
## Instanciação de modelos 3D (Poly Haven glTF / modelos próprios .glb) com cache,
## colisão automática por AABB e utilitários para repetir peças modulares.

static var _scenes: Dictionary = {}
static var _aabbs: Dictionary = {}
static var _meshes: Dictionary = {}
## Correção de escala de modelos exportados em unidade errada (a estante da Poly Haven vem com ~21 m de altura).
const SCALE_FIX := {"steel_frame_shelves_01": 0.1}
## Modelos com a origem no centro (e não na base): spawn() os apoia no chão automaticamente.
## Sem isso o pneu afundava 30 cm no asfalto e o ar-condicionado 32 cm na grama.
const GROUND_FIX := ["old_tyre", "rusted_wheel_rim_01", "exterior_aircon_unit"]


static func path_of(model: String) -> String:
	if model.begins_with("custom:"):
		return "res://assets/models/custom/%s.glb" % model.substr(7)
	return "res://assets/models/polyhaven/%s/%s_1k.gltf" % [model, model]


static func get_scene(model: String) -> PackedScene:
	if _scenes.has(model):
		return _scenes[model]
	var p := path_of(model)
	var ps: PackedScene = null
	if ResourceLoader.exists(p):
		ps = ResourceLoader.load(p) as PackedScene
	else:
		push_warning("Modelo ausente: " + p)
	_scenes[model] = ps
	return ps


## Lista os modelos ainda não carregados (o streamer os carrega um por frame antes de construir o setor).
## Obs.: carregamento em thread (load_threaded_request) travava o loop principal no Vulkan/D3D12
## do Godot 4.7 com glTF + texturas; por isso o carregamento é síncrono e distribuído entre frames.
static func preload_threaded(models: Array) -> Array:
	var paths := []
	for m in models:
		if _scenes.has(m):
			continue
		var p := path_of(m)
		if ResourceLoader.exists(p):
			paths.append(m)
	return paths


static func spawn(parent: Node3D, model: String, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0, collide: bool = true, surface: String = "wood") -> Node3D:
	var ps := get_scene(model)
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	scale *= float(SCALE_FIX.get(model, 1.0))
	if model in GROUND_FIX:
		pos.y -= aabb_of(model).position.y * scale
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3.ONE * scale
	parent.add_child(inst)
	if collide:
		var bb := aabb_of(model)
		if bb.size.length() > 0.01:
			var body := StaticBody3D.new()
			body.set_meta("surface", surface)
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = bb.size.max(Vector3(0.05, 0.05, 0.05))
			cs.shape = shape
			cs.position = bb.get_center()
			body.add_child(cs)
			inst.add_child(body)
	return inst


## Pendura um modelo de teto: o topo do modelo encosta em ceiling (face de baixo da laje).
static func hang(parent: Node3D, model: String, ceiling: Vector3, rot_y: float = 0.0, scale: float = 1.0) -> Node3D:
	var bb := aabb_of(model)
	var s := scale * float(SCALE_FIX.get(model, 1.0))
	return spawn(parent, model, ceiling - Vector3(0, bb.end.y * s, 0), rot_y, scale, false)


## Apoia um modelo no piso: a base do AABB encosta em floor_pos.y (modelos com origem fora da base).
static func place(parent: Node3D, model: String, floor_pos: Vector3, rot_y: float = 0.0, scale: float = 1.0, collide: bool = true, surface: String = "wood") -> Node3D:
	var bb := aabb_of(model)
	var s := scale * float(SCALE_FIX.get(model, 1.0))
	return spawn(parent, model, floor_pos - Vector3(0, bb.position.y * s, 0), rot_y, scale, collide, surface)


## AABB local (sem escala) do modelo, calculada uma vez.
static func aabb_of(model: String) -> AABB:
	if _aabbs.has(model):
		return _aabbs[model]
	var ps := get_scene(model)
	var result := AABB()
	if ps:
		var inst: Node3D = ps.instantiate()
		var first := true
		for mi in _find_meshes(inst):
			var xf := _xf_to_root(mi, inst)
			var bb: AABB = xf * mi.get_aabb()
			if first:
				result = bb
				first = false
			else:
				result = result.merge(bb)
		inst.free()
	_aabbs[model] = result
	return result


## Primeira malha + materiais (para MultiMesh de vegetação).
static func mesh_of(model: String) -> Array:
	if _meshes.has(model):
		return _meshes[model]
	var out := []
	var ps := get_scene(model)
	if ps:
		var inst: Node3D = ps.instantiate()
		for mi in _find_meshes(inst):
			out.append({mesh = mi.mesh, xf = _xf_to_root(mi, inst), mat = mi.get_active_material(0)})
		inst.free()
	_meshes[model] = out
	return out


static func _find_meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_find_meshes(c))
	return out


static func _xf_to_root(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D()
	var cur: Node = n
	while cur and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


## Repete um modelo modular ao longo de uma linha (cercas, canos, fiação).
static func tile_along(parent: Node3D, model: String, a: Vector3, b: Vector3, collide: bool = true, scale: float = 1.0) -> void:
	var bb := aabb_of(model)
	var seg := b - a
	var L := Vector2(seg.x, seg.z).length()
	if L < 0.1 or bb.size.length() < 0.01:
		return
	var piece := maxf(bb.size.x, bb.size.z) * scale
	var along_x := bb.size.x >= bb.size.z
	var yaw := atan2(-seg.z, seg.x) if along_x else atan2(seg.x, seg.z)
	var count: int = maxi(1, int(round(L / piece)))
	for i in count:
		var t := (i + 0.5) / count
		var p := a + seg * t
		var inst := spawn(parent, model, p, yaw, scale, collide, "metal")
		if inst:
			# centraliza a peça pelo AABB
			var off := Vector3(bb.get_center().x, 0, bb.get_center().z) * scale
			inst.position -= Basis(Vector3.UP, yaw) * off
