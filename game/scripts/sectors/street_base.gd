class_name StreetSector
extends Sector
## Trecho da Avenida Superior: pista, meio-fio, calçadas rachadas, terrenos baldios com mato,
## postes com fiação, iluminação pública (parte quebrada), cercas, lixo e carros abandonados.
## Subclasses definem x0/x1 e chamam street_build() + seus próprios marcos.

const MODELS := [
	"grass_medium_01", "grass_medium_02", "weed_plant_02", "nettle_plant", "dandelion_01",
	"shrub_01", "shrub_02", "shrub_03", "shrub_04", "custom:tree_small_02_opt",
	"modular_chainlink_fence", "fire_hydrant", "metal_trash_can", "trashbag", "old_tyre",
	"cardboard_box_01", "covered_car", "water_manhole_cover", "utility_box_01", "concrete_road_barrier",
	"plastic_crate_01", "street_rat", "dead_tree_trunk", "rusted_wheel_rim_01",
]

var x0: float = -20.0
var x1: float = 100.0
var seed_value: int = 1
var z_north: float = 45.0
var z_south: float = -40.0


func street_build() -> void:
	var k := new_kit(seed_value)
	k.group = "ext"
	k.grime = false
	var rng := k.rng
	var holes := []
	for r in WorldRegistry.FOOTPRINTS:
		holes.append(r)
	# pista
	k.slab(x0, -6.0, x1, 6.0, 0.0, 0.3, "asphalt", "asphalt", [], "gravel")
	# faixas: amarela dupla central, falhada
	var x := x0
	while x < x1:
		var L := minf(rng.randf_range(3.0, 9.0), x1 - x)
		if rng.randf() > 0.25:
			for zz in [-0.12, 0.12]:
				k.box(Vector3(x, 0.0, zz - 0.05), Vector3(x + L, 0.006, zz + 0.05), "paint_yellow", "none", false)
		x += L + rng.randf_range(0.0, 1.2)
	await step()
	# meio-fio e calçadas
	for side in [-1.0, 1.0]:
		var zc0: float = 6.0 * side
		k.box(Vector3(x0, -0.2, minf(zc0, zc0 + 0.25 * side)), Vector3(x1, 0.16, maxf(zc0, zc0 + 0.25 * side)), "stone_trim", "concrete")
		var zs0: float = 6.25 * side
		var zs1: float = 10.0 * side
		# placas de calçada de 1.5 m com pequenas variações de altura (rachaduras / desnível)
		var sx := x0
		while sx < x1:
			var w := minf(1.5, x1 - sx)
			var dy := rng.randf_range(-0.012, 0.012)
			var tint := rng.randf_range(0.82, 1.0)
			k.box(Vector3(sx + 0.008, -0.2, minf(zs0, zs1)), Vector3(sx + w - 0.008, 0.15 + dy, maxf(zs0, zs1)), "sidewalk", "concrete", true, tint)
			sx += w
		await step()
	# terrenos (norte e sul) com furos para prédios com porão
	k.slab(x0, 10.0, x1, z_north, 0.1, 0.4, "grass_ground", "grass_ground", holes, "grass")
	k.slab(x0, z_south, x1, -10.0, 0.1, 0.4, "grass_ground", "grass_ground", holes, "grass")
	# faixa de transição calçada/terreno (terra)
	k.box(Vector3(x0, -0.1, 10.0), Vector3(x1, 0.13, 10.35), "gravel", "gravel")
	k.box(Vector3(x0, -0.1, -10.35), Vector3(x1, 0.13, -10.0), "gravel", "gravel")
	await step()

	# postes de madeira com fiação (lado sul)
	var poles := []
	var px := x0 + 6.0
	while px < x1 - 2.0:
		# nunca na frente do caminho de entrada das casas (lado sul)
		for r in WorldRegistry.FOOTPRINTS:
			var fr := r as Rect2
			if fr.position.y < -20.0 and absf(px - (fr.position.x + fr.size.x * 0.5)) < 2.0:
				px = fr.position.x + fr.size.x * 0.5 + 2.5
		poles.append(Urban.utility_pole(k, Vector3(px, 0.15, -9.0), 0.0))
		px += rng.randf_range(32.0, 38.0)
	for i in poles.size() - 1:
		for j in 3:
			Urban.wire(k, poles[i][j], poles[i + 1][j], rng.randf_range(0.5, 0.9))
		# cabo de serviço cruzando a rua de vez em quando
		if rng.randf() < 0.35:
			Urban.wire(k, poles[i][1] + Vector3(0, -1.2, 0), Vector3(poles[i][1].x + 3.0, 6.5, 10.5), 0.6, 10, 0.02)
	await step()
	# iluminação pública (lado norte), alguns apagados / piscando
	var lx := x0 + 14.0
	while lx < x1 - 2.0:
		# fachada estreita (banco): o poste não pode ficar na frente das portas
		for fp in WorldRegistry.FOOTPRINTS:
			var fr2 := fp as Rect2
			if fr2.position.y >= 9.0 and fr2.position.y <= 11.0 and fr2.size.x < 20.0 and lx > fr2.position.x - 1.0 and lx < fr2.end.x + 1.0:
				lx = fr2.end.x + 1.5
		for ex in WorldRegistry.ENTRANCES_X:
			if absf(lx - float(ex)) < 3.5:
				lx = float(ex) + 4.0
		if lx >= x1 - 2.0:
			break
		var r := rng.randf()
		var state := "on" if r < 0.62 else ("off" if r < 0.88 else "flicker")
		Urban.street_light(self, k, Vector3(lx, 0.15, 8.8), 0.0, state, rng.randf() < 0.7)
		lx += rng.randf_range(28.0, 40.0)
	await step()


