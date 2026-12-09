extends Node
## Captura automática para testes visuais.
## godot --path game res://dev/shots.tscn -- time=4 shots=bank  (salva em ../screenshots/)

const SETS := {
	"street": [
		[Vector3(-20, 1.7, -2), 1.57, 0.0], [Vector3(-40, 1.7, -4), 3.3, 0.05], [Vector3(-60, 1.7, 0), 0.0, 0.0],
	],
	"center": [
		[Vector3(-5, 1.7, 4), PI, 0.05], [Vector3(70, 1.7, -6), 0.3, 0.0], [Vector3(36.5, 1.7, 6.5), PI, 0.15],
	],
	"arcade": [
		[Vector3(60, 1.7, 4), PI, 0.25], [Vector3(81.7, 1.7, 34), 0.0, -0.35], [Vector3(77.5, -1.9, 21), 1.57, 0.0],
		[Vector3(50, -1.9, 16.5), PI, 0.0], [Vector3(60, 1.7, 18), PI, 0.2], [Vector3(60, 13.6, 41), 0.0, -0.25],
		[Vector3(78.5, 2.0, 33.8), PI, 0.3], [Vector3(45, 13.6, 33), 1.57, 0.0], [Vector3(30, 3.0, 22), -1.57, 0.25],
	],
	"houses": [
		[Vector3(9.5, 1.7, -6), 0.0, 0.05], [Vector3(9.0, 2.4, -24), PI, 0.0], [Vector3(30.5, 2.4, -26), 0.0, 0.0],
		[Vector3(9.0, 5.3, -27), 0.0, 0.0], [Vector3(30.0, -0.6, -26), -1.57, 0.0], [Vector3(20, 1.7, -14), 0.0, 0.1],
	],
	"east": [
		[Vector3(121, 1.7, 4), PI, 0.15], [Vector3(108, 1.7, 26), -1.57, 0.1], [Vector3(125, 1.7, -8), 0.0, 0.0], [Vector3(160, 1.7, 2), -1.57, 0.0],
	],
	"woods": [
		[Vector3(150, 3.0, 20), PI, 0.0], [Vector3(196, 4.0, 64), -1.0, 0.0], [Vector3(238, 3.0, 100), -1.57, 0.05],
		[Vector3(262, 2.0, 100), -1.57, 0.0], [Vector3(180, 4.0, 110), PI * 0.75, 0.0], [Vector3(205, 3.0, 72), 0.6 - 1.57, 0.0],
	],
	"bankb": [
		[Vector3(-44, -1.15, 24), 0.0, -0.1], [Vector3(-44, -1.15, 16), 3.14, -0.1], [Vector3(-41, -1.15, 20), 0.0, -0.1],
		[Vector3(-47, -1.15, 25), -1.57, -0.1], [Vector3(-41, -1.15, 25), 1.57, -0.1], [Vector3(-48, -1.15, 29), 0.6, -0.2],
	],
	"tunnel": [
		[Vector3(266, 1.8, 100), -1.57, -0.05], [Vector3(272, 1.8, 99), -1.57, -0.1],
	],
	"bank": [
		[Vector3(-44, 1.7, 3), 3.14, 0.1], [Vector3(-46, 1.7, 15), 1.57, 0.0], [Vector3(-44, 1.7, 11.5), 3.14, 0.0],
		[Vector3(-42.5, 6.2, 18), 0.0, 0.0], [Vector3(-41.5, 6.2, 12), 3.14, 0.0], [Vector3(-46, -1.3, 20), 1.0, 0.0],
	],
}

var out_dir := ""


