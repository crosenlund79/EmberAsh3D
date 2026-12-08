class_name TownHud
extends Hud
## Operation 003 interface (Ink & Parchment / Gothic Noir, after Pilot 002's
## VillageHud). The diorama sits in a dark room; the interface lives in that
## surrounding space, not over the world:
##   top left     title plate, then the town map: the four districts as
##                parchment squares in their true arrangement, the roads
##                running off the edges, and the way below (Underforge);
##   right        the context panel: district, building (floors, who is
##                within), the Underforge's rooms, a person; with the way
##                back to the overview;
##   right edge   the floor selector, shown only for a building with floors;
##   bottom       the inner voice (text demo), the demo controls and help.

signal district_pressed(id: String)
signal realm_pressed()
signal form_pressed()
signal floor_pressed(k: int)
signal back_pressed()

const PANEL_W := 330.0
const MAP_CELL := Vector2(92, 64)

var ctx: PanelContainer
var ctx_kicker: Label
var ctx_title: Label
var ctx_sub: Label
var ctx_body: Label
var ctx_list: Label
var back_btn: Button
var person: VBoxContainer
var person_name: Label
var person_sub: Label
var mode_label: Label
var hover: Label
var vignette: ColorRect
var map_btns := {}
var under_btn: Button
var floors_box: VBoxContainer
var floor_btns: Array = []
var voice_box: PanelContainer
var voice_who: Label
var voice_text: Label
var voice_t := 0.0
var form_btn: Button
var realm_btn: Button
var night_btn: Button
var fade: ColorRect


func _ready() -> void:
	layer = 10
	f_title = load(F + "grenze-gotisch-latin-800-normal.woff2")
	f_heading = load(F + "im-fell-english-latin-400-normal.woff2")
	f_heading_i = load(F + "im-fell-english-latin-400-italic.woff2")
	f_sc = load(F + "im-fell-english-sc-latin-400-normal.woff2")
	f_body = load(F + "eb-garamond-latin-400-normal.woff2")
	f_body_i = load(F + "eb-garamond-latin-400-italic.woff2")
	f_body_b = load(F + "eb-garamond-latin-600-normal.woff2")
	_vignette()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_plate()
	_map()
	_context()
	_floors()
	_voice()
	_controls()
	_perf()
	perf.position = Vector2(-PANEL_W - 380, -64)
	_loading()
	hover = _label("", f_heading_i, 19, Pal.PARCH)
	hover.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hover.add_theme_constant_override("shadow_offset_x", 1)
	hover.add_theme_constant_override("shadow_offset_y", 2)
	hover.visible = false
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hover)
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.01, 0.008, 0.012, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)


