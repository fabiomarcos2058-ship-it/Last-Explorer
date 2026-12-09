extends Node
## Perfil de GPU: em uma posição fixa, desliga recursos um a um e mede o tempo de GPU.
## godot --path game res://dev/perf.tscn -- time=1 x=-46 y=0.2 z=15 yaw=1.57

var vp: RID


func _avg(n: int) -> float:
	var s := 0.0
	for i in 15:
		await get_tree().process_frame
	for i in n:
		await get_tree().process_frame
		s += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return s / n


func _set_all(root: Node, cls: String, prop: String, val) -> int:
	var c := 0
	for n in root.find_children("*", cls, true, false):
		n.set(prop, val)
		c += 1
	return c


func _ready() -> void:
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func(): get_tree().quit(2))
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	GameState.new_game(int(args.get("time", "1")), 0)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var p: Player = game.player
	while not p.controls_enabled:
		await get_tree().process_frame
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	p.global_position = Vector3(float(args.get("x", "-46")), float(args.get("y", "0.2")), float(args.get("z", "15")))
	p.yaw = float(args.get("yaw", "1.57"))
	if args.get("flash", "0") == "1":
		p.toggle_flashlight()
	for i in 120:
		await get_tree().process_frame
	var base := await _avg(60)
	print("PERF base ", snappedf(base, 0.1), " fps=", Engine.get_frames_per_second(), " process_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " physics_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1), " cpu_render=", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 0.1), " phys_bodies=", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var env: Environment = game.tod.world_env.environment
	var r := game as Node
	env.glow_enabled = false
	print("PERF -glow ", snappedf(await _avg(60), 0.1))
	env.fog_enabled = false
	print("PERF -fog ", snappedf(await _avg(60), 0.1))
	game.post.visible = false
	print("PERF -post ", snappedf(await _avg(60), 0.1))
	print("PERF decals n=", _set_all(r, "Decal", "visible", false), " ", snappedf(await _avg(60), 0.1))
	print("PERF particles n=", _set_all(r, "GPUParticles3D", "emitting", false), " ", snappedf(await _avg(60), 0.1))
	print("PERF probes n=", _set_all(r, "ReflectionProbe", "visible", false), " ", snappedf(await _avg(60), 0.1))
	game.tod.sun.shadow_enabled = false
	print("PERF -sunshadow ", snappedf(await _avg(60), 0.1))
	print("PERF omni n=", _set_all(r, "OmniLight3D", "visible", false), " spot n=", _set_all(r, "SpotLight3D", "visible", false), " ", snappedf(await _avg(60), 0.1))
	print("PERF multimesh n=", _set_all(r, "MultiMeshInstance3D", "visible", false), " ", snappedf(await _avg(60), 0.1))
	get_viewport().scaling_3d_scale = 0.3
	print("PERF scale0.3 ", snappedf(await _avg(60), 0.1), " fps=", Engine.get_frames_per_second())
	get_tree().quit()