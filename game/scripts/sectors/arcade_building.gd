extends Sector
## EDIFÍCIO ARCADE — baseado no vídeo "Terrifying Encounter In Dangerous Area of Cleveland".
## Observado no vídeo e reproduzido aqui:
##  - prédio de 4 pavimentos em tijolo bege com as janelas fechadas por chapas de compensado;
##  - entrada por uma escada externa de tijolo que desce até o porão;
##  - porão com pilares, canos e eletrodutos no teto, paredes pintadas de azul-acinzentado;
##  - portas de cofre com volante, gaiolas gradeadas e estantes de caixas de depósito;
##  - escada de serviço vermelha com balaústres vermelhos;
##  - átrio/galeria ("arcade") com claraboia e galerias com balaústres brancos e corrimão de madeira.
## Coordenadas absolutas: prédio em x 40..80, z 12..42 (frente para a avenida em z = 12).

const EXTRA_MODELS := [
	"metal_office_desk", "SchoolChair_01", "WoodenChair_01", "drawer_cabinet", "steel_frame_shelves_01",
	"worn_metal_rack", "cardboard_box_01", "trashbag", "Barrel_01", "wooden_crate_01", "plastic_bottle_gallon",
	"can_rusted", "binder_notebook", "office_notepads", "clipboard", "wall_clock", "fire_alarm", "power_box_01",
	"pull_chain_light_socket", "hanging_industrial_lamp", "modular_industrial_pipes_01", "modular_airduct_rectangular_01",
	"mounted_fluorescent_lights", "industrial_wall_sconce", "security_camera_01", "metal_stool_01", "plastic_monobloc_chair_01",
	"SchoolDesk_01", "vintage_cabinet_01", "cement_bag", "wooden_ladder", "spray_paint_bottles", "street_rat",
	"weed_plant_02", "moss_01", "vintage_flashlight", "medical_box",
]

const X0 := 40.0
const X1 := 80.0
const Z0 := 12.0
const Z1 := 42.0
const BS := -3.6
const F0 := 0.15
const LV := [0.15, 4.65, 8.25, 11.85]   # pisos dos pavimentos
const RF := 15.45
const AX0 := 52.0      # átrio
const AX1 := 68.0
const AZ0 := 14.5
const AZ1 := 39.5
const WG := 49.5       # parede das salas (galeria oeste)
const EG := 70.5       # parede das salas (galeria leste)
const CORE := Rect2(76.0, 33.0, 3.7, 8.7)   # núcleo da escada vermelha
const WELL := Rect2(76.1, 34.6, 3.6, 7.1)


func _build() -> void:
	var k := new_kit(1919)
	await _structure(k)
	await _facade(k)
	await _red_stairs(k)
	await _ground_floor(k)
	for i in [1, 2, 3]:
		await _upper_floor(k, i)
	await _skylight(k)
	await _basement(k)
	await _stairwell(k)
	k.finalize(95.0)
	_zones()


# ======================================================================= estrutura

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
	k.wall(a + dir_in * 0.07, b + dir_in * 0.07, y0, h, 0.14, outer, ops, {occlude = ops.is_empty()})
	k.group = "int"
	k.grime = true
	k.floor_y = y0
	k.wall(a + dir_in * 0.24, b + dir_in * 0.24, y0, h, 0.2, inner, ops_in)


func _structure(k: BuildKit) -> void:
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.1
	# fundação aparente entre o terreno e o térreo
	for seg in [[Vector2(X0 - 0.1, Z0 - 0.1), Vector2(X1 + 0.1, Z0 + 0.3)], [Vector2(X0 - 0.1, Z1 - 0.3), Vector2(X1 + 0.1, Z1 + 0.1)],
			[Vector2(X0 - 0.1, Z0 - 0.1), Vector2(X0 + 0.3, Z1 + 0.1)], [Vector2(X1 - 0.3, Z0 - 0.1), Vector2(X1 + 0.1, Z1 + 0.1)]]:
		k.box(Vector3(seg[0].x, -0.45, seg[0].y), Vector3(seg[1].x, F0 + 0.05, seg[1].y), "stone_trim", "concrete")
	# terreno a leste do prédio (o recorte do mundo vai até x 83.5) com o poço da escada externa
	k.slab(X1 + 0.1, Z0, 83.5, Z1, 0.1, 0.4, "grass_ground", "grass_ground", [Rect2(80.0, 19.6, 3.5, 12.6)], "grass")
	# lajes
	k.group = "int_base"
	k.slab(X0 + 0.3, Z0 + 0.3, X1 - 0.3, Z1 - 0.3, BS, 0.4, "concrete_damaged", "concrete_damaged", [], "concrete")
	k.group = "int"
	k.slab(X0, Z0, X1, Z1, F0, 0.3, "tile_floor", "concrete_wall", [WELL], "concrete")
	var atrium := Rect2(AX0, AZ0, AX1 - AX0, AZ1 - AZ0)
	for i in [1, 2, 3]:
		k.slab(X0, Z0, X1, Z1, LV[i], 0.35, "linoleum" if i < 3 else "wood_floor_worn", "ceiling", [atrium, WELL], "concrete")
	k.group = "ext"
	k.slab(X0 - 0.2, Z0 - 0.2, X1 + 0.2, Z1 + 0.2, RF + 0.4, 0.4, "concrete_wall", "ceiling", [atrium.grow(-0.2), WELL], "concrete")
	# parapeito do telhado
	k.grime = false
	for seg2 in [[Vector3(X0 - 0.25, RF + 0.4, Z0 - 0.25), Vector3(X1 + 0.25, RF + 1.3, Z0 + 0.1)], [Vector3(X0 - 0.25, RF + 0.4, Z1 - 0.1), Vector3(X1 + 0.25, RF + 1.3, Z1 + 0.25)],
			[Vector3(X0 - 0.25, RF + 0.4, Z0 - 0.25), Vector3(X0 + 0.1, RF + 1.3, Z1 + 0.25)], [Vector3(X1 - 0.1, RF + 0.4, Z0 - 0.25), Vector3(X1 + 0.25, RF + 1.3, Z1 + 0.25)]]:
		k.box(seg2[0], seg2[1], "brick_buff", "concrete")

	await step()
	# porão: paredes de fundação
	k.group = "int_base"
	k.grime = true
	k.floor_y = BS
	var bh := F0 - 0.3 - BS
	k.wall(Vector2(X0 + 0.45, Z0 + 0.45), Vector2(X1 - 0.45, Z0 + 0.45), BS, bh, 0.3, "plaster_blue", [], {occlude = true})
	k.wall(Vector2(X0 + 0.45, Z1 - 0.45), Vector2(X1 - 0.45, Z1 - 0.45), BS, bh, 0.3, "plaster_blue", [], {occlude = true})
	k.wall(Vector2(X0 + 0.45, Z0 + 0.45), Vector2(X0 + 0.45, Z1 - 0.45), BS, bh, 0.3, "plaster_blue", [], {occlude = true})
	# parede leste mais grossa (fecha até a face do poço da escada externa); vão da porta em z 20.3..21.3
	k.wall(Vector2(X1 - 0.3, Z0 + 0.45), Vector2(X1 - 0.3, Z1 - 0.45), BS, bh, 0.6, "brick_old", [
		{a = 20.3 - Z0 - 0.45, w = 1.0, b = 0.0, h = 2.1, kind = "door", trim = "metal_grey_door"}])
	await step()

	# paredes externas por pavimento
	for i in 4:
		var y0: float = LV[i]
		var h: float = (LV[i + 1] if i < 3 else RF + 0.4) - y0
		var b: float = 0.9 if i > 0 else 1.0
		var wh: float = minf(2.0, h - 1.4)
		var styles := ["boarded", "boarded", "broken", "dirty", "boarded", "glass"]
		# frente (z = Z0): janelas a cada 3.2 m, menos no vão central do térreo
		var ops := []
		var a := 1.4
		while a < (X1 - X0) - 2.0:
			var cx := X0 + a + 0.6
			if not (i == 0 and cx > 55.0 and cx < 65.0):
				ops.append({a = a, w = 1.2, b = b, h = wh, kind = "window", style = "boarded" if i < 2 else styles[int(a * 7.0 + i) % styles.size()], out_sign = -1.0})
			a += 3.2
		if i == 0:
			ops.append({a = 16.0, w = 8.0, b = 0.0, h = 3.9, kind = "hole"})
		_ext_wall(k, Vector2(X0, Z0), Vector2(X1, Z0), y0, h, "brick_buff", "plaster_worn" if i == 0 else "plaster_blue", ops, -1.0)
		# fundos
		var ops_b := []
		a = 2.0
		while a < (X1 - X0) - 2.0:
			if not (a > 35.0 and i > 0):
				ops_b.append({a = a, w = 1.1, b = b, h = wh, kind = "window", style = "boarded" if (i == 0 or int(a) % 3 == 0) else "dirty", out_sign = 1.0})
			a += 4.0
		if i == 0:
			ops_b.append({a = 25.5, w = 1.0, b = 0.0, h = 2.2, kind = "door", trim = "metal_grey_door"})
		_ext_wall(k, Vector2(X0, Z1), Vector2(X1, Z1), y0, h, "brick_buff", "plaster_blue", ops_b, 1.0)
		await step()
		# laterais
		for side in [0, 1]:
			var xx: float = X0 if side == 0 else X1
			var ops_s := []
			a = 2.5
			while a < (Z1 - Z0) - 2.0:
				var zc := Z0 + a + 0.5
				if not (side == 1 and zc > CORE.position.y - 0.5):
					ops_s.append({a = a, w = 1.1, b = b, h = wh, kind = "window", style = "boarded" if i < 2 else ("broken" if int(a + i) % 2 == 0 else "dirty"), out_sign = 1.0 if side == 0 else -1.0})
				a += 4.2
			_ext_wall(k, Vector2(xx, Z0), Vector2(xx, Z1), y0, h, "brick_buff", "plaster_blue" if i > 0 else "plaster_worn", ops_s, 1.0 if side == 0 else -1.0)
		await step()


