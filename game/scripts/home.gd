extends Node3D
## Prólogo: o apartamento do streamer, antes de sair para explorar.
## O jogador pode ligar o PC (abrir a live, ver o chat, escolher o destino e ler a pauta),
## comer alguma coisa, pegar lanterna, câmera e pilhas e, por fim, sair pela porta.

const W := 8.0     # largura (x)
const D := 6.0     # profundidade (z)
const H := 2.7

var tod: TimeOfDay
var player: Player
var hud: HUD
var pause_menu: PauseMenu
var pc_ui: CanvasLayer
var chat: RichTextLabel
var viewers_lbl: Label
var dest_lbl: Label
var _chat_t := 0.0
var _viewers := 0
var _leaving := false
var _fade: ColorRect
var _rng := RandomNumberGenerator.new()

const CHAT_NAMES := ["ghost_hunter_77", "mari.lima", "Ze_do_Grau", "urbex_br", "lucas_pp", "noturna",
	"cleveland_rocks", "anaclara_", "tio_jorge", "Bia_medrosa", "vhs_kid", "naosouumfantasma", "joaozin"]
const CHAT_LINES := ["boa noite!!", "vai pra onde hoje?", "leva pilha extra dessa vez kkkk", "a ultima live me deu pesadelo",
	"o banco abandonado de novo?", "cade a lanterna", "cuidado com o porão", "tô com medo e nem saí de casa",
	"faz um tour pelo quarto kkk", "come alguma coisa antes, vai demorar", "primeira vez aqui, salve",
	"liga a câmera direito dessa vez", "dizem que o túnel do trem é amaldiçoado", "mostra as fotos depois",
	"F no chat pro streamer", "manda um salve pro pessoal de SP", "hoje tem fantasma?", "não vai sozinho não mano"]


func _init() -> void:
	set_meta("no_save", true)


