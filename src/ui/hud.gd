class_name Hud
extends CanvasLayer
## Ink & Parchment / Gothic Noir interface, carried over from Ember & Ash:
## the same palette tokens (uikit.gd / assets.gd), the same OFL typefaces
## (IM Fell English, EB Garamond, Grenze Gotisch for the title only), parchment
## panels with ink borders and a gilt-edged dark panel for the title card.

signal style_pressed(id: String)
signal night_pressed()
signal tilt_pressed()
signal select_pressed(step: int)
signal slot_pressed(slot: String, step: int)
signal random_pressed()
signal follow_pressed()

const F := "res://assets/fonts/"
var f_title: Font
var f_heading: Font
var f_heading_i: Font
var f_sc: Font
var f_body: Font
var f_body_i: Font
var f_body_b: Font

var root: Control
var title_style: Label
var title_sub: Label
var btn_a: Button
var btn_b: Button
var btn_night: Button
var btn_tilt: Button
var card: PanelContainer
var card_name: Label
var card_sub: Label
var slot_labels := {}
var perf: Label
var help: PanelContainer
var loading: PanelContainer
var loading_label: Label
var loading_bar: ProgressBar
var bg_status: Label


func _ready() -> void:
	DevSettings.ensure_loaded()
	layer = 10
	f_title = load(F + "grenze-gotisch-latin-800-normal.woff2")
	f_heading = load(F + "im-fell-english-latin-400-normal.woff2")
	f_heading_i = load(F + "im-fell-english-latin-400-italic.woff2")
	f_sc = load(F + "im-fell-english-sc-latin-400-normal.woff2")
	f_body = load(F + "eb-garamond-latin-400-normal.woff2")
	f_body_i = load(F + "eb-garamond-latin-400-italic.woff2")
	f_body_b = load(F + "eb-garamond-latin-600-normal.woff2")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_title_card()
	_toolbar()
	_card()
	_help()
	_perf()
	_loading()


# --- theme --------------------------------------------------------------------------

func _sb(bg: Color, border: Color, bw := 3, radius := 4, shadow := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 6
		s.shadow_offset = Vector2(2, 3)
	return s


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = f_body
	t.default_font_size = 19
	t.set_stylebox("panel", "PanelContainer", _sb(Pal.PANEL, Pal.INK))
	t.set_color("font_color", "Label", Pal.INK)
	var bn := _sb(Color("#dcc79a"), Pal.INK, 2, 3, false)
	bn.set_content_margin_all(6)
	bn.content_margin_left = 12
	bn.content_margin_right = 12
	var bh := bn.duplicate() as StyleBoxFlat
	bh.bg_color = Color("#ecc98a")
	bh.border_color = Pal.EMBER
	var bp := bn.duplicate() as StyleBoxFlat
	bp.bg_color = Color("#b89a66")
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bp)
	t.set_stylebox("hover_pressed", "Button", bp)
	_set_focus_style(t, DevSettings.keyboard_mode)
	t.set_color("font_color", "Button", Pal.INK)
	t.set_color("font_hover_color", "Button", Pal.INK)
	t.set_color("font_pressed_color", "Button", Pal.RUBRIC)
	t.set_color("font_hover_pressed_color", "Button", Pal.RUBRIC)
	t.set_font("font", "Button", f_heading)
	t.set_font_size("font_size", "Button", 18)
	var pb := _sb(Color("#cdbd9a"), Pal.INK, 2, 2, false)
	pb.set_content_margin_all(0)
	var pf := _sb(Pal.RUBRIC, Pal.RUBRIC, 0, 2, false)
	pf.set_content_margin_all(0)
	t.set_stylebox("background", "ProgressBar", pb)
	t.set_stylebox("fill", "ProgressBar", pf)
	return t


## Keyboard-only test mode: a clear ember frame on the focused control; the
## standard profile keeps focus invisible, as before.
func _focus_box() -> StyleBox:
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Pal.EMBER_HOT
	f.set_border_width_all(3)
	f.set_corner_radius_all(3)
	f.set_expand_margin_all(3)
	return f


