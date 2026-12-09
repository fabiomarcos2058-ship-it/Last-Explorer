extends Control
## Menu principal: nova exploração (escolha de horário e ponto de partida), continuar,
## configurações, créditos e sair.

var main_box: VBoxContainer
var panel_holder: Control
var time_sel := 4
var spawn_sel := 0
var prologue := true
var grain: ColorRect
var brand: Control


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	# atalho de linha de comando: LastExplorer.exe -- start=HORARIO[,PONTO] (ex.: start=4,0) pula o menu
	for a in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			var parts := a.substr(6).split(",")
			time_sel = clampi(int(parts[0]), 0, 5)
			spawn_sel = int(parts[1]) if parts.size() > 1 else 0
			prologue = OS.get_cmdline_user_args().has("home=1")
			_start.call_deferred()
			return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	# fundo: quadro do próprio jogo (casa 1 à noite) com zoom lento, granulação de fita e vinheta
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/menu_bg.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
float r(vec2 c){ return fract(sin(dot(c, vec2(12.9898,78.233))) * 43758.5453); }
void fragment(){
	float z = 1.0 - 0.035 * (0.5 + 0.5 * sin(TIME * 0.045));
	vec2 uv = (UV - vec2(0.62, 0.5)) * z + vec2(0.62, 0.5) + vec2(sin(TIME * 0.07), cos(TIME * 0.05)) * 0.003;
	vec3 c = texture(TEXTURE, uv).rgb;
	// lanterna "respirando" e leve instabilidade de exposição da filmadora
	float flick = 0.94 + 0.04 * sin(TIME * 1.7) + 0.03 * step(0.985, r(vec2(floor(TIME * 10.0), 3.0)));
	c *= flick * 1.25;
	float n = r(UV * 913.0 + fract(TIME * 7.3)) - 0.5;
	c += n * 0.045;
	float line = 0.97 + 0.03 * sin(UV.y * 720.0 * 3.14159);
	c *= line;
	float v = smoothstep(1.05, 0.35, length((UV - 0.5) * vec2(1.25, 1.0)));
	c *= mix(0.25, 1.0, v);
	// escurece o lado esquerdo, onde ficam o título e o menu
	c *= mix(0.35, 1.0, smoothstep(0.05, 0.55, UV.x));
	COLOR = vec4(c, 1.0);
}
"""
	sm.shader = sh
	bg.material = sm
	add_child(bg)
	grain = ColorRect.new()   # mantido para compatibilidade (não desenha nada)
	grain.visible = false
	add_child(grain)
	_build_camcorder_overlay()

	brand = Control.new()
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(brand)
	var title := UIStyle.label("LAST EXPLORER", 68, Color(0.92, 0.9, 0.85), "head")
	title.position = Vector2(84, 124)
	brand.add_child(title)
	var sub := UIStyle.label("EXPLORAÇÃO URBANA  —  CLEVELAND, OHIO", 14, UIStyle.DIM, "mono")
	sub.position = Vector2(90, 210)
	brand.add_child(sub)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.18)
	rule.position = Vector2(90, 246)
	rule.size = Vector2(300, 1)
	brand.add_child(rule)

	main_box = VBoxContainer.new()
	main_box.position = Vector2(74, 270)
	main_box.add_theme_constant_override("separation", 2)
	add_child(main_box)
	main_box.add_child(UIStyle.button("Nova exploração", _new, 24))
	if GameState.has_save(0):
		main_box.add_child(UIStyle.button("Continuar", _continue, 24))
		var si := UIStyle.label("      " + GameState.save_info(0), 13, UIStyle.DIM, "mono")
		main_box.add_child(si)
	main_box.add_child(UIStyle.button("Configurações", _settings, 24))
	main_box.add_child(UIStyle.button("Créditos", _credits, 24))
	main_box.add_child(UIStyle.button("Sair", func(): get_tree().quit(), 24))

	var ver := UIStyle.label("v%s   ·   %s   ·   gráficos: %s" % [ProjectSettings.get_setting("application/config/version", "0.1"), Settings.hardware_info.get("adapter", ""), Settings.preset_name()], 12, Color(UIStyle.DIM, 0.8), "mono")
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(20, -30)
	ver.anchor_top = 1.0
	ver.offset_left = 90
	ver.offset_top = -40
	add_child(ver)
	panel_holder = Control.new()
	panel_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel_holder)
	_check_updates(ver)


# ======================================================================= visor de filmadora

var _rec_dot: Label
var _tc_label: Label
var _date_label: Label
var _t0 := 0.0


func _build_camcorder_overlay() -> void:
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ov)
	var col := Color(1, 1, 1, 0.55)
	# cantoneiras do visor
	for c in [[0.0, 0.0, 1, 1], [1.0, 0.0, -1, 1], [0.0, 1.0, 1, -1], [1.0, 1.0, -1, -1]]:
		for horiz in [true, false]:
			var r := ColorRect.new()
			r.color = col
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.anchor_left = c[0]
			r.anchor_right = c[0]
			r.anchor_top = c[1]
			r.anchor_bottom = c[1]
			var ix: float = 34.0 * c[2]
			var iy: float = 30.0 * c[3]
			var L := 34.0
			if horiz:
				r.offset_left = ix if c[2] > 0 else ix - L
				r.offset_right = ix + L if c[2] > 0 else ix
				r.offset_top = iy if c[3] > 0 else iy - 2
				r.offset_bottom = iy + 2 if c[3] > 0 else iy
			else:
				r.offset_left = ix if c[2] > 0 else ix - 2
				r.offset_right = ix + 2 if c[2] > 0 else ix
				r.offset_top = iy if c[3] > 0 else iy - L
				r.offset_bottom = iy + L if c[3] > 0 else iy
			ov.add_child(r)
	var top := HBoxContainer.new()
	top.anchor_left = 1.0
	top.anchor_right = 1.0
	top.offset_left = -330
	top.offset_right = -70
	top.offset_top = 46
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", 14)
	ov.add_child(top)
	_rec_dot = UIStyle.label("●", 18, UIStyle.REC, "mono")
	top.add_child(_rec_dot)
	top.add_child(UIStyle.label("REC", 18, Color(1, 1, 1, 0.8), "mono"))
	_tc_label = UIStyle.label("00:00:00", 18, Color(1, 1, 1, 0.8), "mono")
	top.add_child(_tc_label)
	# bateria da filmadora
	var bat := Control.new()
	bat.custom_minimum_size = Vector2(34, 18)
	top.add_child(bat)
	var outline := ReferenceRect.new()
	outline.border_color = Color(1, 1, 1, 0.75)
	outline.border_width = 1.5
	outline.editor_only = false
	outline.position = Vector2(0, 3)
	outline.size = Vector2(28, 13)
	bat.add_child(outline)
	var nub := ColorRect.new()
	nub.color = Color(1, 1, 1, 0.75)
	nub.position = Vector2(28, 7)
	nub.size = Vector2(3, 5)
	bat.add_child(nub)
	for i in 3:
		var seg := ColorRect.new()
		seg.color = Color(1, 1, 1, 0.75)
		seg.position = Vector2(3 + i * 8, 6)
		seg.size = Vector2(6, 7)
		bat.add_child(seg)
	_date_label = UIStyle.label("", 16, Color(1, 1, 1, 0.7), "mono")
	_date_label.anchor_left = 1.0
	_date_label.anchor_right = 1.0
	_date_label.anchor_top = 1.0
	_date_label.anchor_bottom = 1.0
	_date_label.offset_left = -330
	_date_label.offset_right = -70
	_date_label.offset_top = -72
	_date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ov.add_child(_date_label)
	var sp := UIStyle.label("SP   ▶", 16, Color(1, 1, 1, 0.6), "mono")
	sp.position = Vector2(70, 46)
	ov.add_child(sp)


func _process(delta: float) -> void:
	if _tc_label == null:
		return
	_t0 += delta
	var s := int(_t0) + 754
	_tc_label.text = "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	_rec_dot.modulate.a = 1.0 if fmod(_t0, 1.2) < 0.7 else 0.0
	var d := Time.get_datetime_dict_from_system()
	var months := ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
	_date_label.text = "%s. %02d %d    %02d:%02d" % [months[int(d.month) - 1], int(d.day), int(d.year), int(d.hour), int(d.minute)]


# ======================================================================= atualização

func _check_updates(ver: Label) -> void:
	var up := Updater.new()
	add_child(up)
	up.up_to_date.connect(func(): ver.text += "  •  versão mais recente")
	up.update_available.connect(func(v, notes): _show_update_banner(up, v, notes))
	up.check()


func _show_update_banner(up: Updater, v: String, notes: String) -> void:
	var p := UIStyle.panel()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -470
	p.offset_top = 30
	p.offset_right = -30
	add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	box.add_child(UIStyle.label("JOGO DESATUALIZADO", 20, Color(0.95, 0.45, 0.3)))
	box.add_child(UIStyle.label("Versão %s disponível (você tem a %s)." % [v, up.current_version], 15))
	if notes != "":
		var n := UIStyle.label(notes, 13, UIStyle.DIM)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(400, 0)
		box.add_child(n)
	var status := UIStyle.label("", 13, UIStyle.DIM)
	var btn := UIStyle.button("Atualizar agora", func(): pass)
	btn.pressed.connect(func():
		btn.disabled = true
		status.text = "Baixando..."
		up.download_and_install())
	up.download_progress.connect(func(r): status.text = "Baixando... %d%%" % int(r * 100.0) if r < 1.0 else "Abrindo o instalador...")
	up.download_failed.connect(func(why):
		btn.disabled = false
		status.text = "Não deu certo: " + why)
	box.add_child(btn)
	box.add_child(status)


func _clear_panel() -> void:
	for c in panel_holder.get_children():
		c.queue_free()


func _new() -> void:
	_clear_panel()
	var p := UIStyle.panel()
	p.position = Vector2(650, 150)
	p.custom_minimum_size = Vector2(590, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UIStyle.heading("Horário da exploração", 20))
	var times := GridContainer.new()
	times.columns = 3
	var tgroup := ButtonGroup.new()
	for i in GameState.TIMES.size():
		var b := Button.new()
		b.text = GameState.TIMES[i].name
		b.toggle_mode = true
		b.button_group = tgroup
		b.button_pressed = i == time_sel
		b.custom_minimum_size = Vector2(180, 36)
		b.pressed.connect(func(): time_sel = i)
		times.add_child(b)
	v.add_child(times)
	v.add_child(UIStyle.label("O horário muda o exterior, o sol, as sombras e a luz que entra pelas janelas.\nPorões e corredores sem janelas continuam escuros.", 13, UIStyle.DIM))
	v.add_child(UIStyle.heading("Ponto de partida", 20))
	var sgroup := ButtonGroup.new()
	for i in GameState.SPAWNS.size():
		var b2 := Button.new()
		b2.text = GameState.SPAWNS[i].name
		b2.toggle_mode = true
		b2.button_group = sgroup
		b2.button_pressed = i == spawn_sel
		b2.pressed.connect(func(): spawn_sel = i)
		v.add_child(b2)
	var pro := CheckBox.new()
	pro.text = "Começar em casa (prólogo: PC, live, comida e equipamento)"
	pro.button_pressed = prologue
	pro.toggled.connect(func(on): prologue = on)
	v.add_child(pro)
	v.add_child(HSeparator.new())
	v.add_child(UIStyle.button("Começar  ›", _start, 24))
	panel_holder.add_child(p)


func _start() -> void:
	GameState.new_game(time_sel, spawn_sel)
	get_tree().change_scene_to_file("res://scenes/home.tscn" if prologue else "res://scenes/game.tscn")


func _continue() -> void:
	if GameState.load_game(0):
		get_tree().change_scene_to_file("res://scenes/game.tscn")


func _settings() -> void:
	_clear_panel()
	main_box.visible = false
	brand.visible = false
	var s := SettingsMenu.new()
	panel_holder.add_child(s)
	s.closed.connect(func():
		main_box.visible = true
		brand.visible = true)


func _credits() -> void:
	_clear_panel()
	var p := UIStyle.panel()
	p.position = Vector2(650, 150)
	p.custom_minimum_size = Vector2(580, 460)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 440)
	var l := UIStyle.label(_credits_text(), 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	sc.add_child(l)
	p.add_child(sc)
	panel_holder.add_child(p)


func _credits_text() -> String:
	var t := "LAST EXPLORER — protótipo de exploração urbana.\n\n"
	t += "Motor: Godot Engine (MIT).\n"
	t += "Texturas PBR e modelos 3D: Poly Haven (polyhaven.com) — licença CC0, domínio público.\n"
	t += "Áudio: sintetizado proceduralmente para este projeto.\n"
	t += "Decalques, cookie da lanterna e folhagem: gerados proceduralmente.\n"
	t += "Referência visual: vídeos do canal Urbex Hill (apenas referência; nenhum quadro dos vídeos é usado no jogo).\n\n"
	t += "Lista completa de autores e arquivos: docs/CREDITS.md"
	return t