func _ready() -> void:
	name = "Home"
	Horror.reset()
	Horror.enabled = false
	get_tree().paused = false
	_rng.randomize()
	tod = TimeOfDay.new()
	add_child(tod)
	_build_room()
	_build_outside()
	_build_interactables()

	player = Player.new()
	player.position = Vector3(3.6, 0.1, 4.6)
	player.yaw = 0.3
	add_child(player)
	hud = HUD.new()
	add_child(hud)
	hud.bind_player(player)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	_build_pc_ui()
	_build_fade()
	var amb := AudioStreamPlayer.new()
	amb.stream = load("res://assets/audio/ambience/interior_room.wav")
	(amb.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	(amb.stream as AudioStreamWAV).loop_end = (amb.stream as AudioStreamWAV).data.size() / 2
	amb.volume_db = -14.0
	add_child(amb)
	amb.play()

	await get_tree().physics_frame
	await get_tree().physics_frame
	tod.set_interior(0.35)
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var t: Dictionary = GameState.time_info()
	hud.show_title("Casa", t.name)
	hud.hint("Antes de sair: pegue a lanterna, a câmera e as pilhas.\nO PC abre a live (chat, destino e pauta). Coma alguma coisa, a noite vai ser longa.\nE: interagir  •  WASD: andar  •  Esc: pausa")


# ======================================================================= construção

func _build_room() -> void:
	var k := BuildKit.new(self, 77)
	k.grime = false
	# piso e teto
	k.slab(-0.1, -0.1, W + 0.1, D + 0.1, 0.0, 0.2, "wood_floor", "wood_floor", [], "wood")
	k.slab(-0.1, -0.1, W + 0.1, D + 0.1, H + 0.15, 0.15, "home_ceiling", "home_ceiling")
	var t := 0.15
	# norte (z = 0): janela grande sobre a mesa do PC e janela da cozinha
	k.wall(Vector2(0, 0), Vector2(W, 0), 0.0, H, t, "home_wall", [
		{a = 1.0, w = 1.2, b = 1.0, h = 1.1, kind = "window", style = "dirty", out_sign = -1.0},
		{a = 4.6, w = 1.6, b = 0.9, h = 1.3, kind = "window", style = "glass", out_sign = -1.0}])
	# sul (z = D): porta de saída
	k.wall(Vector2(0, D), Vector2(W, D), 0.0, H, t, "home_wall", [{a = 6.4, w = 0.95, h = 2.1, kind = "door"}])
	k.wall(Vector2(0, 0), Vector2(0, D), 0.0, H, t, "home_wall")
	k.wall(Vector2(W, 0), Vector2(W, D), 0.0, H, t, "home_wall")
	for bb in [[Vector3(0.08, 0, 0.08), Vector3(W - 0.08, 0, 0.08), Vector3.BACK],
			[Vector3(0.08, 0, D - 0.08), Vector3(6.3, 0, D - 0.08), Vector3.FORWARD],
			[Vector3(0.08, 0, 0.08), Vector3(0.08, 0, D - 0.08), Vector3.RIGHT],
			[Vector3(W - 0.08, 0, 0.08), Vector3(W - 0.08, 0, D - 0.08), Vector3.LEFT]]:
		k.baseboard(bb[0], bb[1], bb[2])
	# folha da porta de saída (fechada; a interação fica no Usable)
	k.box(Vector3(6.43, 0.0, D - 0.06), Vector3(7.33, 2.08, D - 0.02), "wood_dark")
	k.box(Vector3(7.1, 1.0, D - 0.12), Vector3(7.18, 1.06, D - 0.06), "metal_plate", "", false)

	# cozinha (parede oeste): bancada, pia, fogão e geladeira
	k.box(Vector3(0.08, 0, 2.6), Vector3(0.72, 0.86, 4.9), "home_cabinet")
	k.box(Vector3(0.06, 0.86, 2.58), Vector3(0.75, 0.9, 4.92), "marble")
	k.box(Vector3(0.2, 0.84, 3.0), Vector3(0.6, 0.91, 3.55), "metal_plate", "", false)    # pia
	k.box(Vector3(0.12, 0.9, 3.9), Vector3(0.68, 0.92, 4.6), "black", "", false)          # cooktop
	k.box(Vector3(0.08, 0, 5.0), Vector3(0.78, 1.85, 5.82), "fridge")                     # geladeira
	k.box(Vector3(0.78, 1.0, 5.75), Vector3(0.81, 1.5, 5.79), "metal_plate", "", false)  # puxador
	k.box(Vector3(0.08, 1.5, 2.6), Vector3(0.42, 2.2, 4.9), "home_cabinet")                # armário alto

	# mesa do PC (parede norte, sob a janela pequena)
	k.box(Vector3(0.4, 0.72, 0.1), Vector3(2.6, 0.76, 0.85), "wood_dark")
	for lx in [0.45, 2.5]:
		k.box(Vector3(lx, 0, 0.12), Vector3(lx + 0.05, 0.72, 0.83), "metal_plate", "", false)
	k.box(Vector3(2.15, 0.0, 0.2), Vector3(2.4, 0.48, 0.7), "black")                     # gabinete
	k.box(Vector3(1.1, 0.76, 0.18), Vector3(1.9, 0.79, 0.26), "black", "", false)       # base dos monitores
	k.box(Vector3(0.85, 0.85, 0.2), Vector3(2.15, 1.42, 0.24), "black", "", false)      # monitor
	k.box(Vector3(1.15, 0.77, 0.5), Vector3(1.85, 0.79, 0.66), "black", "", false)      # teclado
	k.box(Vector3(1.98, 0.77, 0.52), Vector3(2.05, 0.8, 0.62), "black", "", false)      # mouse
	k.box(Vector3(0.55, 0.76, 0.2), Vector3(0.75, 0.98, 0.34), "black", "", false)      # caixa de som
	k.box(Vector3(1.4, 1.45, 0.18), Vector3(1.6, 1.52, 0.26), "black", "", false)       # webcam
	k.box(Vector3(0.62, 0.76, 0.55), Vector3(0.66, 1.15, 0.59), "metal_plate", "", false)  # braço do microfone
	k.box(Vector3(0.58, 1.12, 0.5), Vector3(0.7, 1.28, 0.64), "black", "", false)       # microfone
	# painel de LED atrás do monitor (luz de "setup")
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.24, 0.53)
	screen.mesh = q
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.05, 0.06, 0.08)
	sm.emission_enabled = true
	sm.emission = Color(0.16, 0.22, 0.4)
	sm.emission_energy_multiplier = 0.6
	screen.material_override = sm
	screen.position = Vector3(1.5, 1.135, 0.245)
	add_child(screen)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.55, 0.65, 1.0)
	glow.light_energy = 0.7
	glow.omni_range = 2.6
	glow.position = Vector3(1.5, 1.1, 0.7)
	add_child(glow)
	var led := OmniLight3D.new()
	led.light_color = Color(0.85, 0.25, 1.0)
	led.light_energy = 0.35
	led.omni_range = 1.8
	led.position = Vector3(1.5, 1.6, 0.12)
	add_child(led)

	# cama (canto nordeste) e criado-mudo
	k.box(Vector3(5.9, 0.25, 0.2), Vector3(7.85, 0.5, 1.75), "mattress")
	k.box(Vector3(6.0, 0.5, 0.3), Vector3(6.55, 0.62, 1.65), "cloth", "", false)
	k.box(Vector3(5.9, 0.0, 0.2), Vector3(7.85, 0.25, 1.75), "wood_dark")
	k.finalize()
	Props.spawn(self, "ClassicNightstand_01", Vector3(5.5, 0, 0.45), 0.0, 1.0, true)
	Props.spawn(self, "Sofa_01", Vector3(4.4, 0, 4.9), PI, 1.0, true)
	Props.spawn(self, "Television_01", Vector3(4.4, 0.55, 2.6), 0.0, 1.0, false)
	Props.spawn(self, "WoodenTable_01", Vector3(4.4, 0, 2.7), 0.0, 0.8, true)
	Props.spawn(self, "plastic_monobloc_chair_01", Vector3(1.5, 0, 1.2), PI, 1.0, true)
	Props.spawn(self, "painted_wooden_cabinet", Vector3(7.6, 0, 3.6), -PI * 0.5, 1.0, true)
	Props.spawn(self, "wall_clock", Vector3(3.2, 2.0, 0.09), 0.0, 1.0, false)
	Props.spawn(self, "cardboard_box_01", Vector3(7.4, 0, 5.2), 0.3, 1.0, true)
	Props.spawn(self, "trashbag", Vector3(1.0, 0, 2.3), 0.0, 0.9, false)

	# luzes: lâmpada do teto (com interruptor) e abajur do criado-mudo
	var ceil_l := OmniLight3D.new()
	ceil_l.light_color = Color(1.0, 0.82, 0.6)
	ceil_l.light_energy = 1.3
	ceil_l.omni_range = 7.5
	ceil_l.shadow_enabled = true
	ceil_l.position = Vector3(4.0, 2.45, 3.0)
	add_child(ceil_l)
	var bulb := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.06
	sp.height = 0.12
	bulb.mesh = sp
	bulb.position = Vector3(4.0, 2.55, 3.0)
	add_child(bulb)
	var sw := LightToggle.new().setup("casa_teto", ceil_l, bulb, true)
	sw.position = Vector3(6.1, 1.25, D - 0.12)
	add_child(sw)
	var plate := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(0.08, 0.12, 0.02)
	plate.mesh = pb
	plate.material_override = Mats.get_mat("wood_white")
	plate.position = Vector3(6.1, 1.25, D - 0.08)
	add_child(plate)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.45)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.0
	lamp.position = Vector3(5.5, 0.95, 0.45)
	add_child(lamp)


