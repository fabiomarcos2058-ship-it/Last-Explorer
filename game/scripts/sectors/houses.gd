extends Sector
## CASAS DA RUA 79 — duas casas de madeira típicas de Cleveland (balloon frame, oitão para a rua,
## varanda frontal, porão de fundação). Complementam a vizinhança vista no vídeo de Cleveland
## (casas fechadas com tábuas ao redor das ruas comerciais).
##  - Casa 1 (bege): porta da frente entreaberta, janelas quebradas, cozinha saqueada,
##    porão com lâmpada de corrente que ainda funciona (gerador improvisado).
##  - Casa 2 (verde): fechada com tábuas; a chave está na casa 1. No porão, uma porta que
##    nem sempre está lá.

const EXTRA_MODELS := [
	"WoodenTable_01", "WoodenChair_01", "Sofa_01", "ArmChair_01", "Television_01", "old_bed_frame",
	"ClassicNightstand_01", "painted_wooden_cabinet", "vintage_cabinet_01", "wooden_bookshelf_worn",
	"cardboard_box_01", "trashbag", "Barrel_01", "wooden_crate_01", "steel_frame_shelves_01", "plastic_broom",
	"wall_clock", "vintage_radio_transceiver", "vintage_suitcase", "wheelchair_01", "medical_box",
	"plastic_bottle_gallon", "can_rusted", "pull_chain_light_socket", "wooden_bucket_01", "exterior_aircon_unit",
	"shrub_01", "shrub_03", "custom:tree_small_02_opt", "modular_chainlink_fence", "old_tyre", "vintage_video_camera",
]

const HZ := -32.0      # fundo das casas (z mundial); frente em HZ + D (voltada para a avenida)
const W := 9.0
const D := 12.0
const BS := -2.35
const F0 := 0.7
const F1 := 3.55
const EAVE := 6.2

var hx: float = 5.0


func P(x: float, y: float, z: float) -> Vector3:
	return Vector3(hx + x, y, HZ + z)


func V(x: float, z: float) -> Vector2:
	return Vector2(hx + x, HZ + z)