## Vegetação dos terrenos e detritos urbanos. avoid: Rect2 extras onde não espalhar.
func street_dress(avoid: Array = []) -> void:
	var rng := kit.rng
	var fd: float = float(Settings.get_v("foliage_density", 0.6))
	var av := avoid.duplicate()
	for r in WorldRegistry.FOOTPRINTS:
		av.append((r as Rect2).grow(0.5))
	var north := Rect2(x0, 10.5, x1 - x0, z_north - 10.5)
	var south := Rect2(x0, z_south, x1 - x0, -10.5 - z_south)
	var area_scale := (x1 - x0) / 120.0
	for area in [north, south]:
		Urban.scatter(self, "grass_medium_01", area, int(900 * fd * area_scale), 0.1, 0.8, 1.5, av, 55.0, false, rng)
		await step()
		Urban.scatter(self, "grass_medium_02", area, int(500 * fd * area_scale), 0.1, 0.8, 1.6, av, 55.0, false, rng)
		await step()
		Urban.scatter(self, "weed_plant_02", area, int(90 * fd * area_scale), 0.1, 0.8, 1.4, av, 70.0, false, rng)
		Urban.scatter(self, "nettle_plant", area, int(70 * fd * area_scale), 0.1, 0.7, 1.3, av, 70.0, false, rng)
		Urban.scatter(self, "dandelion_01", area, int(80 * fd * area_scale), 0.1, 0.8, 1.2, av, 40.0, false, rng)
		await step()
		for i in int(10 * area_scale):
			var pp := Vector3(rng.randf_range(area.position.x, area.end.x), 0.1, rng.randf_range(area.position.y, area.end.y))
			if _avoided(Vector2(pp.x, pp.z), av):
				continue
			Props.spawn(self, ["shrub_01", "shrub_02", "shrub_03", "shrub_04"][rng.randi() % 4], pp, rng.randf() * TAU, rng.randf_range(0.8, 1.6), false)
		for i in int(4 * area_scale):
			var tp := Vector3(rng.randf_range(area.position.x, area.end.x), 0.1, rng.randf_range(area.position.y + 4.0, area.end.y))
			if _avoided(Vector2(tp.x, tp.z), av):
				continue
			Urban.tree(self, tp, rng)
		await step()
	# ervas nas juntas das calçadas
	for side in [-1.0, 1.0]:
		var strip := Rect2(x0, 9.5 if side > 0 else -10.0, x1 - x0, 0.5)
		Urban.scatter(self, "grass_medium_02", strip, int(160 * fd * area_scale), 0.15, 0.4, 0.8, av, 35.0, false, rng)
	# lixo e objetos
	var junk := ["trashbag", "cardboard_box_01", "old_tyre", "plastic_crate_01", "metal_trash_can", "rusted_wheel_rim_01"]
	for i in int(22 * area_scale * kit.prop_density):
		var side2 := 1.0 if rng.randf() < 0.5 else -1.0
		var zz := rng.randf_range(10.6, 22.0) * side2 if rng.randf() < 0.6 else rng.randf_range(6.6, 9.6) * side2
		var p2 := Vector3(rng.randf_range(x0 + 2, x1 - 2), 0.15 if absf(zz) < 10.0 else 0.1, zz)
		if _avoided(Vector2(p2.x, p2.z), av):
			continue
		Props.spawn(self, junk[rng.randi() % junk.size()], p2, rng.randf() * TAU, rng.randf_range(0.9, 1.1), true, "concrete")
	# tampas de bueiro, hidrantes, caixas de energia
	var hx := x0 + rng.randf_range(10, 30)
	while hx < x1:
		Props.spawn(self, "fire_hydrant", Vector3(hx, 0.15, 7.0), rng.randf() * TAU, 1.0, true, "metal")
		Props.spawn(self, "water_manhole_cover", Vector3(hx + rng.randf_range(-8, 8), 0.005, rng.randf_range(-4, 4)), rng.randf() * TAU, 1.0, false)
		hx += rng.randf_range(45, 70)
	if rng.randf() < 0.9:
		Props.spawn(self, "covered_car", Vector3(rng.randf_range(x0 + 10, x1 - 10), 0.0, -4.6), PI * 0.5 + rng.randf_range(-0.05, 0.05), 1.0, true, "metal")
	# rato (raro)
	if rng.randf() < 0.5:
		var rat := Props.spawn(self, "street_rat", Vector3(rng.randf_range(x0, x1), 0.15, rng.randf_range(6.8, 9.5)), rng.randf() * TAU, 1.0, false)
		if rat:
			rat.add_to_group("movable_anomaly")
	await step()