func _build_outside() -> void:
	# rua escura do lado de fora das janelas: chão, prédio em frente e um poste
	var k := BuildKit.new(self, 78)
	k.grime = false
	k.slab(-30, -40, 40, -0.1, -3.0, 0.2, "asphalt", "asphalt")
	k.box(Vector3(-20, -3, -26), Vector3(30, 14, -22), "brick_old", "", false)
	var lit := GameState.is_dark_time()
	for i in 14:
		var wx := -14.0 + i * 3.1
		for fy in [0.5, 4.0, 7.5, 11.0]:
			var m := "window_lit" if (lit and _rng.randf() < 0.25) else "glass_dirty"
			k.box(Vector3(wx, fy, -22.05), Vector3(wx + 1.2, fy + 1.4, -21.95), m, "", false)
	k.finalize()
	if lit:
		var lamp := SpotLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.4)
		lamp.light_energy = 3.0
		lamp.spot_range = 16.0
		lamp.spot_angle = 55.0
		lamp.position = Vector3(3.0, 5.0, -8.0)
		lamp.rotation = Vector3(-PI * 0.5, 0, 0)
		add_child(lamp)


func _build_interactables() -> void:
	# PC
	var pc := Usable.new().setup("", func(_p): _open_pc(), Vector3(1.4, 0.8, 0.7))
	pc.prompt_fn = func(): return "[E] Usar o PC" + ("  (ao vivo)" if GameState.flags.get("live", false) else "")
	pc.position = Vector3(1.5, 1.05, 0.45)
	add_child(pc)
	# geladeira: comer
	var fr := Usable.new().setup("", func(p): _eat(p), Vector3(0.6, 1.6, 0.9))
	fr.prompt_fn = func(): return "[E] Abrir a geladeira" if not GameState.flags.get("fed", false) else "Geladeira (já comeu)"
	fr.position = Vector3(0.5, 0.95, 5.4)
	add_child(fr)
	# equipamento
	var lan := Pickup.new().setup("lanterna", "Lanterna", "Lanterna de mão. Funciona com pilhas tamanho D.", "vintage_flashlight", "", 1.0)
	lan.position = Vector3(2.4, 0.77, 0.55)
	lan.rotation.y = 0.6
	add_child(lan)
	var cam := Pickup.new().setup("camera", "Câmera", "A câmera da live. As fotos vão para o diário (J).", "vintage_video_camera", "", 1.0)
	cam.position = Vector3(4.6, 0.72, 2.7)
	add_child(cam)
	var pil := Pickup.new().setup("pilhas_casa", "Pilhas", "Pilhas tamanho D para a lanterna.", "@pilhas")
	pil.position = Vector3(5.5, 0.64, 0.4)
	add_child(pil)
	var pil2 := Pickup.new().setup("pilhas_casa2", "Pilhas", "Pilhas tamanho D para a lanterna.", "@pilhas")
	pil2.position = Vector3(0.35, 0.91, 2.85)
	add_child(pil2)
	# porta de saída
	var door := Usable.new().setup("", func(_p): _leave(), Vector3(1.0, 2.0, 0.3))
	door.prompt_fn = func(): return "[E] Sair para a exploração"
	door.position = Vector3(6.88, 1.05, D - 0.1)
	add_child(door)
	# cama: descansar não faz nada, só uma fala
	var bed := Usable.new().setup("[E] Deitar um pouco", func(_p): hud.notify("Agora não. Se eu deitar, não saio mais hoje."), Vector3(1.9, 0.5, 1.5))
	bed.position = Vector3(6.9, 0.45, 1.0)
	add_child(bed)


