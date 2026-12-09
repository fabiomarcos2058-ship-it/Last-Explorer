class_name SettingsMenu
extends PanelContainer
## Configurações: preset gráfico (6 níveis), detecção automática, personalização manual
## de cada parâmetro, controles, áudio e efeito de lente.

signal closed

var _rows: VBoxContainer
var _preset_label: Label
var _building := false


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIStyle.PANEL
	sb.border_color = Color(0.3, 0.28, 0.25, 0.6)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	# centralizado na tela: âncoras no centro + offsets simétricos (position sozinha ficava relativa ao canto)
	custom_minimum_size = Vector2(860, 620)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -430.0
	offset_right = 430.0
	offset_top = -310.0
	offset_bottom = 310.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.add_child(UIStyle.label("CONFIGURAÇÕES", 24, UIStyle.ACCENT))
	var hw: Dictionary = Settings.hardware_info
	var hwl := UIStyle.label("Hardware: %s  •  %s (%d núcleos)  •  %.0f GB RAM  •  Recomendado: %s" % [hw.get("adapter", "?"), hw.get("cpu", "?"), hw.get("cores", 0), hw.get("ram_gb", 0.0), Settings.PRESET_NAMES[Settings.detected_preset]], 13, UIStyle.DIM)
	hwl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hwl.custom_minimum_size = Vector2(820, 0)
	v.add_child(hwl)
	var presets := HBoxContainer.new()
	for i in Settings.PRESET_NAMES.size():
		presets.add_child(UIStyle.button(Settings.PRESET_NAMES[i], _on_preset.bind(i), 15))
	presets.add_child(UIStyle.button("Automático", _on_auto, 15))
	v.add_child(presets)
	_preset_label = UIStyle.label("", 15, UIStyle.TEXT)
	v.add_child(_preset_label)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(820, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size = Vector2(800, 0)
	sc.add_child(_rows)
	v.add_child(sc)
	var bottom := HBoxContainer.new()
	bottom.add_child(UIStyle.button("Salvar e voltar", _on_close))
	v.add_child(bottom)
	_rebuild()


func _rebuild() -> void:
	_building = true
	for c in _rows.get_children():
		c.queue_free()
	_preset_label.text = "Preset atual: %s" % Settings.preset_name()
	_section("Gráficos (personalização manual)")
	for key in Settings.OPTION_LABELS.keys():
		var val = Settings.values.get(key)
		if typeof(val) == TYPE_BOOL:
			_toggle(Settings.OPTION_LABELS[key], val, func(on): Settings.set_value(key, on); _refresh_label())
		elif key == "render_scale":
			_slider(Settings.OPTION_LABELS[key], val, 0.5, 1.0, 0.05, func(x): Settings.set_value(key, x); _refresh_label())
		elif key == "view_distance":
			_slider(Settings.OPTION_LABELS[key], val, 100.0, 600.0, 10.0, func(x): Settings.set_value(key, x); _refresh_label())
		elif key in ["foliage_density", "prop_density", "dust", "decals"]:
			_slider(Settings.OPTION_LABELS[key], val, 0.0, 1.0, 0.05, func(x): Settings.set_value(key, x); _refresh_label())
		elif key == "sector_range":
			_slider(Settings.OPTION_LABELS[key], val, 0.6, 1.6, 0.05, func(x): Settings.set_value(key, x); _refresh_label())
		elif key == "mip_bias":
			_slider(Settings.OPTION_LABELS[key], val, -0.5, 1.0, 0.05, func(x): Settings.set_value(key, x); _refresh_label())
		elif key in ["shadow_size", "shadow_atlas"]:
			_options(Settings.OPTION_LABELS[key], [1024, 2048, 4096, 8192], val, func(x): Settings.set_value(key, x); _refresh_label())
		elif key == "soft_shadows":
			_options(Settings.OPTION_LABELS[key], [0, 1, 2, 3, 4, 5], val, func(x): Settings.set_value(key, x); _refresh_label())
		elif key == "anisotropy":
			_options(Settings.OPTION_LABELS[key], [0, 1, 2, 3, 4], val, func(x): Settings.set_value(key, x); _refresh_label())
	_section("Jogo")
	_slider("Sensibilidade do mouse", Settings.mouse_sensitivity * 1000.0, 0.5, 6.0, 0.1, func(x): Settings.mouse_sensitivity = x / 1000.0)
	_slider("Campo de visão (FOV)", Settings.fov, 60.0, 100.0, 1.0, func(x): Settings.fov = x; Settings.apply())
	_slider("Volume geral", Settings.master_volume, 0.0, 1.0, 0.05, func(x): Settings.master_volume = x; Settings.apply())
	_toggle("Efeito de lente (câmera de ação)", Settings.lens_effect, func(on): Settings.lens_effect = on; Settings.apply())
	_toggle("Balanço da câmera ao andar", Settings.head_bob, func(on): Settings.head_bob = on)
	_toggle("Inverter eixo Y", Settings.invert_y, func(on): Settings.invert_y = on)
	_building = false


func _refresh_label() -> void:
	_preset_label.text = "Preset atual: %s" % Settings.preset_name()


func _section(t: String) -> void:
	var l := UIStyle.label(t, 18, UIStyle.ACCENT)
	_rows.add_child(l)


func _row(t: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := UIStyle.label(t, 15)
	l.custom_minimum_size = Vector2(380, 0)
	h.add_child(l)
	_rows.add_child(h)
	return h


func _toggle(t: String, val: bool, cb: Callable) -> void:
	var h := _row(t)
	var c := CheckBox.new()
	c.button_pressed = val
	c.toggled.connect(cb)
	h.add_child(c)


func _slider(t: String, val: float, mn: float, mx: float, stp: float, cb: Callable) -> void:
	var h := _row(t)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = stp
	s.value = val
	s.custom_minimum_size = Vector2(300, 20)
	var vl := UIStyle.label("%.2f" % val, 14, UIStyle.DIM)
	s.value_changed.connect(func(x): vl.text = "%.2f" % x)
	s.drag_ended.connect(func(_c): cb.call(s.value))
	h.add_child(s)
	h.add_child(vl)


func _options(t: String, opts: Array, val, cb: Callable) -> void:
	var h := _row(t)
	var ob := OptionButton.new()
	for i in opts.size():
		ob.add_item(str(opts[i]), i)
		if opts[i] == val:
			ob.select(i)
	ob.item_selected.connect(func(i): cb.call(opts[i]))
	h.add_child(ob)


func _on_preset(i: int) -> void:
	Settings.set_preset(i)
	_rebuild()


func _on_auto() -> void:
	Settings.set_preset(Settings.detected_preset)
	_rebuild()


func _on_close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()
