extends StreetSector
## Avenida Superior (leste): zona industrial no fim da avenida — galpão de tijolo e chapa
## (acessível por uma porta lateral arrombada), pátio cercado com contêineres e a rua sem saída
## onde começa a trilha para o bosque do antigo ramal ferroviário.

const WH := Rect2(104.0, 14.0, 34.0, 26.0)      # galpão
const YARD := Rect2(104.0, -38.0, 46.0, 26.0)   # pátio de contêineres
const TRAIL := Rect2(148.5, 10.0, 3.0, 35.0)


func _build() -> void:
	x0 = 100.0
	x1 = 170.0
	seed_value = 303
	await street_build()
	await _warehouse(kit)
	await _yard(kit)
	await _dead_end(kit)
	await street_dress([WH.grow(0.6), YARD.grow(0.4), TRAIL, Rect2(160, -10, 10, 20)])
	kit.finalize(80.0)


# ======================================================================= galpão

func _warehouse(k: BuildKit) -> void:
	var rng := k.rng
	var x0w := WH.position.x
	var z0w := WH.position.y
	var x1w := WH.end.x
	var z1w := WH.end.y
	var y := 0.15
	var hw := 7.5
	k.group = "int"
	k.grime = true
	k.floor_y = y
	k.slab(x0w, z0w, x1w, z1w, y, 0.25, "concrete_floor", "concrete_floor", [], "concrete")
	# paredes: base de tijolo + chapa ondulada em cima (duas camadas)
	k.group = "ext"
	var lower := 3.0
	var front_ops := [{a = 6.0, w = 5.0, b = 0.0, h = 4.5, kind = "hole"}, {a = 20.0, w = 5.0, b = 0.0, h = 4.5, kind = "hole"}]
	k.wall(Vector2(x0w, z0w), Vector2(x1w, z0w), y, lower, 0.3, "brick_red", front_ops)
	k.wall(Vector2(x0w, z1w), Vector2(x1w, z1w), y, lower, 0.3, "brick_red")
	k.wall(Vector2(x0w, z0w), Vector2(x0w, z1w), y, lower, 0.3, "brick_red", [{a = 10.5, w = 1.1, b = 0.0, h = 2.2, kind = "door", trim = "metal_grey_door"}])
	k.wall(Vector2(x1w, z0w), Vector2(x1w, z1w), y, lower, 0.3, "brick_red")
	await step()
	var up_ops_f := [{a = 6.0, w = 5.0, b = 0.0, h = 1.5, kind = "hole"}, {a = 20.0, w = 5.0, b = 0.0, h = 1.5, kind = "hole"}]
	var hi_win := []
	var a := 2.0
	while a < WH.size.x - 2.0:
		hi_win.append({a = a, w = 2.2, b = 2.2, h = 1.4, kind = "window", style = "broken" if rng.randf() < 0.5 else "dirty", out_sign = -1.0})
		a += 4.0
	k.wall(Vector2(x0w, z0w), Vector2(x1w, z0w), y + lower, hw - lower, 0.12, "siding", up_ops_f)
	var hi_win_b := []
	for o in hi_win:
		var c: Dictionary = o.duplicate()
		c.out_sign = 1.0
		hi_win_b.append(c)
	k.wall(Vector2(x0w, z1w), Vector2(x1w, z1w), y + lower, hw - lower, 0.12, "siding", hi_win_b)
	k.wall(Vector2(x0w, z0w), Vector2(x0w, z1w), y + lower, hw - lower, 0.12, "siding")
	k.wall(Vector2(x1w, z0w), Vector2(x1w, z1w), y + lower, hw - lower, 0.12, "siding")
	k.gable_roof(x0w - 0.05, z0w - 0.05, x1w + 0.05, z1w + 0.05, y + hw, 3.2, false, 0.5, "metal_painted_rust", "siding")
	await step()
	# portas de enrolar (uma fechada, outra meio aberta — dá para passar agachado)
	for i in 2:
		var dx := x0w + (6.0 if i == 0 else 20.0)
		var open_h := 0.0 if i == 0 else 0.75
		k.box(Vector3(dx, y + open_h, z0w - 0.05), Vector3(dx + 5.0, y + 4.5, z0w + 0.05), "shutter", "metal")
		k.box(Vector3(dx - 0.1, y + 4.5, z0w - 0.45), Vector3(dx + 5.1, y + 5.0, z0w + 0.05), "metal_painted_rust", "none", false)
	label("CUYAHOGA  STEEL  SUPPLY  CO.", Vector3((x0w + x1w) * 0.5, y + 5.6, z0w - 0.08), PI, 110, Color(0.82, 0.8, 0.72), 0.012)
	var side := Door.new().setup("galpao_lateral", 1.1, 2.18, {style = "metal", leaf_mat = "metal_grey_door", swing = 1.0, start_open = 0.6})
	side.position = Vector3(x0w, y, z0w + 10.5)
	side.rotation.y = -PI * 0.5
	add_child(side)
	await step()
	# estrutura interna: pilares de aço e treliças
	k.group = "int"
	for px in [x0w + 8.5, x0w + 17.0, x0w + 25.5]:
		for pz in [z0w + 8.7, z0w + 17.3]:
			if px > x1w - 10.4 and pz > z1w - 9.4:
				continue   # dentro do escritório suspenso (a coluna atravessava a porta)
			k.box(Vector3(px - 0.15, y, pz - 0.15), Vector3(px + 0.15, y + hw, pz + 0.15), "rust", "metal")
		k.box(Vector3(px - 0.1, y + hw - 0.4, z0w + 0.3), Vector3(px + 0.1, y + hw, z1w - 0.3), "rust", "none", false)
	k.box(Vector3(x0w + 0.3, y + hw - 1.0, z0w + 12.9), Vector3(x1w - 0.3, y + hw - 0.7, z0w + 13.1), "rust", "none", false)   # trilho da ponte rolante
	# mezanino do escritório (canto nordeste)
	var mx0 := x1w - 10.0
	var mz0 := z1w - 9.0
	var my := y + 3.4
	k.box(Vector3(mx0, my - 0.25, mz0), Vector3(x1w - 0.3, my, z1w - 0.3), "concrete_wall", "concrete")
	for px2 in [mx0 + 0.15, mx0 + 5.0]:
		k.box(Vector3(px2 - 0.12, y, mz0 + 0.03), Vector3(px2 + 0.12, my - 0.25, mz0 + 0.27), "rust", "metal")
	k.floor_y = my
	k.wall(Vector2(mx0 + 0.1, mz0 + 0.1), Vector2(x1w - 0.3, mz0 + 0.1), my, 2.8, 0.14, "wood_painted", [
		{a = 1.0, w = 0.9, b = 0.0, h = 2.05, kind = "door"},
		{a = 3.0, w = 4.5, b = 1.0, h = 1.2, kind = "window", style = "dirty", out_sign = -1.0}])
	k.wall(Vector2(mx0 + 0.1, mz0 + 0.1), Vector2(mx0 + 0.1, z1w - 0.3), my, 2.8, 0.14, "wood_painted", [
		{a = 2.0, w = 3.0, b = 1.0, h = 1.2, kind = "window", style = "broken", out_sign = 1.0}])
	k.box(Vector3(mx0, my + 2.8, mz0), Vector3(x1w - 0.3, my + 2.95, z1w - 0.3), "metal_plate", "metal")
	k.stairs(Vector3(mx0 - 0.7, y, mz0 - 4.6), Vector3.BACK, 1.1, my - y, 4.4, "metal_plate", "rust", "rust")
	k.railing(Vector3(mx0 - 0.15, y, mz0 - 4.6), Vector3(mx0 - 0.15, my, mz0 - 0.2), 0.95, "rust", "rust", 0.3, 0.03)
	var od := Door.new().setup("galpao_escritorio", 0.9, 2.02, {swing = 1.0, start_open = 0.0, style = "glass"})
	od.position = Vector3(mx0 + 1.1, my, mz0 + 0.1)
	add_child(od)
	Props.spawn(self, "metal_office_desk", Vector3(mx0 + 5.5, my, z1w - 2.0), PI, 1.0, true, "metal")
	Props.spawn(self, "SchoolChair_01", Vector3(mx0 + 5.4, my, z1w - 2.9), 0.2, 1.0, true)
	_batteries("pilhas_galpao", Vector3(mx0 + 3.5, my + 0.01, z1w - 1.2))
	Props.spawn(self, "drawer_cabinet", Vector3(x1w - 0.8, my, mz0 + 1.2), -PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "vintage_radio_transceiver", Vector3(mx0 + 5.0, my + 0.76, z1w - 1.8), 0.4, 1.0, false)
	var ledger := Pickup.new().setup("galpao_livro_ponto", "Livro de ponto", "", "",
		"CUYAHOGA STEEL SUPPLY — TURNO DA NOITE\nÚltima página, sem data:\n'Os trilhos do ramal foram arrancados em 87, mas tem trem passando no bosque. Ouvi de novo à 1h. Ninguém mais escuta.'")
	ledger.position = Vector3(mx0 + 4.8, my + 0.77, z1w - 2.2)
	add_child(ledger)
	add_zone("Galpão — escritório", Vector3(mx0 + 0.2, my, mz0 + 0.2), Vector3(x1w - 0.35, my + 2.8, z1w - 0.35), "room", 0.4)
	await step()
	# conteúdo: paletes, barris, rolos de chapa, entulho
	k.floor_y = y
	for i in 14:
		var p := Vector3(rng.randf_range(x0w + 1.5, mx0 - 1.0), y, rng.randf_range(z0w + 1.5, z1w - 1.5))
		match i % 4:
			0: Props.spawn(self, "wooden_crate_01", p, rng.randf() * TAU, 1.0, true)
			1: Props.spawn(self, "Barrel_01", p, rng.randf() * TAU, 1.0, true, "metal")
			2:
				k.box_xf(Transform3D(Basis(Vector3.UP, rng.randf() * PI), p + Vector3(0, 0.07, 0)), Vector3(1.2, 0.14, 1.0), "wood_floor_worn", "wood", true, 0.7)
			_:
				Urban.prism(k, p, 0.55, 1.3, "metal_painted_rust", 10)
	k.debris(Vector3(x0w + 12.0, y, z0w + 6.0), 3.0, 120, "rust", 0.25)
	k.debris(Vector3(x0w + 22.0, y, z0w + 20.0), 2.5, 80, "concrete_damaged", 0.25)
	for i in 8:
		k.decal(Vector3(rng.randf_range(x0w + 2, x1w - 2), y + 0.02, rng.randf_range(z0w + 2, z1w - 2)), Vector3.UP, Vector2(rng.randf_range(3, 6), rng.randf_range(3, 6)), "decal_water_stain" if i % 2 == 0 else "decal_floor_dirt", 0.4, Color(0.4, 0.38, 0.36))
	k.decal(Vector3(x0w + 0.2, y + 1.6, z0w + 18.0), Vector3(1, 0, 0), Vector2(4.0, 2.6), "decal_graffiti_0", 0.4)
	Urban.scatter(self, "weed_plant_02", Rect2(x0w + 10.0, z0w + 2.0, 8.0, 5.0), 8, y, 0.5, 1.0, [], 40.0, false, rng)
	var chair := Props.spawn(self, "plastic_monobloc_chair_01", Vector3(x0w + 17.0, y, z0w + 13.0), PI, 1.0, true)
	if chair:
		chair.add_to_group("movable_anomaly")
	add_zone("Galpão Cuyahoga Steel", Vector3(x0w + 0.3, y - 0.1, z0w + 0.3), Vector3(x1w - 0.3, y + hw, z1w - 0.3), "room", 0.55,
		"loc_galpao", "Um galpão de distribuição de aço, fechado nos anos 90. A ponte rolante ainda está no lugar.")
	add_anomaly("figure", Vector3(x0w + 3.0, y, z1w - 2.0))
	add_anomaly("figure", Vector3(mx0 + 2.0, my, z1w - 1.5))
	add_photo_target("galpao", "Galpão Cuyahoga Steel", "Pilares de aço, luz entrando pelas janelas altas quebradas e um escritório suspenso no fundo.", Vector3(x0w + 17.0, 3.0, z0w + 13.0), 6.0)
	await step()


