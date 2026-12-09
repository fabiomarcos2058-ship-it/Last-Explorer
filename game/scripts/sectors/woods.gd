extends Sector
## BOSQUE DO ANTIGO RAMAL — mata secundária que cresceu sobre o antigo ramal ferroviário
## (Nickel Plate Road). Referência: o trailer/motorhome abandonado no mato visto no vídeo de Cleveland.
##  - terreno com relevo (malha gerada por ruído + colisão trimesh), morros fechando os limites do mundo;
##  - trilha saindo do fim da avenida até uma clareira com um motorhome abandonado (interior acessível);
##  - aterro da ferrovia com dormentes podres e trilhos enferrujados até um túnel desabado;
##  - árvores: poucas "árvores-herói" (modelo Poly Haven otimizado no Blender, com LOD automático)
##    + muitas árvores leves (tronco em lote + cartões de folhagem em MultiMesh por célula).
## Área: x 40..290, z 45..165  +  x 170..290, z -45..45.

const EXTRA_MODELS := [
	"fern_02", "moss_01", "rock_moss_set_01", "root_cluster_01", "dead_tree_trunk", "tree_stump_01",
	"shrub_01", "shrub_02", "shrub_03", "shrub_04", "grass_medium_01", "grass_medium_02", "nettle_plant",
	"custom:tree_small_02_opt", "covered_car", "old_tyre", "trashbag", "plastic_bottle_gallon", "can_rusted",
	"vintage_suitcase", "WoodenChair_01", "vintage_radio_transceiver", "vintage_flashlight", "cardboard_box_01",
	"Barrel_01", "metal_trash_can", "street_rat", "wooden_bucket_01",
]

const AX0 := 40.0
const AX1 := 290.0
const AZ0 := -45.0
const AZ1 := 165.0
const EXCL_X := 170.0     # região da avenida: x < 170 e z < 45 não pertence ao bosque
const EXCL_Z := 45.0
const CELL := 2.0
const TRACK_Z := 100.0
const TRACK_X0 := 172.0
const PORTAL_X := 255.0
const TUNNEL_END := 284.0
const RV := Vector3(205.0, 0.0, 72.0)

var noise := FastNoiseLite.new()
var trail: Array = []          # polilinha (Vector2)
var tree_kit: BuildKit


func _build() -> void:
	noise.seed = 4242
	noise.frequency = 0.011
	noise.fractal_octaves = 3
	trail = [Vector2(150, 44), Vector2(151, 54), Vector2(158, 62), Vector2(172, 66), Vector2(188, 67), Vector2(RV.x - 4.0, RV.z - 2.0),
		Vector2(RV.x + 6.0, RV.z + 6.0), Vector2(210, 86), Vector2(214, 96)]
	var k := new_kit(5150)
	await _terrain()
	await _railway(k)
	await _tunnel(k)
	await _camper(k)
	await _forest(k)
	await _trail_dress(k)
	k.finalize(70.0)
	_zones()


# ======================================================================= terreno

func in_area(x: float, z: float) -> bool:
	if x < AX0 or x > AX1 or z < AZ0 or z > AZ1:
		return false
	return not (x < EXCL_X and z < EXCL_Z)


func _edge_dist(x: float, z: float) -> float:
	if x < EXCL_X and z < EXCL_Z:
		return 0.0
	if x < EXCL_X:
		return z - EXCL_Z
	if z < EXCL_Z:
		return x - EXCL_X
	return Vector2(x - EXCL_X, z - EXCL_Z).length()


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func trail_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 1e9
	for i in trail.size() - 1:
		d = minf(d, _seg_dist(p, trail[i], trail[i + 1]))
	return d


## Altura do terreno (sempre >= 0.1, igual ao chão das ruas nas bordas com a avenida).
func h(x: float, z: float) -> float:
	var fade := smoothstep(0.0, 28.0, _edge_dist(x, z))
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var hills := n * 5.5
	var edges := smoothstep(262.0, 290.0, x) * 14.0 + smoothstep(138.0, 165.0, z) * 14.0 \
		+ (smoothstep(-22.0, -45.0, z) * 10.0 if x > EXCL_X else 0.0) + smoothstep(62.0, 40.0, x) * 9.0
	var ridge := smoothstep(236.0, 256.0, x) * 15.0 * (1.0 - smoothstep(60.0, 40.0, z) * 0.6)
	var v := 0.1 + (hills + edges + ridge) * fade
	# corredor da ferrovia (corte no morro até a face do portal; atrás dele o morro cobre o túnel)
	if x > TRACK_X0 - 12.0 and x <= PORTAL_X - 1.0:
		var tc := smoothstep(9.0, 4.2, absf(z - TRACK_Z)) * smoothstep(TRACK_X0 - 12.0, TRACK_X0 - 2.0, x)
		v = lerpf(v, 0.1, tc)
	# clareira do motorhome
	var dc := Vector2(x - RV.x, z - RV.z).length()
	v = lerpf(v, 0.25, smoothstep(16.0, 8.0, dc))
	# trilha um pouco mais plana
	var dt := trail_dist(x, z)
	v = lerpf(v, 0.1 + (v - 0.1) * 0.6, smoothstep(4.0, 1.0, dt))
	return v


