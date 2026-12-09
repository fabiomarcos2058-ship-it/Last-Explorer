extends StreetSector
## Avenida Superior (oeste): entorno do Banco Van Blarcom — beco de blocos de concreto nos fundos,
## posto de gasolina abandonado e fileira de lojas fechadas.


func _build() -> void:
	x0 = -160.0
	x1 = -20.0
	seed_value = 101
	await street_build()
	var k := kit
	var rng := k.rng

	# ---- beco atrás do banco (video 1, 02:24): cascalho, muro de blocos, cerca
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.1
	k.box(Vector3(-64, 0.0, 32.2), Vector3(-24, 0.13, 36.0), "gravel", "gravel")
	k.wall(Vector2(-64, 36.4), Vector2(-24, 36.4), 0.1, 2.5, 0.22, "cinderblock")
	k.box(Vector3(-64, 2.6, 36.25), Vector3(-24, 2.68, 36.55), "concrete_wall", "none", false)
	k.decal(Vector3(-52, 1.2, 36.25), Vector3(0, 0, -1), Vector2(3.0, 2.0), "decal_graffiti_0", 0.5)
	k.decal(Vector3(-33, 1.4, 36.25), Vector3(0, 0, -1), Vector2(2.4, 1.8), "decal_graffiti_2", 0.5)
	k.decal(Vector3(-44, 1.0, 36.25), Vector3(0, 0, -1), Vector2(4.0, 2.4), "decal_grime", 0.5)
	# alambrado do beco: afastado da parede leste do banco (x -38), senão aparecia por dentro do prédio
	fence(Vector3(-36.6, 0.1, 10.6), Vector3(-36.6, 0.1, 31.5))
	fence(Vector3(-36.6, 0.1, 10.6), Vector3(-22, 0.1, 10.6))
	await step()

	# ---- posto de gasolina abandonado
	var gx0 := -100.0
	var gz0 := 13.0
	k.slab(gx0, gz0, gx0 + 26.0, gz0 + 20.0, 0.16, 0.2, "concrete_damaged", "concrete_damaged", [], "concrete")
	# marquise
	for cx in [gx0 + 5.0, gx0 + 15.0]:
		for cz in [gz0 + 3.0, gz0 + 9.0]:
			Urban.prism(k, Vector3(cx, 0.16, cz), 0.22, 5.0, "metal_painted_rust", 4)
	k.box(Vector3(gx0 + 2.0, 5.1, gz0 + 0.5), Vector3(gx0 + 18.0, 5.8, gz0 + 11.5), "metal_plate", "metal")
	k.box(Vector3(gx0 + 1.9, 5.3, gz0 + 0.4), Vector3(gx0 + 18.1, 5.85, gz0 + 0.5), "metal_red", "none", false)
	k.box(Vector3(gx0 + 1.9, 5.3, gz0 + 11.5), Vector3(gx0 + 18.1, 5.85, gz0 + 11.6), "metal_red", "none", false)
	for ix in [gx0 + 5.0, gx0 + 15.0]:
		k.box(Vector3(ix - 1.8, 0.16, gz0 + 5.5), Vector3(ix + 1.8, 0.35, gz0 + 6.5), "concrete_wall", "concrete")
		k.box(Vector3(ix - 0.35, 0.35, gz0 + 5.75), Vector3(ix + 0.35, 1.7, gz0 + 6.25), "metal_painted_rust", "metal")
	# quiosque (acessível)
	var kx := gx0 + 19.0
	var kz := gz0 + 12.0
	k.floor_y = 0.36
	k.slab(kx, kz, kx + 6.0, kz + 5.0, 0.36, 0.2, "tile_floor", "tile_floor", [], "concrete")
	k.wall(Vector2(kx, kz), Vector2(kx + 6.0, kz), 0.36, 3.2, 0.25, "brick_painted", [
		{a = 0.6, w = 2.4, b = 0.9, h = 1.6, kind = "window", style = "broken", out_sign = -1.0},
		{a = 4.0, w = 1.0, b = 0.0, h = 2.1, kind = "door"}])
	k.wall(Vector2(kx, kz + 5.0), Vector2(kx + 6.0, kz + 5.0), 0.36, 3.2, 0.25, "brick_painted")
	k.wall(Vector2(kx, kz), Vector2(kx, kz + 5.0), 0.36, 3.2, 0.25, "brick_painted")
	k.wall(Vector2(kx + 6.0, kz), Vector2(kx + 6.0, kz + 5.0), 0.36, 3.2, 0.25, "brick_painted", [
		{a = 1.5, w = 1.6, b = 1.0, h = 1.2, kind = "window", style = "boarded", out_sign = -1.0}])
	k.slab(kx - 0.3, kz - 0.3, kx + 6.3, kz + 5.3, 3.75, 0.2, "concrete_wall", "ceiling", [], "concrete")
	k.box(Vector3(kx + 0.3, 0.36, kz + 2.6), Vector3(kx + 3.5, 1.3, kz + 3.2), "wood_painted", "wood")
	k.debris(Vector3(kx + 3.0, 0.36, kz + 1.5), 2.0, 40)
	k.decal(Vector3(kx + 3.0, 0.37, kz + 2.5), Vector3.UP, Vector2(3.5, 3.5), "decal_floor_dirt", 0.4)
	add_zone("Posto abandonado", Vector3(kx + 0.15, 0.3, kz + 0.15), Vector3(kx + 5.85, 3.6, kz + 4.85), "room", 0.4,
		"loc_posto", "Um quiosque de posto de gasolina, saqueado há anos. As bombas ainda estão no lugar.")
	Props.spawn(self, "CashRegister_01", Vector3(kx + 1.5, 1.3, kz + 2.9), PI, 1.0, true, "metal")
	Props.spawn(self, "metal_trash_can", Vector3(gx0 + 9.0, 0.16, gz0 + 6.0), 0.3, 1.0, true, "metal")
	label("GAS  •  DIESEL  •  SNACKS", Vector3(gx0 + 10.0, 5.55, gz0 + 0.38), 0.0, 96, Color(0.85, 0.82, 0.75), 0.008)
	await step()

	# ---- fileira de lojas fechadas (lado sul)
	var names := ["SUPERIOR MARKET", "CHECK CASHING", "COIN LAUNDRY", "FURNITURE & MORE"]
	var sx := -152.0
	for i in names.size():
		var w := rng.randf_range(10.0, 14.0)
		storefront(sx, sx + w, -12.0, 12.0, names[i], ["brick_red", "brick_old", "brick_buff", "brick_red"][i])
		sx += w + rng.randf_range(0.0, 3.0)
		await step()

	# fim da rua (oeste): barreiras
	for z in [-4.0, 0.0, 4.0]:
		Props.spawn(self, "concrete_road_barrier", Vector3(-158.0, 0.0, z), PI * 0.5, 1.0, true, "concrete")
	label("ROAD CLOSED", Vector3(-157.6, 1.3, 0.0), PI * 0.5, 72, Color(0.9, 0.9, 0.9), 0.01)

	add_photo_target("posto", "Posto abandonado", "As bombas do posto continuam sob a marquise enferrujada.", Vector3(gx0 + 10.0, 1.5, gz0 + 6.0), 3.0)
	await street_dress([Rect2(gx0, gz0, 26.0, 20.0), Rect2(-64, 32, 40, 5), Rect2(-160, -40, 70, 30)])
	k.finalize()
