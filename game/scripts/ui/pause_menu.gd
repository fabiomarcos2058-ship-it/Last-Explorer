class_name PauseMenu
extends CanvasLayer
## Menu de pausa (Esc): continuar, salvar, carregar, configurações, menu principal, sair.

var root: Control
var box: VBoxContainer
var info: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	box.position = Vector2(90, -200)
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	box.add_child(UIStyle.label("PAUSA", 34, UIStyle.ACCENT))
	box.add_child(UIStyle.button("Continuar", resume))
	var save_btn := UIStyle.button("Salvar progresso", func(): GameState.save_game(0); _upd())
	box.add_child(save_btn)
	# em casa (prólogo) não há o que salvar: o jogo salva a partir da exploração
	save_btn.visible = not (get_tree().current_scene and get_tree().current_scene.has_meta("no_save"))
	box.add_child(UIStyle.button("Carregar último salvamento", _load))
	box.add_child(UIStyle.button("Configurações", _settings))
	box.add_child(UIStyle.button("Menu principal", _menu))
	box.add_child(UIStyle.button("Sair do jogo", func(): get_tree().quit()))
	info = UIStyle.label("", 14, UIStyle.DIM)
	box.add_child(info)


func _upd() -> void:
	var s := GameState.save_info(0)
	info.text = ("Último salvamento: " + s) if s != "" else "Nenhum salvamento."
	info.text += "\nSetores carregados: %d   •   FPS: %d" % [_sectors(), Engine.get_frames_per_second()]


func _sectors() -> int:
	var g := get_tree().current_scene
	if g and g.get("streamer"):
		return g.streamer.loaded.size()
	return 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.any_panel_open():
			return
		var cs := get_tree().current_scene
		if cs and cs.has_method("ui_blocking") and cs.ui_blocking():
			return
		if root.visible:
			resume()
		else:
			pause()
		get_viewport().set_input_as_handled()


func pause() -> void:
	root.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_upd()


func resume() -> void:
	for c in root.get_children():
		if c is SettingsMenu:
			return
	root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _settings() -> void:
	box.visible = false
	var s := SettingsMenu.new()
	root.add_child(s)
	s.closed.connect(func(): box.visible = true)


func _load() -> void:
	if GameState.load_game(0):
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/game.tscn")


func _menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