func R(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	return Rect2(hx + x0, HZ + z0, x1 - x0, z1 - z0)


func _build() -> void:
	var k := new_kit(7979)
	hx = 5.0
	await _house(k, 1, "siding", "wallpaper", "broken")
	hx = 26.0
	await _house(k, 2, "siding_green", "plaster_green", "boarded")
	await _yards(k)
	k.finalize(70.0)


# ======================================================================= casa

func _ext_wall(k: BuildKit, a: Vector2, b: Vector2, y0: float, h: float, outer: String, inner: String, ops: Array, out_sign: float) -> void:
	var along_x: bool = absf(b.x - a.x) > absf(b.y - a.y)
	var dir_in: Vector2
	if along_x:
		dir_in = Vector2(0, -1) if out_sign > 0 else Vector2(0, 1)
	else:
		dir_in = Vector2(-1, 0) if out_sign < 0 else Vector2(1, 0)
	var ops_in := []
	for o in ops:
		var c: Dictionary = o.duplicate()
		c.kind = "hole"
		ops_in.append(c)
	k.group = "ext"
	k.grime = false
	k.wall(a + dir_in * 0.06, b + dir_in * 0.06, y0, h, 0.1, outer, ops, {occlude = ops.is_empty()})
	k.group = "int"
	k.grime = true
	k.floor_y = y0
	k.wall(a + dir_in * 0.19, b + dir_in * 0.19, y0, h, 0.14, inner, ops_in)


func _house(k: BuildKit, n: int, siding: String, inner: String, win_style: String) -> void:
	var id := "casa%d" % n
	var rng := k.rng
	var gh := F1 - F0
	var uh := EAVE - F1
	# ---------------- fundação e lajes
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.1
	for seg in [[V(-0.12, -0.12), V(W + 0.12, 0.13)], [V(-0.12, D - 0.13), V(W + 0.12, D + 0.12)], [V(-0.12, -0.12), V(0.13, D + 0.12)], [V(W - 0.13, -0.12), V(W + 0.12, D + 0.12)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		k.box(Vector3(a.x, -0.4, a.y), Vector3(b.x, F0, b.y), "concrete_wall", "concrete")
	k.group = "int_base"
	k.floor_y = BS
	k.slab(hx + 0.15, HZ + 0.15, hx + W - 0.15, HZ + D - 0.15, BS, 0.3, "concrete_damaged", "concrete_damaged", [], "concrete")
	var bwalls := [[V(0.25, 0.25), V(W - 0.25, 0.25)], [V(0.25, D - 0.25), V(W - 0.25, D - 0.25)], [V(0.25, 0.25), V(0.25, D - 0.25)]]
	if n == 2:
		bwalls.append([V(W - 0.25, 0.25), V(W - 0.25, 4.8)])   # vão para a porta-anomalia (z 4.8..7.2)
		bwalls.append([V(W - 0.25, 7.2), V(W - 0.25, D - 0.25)])
	else:
		bwalls.append([V(W - 0.25, 0.25), V(W - 0.25, D - 0.25)])
	for seg2 in bwalls:
		k.wall(seg2[0], seg2[1], BS, F0 - 0.25 - BS, 0.3, "cinderblock" if n == 1 else "brick_old", [], {occlude = true})
	k.group = "int"
	k.slab(hx, HZ, hx + W, HZ + D, F0, 0.25, "wood_floor_worn", "wood_dark", [R(7.45, 1.0, 8.75, 5.0)], "wood")
	k.slab(hx, HZ, hx + W, HZ + D, F1, 0.25, "carpet" if n == 1 else "wood_floor", "ceiling", [R(0.25, 5.2, 1.6, 9.9)], "wood")
	k.slab(hx, HZ, hx + W, HZ + D, EAVE + 0.2, 0.2, "wood_dark", "ceiling", [], "wood")
	await step()

	# ---------------- paredes externas
	var front_ops0 := [
		{a = 0.9, w = 1.3, b = 0.8, h = 1.6, kind = "window", style = win_style, out_sign = 1.0},
		{a = 3.9, w = 0.95, b = 0.0, h = 2.1, kind = "door", trim = "wood_white"},
		{a = 6.5, w = 1.3, b = 0.8, h = 1.6, kind = "window", style = win_style, out_sign = 1.0}]
	_ext_wall(k, V(0, D), V(W, D), F0, gh, siding, inner, front_ops0, 1.0)
	_ext_wall(k, V(0, D), V(W, D), F1, uh, siding, inner, [
		{a = 3.4, w = 1.0, b = 0.75, h = 1.5, kind = "window", style = "broken" if n == 1 else "dirty", out_sign = 1.0},
		{a = 5.6, w = 1.0, b = 0.75, h = 1.5, kind = "window", style = "glass", out_sign = 1.0}], 1.0)
	_ext_wall(k, V(0, 0), V(W, 0), F0, gh, siding, "plaster_worn", [
		{a = 2.4, w = 1.1, b = 1.1, h = 1.2, kind = "window", style = win_style, out_sign = -1.0},
		{a = 6.4, w = 0.9, b = 0.0, h = 2.05, kind = "door", trim = "wood_white"}], -1.0)
	_ext_wall(k, V(0, 0), V(W, 0), F1, uh, siding, inner, [
		{a = 4.0, w = 1.0, b = 0.75, h = 1.4, kind = "window", style = "dirty", out_sign = -1.0}], -1.0)
	_ext_wall(k, V(0, 0), V(0, D), F0, gh, siding, inner, [
		{a = 7.6, w = 1.0, b = 0.9, h = 1.4, kind = "window", style = win_style, out_sign = 1.0}], 1.0)
	_ext_wall(k, V(0, 0), V(0, D), F1, uh, siding, inner, [
		{a = 2.0, w = 0.8, b = 1.0, h = 1.2, kind = "window", style = "dirty", out_sign = 1.0}], 1.0)
	_ext_wall(k, V(W, 0), V(W, D), F0, gh, siding, inner, [
		{a = 3.0, w = 1.0, b = 1.0, h = 1.3, kind = "window", style = win_style, out_sign = -1.0},
		{a = 8.6, w = 1.0, b = 0.9, h = 1.4, kind = "window", style = win_style, out_sign = -1.0}], -1.0)
	_ext_wall(k, V(W, 0), V(W, D), F1, uh, siding, inner, [
		{a = 2.0, w = 1.0, b = 0.75, h = 1.4, kind = "window", style = "broken", out_sign = -1.0},
		{a = 8.4, w = 1.0, b = 0.75, h = 1.4, kind = "window", style = "glass", out_sign = -1.0}], -1.0)
	# telhado de duas águas (oitão para a rua) + testeiras
	k.group = "ext"
	k.gable_roof(hx, HZ, hx + W, HZ + D, EAVE + 0.4, 3.0, true, 0.45, "roof_shingle", siding)
	k.box(P(-0.1, EAVE + 0.2, -0.1), P(W + 0.1, EAVE + 0.45, D + 0.1), "wood_white", "none", false)
	# janela do sótão (oitão frontal)
	k.box(P(W * 0.5 - 0.45, EAVE + 1.0, D + 0.01), P(W * 0.5 + 0.45, EAVE + 1.9, D + 0.05), "glass_dirty", "none", false)
	k.box(P(W * 0.5 - 0.55, EAVE + 0.9, D + 0.0), P(W * 0.5 + 0.55, EAVE + 1.0, D + 0.08), "wood_white", "none", false)
	await step()

	# ---------------- varanda frontal
	k.grime = true
	k.floor_y = 0.1
	k.box(P(0.4, 0.1, D), P(W - 0.4, F0 - 0.1, D + 2.4), "concrete_wall", "concrete")
	k.box(P(0.35, F0 - 0.1, D), P(W - 0.35, F0 - 0.04, D + 2.45), "wood_painted", "wood")
	for i in 14:
		var bx := 0.45 + i * 0.6
		k.box(P(bx, F0 - 0.04, D), P(bx + 0.56, F0 - 0.01, D + 2.45), "wood_floor_worn", "none", false, rng.randf_range(0.7, 1.0))
	k.stairs(P(W * 0.5, 0.1, D + 3.35), Vector3.FORWARD, 1.5, F0 - 0.1 - 0.1, 0.9, "wood_painted", "wood_dark", "wood_white")
	for px in [0.5, W - 0.5]:
		k.box(P(px - 0.09, F0 - 0.04, D + 2.2), P(px + 0.09, F1 - 0.1, D + 2.38), "wood_white", "wood")
	k.box(P(0.3, F1 - 0.1, D), P(W - 0.3, F1 + 0.02, D + 2.6), "wood_white", "none", false)
	k.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.2), P(W * 0.5, F1 + 0.25, D + 1.35)), Vector3(W - 0.4, 0.08, 2.9), "roof_shingle", "concrete")
	k.railing(P(0.5, F0 - 0.04, D + 2.3), P(W * 0.5 - 0.9, F0 - 0.04, D + 2.3), 0.85, "wood_white", "wood_white", 0.14, 0.035)
	k.railing(P(W * 0.5 + 0.9, F0 - 0.04, D + 2.3), P(W - 0.5, F0 - 0.04, D + 2.3), 0.85, "wood_white", "wood_white", 0.14, 0.035)
	label("%d" % (1407 + n * 4), P(W * 0.5 + 0.85, F0 + 2.4, D + 0.02), 0.0, 48, Color(0.1, 0.1, 0.1), 0.006)
	# caminho de concreto até a calçada
	k.box(P(W * 0.5 - 0.6, 0.0, D + 3.35), Vector3(hx + W * 0.5 + 0.6, 0.12, -10.2), "sidewalk", "concrete", true, 0.85)
	await step()

	# ---------------- portas
	var front := Door.new().setup(id + "_frente", 0.95, 2.08, {swing = -1.0, leaf_mat = "wood_painted",
		start_open = 0.15 if n == 1 else 0.0, locked_key = "" if n == 1 else "chave_casa2"})
	front.position = P(3.9, F0, D - 0.18)
	add_child(front)
	var back := Door.new().setup(id + "_fundos", 0.9, 2.03, {swing = 1.0, style = "plain", leaf_mat = "wood_white",
		start_open = 0.0, locked_key = "nunca" if n == 2 else ""})
	back.position = P(6.4, F0, 0.18)
	add_child(back)
	if n == 2:
		# tábuas pregadas na porta da frente (por fora) só na metade de baixo: dá para ver por cima
		k.group = "ext"
		for i in 3:
			k.box_xf(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), P(4.37, F0 + 0.35 + i * 0.3, D + 0.04)), Vector3(1.3, 0.18, 0.025), "plywood", "", false)

	# ---------------- térreo: sala (frente) e cozinha (fundos)
	k.group = "int"
	k.grime = true
	k.floor_y = F0
	k.wall(V(1.6, 6.0), V(W - 0.25, 6.0), F0, gh - 0.25, 0.12, inner, [{a = 1.0, w = 1.0, b = 0.0, h = 2.08, kind = "door"}])
	# escada principal (encostada na parede oeste, sobe em direção aos fundos)
	k.stairs(P(0.95, F0, 9.7), Vector3.FORWARD, 1.2, F1 - F0, 4.3, "wood_floor_worn", "wood_dark", "wood_dark")
	k.railing(P(1.58, F0, 9.7), P(1.58, F1, 5.4), 0.9, "wood_dark", "wood_white", 0.16, 0.03)
	# escada do porão (cozinha, desce rumo aos fundos)
	k.group = "int_base"
	k.floor_y = BS
	k.stairs(P(8.1, BS, 1.25), Vector3.BACK, 1.2, F0 - BS, 3.6, "wood_floor_worn", "wood_dark", "wood_dark")
	k.group = "int"
	k.floor_y = F0
	k.railing(P(7.43, F0, 1.0), P(7.43, F0, 4.5), 0.9, "wood_dark", "wood_dark", 0.18, 0.03)
	k.railing(P(7.43, F0, 1.0), P(8.72, F0, 1.0), 0.9, "wood_dark", "wood_dark", 0.18, 0.03)
	k.baseboard(P(1.65, F0, 6.08), P(W - 0.3, F0, 6.08), Vector3(0, 0, 1), "wood_white")
	await step()
	# sala de estar
	# sofá à direita da porta da frente (a porta fica em x 3.9..4.85): não pode bloquear a entrada
	Props.spawn(self, "Sofa_01", P(6.9, F0, 10.9), PI, 1.0, true)
	Props.spawn(self, "ArmChair_01", P(3.2, F0, 8.6), PI * 0.6, 1.0, true)
	Props.spawn(self, "Television_01", P(6.9, F0, 6.6), 0.0, 1.0, true)
	if n == 1:
		Props.spawn(self, "wall_clock", P(W - 0.33, F0 + 1.9, 9.0), -PI * 0.5, 1.0, false)
		var ch := Props.spawn(self, "WoodenChair_01", P(3.0, F0, 8.0), 0.6, 1.0, true)
		if ch:
			ch.add_to_group("movable_anomaly")
	else:
		Props.spawn(self, "wheelchair_01", P(2.6, F0, 7.0), 0.4, 1.0, true, "metal")
		Props.spawn(self, "vintage_radio_transceiver", P(7.8, F0 + 0.75, 10.8), PI, 1.0, false)
		Props.spawn(self, "wooden_bookshelf_worn", P(W - 0.45, F0, 9.5), -PI * 0.5, 1.0, true)
	k.box(P(5.2, F0 + 0.005, 7.4), P(8.6, F0 + 0.015, 10.4), "carpet", "none", false, 0.7)
	_dress(k, 1.7, 6.2, W - 0.3, D - 0.3, F0, 1.2 if n == 1 else 0.6)
	# cozinha
	# bancada com cuba, armários de parede e geladeira antiga (Fixtures: portas, puxadores, frestas)
	Fixtures.kitchen_counter(k, Transform3D(Basis(), P(0.3, F0, 0.27)), 4.3, 1.5, "cabinet_cream" if n == 1 else "cabinet_green", "counter_tile")
	Fixtures.wall_cabinets(k, Transform3D(Basis(), P(0.3, F0, 0.27)), 3.1, 1.55, 0.72, 0.34, "cabinet_cream" if n == 1 else "cabinet_green")
	Fixtures.old_fridge(k, Transform3D(Basis(), P(5.2, F0, 0.32)))
	k.box(P(0.3, F0 + 0.005, 0.3), P(7.4, F0 + 0.012, 5.9), "linoleum", "none", false)
	Props.spawn(self, "WoodenTable_01", P(3.6, F0, 3.4), 0.1, 1.0, true)
	Props.spawn(self, "WoodenChair_01", P(2.8, F0, 3.2), PI * 0.5 + 0.3, 1.0, true)
	if n == 1:
		Props.spawn(self, "WoodenChair_01", P(4.6, F0, 4.6), -2.4, 1.0, true)
		var gav := Furniture.new().setup(id + "_gaveteiro", "dresser", "wood_painted", [
			{drawer = 0, id = "chave_casa2", name = "Chave com fita verde", desc = "Etiqueta: 'casa dos Novak — emergência'."},
			{drawer = 2, id = "casa1_bilhete", name = "Bilhete na geladeira", desc = "", note = "Dona Irene (1415),\nTrancamos a casa de vocês como pediram e deixamos a chave aqui na gaveta. O Tomas ainda ouve a cadeira de rodas lá embaixo à noite. Disse que é o cano.\nSe precisarem, liguem.\n— Paulo"}])
		gav.position = P(W - 0.55, F0, 3.2)
		gav.rotation.y = -PI * 0.5
		add_child(gav)
		k.debris(P(2.5, F0, 1.5), 1.2, 30, "paint_white", 0.12)
		_batteries("pilhas_casa1_cozinha", P(3.2, F0 + 0.915, 0.6))
	else:
		Props.spawn(self, "medical_box", P(3.0, F0 + 0.912, 0.55), 0.0, 1.0, false)
	_dress(k, 0.3, 0.3, 7.3, 5.9, F0, 1.0)
	await step()

	# ---------------- pavimento superior
	k.group = "int"
	k.floor_y = F1
	var uh2 := EAVE + 0.0 - F1
	k.wall(V(2.6, 0.25), V(2.6, D - 0.25), F1, uh2, 0.12, inner, [
		{a = 3.3, w = 0.9, b = 0.0, h = 2.05, kind = "door"},
		{a = 9.4, w = 0.9, b = 0.0, h = 2.05, kind = "door"}])
	k.wall(V(2.6, 6.0), V(W - 0.25, 6.0), F1, uh2, 0.12, inner)
	k.wall(V(0.25, 3.0), V(2.6, 3.0), F1, uh2, 0.12, "tile_floor", [{a = 0.8, w = 0.8, b = 0.0, h = 2.0, kind = "door"}])
	k.railing(P(1.62, F1, 5.25), P(1.62, F1, 9.85), 0.9, "wood_dark", "wood_white", 0.16, 0.03)
	k.railing(P(0.3, F1, 9.88), P(1.62, F1, 9.88), 0.9, "wood_dark", "wood_white", 0.16, 0.03)
	for dd in [[id + "_q1", 3.3 + 0.0], [id + "_q2", 9.4]]:
		var dq := Door.new().setup(dd[0], 0.88, 2.02, {swing = 1.0, start_open = rng.randf_range(0.0, 0.8)})
		dq.position = P(2.6, F1, dd[1])
		dq.rotation.y = -PI * 0.5
		add_child(dq)
	var db := Door.new().setup(id + "_banheiro", 0.78, 1.98, {style = "plain", leaf_mat = "wood_white", swing = -1.0, start_open = 0.5})
	db.position = P(0.8 + 0.25, F1, 3.0)
	add_child(db)
	# banheiro
	k.box(P(0.27, F1 + 0.01, 0.27), P(2.55, F1 + 0.02, 2.95), "tile_floor", "none", false)
	k.box(P(0.3, F1, 0.3), P(1.9, F1 + 0.55, 1.0), "paint_white", "concrete")
	k.box(P(0.35, F1 + 0.45, 0.35), P(1.85, F1 + 0.56, 0.95), "black", "none", false)
	k.box(P(2.0, F1 + 0.75, 0.3), P(2.5, F1 + 0.9, 0.7), "paint_white", "none", false)
	k.box(P(2.02, F1 + 1.2, 0.29), P(2.48, F1 + 1.8, 0.31), "glass_dirty", "none", false)
	# quarto dos fundos
	Props.spawn(self, "old_bed_frame", P(5.6, F1, 2.2), 0.0, 1.0, true)
	k.box(P(4.7, F1 + 0.35, 1.2), P(6.5, F1 + 0.55, 3.2), "mattress", "wood")
	Props.spawn(self, "ClassicNightstand_01", P(7.3, F1, 0.7), 0.0, 1.0, true)
	var wr := Furniture.new().setup(id + "_armario", "wardrobe", "wood_dark", [] if n == 1 else [
		{id = "casa2_fita", name = "Fita de vídeo (VHS)", desc = "Etiqueta escrita à mão: 'PORÃO — 3h12 — NÃO GRAVAR POR CIMA'."}])
	wr.position = P(W - 0.5, F1, 4.4)
	wr.rotation.y = -PI * 0.5
	add_child(wr)
	_dress(k, 2.7, 0.3, W - 0.3, 5.9, F1, 1.0)
	# quarto da frente
	if n == 1:
		Props.spawn(self, "old_bed_frame", P(5.8, F1, 9.0), PI * 0.5, 1.0, true)
		Props.spawn(self, "cardboard_box_01", P(3.4, F1, 11.0), 0.3, 1.0, true)
		Props.spawn(self, "vintage_suitcase", P(7.8, F1, 11.2), 1.2, 1.0, true)
		var diario := Pickup.new().setup("casa1_diario", "Caderno escolar", "", "",
			"(letra de criança)\nA moça da casa verde fica na janela do porão de noite. Mamãe diz que não tem ninguém lá desde que a Dona Irene foi pro hospital.\nEla acena.")
		diario.position = P(5.0, F1 + 0.01, 10.6)
		add_child(diario)
	else:
		Props.spawn(self, "painted_wooden_cabinet", P(3.2, F1, 11.4), PI, 1.0, true)
		Props.spawn(self, "WoodenChair_01", P(6.0, F1, 8.8), PI * 0.9, 1.0, true)
		var cam := Props.spawn(self, "vintage_video_camera", P(6.0, F1 + 0.48, 8.8), PI * 0.9, 1.0, false)
		if cam:
			cam.add_to_group("movable_anomaly")
		add_photo_target("casa2_camera", "A câmera na cadeira", "Uma filmadora antiga sobre uma cadeira, apontada para a porta do quarto.", P(6.0, F1 + 0.6, 8.8), 1.5)
	_dress(k, 2.7, 6.1, W - 0.3, D - 0.3, F1, 1.0)
	await step()

	# ---------------- porão
	k.group = "int_base"
	k.floor_y = BS
	var top := F0 - 0.25
	Urban.prism(k, P(4.5, BS, 4.0), 0.75, 1.9, "metal_painted_rust", 8)    # fornalha
	k.box(P(4.4, BS + 1.9, 3.9), P(4.6, top, 4.1), "rust", "none", false)
	k.box(P(0.4, top - 0.3, 3.92), P(4.5, top - 0.18, 4.08), "rust", "none", false)
	k.box(P(0.3, top - 0.25, 7.0), P(W - 0.3, top - 0.15, 7.1), "metal_plate", "none", false)
	for xb in [3.0, 6.0]:
		k.box(P(xb - 0.08, top - 0.22, 0.3), P(xb + 0.08, top, D - 0.3), "wood_dark", "none", false)
	Props.spawn(self, "steel_frame_shelves_01", P(0.75, BS, 9.0), PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "wooden_crate_01", P(1.2, BS, 11.0), 0.3, 1.0, true)
	Props.spawn(self, "Barrel_01", P(7.5, BS, 10.5), 0.0, 1.0, true, "metal")
	k.box(P(6.8, BS, 7.6), P(8.6, BS + 0.9, 8.4), "paint_white", "metal", true, 0.6)   # lavadora/tanque
	add_pull_light(id + "_porao_luz", P(4.5, top, 8.0), 1.4, 7.0, false)
	_dress(k, 0.4, 0.4, W - 0.4, D - 0.4, BS, 1.3)
	for i in 3:
		k.decal(P(rng.randf_range(1, 8), BS + 0.01, rng.randf_range(1, 11)), Vector3.UP, Vector2(2.0, 2.0), "decal_water_stain", 0.3, Color(0.4, 0.4, 0.42))
	if n == 2:
		# a porta que nem sempre existe: parede leste do porão
		var parts := add_swap("Casa2PortaPorao", P(W - 0.25, BS, 6.0))
		var sw: Node3D = parts[0]
		var ka: BuildKit = parts[1]
		var kb: BuildKit = parts[2]
		ka.floor_y = 0.0
		kb.floor_y = 0.0
		var hh := top - BS
		ka.box(Vector3(-0.15, 0, -1.2), Vector3(0.15, hh, 1.2), "brick_old", "concrete")
		kb.box(Vector3(-0.15, 0, -1.2), Vector3(0.15, hh, -0.45), "brick_old", "concrete")
		kb.box(Vector3(-0.15, 0, 0.45), Vector3(0.15, hh, 1.2), "brick_old", "concrete")
		kb.box(Vector3(-0.15, 2.0, -0.45), Vector3(0.15, hh, 0.45), "brick_old", "concrete")
		kb.door_casing(Vector3(0, 0, 0), Vector3.BACK, 0.9, 2.0, 0.3, "wood_dark")
		finish_swap(sw, ka, kb)
		# o que há atrás: um vão estreito entre a fundação e a terra (sala escavada)
		k.group = "int_base"
		k.box(P(W - 0.1, BS - 0.05, 4.6), P(W + 2.4, BS + 0.0, 7.4), "forest_ground", "grass")
		var rt := -0.36   # teto de terra abaixo do terreno do quintal
		k.box(P(W - 0.4, rt, 4.4), P(W + 2.6, rt + 0.05, 7.6), "forest_ground", "none")
		k.box(P(W - 0.1, BS, 4.4), P(W + 2.4, rt, 4.6), "forest_ground", "grass")
		k.box(P(W - 0.1, BS, 7.4), P(W + 2.4, rt, 7.6), "forest_ground", "grass")
		k.box(P(W + 2.4, BS, 4.4), P(W + 2.6, rt, 7.6), "forest_ground", "grass")
		var cad := Props.spawn(self, "wheelchair_01", P(W + 1.5, BS, 6.0), -PI * 0.5, 1.0, true, "metal")
		if cad:
			cad.add_to_group("movable_anomaly")
		var foto := Pickup.new().setup("casa2_foto", "Polaroid úmida", "", "",
			"Uma polaroid desbotada: este mesmo vão de terra, com a cadeira de rodas virada para a parede.\nNo canto da foto, escrito a caneta: 'ela ainda espera o Tomas descer'.")
		foto.position = P(W + 1.1, BS + 0.01, 5.2)
		add_child(foto)
		add_photo_target("casa2_vao", "O vão atrás da parede", "Um espaço escavado na terra, atrás da fundação. Não aparece em nenhuma planta da casa.", P(W + 1.3, BS + 0.8, 6.0), 1.5)
		add_anomaly("figure", P(W + 1.6, BS, 6.6))
	else:
		add_anomaly("figure", P(1.0, BS, 1.0))
	await step()

	# ---------------- zonas
	var nm := "Casa %d" % n
	add_zone(nm + " — térreo", P(0.3, F0 - 0.1, 0.3), P(W - 0.3, F1 - 0.25, D - 0.3), "room", 0.55 if n == 1 else 0.15,
		"loc_" + id, "Casa de madeira de 1910 na Rua 79. %s" % ("A porta da frente estava entreaberta." if n == 1 else "Fechada com tábuas desde que a última moradora saiu."))
	add_zone(nm + " — andar de cima", P(0.3, F1, 0.3), P(W - 0.3, EAVE + 0.1, D - 0.3), "room", 0.6)
	add_zone(nm + " — porão", P(0.3, BS - 0.1, 0.3), P(W - 0.3 + (2.6 if n == 2 else 0.0), F0 - 0.3, D - 0.3), "basement", 0.0)