# ======================================================================= fachada

func _facade(k: BuildKit) -> void:
	k.group = "ext"
	k.grime = false
	var rng := k.rng
	# faixas de pedra entre pavimentos e cornija
	for i in [1, 2, 3]:
		k.box(Vector3(X0 - 0.18, LV[i] - 0.2, Z0 - 0.18), Vector3(X1 + 0.18, LV[i] + 0.05, Z0 + 0.05), "stone_trim", "none", false)
	k.box(Vector3(X0 - 0.45, RF + 0.1, Z0 - 0.45), Vector3(X1 + 0.45, RF + 0.45, Z0 + 0.1), "stone_trim", "none", false)
	k.box(Vector3(X0 - 0.3, RF - 0.25, Z0 - 0.3), Vector3(X1 + 0.3, RF + 0.1, Z0 + 0.05), "stone_trim", "none", false)
	# pilastras
	for px in [X0, 52.0, 68.0, X1]:
		k.box(Vector3(px - 0.45, F0, Z0 - 0.2), Vector3(px + 0.45, RF + 0.1, Z0 + 0.05), "brick_buff", "concrete", true, 0.92)
	# entrada central em arco (fechada com chapas — o acesso é pelo porão)

	k.box(Vector3(56.0, F0 + 3.9, Z0 - 0.0), Vector3(64.0, LV[1] - 0.2, Z0 + 0.14), "brick_buff", "concrete")
	k.box(Vector3(55.6, F0, Z0 - 0.25), Vector3(56.0, F0 + 4.2, Z0 + 0.05), "stone_trim", "concrete")
	k.box(Vector3(64.0, F0, Z0 - 0.25), Vector3(64.4, F0 + 4.2, Z0 + 0.05), "stone_trim", "concrete")
	k.box(Vector3(55.6, F0 + 3.9, Z0 - 0.3), Vector3(64.4, F0 + 4.35, Z0 + 0.05), "stone_trim", "none", false)
	label("THE  ARCADE", Vector3(60.0, F0 + 4.12, Z0 - 0.31), PI, 90, Color(0.2, 0.17, 0.12), 0.012)
	# chapas de compensado e grade na entrada
	for i in 8:
		var bx := 56.0 + i * 1.0
		k.box(Vector3(bx + 0.02, F0, Z0 + 0.25), Vector3(bx + 0.98, F0 + 3.9, Z0 + 0.29), "plywood", "wood", true, rng.randf_range(0.6, 1.0))
	k.decal(Vector3(58.5, 1.6, Z0 + 0.22), Vector3(0, 0, -1), Vector2(3.4, 2.4), "decal_graffiti_0", 0.4)
	k.decal(Vector3(62.0, 2.0, Z0 + 0.22), Vector3(0, 0, -1), Vector2(2.6, 2.0), "decal_graffiti_2", 0.4)
	label("NO TRESPASSING\nPROPERTY OF CITY OF CLEVELAND", Vector3(60.0, 2.3, Z0 + 0.2), PI, 40, Color(0.75, 0.1, 0.08), 0.006)
	# manchas de escorrimento na fachada
	for i in 10:
		k.decal(Vector3(rng.randf_range(X0 + 1, X1 - 1), rng.randf_range(2.0, RF - 2.0), Z0 - 0.02), Vector3(0, 0, -1), Vector2(rng.randf_range(1.5, 3.0), rng.randf_range(2.5, 5.0)), "decal_water_stain", 0.4)
	# escada de incêndio na lateral oeste: patamares em grelha, lances inclinados e escada retrátil
	var fe_x0 := X0 - 1.45
	var fe_x1 := X0 - 0.05
	for i in [1, 2, 3]:
		var y: float = LV[i]
		# faixa externa inteira; faixa interna aberta onde chega o lance de baixo
		var lane := X0 - 0.76
		k.box(Vector3(fe_x0, y - 0.06, 19.4), Vector3(lane, y, 24.6), "rust", "metal")
		if i == 1:
			k.box(Vector3(lane, y - 0.06, 19.4), Vector3(fe_x1, y, 24.6), "rust", "metal")
		else:
			k.box(Vector3(lane, y - 0.06, 24.3), Vector3(fe_x1, y, 24.6), "rust", "metal")
		for bz in [19.45, 24.55]:
			k.box(Vector3(fe_x0, y - 0.25, bz - 0.04), Vector3(fe_x1, y - 0.06, bz + 0.04), "metal_painted_rust", "none", false)
		k.box(Vector3(fe_x0 - 0.02, y - 0.2, 19.4), Vector3(fe_x0 + 0.04, y - 0.06, 24.6), "metal_painted_rust", "none", false)
		# mãos-francesas
		for bz2 in [19.6, 24.4]:
			k.box_xf(Transform3D(Basis(Vector3.BACK, -0.7), Vector3(X0 - 0.6, y - 0.6, bz2)), Vector3(1.4, 0.06, 0.06), "rust", "none", false)
		k.railing(Vector3(fe_x0 + 0.03, y, 19.4), Vector3(fe_x0 + 0.03, y, 24.6), 1.0, "rust", "rust", 0.3, 0.02, true, true)
		k.railing(Vector3(fe_x0 + 0.03, y, 19.42), Vector3(fe_x1, y, 19.42), 1.0, "rust", "rust", 0.3, 0.02, true, false)
		k.railing(Vector3(fe_x0 + 0.03, y, 24.58), Vector3(fe_x1, y, 24.58), 1.0, "rust", "rust", 0.3, 0.02, true, false)
		# janela de saída (já existe a abertura na fachada lateral; caixilho escuro aqui atrás)
		if i < 3:
			# lance até o próximo patamar (encostado na parede, sobe rumo a +z)
			var rise: float = LV[i + 1] - y
			k.stairs(Vector3(X0 - 0.42, y, 19.9), Vector3.BACK, 0.62, rise, 4.4, "rust", "rust", "metal_painted_rust")
	# escada retrátil no primeiro patamar (fora do alcance do chão)
	for s in [-0.22, 0.22]:
		k.box(Vector3(X0 - 1.1 + s - 0.02, LV[1] - 2.6, 23.9), Vector3(X0 - 1.1 + s + 0.02, LV[1], 23.94), "rust", "none", false)
	var ry: float = LV[1] - 2.5
	while ry < LV[1]:
		k.box(Vector3(X0 - 1.34, ry, 23.9), Vector3(X0 - 0.86, ry + 0.03, 23.94), "rust", "none", false)
		ry += 0.3
	await step()