# ======================================================================= ações

func _eat(_p: Node) -> void:
	if GameState.flags.get("fed", false):
		hud.notify("Já comi. Melhor não exagerar.")
		return
	GameState.flags["fed"] = true
	var s := AudioStreamPlayer.new()
	s.stream = load("res://assets/audio/sfx/drawer_open.wav")
	add_child(s)
	s.play()
	hud.notify("Comeu um sanduíche frio e tomou um café. Dá pra aguentar a noite.")


func _missing() -> Array:
	var m := []
	if not GameState.has_item("lanterna"):
		m.append("a lanterna")
	if not GameState.has_item("camera"):
		m.append("a câmera")
	return m


func _leave() -> void:
	if _leaving:
		return
	var m := _missing()
	if not m.is_empty():
		hud.notify("Não posso sair sem " + " e ".join(m) + ".")
		return
	_leaving = true
	if not GameState.flags.get("fed", false):
		hud.notify("Saí sem comer. Espero não me arrepender.")
	var s := AudioStreamPlayer.new()
	s.stream = load("res://assets/audio/sfx/door_open.wav")
	add_child(s)
	s.play()
	player.controls_enabled = false
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.4)
	await tw.finished
	GameState.flags["prologo_ok"] = true
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)


# ======================================================================= PC / live

