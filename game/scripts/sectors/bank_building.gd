extends Sector
## BANCO VAN BLARCOM — baseado no vídeo "Dangerous Encounter Exploring Abandoned Washington Bank".
## Observado no vídeo e reproduzido aqui:
##  - fachada de 3 pavimentos: térreo com 3 arcos plenos sobre pilares de tijolo vermelho, bandeiras em leque
##    e vãos fechados com chapas (vermelha, cinza, compensado); pavimentos superiores em reboco/tijolo creme;
##  - entrada pelos fundos, num beco com muro de blocos de concreto;
##  - escada estreita em "L" com patamar, corrimão de madeira escura sobre suportes e balaústres;
##  - corredores longos e estreitos de reboco creme descascado, portas de madeira escura com almofadas
##    de compensado, assoalho coberto de entulho, folhas secas e papéis;
##  - salas com janelas de guilhotina dando para a rua (luz dos postes à noite), buracos nas paredes;
##  - porão de tijolo/bloco, escuro em qualquer horário.
## Partes não mostradas (cofre, salão bancário) foram completadas de forma plausível.

const EXTRA_MODELS := [
	"WoodenChair_01", "SchoolChair_01", "metal_office_desk", "drawer_cabinet", "CashRegister_01",
	"old_bed_frame", "Sofa_01", "ArmChair_01", "Television_01", "cardboard_box_01", "trashbag",
	"wooden_crate_01", "Barrel_01", "can_rusted", "plastic_bottle_gallon", "wooden_bucket_01",
	"book_encyclopedia_set_01", "clipboard", "binder_notebook", "office_notepads", "vintage_suitcase",
	"wall_clock", "steel_frame_shelves_01", "worn_metal_rack", "plastic_broom", "wooden_ladder",
	"spray_paint_bottles", "old_gas_mask", "cement_bag", "Chandelier_01", "ClassicNightstand_01",
	"vintage_cabinet_01", "wooden_bookshelf_worn", "plastic_monobloc_chair_01", "street_rat",
	"fire_alarm", "power_box_01", "pull_chain_light_socket", "hanging_industrial_lamp", "medical_box",
]

const OX := -50.0
const OZ := 10.0
const F0 := 0.15     # térreo
const F1 := 4.65     # 2º pavimento
const F2 := 8.05     # 3º pavimento
const RF := 11.45    # cobertura
const BS := -2.85    # porão
const W := 12.0
const D := 22.0
const T_OUT := 0.34


func P(x: float, y: float, z: float) -> Vector3:
	return Vector3(OX + x, y, OZ + z)


func V(x: float, z: float) -> Vector2:
	return Vector2(OX + x, OZ + z)