func _dress(k: BuildKit, x0: float, z0: float, x1: float, z1: float, y: float, amount: float) -> void:
	var rng := k.rng
	var area := (x1 - x0) * (z1 - z0)
	for i in int(area / 7.0 * amount):
		var p := P(rng.randf_range(x0 + 0.2, x1 - 0.2), y, z0 + 0.2 if rng.randf() < 0.5 else z1 - 0.2)
		k.debris(p, 0.45, 12, "plaster_damaged" if rng.randf() < 0.6 else "wallpaper", 0.12)
	for i in maxi(1, int(area / 10.0)):
		k.decal(P(rng.randf_range(x0 + 0.5, x1 - 0.5), y + 0.01, rng.randf_range(z0 + 0.5, z1 - 0.5)), Vector3.UP, Vector2(rng.randf_range(1.5, 2.8), rng.randf_range(1.5, 2.8)), "decal_floor_dirt" if rng.randf() < 0.7 else "decal_leaves", 0.3)
	for i in maxi(1, int(area / 16.0)):
		k.decal(P(x0 + 0.03, y + rng.randf_range(1.0, 2.3), rng.randf_range(z0 + 0.5, z1 - 0.5)), Vector3(1, 0, 0), Vector2(rng.randf_range(0.8, 1.8), rng.randf_range(0.8, 1.8)), ["decal_water_stain", "decal_mold", "decal_cracks"][rng.randi() % 3], 0.25)
	if rng.randf() < 0.6 * k.prop_density:
		Props.spawn(self, ["can_rusted", "plastic_bottle_gallon", "trashbag", "cardboard_box_01"][rng.randi() % 4], P(rng.randf_range(x0 + 0.5, x1 - 0.5), y, rng.randf_range(z0 + 0.5, z1 - 0.5)), rng.randf() * TAU, 1.0, false)