## Capturas da interface: menu principal, painel de nova exploração, configurações, nota em papel.
func _menu_shots() -> void:
	out_dir = ProjectSettings.globalize_path("res://").path_join("../screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(menu)
	for f in 90:
		await get_tree().process_frame
	await _snap("menu_00")
	menu._new()
	for f in 20:
		await get_tree().process_frame
	await _snap("menu_01")
	menu._settings()
	for f in 20:
		await get_tree().process_frame
	await _snap("menu_02")
	menu.queue_free()
	var hud := HUD.new()
	get_tree().root.add_child.call_deferred(hud)
	var bgc := ColorRect.new()
	bgc.color = Color(0.08, 0.08, 0.09)
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 0
	cl.add_child(bgc)
	get_tree().root.add_child.call_deferred(cl)
	for f in 5:
		await get_tree().process_frame
	hud.show_note("Memorando (1987)", "MEMORANDO INTERNO — 14/06/1987\nAssunto: caixa de depósito 117.\nO Sr. Halvorsen insiste que a caixa 117 não seja aberta em hipótese alguma, nem mesmo na auditoria. Ele guarda a única chave.\n— L. Kowalski")
	for f in 20:
		await get_tree().process_frame
	await _snap("menu_03")
	hud.close_panels()
	hud.show_note("Caderno escolar", "(letra de criança)\nA moça da casa verde fica na janela do porão de noite. Mamãe diz que não tem ninguém lá desde que a Dona Irene foi pro hospital.\nEla acena.")
	for f in 20:
		await get_tree().process_frame
	await _snap("menu_04")
	get_tree().quit()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var fn := out_dir.path_join(name + ".png")
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(fn)
	print("SHOT ", fn)


func _ready() -> void:
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func(): printerr("TIMEOUT"); get_tree().quit(2))
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	if args.get("menu", "0") == "1":
		await _menu_shots()
		return
	var t: int = int(args.get("time", "4"))
	var set_name: String = args.get("shots", "bank")
	var flash: bool = args.get("flash", "1") == "1"
	if args.has("preset"):
		Settings.set_preset(int(args.preset))
	if args.has("breakup"):
		Settings.values["tex_breakup"] = args.breakup == "1"
	out_dir = ProjectSettings.globalize_path("res://").path_join("../screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameState.new_game(t, 0)
	var game: Node = load("res://scenes/home.tscn" if args.get("scene", "") == "home" else "res://scenes/game.tscn").instantiate()
	var has_streamer: bool = args.get("scene", "") != "home"
	get_tree().root.add_child.call_deferred(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var p: Player = game.player
	printerr("[shots] aguardando")
	while not p.controls_enabled:
		await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# nada de janela por cima: o usuário usa o PC enquanto os testes rodam (a janela abre fora da tela, ver --position)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var shots: Array = SETS.get(set_name, SETS.bank)
	if args.has("at"):
		# at=x,y,z,yaw,pitch;x,y,z,yaw,pitch  (posições livres para inspeção)
		shots = []
		for s5 in str(args.at).split(";"):
			var v := s5.split_floats(",")
			shots.append([Vector3(v[0], v[1], v[2]), v[3], v[4] if v.size() > 4 else 0.0])
	var i := 0
	for s in shots:
		p.global_position = s[0] - Vector3(0, 1.5, 0)
		p.velocity = Vector3.ZERO
		p.yaw = s[1]
		p.pitch = s[2]
		if flash and not p.flashlight_on and GameState.is_dark_time():
			p.toggle_flashlight()
		# deixa o streamer carregar setores e a exposição assentar
		var waited := 0
		while waited < 90 or (has_streamer and game.streamer.pending.size() > 0 and waited < 3000):
			await get_tree().process_frame
			waited += 1
			if waited == 90 and has_streamer and game.streamer.pending.size() == 0:
				# um setor pode começar a carregar só agora (o streamer verifica a cada 0.5 s)
				for f in 40:
					await get_tree().process_frame
		if args.has("debug"):
			get_viewport().debug_draw = int(args.debug) as Viewport.DebugDraw
		if args.get("noamb", "0") == "1":
			game.tod.env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
			game.tod.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			game.tod.set_process(false)
		if args.get("nosun", "0") == "1":
			for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				(n as Node3D).visible = false
		if args.get("noprobe", "0") == "1":
			for n in get_tree().root.find_children("*", "ReflectionProbe", true, false):
				(n as Node3D).visible = false
		if args.size() > 3:
			for f2 in 40:
				await get_tree().process_frame
		if args.get("hud", "1") == "0":
			for cl in get_tree().root.find_children("*", "CanvasLayer", true, false):
				(cl as CanvasLayer).visible = false
			await RenderingServer.frame_post_draw
		var ghost: Node3D = null
		if args.get("photo", "0") == "1":
			# câmera erguida + aparição forçada (testa o posicionamento da silhueta e o HUD da pauta)
			p.camera_raised = true
			for f3 in 30:
				await get_tree().process_frame
			ghost = Horror.photo_apparition(p, true)
			print("GHOST ", ghost.global_position if ghost else "nenhum")
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
		var fn := out_dir.path_join("%s_t%d_%02d.png" % [set_name, t, i])
		if DisplayServer.get_name() != "headless":
			var img := get_viewport().get_texture().get_image()
			img.save_png(fn)
		if ghost:
			ghost.queue_free()
		print("SHOT ", fn, " pos=", p.global_position, " mode=", DisplayServer.window_get_mode(), "  fps=", Engine.get_frames_per_second(), "  setores=", game.streamer.loaded.size() if has_streamer else 0, "  draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " objs=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " gpu_ms=", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.1), " cpu_ms=", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), 0.1))
		i += 1
	get_tree().quit()