# ======================================================================= escada vermelha (serviço)

func _red_stairs(k: BuildKit) -> void:
	k.group = "int"
	k.grime = true
	var levels := [BS, LV[0], LV[1], LV[2], LV[3], RF + 0.4]
	var xa := 78.85
	var xb := 76.95
	for i in levels.size() - 1:
		var y0: float = levels[i]
		var y1: float = levels[i + 1]
		var half := (y1 - y0) * 0.5
		k.floor_y = y0
		k.stairs(Vector3(xa, y0, 34.6), Vector3.BACK, 1.6, half, 3.4, "metal_red", "plaster_blue", "metal_red")
		k.box(Vector3(76.1, y0 + half - 0.25, 38.0), Vector3(79.6, y0 + half, 41.6), "concrete_wall", "concrete")
		k.box(Vector3(76.1, y0 + half - 0.012, 38.0), Vector3(79.6, y0 + half + 0.004, 41.6), "metal_red", "none", false, 0.7)
		k.stairs(Vector3(xb, y0 + half, 38.0), Vector3.FORWARD, 1.6, half, 3.4, "metal_red", "plaster_blue", "metal_red")
		# guarda-corpo vermelho entre os lances (balaústres vermelhos)
		k.railing(Vector3(77.9, y0, 34.6), Vector3(77.9, y0 + half, 38.0), 0.95, "metal_red", "metal_red", 0.12, 0.03)
		k.railing(Vector3(77.9, y0 + half, 38.0), Vector3(77.9, y1, 34.6), 0.95, "metal_red", "metal_red", 0.12, 0.03, false, false)
		k.wall_handrail(Vector3(79.6, y0 + 0.9, 34.6), Vector3(79.6, y0 + half + 0.9, 38.0), "metal_red")
		await step()
	# paredes do núcleo (com porta em cada pavimento) até o telhado
	for i in levels.size():
		var y: float = levels[i]
		var top: float = (levels[i + 1] if i < levels.size() - 1 else RF + 3.2)
		var hh := top - y
		var is_last := i == levels.size() - 1
		if is_last:
			continue   # casa de máquinas construída abaixo (alvenaria)
		k.group = "int_base" if i == 0 else "int"
		k.floor_y = y
		k.wall(Vector2(CORE.position.x, CORE.position.y), Vector2(CORE.position.x, CORE.end.y), y, hh, 0.2, "plaster_blue",
			[] if is_last else [{a = 0.35, w = 1.05, b = 0.0, h = 2.1, kind = "door", trim = "metal_red"}])
		k.wall(Vector2(CORE.position.x, CORE.position.y), Vector2(CORE.end.x, CORE.position.y), y, hh, 0.2, "plaster_blue",
			[{a = 1.3, w = 1.0, b = 0.0, h = 2.1, kind = "door", trim = "metal_grey_door"}] if is_last else [])
		if not is_last:
			var d := Door.new().setup("arcade_nucleo_%d" % i, 1.0, 2.06, {style = "metal", leaf_mat = "metal_red", swing = 1.0,
				start_open = [0.9, 0.0, 0.6, 0.3, 0.0][i]})
			d.position = Vector3(CORE.position.x, y, CORE.position.y + 0.37)
			d.rotation.y = -PI * 0.5
			add_child(d)
			label(["B", "1", "2", "3", "4"][i], Vector3(CORE.position.x - 0.11, y + 2.4, CORE.position.y + 0.9), -PI * 0.5, 80, Color(0.85, 0.85, 0.85), 0.006)
	# casa de máquinas no telhado (oca: a escada chega até ela) e saída para o telhado
	k.group = "ext"
	k.grime = false
	k.box(Vector3(CORE.position.x - 0.1, RF + 0.4, CORE.position.y - 0.1), Vector3(CORE.position.x + 0.1, RF + 3.2, CORE.end.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.position.x - 0.1, RF + 0.4, CORE.position.y - 0.1), Vector3(CORE.position.x + 1.3, RF + 3.2, CORE.position.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.position.x + 2.3, RF + 0.4, CORE.position.y - 0.1), Vector3(CORE.end.x + 0.1, RF + 3.2, CORE.position.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.position.x + 1.3, RF + 2.5, CORE.position.y - 0.1), Vector3(CORE.position.x + 2.3, RF + 3.2, CORE.position.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.end.x - 0.1, RF + 0.4, CORE.position.y - 0.1), Vector3(CORE.end.x + 0.1, RF + 3.2, CORE.end.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.position.x - 0.1, RF + 0.4, CORE.end.y - 0.1), Vector3(CORE.end.x + 0.1, RF + 3.2, CORE.end.y + 0.1), "brick_buff", "concrete")
	k.box(Vector3(CORE.position.x - 0.2, RF + 3.2, CORE.position.y - 0.2), Vector3(CORE.end.x + 0.2, RF + 3.45, CORE.end.y + 0.2), "concrete_wall", "concrete")
	var roof_door := Door.new().setup("arcade_telhado", 1.0, 2.06, {style = "metal", leaf_mat = "metal_grey_door", swing = -1.0, start_open = 0.0})
	roof_door.position = Vector3(CORE.position.x + 1.3, RF + 0.4, CORE.position.y)
	add_child(roof_door)
	await step()


# ======================================================================= térreo

