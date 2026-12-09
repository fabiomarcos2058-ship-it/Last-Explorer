extends Node
## Dispara cada evento de terror dentro do banco e relata o resultado (sem janela).
## godot --headless --path game res://dev/horror_test.tscn

func _ready() -> void:
	GameState.new_game(4, 1)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var p: Player = game.player
	while not p.controls_enabled:
		await get_tree().process_frame
	p.global_position = Vector3(-44, 0.2, 24)   # salão dos fundos do banco
	for i in 60:
		await get_tree().physics_frame
	if not p.flashlight_on:
		p.toggle_flashlight()
	print("interior=", p.is_interior(), " estagio=", Horror.stage())
	for ev in ["knock_close", "steps_behind", "close_slam", "lights_out", "figure_approach", "jumpscare", "train_whistle", "flicker", "whisper"]:
		var r = await Horror.call("_ev_" + ev, p)
		print("evento ", ev, " -> ", r)
		for i in 30:
			await get_tree().process_frame
	# aproximação: na rua (espaço aberto), jogador olhando para a frente
	p.global_position = Vector3(-20, 0.2, -2)
	for i in 30:
		await get_tree().physics_frame
	print("evento figure_approach (rua) -> ", Horror._ev_figure_approach(p))
	if is_instance_valid(Horror._approach):
		var d0: float = Horror._approach.global_position.distance_to(p.global_position)
		for i in 600:
			await get_tree().process_frame
		var d1 := -1.0
		if is_instance_valid(Horror._approach):
			d1 = Horror._approach.global_position.distance_to(p.global_position)
		print("aproximacao: ", snappedf(d0, 0.1), " -> ", snappedf(d1, 0.1), " (", Horror._approach_steps, " passos)")
	# bateria: gasta tudo e troca
	GameState.battery = 0.0005
	p._update_flashlight(1.0)
	print("bateria acabou: lanterna_on=", p.flashlight_on, " bat=", GameState.battery)
	await p.reload_batteries()
	print("depois de trocar: bat=", GameState.battery, " reserva=", GameState.spare_batteries, " on=", p.flashlight_on)
	get_tree().quit()