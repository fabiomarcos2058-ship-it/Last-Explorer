extends Node3D
## Auditoria de modelos: carrega todos os setores e procura
##  - luminárias de teto flutuando (nada logo acima),
##  - objetos de chão flutuando (nada logo abaixo),
##  - objetos atravessando paredes/lajes (miolo do AABB dentro de colisão de construção).
## godot --headless --path game res://dev/props_audit.tscn

const CEILING := ["pull_chain_light_socket", "hanging_industrial_lamp", "Chandelier_01", "mounted_fluorescent_lights"]
const WALL := ["wall_clock", "fire_alarm", "power_box_01", "industrial_wall_sconce", "security_camera_01",
	"exterior_aircon_unit", "modular_electric_cables", "modular_pipes", "modular_industrial_pipes_01",
	"modular_airduct_rectangular_01", "modular_fire_escape", "modular_chainlink_fence", "modular_electricity_poles",
	"rollershutter_door"]
const IGNORE := ["grass_medium_01", "grass_medium_02", "fern_02", "nettle_plant", "dandelion_01", "moss_01",
	"weed_plant_02", "shrub_01", "shrub_02", "shrub_03", "shrub_04", "root_cluster_01", "rock_moss_set_01",
	"tree_small_02_opt", "dead_tree_trunk", "street_rat"]


func _ready() -> void:
	GameState.new_game(1, 0)
	var st := SectorStreamer.new()
	add_child(st)
	for e in WorldRegistry.SECTORS:
		await st._load_sector(e, 500)
	for i in 4:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var bad := 0
	var total := 0
	for n in find_children("*", "Node3D", true, false):
		var sp: String = (n as Node).scene_file_path
		if not sp.begins_with("res://assets/models"):
			continue
		var model := sp.get_file().get_basename().trim_suffix("_1k")
		if model in IGNORE:
			continue
		total += 1
		var inst := n as Node3D
		var own: Array[RID] = []
		for b in inst.find_children("*", "CollisionObject3D", true, false):
			own.append((b as CollisionObject3D).get_rid())
		var bb := _world_aabb(inst)
		if bb.size.length() < 0.01:
			continue
		var c := bb.get_center()
		var probs := []
		if model in CEILING:
			var hit := _ray(space, Vector3(c.x, bb.end.y - 0.02, c.z), Vector3.UP, 0.45, own)
			if hit < 0.0:
				probs.append("luminária de teto sem teto acima (topo y=%.2f)" % bb.end.y)
		elif not model in WALL:
			# apoio: ao menos um de 5 raios (centro + cantos recolhidos) acha chão em até 12 cm
			var supported := false
			var lowest := 99.0
			for off in [Vector2.ZERO, Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
				var o := Vector3(c.x + bb.size.x * off.x, bb.position.y + 0.06, c.z + bb.size.z * off.y)
				var d := _ray(space, o, Vector3.DOWN, 0.6, own)
				if d >= 0.0:
					lowest = minf(lowest, d - 0.06)
					if d - 0.06 < 0.12:
						supported = true
			if not supported:
				probs.append("flutuando (vão até o apoio: %s)" % ("nenhum em 54 cm" if lowest > 50.0 else "%.2f m" % lowest))
		# miolo do objeto dentro de parede/laje (só construção: corpos "Col_*")
		# miolo: 60% da largura, da altura "base + 12 cm (ou 30%)" até 85% (pés e apoio no piso não contam)
		var y_lo := bb.position.y + maxf(0.12, bb.size.y * 0.3)
		var y_hi := bb.position.y + bb.size.y * 0.85
		if y_hi - y_lo < 0.03:
			y_hi = y_lo + 0.03
		var core := BoxShape3D.new()
		core.size = Vector3(maxf(bb.size.x * 0.6, 0.04), y_hi - y_lo, maxf(bb.size.z * 0.6, 0.04))
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = core
		q.transform = Transform3D(Basis(), Vector3(c.x, (y_lo + y_hi) * 0.5, c.z))
		q.exclude = own
		for h in space.intersect_shape(q, 8):
			var col: Node = h.collider as Node
			if col and String(col.name).begins_with("Col_"):
				probs.append("atravessa %s" % col.name)
				break
		if not probs.is_empty():
			bad += 1
			var sec := _sector_of(inst)
			print("MODELO ", model, " em ", inst.global_position.snapped(Vector3.ONE * 0.01), " (", sec, ")")
			for p in probs:
				print("    ", p)
	print("AUDITORIA DE MODELOS: %d verificados, %d com problema" % [total, bad])
	get_tree().quit()


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, dist: float, excl: Array[RID]) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist)
	q.exclude = excl
	q.hit_back_faces = true
	q.hit_from_inside = true
	var r := space.intersect_ray(q)
	if r.is_empty():
		return -1.0
	return from.distance_to(r.position)


func _world_aabb(inst: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb: AABB = m.global_transform * m.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out


func _sector_of(n: Node) -> String:
	var cur := n
	while cur and cur.get_parent() != self and cur.get_parent() != null:
		if cur is Sector:
			return cur.name
		cur = cur.get_parent()
	return "?"