func _ground_floor(k: BuildKit) -> void:
	var rng := k.rng
	var y := F0
	var h: float = LV[1] - F0 - 0.35
	k.group = "int"
	k.grime = true
	k.floor_y = y
	# vitrines das lojas voltadas para o átrio
	for side in [0, 1]:
		var xx: float = AX0 if side == 0 else AX1
		var ops := []
		var z := AZ0 + 0.5
		var idx := 0
		while z < AZ1 - 3.0:
			ops.append({a = z - AZ0, w = 3.4, b = 0.7, h = 2.4, kind = "window", style = ["empty", "broken", "boarded"][(idx + side) % 3], out_sign = 1.0 if side == 0 else -1.0})
			ops.append({a = z - AZ0 + 3.7, w = 1.1, b = 0.0, h = 2.4, kind = "hole"})
			z += 6.0
			idx += 1
		k.wall(Vector2(xx, AZ0), Vector2(xx, AZ1), y, h, 0.2, "wood_painted", ops)
		# divisões entre lojas
		var zz := AZ0
		while zz < AZ1 + 0.1:
			var x_far: float = X0 + 0.45 if side == 0 else (EG if zz > CORE.position.y - 0.1 else X1 - 0.45)
			k.wall(Vector2(xx, zz), Vector2(x_far, zz), y, h, 0.16, "plaster_worn")
			zz += 6.0
		# letreiros das lojas
		var names := ["BARBER", "SHOE REPAIR", "JEWELRY", "LUNCH", "TAILOR"] if side == 0 else ["TOBACCO", "WATCHES", "PHOTO", "NEWS"]
		for j in names.size():
			label(names[j], Vector3(xx + (-0.12 if side == 0 else 0.12), y + 3.0, AZ0 + 2.2 + j * 6.0), PI * 0.5 if side == 0 else -PI * 0.5, 54, Color(0.75, 0.65, 0.4), 0.007)
	await step()
	# piso do átrio: mosaico + detritos, folhas que entram pela claraboia quebrada
	k.box(Vector3(AX0, y + 0.002, AZ0), Vector3(AX1, y + 0.012, AZ1), "marble", "none", false)
	k.debris(Vector3(60.0, y, 27.0), 3.5, 180, "glass_dirty", 0.12)
	k.debris(Vector3(57.0, y, 20.0), 2.0, 60, "plaster_damaged", 0.25)
	for i in 10:
		k.decal(Vector3(rng.randf_range(AX0 + 1, AX1 - 1), y + 0.02, rng.randf_range(AZ0 + 1, AZ1 - 1)), Vector3.UP, Vector2(rng.randf_range(2, 4), rng.randf_range(2, 4)), "decal_leaves" if rng.randf() < 0.6 else "decal_floor_dirt", 0.3)
	Urban.scatter(self, "weed_plant_02", Rect2(57.0, 24.0, 6.0, 6.0), 10, y + 0.01, 0.5, 1.0, [], 40.0, false, rng)
	Urban.scatter(self, "moss_01", Rect2(55.0, 22.0, 10.0, 10.0), 14, y + 0.01, 0.6, 1.2, [], 40.0, false, rng)
	# canteiro central e bancos
	k.box(Vector3(58.5, y, 25.5), Vector3(61.5, y + 0.55, 28.5), "marble", "concrete")
	k.box(Vector3(58.7, y + 0.5, 25.7), Vector3(61.3, y + 0.56, 28.3), "forest_ground", "none", false)
	Props.spawn(self, "weed_plant_02", Vector3(60.0, y + 0.56, 27.0), 0.0, 1.6, false)
	for bz in [20.0, 33.0]:
		k.box(Vector3(57.0, y + 0.42, bz - 0.25), Vector3(63.0, y + 0.48, bz + 0.25), "wood_dark", "wood")
		k.box(Vector3(57.2, y, bz - 0.1), Vector3(57.4, y + 0.42, bz + 0.1), "rust", "metal")
		k.box(Vector3(62.6, y, bz - 0.1), Vector3(62.8, y + 0.42, bz + 0.1), "rust", "metal")
	Props.spawn(self, "trashbag", Vector3(64.0, y, 17.0), 0.4, 1.0, false)
	Props.spawn(self, "plastic_monobloc_chair_01", Vector3(55.0, y, 31.0), 2.0, 1.0, true)
	var mov := Props.spawn(self, "SchoolChair_01", Vector3(60.0, y, 36.5), PI, 1.0, true)
	if mov:
		mov.add_to_group("movable_anomaly")
	add_photo_target("arcade_atrio", "O átrio do Arcade", "Quatro andares de galerias em volta de um átrio, sob uma claraboia quebrada. Mato crescendo no meio do saguão.", Vector3(60.0, 6.0, 27.0), 6.0)
	add_anomaly("figure", Vector3(66.0, LV[2], 38.0))
	add_anomaly("figure", Vector3(54.0, LV[3], 16.0))
	await step()
	# conteúdo das lojas (algumas)
	_shop(k, X0 + 0.5, AZ0, AX0 - 0.1, AZ0 + 6.0, y, "barber")
	_shop(k, X0 + 0.5, AZ0 + 12.0, AX0 - 0.1, AZ0 + 18.0, y, "jewelry")
	_shop(k, AX1 + 0.1, AZ0 + 6.0, X1 - 0.5, AZ0 + 12.0, y, "watches")
	_shop(k, AX1 + 0.1, AZ0 + 12.0, X1 - 0.5, AZ0 + 18.0, y, "photo")
	# vestíbulo de entrada (entre a fachada e o átrio)
	k.box(Vector3(56.0, y + 0.002, Z0 + 0.3), Vector3(64.0, y + 0.012, AZ0), "marble", "none", false)
	k.wall(Vector2(AX0, Z0 + 0.3), Vector2(AX0, AZ0), y, h, 0.2, "marble")
	k.wall(Vector2(AX1, Z0 + 0.3), Vector2(AX1, AZ0), y, h, 0.2, "marble")
	Props.spawn(self, "security_camera_01", Vector3(63.5, y + 3.6, Z0 + 0.6), PI * 0.8, 1.0, false)
	await step()


func _shop(k: BuildKit, x0: float, z0: float, x1: float, z1: float, y: float, kind: String) -> void:
	var rng := k.rng
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	match kind:
		"barber":
			for i in 3:
				k.box(Vector3(x0 + 0.1, y + 1.2, z0 + 0.8 + i * 1.6), Vector3(x0 + 0.14, y + 2.2, z0 + 2.0 + i * 1.6), "glass", "none", false)
				Props.spawn(self, "metal_stool_01", Vector3(x0 + 1.2, y, z0 + 1.4 + i * 1.6), rng.randf() * TAU, 1.0, true, "metal")
			k.decal(Vector3(cx, y + 0.02, cz), Vector3.UP, Vector2(4, 4), "decal_floor_dirt", 0.3)
		"jewelry":
			k.box(Vector3(x0 + 2.0, y, z0 + 1.5), Vector3(x0 + 2.6, y + 1.0, z1 - 1.5), "wood_dark", "wood")
			k.box(Vector3(x0 + 2.0, y + 1.0, z0 + 1.5), Vector3(x0 + 2.6, y + 1.3, z1 - 1.5), "glass_dirty", "none", false)
			k.debris(Vector3(x0 + 3.0, y, cz), 1.2, 60, "glass", 0.08)
			Props.spawn(self, "drawer_cabinet", Vector3(x0 + 0.6, y, z1 - 1.0), PI * 0.5, 1.0, true, "metal")
		"watches":
			Props.spawn(self, "wall_clock", Vector3(x1 - 0.12, y + 2.2, cz - 1.0), -PI * 0.5, 1.0, false)
			Props.spawn(self, "wall_clock", Vector3(x1 - 0.12, y + 2.0, cz + 0.8), -PI * 0.5, 0.8, false)
			k.box(Vector3(x1 - 2.6, y, z0 + 1.0), Vector3(x1 - 2.0, y + 1.0, z1 - 1.0), "wood_dark", "wood")
		"photo":
			Props.spawn(self, "steel_frame_shelves_01", Vector3(x1 - 0.6, y, cz), -PI * 0.5, 1.0, true, "metal")
			Props.spawn(self, "cardboard_box_01", Vector3(cx, y, cz + 1.5), 0.3, 1.0, true)
			var neg := Pickup.new().setup("arcade_negativos", "Tira de negativos", "", "",
				"Uma tira de negativos 35 mm presa num envelope da 'PHOTO — THE ARCADE'.\nContra a luz dá para ver: o átrio vazio, as galerias... e no último quadro, uma pessoa parada na galeria do 4º andar, olhando para baixo, para a câmera.")
			neg.position = Vector3(cx + 0.5, y + 0.01, cz - 1.0)
			add_child(neg)
	k.decal(Vector3(cx, y + 0.02, cz), Vector3.UP, Vector2(3.5, 3.5), "decal_floor_dirt", 0.3)
	if rng.randf() < 0.7:
		k.debris(Vector3(x0 + 0.4, y, rng.randf_range(z0 + 1, z1 - 1)), 0.8, 30, "plaster_damaged", 0.2)


# ======================================================================= pavimentos superiores

