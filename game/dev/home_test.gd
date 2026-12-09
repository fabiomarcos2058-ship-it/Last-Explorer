extends Node
## Prólogo sem janela: tenta sair sem equipamento, pega tudo, come, abre o PC, sai e confere a cena seguinte.

func _ready() -> void:
	GameState.new_game(4, 1)
	var home: Node = load("res://scenes/home.tscn").instantiate()
	get_tree().root.add_child.call_deferred(home)
	await get_tree().process_frame
	get_tree().current_scene = home
	for i in 20:
		await get_tree().process_frame
	print("cena=", home.name)
	var p: Player = home.player
	home._leave()
	print("saiu sem equipamento? leaving=", home._leaving)
	for n in home.get_children():
		if n is Pickup:
			n.interact(p)
	await get_tree().process_frame
	print("lanterna=", GameState.has_item("lanterna"), " camera=", GameState.has_item("camera"), " reserva=", GameState.spare_batteries)
	home._eat(p)
	home._open_pc()
	print("pc aberto=", home.ui_blocking(), " controles=", p.controls_enabled)
	home._close_pc()
	print("fed=", GameState.flags.get("fed"), " pc fechado=", not home.ui_blocking())
	home._leave()
	var tree := get_tree()
	for i in 240:
		await tree.process_frame
	print("cena depois de sair=", tree.current_scene.name if tree.current_scene else "(trocando)", " prologo_ok=", GameState.flags.get("prologo_ok"), " horror=", Horror.enabled)
	tree.quit()