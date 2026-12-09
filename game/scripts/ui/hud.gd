class_name HUD
extends CanvasLayer
## Interface em jogo: mira discreta, dica de interação, notificações, nome do local,
## visor da câmera fotográfica, leitura de notas, inventário (Tab) e diário de descobertas (J).

var player: Player
var crosshair: ColorRect
var prompt: Label
var notes_box: VBoxContainer
var zone_label: Label
var title_box: VBoxContainer
var viewfinder: Control
var photo_thumb: TextureRect
var note_panel: PanelContainer
var note_title: Label
var note_text: Label
var inv_panel: PanelContainer
var inv_list: VBoxContainer
var journal_panel: PanelContainer
var journal_list: VBoxContainer
var hint_label: Label
var rec_label: Label
var _zone_t := 0.0
var _hint_t := 0.0
var _last_zone := ""
var _thumb_t := 0.0
var pauta_box: VBoxContainer
var bat_box: Control
var bat_fill: ColorRect
var bat_label: Label
var _pauta_t := 0.0


func _ready() -> void:
	layer = 5
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.35)
	crosshair.size = Vector2(3, 3)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-1.5, -1.5)
	root.add_child(crosshair)

	prompt = UIStyle.label("", 18)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.position = Vector2(-300, -130)
	prompt.size = Vector2(600, 30)
	prompt.add_theme_constant_override("outline_size", 6)
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	root.add_child(prompt)

	notes_box = VBoxContainer.new()
	notes_box.position = Vector2(24, 24)
	notes_box.size = Vector2(520, 200)
	root.add_child(notes_box)

	zone_label = UIStyle.label("", 20, UIStyle.TEXT)
	zone_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_label.position = Vector2(-400, -90)
	zone_label.size = Vector2(800, 30)
	zone_label.modulate.a = 0.0
	zone_label.add_theme_constant_override("outline_size", 6)
	zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	root.add_child(zone_label)

	title_box = VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_CENTER)
	title_box.position = Vector2(-400, -120)
	title_box.size = Vector2(800, 100)
	title_box.modulate.a = 0.0
	root.add_child(title_box)

	hint_label = UIStyle.label("", 15, UIStyle.DIM)
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.position = Vector2(-500, -50)
	hint_label.size = Vector2(1000, 24)
	root.add_child(hint_label)

	_build_viewfinder(root)
	_build_note(root)
	_build_inventory(root)
	_build_journal(root)
	pauta_box = VBoxContainer.new()
	pauta_box.anchor_left = 1.0
	pauta_box.anchor_right = 1.0
	pauta_box.offset_left = -330
	pauta_box.offset_right = -24
	pauta_box.offset_top = 250
	pauta_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pauta_box.modulate.a = 0.0
	root.add_child(pauta_box)
	# indicador de pilhas (canto inferior esquerdo): aparece com a lanterna ligada ou com carga baixa
	bat_box = Control.new()
	bat_box.anchor_top = 1.0
	bat_box.anchor_bottom = 1.0
	bat_box.offset_left = 24
	bat_box.offset_top = -48
	bat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bat_box)
	# ícone de pilha: contorno + polo + carga (fica vermelho e pisca no fim)
	var outline := ReferenceRect.new()
	outline.border_color = Color(1, 1, 1, 0.6)
	outline.border_width = 1.5
	outline.editor_only = false
	outline.size = Vector2(30, 13)
	bat_box.add_child(outline)
	var nub := ColorRect.new()
	nub.color = Color(1, 1, 1, 0.6)
	nub.position = Vector2(30, 4)
	nub.size = Vector2(3, 5)
	bat_box.add_child(nub)
	bat_fill = ColorRect.new()
	bat_fill.color = Color(1, 1, 1, 0.7)
	bat_fill.position = Vector2(3, 3)
	bat_fill.size = Vector2(24, 7)
	bat_box.add_child(bat_fill)
	bat_label = UIStyle.label("", 13, Color(1, 1, 1, 0.55), "mono")
	bat_label.position = Vector2(42, -3)
	bat_box.add_child(bat_label)
	GameState.notify.connect(notify)
	GameState.pauta_changed.connect(func():
		_refresh_pauta()
		_pauta_t = 8.0)


func bind_player(p: Player) -> void:
	player = p
	p.prompt_changed.connect(func(t): prompt.text = t)
	p.photo_taken.connect(_on_photo)
	_refresh_pauta()
	_pauta_t = 12.0


# ------------------------------------------------------------------ mensagens

