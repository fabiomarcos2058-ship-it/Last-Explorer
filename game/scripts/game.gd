extends Node3D
## Cena principal do jogo: monta ambiente, mundo por setores, jogador, áudio ambiente e interface.

var tod: TimeOfDay
var streamer: SectorStreamer
var player: Player
var hud: HUD
var pause_menu: PauseMenu
var post: ColorRect
var amb_ext: AudioStreamPlayer
var amb_int: AudioStreamPlayer
var loading: CanvasLayer
var loading_label: Label
var _amb_target_int := 0.0
var _interior_ambience := ""


func _ready() -> void:
	name = "Game"
	Horror.reset()
	Horror.enabled = true
	get_tree().paused = false
	_build_loading()
	tod = TimeOfDay.new()
	add_child(tod)
	_build_world_base()
	streamer = SectorStreamer.new()
	add_child(streamer)
	streamer.progress.connect(func(t, r): loading_label.text = "%s\n%d%%" % [t, int(r * 100)])

	player = Player.new()
	player.controls_enabled = false
	var spawn: Dictionary = GameState.SPAWNS[clampi(GameState.spawn_index, 0, GameState.SPAWNS.size() - 1)]
	var pos: Vector3 = spawn.pos
	var yaw: float = spawn.yaw
	if GameState.loading_from_save and GameState.has_save_position:
		pos = GameState.player_pos + Vector3(0, 0.1, 0)
		yaw = GameState.player_yaw
	player.position = pos
	player.yaw = yaw
	player.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(player)

	_build_post()
	hud = HUD.new()
	add_child(hud)
	hud.bind_player(player)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	_build_ambience()
	player.zone_changed.connect(_on_zone)

	await get_tree().process_frame
	await streamer.load_initial(pos)
	# espera física assentar
	player.process_mode = Node.PROCESS_MODE_INHERIT
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.controls_enabled = true
	GameState.loading_from_save = false
	loading.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var t: Dictionary = GameState.time_info()
	hud.show_title("%s" % spawn.name if not GameState.has_save_position else "Exploração retomada", t.name)
	var basic := "WASD: andar  •  Shift: correr  •  Ctrl: agachar  •  Espaço: pular  •  E: interagir  •  J: diário/pauta"
	if GameState.is_dark_time():
		hud.hint("F: lanterna  •  R: trocar pilhas  •  roda do mouse: foco do feixe  •  Q / botão direito: câmera fotográfica\n" + basic)
	else:
		hud.hint(basic + "\nQ / botão direito: câmera fotográfica  •  F: lanterna  •  R: trocar pilhas")


func _build_loading() -> void:
	loading = CanvasLayer.new()
	loading.layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.add_child(bg)
	loading_label = Label.new()
	loading_label.text = "Preparando a exploração..."
	loading_label.set_anchors_preset(Control.PRESET_CENTER)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.add_theme_font_size_override("font_size", 22)
	loading_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.66))
	loading_label.position = Vector2(-200, -30)
	loading_label.size = Vector2(400, 60)
	loading.add_child(loading_label)
	add_child(loading)


## Chão de segurança sob todo o mundo + limites invisíveis + silhueta distante da cidade.
func _build_world_base() -> void:
	var base := Node3D.new()
	base.name = "WorldBase"
	add_child(base)
	var mn := WorldRegistry.WORLD_MIN
	var mx := WorldRegistry.WORLD_MAX
	# chão-proxy contínuo (fica 6 cm abaixo do chão dos setores; furos nos prédios com porão)
	var gk := BuildKit.new(base, 3)
	gk.grime = false
	gk.slab(mn.x - 700, mn.y - 700, mx.x + 700, mx.y + 700, -0.06, 0.1, "grass_ground", "grass_ground", WorldRegistry.FOOTPRINTS, "grass")
	gk.finalize()
	# paredes invisíveis
	for wall in [[Vector3(mn.x - 1, 20, (mn.y + mx.y) * 0.5), Vector3(2, 60, mx.y - mn.y + 10)],
			[Vector3(mx.x + 1, 20, (mn.y + mx.y) * 0.5), Vector3(2, 60, mx.y - mn.y + 10)],
			[Vector3((mn.x + mx.x) * 0.5, 20, mn.y - 1), Vector3(mx.x - mn.x + 10, 60, 2)],
			[Vector3((mn.x + mx.x) * 0.5, 20, mx.y + 1), Vector3(mx.x - mn.x + 10, 60, 2)]]:
		var b := StaticBody3D.new()
		var c2 := CollisionShape3D.new()
		var s2 := BoxShape3D.new()
		s2.size = wall[1]
		c2.shape = s2
		b.position = wall[0]
		b.add_child(c2)
		base.add_child(b)
	# silhueta da cidade ao longe (prédios simples, algumas janelas acesas à noite)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var kit := BuildKit.new(base, 5)
	kit.grime = false
	var lit := GameState.is_dark_time()
	for i in 70:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(420.0, 620.0)
		var c := Vector3(60 + cos(ang) * dist, 0, 60 + sin(ang) * dist)
		var w := rng.randf_range(15, 40)
		var h := rng.randf_range(12, 70) if absf(c.x - 60) < 500 and c.z < 0 else rng.randf_range(8, 30)
		kit.box(c - Vector3(w * 0.5, 0, w * 0.4), c + Vector3(w * 0.5, h, w * 0.4), ["brick_old", "concrete_wall", "brick_buff"][rng.randi() % 3], "none", false, 0.35)
		if lit:
			for j in rng.randi_range(0, 6):
				var wy := rng.randf_range(3, h - 2)
				var wx := rng.randf_range(-w * 0.4, w * 0.4)
				var dir := (Vector3(60, 0, 60) - c).normalized()
				var wc := c + Vector3(wx, wy, 0) + dir * w * 0.45
				kit.box(wc - Vector3(0.7, 0.6, 0.7), wc + Vector3(0.7, 0.6, 0.7), "window_lit", "none", false)
	kit.finalize()