func _upper_floor(k: BuildKit, i: int) -> void:
	var rng := k.rng
	var y: float = LV[i]
	var h: float = (LV[i + 1] if i < 3 else RF + 0.4) - y - 0.35
	k.group = "int"
	k.grime = true
	k.floor_y = y
	# balaústres brancos + corrimão de madeira em volta do átrio
	var rh := 1.0
	k.railing(Vector3(AX0, y, AZ0), Vector3(AX0, y, AZ1), rh, "wood_dark", "wood_white", 0.16, 0.045)
	k.railing(Vector3(AX1, y, AZ0), Vector3(AX1, y, AZ1), rh, "wood_dark", "wood_white", 0.16, 0.045)
	k.railing(Vector3(AX0, y, AZ0), Vector3(AX1, y, AZ0), rh, "wood_dark", "wood_white", 0.16, 0.045)
	k.railing(Vector3(AX0, y, AZ1), Vector3(AX1, y, AZ1), rh, "wood_dark", "wood_white", 0.16, 0.045)
	# borda da laje (faixa decorativa visível do átrio)
	k.box(Vector3(AX0 - 0.05, y - 0.55, AZ0 - 0.05), Vector3(AX1 + 0.05, y - 0.35, AZ0 + 0.02), "wood_white", "none", false)
	k.box(Vector3(AX0 - 0.05, y - 0.55, AZ1 - 0.02), Vector3(AX1 + 0.05, y - 0.35, AZ1 + 0.05), "wood_white", "none", false)
	k.box(Vector3(AX0 - 0.05, y - 0.55, AZ0), Vector3(AX0 + 0.02, y - 0.35, AZ1), "wood_white", "none", false)
	k.box(Vector3(AX1 - 0.02, y - 0.55, AZ0), Vector3(AX1 + 0.05, y - 0.35, AZ1), "wood_white", "none", false)
	await step()
	# paredes das salas (oeste e leste) com portas de escritório
	var west := [[Z0 + 0.45, 18.0], [18.0, 24.0], [24.0, 30.0], [30.0, 36.0], [36.0, Z1 - 0.45]]
	var east := [[Z0 + 0.45, 19.0], [19.0, 26.0], [26.0, CORE.position.y]]
	var ops_w := []
	for r in west:
		ops_w.append({a = r[1] - Z0 - 0.45 - 1.6, w = 0.95, b = 0.0, h = 2.15, kind = "door"})
	k.wall(Vector2(WG, Z0 + 0.45), Vector2(WG, Z1 - 0.45), y, h, 0.16, "plaster_worn" if i == 1 else "plaster_blue", ops_w)
	var ops_e := []
	for r in east:
		ops_e.append({a = r[1] - Z0 - 0.45 - 1.6, w = 0.95, b = 0.0, h = 2.15, kind = "door"})
	ops_e.append({a = CORE.position.y - Z0 - 0.45 + 0.8, w = 5.5, b = 0.0, h = 2.6, kind = "hole"})
	k.wall(Vector2(EG, Z0 + 0.45), Vector2(EG, Z1 - 0.45), y, h, 0.16, "plaster_worn" if i == 1 else "plaster_blue", ops_e)
	for r in west.slice(1):
		k.wall(Vector2(X0 + 0.45, r[0]), Vector2(WG, r[0]), y, h, 0.14, "plaster_worn")
	for r in east.slice(1):
		k.wall(Vector2(EG, r[0]), Vector2(X1 - 0.45, r[0]), y, h, 0.14, "plaster_worn")
	k.wall(Vector2(EG, CORE.position.y), Vector2(CORE.position.x, CORE.position.y), y, h, 0.14, "plaster_worn")
	await step()
	# portas (escritórios com vidro; muitas trancadas)
	var n := 0
	for r in west:
		var did := "arcade_%d_o%d" % [i + 1, n]
		var locked := "" if (n + i) % 3 != 0 else "nunca"
		var d := Door.new().setup(did, 0.92, 2.1, {style = "glass", leaf_mat = "wood_dark", swing = -1.0, locked_key = locked,
			start_open = 0.0 if locked != "" else rng.randf_range(0.0, 0.7)})
		d.position = Vector3(WG, y, r[1] - 1.6 + 0.0)
		d.rotation.y = -PI * 0.5
		add_child(d)
		label("%d%02d" % [i + 1, n + 1], Vector3(WG + 0.1, y + 2.35, r[1] - 1.1), PI * 0.5, 40, Color(0.12, 0.1, 0.08), 0.005)
		n += 1
	n = 0
	for r in east:
		var did2 := "arcade_%d_l%d" % [i + 1, n]
		var locked2 := "" if (n + i) % 2 == 0 else "nunca"
		var d2 := Door.new().setup(did2, 0.92, 2.1, {style = "glass", leaf_mat = "wood_dark", swing = 1.0, locked_key = locked2,
			start_open = 0.0 if locked2 != "" else rng.randf_range(0.1, 0.8)})
		d2.position = Vector3(EG, y, r[1] - 1.6)
		d2.rotation.y = -PI * 0.5
		add_child(d2)
		label("%d%02d" % [i + 1, n + 6], Vector3(EG - 0.1, y + 2.35, r[1] - 1.1), -PI * 0.5, 40, Color(0.12, 0.1, 0.08), 0.005)
		n += 1
	await step()
	# conteúdo dos escritórios
	for r in west:
		_office(k, X0 + 0.5, r[0] + 0.1, WG - 0.1, r[1] - 0.1, y, i)
	for r in east:
		_office(k, EG + 0.1, r[0] + 0.1, X1 - 0.5, r[1] - 0.1, y, i)
	# galeria: sujeira, luminárias apagadas, manchas
	for z in range(int(AZ0) + 2, int(AZ1), 4):
		k.box(Vector3(WG + 0.9, y + h - 0.05, z - 0.4), Vector3(WG + 1.3, y + h, z + 0.4), "lamp_off", "none", false)
		k.box(Vector3(EG - 1.3, y + h - 0.05, z - 0.4), Vector3(EG - 0.9, y + h, z + 0.4), "lamp_off", "none", false)
		k.decal(Vector3(WG + 0.09, y + rng.randf_range(1.0, 2.3), z + rng.randf()), Vector3(1, 0, 0), Vector2(1.6, 1.8), ["decal_water_stain", "decal_grime", "decal_mold"][rng.randi() % 3], 0.3)
		k.debris(Vector3(WG + 0.4, y, z + rng.randf_range(-1, 1)), 0.5, 14, "plaster_damaged", 0.14)
	for i2 in 5:
		k.decal(Vector3(rng.randf_range(WG + 0.5, AX0 - 0.3), y + 0.01, rng.randf_range(AZ0, AZ1)), Vector3.UP, Vector2(2.0, 2.0), "decal_floor_dirt", 0.3)
	# itens de história
	if i == 1:
		var memo := Pickup.new().setup("arcade_memo_seguranca", "Relatório do vigia", "", "",
			"RONDA NOTURNA — THE ARCADE — 03/11/1998\n03:12 Barulho de passos na galeria do 4º. Subi pela escada vermelha. Nada.\n03:30 Porta do 407 aberta. Tranquei.\n03:41 Porta do 407 aberta.\nNão volto lá em cima sozinho. Solicito segundo vigia.")
		memo.position = Vector3(WG + 0.6, y + 0.01, 33.0)
		add_child(memo)
	elif i == 3:
		var dk := Furniture.new().setup("arcade_mesa_407", "desk", "wood_dark", [
			{drawer = 0, id = "chave_cofre_arcade", name = "Chave do cofre (porão)", desc = "Chave longa com etiqueta de metal: 'AMERITRUST — B — COFRE 2'."},
			{drawer = 1, id = "arcade_carta_407", name = "Carta não enviada", desc = "", note = "Sr. Davies,\nO senhor me pediu para não descer mais ao cofre 2. Mas as caixas estão sendo abertas por dentro. Eu ouço o metal à noite.\nEntrego a chave para o senhor amanhã. Não quero mais saber dela.\n— E. M."}])
		dk.position = Vector3(45.5, y, 32.5)
		add_child(dk)
		add_photo_target("arcade_galeria4", "Galeria do 4º pavimento", "Do último andar, o átrio parece um poço. As galerias brancas descem em espiral até o saguão.", Vector3(60.0, y + 1.0, 39.0), 4.0)


