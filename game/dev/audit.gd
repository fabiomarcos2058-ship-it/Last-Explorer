extends Node3D
## Auditoria automática de portas: carrega todos os setores e verifica se cada porta tem passagem
## livre dos dois lados (sem parede, móvel ou entulho com colisão bloqueando).
## godot --headless --path game res://dev/audit.tscn

func _ready() -> void:
	GameState.new_game(1, 0)
	var st := SectorStreamer.new()
	add_child(st)
	for e in WorldRegistry.SECTORS:
		await st._load_sector(e, 500)
	for i in 4:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var doors := find_children("*", "Door", true, false)
	var bad := 0
	for d0 in doors:
		var d := d0 as Door
		# a própria folha não conta
		var excl: Array[RID] = []
		for b in d.find_children("*", "CollisionObject3D", true, false):
			excl.append((b as CollisionObject3D).get_rid())
		if d.leaf:
			excl.append(d.leaf.get_rid())
		var xf := d.global_transform
		var n := xf.basis.z.normalized()
		var c := xf * Vector3(d.width * 0.5, 0.0, 0.0)
		var probs := []
		for side in [1.0, -1.0]:
			for dist in [0.45, 0.9]:
				for hgt in [0.45, 1.2]:
					var sph := SphereShape3D.new()
					sph.radius = 0.22
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = sph
					q.transform = Transform3D(Basis(), c + n * side * dist + Vector3(0, hgt, 0))
					q.collision_mask = 1
					q.exclude = excl
					var hits := space.intersect_shape(q, 4)
					for h in hits:
						var col: Object = h.collider
						var nm := str((col as Node).get_path()) if col is Node else str(col)
						var tag := "%s lado %+d %.2fm h%.2f -> %s" % ["", int(side), dist, hgt, nm.get_slice("/", nm.get_slice_count("/") - 2) + "/" + nm.get_file()]
						if not probs.has(tag):
							probs.append(tag)
		if not probs.is_empty():
			bad += 1
			print("PORTA ", d.door_id, " em ", c.snapped(Vector3.ONE * 0.1), " (", d.get_parent().name, ")")
			for p in probs:
				print("    ", p)
	print("AUDITORIA: %d portas, %d com obstrução" % [doors.size(), bad])
	get_tree().quit()