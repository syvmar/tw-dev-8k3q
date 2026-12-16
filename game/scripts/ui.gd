class_name UI
extends RefCounted
# Shared look for menus and the in-game interface.

const BG := Color(0.03, 0.09, 0.13, 0.94)
const PANEL := Color(0.05, 0.15, 0.2, 0.96)
const EDGE := Color(0.35, 0.8, 0.9, 0.55)
const GOLD := Color(1.0, 0.8, 0.35)
const TEXT := Color(0.9, 0.97, 1.0)
const DIM := Color(0.6, 0.75, 0.8)
const ACCENT := Color(0.3, 0.9, 1.0)
const RED := Color(1.0, 0.35, 0.3)

static var font_b: Font
static var font_r: Font

static func fonts() -> void:
	if font_b:
		return
	var b := SystemFont.new()
	b.font_names = PackedStringArray(["Roboto", "Noto Sans", "DejaVu Sans", "sans-serif"])
	b.font_weight = 800
	b.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font_b = b
	var r := SystemFont.new()
	r.font_names = PackedStringArray(["Roboto", "Noto Sans", "DejaVu Sans", "sans-serif"])
	r.font_weight = 400
	font_r = r

static func box(col: Color, radius: int = 22, border: Color = Color(0, 0, 0, 0), bw: int = 0, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 12
		s.shadow_offset = Vector2(0, 5)
	return s

static func make_theme() -> Theme:
	fonts()
	var t := Theme.new()
	t.default_font = font_r
	t.default_font_size = 30
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "Button", box(Color(0.1, 0.32, 0.4), 24, Color(0.45, 0.9, 1.0, 0.6), 3, true))
	t.set_stylebox("hover", "Button", box(Color(0.13, 0.38, 0.47), 24, Color(0.55, 0.95, 1.0, 0.8), 3, true))
	t.set_stylebox("pressed", "Button", box(Color(0.07, 0.24, 0.3), 24, Color(0.55, 0.95, 1.0, 0.9), 3))
	t.set_stylebox("disabled", "Button", box(Color(0.08, 0.14, 0.17), 24, Color(0.3, 0.4, 0.45, 0.4), 2))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.6, 0.65))
	t.set_font("font", "Button", font_b)
	t.set_font_size("font_size", "Button", 32)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 28, EDGE, 3, true))
	return t

static func label(txt: String, size: int = 30, col: Color = TEXT, bold: bool = false, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	fonts()
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_override("font", font_b if bold else font_r)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6 if bold else 0)
	return l

static func button(txt: String, cb: Callable, kind: String = "") -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 96)
	if kind == "gold":
		b.add_theme_stylebox_override("normal", box(Color(0.85, 0.6, 0.15), 26, Color(1.0, 0.9, 0.55), 3, true))
		b.add_theme_stylebox_override("hover", box(Color(0.92, 0.66, 0.2), 26, Color(1.0, 0.9, 0.55), 3, true))
		b.add_theme_stylebox_override("pressed", box(Color(0.7, 0.48, 0.1), 26, Color(1.0, 0.9, 0.55), 3))
		b.add_theme_color_override("font_color", Color(0.15, 0.08, 0.0))
		b.add_theme_color_override("font_pressed_color", Color(0.15, 0.08, 0.0))
		b.add_theme_color_override("font_hover_color", Color(0.15, 0.08, 0.0))
		b.add_theme_font_size_override("font_size", 38)
		b.custom_minimum_size = Vector2(0, 116)
	elif kind == "ghost":
		b.add_theme_stylebox_override("normal", box(Color(0.05, 0.12, 0.16, 0.6), 24, Color(0.4, 0.7, 0.8, 0.4), 2))
	b.pressed.connect(func():
		Sfx.play("ui")
		cb.call())
	return b

static func panel() -> PanelContainer:
	return PanelContainer.new()

static func vbox(sep: int = 18) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 18) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func card(title: String, tag: String, desc: String, col: Color, icon_kind: String, cb: Callable) -> Control:
	# a big tappable card with icon, title, tag and description; sizes itself to its text
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.06, 0.18, 0.24, 0.97), 26, col, 4, true))
	p.custom_minimum_size = Vector2(0, 150)
	var h = hbox(20)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Icon.new()
	ic.kind = icon_kind
	ic.col = col
	ic.custom_minimum_size = Vector2(100, 100)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var v = vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = label(title, 34, col.lerp(Color.WHITE, 0.35), true)
	var tg = label(tag.to_upper(), 20, DIM, true)
	var d = label(desc, 26, TEXT)
	for x in [t, tg, d]:
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(x)
	h.add_child(v)
	p.add_child(h)
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	var clear := StyleBoxFlat.new()
	clear.bg_color = Color(1, 1, 1, 0)
	for st in ["normal", "hover", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, clear)
	var pr := StyleBoxFlat.new()
	pr.bg_color = Color(1, 1, 1, 0.07)
	pr.set_corner_radius_all(20)
	btn.add_theme_stylebox_override("pressed", pr)
	btn.pressed.connect(func():
		Sfx.play("pick")
		cb.call())
	p.add_child(btn)
	return p

static func bar(col: Color, h: float = 26) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, h)
	p.add_theme_stylebox_override("background", box(Color(0.02, 0.06, 0.08, 0.85), int(h / 2), Color(0, 0, 0, 0.6), 2))
	var f = box(col, int(h / 2))
	f.content_margin_left = 0
	f.content_margin_right = 0
	f.content_margin_top = 0
	f.content_margin_bottom = 0
	p.add_theme_stylebox_override("fill", f)
	return p
