extends StreetSector
## Avenida Superior (centro): entre o banco e o Edifício Arcade.
## Referência (vídeo "Terrifying Encounter In Dangerous Area of Cleveland"): placa
## "STUDENTS PARK IN AMERITRUST LOT ACROSS THE STREET ON SUPERIOR ONLY", estacionamento vazio
## com faixas apagadas, postes altos, ponto de ônibus e esquina com loja queimada.

const LOT := Rect2(46.0, -38.0, 50.0, 26.0)       # estacionamento Ameritrust (lado sul)
const HOUSES := Rect2(0.0, -40.0, 42.0, 30.0)     # área do setor "casas"
const CORNER := Rect2(-14.0, 12.0, 16.0, 14.0)    # loja queimada


func _build() -> void:
	x0 = -20.0
	x1 = 100.0
	seed_value = 202
	await street_build()
	var k := kit
	var rng := k.rng

	# ---- estacionamento Ameritrust
	k.group = "ext"
	k.grime = false
	k.slab(LOT.position.x, LOT.position.y, LOT.end.x, LOT.end.y, 0.13, 0.2, "asphalt", "asphalt", [], "gravel")
	# vagas (faixas brancas apagadas), duas fileiras
	for row in [[-34.5, -29.5], [-21.0, -16.0]]:
		var sx := LOT.position.x + 2.0
		while sx < LOT.end.x - 2.0:
			if rng.randf() > 0.2:
				k.box(Vector3(sx - 0.06, 0.13, row[0]), Vector3(sx + 0.06, 0.136, row[1]), "paint_white", "none", false, rng.randf_range(0.5, 0.9))
			sx += 2.7
	# rachaduras com mato no asfalto
	await step()
	var fd: float = float(Settings.get_v("foliage_density", 0.6))
	for i in 6:
		var a := Rect2(rng.randf_range(LOT.position.x + 2, LOT.end.x - 8), rng.randf_range(LOT.position.y + 2, LOT.end.y - 3), rng.randf_range(3, 8), 0.4)
		Urban.scatter(self, "grass_medium_02", a, int(30 * fd), 0.13, 0.4, 0.8, [], 35.0, false, rng)
	# meio-fio e blocos de parada
	for i in 10:
		var bx := LOT.position.x + 3.0 + i * 4.6
		if rng.randf() < 0.75:
			k.box_xf(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(bx, 0.2, -36.2)), Vector3(1.8, 0.14, 0.25), "concrete_wall", "concrete", true, 0.8)
	# postes altos do estacionamento (apagados de dia, um aceso à noite)
	for px in [LOT.position.x + 12.0, LOT.position.x + 37.0]:
		Urban.street_light(self, k, Vector3(px, 0.13, -25.5), PI * 0.5, "on" if px < LOT.position.x + 20 else "off", true)
	# cabine do guarda (fechada)
	var bxp := Vector3(LOT.position.x + 2.0, 0.13, -13.5)
	k.grime = true
	k.floor_y = 0.13
	k.wall(Vector2(bxp.x, bxp.z), Vector2(bxp.x + 2.4, bxp.z), 0.13, 2.5, 0.12, "metal_painted_rust", [{a = 0.4, w = 1.4, b = 1.0, h = 0.9, kind = "window", style = "dirty", out_sign = 1.0}])
	k.wall(Vector2(bxp.x, bxp.z - 2.0), Vector2(bxp.x + 2.4, bxp.z - 2.0), 0.13, 2.5, 0.12, "metal_painted_rust")
	k.wall(Vector2(bxp.x, bxp.z), Vector2(bxp.x, bxp.z - 2.0), 0.13, 2.5, 0.12, "metal_painted_rust")
	k.wall(Vector2(bxp.x + 2.4, bxp.z), Vector2(bxp.x + 2.4, bxp.z - 2.0), 0.13, 2.5, 0.12, "metal_painted_rust", [{a = 0.5, w = 0.8, b = 0.0, h = 2.0, kind = "hole"}])
	k.box(Vector3(bxp.x - 0.15, 2.63, bxp.z - 2.15), Vector3(bxp.x + 2.55, 2.75, bxp.z + 0.15), "metal_plate", "metal")
	k.box(Vector3(bxp.x + 0.2, 0.13, bxp.z - 0.6), Vector3(bxp.x + 2.2, 1.0, bxp.z - 0.1), "wood_painted", "wood")
	var guard_note := Pickup.new().setup("estac_recibo", "Recibo do estacionamento", "", "",
		"AMERITRUST PARKING — RECIBO Nº 004117\nEntrada: 02:58   Saída: —\nPlaca: ilegível.\nNo verso, a lápis: 'o carro do canto ainda está lá. ninguém veio buscar. faz 3 semanas.'")
	guard_note.position = Vector3(bxp.x + 1.2, 1.01, bxp.z - 0.35)
	add_child(guard_note)
	add_zone("Cabine do estacionamento", Vector3(bxp.x + 0.05, 0.1, bxp.z - 1.95), Vector3(bxp.x + 2.35, 2.6, bxp.z - 0.05), "room", 0.6)
	# carro coberto esquecido no canto
	Props.spawn(self, "covered_car", Vector3(LOT.end.x - 4.0, 0.13, -33.0), 0.15, 1.0, true, "metal")
	add_photo_target("estac_carro", "O carro do canto", "Um carro coberto por uma lona, sozinho no estacionamento Ameritrust.", Vector3(LOT.end.x - 4.0, 0.9, -33.0), 2.5)
	# placa Ameritrust (grande, em poste)
	Urban.prism(k, Vector3(LOT.position.x + 26.0, 0.13, -12.5), 0.09, 6.2, "metal_painted_rust", 6)
	k.box(Vector3(LOT.position.x + 23.2, 4.6, -12.62), Vector3(LOT.position.x + 28.8, 6.3, -12.38), "metal_plate", "none", false)
	label("AMERITRUST\nPARKING", Vector3(LOT.position.x + 26.0, 5.45, -12.36), 0.0, 120, Color(0.55, 0.12, 0.1), 0.009)
	# cerca alambrado em volta (com abertura na entrada)
	fence(Vector3(LOT.position.x, 0.13, LOT.position.y), Vector3(LOT.end.x, 0.13, LOT.position.y))
	fence(Vector3(LOT.end.x, 0.13, LOT.position.y), Vector3(LOT.end.x, 0.13, -11.0))
	fence(Vector3(LOT.position.x, 0.13, LOT.position.y), Vector3(LOT.position.x, 0.13, -17.0))
	await step()

	# ---- a placa do vídeo: lado norte, em frente ao Arcade, apontando para o estacionamento
	var sp := Vector3(36.5, 0.15, 9.2)
	Urban.prism(k, sp, 0.04, 2.7, "rail_steel", 4)
	k.box(sp + Vector3(-0.62, 1.75, -0.03), sp + Vector3(0.62, 2.65, -0.01), "paint_white", "none", false)
	label("STUDENTS PARK IN\nAMERITRUST LOT\nACROSS THE STREET\nON SUPERIOR ONLY", sp + Vector3(0, 2.2, -0.035), PI, 34, Color(0.08, 0.08, 0.09), 0.0042)
	add_photo_target("placa_ameritrust", "A placa dos estudantes", "\"Students park in Ameritrust lot across the street on Superior only.\" A placa sobreviveu a todo o resto.", sp + Vector3(0, 2.2, 0), 1.5)

	# ---- ponto de ônibus (lado sul, perto do estacionamento)
	var bs := Vector3(44.0, 0.15, -8.6)
	for xx in [-1.6, 1.6]:
		k.box(bs + Vector3(xx - 0.05, 0, -0.9), bs + Vector3(xx + 0.05, 2.4, -0.8), "rail_steel", "metal")
		k.box(bs + Vector3(xx - 0.05, 0, 0.6), bs + Vector3(xx + 0.05, 2.4, 0.7), "rail_steel", "metal")
	k.box(bs + Vector3(-1.75, 2.4, -1.0), bs + Vector3(1.75, 2.5, 0.8), "metal_plate", "metal")
	k.box(bs + Vector3(-1.6, 0.3, -0.88), bs + Vector3(1.6, 2.3, -0.84), "glass_dirty", "metal")
	k.box(bs + Vector3(-1.2, 0.45, -0.75), bs + Vector3(1.2, 0.5, -0.4), "wood_painted", "wood")
	k.decal(bs + Vector3(0.3, 1.3, -0.8), Vector3(0, 0, 1), Vector2(1.6, 1.2), "decal_graffiti_1", 0.3)
	label("BUS  •  ROUTE 3", bs + Vector3(0, 2.62, 0.81), PI, 48, Color(0.85, 0.85, 0.8), 0.006)
	Props.spawn(self, "metal_trash_can", bs + Vector3(2.4, 0, -0.4), 0.3, 1.0, true, "metal")
	await step()

	# ---- esquina noroeste: loja térrea queimada (aberta, dá para entrar)
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.12
	var cx0 := CORNER.position.x
	var cz0 := CORNER.position.y
	var cx1 := CORNER.end.x
	var cz1 := CORNER.end.y
	k.slab(cx0, cz0, cx1, cz1, 0.12, 0.2, "concrete_damaged", "concrete_damaged", [], "concrete")
	k.wall(Vector2(cx0, cz0), Vector2(cx1, cz0), 0.12, 4.0, 0.3, "brick_old", [
		{a = 1.0, w = 3.2, b = 0.7, h = 2.2, kind = "window", style = "empty", out_sign = -1.0},
		{a = 6.0, w = 1.4, b = 0.0, h = 2.4, kind = "hole"},
		{a = 9.5, w = 3.2, b = 0.7, h = 2.2, kind = "window", style = "boarded", out_sign = -1.0}])
	k.wall(Vector2(cx0, cz1), Vector2(cx1, cz1), 0.12, 4.0, 0.3, "brick_old", [{a = 11.0, w = 1.0, b = 0.0, h = 2.1, kind = "door"}])
	k.wall(Vector2(cx0, cz0), Vector2(cx0, cz1), 0.12, 4.0, 0.3, "brick_old", [{a = 5.0, w = 1.2, b = 1.2, h = 1.4, kind = "window", style = "broken", out_sign = -1.0}])
	k.wall(Vector2(cx1, cz0), Vector2(cx1, cz1), 0.12, 2.6 + rng.randf_range(0, 0.6), 0.3, "brick_old")   # parede parcialmente desabada
	# teto queimado: só vigas e metade da laje
	k.slab(cx0, cz0 + 7.0, cx1, cz1, 4.3, 0.25, "roof_shingle", "black", [Rect2(cx0 + 6.0, cz0 + 8.0, 4.0, 3.5)], "concrete")
	for bx in range(int(cx0) + 1, int(cx1), 2):
		k.box(Vector3(bx - 0.08, 3.9, cz0 + 0.2), Vector3(bx + 0.08, 4.1, cz0 + 7.0), "black", "none", false)
	k.debris(Vector3(cx0 + 7.0, 0.12, cz0 + 4.0), 4.0, 260, "black", 0.3)
	k.debris(Vector3(cx0 + 3.0, 0.12, cz0 + 10.0), 2.5, 90, "brick_old", 0.25)
	for i in 6:
		k.decal(Vector3(rng.randf_range(cx0 + 1, cx1 - 1), rng.randf_range(1.0, 3.2), cz0 + 0.18), Vector3(0, 0, 1), Vector2(2.5, 2.5), "decal_grime", 0.4, Color(0.2, 0.18, 0.16))
	k.box(Vector3(cx0 + 0.5, 0.12, cz0 + 9.0), Vector3(cx0 + 4.5, 1.0, cz0 + 9.7), "black", "wood")
	Props.spawn(self, "steel_frame_shelves_01", Vector3(cx0 + 12.0, 0.12, cz1 - 0.8), 0.0, 1.0, true, "metal")
	Props.spawn(self, "old_tyre", Vector3(cx0 + 9.0, 0.12, cz0 + 5.0), 0.4, 1.0, true)
	label("SUPERIOR  DELI & GROCERY", Vector3((cx0 + cx1) * 0.5, 3.6, cz0 - 0.16), 0.0, 64, Color(0.1, 0.09, 0.08), 0.01)
	add_zone("Mercearia queimada", Vector3(cx0 + 0.2, 0.05, cz0 + 0.2), Vector3(cx1 - 0.2, 4.2, cz1 - 0.2), "room", 0.7,
		"loc_mercearia", "Uma mercearia de esquina destruída por um incêndio. Metade do telhado não existe mais.")
	add_anomaly("figure", Vector3(cx0 + 13.5, 0.12, cz1 - 2.0))
	await step()

	# ---- lojas fechadas entre a esquina e o Arcade (lado norte)
	storefront(4.0, 16.0, 12.0, 11.0, "PAWN  •  GOLD  •  CASH", "brick_buff")
	await step()
	storefront(18.0, 30.0, 12.0, 11.0, "", "brick_painted")
	await step()
	# terreno com cerca entre a loja e o Arcade
	fence(Vector3(31.0, 0.1, 10.7), Vector3(39.5, 0.1, 10.7))
	# cabos de telefone e uma câmera de segurança velha num poste
	Props.spawn(self, "security_camera_01", Vector3(30.2, 4.2, 12.3), PI, 1.0, false)

	await street_dress([LOT.grow(0.5), HOUSES, CORNER.grow(0.5), Rect2(4, 12, 26, 11), Rect2(42, -10, 5, 3)])
	k.finalize()