func notify(text: String) -> void:
	var l := UIStyle.label(text, 16)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	notes_box.add_child(l)
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_property(l, "modulate:a", 0.0, 1.5)
	t.tween_callback(l.queue_free)


func show_zone(zone_name: String) -> void:
	if zone_name == _last_zone or zone_name == "":
		return
	_last_zone = zone_name
	zone_label.text = zone_name.to_upper()
	var t := create_tween()
	t.tween_property(zone_label, "modulate:a", 0.85, 0.8)
	t.tween_interval(2.5)
	t.tween_property(zone_label, "modulate:a", 0.0, 1.5)


func show_title(a: String, b: String) -> void:
	for c in title_box.get_children():
		c.queue_free()
	var l1 := UIStyle.label(a.to_upper(), 30)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var l2 := UIStyle.label(b, 18, UIStyle.DIM)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(l1)
	title_box.add_child(l2)
	var t := create_tween()
	t.tween_property(title_box, "modulate:a", 1.0, 1.5)
	t.tween_interval(3.0)
	t.tween_property(title_box, "modulate:a", 0.0, 2.0)


func hint(text: String) -> void:
	hint_label.text = text
	hint_label.modulate.a = 1.0
	_hint_t = 9.0


# ------------------------------------------------------------------ câmera

func _build_viewfinder(root: Control) -> void:
	viewfinder = Control.new()
	viewfinder.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewfinder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder.visible = false
	root.add_child(viewfinder)
	var corners := [[0.12, 0.14, 1, 1], [0.88, 0.14, -1, 1], [0.12, 0.86, 1, -1], [0.88, 0.86, -1, -1]]
	for c in corners:
		for horiz in [true, false]:
			var r := ColorRect.new()
			r.color = Color(1, 1, 1, 0.75)
			r.anchor_left = c[0]
			r.anchor_right = c[0]
			r.anchor_top = c[1]
			r.anchor_bottom = c[1]
			if horiz:
				r.offset_left = 0 if c[2] > 0 else -40
				r.offset_right = 40 if c[2] > 0 else 0
				r.offset_top = 0 if c[3] > 0 else -2
				r.offset_bottom = 2 if c[3] > 0 else 0
			else:
				r.offset_left = 0 if c[2] > 0 else -2
				r.offset_right = 2 if c[2] > 0 else 0
				r.offset_top = 0 if c[3] > 0 else -40
				r.offset_bottom = 40 if c[3] > 0 else 0
			viewfinder.add_child(r)
	var focus := ColorRect.new()
	focus.color = Color(1, 1, 1, 0.0)
	rec_label = UIStyle.label("● FOTO   ISO 3200   1/30   f2.8", 16, Color(1, 1, 1, 0.8), "mono")
	rec_label.anchor_left = 0.12
	rec_label.anchor_top = 0.14
	rec_label.offset_left = 12
	rec_label.offset_top = 10
	viewfinder.add_child(rec_label)
	var info := UIStyle.label("Clique: fotografar   •   Q / botão direito: baixar câmera", 14, Color(1, 1, 1, 0.6))
	info.anchor_left = 0.12
	info.anchor_top = 0.86
	info.offset_left = 12
	info.offset_top = -30
	viewfinder.add_child(info)
	photo_thumb = TextureRect.new()
	photo_thumb.anchor_left = 1.0
	photo_thumb.anchor_right = 1.0
	photo_thumb.offset_left = -300
	photo_thumb.offset_right = -24
	photo_thumb.offset_top = 24
	photo_thumb.offset_bottom = 24 + 156
	photo_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo_thumb.visible = false
	root.add_child(photo_thumb)


func _on_photo(tex: Texture2D) -> void:
	photo_thumb.texture = tex
	photo_thumb.visible = true
	# foto com aparição: miniatura maior e por mais tempo, para o jogador reparar
	var big := player != null and player.last_photo_anomaly
	photo_thumb.offset_left = -500 if big else -300
	photo_thumb.offset_bottom = 24 + (268 if big else 156)
	_thumb_t = 7.0 if big else 3.5
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.5)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.25)
	t.tween_callback(flash.queue_free)


# ------------------------------------------------------------------ nota

var note_hint: Label


