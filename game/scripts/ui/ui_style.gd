class_name UIStyle
extends RefCounted
## Estilo visual da interface. Linguagem de "filmagem de urbex": tipografia de sinalização
## (Bahnschrift, a fonte DIN do Windows), dados em monoespaçada (Consolas), papéis achados
## em letra de máquina/mão. Sem caixas com borda e sem cor de destaque saturada: texto claro
## sobre escuro, um único vermelho de "REC" para alertas.

const TEXT := Color(0.9, 0.88, 0.83)
const DIM := Color(0.6, 0.59, 0.56)
const ACCENT := Color(0.93, 0.84, 0.66)     # luz de lanterna (quente, pouco saturada)
const REC := Color(0.86, 0.16, 0.12)
const PANEL := Color(0.02, 0.02, 0.02, 0.82)
const INK := Color(0.13, 0.12, 0.11)
const PAPER := Color(0.86, 0.83, 0.75)

static var _fonts: Dictionary = {}
static var _theme: Theme


## kind: "head" (Bahnschrift condensada, títulos), "body" (Segoe UI), "mono" (Consolas),
## "type" (Courier New, documentos datilografados), "hand" (Ink Free, bilhetes à mão)
static func font(kind: String = "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var sf := SystemFont.new()
	match kind:
		"head":
			sf.font_names = PackedStringArray(["Bahnschrift SemiCondensed", "Bahnschrift", "Arial Narrow", "Segoe UI"])
			sf.font_weight = 350
		"mono":
			sf.font_names = PackedStringArray(["Consolas", "Lucida Console", "Courier New"])
		"type":
			sf.font_names = PackedStringArray(["Courier New", "Consolas"])
			sf.font_weight = 600
		"hand":
			sf.font_names = PackedStringArray(["Ink Free", "Segoe Print", "Comic Sans MS"])
		_:
			sf.font_names = PackedStringArray(["Segoe UI", "Arial"])
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.hinting = TextServer.HINTING_LIGHT
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	var f: Font = sf
	if kind == "head":
		var fv := FontVariation.new()
		fv.base_font = sf
		fv.spacing_glyph = 1
		f = fv
	_fonts[kind] = f
	return f


## Tema global (fonte padrão, botões de texto, caixas de seleção discretas). Instalado na janela raiz.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 16
	var empty := StyleBoxEmpty.new()
	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = Color(0, 0, 0, 0)
	btn_n.content_margin_left = 14
	btn_n.content_margin_right = 14
	btn_n.content_margin_top = 6
	btn_n.content_margin_bottom = 6
	var btn_h := btn_n.duplicate() as StyleBoxFlat
	btn_h.bg_color = Color(1, 1, 1, 0.05)
	btn_h.border_color = ACCENT
	btn_h.border_width_left = 2
	var btn_p := btn_h.duplicate() as StyleBoxFlat
	btn_p.bg_color = Color(1, 1, 1, 0.1)
	var btn_t := btn_n.duplicate() as StyleBoxFlat
	btn_t.border_color = Color(ACCENT, 0.7)
	btn_t.border_width_bottom = 1
	for cls in ["Button", "CheckBox", "OptionButton"]:
		t.set_stylebox("normal", cls, btn_n)
		t.set_stylebox("hover", cls, btn_h)
		t.set_stylebox("pressed", cls, btn_p)
		t.set_stylebox("hover_pressed", cls, btn_p)
		t.set_stylebox("focus", cls, empty)
		t.set_stylebox("disabled", cls, btn_n)
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, ACCENT)
		t.set_color("font_hover_pressed_color", cls, ACCENT)
		t.set_color("font_focus_color", cls, TEXT)
		t.set_color("font_disabled_color", cls, Color(DIM, 0.6))
	# caixas de seleção desenhadas (o ícone padrão some no fundo escuro)
	t.set_icon("unchecked", "CheckBox", _check_icon(false))
	t.set_icon("checked", "CheckBox", _check_icon(true))
	t.set_icon("unchecked", "CheckButton", _check_icon(false))
	t.set_icon("checked", "CheckButton", _check_icon(true))
	# botões de alternância (horário, ponto de partida): o selecionado fica sublinhado
	t.set_stylebox("pressed", "Button", btn_t)
	t.set_color("font_color", "Label", TEXT)
	var sep := StyleBoxLine.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	var popup := StyleBoxFlat.new()
	popup.bg_color = Color(0.05, 0.05, 0.05, 0.97)
	popup.set_content_margin_all(6)
	t.set_stylebox("panel", "PopupMenu", popup)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(1, 1, 1, 0.15)
	slider.content_margin_top = 1
	slider.content_margin_bottom = 1
	t.set_stylebox("slider", "HSlider", slider)
	var area := StyleBoxFlat.new()
	area.bg_color = Color(ACCENT, 0.8)
	area.content_margin_top = 1
	area.content_margin_bottom = 1
	t.set_stylebox("grabber_area", "HSlider", area)
	t.set_stylebox("grabber_area_highlight", "HSlider", area)
	var sb_scroll := StyleBoxFlat.new()
	sb_scroll.bg_color = Color(1, 1, 1, 0.04)
	t.set_stylebox("scroll", "VScrollBar", sb_scroll)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(1, 1, 1, 0.22)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	_theme = t
	return t


static func _check_icon(on: bool) -> Texture2D:
	var s := 16
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Color(TEXT, 0.75)
	for i in s:
		for j in [1, s - 2]:
			img.set_pixel(i, j, c)
			img.set_pixel(j, i, c)
	if on:
		img.fill_rect(Rect2i(4, 4, s - 8, s - 8), ACCENT)
	return ImageTexture.create_from_image(img)


static func install(win: Window) -> void:
	win.theme = theme()


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_content_margin_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	p.add_theme_stylebox_override("panel", sb)
	return p


## Folha de papel (bilhetes, memorandos, diário): fundo creme com textura e tinta escura.
static func paper_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = _paper_texture()
	sb.set_content_margin_all(40)
	sb.content_margin_top = 34
	p.add_theme_stylebox_override("panel", sb)
	return p


static var _paper: Texture2D


static func _paper_texture() -> Texture2D:
	if _paper:
		return _paper
	# papel envelhecido gerado uma vez: fibras finas, manchas de umidade, bordas amareladas
	var w := 256
	var h := 320
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 77
	n.frequency = 0.016
	n.fractal_octaves = 5
	var fib := FastNoiseLite.new()
	fib.seed = 78
	fib.frequency = 0.35
	for y in h:
		for x in w:
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var f := fib.get_noise_2d(x * 0.25, y * 1.0) * 0.5 + 0.5
			var ex: float = minf(minf(x, w - 1 - x), minf(y, h - 1 - y)) / 30.0
			var edge := clampf(1.0 - ex, 0.0, 1.0)
			var c := PAPER * (0.93 + 0.1 * v + 0.03 * f)
			c = c.lerp(Color(0.62, 0.52, 0.34), edge * edge * 0.45 + maxf(0.0, v - 0.72) * 0.6)
			c.a = 1.0
			img.set_pixel(x, y, c)
	_paper = ImageTexture.create_from_image(img)
	return _paper


static func label(text: String, size: int = 16, color: Color = TEXT, kind: String = "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if kind != "":
		l.add_theme_font_override("font", font(kind))
	elif size >= 20:
		l.add_theme_font_override("font", font("head"))
	return l


## Título em caixa alta, fonte de sinalização.
static func heading(text: String, size: int = 22, color: Color = ACCENT) -> Label:
	return label(text.to_upper(), size, color, "head")


static func button(text: String, cb: Callable, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", font("head"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b
