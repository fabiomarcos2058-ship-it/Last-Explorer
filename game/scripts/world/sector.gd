class_name Sector
extends Node3D
## Base de todo setor do mundo. Um setor constrói sua geometria de forma incremental
## (respeitando um orçamento de ms por frame) para que o streaming não trave o jogo.

signal build_finished

var sector_id: String = ""
var display_name: String = ""
var kit: BuildKit
var budget_ms: int = 6
var is_built: bool = false
var _t0: int = 0
var day_factor: float = 0.0
## Sondas de reflexão só entram na árvore ao fim da construção: com UPDATE_ONCE, uma sonda adicionada
## antes das paredes existirem capturava o céu e o piso refletia o céu como água.
var _pending_probes: Array = []


## Modelos que o streamer deve pré-carregar em thread antes da construção.
func required_models() -> Array:
	return []


func _ready() -> void:
	day_factor = TimeOfDay.daylight_for(GameState.time_index)
	_t0 = Time.get_ticks_msec()
	_run_build()


func _run_build() -> void:
	await _build()
	for pr in _pending_probes:
		var pair: Array = pr
		if is_instance_valid(pair[0]):
			(pair[0] as Node).add_child(pair[1])
	_pending_probes.clear()
	_interior_layers()
	is_built = true
	build_finished.emit()


func _build() -> void:
	pass


## Objetos (modelos, portas, gavetas, coletáveis) dentro de zonas interiores vão para a camada 2,
## a mesma das malhas internas do BuildKit, para não receberem luz dos postes através das lajes.
func _interior_layers() -> void:
	var boxes: Array[AABB] = []
	for a in find_children("Zone_*", "Area3D", true, false):
		for cs in a.get_children():
			if cs is CollisionShape3D and cs.shape is BoxShape3D:
				var sz: Vector3 = (cs.shape as BoxShape3D).size
				boxes.append(AABB((a as Node3D).global_position - sz * 0.5, sz).grow(0.3))
	if boxes.is_empty():
		return
	for gi in find_children("*", "GeometryInstance3D", true, false):
		var g := gi as GeometryInstance3D
		if g.layers == 2 or g.name.begins_with("M_"):
			continue
		var c: Vector3 = g.global_transform * g.get_aabb().get_center()
		for b in boxes:
			if b.has_point(c):
				g.layers = 2
				break

## Ponto de pausa cooperativo: devolve o controle ao motor quando o orçamento estoura.
func step() -> void:
	if Time.get_ticks_msec() - _t0 > budget_ms:
		await get_tree().process_frame
		_t0 = Time.get_ticks_msec()


func new_kit(seed_value: int) -> BuildKit:
	kit = BuildKit.new(self, seed_value)
	return kit


# ---------------------------------------------------------------- zonas internas

## Zona interior: define ambiência sonora, nome do lugar e escurece a luz ambiente
## (ReflectionProbe interior com cor ambiente própria => ambientes fechados não recebem o céu).
func add_zone(zone_name: String, a: Vector3, b: Vector3, ambience: String = "room", window_factor: float = 0.0, discover_id: String = "", discover_text: String = "") -> Area3D:
	var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	var area := Area3D.new()
	area.name = "Zone_" + zone_name.validate_node_name()
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitorable = false
	area.set_meta("zone_name", zone_name)
	area.set_meta("ambience", ambience)
	area.set_meta("interior", true)
	area.set_meta("window", window_factor)
	area.set_meta("discover_id", discover_id)
	area.set_meta("discover_text", discover_text)
	area.add_to_group("zone")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = mx - mn
	cs.shape = sh
	area.position = (mn + mx) * 0.5
	area.add_child(cs)
	area.body_entered.connect(func(b): if b.has_method("enter_zone"): b.enter_zone(area))
	area.body_exited.connect(func(b): if b.has_method("exit_zone"): b.exit_zone(area))
	add_child(area)
	var probe := ReflectionProbe.new()
	# a sonda esmaece dentro de blend_distance a partir das bordas: a caixa passa um pouco das paredes
	# e do piso para que o chão receba o ambiente interno com peso total (antes recebia o céu).
	probe.blend_distance = 0.4
	probe.size = (mx - mn) + Vector3(1.0, 1.0, 1.0)
	probe.interior = true
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	var lit := sqrt(clampf(window_factor * day_factor, 0.0, 1.0))
	var dark := Color(0.006, 0.006, 0.007)
	var day := Color(0.34, 0.325, 0.3)
	probe.ambient_color = dark.lerp(day, lit)
	probe.ambient_color_energy = 1.0
	probe.intensity = lerpf(0.25, 0.8, lit)
	probe.max_distance = 0.0
	probe.cull_mask = 3
	_pending_probes.append([area, probe])
	return area