func _set_focus_style(t: Theme, on: bool) -> void:
	for cls in ["Button", "CheckButton", "HSlider"]:
		t.set_stylebox("focus", cls, _focus_box() if on else StyleBoxEmpty.new())


## Tab with nothing focused (keyboard test mode): the first button on screen.
func focus_first() -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		if n is BaseButton and (n as Control).is_visible_in_tree() and (n as Control).focus_mode != Control.FOCUS_NONE:
			(n as Control).grab_focus()
			return
		stack.append_array(n.get_children())


## Called when the mode is switched at runtime (Operation 003's settings).
func apply_keyboard_mode(on: bool) -> void:
	if root and root.theme:
		_set_focus_style(root.theme, on)
	if not on and get_viewport():
		var f := get_viewport().gui_get_focus_owner()
		if f and root and root.is_ancestor_of(f):
			f.release_focus()


func _label(text: String, font: Font, size: int, col := Pal.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _rule(col := Pal.GILT) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0, 2)
	return r


# --- widgets ------------------------------------------------------------------------

func _title_card() -> void:
	var p := PanelContainer.new()
	var sb := _sb(Color(Pal.DARK_PANEL, 0.92), Pal.GILT, 2, 3)
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)
	p.position = Vector2(18, 16)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var t := _label("Ember & Ash", f_title, 46, Pal.EMBER_HOT)
	v.add_child(t)
	v.add_child(_label("The Art of Ash  ·  Visual Exploration Pilot 001", f_heading_i, 18, Pal.PARCH))
	v.add_child(_rule())
	title_style = _label("", f_sc, 24, Pal.PAPER)
	v.add_child(title_style)
	title_sub = _label("", f_body_i, 17, Color(Pal.PARCH, 0.85))
	v.add_child(title_sub)
	root.add_child(p)


func _toolbar() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.position = Vector2(-640, 18)
	h.custom_minimum_size = Vector2(620, 0)
	h.alignment = BoxContainer.ALIGNMENT_END
	btn_a = Button.new()
	btn_a.text = "A · Stylized 3D"
	btn_a.toggle_mode = true
	btn_a.pressed.connect(func(): style_pressed.emit("3d"))
	btn_b = Button.new()
	btn_b.text = "B · Detailed Voxel"
	btn_b.toggle_mode = true
	btn_b.pressed.connect(func(): style_pressed.emit("vox"))
	btn_night = Button.new()
	btn_night.text = "Night"
	btn_night.pressed.connect(func(): night_pressed.emit())
	btn_tilt = Button.new()
	btn_tilt.text = "Tilt-shift"
	btn_tilt.toggle_mode = true
	btn_tilt.button_pressed = true
	btn_tilt.pressed.connect(func(): tilt_pressed.emit())
	for b in [btn_a, btn_b, btn_night, btn_tilt]:
		h.add_child(b)
	root.add_child(h)


func _card() -> void:
	card = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	card.position = Vector2(-372, -250)
	card.custom_minimum_size = Vector2(354, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var top := HBoxContainer.new()
	var prev := Button.new()
	prev.text = "‹"
	prev.pressed.connect(func(): select_pressed.emit(-1))
	var nxt := Button.new()
	nxt.text = "›"
	nxt.pressed.connect(func(): select_pressed.emit(1))
	card_name = _label("", f_sc, 25, Pal.INK)
	card_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(prev)
	top.add_child(card_name)
	top.add_child(nxt)
	v.add_child(top)
	card_sub = _label("", f_body_i, 17, Color("#5a4632"))
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(card_sub)
	v.add_child(_rule(Pal.RUBRIC))
	v.add_child(_label("Equipment — interchangeable on one rig", f_heading_i, 16, Pal.RUBRIC))
	for slot in DemoData.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var name := _label(DemoData.SLOT_NAMES[slot], f_body_b, 16, Color("#5a4632"))
		name.custom_minimum_size = Vector2(78, 0)
		var l := Button.new()
		l.text = "‹"
		l.pressed.connect(func(): slot_pressed.emit(slot, -1))
		var item := _label("", f_body, 17)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.clip_text = true
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var r := Button.new()
		r.text = "›"
		r.pressed.connect(func(): slot_pressed.emit(slot, 1))
		row.add_child(name)
		row.add_child(l)
		row.add_child(item)
		row.add_child(r)
		v.add_child(row)
		slot_labels[slot] = item
	var acts := HBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 8)
	var rnd := Button.new()
	rnd.text = "Random kit"
	rnd.pressed.connect(func(): random_pressed.emit())
	var fol := Button.new()
	fol.text = "Follow"
	fol.pressed.connect(func(): follow_pressed.emit())
	acts.add_child(rnd)
	acts.add_child(fol)
	v.add_child(acts)
	root.add_child(card)