func R(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	return Rect2(OX + x0, OZ + z0, x1 - x0, z1 - z0)


func _build() -> void:
	var k := new_kit(2024)
	await _structure(k)
	await _facade(k)
	await _stairs(k)
	await _ground_floor(k)
	await _upper_floor(k, F1, 1)
	await _upper_floor(k, F2, 2)
	await _basement(k)
	k.finalize(90.0)
	_zones()


# ======================================================================= estrutura

func _ext_wall(k: BuildKit, a: Vector2, b: Vector2, y0: float, h: float, outer: String, inner: String, ops: Array, out_sign: float) -> void:
	# duas camadas: tijolo externo + reboco interno. A janela (caixilho) vai na camada externa.
	var along_x: bool = absf(b.x - a.x) > absf(b.y - a.y)
	var n := Vector2(0, -out_sign) if along_x else Vector2(-out_sign, 0)  # para dentro
	if not along_x:
		n = Vector2(out_sign, 0)
	var off_outer := 0.07
	var off_inner := 0.24
	var dir_in: Vector2
	if along_x:
		dir_in = Vector2(0, 1) if out_sign < 0 else Vector2(0, -1)
	else:
		dir_in = Vector2(1, 0) if out_sign > 0 else Vector2(-1, 0)
	var ops_in := []
	for o in ops:
		var c: Dictionary = o.duplicate()
		c.kind = "hole"
		ops_in.append(c)
	k.group = "ext"
	k.grime = false
	k.wall(a + dir_in * off_outer, b + dir_in * off_outer, y0, h, 0.14, outer, ops, {occlude = ops.is_empty()})
	k.group = "int"
	k.grime = true
	k.floor_y = y0
	k.wall(a + dir_in * off_inner, b + dir_in * off_inner, y0, h, 0.2, inner, ops_in)


func _structure(k: BuildKit) -> void:
	# lajes
	k.group = "int"
	k.slab(OX + 0.3, OZ + 0.3, OX + W - 0.3, OZ + D - 0.3, BS, 0.4, "concrete_damaged", "concrete_damaged", [], "concrete")
	k.slab(OX, OZ, OX + W, OZ + D, F0, 0.3, "marble", "ceiling", [R(4.6, 20.3, 8.05, 21.7)], "concrete")
	var well := R(8.4, 15.9, 11.7, 21.7)
	k.slab(OX, OZ, OX + W, OZ + D, F1, 0.3, "wood_floor", "ceiling", [well], "wood")
	k.slab(OX, OZ, OX + W, OZ + D, F2, 0.3, "wood_floor_worn", "ceiling", [well], "wood")
	# cobertura com um buraco sobre a sala oeste 3 do 3º pavimento (desabamento)
	k.group = "ext"
	k.slab(OX - 0.15, OZ - 0.15, OX + W + 0.15, OZ + D + 0.15, RF + 0.35, 0.35, "concrete_wall", "ceiling", [R(2.2, 12.0, 4.0, 14.4)], "concrete")
	await step()
	# porão: paredes de fundação
	k.group = "int"
	k.grime = true
	k.floor_y = BS
	for wseg in [[V(0.2, 0.2), V(W - 0.2, 0.2)], [V(0.2, D - 0.2), V(W - 0.2, D - 0.2)], [V(0.2, 0.2), V(0.2, D - 0.2)], [V(W - 0.2, 0.2), V(W - 0.2, D - 0.2)]]:
		k.wall(wseg[0], wseg[1], BS, F0 - 0.3 - BS, 0.4, "brick_old", [], {occlude = true})
	await step()

	# paredes externas: térreo (fundos e laterais), pavimentos superiores
	var gh := F1 - F0
	var uh1 := F2 - F1
	var uh2 := RF + 0.35 - F2
	# fundos — térreo com porta (entrada pelo beco) e janelas altas gradeadas
	_ext_wall(k, V(0, D), V(W, D), F0, gh, "brick_red", "plaster_worn", [
		{a = 2.3, w = 1.0, b = 0.0, h = 2.15, kind = "door", trim = "metal_grey_door"},
		{a = 5.0, w = 1.0, b = 2.2, h = 1.3, kind = "window", style = "boarded", out_sign = 1.0}], 1.0)
	_ext_wall(k, V(0, D), V(W, D), F1, uh1, "brick_buff", "plaster", [
		{a = 2.4, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = "broken", out_sign = 1.0},
		{a = 7.0, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = "dirty", out_sign = 1.0}], 1.0)
	_ext_wall(k, V(0, D), V(W, D), F2, uh2, "brick_buff", "plaster_cracked", [
		{a = 2.4, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = "glass", out_sign = 1.0},
		{a = 7.0, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = "broken", out_sign = 1.0}], 1.0)
	await step()
	# lateral leste (x = W)
	_ext_wall(k, V(W, 0), V(W, D), F0, gh, "brick_red", "plaster_worn", [
		{a = 3.0, w = 1.2, b = 2.0, h = 1.6, kind = "window", style = "boarded", out_sign = -1.0},
		{a = 8.0, w = 1.2, b = 2.0, h = 1.6, kind = "window", style = "boarded", out_sign = -1.0}], -1.0)
	for fl in [[F1, uh1, "plaster"], [F2, uh2, "plaster_cracked"]]:
		_ext_wall(k, V(W, 0), V(W, D), fl[0], fl[1], "brick_buff", fl[2], [
			{a = 2.7, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = ["glass", "broken", "dirty"][k.rng.randi() % 3], out_sign = -1.0},
			{a = 9.7, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = ["glass", "broken", "boarded"][k.rng.randi() % 3], out_sign = -1.0},
			{a = 17.8, w = 1.0, b = 0.2, h = 2.3, kind = "window", style = "dirty", out_sign = -1.0}], -1.0)
		await step()
	# lateral oeste (x = 0)
	_ext_wall(k, V(0, 0), V(0, D), F0, gh, "brick_red", "plaster_worn", [
		{a = 13.0, w = 1.2, b = 2.0, h = 1.6, kind = "window", style = "boarded", out_sign = 1.0}], 1.0)
	for fl in [[F1, uh1, "plaster"], [F2, uh2, "wallpaper"]]:
		var ops := []
		for zc in [2.4, 7.7, 13.0, 18.4]:
			ops.append({a = zc, w = 1.0, b = 0.85, h = 1.8, kind = "window", style = ["glass", "broken", "dirty", "boarded"][k.rng.randi() % 4], out_sign = 1.0})
		_ext_wall(k, V(0, 0), V(0, D), fl[0], fl[1], "brick_buff", fl[2], ops, 1.0)
		await step()
	# frente — pavimentos superiores (o térreo é feito em _facade)
	for fl in [[F1, uh1, "plaster"], [F2, uh2, "plaster_cracked"]]:
		var fops := []
		for xc in [1.4, 4.0, 7.0, 8.8, 10.3]:
			fops.append({a = xc, w = 1.05, b = 0.8, h = 1.95, kind = "window", style = ["glass", "dirty", "broken"][k.rng.randi() % 3], out_sign = -1.0})
		_ext_wall(k, V(0, 0), V(W, 0), fl[0], fl[1], "brick_buff", fl[2], fops, -1.0)
		await step()


# ======================================================================= fachada

func _facade(k: BuildKit) -> void:
	k.group = "ext"
	k.grime = false
	var gh := F1 - F0
	# pilares de tijolo vermelho (4) — a parede toda é aberta entre eles
	var piers := [[0.0, 0.9], [3.7, 4.6], [7.4, 8.3], [11.1, 12.0]]
	for pr in piers:
		k.box(P(pr[0], F0 - 0.1, -0.06), P(pr[1], F1, T_OUT), "brick_red", "concrete")
		k.box(P(pr[0] - 0.04, F0 - 0.1, -0.1), P(pr[1] + 0.04, F0 + 0.5, T_OUT), "stone_trim", "none", false)
		k.box(P(pr[0] - 0.05, F0 + 2.75, -0.12), P(pr[1] + 0.05, F0 + 2.95, 0.02), "stone_trim", "none", false)
	var bays := [[0.9, 3.7], [4.6, 7.4], [8.3, 11.1]]
	var infill := ["metal_red", "metal_grey_door", "plywood"]
	for i in bays.size():
		var bx0: float = bays[i][0]
		var bx1: float = bays[i][1]
		var cx := (bx0 + bx1) * 0.5
		var r := (bx1 - bx0) * 0.5
		var spring := F0 + 2.9
		k.arch(P(cx, spring, T_OUT * 0.5 - 0.03), Vector3.RIGHT, r, T_OUT + 0.06, 0.32, F1, "brick_red", "brick_red", 16)
		k.fan_window(P(cx, spring, 0.22), Vector3.RIGHT, r - 0.02, "rust", "glass_dirty")
		# travessa no nível da imposta
		k.box(P(bx0, spring - 0.12, 0.14), P(bx1, spring + 0.02, 0.3), "metal_painted_rust", "none", false)
		# fechamento do vão (chapas / compensado)
		if i == 0:
			k.box(P(bx0, F0, 0.2), P(1.3, spring - 0.12, 0.24), infill[i], "metal")
			k.box(P(2.25, F0, 0.2), P(bx1, spring - 0.12, 0.24), infill[i], "metal")
			k.box(P(1.3, F0 + 2.2, 0.2), P(2.25, spring - 0.12, 0.24), infill[i], "metal")
		elif i == 2:
			# compensado com uma tábua arrancada: passagem agachado (1,0 m)
			k.box(P(bx0, F0, 0.2), P(bx0 + 0.95, spring - 0.12, 0.24), "plywood", "wood")
			k.box(P(bx0 + 1.85, F0, 0.2), P(bx1, spring - 0.12, 0.24), "plywood", "wood")
			k.box(P(bx0 + 0.95, F0 + 1.15, 0.2), P(bx0 + 1.85, spring - 0.12, 0.24), "plywood", "wood")
			k.box(P(bx0 + 1.0, F0 + 0.02, 0.4), P(bx0 + 1.9, F0 + 0.06, 1.7), "plywood", "none", false)
		else:
			k.box(P(bx0, F0, 0.2), P(bx1, spring - 0.12, 0.24), infill[i], "metal")
		if i == 1:
			k.box(P(cx - 0.2, F0 + 1.1, 0.17), P(cx + 0.2, F0 + 1.16, 0.2), "rust", "none", false)
	# porta vermelha estreita (trancada) no 1º vão — detalhe do vídeo
	var red := Door.new().setup("banco_porta_frente", 0.95, 2.2, {style = "metal", leaf_mat = "metal_red", locked_key = "chave_banco_frente", swing = -1.0, label_name = "porta da frente"})
	red.position = P(1.3, F0, 0.22)
	add_child(red)
	await step()
	# frisos e cornijas
	k.box(P(-0.18, F1 - 0.1, -0.2), P(W + 0.18, F1 + 0.32, 0.1), "stone_trim", "none", false)
	k.box(P(-0.1, F1 + 0.32, -0.14), P(W + 0.1, F1 + 0.42, 0.05), "stone_trim", "none", false)
	k.box(P(-0.35, RF + 0.35, -0.38), P(W + 0.35, RF + 0.8, D + 0.35), "stone_trim", "concrete")
	k.box(P(-0.2, RF + 0.8, -0.2), P(W + 0.2, RF + 1.3, 0.1), "brick_buff", "concrete")
	k.box(P(-0.2, RF + 0.8, D - 0.1), P(W + 0.2, RF + 1.3, D + 0.2), "brick_buff", "concrete")
	k.box(P(-0.2, RF + 0.8, 0.1), P(0.1, RF + 1.3, D - 0.1), "brick_buff", "concrete")
	k.box(P(W - 0.1, RF + 0.8, 0.1), P(W + 0.2, RF + 1.3, D - 0.1), "brick_buff", "concrete")
	k.box(P(-0.25, RF + 1.3, -0.25), P(W + 0.25, RF + 1.4, 0.15), "stone_trim", "none", false)
	# pequena cornija entre o 2º e 3º pavimento
	k.box(P(-0.1, F2 - 0.05, -0.12), P(W + 0.1, F2 + 0.12, 0.05), "stone_trim", "none", false)
	# letreiro gravado
	label("THE VAN BLARCOM BLDG", P(W * 0.5, F1 + 0.12, -0.21), 0.0, 64, Color(0.3, 0.28, 0.24), 0.007)
	# manchas na fachada
	k.decal(P(2.0, F1 + 2.0, -0.02), Vector3(0, 0, -1), Vector2(2.0, 3.5), "decal_grime", 0.4)
	k.decal(P(9.5, F2 + 2.4, -0.02), Vector3(0, 0, -1), Vector2(2.6, 3.0), "decal_grime", 0.4)
	k.decal(P(6.0, F0 + 1.2, -0.12), Vector3(0, 0, -1), Vector2(2.8, 1.8), "decal_graffiti_1", 0.5)
	k.decal(P(W + 0.02, F0 + 1.5, 6.0), Vector3(1, 0, 0), Vector2(3.0, 2.0), "decal_graffiti_0", 0.5)
	add_photo_target("banco_fachada", "Fachada do Banco Van Blarcom", "Três arcos de tijolo vermelho, todos fechados com chapas. Construído pela Van Blarcom Company.", P(6.0, F0 + 3.0, 0.0), 4.0)
	# portaria dos fundos: porta cinza (aberta pelos exploradores)
	var back := Door.new().setup("banco_porta_fundos", 0.98, 2.12, {style = "metal", leaf_mat = "metal_grey_door", swing = 1.0, label_name = "porta dos fundos", start_open = 0.3})
	back.position = P(2.31, F0, D - 0.1)
	add_child(back)
	# degraus de concreto no beco
	k.box(P(1.9, -0.05, D), P(3.7, F0, D + 0.9), "concrete_damaged", "concrete")


# ======================================================================= escadas

func _stairs(k: BuildKit) -> void:
	k.group = "int"
	# lances: A (x 10.15..11.5) sobe para +z; patamar no fundo; B (x 8.6..9.95) sobe para -z
	var levels := [[F0, F1, 3.36], [F1, F2, 2.52]]
	for lv in levels:
		var y0: float = lv[0]
		var y1: float = lv[1]
		var run: float = lv[2]
		var half := (y1 - y0) * 0.5
		var a_start := P(10.82, y0, 14.3)
		k.stairs(a_start, Vector3.BACK, 1.35, half, run, "concrete_wall", "ceiling", "wood_dark")
		var land_z0 := 14.3 + run
		k.box(P(8.55, y0 + half - 0.25, land_z0), P(11.62, y0 + half, D - 0.3), "concrete_wall", "concrete")
		var b_start := P(9.27, y0 + half, land_z0 + run - 0.04 + 0.0)
		b_start.z = OZ + 15.9 + run
		k.stairs(b_start, Vector3.FORWARD, 1.35, half, run, "concrete_wall", "ceiling", "wood_dark")
		# balaústres internos (madeira escura, como no vídeo)
		k.railing(P(10.05, y0, 14.3), P(10.05, y0 + half, 14.3 + run), 0.9, "wood_dark", "wood_dark", 0.15)
		k.railing(P(10.05, y0 + half, 15.9 + run), P(10.05, y1, 15.9), 0.9, "wood_dark", "wood_dark", 0.15)
		# corrimão de parede (leste)
		k.wall_handrail(P(11.6, y0 + 0.9, 14.3), P(11.6, y0 + half + 0.9, 14.3 + run))
		# luz de serviço quebrada: bocal preso embaixo do patamar do lance seguinte (o 2º lance não tem
		# nada acima a não ser a cobertura, então só o 1º patamar recebe a luminária)
		if y0 == F0:
			Props.hang(self, "pull_chain_light_socket", P(10.0, F1 + (F2 - F1) * 0.5 - 0.25, 19.5))
	# guarda-corpos do poço (pavimentos superiores) — vista de cima do vídeo (09:04)
	for y in [F1, F2]:
		k.railing(P(8.4, y, 15.9), P(8.4, y, D - 0.4), 0.95, "wood_dark", "wood_dark", 0.13)
	k.railing(P(10.05, F2, 15.9), P(11.6, F2, 15.9), 0.95, "wood_dark", "wood_dark", 0.13)
	# pintura vermelha descascada nos degraus do 2º lance (como nas escadas vermelhas do vídeo)
	k.decal(P(10.8, F1 + 0.8, 15.5), Vector3(-1, 0, 0), Vector2(1.6, 2.5), "decal_water_stain", 0.5)
	k.decal(P(11.62, F0 + 2.0, 17.0), Vector3(-1, 0, 0), Vector2(3.0, 3.0), "decal_mold", 0.4)
	add_photo_target("banco_escada", "Poço da escada", "A escada em L do banco, com balaústres de madeira escura. Olhando para baixo, o poço some na escuridão.", P(10.0, F1 + 1.0, 18.0), 3.0)
	await step()


# ======================================================================= térreo

func _ground_floor(k: BuildKit) -> void:
	k.group = "int"
	k.grime = true
	k.floor_y = F0
	var h := F1 - F0 - 0.3
	# parede do salão (z = 12) entre salão e fundos, com passagem e porta do cofre
	k.wall(V(0.34, 12.0), V(8.4, 12.0), F0, h, 0.2, "plaster_worn", [
		{a = 1.2, w = 1.3, b = 0.0, h = 2.2, kind = "hole"},
		{a = 5.0, w = 0.95, b = 0.0, h = 2.1, kind = "door"}])
	# cofre (paredes grossas de concreto)
	k.wall(V(0.34, 16.2), V(4.6, 16.2), F0, h, 0.5, "concrete_wall")
	k.wall(V(4.6, 12.0), V(4.6, 16.2), F0, h, 0.5, "concrete_wall")
	k.box(P(0.34, F0 + 2.6, 12.1), P(4.4, F1 - 0.3, 16.0), "concrete_wall", "concrete")
	# porta do cofre (redonda simulada: folha grossa com volante)
	var vault := Door.new().setup("banco_cofre", 1.3, 2.2, {style = "metal", leaf_mat = "metal_painted_rust", thickness = 0.28, locked_key = "chave_cofre", open_angle = 95.0, swing = 1.0, label_name = "porta do cofre"})
	vault.position = P(1.55, F0, 11.95)
	add_child(vault)
	# caixas de depósito (parede de gavetinhas) dentro do cofre
	for row in 7:
		for col in 6:
			var bx := 0.5 + col * 0.62
			var by := F0 + 0.3 + row * 0.32
			k.box(P(bx, by, 15.6), P(bx + 0.58, by + 0.29, 15.95), "metal_painted_rust", "metal", true, 0.75 + 0.25 * k.rng.randf())
			k.box(P(bx + 0.24, by + 0.12, 15.55), P(bx + 0.34, by + 0.16, 15.6), "metal_plate", "none", false)
	var caixa := Pickup.new().setup("banco_caixa117", "Caixa 117 (fotografias)",
		"Fotografias antigas, todas deste prédio.",
		"", "Dezenas de fotografias, todas tiradas dentro deste prédio, em épocas diferentes — dá para ver pelo papel de parede, pelas roupas, pela luz. Em todas elas, no fundo do corredor do 3º pavimento, há alguém parado. Sempre no mesmo lugar. Sempre de frente.")
	caixa.position = P(2.4, F0 + 0.02, 14.0)
	add_child(caixa)
	add_photo_target("banco_cofre", "Cofre do banco", "A porta do cofre, enferrujada e emperrada. Dentro, a parede de caixas de depósito.", P(2.2, F0 + 1.2, 12.5), 2.0)
	await step()
	# parede leste da sala dos fundos (x = 8.4, z 16.2..21.66) e divisão z = 16.2 (4.6..8.4)
	k.wall(V(8.4, 16.2), V(8.4, D - 0.34), F0, h, 0.2, "plaster_worn")
	k.wall(V(4.6, 16.2), V(8.4, 16.2), F0, h, 0.2, "plaster_damaged", [{a = 1.4, w = 1.0, b = 0.0, h = 2.1, kind = "door"}])
	var d1 := Door.new().setup("banco_t_fundos", 0.92, 2.05, {swing = -1.0, start_open = 0.6})
	d1.position = P(6.0, F0, 16.2)
	add_child(d1)
	var d2 := Door.new().setup("banco_t_salao", 0.92, 2.05, {swing = 1.0})
	d2.position = P(5.36, F0, 12.0)
	add_child(d2)
	# escada para o porão (sala dos fundos, desce para -x)
	k.stairs(P(7.95, BS, 21.0), Vector3.LEFT, 1.25, F0 - BS, 3.2, "concrete_damaged", "ceiling", "")
	k.railing(P(4.6, F0, 20.3), P(8.05, F0, 20.3), 0.95, "rust", "rust", 0.14)
	await step()
	# balcão dos caixas com grades
	k.box(P(0.8, F0, 6.7), P(7.6, F0 + 1.05, 7.3), "wood_dark", "wood")
	k.box(P(0.75, F0 + 1.05, 6.62), P(7.65, F0 + 1.11, 7.38), "marble", "none", false)
	var bx2 := 0.85
	while bx2 < 7.55:
		var in_gap := false
		for g in [[1.9, 2.6], [4.0, 4.7], [6.1, 6.8]]:
			if bx2 > g[0] and bx2 < g[1]:
				in_gap = true
		if not in_gap:
			k.box(P(bx2, F0 + 1.11, 6.98), P(bx2 + 0.02, F0 + 2.35, 7.0), "rust", "none", false)
		bx2 += 0.1
	k.box(P(0.8, F0 + 2.35, 6.92), P(7.6, F0 + 2.42, 7.06), "wood_dark", "none", false)
	k.add_collider(Transform3D(Basis(), P(4.2, F0 + 1.7, 7.0)), Vector3(6.8, 1.3, 0.1), "metal")
	label("TELLER  2", P(3.25, F0 + 2.55, 6.9), PI, 40, Color(0.8, 0.72, 0.5), 0.006)
	label("TELLER  3", P(5.45, F0 + 2.55, 6.9), PI, 40, Color(0.8, 0.72, 0.5), 0.006)
	Props.spawn(self, "CashRegister_01", P(2.3, F0 + 1.11, 7.05), PI, 1.0, true, "metal")
	Props.hang(self, "Chandelier_01", P(4.2, F1 - 0.3, 3.5))
	add_photo_target("banco_balcao", "Balcão dos caixas", "O balcão dos caixas ainda tem as grades. Uma caixa registradora ficou para trás.", P(4.2, F0 + 1.5, 7.0), 2.5)
	# escritório atrás do balcão
	var desk := Furniture.new().setup("banco_mesa_gerente", "desk", "wood_dark", [
		{drawer = 1, id = "chave_banco_frente", name = "Chave da porta da frente", desc = "Chave de latão com etiqueta: 'FRENTE'."},
		{drawer = 2, id = "banco_memo_1987", name = "Memorando (1987)", desc = "", note = "MEMORANDO INTERNO — 14/06/1987\nAssunto: caixa de depósito 117.\nO Sr. Halvorsen insiste que a caixa 117 não seja aberta em hipótese alguma, nem mesmo na auditoria. Ele guarda a única chave. Solicito que a gerência registre a recusa formalmente.\n— L. Kowalski"}])
	desk.position = P(2.4, F0, 9.6)
	add_child(desk)
	Props.spawn(self, "drawer_cabinet", P(0.75, F0, 10.8), PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "WoodenChair_01", P(2.6, F0, 8.8), 0.4, 1.0, true)
	Props.spawn(self, "metal_office_desk", P(6.0, F0, 9.4), 0.0, 1.0, true, "metal")
	var chair := Props.spawn(self, "SchoolChair_01", P(6.2, F0, 10.3), PI - 0.2, 1.0, true)
	if chair:
		chair.add_to_group("movable_anomaly")
	Props.spawn(self, "clipboard", P(5.8, F0 + 0.76, 9.3), 0.4, 1.0, false)
	Props.spawn(self, "binder_notebook", P(6.4, F0 + 0.76, 9.5), 1.2, 1.0, false)
	_batteries("pilhas_banco_mesa", P(5.5, F0 + 0.76, 9.2))
	Props.spawn(self, "wall_clock", P(4.2, F0 + 3.0, 11.85), PI, 1.0, false)
	await step()
	# sala dos fundos: depósito
	Props.spawn(self, "steel_frame_shelves_01", P(0.8, F0, 19.0), PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "cardboard_box_01", P(1.3, F0, 17.2), 0.3, 1.0, true)
	Props.spawn(self, "cardboard_box_01", P(1.5, F0, 17.8), 1.1, 0.8, true)
	Props.spawn(self, "Barrel_01", P(3.8, F0, 17.0), 0.0, 1.0, true, "metal")
	Props.spawn(self, "plastic_broom", P(7.9, F0, 16.6), 0.5, 1.0, false)
	Props.spawn(self, "trashbag", P(6.4, F0, 18.8), 2.0, 1.0, false)
	# sujeira e entulho
	_dress_room(k, 0.4, 0.4, 11.6, 6.5, F0, 1.2, "leaves")
	_dress_room(k, 0.4, 7.4, 8.3, 11.9, F0, 1.0, "paper")
	_dress_room(k, 0.4, 16.3, 8.3, 21.6, F0, 1.0, "rubble")
	k.decal(P(6.0, F0 + 1.5, 11.89), Vector3(0, 0, -1), Vector2(1.6, 2.2), "decal_graffiti_2", 0.4)
	add_anomaly("figure", P(6.8, F0, 10.8))
	await step()


# ======================================================================= pavimentos superiores

func _upper_floor(k: BuildKit, y: float, idx: int) -> void:
	k.group = "int"
	k.grime = true
	k.floor_y = y
	var h := (F2 - F1 - 0.3) if idx == 1 else (RF - F2)
	var wm := "plaster" if idx == 1 else "plaster_cracked"
	var cw := 6.6     # parede oeste do corredor
	var ce := 8.4     # parede leste do corredor
	var west_rooms := [[0.34, 5.6], [5.6, 10.8], [10.8, 16.2], [16.2, 21.66]]
	var east_rooms := [[0.34, 6.9], [6.9, 14.0]]
	# parede do corredor (oeste) com portas
	var ops := []
	for i in west_rooms.size():
		var r: Array = west_rooms[i]
		ops.append({a = r[1] - 0.34 - 1.3 - 0.0, w = 0.92, b = 0.0, h = 2.08, kind = "door"})
	k.wall(V(cw, 0.34), V(cw, 21.66), y, h, 0.16, wm, ops)
	var ops_e := []
	for r in east_rooms:
		ops_e.append({a = r[1] - 0.34 - 1.3, w = 0.92, b = 0.0, h = 2.08, kind = "door"})
	k.wall(V(ce, 0.34), V(ce, 14.0), y, h, 0.16, wm, ops_e)
	k.wall(V(ce, 14.0), V(W - 0.34, 14.0), y, h, 0.16, wm)
	# divisões entre salas
	for i in range(1, west_rooms.size()):
		var z: float = west_rooms[i][0]
		var holes := []
		if idx == 2 and i == 2:
			holes.append({a = 2.0, w = 0.7, b = 0.4, h = 0.9, kind = "hole"})   # buraco na parede (vídeo 15:44)
		k.wall(V(0.34, z), V(cw, z), y, h, 0.14, "plaster_worn" if i % 2 == 0 else wm, holes)
	k.wall(V(ce, 6.9), V(W - 0.34, 6.9), y, h, 0.14, wm)
	await step()
	# portas das salas
	var door_i := 0
	for i in west_rooms.size():
		var r: Array = west_rooms[i]
		var zc: float = r[1] - 1.3
		var id := "banco_p%d_o%d" % [idx + 1, i]
		if idx == 2 and i == 1:
			continue  # porta arrancada (encostada na parede)
		var d := Door.new().setup(id, 0.9, 2.04, {swing = -1.0, start_open = [0.0, 0.25, 0.9, 0.0][(i + idx) % 4], panel_mat = "plywood"})
		d.position = P(cw, y, zc)
		d.rotation.y = -PI * 0.5
		add_child(d)
		door_i += 1
	for i in east_rooms.size():
		var r2: Array = east_rooms[i]
		var zc2: float = r2[1] - 1.3
		var d2 := Door.new().setup("banco_p%d_l%d" % [idx + 1, i], 0.9, 2.04, {swing = 1.0, start_open = [0.7, 0.0][(i + idx) % 2]})
		d2.position = P(ce, y, zc2)
		d2.rotation.y = -PI * 0.5
		add_child(d2)
	if idx == 2:
		# porta caída no chão
		var fallen_kit := k
		fallen_kit.box_xf(Transform3D(Basis(Vector3(0, 0, 1), 1.35), P(6.15, y + 0.98, 8.4)), Vector3(2.0, 0.05, 0.9), "wood_dark", "", false)
	await step()
	# rodapés no corredor
	k.baseboard(P(cw + 0.08, y, 0.4), P(cw + 0.08, y, 21.6), Vector3(1, 0, 0))
	k.baseboard(P(ce - 0.08, y, 0.4), P(ce - 0.08, y, 14.0), Vector3(-1, 0, 0))
	# luminárias de teto (sem energia)
	for z in [3.0, 9.0, 15.0, 20.0]:
		k.box(P(7.35, y + h - 0.06, z - 0.15), P(7.65, y + h, z + 0.15), "lamp_off", "none", false)
	# manchas e entulho no corredor (corredor longo do vídeo)
	for z in range(2, 21, 3):
		k.decal(P(cw + 0.09, y + k.rng.randf_range(1.0, 2.2), z + k.rng.randf()), Vector3(1, 0, 0), Vector2(k.rng.randf_range(1.0, 2.0), k.rng.randf_range(1.2, 2.0)), ["decal_water_stain", "decal_grime", "decal_mold"][k.rng.randi() % 3], 0.3)
		k.decal(P(ce - 0.09, y + k.rng.randf_range(1.0, 2.2), z + k.rng.randf()), Vector3(-1, 0, 0), Vector2(k.rng.randf_range(1.0, 2.0), 1.6), ["decal_water_stain", "decal_grime"][k.rng.randi() % 2], 0.3)
	_dress_room(k, cw + 0.1, 0.4, ce - 0.1, 21.6, y, 1.2, "paper")
	await step()

	# conteúdo das salas
	var rng := k.rng
	if idx == 1:
		# 2º pavimento: apartamentos/escritórios convertidos
		_bedroom(k, 0.34, 0.34, cw, 5.6, y, "banco_201")
		_dress_room(k, 0.4, 5.7, cw - 0.1, 10.7, y, 1.0, "leaves")
		var ch := Props.spawn(self, "WoodenChair_01", P(3.3, y, 8.2), 1.3, 1.0, true)
		if ch:
			ch.add_to_group("movable_anomaly")
		Props.spawn(self, "Television_01", P(1.0, y, 6.4), 0.9, 1.0, true)
		Props.spawn(self, "Sofa_01", P(1.0, y, 9.0), PI * 0.5, 1.0, true)
		_dress_room(k, 0.4, 10.9, cw - 0.1, 16.1, y, 1.3, "rubble")
		Props.spawn(self, "Barrel_01", P(2.0, y, 12.0), 0.2, 1.0, true, "metal")
		Props.spawn(self, "cement_bag", P(3.6, y, 14.8), 0.6, 1.0, true)
		Props.spawn(self, "wooden_ladder", P(0.6, y, 13.6), PI * 0.5, 1.0, false)
		var aviso := Pickup.new().setup("banco_aviso_despejo", "Aviso de desocupação", "", "",
			"PREFEITURA DE CLEVELAND — DEPARTAMENTO DE OBRAS\nAos ocupantes do Edifício Van Blarcom:\nPor determinação desta secretaria, o imóvel será lacrado em 1º de março de 2009 por risco estrutural. Todos os ocupantes deverão desocupar as unidades até esta data. A permanência no local após o lacre é crime.")
		aviso.position = P(4.0, y + 0.01, 3.2)
		add_child(aviso)
		_dress_room(k, 0.4, 16.3, cw - 0.1, 21.6, y, 1.0, "leaves")
		Props.spawn(self, "ArmChair_01", P(1.5, y, 20.0), 0.6, 1.0, true)
		Props.spawn(self, "vintage_suitcase", P(4.2, y, 18.0), 0.2, 1.0, true)
		# leste
		_dress_room(k, ce + 0.1, 0.4, W - 0.4, 6.8, y, 1.0, "paper")
		Props.spawn(self, "metal_office_desk", P(10.0, y, 3.0), PI * 0.5, 1.0, true, "metal")
		Props.spawn(self, "SchoolChair_01", P(9.3, y, 3.4), 0.8, 1.0, true)
		Props.spawn(self, "book_encyclopedia_set_01", P(10.0, y + 0.76, 2.6), 0.2, 1.0, false)
		_dress_room(k, ce + 0.1, 7.0, W - 0.4, 13.9, y, 1.0, "rubble")
		Props.spawn(self, "steel_frame_shelves_01", P(11.2, y, 10.0), -PI * 0.5, 1.0, true, "metal")
		Props.spawn(self, "wooden_bucket_01", P(9.4, y, 12.5), 0.0, 1.0, true)
		Props.spawn(self, "plastic_bottle_gallon", P(9.0, y, 8.2), 0.0, 1.0, false)
	else:
		# 3º pavimento
		_bedroom(k, 0.34, 0.34, cw, 5.6, y, "banco_301")
		# banheiro (sala oeste 2): azulejo
		k.box(P(0.36, y, 5.62), P(cw - 0.1, y + 0.012, 10.78), "tile_floor", "concrete", false)
		k.box(P(0.36, y + 0.012, 5.7), P(0.5, y + 1.4, 10.7), "tile_floor", "none", false)
		k.box(P(0.5, y, 6.0), P(2.2, y + 0.55, 6.8), "paint_white", "concrete")
		k.box(P(0.55, y + 0.45, 6.05), P(2.15, y + 0.56, 6.75), "black", "none", false)
		k.box(P(3.5, y + 0.75, 5.7), P(4.1, y + 0.9, 6.15), "paint_white", "none", false)
		_dress_room(k, 0.4, 5.7, cw - 0.1, 10.7, y, 1.3, "rubble")
		# sala com teto desabado (luz do céu entra durante o dia)
		k.debris(P(3.1, y, 13.2), 1.6, 160, "plaster_damaged", 0.35)
		k.debris(P(3.1, y, 13.2), 1.1, 50, "concrete_damaged", 0.5)
		k.box(P(2.3, y, 12.4), P(3.9, y + 0.35, 14.0), "concrete_damaged", "debris", true, 0.8)
		_dress_room(k, 0.4, 10.9, cw - 0.1, 16.1, y, 1.0, "leaves")
		Urban.scatter(self, "weed_plant_02", R(2.0, 12.0, 4.0, 14.4), 6, y + 0.35, 0.5, 0.9, [], 40.0, false, rng)
		add_photo_target("banco_teto", "Teto desabado", "Parte da cobertura desabou. A chuva entra há anos e o mato começou a crescer sobre o entulho.", P(3.1, y + 1.0, 13.2), 2.0)
		# quarto do fundo com guarda-roupa (chave do cofre)
		var wr := Furniture.new().setup("banco_guardaroupa", "wardrobe", "wood_dark", [
			{id = "chave_cofre", name = "Chave do cofre", desc = "Chave pesada de aço. Etiqueta de papel: 'COFRE — NÃO ABRIR'."}])
		wr.position = P(0.75, y, 19.0)
		wr.rotation.y = PI * 0.5
		add_child(wr)
		Props.spawn(self, "old_bed_frame", P(3.8, y, 19.5), 0.0, 1.0, true)
		k.box(P(2.95, y + 0.35, 18.6), P(4.75, y + 0.55, 20.6), "mattress", "wood")
		var diario := Pickup.new().setup("banco_diario", "Página de diário", "", "",
			"Terceira noite seguida ouvindo alguém subir a escada. Às 3 e pouco, sempre. Fui olhar com a lanterna: ninguém. Mas a porta do 302 estava aberta de novo, e eu tranquei ela ontem.\nO Marcus diz que é o vento. Não tem vento no corredor.")
		diario.position = P(4.4, y + 0.56, 19.2)
		add_child(diario)
		_dress_room(k, 0.4, 16.3, cw - 0.1, 21.6, y, 1.0, "paper")
		# leste
		_dress_room(k, ce + 0.1, 0.4, W - 0.4, 6.8, y, 1.2, "rubble")
		var dr := Furniture.new().setup("banco_comoda_302", "dresser", "wood_dark", [
			{drawer = 2, id = "banco_foto_antiga", name = "Fotografia antiga", desc = "Uma família na frente do banco, 1950-e-pouco. Uma das janelas do 3º andar tem um rosto."}])
		dr.position = P(11.3, y, 3.4)
		dr.rotation.y = -PI * 0.5
		add_child(dr)
		Props.spawn(self, "ClassicNightstand_01", P(11.2, y, 5.8), -PI * 0.5, 1.0, true)
		Props.spawn(self, "plastic_monobloc_chair_01", P(9.5, y, 2.0), 2.2, 1.0, true)
		_batteries("pilhas_banco_302", P(10.0, y + 0.01, 4.8))
		_dress_room(k, ce + 0.1, 7.0, W - 0.4, 13.9, y, 1.0, "leaves")
		Props.spawn(self, "wooden_bookshelf_worn", P(11.3, y, 10.5), -PI * 0.5, 1.0, true)
		# a máscara de gás tem a mangueira pendurada 1 m abaixo da origem: fica presa num prego na parede
		Props.spawn(self, "old_gas_mask", P(W - 0.45, y + 1.95, 12.6), -PI * 0.5, 1.0, false)
		Props.spawn(self, "spray_paint_bottles", P(9.2, y, 9.0), 0.2, 1.0, false)
		k.decal(P(ce + 0.09, y + 1.6, 10.0), Vector3(1, 0, 0), Vector2(2.6, 1.8), "decal_graffiti_1", 0.4)
		# fim do corredor do 3º pavimento: ponto de anomalia (as fotografias da caixa 117)
		add_anomaly("figure", P(7.5, y, 21.2))
		add_photo_target("banco_corredor_3", "Corredor do 3º pavimento", "O corredor longo do último andar. A janela no fim deixa entrar um pouco de luz.", P(7.5, y + 1.5, 20.5), 3.0)
	await step()


func _bedroom(k: BuildKit, x0: float, z0: float, x1: float, z1: float, y: float, id: String) -> void:
	Props.spawn(self, "old_bed_frame", P(x0 + 1.4, y, z0 + 2.4), PI * 0.5, 1.0, true)
	k.box(P(x0 + 0.5, y + 0.35, z0 + 1.5), P(x0 + 2.5, y + 0.55, z0 + 3.3), "mattress", "wood")
	k.box_xf(Transform3D(Basis(Vector3.UP, 0.3), P(x0 + 1.5, y + 0.6, z0 + 2.2)), Vector3(1.2, 0.08, 0.9), "cloth", "", false)
	var dr := Furniture.new().setup(id + "_comoda", "dresser", "wood_dark", [])
	dr.position = P(x1 - 0.4, y, z0 + 1.3)   # longe da porta (que fica no fim da parede)
	dr.rotation.y = -PI * 0.5
	add_child(dr)
	Props.spawn(self, "cardboard_box_01", P(x0 + 3.6, y, z0 + 0.7), 0.4, 1.0, true)
	Props.spawn(self, "trashbag", P(x0 + 3.6, y, z0 + 4.4), 1.2, 1.0, false)
	_dress_room(k, x0 + 0.06, z0 + 0.06, x1 - 0.1, z1 - 0.1, y, 1.0, "leaves")


## Sujeira: entulho junto às paredes, manchas, folhas/papéis no piso.
func _dress_room(k: BuildKit, x0: float, z0: float, x1: float, z1: float, y: float, amount: float, kind: String) -> void:
	var rng := k.rng
	var area := (x1 - x0) * (z1 - z0)
	var n := int(area / 6.0 * amount)
	for i in n:
		var edge := rng.randi() % 4
		var p: Vector3
		match edge:
			0: p = P(x0 + 0.25, y, rng.randf_range(z0, z1))
			1: p = P(x1 - 0.25, y, rng.randf_range(z0, z1))
			2: p = P(rng.randf_range(x0, x1), y, z0 + 0.25)
			_: p = P(rng.randf_range(x0, x1), y, z1 - 0.25)
		k.debris(p, 0.5, 14, "plaster_damaged" if rng.randf() < 0.7 else "plaster", 0.14)
	for i in maxi(1, int(area / 10.0)):
		var fp := P(rng.randf_range(x0 + 0.5, x1 - 0.5), y + 0.01, rng.randf_range(z0 + 0.5, z1 - 0.5))
		var tex := "decal_floor_dirt"
		if kind == "leaves" and rng.randf() < 0.6:
			tex = "decal_leaves"
		k.decal(fp, Vector3.UP, Vector2(rng.randf_range(1.5, 3.0), rng.randf_range(1.5, 3.0)), tex, 0.3)
	# manchas nas paredes
	for i in maxi(1, int(area / 14.0)):
		var wall_side := rng.randi() % 2
		if wall_side == 0:
			k.decal(P(x0 + 0.02, y + rng.randf_range(1.2, 2.6), rng.randf_range(z0 + 0.5, z1 - 0.5)), Vector3(1, 0, 0), Vector2(rng.randf_range(0.8, 2.2), rng.randf_range(0.8, 2.0)), ["decal_water_stain", "decal_mold", "decal_cracks"][rng.randi() % 3], 0.25)
		else:
			k.decal(P(rng.randf_range(x0 + 0.5, x1 - 0.5), y + rng.randf_range(1.2, 2.6), z0 + 0.02), Vector3(0, 0, 1), Vector2(rng.randf_range(0.8, 2.2), rng.randf_range(0.8, 2.0)), ["decal_water_stain", "decal_mold", "decal_cracks"][rng.randi() % 3], 0.25)
	if rng.randf() < 0.5 * k.prop_density:
		Props.spawn(self, ["can_rusted", "plastic_bottle_gallon", "trashbag", "cardboard_box_01"][rng.randi() % 4], P(rng.randf_range(x0 + 0.4, x1 - 0.4), y, rng.randf_range(z0 + 0.4, z1 - 0.4)), rng.randf() * TAU, 1.0, false)


# ======================================================================= porão

func _basement(k: BuildKit) -> void:
	k.group = "int_base"
	k.grime = true
	k.floor_y = BS
	var y := BS
	var top := F0 - 0.3
	# colunas de tijolo
	for x in [4.0, 8.0]:
		for z in [5.5, 11.0, 16.5]:
			k.box(P(x - 0.3, y, z - 0.3), P(x + 0.3, top, z + 0.3), "brick_old", "concrete")
	# sala do carvão (blocos) com porta
	k.wall(V(0.4, 7.0), V(4.0, 7.0), y, top - y, 0.2, "cinderblock", [{a = 1.6, w = 0.9, b = 0.0, h = 2.0, kind = "door", trim = "wood_dark"}])
	var cd := Door.new().setup("banco_porao_carvao", 0.88, 1.98, {style = "plain", leaf_mat = "wood_painted", swing = -1.0, start_open = 0.4})
	cd.position = P(2.0, y, 7.0)
	add_child(cd)
	label("CARVÃO", P(2.05, y + 2.35, 7.12), 0.0, 90, Color(0.75, 0.72, 0.66), 0.006)
	k.decal(P(2.0, y + 0.02, 4.5), Vector3.UP, Vector2(3.0, 3.0), "decal_grime", 0.5, Color(0.05, 0.05, 0.05))
	k.debris(P(1.5, y, 3.0), 1.4, 120, "black", 0.18)
	# sala secreta (aparece às vezes): parede A (fechada) / B (com passagem)
	k.wall(V(8.6, 0.4), V(8.6, 4.0), y, top - y, 0.2, "cinderblock")
	var sw := Node3D.new()
	sw.name = "BancoSwapPorao"
	sw.position = P(10.1, y + 1.0, 4.0)
	sw.add_to_group("swap_anomaly")
	add_child(sw)
	var a_node := Node3D.new()
	a_node.name = "A"
	sw.add_child(a_node)
	var b_node := Node3D.new()
	b_node.name = "B"
	sw.add_child(b_node)
	var ka := BuildKit.new(a_node, 7)
	ka.group = "int_swap"
	ka.floor_y = y
	ka.box(Vector3(-1.5, -1.0, -0.1), Vector3(1.5, top - y - 1.0, 0.1), "cinderblock", "concrete")
	ka.finalize()
	var kb := BuildKit.new(b_node, 8)
	kb.group = "int_swap"
	kb.floor_y = y
	kb.box(Vector3(-1.5, -1.0, -0.1), Vector3(-0.45, top - y - 1.0, 0.1), "cinderblock", "concrete")
	kb.box(Vector3(0.45, -1.0, -0.1), Vector3(1.5, top - y - 1.0, 0.1), "cinderblock", "concrete")
	kb.box(Vector3(-0.45, 1.0, -0.1), Vector3(0.45, top - y - 1.0, 0.1), "cinderblock", "concrete")
	kb.door_casing(Vector3(0, -1.0, 0), Vector3.RIGHT, 0.9, 2.0, 0.2, "wood_dark")
	kb.finalize()
	b_node.visible = false
	for c in b_node.get_children():
		if c is StaticBody3D:
			for s in c.get_children():
				if s is CollisionShape3D:
					s.disabled = true
	# dentro da sala secreta: cadeira virada para o canto
	var chair := Props.spawn(self, "WoodenChair_01", P(11.0, y, 1.2), PI * 0.75, 1.0, true)
	if chair:
		chair.add_to_group("movable_anomaly")
	var bilhete := Pickup.new().setup("banco_bilhete_porao", "Bilhete na cadeira", "", "",
		"Se você achou esta sala, ela deixou você entrar.\nNão conte as portas do corredor de cima. Elas mudam quando você conta.")
	bilhete.position = P(10.4, y + 0.01, 1.6)
	add_child(bilhete)
	k.decal(P(11.58, y + 1.4, 1.0), Vector3(-1, 0, 0), Vector2(1.5, 1.5), "decal_cracks", 0.3)
	# canos e conduítes no teto
	for z in [3.0, 12.0, 19.0]:
		k.box(P(0.5, top - 0.35, z - 0.07), P(11.5, top - 0.21, z + 0.07), "rust", "none", false)
	k.box(P(6.0, top - 0.25, 0.5), P(6.1, top - 0.15, 21.5), "metal_plate", "none", false)
	k.box(P(10.6, top - 0.5, 8.0), P(10.75, top - 0.35, 21.0), "rust", "none", false)
	# caldeira antiga
	Urban.prism(k, P(6.0, y, 19.0), 0.8, 2.2, "metal_painted_rust", 6)
	k.box(P(5.9, y + 2.2, 18.9), P(6.1, top, 19.1), "rust", "none", false)
	Props.spawn(self, "Barrel_01", P(2.2, y, 19.5), 0.3, 1.0, true, "metal")
	Props.spawn(self, "Barrel_01", P(2.9, y, 20.4), 1.3, 1.0, true, "metal")
	Props.spawn(self, "worn_metal_rack", P(11.2, y, 9.0), -PI * 0.5, 1.0, true, "metal")
	Props.spawn(self, "wooden_crate_01", P(9.5, y, 13.0), 0.2, 1.0, true)
	Props.spawn(self, "power_box_01", P(0.42, y + 1.5, 12.0), PI * 0.5, 1.0, false)
	Props.spawn(self, "street_rat", P(3.0, y, 14.0), 2.0, 1.0, false)
	# poças
	for pz in [9.0, 14.5]:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(k.rng.randf_range(1.5, 3.0), k.rng.randf_range(1.2, 2.5))
		mi.mesh = pm
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.05, 0.045, 0.04, 0.85)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.roughness = 0.04
		wm.metallic_specular = 0.9
		mi.material_override = wm
		mi.position = P(6.5, y + 0.012, pz)
		add_child(mi)
	_dress_room(k, 0.5, 7.2, 11.5, 21.5, y, 1.4, "rubble")
	add_anomaly("figure", P(11.0, y, 20.5))
	add_photo_target("banco_porao", "Porão do banco", "Colunas de tijolo, canos enferrujados e uma caldeira antiga. Escuro em qualquer hora do dia.", P(6.0, y + 1.2, 18.0), 3.0)
	await step()