func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile := Mats.tile("forest_ground")
	var nx := int((AX1 - AX0) / CELL)
	var nz := int((AZ1 - AZ0) / CELL)
	var heights := PackedFloat32Array()
	heights.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			heights[j * (nx + 1) + i] = h(AX0 + i * CELL, AZ0 + j * CELL)
		if j % 8 == 0:
			await step()
	var faces := PackedVector3Array()
	var hv := func(i: int, j: int) -> Vector3:
		return Vector3(AX0 + i * CELL, heights[j * (nx + 1) + i], AZ0 + j * CELL)
	for j in nz:
		for i in nx:
			var cx := AX0 + (i + 0.5) * CELL
			var cz := AZ0 + (j + 0.5) * CELL
			if not in_area(cx, cz):
				continue
			# sem terreno na faixa da parede do portal (coberta pelo bloco de aterro do túnel)
			if cx > PORTAL_X - 1.0 and cx < PORTAL_X + 3.0 and absf(cz - TRACK_Z) < 7.0:
				continue
			var p00: Vector3 = hv.call(i, j)
			var p10: Vector3 = hv.call(i + 1, j)
			var p01: Vector3 = hv.call(i, j + 1)
			var p11: Vector3 = hv.call(i + 1, j + 1)
			for t in [[p00, p10, p11], [p00, p11, p01]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var c: Vector3 = t[2]
				var nrm := (c - a).cross(b - a).normalized()
				if nrm.y < 0.0:
					var tmp := b
					b = c
					c = tmp
				# ordem horária (frente no Godot): a, c, b com normal para cima
				for v in [a, b, c]:
					var vv: Vector3 = v
					st.set_uv(Vector2(vv.x, vv.z) / tile)
					st.set_color(Color.WHITE)
					st.add_vertex(vv)
					faces.append(vv)
		if j % 6 == 0:
			await step()
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = st.commit()
	mi.material_override = Mats.get_mat("forest_ground")
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "TerrainCol"
	body.set_meta("surface", "grass")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	await step()


# ======================================================================= ferrovia

func _railway(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "ext"
	k.grime = false
	var y := 0.1
	var bed_top := y + 0.45
	var L := TUNNEL_END - TRACK_X0
	var xm := (TRACK_X0 + TUNNEL_END) * 0.5
	# aterro de brita com taludes
	k.box(Vector3(TRACK_X0 - 1.0, y - 0.3, TRACK_Z - 2.0), Vector3(TUNNEL_END, bed_top, TRACK_Z + 2.0), "gravel", "gravel")
	for s in [-1.0, 1.0]:
		k.box_xf(Transform3D(Basis(Vector3.RIGHT, s * 0.42), Vector3(xm - 0.5, y + 0.12, TRACK_Z + s * 2.75)), Vector3(L + 1.0, 0.25, 1.9), "gravel", "gravel")
	# dormentes podres (alguns faltando / tortos)
	var x := TRACK_X0
	while x < TUNNEL_END - 0.3:
		if rng.randf() > 0.08:
			var tilt := rng.randf_range(-0.06, 0.06)
			k.box_xf(Transform3D(Basis(Vector3.UP, tilt), Vector3(x, bed_top + 0.06, TRACK_Z + rng.randf_range(-0.05, 0.05))), Vector3(0.24, 0.13, 2.6), "wood_dark", "none", false, rng.randf_range(0.5, 0.9))
		x += 0.62
		if int(x * 10.0) % 37 == 0:
			await step()
	# trilhos (bitola 1.435 m)
	for s in [-1.0, 1.0]:
		var rz: float = TRACK_Z + s * 0.72
		k.box(Vector3(TRACK_X0 - 0.3, bed_top + 0.12, rz - 0.035), Vector3(TUNNEL_END - 6.0, bed_top + 0.26, rz + 0.035), "rail_steel", "metal")
		k.box(Vector3(TRACK_X0 - 0.3, bed_top + 0.12, rz - 0.07), Vector3(TUNNEL_END - 6.0, bed_top + 0.15, rz + 0.07), "rust", "none", false)
	# para-choque de fim de linha
	k.box(Vector3(TRACK_X0 - 1.0, bed_top, TRACK_Z - 1.0), Vector3(TRACK_X0 - 0.6, bed_top + 1.1, TRACK_Z + 1.0), "wood_dark", "wood")
	k.box(Vector3(TRACK_X0 - 0.65, bed_top + 0.6, TRACK_Z - 1.1), Vector3(TRACK_X0 - 0.5, bed_top + 0.95, TRACK_Z + 1.1), "metal_red", "metal")
	# poste de sinalização antigo
	Urban.prism(k, Vector3(190.0, bed_top, TRACK_Z - 2.6), 0.08, 4.5, "metal_painted_rust", 6)
	k.box(Vector3(189.7, bed_top + 3.8, TRACK_Z - 2.75), Vector3(190.3, bed_top + 4.6, TRACK_Z - 2.45), "black", "none", false)
	for i in 2:
		k.box(Vector3(189.85, bed_top + 3.95 + i * 0.32, TRACK_Z - 2.47), Vector3(190.15, bed_top + 4.2 + i * 0.32, TRACK_Z - 2.44), "lamp_off", "none", false)
	# vegetação crescendo entre os dormentes
	var fd: float = float(Settings.get_v("foliage_density", 0.6))
	Urban.scatter(self, "grass_medium_02", Rect2(TRACK_X0, TRACK_Z - 1.6, PORTAL_X - TRACK_X0, 3.2), int(500 * fd), bed_top + 0.02, 0.5, 1.0, [], 45.0, false, rng)
	Urban.scatter(self, "nettle_plant", Rect2(TRACK_X0, TRACK_Z - 2.5, PORTAL_X - TRACK_X0, 5.0), int(80 * fd), bed_top - 0.05, 0.6, 1.1, [], 45.0, false, rng)
	add_photo_target("ferrovia_parachoque", "Fim da linha", "O para-choque de madeira no fim do ramal. Os trilhos continuam para dentro do bosque.", Vector3(TRACK_X0 - 0.8, bed_top + 0.8, TRACK_Z), 2.0)
	add_anomaly("figure", Vector3(232.0, bed_top, TRACK_Z + 0.4))
	await step()


func _tunnel(k: BuildKit) -> void:
	var rng := k.rng
	var y := 0.1
	var hw := 3.6          # meia largura interna
	var th := 6.2
	var z0 := TRACK_Z - hw
	var z1 := TRACK_Z + hw
	k.group = "ext"
	k.grime = true
	k.floor_y = y
	# portal de concreto com arco
	k.wall(Vector2(PORTAL_X, TRACK_Z - 9.0), Vector2(PORTAL_X, TRACK_Z + 9.0), y - 0.5, 14.0, 1.0, "concrete_wall",
		[{a = 9.0 - hw, w = hw * 2.0, b = 0.0, h = th + 0.5, kind = "hole"}], {surface = "concrete"})
	k.arch(Vector3(PORTAL_X, y - 0.5 + th + 0.5 - hw, TRACK_Z), Vector3.BACK, hw, 1.0, 0.45, y - 0.5 + th + 0.5, "concrete_wall", "stone_trim", 16)
	k.box(Vector3(PORTAL_X - 0.7, y + 12.3, TRACK_Z - 9.5), Vector3(PORTAL_X + 0.6, y + 13.6, TRACK_Z + 9.5), "stone_trim", "concrete")
	label("1909", Vector3(PORTAL_X - 0.52, y + 10.4, TRACK_Z), PI * 0.5, 140, Color(0.35, 0.33, 0.3), 0.012)
	k.decal(Vector3(PORTAL_X - 0.52, y + 2.0, TRACK_Z - 6.5), Vector3(-1, 0, 0), Vector2(3.5, 2.5), "decal_graffiti_0", 0.5)
	k.decal(Vector3(PORTAL_X - 0.52, y + 2.2, TRACK_Z + 6.5), Vector3(-1, 0, 0), Vector2(3.0, 2.2), "decal_graffiti_2", 0.5)
	for i in 4:
		k.decal(Vector3(PORTAL_X - 0.52, rng.randf_range(4.0, 11.0), TRACK_Z + rng.randf_range(-8, 8)), Vector3(-1, 0, 0), Vector2(2.5, 4.0), "decal_water_stain", 0.5)
	# aterro sobre o túnel logo atrás do portal (fecha o recorte do terreno)
	var cap_top := maxf(h(PORTAL_X + 3.0, TRACK_Z), h(PORTAL_X + 3.0, TRACK_Z + 7.0)) + 0.3
	k.box(Vector3(PORTAL_X + 0.5, y + th + 0.85, TRACK_Z - 7.2), Vector3(PORTAL_X + 3.3, cap_top, TRACK_Z + 7.2), "forest_ground", "grass")
	k.box(Vector3(PORTAL_X - 0.5, y + 13.5, TRACK_Z - 7.2), Vector3(PORTAL_X + 0.5, cap_top, TRACK_Z + 7.2), "forest_ground", "grass")
	# muros de arrimo do corte
	for s in [-1.0, 1.0]:
		k.box_xf(Transform3D(Basis(Vector3.UP, s * 0.5), Vector3(PORTAL_X - 3.6, y + 3.0, TRACK_Z + s * 11.0)), Vector3(7.5, 7.0, 0.8), "concrete_wall", "concrete")
	await step()
	# interior do túnel (arco aproximado: paredes + abóbada em segmentos)
	k.group = "int_tunnel"
	var x0t := PORTAL_X + 0.5
	k.box(Vector3(x0t, y - 0.3, z0), Vector3(TUNNEL_END, y, z1), "gravel", "gravel")
	k.box(Vector3(x0t, y, z0 - 0.5), Vector3(TUNNEL_END, y + th - hw + 0.5, z0), "concrete_wall", "concrete")
	k.box(Vector3(x0t, y, z1), Vector3(TUNNEL_END, y + th - hw + 0.5, z1 + 0.5), "concrete_wall", "concrete")
	var segs := 8
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		var am := (a0 + a1) * 0.5
		var r := hw + 0.25
		var c := Vector3((x0t + TUNNEL_END) * 0.5, y + th - hw + 0.5 + sin(am) * r, TRACK_Z - cos(am) * r)
		var seg_len := 2.0 * (r + 0.3) * sin(PI / segs * 0.5) + 0.12  # cobre a face externa (sem frestas de luz)
		k.box_xf(Transform3D(Basis(Vector3.RIGHT, am - PI * 0.5), c), Vector3(TUNNEL_END - x0t, 0.5, seg_len), "concrete_wall", "concrete")
	k.box(Vector3(TUNNEL_END, y, z0 - 0.5), Vector3(TUNNEL_END + 0.6, y + th + 0.6, z1 + 0.5), "concrete_wall", "concrete")
	await step()
	# desabamento no fundo: entulho, terra e raízes
	k.debris(Vector3(TUNNEL_END - 3.0, y, TRACK_Z), 3.5, 200, "concrete_damaged", 0.6)
	k.debris(Vector3(TUNNEL_END - 2.0, y, TRACK_Z), 3.0, 120, "forest_ground", 0.5)
	for i in 5:
		k.box_xf(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))), Vector3(TUNNEL_END - rng.randf_range(1.0, 5.0), y + rng.randf_range(0.3, 1.8), TRACK_Z + rng.randf_range(-2.5, 2.5))), Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.5, 1.2), rng.randf_range(0.8, 1.8)), "concrete_damaged", "concrete")
	k.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(TUNNEL_END - 2.0, y + 1.6, TRACK_Z)), Vector3(4.0, 0.6, 9.0), "forest_ground", "grass")
	Props.spawn(self, "root_cluster_01", Vector3(TUNNEL_END - 1.0, y + th - 1.0, TRACK_Z + 1.0), 0.0, 1.5, false)
	Props.spawn(self, "rock_moss_set_01", Vector3(TUNNEL_END - 4.5, y, TRACK_Z - 2.0), 1.0, 1.0, true, "concrete")
	# poças e grafites dentro
	for i in 6:
		k.decal(Vector3(rng.randf_range(x0t + 2, TUNNEL_END - 6), y + 0.02, TRACK_Z + rng.randf_range(-2.5, 2.5)), Vector3.UP, Vector2(2.5, 2.0), "decal_water_stain", 0.3, Color(0.3, 0.3, 0.32))
	for i in 5:
		var side := -1.0 if i % 2 == 0 else 1.0
		k.decal(Vector3(rng.randf_range(x0t + 3, TUNNEL_END - 6), rng.randf_range(1.2, 2.2), TRACK_Z - side * (hw - 0.02)), Vector3(0, 0, side), Vector2(2.4, 1.8), ["decal_graffiti_0", "decal_graffiti_1", "decal_graffiti_2", "decal_mold"][i % 4], 0.4)
	Props.spawn(self, "metal_trash_can", Vector3(x0t + 6.0, y, TRACK_Z + 2.7), 0.0, 1.0, true, "metal")
	Props.spawn(self, "trashbag", Vector3(x0t + 9.0, y, TRACK_Z - 2.9), 0.0, 1.0, false)
	var bilhete := Pickup.new().setup("tunel_bilhete", "Bilhete preso no entulho", "", "",
		"Preso numa pedra com fita:\n'O trem só passa quando o túnel está desabado. Ele vem do lado de dentro.\nSe ouvir o apito, não fique nos trilhos.'")
	bilhete.position = Vector3(TUNNEL_END - 6.5, y + 0.02, TRACK_Z + 0.6)
	add_child(bilhete)
	_batteries("pilhas_tunel", Vector3(PORTAL_X + 4.0, y + 0.02, TRACK_Z - 2.6))
	add_anomaly("figure", Vector3(TUNNEL_END - 7.0, y, TRACK_Z - 1.5))
	add_photo_target("tunel", "Túnel desabado", "O túnel do ramal, de 1909. Trinta metros depois do portal, o teto desabou.", Vector3(PORTAL_X + 2.0, y + 3.0, TRACK_Z), 4.0)
	# alvo final da pauta (só conta depois que as outras fotos foram feitas)
	var fim := add_photo_target("tunel_fim", "O fundo do túnel", "O desabamento no fim do túnel: concreto, terra e raízes descendo do teto. Daqui não se passa.", Vector3(TUNNEL_END - 3.0, y + 1.2, TRACK_Z), 3.0)
	fim.set_meta("pauta_final", true)
	await step()