func _vignette() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float strength = 0.55;
uniform float night = 0.0;
uniform vec3 tint = vec3(0.02, 0.015, 0.01);
void fragment() {
	vec2 uv = UV - vec2(0.45, 0.5);
	uv.x *= 1.5;
	float v = smoothstep(0.3, 0.95, length(uv));
	COLOR = vec4(tint, v * mix(strength, strength + 0.22, night));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	vignette.material = m
	cl.add_child(vignette)


func _plate() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(26, 16)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := _label("Ember & Ash", f_title, 34, Pal.EMBER_HOT.lerp(Pal.PARCH, 0.55))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	t.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(t)
	v.add_child(_label("Operation 003  ·  Beneath the Surface", f_heading_i, 18, Color(Pal.PARCH, 0.82)))
	mode_label = _label("", f_sc, 17, Color(Pal.GILT, 0.95))
	v.add_child(mode_label)
	root.add_child(v)


func _dark_btn(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	var n := _sb(Color(col, 0.82), Color(Pal.GILT, 0.55), 1, 2, false)
	n.set_content_margin_all(4)
	var h := n.duplicate() as StyleBoxFlat
	h.border_color = Pal.EMBER_HOT
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = col.lightened(0.25)
	p.border_color = Pal.EMBER_HOT
	p.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_color_override("font_color", Pal.PARCH)
	b.add_theme_color_override("font_hover_color", Pal.EMBER_HOT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_font_override("font", f_heading)
	b.add_theme_font_size_override("font_size", 15)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## The town map: districts in their real arrangement; roads leave the edges.
func _map() -> void:
	var panel := PanelContainer.new()
	var sb := _sb(Color(Pal.DARK_PANEL, 0.78), Color(Pal.GILT, 0.5), 1, 3, false)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(22, 110)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(_label("The town", f_sc, 15, Color(Pal.GILT, 0.95)))
	var area := Control.new()
	area.custom_minimum_size = Vector2(MAP_CELL.x * 2 + 34, MAP_CELL.y * 2 + 30)
	v.add_child(area)
	# roads running off the map: the town goes on
	var roads := [[Vector2(0, 0.52), Vector2(1, 0.52)], [Vector2(0.48, 0.0), Vector2(0.48, 0.52)], [Vector2(0.56, 0.52), Vector2(0.56, 1.0)],
		[Vector2(0.78, 0.52), Vector2(0.78, 0.93)], [Vector2(0.56, 0.82), Vector2(1.0, 0.82)]]
	var org := Vector2(17, 15)
	var size := MAP_CELL * 2.0
	for r in roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var ln := Line2D.new()
		ln.width = 3.0
		ln.default_color = Color(Pal.GILT, 0.38)
		ln.add_point(org + a * size + (Vector2(-14, 0) if a.x == 0 else Vector2.ZERO) + (Vector2(0, -12) if a.y == 0 else Vector2.ZERO))
		ln.add_point(org + b * size + (Vector2(14, 0) if b.x == 1 else Vector2.ZERO) + (Vector2(0, 12) if b.y == 1 else Vector2.ZERO))
		area.add_child(ln)
	for did in TownData.ORDER:
		var c: Vector2i = TownData.DISTRICTS[did]["cell"]
		var b := _dark_btn(TownData.DISTRICTS[did]["name"], Color("#3a2a1c"))
		b.position = org + Vector2(c.x, c.y) * MAP_CELL + Vector2(2, 2)
		b.size = MAP_CELL - Vector2(4, 4)
		b.pressed.connect(func(): district_pressed.emit(did))
		area.add_child(b)
		map_btns[did] = b
	under_btn = _dark_btn("The Underforge  (below Ironhand Lane)", Color("#24162e"))
	under_btn.custom_minimum_size = Vector2(0, 34)
	under_btn.pressed.connect(func(): realm_pressed.emit())
	v.add_child(under_btn)
	root.add_child(panel)


func _context() -> void:
	ctx = PanelContainer.new()
	ctx.anchor_left = 1.0
	ctx.anchor_right = 1.0
	ctx.anchor_top = 0.0
	ctx.anchor_bottom = 1.0
	ctx.offset_left = -PANEL_W - 22
	ctx.offset_right = -22
	ctx.offset_top = 22
	ctx.offset_bottom = -22
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	ctx.add_child(v)
	ctx_kicker = _label("", f_sc, 15, Pal.RUBRIC)
	v.add_child(ctx_kicker)
	ctx_title = _label("", f_heading, 27)
	ctx_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctx_title)
	ctx_sub = _label("", f_body_i, 17, Color("#4a3624"))
	ctx_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctx_sub)
	v.add_child(_rule())
	ctx_body = _label("", f_body, 17)
	ctx_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctx_body)
	ctx_list = _label("", f_body, 16, Color("#3a2a1c"))
	ctx_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctx_list)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	person = VBoxContainer.new()
	person.add_theme_constant_override("separation", 2)
	person.add_child(_rule(Pal.RUBRIC))
	person_name = _label("", f_heading, 22)
	person.add_child(person_name)
	person_sub = _label("", f_body_i, 16, Color("#4a3624"))
	person_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	person.add_child(person_sub)
	person.visible = false
	v.add_child(person)
	back_btn = Button.new()
	back_btn.text = "Back to the overview   (Esc)"
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.pressed.connect(func(): back_pressed.emit())
	v.add_child(back_btn)
	root.add_child(ctx)


func _floors() -> void:
	floors_box = VBoxContainer.new()
	floors_box.anchor_left = 1.0
	floors_box.anchor_right = 1.0
	floors_box.anchor_top = 0.5
	floors_box.anchor_bottom = 0.5
	floors_box.offset_left = -PANEL_W - 22 - 178
	floors_box.offset_right = -PANEL_W - 22 - 14
	floors_box.offset_top = -120
	floors_box.add_theme_constant_override("separation", 4)
	floors_box.visible = false
	root.add_child(floors_box)


func _voice() -> void:
	voice_box = PanelContainer.new()
	var sb := _sb(Color(0.05, 0.03, 0.06, 0.84), Color("#6a4a8a"), 1, 3, false)
	sb.set_content_margin_all(12)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	voice_box.add_theme_stylebox_override("panel", sb)
	# between the controls (bottom left) and the context panel (right)
	voice_box.anchor_left = 0.0
	voice_box.anchor_right = 1.0
	voice_box.anchor_top = 1.0
	voice_box.anchor_bottom = 1.0
	voice_box.offset_left = 540
	voice_box.offset_right = -PANEL_W - 70
	voice_box.offset_top = -118
	voice_box.offset_bottom = -46
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	voice_box.add_child(v)
	voice_who = _label("", f_sc, 14, Color("#b89ad8"))
	v.add_child(voice_who)
	voice_text = _label("", f_heading_i, 21, Color("#e8dcf0"))
	voice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(voice_text)
	voice_box.modulate.a = 0.0
	voice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(voice_box)