func _help() -> void:
	help = PanelContainer.new()
	var sb := _sb(Color(Pal.DARK_PANEL, 0.78), Color(Pal.GILT, 0.6), 1, 3, false)
	sb.set_content_margin_all(10)
	help.add_theme_stylebox_override("panel", sb)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.position = Vector2(18, -200)
	var l := _label("Tab / 1 / 2   switch direction (same view, same moment)\nN   day / night      T   tilt-shift      H   hide interface\nWheel / Z X   zoom      Right-drag / Q E   rotate & tilt\nMiddle-drag / W A S D   pan      R   reset view\nClick a character / C   select      K   random kit      F   follow\nSpace   pause life      F12   screenshot", f_body, 16, Pal.PARCH)
	help.add_child(l)
	root.add_child(help)


func _perf() -> void:
	perf = _label("", f_body, 15, Color(Pal.PARCH, 0.85))
	perf.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	perf.position = Vector2(-330, -96)
	perf.custom_minimum_size = Vector2(310, 0)
	perf.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	perf.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	perf.add_theme_constant_override("shadow_offset_x", 1)
	perf.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(perf)
	bg_status = _label("", f_body_i, 16, Pal.PARCH)
	bg_status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bg_status.position = Vector2(-200, -40)
	bg_status.custom_minimum_size = Vector2(400, 0)
	bg_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	root.add_child(bg_status)


func _loading() -> void:
	loading = PanelContainer.new()
	loading.set_anchors_preset(Control.PRESET_CENTER)
	loading.position = Vector2(-260, -90)
	loading.custom_minimum_size = Vector2(520, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	loading.add_child(v)
	var t := _label("Ember & Ash", f_title, 40, Pal.RUBRIC)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	loading_label = _label("Raising the workshop…", f_heading_i, 20)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(loading_label)
	loading_bar = ProgressBar.new()
	loading_bar.custom_minimum_size = Vector2(0, 14)
	loading_bar.show_percentage = false
	loading_bar.max_value = 1.0
	v.add_child(loading_bar)
	root.add_child(loading)


# --- updates ------------------------------------------------------------------------

func show_loading(on: bool, text := "", frac := 0.0) -> void:
	loading.visible = on
	loading_label.text = text
	loading_bar.value = frac


func set_style(s: Style) -> void:
	title_style.text = s.title
	title_sub.text = s.subtitle
	btn_a.set_pressed_no_signal(s.id == "3d")
	btn_b.set_pressed_no_signal(s.id == "vox")


func set_night(n: bool) -> void:
	btn_night.text = "Day" if n else "Night"


func set_actor(a) -> void:
	if a == null:
		card.visible = false
		return
	card.visible = true
	card_name.text = a.data["name"]
	card_sub.text = "%s  ·  %s %s\n%s" % [a.data.get("cls", ""), a.data.get("race", ""), "", a.data.get("title", "")]
	for slot in DemoData.SLOTS:
		var id: String = a.loadout.get(slot, "")
		var l: Label = slot_labels[slot]
		if id == "":
			l.text = "—"
			l.add_theme_color_override("font_color", Color("#8a7a62"))
		else:
			var it: Dictionary = DemoData.ITEMS[id]
			l.text = it["name"]
			l.add_theme_color_override("font_color", Pal.RARITY.get(it["rarity"], Pal.INK).darkened(0.25) if it["rarity"] != "common" else Pal.INK)


func set_perf(text: String) -> void:
	perf.text = text


func set_visible_ui(v: bool) -> void:
	root.visible = v