# ======================================================================= motorhome abandonado

func _camper(k: BuildKit) -> void:
	var rng := k.rng
	var base_y := h(RV.x, RV.z)
	var rv := Node3D.new()
	rv.name = "Motorhome"
	rv.position = Vector3(RV.x, base_y + 0.45, RV.z)
	rv.rotation = Vector3(0.035, 0.6, -0.05)   # afundado de um lado (pneus murchos)
	add_child(rv)
	var rk := BuildKit.new(rv, 777)
	rk.group = "int_rv"
	rk.grime = true
	rk.floor_y = 0.0
	var L := 7.6
	var W := 2.4
	var H := 2.4
	# chassi, assoalho, teto
	rk.box(Vector3(-L * 0.5, -0.35, -W * 0.5 + 0.2), Vector3(L * 0.5, -0.05, W * 0.5 - 0.2), "rust", "metal")
	rk.box(Vector3(-L * 0.5, -0.05, -W * 0.5), Vector3(L * 0.5, 0.05, W * 0.5), "linoleum", "wood")
	rk.box(Vector3(-L * 0.5, H, -W * 0.5 - 0.02), Vector3(L * 0.5, H + 0.12, W * 0.5 + 0.02), "camper", "metal")
	# paredes (fino) com janelas e porta
	rk.group = "ext"
	rk.grime = false
	rk.wall(Vector2(-L * 0.5, -W * 0.5), Vector2(L * 0.5, -W * 0.5), 0.05, H - 0.05, 0.06, "camper", [
		{a = 1.0, w = 1.2, b = 1.0, h = 0.7, kind = "window", style = "broken", out_sign = -1.0},
		{a = 4.6, w = 1.4, b = 1.0, h = 0.7, kind = "window", style = "dirty", out_sign = -1.0}])
	rk.wall(Vector2(-L * 0.5, W * 0.5), Vector2(L * 0.5, W * 0.5), 0.05, H - 0.05, 0.06, "camper", [
		{a = 2.2, w = 0.7, b = 0.0, h = 1.95, kind = "door", trim = "camper"},   # fora da cama
		{a = 3.3, w = 1.4, b = 1.0, h = 0.7, kind = "window", style = "boarded", out_sign = 1.0}])
	rk.wall(Vector2(-L * 0.5, -W * 0.5), Vector2(-L * 0.5, W * 0.5), 0.05, H - 0.05, 0.06, "camper", [
		{a = 0.6, w = 1.2, b = 1.0, h = 0.6, kind = "window", style = "dirty", out_sign = 1.0}])
	rk.wall(Vector2(L * 0.5, -W * 0.5), Vector2(L * 0.5, W * 0.5), 0.05, H - 0.05, 0.06, "camper", [
		{a = 0.3, w = 1.8, b = 0.9, h = 0.8, kind = "window", style = "broken", out_sign = -1.0}])
	# faixa decorativa marrom e cabine
	rk.box(Vector3(-L * 0.5 - 0.01, 0.9, -W * 0.5 - 0.04), Vector3(L * 0.5 + 0.01, 1.05, -W * 0.5 - 0.03), "wood_dark", "none", false)
	rk.box(Vector3(-L * 0.5 - 0.01, 0.9, W * 0.5 + 0.03), Vector3(L * 0.5 + 0.01, 1.05, W * 0.5 + 0.04), "wood_dark", "none", false)
	rk.box(Vector3(L * 0.5, -0.1, -W * 0.5), Vector3(L * 0.5 + 1.3, 1.2, W * 0.5), "camper", "metal")
	rk.box(Vector3(L * 0.5 + 1.25, 0.6, -W * 0.5 + 0.1), Vector3(L * 0.5 + 1.32, 1.15, W * 0.5 - 0.1), "glass_dirty", "none", false)
	# pneus murchos
	for wp in [Vector3(-L * 0.35, -0.42, -W * 0.5), Vector3(-L * 0.35, -0.42, W * 0.5), Vector3(L * 0.4, -0.45, -W * 0.5), Vector3(L * 0.4, -0.38, W * 0.5)]:
		# spawn() apoia o pneu pela base; aqui ele é roda (centro no eixo), então desconta a meia altura
		var t := Props.spawn(rv, "old_tyre", wp + Vector3(0, Props.aabb_of("old_tyre").position.y, 0), 0.0, 1.0, false)
		if t:
			t.rotation = Vector3(PI * 0.5, 0, 0)
	# musgo e folhas no teto, ferrugem
	rk.decal(Vector3(0, H + 0.13, 0), Vector3.UP, Vector2(L, W), "decal_leaves", 0.4)
	rk.decal(Vector3(-1.0, 1.0, -W * 0.5 - 0.04), Vector3(0, 0, -1), Vector2(3.0, 1.6), "decal_mold", 0.2)
	rk.decal(Vector3(2.0, 0.7, W * 0.5 + 0.04), Vector3(0, 0, 1), Vector2(2.5, 1.4), "decal_grime", 0.2)
	await step()
	# interior
	rk.group = "int_rv"
	rk.grime = true
	rk.box(Vector3(-L * 0.5 + 0.05, 0.05, -W * 0.5 + 0.05), Vector3(-L * 0.5 + 2.0, 0.55, W * 0.5 - 0.05), "wood_painted", "wood")
	rk.box(Vector3(-L * 0.5 + 0.1, 0.55, -W * 0.5 + 0.1), Vector3(-L * 0.5 + 1.95, 0.72, W * 0.5 - 0.1), "mattress", "none", false)
	rk.box_xf(Transform3D(Basis(Vector3.UP, 0.25), Vector3(-L * 0.5 + 1.0, 0.76, 0.0)), Vector3(1.3, 0.08, 1.2), "cloth", "", false)
	rk.box(Vector3(0.4, 0.05, -W * 0.5 + 0.05), Vector3(2.4, 0.9, -W * 0.5 + 0.65), "wood_painted", "wood")
	rk.box(Vector3(0.38, 0.9, -W * 0.5 + 0.03), Vector3(2.42, 0.95, -W * 0.5 + 0.67), "linoleum", "none", false, 0.7)
	rk.box(Vector3(-0.2, 0.7, 0.1), Vector3(0.8, 0.75, 1.0), "wood_dark", "wood")
	rk.box(Vector3(0.25, 0.05, 0.5), Vector3(0.35, 0.7, 0.6), "rust", "none", false)
	# degrau de entrada (rampa de colisão) do chão até o assoalho
	rk.group = "ext"
	rk.stairs(Vector3(-L * 0.5 + 2.55, -0.55, W * 0.5 + 0.95), Vector3.FORWARD, 0.8, 0.6, 0.9, "metal_plate", "rust", "")
	rk.group = "int_rv"
	rk.box(Vector3(2.8, 1.5, -W * 0.5 + 0.05), Vector3(L * 0.5 - 0.1, 2.2, -W * 0.5 + 0.5), "wood_painted", "none", false)
	rk.debris(Vector3(0.5, 0.05, 0.0), 1.8, 60, "paint_white", 0.1)
	rk.decal(Vector3(0.0, 0.06, 0.0), Vector3.UP, Vector2(4.0, 2.0), "decal_floor_dirt", 0.2)
	rk.finalize(70.0)
	Props.spawn(rv, "vintage_radio_transceiver", Vector3(1.2, 0.95, -W * 0.5 + 0.35), 0.4, 1.0, false)
	Props.spawn(rv, "plastic_bottle_gallon", Vector3(2.2, 0.05, 0.6), 0.0, 1.0, false)
	Props.spawn(rv, "can_rusted", Vector3(0.05, 0.75, 0.6), 0.0, 1.0, false)   # em cima da mesa (x -0.2..0.8)
	Props.spawn(rv, "vintage_suitcase", Vector3(3.0, 0.05, 0.5), 1.4, 1.0, true)
	var ch := Props.spawn(rv, "WoodenChair_01", Vector3(0.3, 0.05, -0.1), 0.3, 1.0, true)
	if ch:
		ch.add_to_group("movable_anomaly")
	var door := Door.new().setup("motorhome_porta", 0.7, 1.93, {style = "plain", leaf_mat = "camper", swing = 1.0, start_open = 0.35, thickness = 0.04})
	door.position = Vector3(-L * 0.5 + 2.2, 0.05, W * 0.5)
	rv.add_child(door)
	var diario := Pickup.new().setup("motorhome_diario", "Diário de bordo", "", "",
		"Dia 41. A estrada acabou de novo no mesmo lugar. Já tentei sair do bosque três vezes pela trilha e sempre chego no túnel.\nDia 43. O apito do trem de novo, 1h12. Não há trilhos para dentro do túnel. Fui ver.\nDia 44. Tem alguém usando as minhas botas lá fora.")
	diario.position = Vector3(-L * 0.5 + 1.0, 0.8, -0.3)
	rv.add_child(diario)
	var pil := Pickup.new().setup("pilhas_motorhome", "Pilhas", "Pilhas tamanho D para a lanterna.", "@pilhas")
	pil.position = Vector3(0.5, 0.76, 0.4)
	rv.add_child(pil)
	var lan := Props.spawn(rv, "vintage_flashlight", Vector3(0.1, 0.76, 0.8), 1.2, 1.0, false)
	if lan:
		lan.add_to_group("movable_anomaly")
	# zona interna acompanha a rotação do trailer
	var zone := add_zone("Motorhome abandonado", Vector3(-L * 0.5 + 0.05, 0.0, -W * 0.5 + 0.05), Vector3(L * 0.5 - 0.05, H, W * 0.5 - 0.05), "room", 0.35,
		"loc_motorhome", "Um motorhome dos anos 70 afundado no mato, no meio do bosque. Alguém viveu aqui por semanas.")
	remove_child(zone)
	rv.add_child(zone)
	add_photo_target("motorhome", "O motorhome no mato", "Um motorhome abandonado no meio do bosque, os pneus murchos e o teto coberto de folhas.", rv.position + Vector3(0, 1.2, 0), 3.0)
	# arredores: fogueira, cadeira, carro coberto, varal
	var fp := Vector3(RV.x - 4.5, h(RV.x - 4.5, RV.z + 3.5), RV.z + 3.5)
	k.group = "ext"
	for i in 8:
		var ang := TAU * i / 8.0
		k.box_xf(Transform3D(Basis(Vector3.UP, ang), fp + Vector3(cos(ang) * 0.55, 0.08, sin(ang) * 0.55)), Vector3(0.28, 0.18, 0.2), "concrete_damaged", "none", false, 0.6)
	k.debris(fp, 0.4, 30, "black", 0.1)
	Props.spawn(self, "covered_car", Vector3(RV.x + 9.0, h(RV.x + 9.0, RV.z - 5.0), RV.z - 5.0), 1.9, 1.0, true, "metal")
	Props.spawn(self, "Barrel_01", Vector3(RV.x - 2.0, h(RV.x - 2.0, RV.z - 3.0), RV.z - 3.0), 0.0, 1.0, true, "metal")
	Props.spawn(self, "wooden_bucket_01", fp + Vector3(1.2, 0, 0.4), 0.0, 1.0, false)
	add_anomaly("figure", Vector3(RV.x - 12.0, h(RV.x - 12.0, RV.z + 8.0), RV.z + 8.0))
	add_anomaly("figure", Vector3(RV.x + 14.0, h(RV.x + 14.0, RV.z + 2.0), RV.z + 2.0))
	await step()