func _controls() -> void:
	var box := VBoxContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 22
	box.offset_top = -196
	box.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	form_btn = Button.new()
	form_btn.focus_mode = Control.FOCUS_NONE
	form_btn.pressed.connect(func(): form_pressed.emit())
	row.add_child(form_btn)
	realm_btn = Button.new()
	realm_btn.focus_mode = Control.FOCUS_NONE
	realm_btn.pressed.connect(func(): realm_pressed.emit())
	row.add_child(realm_btn)
	night_btn = Button.new()
	night_btn.focus_mode = Control.FOCUS_NONE
	night_btn.text = "Night  (N)"
	night_btn.pressed.connect(func(): night_pressed.emit())
	row.add_child(night_btn)
	box.add_child(row)
	help = PanelContainer.new()
	var sb := _sb(Color(Pal.DARK_PANEL, 0.72), Color(Pal.GILT, 0.5), 1, 3, false)
	sb.set_content_margin_all(10)
	help.add_theme_stylebox_override("panel", sb)
	var l := _label("Click a building   enter (if it opens)     Esc   back      1-4 / map   districts\nPage Up / Down   floors      Wheel / Z X   zoom      Right-drag / Q E   turn\nMiddle-drag / W A S D   pan      F  transform      G  go below / above      H  hide UI", f_body, 15, Pal.PARCH)
	help.add_child(l)
	box.add_child(help)
	root.add_child(box)


# --- updates ----------------------------------------------------------------------

func set_mode(text: String) -> void:
	mode_label.text = text


func set_night_k(k: float, under_k: float) -> void:
	var m := vignette.material as ShaderMaterial
	m.set_shader_parameter("night", maxf(k, under_k))
	m.set_shader_parameter("tint", Vector3(0.02, 0.015, 0.01).lerp(Vector3(0.025, 0.01, 0.035), under_k))


func set_nav(district: String, under: bool) -> void:
	for did in map_btns:
		(map_btns[did] as Button).set_pressed_no_signal(did == district and not under)
	under_btn.set_pressed_no_signal(under)


func set_demo(form: String, under: bool, night: bool) -> void:
	form_btn.text = ("Become the Necro-smith  (F)" if form == "human" else "Become Brannoc  (F)")
	realm_btn.text = ("Go below  (G)" if not under else "Go up to the smithy  (G)")
	night_btn.text = "Day  (N)" if night else "Night  (N)"


func show_floors(names: Array, current: int) -> void:
	for b in floor_btns:
		(b as Node).queue_free()
	floor_btns.clear()
	floors_box.visible = names.size() > 1
	if names.size() <= 1:
		return
	var head := _label("Floors", f_sc, 15, Color(Pal.GILT, 0.95))
	head.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	floors_box.add_child(head)
	floor_btns.append(head)
	for i in range(names.size() - 1, -1, -1):
		var b := _dark_btn("%s" % names[i], Color("#3a2a1c"))
		b.custom_minimum_size = Vector2(164, 40)
		b.set_pressed_no_signal(i == current)
		var k := i
		b.pressed.connect(func(): floor_pressed.emit(k))
		floors_box.add_child(b)
		floor_btns.append(b)


func show_context(kicker: String, title: String, sub: String, body: String, list: String, can_back: bool) -> void:
	ctx_kicker.text = kicker
	ctx_title.text = title
	ctx_sub.text = sub
	ctx_body.text = body
	ctx_list.text = list
	ctx_list.visible = list != ""
	back_btn.visible = can_back


func show_person(p) -> void:
	if p == null:
		person.visible = false
		return
	person.visible = true
	person_name.text = p.name
	var where := ""
	if p.realm == "underforge":
		where = "Below ground, in the Underforge"
	elif p.building != "":
		where = "Indoors"
	else:
		where = "Outdoors, %s" % TownData.DISTRICTS[p.district]["name"] if p.district != "" else "Outdoors"
	var act: String = {"idle": "standing", "talk": "talking", "watch": "watching", "inspect": "looking things over", "heat": "tending the fire",
		"hammer": "at the anvil", "grind": "at work", "walk": "walking", "bound": "bound by the cell's circle"}.get(p.state, p.state)
	person_sub.text = "%s\n%s — %s" % [p.title, where, act] if p.title != "" else "%s — %s" % [where, act]


func show_hover(text: String, at: Vector2) -> void:
	hover.visible = text != ""
	hover.text = text
	hover.position = at + Vector2(16, -30)


func say(line: String, who: String) -> void:
	voice_who.text = who
	voice_text.text = "“%s”" % line
	voice_t = 7.5


func tick(delta: float) -> void:
	voice_t -= delta
	var target := 1.0 if voice_t > 0.0 else 0.0
	voice_box.modulate.a = move_toward(voice_box.modulate.a, target, delta * 2.0)


## Fade the whole screen to black and back (transitions below / above).
func fade_to(a: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, dur)
	await tw.finished