func _avoided(p: Vector2, av: Array) -> bool:
	for r in av:
		if (r as Rect2).has_point(p):
			return true
	return false


## Cerca de alambrado ao longo de uma linha.
func fence(a: Vector3, b: Vector3) -> void:
	Props.tile_along(self, "modular_chainlink_fence", a, b, true)


## Prédio comercial térreo fechado (fachada de tijolo, porta de enrolar, letreiro).
func storefront(x_a: float, x_b: float, z_front: float, depth: float, sign_text: String, mat: String = "brick_red") -> void:
	var k := kit
	var h := k.rng.randf_range(4.2, 5.4)
	var dir := -1.0 if z_front < 0 else 1.0     # fundo para longe da rua
	var zb := z_front + depth * dir
	k.group = "ext"
	k.grime = true
	k.floor_y = 0.1
	var w := x_b - x_a
	var door_w := minf(3.0, w * 0.5)
	var ops := [{a = (w - door_w) * 0.5, w = door_w, b = 0.0, h = 3.0, kind = "hole"}]
	k.wall(Vector2(x_a, z_front), Vector2(x_b, z_front), 0.1, h, 0.3, mat, ops)
	k.wall(Vector2(x_a, zb), Vector2(x_b, zb), 0.1, h, 0.3, mat)
	k.wall(Vector2(x_a, z_front), Vector2(x_a, zb), 0.1, h, 0.3, mat)
	k.wall(Vector2(x_b, z_front), Vector2(x_b, zb), 0.1, h, 0.3, mat)
	k.box(Vector3(x_a - 0.2, 0.1 + h, minf(z_front, zb) - 0.2), Vector3(x_b + 0.2, 0.1 + h + 0.25, maxf(z_front, zb) + 0.2), "concrete_wall", "concrete")
	k.box(Vector3(x_a - 0.1, h - 0.1, z_front - 0.25 * dir), Vector3(x_b + 0.1, h + 0.6, z_front - 0.05 * dir), "stone_trim", "none", false)
	# porta de enrolar fechada
	var sc := 0.1 + 1.5
	k.box(Vector3(x_a + (w - door_w) * 0.5, 0.1, z_front - 0.02), Vector3(x_a + (w + door_w) * 0.5, 0.1 + 3.0, z_front + 0.02), "shutter", "metal")
	k.box(Vector3(x_a + (w - door_w) * 0.5 - 0.1, 3.1, z_front - 0.35 * dir), Vector3(x_a + (w + door_w) * 0.5 + 0.1, 3.45, z_front - 0.02 * dir), "metal_painted_rust", "none", false)
	k.decal(Vector3(x_a + w * 0.5 + k.rng.randf_range(-1, 1), sc, z_front - 0.15 * dir), Vector3(0, 0, -dir), Vector2(2.4, 1.8), "decal_graffiti_%d" % (k.rng.randi() % 3), 0.5)
	k.decal(Vector3(x_a + w * 0.2, 2.5, z_front - 0.15 * dir), Vector3(0, 0, -dir), Vector2(2.0, 3.0), "decal_grime", 0.5)
	var l := label(sign_text, Vector3(x_a + w * 0.5, h + 0.25, z_front - 0.26 * dir), 0.0 if dir < 0 else PI, 64, Color(0.12, 0.1, 0.08), 0.01)
	l.width = 1200