# ======================================================================= floresta

func _forest(k: BuildKit) -> void:
	var rng := k.rng
	var fd: float = clampf(float(Settings.get_v("foliage_density", 0.6)), 0.0, 1.0)
	tree_kit = BuildKit.new(self, 31337)
	tree_kit.grime = false
	var leaf_groups := {}   # Vector2i -> Array[Transform3D]
	const TCELL := 32.0
	var spacing := lerpf(9.5, 6.5, fd)
	var count := 0
	var z := AZ0 + 2.0
	while z < AZ1 - 1.0:
		var x := AX0 + 2.0
		while x < AX1 - 1.0:
			var px := x + rng.randf_range(-spacing * 0.45, spacing * 0.45)
			var pz := z + rng.randf_range(-spacing * 0.45, spacing * 0.45)
			x += spacing
			if not in_area(px, pz) or _edge_dist(px, pz) < 6.0:
				continue
			if trail_dist(px, pz) < 3.0 or absf(pz - TRACK_Z) < 5.5 and px > TRACK_X0 - 3.0 and px < PORTAL_X + 1.0:
				continue
			if Vector2(px - RV.x, pz - RV.z).length() < 11.0:
				continue
			var py := h(px, pz) - 0.1
			var hgt := rng.randf_range(7.0, 13.0)
			var key := Vector2i(floori(px / TCELL), floori(pz / TCELL))
			tree_kit.group = "int_tree_%d_%d" % [key.x, key.y]
			_card_tree(tree_kit, Vector3(px, py, pz), hgt, rng, leaf_groups, key)
			count += 1
			if count % 25 == 0:
				await step()
		z += spacing
	# folhagem: um MultiMesh por célula
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 2.6)
	var leaf_range := lerpf(70.0, 130.0, fd)
	for key in leaf_groups:
		var list: Array = leaf_groups[key]
		var center := Vector3((key.x + 0.5) * TCELL, 0.0, (key.y + 0.5) * TCELL)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = list.size()
		for i in list.size():
			var xf: Transform3D = list[i]
			xf.origin -= center
			mm.set_instance_transform(i, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = center
		mmi.material_override = Mats.get_mat("foliage")
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fd > 0.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = leaf_range
		mmi.visibility_range_end_margin = 10.0
		add_child(mmi)
	tree_kit.finalize(leaf_range + 10.0)
	await step()
	# árvores-herói (modelo detalhado) ao longo da trilha e na clareira
	var hero := [Vector2(156, 50), Vector2(166, 68), Vector2(181, 62), Vector2(197, 66), Vector2(214, 78), Vector2(219, 92), Vector2(198, 84)]
	for hp in hero:
		Urban.tree(self, Vector3(hp.x, h(hp.x, hp.y) - 0.05, hp.y), rng, 1.0, 1.5)
	await step()
	# sub-bosque: samambaias, arbustos, capim, musgo, troncos caídos e pedras
	var hf := Callable(self, "h")
	var avoid := [Rect2(TRACK_X0 - 2.0, TRACK_Z - 3.5, PORTAL_X - TRACK_X0 + 4.0, 7.0), Rect2(RV.x - 6.0, RV.z - 4.0, 12.0, 8.0)]
	var regions := [Rect2(AX0 + 4.0, EXCL_Z + 4.0, AX1 - AX0 - 8.0, AZ1 - EXCL_Z - 8.0), Rect2(EXCL_X + 4.0, AZ0 + 4.0, AX1 - EXCL_X - 8.0, EXCL_Z - AZ0 - 4.0)]
	for reg in regions:
		var area_scale: float = (reg as Rect2).get_area() / 10000.0
		Urban.scatter(self, "fern_02", reg, int(700 * fd * area_scale), -0.05, 0.7, 1.4, avoid, 45.0, false, rng, hf)
		await step()
		Urban.scatter(self, "grass_medium_01", reg, int(500 * fd * area_scale), -0.05, 0.7, 1.3, avoid, 40.0, false, rng, hf)
		await step()
		Urban.scatter(self, "moss_01", reg, int(160 * fd * area_scale), -0.05, 0.8, 1.6, avoid, 35.0, false, rng, hf)
		Urban.scatter(self, "nettle_plant", reg, int(120 * fd * area_scale), -0.05, 0.7, 1.2, avoid, 40.0, false, rng, hf)
		await step()
		for i in int(26 * area_scale * k.prop_density + 4):
			var p2 := Vector2(rng.randf_range(reg.position.x, reg.end.x), rng.randf_range(reg.position.y, reg.end.y))
			if not in_area(p2.x, p2.y) or trail_dist(p2.x, p2.y) < 2.5:
				continue
			var m: String = ["shrub_01", "shrub_02", "shrub_03", "shrub_04", "dead_tree_trunk", "tree_stump_01", "rock_moss_set_01", "root_cluster_01"][rng.randi() % 8]
			var collide := m in ["dead_tree_trunk", "tree_stump_01", "rock_moss_set_01"]
			# em encosta, assenta pelo ponto mais baixo da base (senão um lado fica no ar)
			var gy := h(p2.x, p2.y)
			if collide:
				for o in [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
					gy = minf(gy, h(p2.x + o.x, p2.y + o.y))
			Props.spawn(self, m, Vector3(p2.x, gy - 0.05, p2.y), rng.randf() * TAU, rng.randf_range(0.8, 1.5), collide, "wood")
		await step()


## Árvore leve: tronco cônico de prismas + galhos (lote do kit) e cartões de folhas (MultiMesh da célula).
func _card_tree(tk: BuildKit, pos: Vector3, height: float, rng: RandomNumberGenerator, groups: Dictionary, key: Vector2i) -> void:
	var r := rng.randf_range(0.14, 0.26)
	var trunk_h := height * rng.randf_range(0.55, 0.7)
	var lean := Vector3(rng.randf_range(-0.06, 0.06), 1.0, rng.randf_range(-0.06, 0.06)).normalized()
	var b := Basis(Vector3(1, 0, 0), lean, Vector3(0, 0, 1)).orthonormalized()
	tk.box_xf(Transform3D(b, pos + lean * trunk_h * 0.5), Vector3(r * 2.0, trunk_h, r * 2.0), "bark", "", false)
	tk.box_xf(Transform3D(b * Basis(Vector3.UP, PI * 0.25), pos + lean * trunk_h * 0.5), Vector3(r * 1.9, trunk_h, r * 1.9), "bark", "", false)
	tk.add_collider(Transform3D(Basis(), pos + Vector3.UP * 1.5), Vector3(r * 1.8, 3.0, r * 1.8), "wood")
	var top := pos + lean * trunk_h
	for i in 4:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.3, 0.9), rng.randf_range(-1, 1)).normalized()
		var L := rng.randf_range(1.4, 2.8)
		var zz := dir
		var xx := Vector3.UP.cross(zz).normalized()
		if xx.length() < 0.1:
			xx = Vector3.RIGHT
		var start := pos + lean * trunk_h * rng.randf_range(0.6, 1.0)
		tk.box_xf(Transform3D(Basis(xx, zz.cross(xx), zz), start + dir * L * 0.5), Vector3(0.09, 0.09, L), "bark", "", false)
	if not groups.has(key):
		groups[key] = []
	var arr: Array = groups[key]
	var crown_r := rng.randf_range(2.0, 3.2)
	var n := 26
	for i in n:
		var c := top + Vector3(rng.randf_range(-crown_r, crown_r), rng.randf_range(-1.2, height - trunk_h), rng.randf_range(-crown_r, crown_r))
		var bb := Basis.from_euler(Vector3(rng.randf_range(-1.1, 1.1), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		var s := rng.randf_range(0.8, 1.25)
		arr.append(Transform3D(bb.scaled(Vector3(s, s, s)), c))


# ======================================================================= trilha

func _trail_dress(k: BuildKit) -> void:
	var rng := k.rng
	k.group = "ext"
	# chão de terra batida ao longo da trilha (decalques projetados no relevo)
	for i in trail.size() - 1:
		var a: Vector2 = trail[i]
		var b: Vector2 = trail[i + 1]
		var L := a.distance_to(b)
		var steps := int(L / 2.6) + 1
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			k.decal(Vector3(p.x, h(p.x, p.y) + 0.3, p.y), Vector3.UP, Vector2(rng.randf_range(2.6, 3.4), rng.randf_range(2.6, 3.4)), "decal_floor_dirt" if rng.randf() < 0.7 else "decal_leaves", 1.2)
	await step()
	# lixo deixado por quem passou
	for i in 8:
		var j := rng.randi() % (trail.size() - 1)
		var p2: Vector2 = (trail[j] as Vector2).lerp(trail[j + 1], rng.randf()) + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
		Props.spawn(self, ["can_rusted", "plastic_bottle_gallon", "trashbag", "cardboard_box_01"][i % 4], Vector3(p2.x, h(p2.x, p2.y) - 0.02, p2.y), rng.randf() * TAU, 1.0, false)
	# marcos de madeira da trilha
	for t in [Vector2(158, 61), Vector2(190, 69), Vector2(212, 90)]:
		Urban.prism(k, Vector3(t.x + 1.4, h(t.x + 1.4, t.y) - 0.1, t.y), 0.08, 1.3, "pole_wood", 4)
	add_anomaly("figure", Vector3(175.0, h(175, 72), 72.0))
	add_anomaly("figure", Vector3(162.0, h(162, 80), 80.0))
	await step()


func _zones() -> void:
	add_zone("Túnel do ramal", Vector3(PORTAL_X + 0.6, -0.2, TRACK_Z - 3.5), Vector3(TUNNEL_END, 6.5, TRACK_Z + 3.5), "basement", 0.04,
		"loc_tunel", "O túnel do antigo ramal, de 1909. Desabou a trinta metros da entrada.")
