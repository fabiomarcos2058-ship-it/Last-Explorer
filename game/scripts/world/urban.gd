class_name Urban
extends RefCounted
## Peças urbanas reutilizáveis: postes de madeira com fiação em catenária, iluminação pública,
## vegetação espalhada (MultiMesh), árvores, entulho urbano.


## Prisma (octogonal aproximado) feito de caixas rotacionadas — postes, troncos, colunas.
static func prism(kit: BuildKit, base: Vector3, radius: float, height: float, mat: String, sides: int = 4, collide: bool = true) -> void:
	# malha de cilindro de verdade (o prisma de caixas sobrepostas criava listras no z-buffer)
	kit.cylinder(base, radius, height, mat, maxi(sides, 16) if radius >= 0.4 else sides, true)
	if collide:
		kit.add_collider(Transform3D(Basis(), base + Vector3.UP * height * 0.5), Vector3(radius * 1.8, height, radius * 1.8), "wood")


## Poste de madeira com cruzeta. Retorna as posições dos 3 pontos de fixação dos fios.
static func utility_pole(kit: BuildKit, base: Vector3, yaw: float) -> Array:
	var h := 10.5
	prism(kit, base, 0.15, h, "pole_wood", 4)
	var b := Basis(Vector3.UP, yaw)
	var arm_c := base + Vector3.UP * (h - 0.6)
	kit.box_xf(Transform3D(b, arm_c), Vector3(2.4, 0.12, 0.1), "wood_dark", "", false)
	var pts := []
	for x in [-1.05, 0.0, 1.05]:
		var p: Vector3 = arm_c + b * Vector3(x, 0.14, 0)
		kit.box(p - Vector3(0.04, 0.08, 0.04), p + Vector3(0.04, 0.12, 0.04), "glass_dirty", "", false)
		pts.append(p + Vector3.UP * 0.12)
	# transformador ocasional
	if kit.rng.randf() < 0.3:
		var tc := base + b * Vector3(0, h - 2.4, 0.38)
		Urban.prism(kit, tc, 0.28, 1.0, "metal_plate", 4, false)
	return pts


## Fio entre dois pontos com flecha (catenária aproximada por parábola).
static func wire(kit: BuildKit, a: Vector3, b: Vector3, sag: float = 0.7, segs: int = 12, thick: float = 0.025) -> void:
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(b, t) + Vector3.DOWN * (4.0 * sag * t * (1.0 - t))
		var seg := p - prev
		var L := seg.length()
		if L > 0.01:
			var z := seg.normalized()
			var x := Vector3.UP.cross(z).normalized()
			if x.length() < 0.1:
				x = Vector3.RIGHT
			var y := z.cross(x).normalized()
			kit.box_xf(Transform3D(Basis(x, y, z), (p + prev) * 0.5), Vector3(thick, thick, L + 0.01), "black", "", false)
		prev = p


## Poste de iluminação "cobra head" com luz. state: on | off | flicker
static func street_light(parent: Node3D, kit: BuildKit, base: Vector3, yaw: float, state: String, sodium: bool = true) -> void:
	var h := 8.0
	Urban.prism(kit, base, 0.11, h, "metal_plate", 4)
	var b := Basis(Vector3.UP, yaw)
	var arm_end := base + b * Vector3(0, h - 0.2, -2.2)
	var a0 := base + Vector3.UP * (h - 0.4)
	var seg := arm_end - a0
	var z := seg.normalized()
	var x := Vector3.UP.cross(z).normalized()
	kit.box_xf(Transform3D(Basis(x, z.cross(x), z), (a0 + arm_end) * 0.5), Vector3(0.08, 0.08, seg.length()), "metal_plate", "", false)
	kit.box_xf(Transform3D(b, arm_end + Vector3(0, -0.05, 0)), Vector3(0.38, 0.16, 0.7), "metal_plate", "", false)
	var lens_on := state != "off" and TimeOfDay.streetlights_on(GameState.time_index)
	kit.box_xf(Transform3D(b, arm_end + Vector3(0, -0.14, 0)), Vector3(0.3, 0.03, 0.55), "lamp_glow" if (lens_on and sodium) else ("lamp_glow_white" if lens_on else "lamp_off"), "", false)
	if not lens_on:
		return
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.64, 0.32) if sodium else Color(0.86, 0.92, 1.0)
	l.light_energy = 7.0 if sodium else 6.0
	l.spot_range = 22.0
	l.spot_angle = 62.0
	l.spot_attenuation = 1.6
	l.spot_angle_attenuation = 0.9
	l.shadow_enabled = bool(Settings.get_v("street_shadows", false))
	l.light_cull_mask = 1   # não atravessa para interiores (camada 2) quando não há sombras
	l.light_volumetric_fog_energy = 0.7
	l.distance_fade_enabled = true
	l.distance_fade_begin = clampf(float(Settings.get_v("view_distance", 240.0)) * 0.35, 45.0, 90.0)
	l.distance_fade_length = 30.0
	l.position = arm_end + Vector3(0, -0.25, 0)
	l.rotation = Vector3(-PI / 2, 0, 0)
	parent.add_child(l)
	if state == "flicker":
		var f := FlickerLight.new()
		f.light = l
		parent.add_child(f)