func _build_note(root: Control) -> void:
	# o que se lê aparece como o papel que foi achado (folha envelhecida, tinta escura)
	note_panel = UIStyle.paper_panel()
	note_panel.anchor_left = 0.5
	note_panel.anchor_top = 0.5
	note_panel.offset_left = -300
	note_panel.offset_top = -250
	note_panel.custom_minimum_size = Vector2(600, 0)
	note_panel.rotation = -0.012
	note_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	note_title = UIStyle.label("", 22, UIStyle.INK, "type")
	note_text = UIStyle.label("", 18, UIStyle.INK, "type")
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.custom_minimum_size = Vector2(520, 0)
	v.add_child(note_title)
	v.add_child(note_text)
	note_panel.add_child(v)
	root.add_child(note_panel)
	note_hint = UIStyle.label("E / Esc  fechar", 13, Color(1, 1, 1, 0.5), "mono")
	note_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	note_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_hint.position = Vector2(-200, -60)
	note_hint.size = Vector2(400, 20)
	note_hint.visible = false
	root.add_child(note_hint)


func show_note(title: String, text: String) -> void:
	# memorandos, etiquetas e diários de bordo são datilografados; o resto é escrito à mão
	var typed := text.begins_with("MEMORANDO") or text.begins_with("Dia ") or title.to_lower().contains("memorando") or title.to_lower().contains("etiqueta")
	var kind := "type" if typed else "hand"
	note_title.add_theme_font_override("font", UIStyle.font(kind))
	note_text.add_theme_font_override("font", UIStyle.font(kind))
	note_text.add_theme_font_size_override("font_size", 17 if typed else 21)
	note_title.add_theme_font_size_override("font_size", 19 if typed else 24)
	note_title.text = title
	note_text.text = text
	note_panel.rotation = randf_range(-0.02, 0.015)
	note_panel.visible = true
	note_hint.visible = true
	_set_player_enabled(false)


# ------------------------------------------------------------------ inventário / diário

func _build_inventory(root: Control) -> void:
	inv_panel = UIStyle.panel()
	inv_panel.anchor_left = 0.5
	inv_panel.anchor_top = 0.5
	inv_panel.offset_left = -380
	inv_panel.offset_top = -260
	inv_panel.custom_minimum_size = Vector2(760, 520)
	inv_panel.visible = false
	var v := VBoxContainer.new()
	v.add_child(UIStyle.label("MOCHILA", 24, UIStyle.ACCENT))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(720, 440)
	inv_list = VBoxContainer.new()
	inv_list.custom_minimum_size = Vector2(700, 0)
	sc.add_child(inv_list)
	v.add_child(sc)
	inv_panel.add_child(v)
	root.add_child(inv_panel)


func _build_journal(root: Control) -> void:
	journal_panel = UIStyle.panel()
	journal_panel.anchor_left = 0.5
	journal_panel.anchor_top = 0.5
	journal_panel.offset_left = -420
	journal_panel.offset_top = -290
	journal_panel.custom_minimum_size = Vector2(840, 580)
	journal_panel.visible = false
	var v := VBoxContainer.new()
	v.add_child(UIStyle.label("DIÁRIO DE EXPLORAÇÃO", 24, UIStyle.ACCENT))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(800, 500)
	journal_list = VBoxContainer.new()
	journal_list.custom_minimum_size = Vector2(780, 0)
	journal_list.add_theme_constant_override("separation", 10)
	sc.add_child(journal_list)
	v.add_child(sc)
	journal_panel.add_child(v)
	root.add_child(journal_panel)