func _office(k: BuildKit, x0: float, z0: float, x1: float, z1: float, y: float, fl: int) -> void:
	var rng := k.rng
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	if rng.randf() < 0.75:
		Props.spawn(self, "metal_office_desk", Vector3(cx, y, cz + rng.randf_range(-1, 1)), rng.randf_range(-0.3, 0.3) + (PI * 0.5 if rng.randf() < 0.5 else 0.0), 1.0, true, "metal")
	if rng.randf() < 0.6:
		Props.spawn(self, ["SchoolChair_01", "WoodenChair_01", "plastic_monobloc_chair_01"][rng.randi() % 3], Vector3(cx + rng.randf_range(-1.5, 1.5), y, cz + rng.randf_range(-1.5, 1.5)), rng.randf() * TAU, 1.0, true)
	if rng.randf() < 0.5:
		Props.spawn(self, "drawer_cabinet", Vector3(x0 + 0.5, y, z0 + 0.6), PI * 0.5, 1.0, true, "metal")
	if rng.randf() < 0.4 * k.prop_density:
		Props.spawn(self, ["cardboard_box_01", "binder_notebook", "office_notepads", "trashbag"][rng.randi() % 4], Vector3(rng.randf_range(x0 + 0.5, x1 - 0.5), y, rng.randf_range(z0 + 0.5, z1 - 0.5)), rng.randf() * TAU, 1.0, false)
	var area := (x1 - x0) * (z1 - z0)
	for i in int(area / 12.0):
		k.debris(Vector3(rng.randf_range(x0 + 0.3, x1 - 0.3), y, z0 + 0.25 if rng.randf() < 0.5 else z1 - 0.25), 0.5, 12, "plaster_damaged", 0.14)
	k.decal(Vector3(cx, y + 0.01, cz), Vector3.UP, Vector2(rng.randf_range(2.0, 3.5), rng.randf_range(2.0, 3.5)), "decal_floor_dirt" if rng.randf() < 0.6 else "decal_leaves", 0.3)
	k.decal(Vector3(x0 + 0.03, y + rng.randf_range(1.0, 2.4), cz), Vector3(1, 0, 0), Vector2(rng.randf_range(1.0, 2.2), rng.randf_range(1.0, 2.0)), ["decal_water_stain", "decal_mold", "decal_cracks"][rng.randi() % 3], 0.25)
	if fl == 3 and rng.randf() < 0.3:
		k.debris(Vector3(cx, y, cz), 1.2, 60, "ceiling", 0.3)   # forro caído no último andar


# ======================================================================= claraboia

func _skylight(k: BuildKit) -> void:
	k.group = "ext"
	k.grime = false
	var rng := k.rng
	var base := RF + 0.4
	var rise := 2.6
	var half := (AX1 - AX0) * 0.5
	var xm := (AX0 + AX1) * 0.5
	var ang := atan2(rise, half)
	var L := sqrt(half * half + rise * rise)
	var bay := 2.5
	var z := AZ0
	var broken := 0
	while z < AZ1 - 0.01:
		var zb := minf(z + bay, AZ1)
		for s in [-1.0, 1.0]:
			var b := Basis(Vector3.BACK, -s * ang)
			var c := Vector3(xm + s * half * 0.5, base + rise * 0.5, (z + zb) * 0.5)
			if rng.randf() < 0.3:
				broken += 1   # vidro faltando: a luz (e a chuva) entram
			else:
				k.box_xf(Transform3D(b, c), Vector3(L, 0.02, zb - z - 0.08), "glass_dirty", "none", false)
			k.box_xf(Transform3D(b, c + Vector3(0, 0.04, 0) + Vector3(0, 0, (zb - z) * 0.5)), Vector3(L, 0.08, 0.08), "metal_painted_rust", "none", false)
		z = zb
	# cumeeira e terças
	k.box(Vector3(xm - 0.1, base + rise - 0.05, AZ0), Vector3(xm + 0.1, base + rise + 0.12, AZ1), "metal_painted_rust", "none", false)
	for s in [-1.0, 1.0]:
		k.box_xf(Transform3D(Basis(Vector3.BACK, -s * ang), Vector3(xm + s * half * 0.5, base + rise * 0.5 + 0.05, (AZ0 + AZ1) * 0.5)), Vector3(0.08, 0.1, AZ1 - AZ0), "metal_painted_rust", "none", false)
	# oitões envidraçados nas pontas
	for zz in [AZ0, AZ1]:
		k.tri("glass_dirty", Vector3(AX0, base, zz), Vector3(AX1, base, zz), Vector3(xm, base + rise, zz), Vector3(0, 0, -1 if zz == AZ0 else 1))
	# colisão grosseira do telhado de vidro (impede cair no átrio andando pelo telhado)
	k.add_collider(Transform3D(Basis(), Vector3(xm, base + 0.5, (AZ0 + AZ1) * 0.5)), Vector3(AX1 - AX0, 0.2, AZ1 - AZ0), "metal")
	# vidro quebrado no telhado e no saguão
	k.debris(Vector3(xm, F0, 27.0), 5.0, int(40 + broken * 6), "glass", 0.1)
	await step()


# ======================================================================= porão