# ======================================================================= pátio

func _yard(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.1
	k.slab(YARD.position.x, YARD.position.y, YARD.end.x, YARD.end.y, 0.14, 0.2, "gravel", "gravel", [], "gravel")
	# cerca com portão aberto
	fence(Vector3(YARD.position.x, 0.14, YARD.end.y), Vector3(YARD.position.x + 18.0, 0.14, YARD.end.y))
	fence(Vector3(YARD.position.x + 24.0, 0.14, YARD.end.y), Vector3(YARD.end.x, 0.14, YARD.end.y))
	fence(Vector3(YARD.position.x, 0.14, YARD.position.y), Vector3(YARD.end.x, 0.14, YARD.position.y))
	fence(Vector3(YARD.position.x, 0.14, YARD.position.y), Vector3(YARD.position.x, 0.14, YARD.end.y))
	fence(Vector3(YARD.end.x, 0.14, YARD.position.y), Vector3(YARD.end.x, 0.14, YARD.end.y))
	k.box_xf(Transform3D(Basis(Vector3.UP, 0.9), Vector3(YARD.position.x + 19.5, 1.0, YARD.end.y + 1.5)), Vector3(3.6, 1.8, 0.06), "rust", "metal")
	await step()
	# contêineres (alguns empilhados, um aberto)
	var cmats := ["metal_red", "metal_painted_rust", "rust", "metal_grey_door"]
	var cpos := [[112.0, -30.0, 0.0, 0], [112.0, -30.0, 0.0, 1], [112.0, -22.0, 0.05, 0], [126.0, -33.0, PI * 0.5, 0], [140.0, -20.0, 0.1, 0], [140.0, -20.0, 0.12, 1]]
	for cp in cpos:
		var level: int = cp[3]
		var ctr := Vector3(cp[0], 0.14 + 1.3 + level * 2.6, cp[1])
		var b := Basis(Vector3.UP, cp[2])
		var mat: String = cmats[rng.randi() % cmats.size()]
		if cp[0] == 112.0 and cp[1] == -22.0:
			# contêiner aberto (dá para entrar)
			k.box_xf(Transform3D(b, ctr + b * Vector3(0, 1.27, 0)), Vector3(12.0, 0.06, 2.4), mat, "metal")
			k.box_xf(Transform3D(b, ctr + b * Vector3(0, -1.27, 0)), Vector3(12.0, 0.06, 2.4), mat, "metal")
			k.box_xf(Transform3D(b, ctr + b * Vector3(0, 0, 1.17)), Vector3(12.0, 2.6, 0.06), mat, "metal")
			k.box_xf(Transform3D(b, ctr + b * Vector3(0, 0, -1.17)), Vector3(12.0, 2.6, 0.06), mat, "metal")
			k.box_xf(Transform3D(b, ctr + b * Vector3(-5.97, 0, 0)), Vector3(0.06, 2.6, 2.4), mat, "metal")
			k.box_xf(Transform3D(b * Basis(Vector3.UP, 1.9), ctr + b * Vector3(6.6, 0, 1.6)), Vector3(2.3, 2.5, 0.05), mat, "metal")
			Props.spawn(self, "old_bed_frame", ctr + Vector3(-4.0, -1.24, 0.3), 0.0, 1.0, true)
			Props.spawn(self, "wooden_bucket_01", ctr + Vector3(-1.5, -1.24, -0.6), 0.0, 1.0, false)
			k.box(ctr + Vector3(-5.4, -1.24, -0.9), ctr + Vector3(-3.0, -1.0, 0.9), "cloth", "none", false)
			var note := Pickup.new().setup("conteiner_nota", "Papelão escrito", "", "",
				"Escrito com carvão num pedaço de papelão:\n'NÃO DURMA NO BOSQUE. DURMA AQUI. O VAGÃO DE PASSAGEIROS NÃO É DE VERDADE.'")
			note.position = ctr + Vector3(-2.5, -1.23, 0.4)
			add_child(note)
			add_zone("Contêiner aberto", ctr + Vector3(-5.9, -1.25, -1.1), ctr + Vector3(5.9, 1.25, 1.1), "room", 0.5)
		else:
			k.box_xf(Transform3D(b, ctr), Vector3(12.0, 2.6, 2.4), mat, "metal")
			for rib in 11:
				k.box_xf(Transform3D(b, ctr + b * Vector3(-5.5 + rib * 1.1, 0, 1.21)), Vector3(0.08, 2.5, 0.04), mat, "none", false, 0.85)
				k.box_xf(Transform3D(b, ctr + b * Vector3(-5.5 + rib * 1.1, 0, -1.21)), Vector3(0.08, 2.5, 0.04), mat, "none", false, 0.85)
	await step()
	# objetos do pátio
	for i in 10:
		var p := Vector3(rng.randf_range(YARD.position.x + 2, YARD.end.x - 2), 0.14, rng.randf_range(YARD.position.y + 2, YARD.end.y - 2))
		Props.spawn(self, ["old_tyre", "Barrel_01", "wooden_crate_01", "rusted_wheel_rim_01", "plastic_crate_01"][i % 5], p, rng.randf() * TAU, 1.0, true, "metal")
	Urban.prism(k, Vector3(132.0, 0.14, -14.5), 0.12, 9.0, "metal_painted_rust", 6)
	k.box(Vector3(131.2, 8.7, -14.9), Vector3(132.8, 9.3, -14.1), "metal_plate", "none", false)
	Urban.scatter(self, "grass_medium_02", YARD.grow(-1.0), int(220 * float(Settings.get_v("foliage_density", 0.6))), 0.14, 0.5, 1.0, [], 40.0, false, rng)
	label("PRIVATE PROPERTY\nNO DUMPING", Vector3(YARD.position.x + 12.0, 1.4, YARD.end.y + 0.07), PI, 44, Color(0.8, 0.1, 0.08), 0.007)
	add_anomaly("figure", Vector3(146.0, 0.14, -35.0))
	add_photo_target("patio_conteineres", "Pátio de contêineres", "Contêineres enferrujados empilhados atrás de um alambrado. Um deles está aberto e alguém morou ali.", Vector3(118.0, 2.0, -25.0), 5.0)
	await step()


# ======================================================================= fim da avenida e trilha

func _dead_end(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "ext"
	k.grime = false
	for z in [-4.5, -1.5, 1.5, 4.5]:
		Props.spawn(self, "concrete_road_barrier", Vector3(167.0, 0.0, z), PI * 0.5 + rng.randf_range(-0.1, 0.1), 1.0, true, "concrete")
	Urban.prism(k, Vector3(165.5, 0.15, 7.5), 0.04, 2.6, "rail_steel", 4)
	k.box(Vector3(165.0, 2.0, 7.47), Vector3(166.0, 2.6, 7.49), "paint_yellow", "none", false)
	label("DEAD END", Vector3(165.5, 2.3, 7.46), 0.0, 52, Color(0.05, 0.05, 0.05), 0.006)
	# asfalto quebrado com mato depois das barreiras
	k.debris(Vector3(168.5, 0.0, 0.0), 3.0, 90, "asphalt", 0.4)
	# trilha de cascalho rumo ao bosque (sul)
	k.grime = false
	var z := TRAIL.position.y + 0.4
	while z < TRAIL.end.y:
		var w := rng.randf_range(1.6, 2.4)
		var xo := sin(z * 0.15) * 0.6
		k.box_xf(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(150.0 + xo, 0.115, z + 1.0)), Vector3(w, 0.04, 2.1), "gravel", "none", false, rng.randf_range(0.75, 1.0))
		z += 2.0
	# placa velha da trilha
	Urban.prism(k, Vector3(152.4, 0.1, 12.0), 0.07, 1.8, "pole_wood", 4)
	k.box(Vector3(151.8, 1.4, 11.94), Vector3(153.0, 1.85, 11.97), "wood_painted", "none", false)
	label("OLD NICKEL PLATE\nRAIL TRAIL", Vector3(152.4, 1.62, 11.93), PI, 30, Color(0.9, 0.88, 0.8), 0.005)
	label("trilha fechada", Vector3(152.4, 1.3, 11.93), PI, 22, Color(0.75, 0.15, 0.1), 0.005)
	add_photo_target("inicio_trilha", "Início da trilha", "Uma trilha de cascalho entra no bosque onde passava o antigo ramal ferroviário.", Vector3(150.0, 1.5, 30.0), 4.0)
	await step()