func _zones() -> void:
	add_zone("Banco Van Blarcom — salão", P(0.35, F0 - 0.1, 0.35), P(W - 0.35, F1 - 0.3, 14.0), "room", 0.45,
		"loc_banco", "Um banco de 1920 transformado em apartamentos, abandonado desde 2009. Entrada pelos fundos.")
	add_zone("Banco — fundos", P(0.35, F0 - 0.1, 14.0), P(8.4, F1 - 0.3, D - 0.35), "room", 0.05)
	add_zone("Banco — escada", P(8.4, F0 - 0.1, 14.0), P(W - 0.35, RF, D - 0.35), "room", 0.1)
	add_zone("Banco — 2º pavimento", P(0.35, F1, 0.35), P(8.4, F2 - 0.3, D - 0.35), "room", 0.35)
	add_zone("Banco — 2º pavimento (leste)", P(8.4, F1, 0.35), P(W - 0.35, F2 - 0.3, 14.0), "room", 0.4)
	add_zone("Banco — 3º pavimento", P(0.35, F2, 0.35), P(8.4, RF, D - 0.35), "room", 0.4)
	add_zone("Banco — 3º pavimento (leste)", P(8.4, F2, 0.35), P(W - 0.35, RF, 14.0), "room", 0.4)
	add_zone("Banco — porão", P(0.4, BS - 0.1, 0.4), P(W - 0.4, F0 - 0.3, D - 0.4), "basement", 0.0,
		"loc_banco_porao", "O porão do banco. Cheiro de mofo e carvão velho.")