func _build_post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/camera_lens.gdshader")
	post.material = sm
	layer.add_child(post)
	add_child(layer)
	Settings.settings_changed.connect(_apply_post)
	_apply_post()


func _apply_post() -> void:
	(post.material as ShaderMaterial).set_shader_parameter("enabled", 1.0 if Settings.lens_effect else 0.0)
	post.visible = Settings.lens_effect  # desligado = nenhuma cópia de tela


func _build_ambience() -> void:
	amb_ext = AudioStreamPlayer.new()
	amb_int = AudioStreamPlayer.new()
	add_child(amb_ext)
	add_child(amb_int)
	var ext_name := "night_exterior" if GameState.is_dark_time() else "day_exterior"
	amb_ext.stream = _loop("res://assets/audio/ambience/%s.wav" % ext_name)
	amb_ext.volume_db = -10.0
	amb_ext.play()
	_set_interior_ambience("room")
	amb_int.volume_db = -60.0


func _loop(path: String) -> AudioStream:
	var s: AudioStreamWAV = load(path)
	if s:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _set_interior_ambience(kind: String) -> void:
	if kind == _interior_ambience:
		return
	_interior_ambience = kind
	amb_int.stream = _loop("res://assets/audio/ambience/%s.wav" % ("basement" if kind == "basement" else "interior_room"))
	amb_int.play()


## Reverberação no barramento principal conforme o lugar: rua seca, sala com eco curto, porão com eco longo.
## Passos, portas e sustos ganham o "tamanho" do ambiente.
func _set_reverb(kind: String) -> void:
	var rv: AudioEffectReverb = null
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectReverb:
			rv = AudioServer.get_bus_effect(0, i)
	if rv == null:
		rv = AudioEffectReverb.new()
		rv.damping = 0.6
		rv.hipass = 0.15
		AudioServer.add_bus_effect(0, rv)
	match kind:
		"basement":
			rv.room_size = 0.75
			rv.wet = 0.22
			rv.predelay_msec = 40.0
		"outdoor":
			rv.room_size = 0.3
			rv.wet = 0.04
			rv.predelay_msec = 20.0
		_:
			rv.room_size = 0.5
			rv.wet = 0.13
			rv.predelay_msec = 25.0
	rv.dry = 1.0


func _on_zone(zone_name: String, ambience: String, interior: bool) -> void:
	_amb_target_int = 1.0 if interior else 0.0
	var wf := -1.0
	if interior and not player.zones.is_empty() and is_instance_valid(player.zones[-1]):
		wf = float((player.zones[-1] as Node).get_meta("window", 0.3))
	tod.set_interior(wf)
	_set_reverb("outdoor" if not interior else ambience)
	if interior:
		_set_interior_ambience(ambience)
		hud.show_zone(zone_name)


func _process(delta: float) -> void:
	if amb_int == null or amb_ext == null:
		return
	var ki := clampf(db_to_linear(amb_int.volume_db) / 0.5, 0.0, 1.0)
	ki = move_toward(ki, _amb_target_int, delta * 0.6)
	amb_int.volume_db = linear_to_db(maxf(ki * 0.5, 0.0001))
	amb_ext.volume_db = linear_to_db(maxf((1.0 - ki * 0.85) * 0.32, 0.0001))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quicksave"):
		GameState.save_game(0)
	elif event.is_action_pressed("quickload"):
		if GameState.load_game(0):
			get_tree().reload_current_scene()