# ======================================================================= quintais

func _yards(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "ext"
	k.grime = false
	# cerca de alambrado na frente (com portões abertos) e cerca de madeira entre as casas
	for hxx in [5.0, 26.0]:
		Props.tile_along(self, "modular_chainlink_fence", Vector3(hxx - 3.0, 0.1, -10.6), Vector3(hxx + 3.6, 0.1, -10.6))
		Props.tile_along(self, "modular_chainlink_fence", Vector3(hxx + 5.4, 0.1, -10.6), Vector3(hxx + 12.0, 0.1, -10.6))
	var fx := 19.5
	var z := -36.0
	while z < -12.0:
		k.box(Vector3(fx - 0.05, 0.1, z), Vector3(fx + 0.05, 1.8 + rng.randf_range(-0.1, 0.05), z + 0.14), "wood_painted", "wood", false, rng.randf_range(0.6, 1.0))
		z += 0.17
	k.add_collider(Transform3D(Basis(), Vector3(fx, 1.0, -24.0)), Vector3(0.1, 1.8, 24.0), "wood")
	await step()
	# aparelho de ar-condicionado, pneus, árvores e arbustos
	Props.spawn(self, "exterior_aircon_unit", Vector3(14.6, 0.1, -27.0), -PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "old_tyre", Vector3(22.0, 0.1, -35.0), 0.6, 1.0, true)
	Props.spawn(self, "trashbag", Vector3(36.2, 0.1, -34.0), 1.1, 1.0, false)
	for tp in [Vector3(2.0, 0.1, -36.5), Vector3(17.0, 0.1, -37.0), Vector3(39.0, 0.1, -36.0), Vector3(40.0, 0.1, -16.0)]:
		Urban.tree(self, tp, rng)
	for sp in [Vector3(3.0, 0.1, -18.0), Vector3(15.5, 0.1, -17.5), Vector3(24.5, 0.1, -16.0), Vector3(37.0, 0.1, -18.5)]:
		Props.spawn(self, ["shrub_01", "shrub_03"][rng.randi() % 2], sp, rng.randf() * TAU, rng.randf_range(1.0, 1.6), false)
	# vista do porão da casa 2 pela janela lateral (anomalia de silhueta)
	add_anomaly("figure", Vector3(36.6, 0.1, -24.0))
	add_photo_target("casas_rua79", "Casas da Rua 79", "Duas casas de madeira lado a lado. Só uma delas foi fechada com tábuas.", Vector3(20.0, 3.0, -20.0), 6.0)