func _basement(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "int_base"
	k.grime = true
	var y := BS
	k.floor_y = y
	var top := F0 - 0.3
	# pilares
	for px in [46.0, 52.0, 58.0, 64.0, 70.0]:
		for pz in [18.0, 24.0, 30.0, 36.0]:
			if Rect2(44.0, 19.5, 12.0, 13.0).has_point(Vector2(px, pz)):
				continue
			k.box(Vector3(px - 0.35, y, pz - 0.35), Vector3(px + 0.35, top, pz + 0.35), "concrete_wall", "concrete")
			k.box(Vector3(px - 0.36, y, pz - 0.36), Vector3(px + 0.36, y + 1.2, pz + 0.36), "plaster_blue", "none", false, 0.8)
	await step()
	# canos e eletrodutos no teto
	for pz in [16.0, 22.5, 28.0, 33.5, 39.0]:
		k.box(Vector3(X0 + 0.6, top - 0.38, pz - 0.09), Vector3(X1 - 0.6, top - 0.2, pz + 0.09), "rust", "none", false)
		k.box(Vector3(X0 + 0.6, top - 0.15, pz + 0.3), Vector3(X1 - 0.6, top - 0.1, pz + 0.35), "metal_plate", "none", false)
	for px2 in [49.0, 61.0, 73.0]:
		k.box(Vector3(px2 - 0.06, top - 0.1, Z0 + 0.6), Vector3(px2 + 0.06, top - 0.02, Z1 - 0.6), "metal_plate", "none", false)
	k.box(Vector3(X0 + 0.7, top - 0.9, 13.0), Vector3(X1 - 0.7, top - 0.5, 13.6), "metal_plate", "none", false)   # duto
	await step()
	# COFRE 2: sala de paredes grossas com porta de cofre (volante) e caixas de depósito
	var vx0 := 44.0
	var vz0 := 19.5
	var vx1 := 56.0
	var vz1 := 32.5
	k.wall(Vector2(vx0, vz0), Vector2(vx1, vz0), y, top - y, 0.6, "concrete_wall", [{a = 5.4, w = 1.3, b = 0.0, h = 2.15, kind = "hole"}])
	k.wall(Vector2(vx0, vz1), Vector2(vx1, vz1), y, top - y, 0.6, "concrete_wall")
	k.wall(Vector2(vx0, vz0), Vector2(vx0, vz1), y, top - y, 0.6, "concrete_wall")
	k.wall(Vector2(vx1, vz0), Vector2(vx1, vz1), y, top - y, 0.6, "concrete_wall", [{a = 4.0, w = 1.2, b = 0.0, h = 2.1, kind = "hole"}])
	# moldura de aço da porta do cofre
	k.box(Vector3(vx0 + 5.2, y, vz0 - 0.4), Vector3(vx0 + 5.4, y + 2.35, vz0 - 0.3), "metal_plate", "none", false)
	k.box(Vector3(vx0 + 6.7, y, vz0 - 0.4), Vector3(vx0 + 6.9, y + 2.35, vz0 - 0.3), "metal_plate", "none", false)
	k.box(Vector3(vx0 + 5.2, y + 2.15, vz0 - 0.4), Vector3(vx0 + 6.9, y + 2.35, vz0 - 0.3), "metal_plate", "none", false)
	var vault := Door.new().setup("arcade_cofre2", 1.3, 2.15, {style = "metal", leaf_mat = "metal_plate", thickness = 0.4, swing = -1.0,
		locked_key = "chave_cofre_arcade", label_name = "porta do cofre"})
	vault.position = Vector3(vx0 + 5.4, y, vz0 - 0.1)
	add_child(vault)
	label("AMERITRUST  •  VAULT 2", Vector3(vx0 + 6.05, y + 2.6, vz0 - 0.42), PI, 42, Color(0.6, 0.55, 0.4), 0.006)
	# porta de grade do outro lado (fechada) — gaiola de acesso
	var gate := Door.new().setup("arcade_cofre2_grade", 1.2, 2.1, {style = "glass", leaf_mat = "rust", swing = 1.0, locked_key = "nunca"})
	gate.position = Vector3(vx1, y, vz0 + 4.0)
	gate.rotation.y = -PI * 0.5
	add_child(gate)
	# estantes de caixas de depósito (paredes norte e sul do cofre)
	for wall_z in [vz0 + 0.35, vz1 - 0.35]:
		var nz: float = 1.0 if wall_z < 26.0 else -1.0
		# estante norte tem um vão na frente da porta do cofre (x vx0+5.4..6.7)
		var gap0 := vx0 + 5.0 if wall_z < 26.0 else 999.0
		var gap1 := vx0 + 7.1 if wall_z < 26.0 else 999.0
		if gap0 < 900.0:
			k.box(Vector3(vx0 + 0.4, y, wall_z - 0.25), Vector3(gap0, y + 2.4, wall_z + 0.25), "metal_plate", "metal")
			k.box(Vector3(gap1, y, wall_z - 0.25), Vector3(vx1 - 0.4, y + 2.4, wall_z + 0.25), "metal_plate", "metal")
		else:
			k.box(Vector3(vx0 + 0.4, y, wall_z - 0.25), Vector3(vx1 - 0.4, y + 2.4, wall_z + 0.25), "metal_plate", "metal")
		var bx := vx0 + 0.5
		while bx < vx1 - 0.6:
			if bx > gap0 - 0.4 and bx < gap1:
				bx += 0.42
				continue
			var by := y + 0.15
			while by < y + 2.3:
				var hh := 0.24 if rng.randf() < 0.8 else 0.5
				var open := rng.randf() < 0.12
				var face_z: float = wall_z + 0.25 * nz
				if open:
					k.box(Vector3(bx + 0.02, by + 0.02, face_z - 0.02 * nz), Vector3(bx + 0.4, by + hh - 0.02, face_z), "black", "none", false)
					k.box_xf(Transform3D(Basis(Vector3.UP, rng.randf_range(0.6, 1.4) * nz), Vector3(bx + 0.02, by + hh * 0.5, face_z + 0.2 * nz)), Vector3(0.4, hh - 0.04, 0.015), "metal_painted_rust", "", false)
				else:
					k.box(Vector3(bx + 0.02, by + 0.02, face_z), Vector3(bx + 0.4, by + hh - 0.02, face_z + 0.012 * nz), "metal_painted_rust", "none", false, rng.randf_range(0.7, 1.0))
				by += hh
			bx += 0.42
		await step()
	k.debris(Vector3(50.0, y, 26.0), 2.5, 80, "paint_white", 0.1)
	label("117", Vector3(52.31, y + 1.44, vz1 - 0.61), PI, 30, Color(0.8, 0.75, 0.55), 0.004)
	var caixa := Pickup.new().setup("arcade_caixa_117", "Conteúdo da caixa 117", "", "",
		"Dentro da caixa de depósito 117 (a mesma numeração da caixa do Banco Van Blarcom): uma única fotografia.\nO corredor do 3º pavimento do banco, visto do fundo. Ao final do corredor, de pé, alguém segurando uma lanterna.\nNo verso: a data de hoje.")
	caixa.position = Vector3(52.1, y + 0.01, vz1 - 1.3)
	add_child(caixa)
	add_photo_target("arcade_cofre", "Cofre 2", "Paredes de caixas de depósito, várias arrombadas. A porta do cofre ainda tem o volante.", Vector3(50.0, y + 1.2, 26.0), 3.0)
	add_anomaly("figure", Vector3(46.0, y, 30.5))
	await step()
	# GAIOLAS gradeadas (depósito)
	var cx0 := 60.0
	var cz0 := 21.0
	for c in 3:
		var gx := cx0 + c * 4.0
		var zz := cz0
		while zz < cz0 + 8.0:
			k.box(Vector3(gx - 0.015, y, zz), Vector3(gx + 0.015, top - 0.4, zz + 0.03), "rust", "none", false)
			zz += 0.14
		k.add_collider(Transform3D(Basis(), Vector3(gx, (y + top - 0.4) * 0.5, cz0 + 4.0)), Vector3(0.05, top - 0.4 - y, 8.0), "metal")
	var xx := cx0
	while xx < cx0 + 8.0:
		if not (fmod(xx - cx0, 4.0) > 1.4 and fmod(xx - cx0, 4.0) < 2.6):
			k.box(Vector3(xx, y, cz0 - 0.015), Vector3(xx + 0.03, top - 0.4, cz0 + 0.015), "rust", "none", false)
		xx += 0.14
	k.box(Vector3(cx0, top - 0.45, cz0 - 0.04), Vector3(cx0 + 8.0, top - 0.4, cz0 + 8.0), "rust", "none", false)
	k.add_collider(Transform3D(Basis(), Vector3(cx0 + 0.7, (y + top - 0.4) * 0.5, cz0)), Vector3(1.4, top - 0.4 - y, 0.05), "metal")
	k.add_collider(Transform3D(Basis(), Vector3(cx0 + 4.0, (y + top - 0.4) * 0.5, cz0)), Vector3(1.4, top - 0.4 - y, 0.05), "metal")
	k.add_collider(Transform3D(Basis(), Vector3(cx0 + 7.3, (y + top - 0.4) * 0.5, cz0)), Vector3(1.4, top - 0.4 - y, 0.05), "metal")
	Props.spawn(self, "worn_metal_rack", Vector3(61.8, y, 26.0), 0.0, 1.0, true, "metal")
	Props.spawn(self, "wooden_crate_01", Vector3(65.6, y, 24.0), 0.3, 1.0, true)
	Props.spawn(self, "Barrel_01", Vector3(66.3, y, 27.5), 0.0, 1.0, true, "metal")
	Props.spawn(self, "cardboard_box_01", Vector3(62.5, y, 22.3), 1.0, 1.0, true)
	await step()
	# sala de máquinas / quadros elétricos (parede azul-acinzentada)
	k.wall(Vector2(68.0, Z0 + 0.45), Vector2(68.0, 19.0), y, top - y, 0.2, "plaster_blue", [{a = 3.0, w = 1.0, b = 0.0, h = 2.1, kind = "door", trim = "metal_grey_door"}])
	k.wall(Vector2(68.0, 19.0), Vector2(X1 - 0.45, 19.0), y, top - y, 0.2, "plaster_blue")
	for i in 4:
		Props.spawn(self, "power_box_01", Vector3(70.0 + i * 1.6, y + 1.3, Z0 + 0.62), 0.0, 1.0, false)
	Urban.prism(k, Vector3(75.5, y, 16.0), 1.0, 2.6, "metal_painted_rust", 8)
	k.box(Vector3(75.4, y + 2.6, 15.9), Vector3(75.6, top, 16.1), "rust", "none", false)
	# luz de corrente que funciona (alguém ligou num gerador)
	add_pull_light("arcade_porao_luz", Vector3(72.0, top, 22.5), 1.8, 9.0, false)
	Props.spawn(self, "plastic_bottle_gallon", Vector3(73.0, y, 21.0), 0.0, 1.0, false)
	Props.spawn(self, "vintage_flashlight", Vector3(71.4, y + 0.01, 21.6), 0.8, 1.0, false)
	_batteries("pilhas_arcade_gerador", Vector3(72.0, y + 0.01, 21.1))
	k.box(Vector3(69.0, y, 20.4), Vector3(70.4, y + 0.6, 21.2), "metal_painted_rust", "metal")   # gerador
	# placa da referência: "Watch your step"
	label("WATCH YOUR STEP", Vector3(78.9, y + 2.2, 25.5), -PI * 0.5, 40, Color(0.85, 0.75, 0.2), 0.006)
	# sujeira geral
	for i in 26:
		var pp := Vector3(rng.randf_range(X0 + 1, X1 - 1), y, rng.randf_range(Z0 + 1, Z1 - 1))
		if Rect2(44.0, 19.5, 12.0, 13.0).has_point(Vector2(pp.x, pp.z)):
			continue
		k.debris(pp, 0.8, 20, "plaster_damaged" if rng.randf() < 0.5 else "concrete_damaged", 0.16)
		if i % 3 == 0:
			k.decal(pp + Vector3(0, 0.01, 0), Vector3.UP, Vector2(2.5, 2.5), "decal_water_stain", 0.3, Color(0.35, 0.35, 0.38))
	for i in 3:
		Props.spawn(self, "street_rat", Vector3(rng.randf_range(58, 78), y, rng.randf_range(30, 41)), rng.randf() * TAU, 1.0, false)
	add_anomaly("figure", Vector3(60.0, y, 38.0))
	add_photo_target("arcade_porao", "Porão do Arcade", "Pilares azul-acinzentados, canos e eletrodutos por todo o teto. Silêncio absoluto.", Vector3(58.0, y + 1.5, 36.0), 4.0)
	await step()


# ======================================================================= escada externa (entrada)

func _stairwell(k: BuildKit) -> void:
	k.group = "ext"
	k.grime = true
	k.floor_y = BS
	var x0 := 80.0
	var x1 := 83.5
	var z0 := 19.6
	var z1 := 32.2
	# poço de tijolo
	k.box(Vector3(x0, BS - 0.3, z0), Vector3(x1, BS, z1), "concrete_damaged", "concrete")
	k.wall(Vector2(x1 - 0.15, z0), Vector2(x1 - 0.15, z1), BS, 0.1 - BS + 0.9, 0.3, "brick_red")
	k.wall(Vector2(x0, z0 + 0.15), Vector2(x1, z0 + 0.15), BS, 0.1 - BS + 0.9, 0.3, "brick_red")
	k.wall(Vector2(x0, z1 - 0.15), Vector2(x1, z1 - 0.15), BS, 0.1 - BS, 0.3, "brick_red")
	k.box(Vector3(x1 - 0.35, 1.0, z0), Vector3(x1 + 0.05, 1.1, z1), "stone_trim", "none", false)
	k.box(Vector3(x0, 1.0, z0 - 0.05), Vector3(x1, 1.1, z0 + 0.35), "stone_trim", "none", false)
	# escada: desce de z1 (rua) até o patamar em z0
	k.stairs(Vector3(81.7, BS, 22.2), Vector3.BACK, 3.0, 0.1 - BS, 9.6, "concrete_damaged", "brick_red", "")
	k.wall_handrail(Vector3(x0 + 0.05, BS + 0.9, 22.2), Vector3(x0 + 0.05, 1.0, 31.8), "rust")
	k.wall_handrail(Vector3(x1 - 0.32, BS + 0.9, 22.2), Vector3(x1 - 0.32, 1.0, 31.8), "rust")
	# folhas e lixo acumulados no fundo do poço
	k.decal(Vector3(81.7, BS + 0.01, 21.0), Vector3.UP, Vector2(3.0, 2.6), "decal_leaves", 0.3)
	k.debris(Vector3(81.5, BS, 20.6), 1.0, 40, "forest_ground", 0.12)
	Props.spawn(self, "trashbag", Vector3(82.8, BS, 20.3), 0.5, 1.0, false)
	Urban.scatter(self, "weed_plant_02", Rect2(80.2, 20.0, 3.0, 1.6), 4, BS, 0.4, 0.8, [], 30.0, false, k.rng)
	k.decal(Vector3(x1 - 0.31, BS + 1.5, 24.0), Vector3(-1, 0, 0), Vector2(2.5, 1.8), "decal_graffiti_1", 0.4)
	# porta de metal do porão
	var d := Door.new().setup("arcade_porao_externa", 1.0, 2.08, {style = "metal", leaf_mat = "metal_grey_door", swing = 1.0, start_open = 0.25})
	d.position = Vector3(X1 - 0.3, BS, 20.3)
	d.rotation.y = -PI * 0.5
	add_child(d)
	add_photo_target("arcade_escada_externa", "A escada do porão", "A única entrada aberta do Arcade: uma escada de tijolo descendo até uma porta de metal.", Vector3(81.7, BS + 1.5, 24.0), 2.5)
	# a parede de fundação leste tem um vão de porta em z 20.3..21.3 (ver _structure)
	await step()


# ======================================================================= zonas

func _zones() -> void:
	add_zone("Arcade — átrio", Vector3(AX0 + 0.1, F0 - 0.1, AZ0 + 0.1), Vector3(AX1 - 0.1, RF + 2.8, AZ1 - 0.1), "room", 0.9,
		"loc_arcade", "The Arcade: galeria comercial de 1890 com átrio e claraboia. Fechada há mais de vinte anos.")
	add_zone("Arcade — lojas (oeste)", Vector3(X0 + 0.5, F0 - 0.1, Z0 + 0.5), Vector3(AX0, LV[1] - 0.35, Z1 - 0.5), "room", 0.35)
	add_zone("Arcade — lojas (leste)", Vector3(AX1, F0 - 0.1, Z0 + 0.5), Vector3(X1 - 0.5, LV[1] - 0.35, CORE.position.y), "room", 0.35)
	add_zone("Arcade — vestíbulo", Vector3(AX0, F0 - 0.1, Z0 + 0.3), Vector3(AX1, LV[1] - 0.35, AZ0), "room", 0.3)
	for i in [1, 2, 3]:
		var y0: float = LV[i]
		var y1: float = (LV[i + 1] if i < 3 else RF + 0.4) - 0.35
		add_zone("Arcade — %dº pavimento (oeste)" % (i + 1), Vector3(X0 + 0.5, y0, Z0 + 0.5), Vector3(AX0, y1, Z1 - 0.5), "room", 0.4)
		add_zone("Arcade — %dº pavimento (leste)" % (i + 1), Vector3(AX1, y0, Z0 + 0.5), Vector3(CORE.position.x, y1, Z1 - 0.5), "room", 0.4)
		add_zone("Arcade — galeria %dº" % (i + 1), Vector3(AX0, y0, Z0 + 0.5), Vector3(AX1, y1, AZ0), "room", 0.6)
		add_zone("Arcade — galeria %dº (fundos)" % (i + 1), Vector3(AX0, y0, AZ1), Vector3(AX1, y1, Z1 - 0.5), "room", 0.6)
	add_zone("Arcade — escada vermelha", Vector3(CORE.position.x, BS - 0.1, CORE.position.y), Vector3(CORE.end.x - 0.1, RF + 3.0, CORE.end.y - 0.1), "room", 0.0)
	add_zone("Arcade — porão", Vector3(X0 + 0.6, BS - 0.1, Z0 + 0.6), Vector3(CORE.position.x, F0 - 0.3, Z1 - 0.6), "basement", 0.0,
		"loc_arcade_porao", "O porão do Arcade: cofres do antigo banco Ameritrust, gaiolas de depósito e casas de máquinas.")