## Espalha um modelo (grama, ervas) com MultiMesh. area: Rect2 no plano xz. avoid: Array[Rect2].
static func scatter(parent: Node3D, model: String, area: Rect2, count: int, y: float, scale_min: float, scale_max: float, avoid: Array = [], vis_range: float = 70.0, shadows: bool = false, rng: RandomNumberGenerator = null, height_fn: Callable = Callable()) -> void:
	var parts := Props.mesh_of(model)
	if parts.is_empty() or count <= 0:
		return
	if rng == null:
		rng = RandomNumberGenerator.new()
	var xfs := []
	var tries := 0
	while xfs.size() < count and tries < count * 3:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var bad := false
		for r in avoid:
			if (r as Rect2).has_point(p):
				bad = true
				break
		if bad:
			continue
		var s := rng.randf_range(scale_min, scale_max)
		var py: float = y if not height_fn.is_valid() else float(height_fn.call(p.x, p.y)) + y
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.15), s)), Vector3(p.x, py, p.y)))
	# Agrupa as instâncias em células de CELL m: cada célula é um MultiMesh com seu próprio
	# alcance de visibilidade (um MultiMesh único cobrindo a área inteira era desenhado por completo).
	const CELL := 14.0
	var dens: float = float(Settings.get_v("foliage_density", 1.0))
	var rng_end: float = vis_range * lerpf(0.45, 1.0, clampf(dens, 0.0, 1.0))
	var fade: bool = dens >= 0.8   # fade por transparência só nos presets altos (custa caro)
	var cells := {}
	for x in xfs:
		var key := Vector2i(floori(x.origin.x / CELL), floori(x.origin.z / CELL))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(x)
	for key in cells:
		var list: Array = cells[key]
		var center := Vector3((key.x + 0.5) * CELL, (list[0] as Transform3D).origin.y, (key.y + 0.5) * CELL)
		for part in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part.mesh
			mm.instance_count = list.size()
			for i in list.size():
				var xf: Transform3D = list[i]
				xf.origin -= center
				mm.set_instance_transform(i, xf * (part.xf as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = center
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = rng_end
			mmi.visibility_range_end_margin = 6.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if fade else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			parent.add_child(mmi)


## Árvore (modelo otimizado no Blender) com colisão só no tronco.
static func tree(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, scale_min: float = 0.8, scale_max: float = 1.3) -> void:
	var s := rng.randf_range(scale_min, scale_max)
	var t := Props.spawn(parent, "custom:tree_small_02_opt", pos, rng.randf() * TAU, s, false)
	if t == null:
		return
	var body := StaticBody3D.new()
	body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.22
	cap.height = 4.0
	cs.shape = cap
	cs.position.y = 2.0
	body.add_child(cs)
	t.add_child(body)


## Árvore procedural simples (fallback / variedade): tronco de prismas + nuvem de cartões de folhas.
static func proc_tree(parent: Node3D, kit: BuildKit, pos: Vector3, rng: RandomNumberGenerator, height: float = 7.0) -> void:
	prism(kit, pos, 0.18, height * 0.55, "bark", 3, true)
	var top := pos + Vector3.UP * height * 0.55
	for i in 5:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.0), rng.randf_range(-1, 1)).normalized()
		var L := rng.randf_range(1.2, 2.4)
		var z := dir
		var x := Vector3.UP.cross(z).normalized()
		if x.length() < 0.1:
			x = Vector3.RIGHT
		kit.box_xf(Transform3D(Basis(x, z.cross(x), z), top + dir * L * 0.5), Vector3(0.12, 0.12, L), "bark", "", false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	mm.mesh = q
	var n := 70
	mm.instance_count = n
	for i in n:
		var c := top + Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(0.2, height * 0.5), rng.randf_range(-2.2, 2.2))
		var b := Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)))
		mm.set_instance_transform(i, Transform3D(b, c))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Mats.get_mat("foliage")
	mmi.visibility_range_end = 160.0
	parent.add_child(mmi)