func _build_pc_ui() -> void:
	pc_ui = CanvasLayer.new()
	pc_ui.layer = 15
	pc_ui.visible = false
	add_child(pc_ui)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.035, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pc_ui.add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 60
	root.offset_top = 50
	root.offset_right = -60
	root.offset_bottom = -50
	root.add_theme_constant_override("separation", 30)
	pc_ui.add_child(root)

	# coluna esquerda: live e destino
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	left.add_child(UIStyle.label("LAST EXPLORER  —  painel da live", 26, UIStyle.ACCENT))
	viewers_lbl = UIStyle.label("", 16, UIStyle.TEXT)
	left.add_child(viewers_lbl)
	var live_btn := UIStyle.button("", func(): pass)
	live_btn.text = "Encerrar live" if GameState.flags.get("live", false) else "Iniciar live"
	live_btn.pressed.connect(func():
		GameState.flags["live"] = not GameState.flags.get("live", false)
		live_btn.text = "Encerrar live" if GameState.flags.get("live", false) else "Iniciar live"
		if GameState.flags["live"]:
			_viewers = _rng.randi_range(40, 90)
			_chat_line("[color=#e3a55a]sistema[/color]", "live iniciada")
		_upd_viewers())
	left.add_child(live_btn)
	left.add_child(UIStyle.label("DESTINO DA EXPLORAÇÃO", 18, UIStyle.ACCENT))
	dest_lbl = UIStyle.label("", 14, UIStyle.DIM)
	var grp := ButtonGroup.new()
	for i in GameState.SPAWNS.size():
		var b := Button.new()
		b.text = GameState.SPAWNS[i].name
		b.toggle_mode = true
		b.button_group = grp
		b.button_pressed = i == GameState.spawn_index
		b.pressed.connect(func():
			GameState.spawn_index = i
			_upd_viewers())
		left.add_child(b)
	left.add_child(dest_lbl)
	left.add_child(UIStyle.label("PAUTA DE FOTOS DE HOJE", 18, UIStyle.ACCENT))
	var pauta := VBoxContainer.new()
	for it in GameState.pauta_items():
		pauta.add_child(UIStyle.label("•  " + str(Pauta.info(str(it)).get("title", it)), 14, UIStyle.TEXT))
	left.add_child(pauta)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	left.add_child(UIStyle.button("Fechar  (Esc)", _close_pc))

	# coluna direita: chat
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(420, 0)
	root.add_child(right)
	right.add_child(UIStyle.label("CHAT", 18, UIStyle.ACCENT))
	chat = RichTextLabel.new()
	chat.bbcode_enabled = true
	chat.scroll_following = true
	chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat.add_theme_font_size_override("normal_font_size", 15)
	right.add_child(chat)


func _open_pc() -> void:
	pc_ui.visible = true
	player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_upd_viewers()


func _close_pc() -> void:
	pc_ui.visible = false
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _upd_viewers() -> void:
	var live: bool = GameState.flags.get("live", false)
	viewers_lbl.text = ("●  AO VIVO  •  %d espectadores" % _viewers) if live else "○  offline"
	viewers_lbl.add_theme_color_override("font_color", Color(0.95, 0.3, 0.25) if live else UIStyle.DIM)
	var t: Dictionary = GameState.time_info()
	dest_lbl.text = "Saída: %s  •  %s" % [GameState.SPAWNS[GameState.spawn_index].name, t.name]


func _chat_line(who: String, text: String) -> void:
	chat.append_text("%s: %s\n" % [who, text])


func _process(delta: float) -> void:
	if not GameState.flags.get("live", false) or pc_ui == null:
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = _rng.randf_range(0.8, 2.6)
		var n: String = CHAT_NAMES[_rng.randi() % CHAT_NAMES.size()]
		var col := Color.from_hsv(float(n.hash() % 360) / 360.0, 0.45, 0.95).to_html(false)
		_chat_line("[color=#%s]%s[/color]" % [col, n], CHAT_LINES[_rng.randi() % CHAT_LINES.size()])
		_viewers = maxi(5, _viewers + _rng.randi_range(-2, 4))
		if pc_ui.visible:
			_upd_viewers()


## A tela do PC está aberta (o menu de pausa não abre por cima).
func ui_blocking() -> bool:
	return pc_ui != null and pc_ui.visible


func _unhandled_input(event: InputEvent) -> void:
	if pc_ui and pc_ui.visible and event.is_action_pressed("pause"):
		_close_pc()
		get_viewport().set_input_as_handled()