func _fill_inventory() -> void:
	for c in inv_list.get_children():
		c.queue_free()
	inv_list.add_child(UIStyle.label("Lanterna  •  Câmera fotográfica (%d fotos tiradas — salvas em user://photos)" % GameState.photos, 16, UIStyle.DIM))
	if GameState.inventory.is_empty():
		inv_list.add_child(UIStyle.label("Nada coletado ainda.", 16, UIStyle.DIM))
	for it in GameState.inventory:
		var l := UIStyle.label("• " + str(it.name), 18)
		inv_list.add_child(l)
		var d := UIStyle.label(str(it.desc), 14, UIStyle.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(680, 0)
		inv_list.add_child(d)


func _pauta_lines(with_hints: bool, parent: VBoxContainer) -> void:
	var items := GameState.pauta_items()
	parent.add_child(UIStyle.heading("Pauta  %d/%d" % [GameState.pauta_done_count(), GameState.pauta.size()], 20 if with_hints else 16))
	for id in items:
		var sid := str(id)
		var inf: Dictionary = Pauta.info(sid)
		var done := Pauta.is_done(sid, GameState.discoveries)
		var l := UIStyle.label(("[x] " if done else "[  ] ") + str(inf.title), 17 if with_hints else 14, UIStyle.DIM if done else UIStyle.TEXT)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		parent.add_child(l)
		if with_hints and not done:
			var h := UIStyle.label("      " + str(inf.hint), 14, UIStyle.DIM)
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			h.custom_minimum_size = Vector2(760, 0)
			parent.add_child(h)
	if not GameState.pauta_final_unlocked():
		parent.add_child(UIStyle.label("[  ] ???  (complete as outras)", 17 if with_hints else 14, UIStyle.DIM))


func _refresh_pauta() -> void:
	for c in pauta_box.get_children():
		c.queue_free()
	if GameState.pauta.is_empty():
		return
	_pauta_lines(false, pauta_box)


func _fill_journal() -> void:
	for c in journal_list.get_children():
		c.queue_free()
	if not GameState.pauta.is_empty():
		journal_list.add_child(UIStyle.label("O editor do blog quer estas fotos. Enquadre o assunto perto do centro do visor (Q) e fotografe.", 15, UIStyle.DIM))
		_pauta_lines(true, journal_list)
		journal_list.add_child(HSeparator.new())
	var t: Dictionary = GameState.time_info()
	journal_list.add_child(UIStyle.label("Horário: %s   •   Tempo explorando: %d min   •   Registros: %d" % [t.name, int(GameState.playtime / 60.0), GameState.discoveries.size()], 15, UIStyle.DIM))
	if GameState.discoveries.is_empty():
		journal_list.add_child(UIStyle.label("Nenhum registro ainda. Explore, leia o que encontrar e fotografe o que chamar atenção.", 16, UIStyle.DIM))
	var keys := GameState.discoveries.keys()
	keys.sort_custom(func(a, b): return GameState.discoveries[a].t < GameState.discoveries[b].t)
	for k in keys:
		var d: Dictionary = GameState.discoveries[k]
		journal_list.add_child(UIStyle.label("[%s]  %s" % [d.cat, d.title], 18, UIStyle.ACCENT if d.cat == "Anomalia" else UIStyle.TEXT))
		var tx := UIStyle.label(str(d.text), 15, UIStyle.DIM)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(760, 0)
		journal_list.add_child(tx)


func _set_player_enabled(on: bool) -> void:
	if player:
		player.controls_enabled = on


func any_panel_open() -> bool:
	return note_panel.visible or inv_panel.visible or journal_panel.visible


func close_panels() -> void:
	note_panel.visible = false
	note_hint.visible = false
	inv_panel.visible = false
	journal_panel.visible = false
	_set_player_enabled(true)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if note_panel.visible and (event.is_action_pressed("interact") or event.is_action_pressed("pause")):
		close_panels()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		var show := not inv_panel.visible
		close_panels()
		if show:
			_fill_inventory()
			inv_panel.visible = true
			_set_player_enabled(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal"):
		var show2 := not journal_panel.visible
		close_panels()
		if show2:
			_fill_journal()
			journal_panel.visible = true
			_set_player_enabled(false)
		get_viewport().set_input_as_handled()
	elif any_panel_open() and event.is_action_pressed("pause"):
		close_panels()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if player:
		viewfinder.visible = player.camera_raised
		crosshair.visible = not player.camera_raised and not any_panel_open()
		prompt.visible = not any_panel_open()
	if _hint_t > 0.0:
		_hint_t -= delta
		if _hint_t < 2.0:
			hint_label.modulate.a = maxf(_hint_t / 2.0, 0.0)
	if player and pauta_box:
		var want := 1.0 if (player.camera_raised or _pauta_t > 0.0) and not any_panel_open() else 0.0
		if want > 0.0 and pauta_box.modulate.a == 0.0:
			_refresh_pauta()
		pauta_box.modulate.a = move_toward(pauta_box.modulate.a, want, delta * 3.0)
	if player and bat_box:
		var b := GameState.battery
		bat_box.visible = (player.flashlight_on or b < 0.25) and not any_panel_open()
		bat_fill.size.x = 24.0 * b
		var low := b <= 0.25
		bat_fill.color = Color(1, 1, 1, 0.7) if not low else Color(UIStyle.REC, 0.9 if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.6 or b > 0.1 else 0.25)
		var spare := "x%d" % GameState.spare_batteries if GameState.spare_batteries > 0 else "sem reserva"
		bat_label.text = spare + ("    [R] trocar pilhas" if low and GameState.spare_batteries > 0 else "")
	if _pauta_t > 0.0:
		_pauta_t -= delta
	if _thumb_t > 0.0:
		_thumb_t -= delta
		if _thumb_t <= 0.0:
			photo_thumb.visible = false