## Ponto de anomalia usado pelo diretor de terror.
func add_anomaly(kind: String, pos: Vector3, data: Dictionary = {}) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.set_meta("kind", kind)
	m.set_meta("sector", sector_id)
	for k in data.keys():
		m.set_meta(k, data[k])
	m.add_to_group("anomaly")
	add_child(m)
	return m


## Alvo fotográfico: fotografar registra uma descoberta.
## Par de pilhas reserva para a lanterna (coletável).
func _batteries(id: String, pos: Vector3) -> void:
	var b := Pickup.new().setup(id, "Pilhas", "Pilhas tamanho D para a lanterna.", "@pilhas")
	b.position = pos
	b.rotation.y = randf() * TAU
	add_child(b)


func add_photo_target(id: String, title: String, text: String, pos: Vector3, radius: float = 1.5) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.set_meta("id", id)
	m.set_meta("title", title)
	m.set_meta("text", text)
	m.set_meta("radius", radius)
	m.add_to_group("photo_target")
	add_child(m)
	return m


func label(text: String, pos: Vector3, rot_y: float, size: int = 32, color: Color = Color(0.1, 0.1, 0.1), pixel: float = 0.004) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = rot_y
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 900
	add_child(l)
	return l


## Anomalia de troca: nó com filhos "A" (estado normal) e "B" (estado alterado).
## O diretor de terror alterna quando ninguém está vendo. Use kit_a/kit_b retornados para construir.
func add_swap(swap_name: String, pos: Vector3) -> Array:
	var sw := Node3D.new()
	sw.name = swap_name
	sw.position = pos
	sw.add_to_group("swap_anomaly")
	add_child(sw)
	var a_node := Node3D.new()
	a_node.name = "A"
	sw.add_child(a_node)
	var b_node := Node3D.new()
	b_node.name = "B"
	sw.add_child(b_node)
	var ka := BuildKit.new(a_node, hash(swap_name + "a"))
	ka.group = "int_swap"
	var kb := BuildKit.new(b_node, hash(swap_name + "b"))
	kb.group = "int_swap"
	return [sw, ka, kb]


## Finaliza as malhas da troca e aplica o estado salvo.
func finish_swap(sw: Node3D, ka: BuildKit, kb: BuildKit) -> void:
	ka.finalize()
	kb.finalize()
	var show_b: bool = bool(GameState.flags.get("swap_" + sw.name, false))
	var a: Node3D = sw.get_node("A")
	var b: Node3D = sw.get_node("B")
	a.visible = not show_b
	b.visible = show_b
	_swap_collision(a, not show_b)
	_swap_collision(b, show_b)


func _swap_collision(n: Node, on: bool) -> void:
	if n is CollisionShape3D:
		(n as CollisionShape3D).set_deferred("disabled", not on)
	for c in n.get_children():
		_swap_collision(c, on)


## Lâmpada pendurada com corrente que o jogador pode ligar (luz quente, sombra opcional).
func add_pull_light(id: String, pos: Vector3, energy: float = 1.6, rng_m: float = 7.0, start_on: bool = false) -> LightToggle:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.4
	l.shadow_enabled = true
	# o bocal fica encostado no teto (pos = face de baixo da laje); a lâmpada rosqueada logo abaixo dele
	var sock := Props.hang(self, "pull_chain_light_socket", pos)
	var sock_h := Props.aabb_of("pull_chain_light_socket").size.y if sock else 0.1
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	bulb.mesh = sm
	bulb.position = pos + Vector3(0, -sock_h - 0.04, 0)
	add_child(bulb)
	l.position = pos + Vector3(0, -sock_h - 0.12, 0)
	add_child(l)
	var t := LightToggle.new().setup(id, l, bulb, start_on)
	t.position = pos + Vector3(0, -0.4, 0)
	add_child(t)
	return t
