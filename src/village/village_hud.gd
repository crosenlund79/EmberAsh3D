class_name VillageHud
extends Hud
## Pilot 002 interface: the Pilot 001 Ink & Parchment kit (fonts, palette,
## panels) arranged for a diorama. The village block sits left of centre;
## the dark room around it is the interface's space: a title plate top left,
## a contextual parchment panel on the right (village, building, person), the
## controls bottom left, and a vignette that frames the miniature.

signal mode_pressed()

var ctx: PanelContainer
var ctx_kicker: Label
var ctx_title: Label
var ctx_sub: Label
var ctx_body: Label
var ctx_list: Label
var person: VBoxContainer
var person_name: Label
var person_sub: Label
var person_kit: RichTextLabel
var mode_label: Label
var hover: Label
var vignette: ColorRect
const PANEL_W := 340.0

const ELEMENT_COL := {"fire": "#c8541e", "frost": "#3e7aa8", "lightning": "#5a6aa8", "poison": "#4e7a22",
	"holy": "#a8822a", "cursed": "#6a2e9a", "arcane": "#3e52b0"}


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
	_context()
	_controls()
	_perf()
	perf.position = Vector2(-PANEL_W - 360, -60)
	_loading()
	hover = _label("", f_heading_i, 19, Pal.PARCH)
	hover.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hover.add_theme_constant_override("shadow_offset_x", 1)
	hover.add_theme_constant_override("shadow_offset_y", 2)
	hover.visible = false
	root.add_child(hover)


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
void fragment() {
	vec2 uv = UV - vec2(0.44, 0.5);
	uv.x *= 1.5;
	float v = smoothstep(0.32, 0.95, length(uv));
	COLOR = vec4(0.02, 0.015, 0.01, v * mix(strength, strength + 0.2, night));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	vignette.material = m
	cl.add_child(vignette)


func _plate() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(26, 18)
	v.add_theme_constant_override("separation", 0)
	var t := _label("Ember & Ash", f_title, 34, Pal.EMBER_HOT.lerp(Pal.PARCH, 0.55))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	t.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(t)
	var s := _label("Voxel Pilot 002  ·  the village of Ashford", f_heading_i, 18, Color(Pal.PARCH, 0.82))
	v.add_child(s)
	mode_label = _label("", f_sc, 17, Color(Pal.GILT, 0.95))
	v.add_child(mode_label)
	root.add_child(v)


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
	person_kit = RichTextLabel.new()
	person_kit.bbcode_enabled = true
	person_kit.fit_content = true
	person_kit.scroll_active = false
	person_kit.add_theme_font_override("normal_font", f_body)
	person_kit.add_theme_font_override("bold_font", f_body_b)
	person_kit.add_theme_font_override("italics_font", f_body_i)
	person_kit.add_theme_font_size_override("normal_font_size", 16)
	person_kit.add_theme_font_size_override("bold_font_size", 16)
	person_kit.add_theme_font_size_override("italics_font_size", 16)
	person_kit.add_theme_color_override("default_color", Pal.INK)
	person.add_child(person_kit)
	person.visible = false
	v.add_child(person)
	root.add_child(ctx)


func _controls() -> void:
	help = PanelContainer.new()
	var sb := _sb(Color(Pal.DARK_PANEL, 0.72), Color(Pal.GILT, 0.5), 1, 3, false)
	sb.set_content_margin_all(10)
	help.add_theme_stylebox_override("panel", sb)
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 22
	help.offset_top = -150
	var l := _label("Click a building   open it        Esc   back to the village\nWheel / Z X   zoom (close in to enter)      N   day / night\nRight-drag / Q E   turn      Middle-drag / W A S D   pan\nClick a person   details      T   tilt-shift      H   hide interface", f_body, 15, Pal.PARCH)
	help.add_child(l)
	root.add_child(help)


# --- updates ----------------------------------------------------------------------

func set_mode(text: String) -> void:
	mode_label.text = text


func set_night_k(k: float) -> void:
	(vignette.material as ShaderMaterial).set_shader_parameter("night", k)


func show_village(people_out: int, people_in: int, night: bool) -> void:
	ctx_kicker.text = "The village"
	ctx_title.text = "Ashford"
	ctx_sub.text = "A smithing village on the old high road."
	ctx_body.text = ("Night has fallen. Lamps are lit, the watch walks the square, and most doors are shut." if night
		else "Market day. The forge has been lit since dawn.") + "\n\nClick a building to look inside. Only the building you open is furnished and lit; the others stay closed, though life goes on in them."
	ctx_list.text = "%d people about in the lanes, %d indoors." % [people_out, people_in]


func show_building(b: Building, occupants: Array) -> void:
	ctx_kicker.text = {"workshop": "Workshop", "tavern": "Tavern", "house": "Dwelling"}.get(b.kind, "Building")
	ctx_title.text = b.data["name"]
	ctx_sub.text = b.data.get("blurb", "")
	ctx_body.text = "Within:"
	var lines := []
	for a in occupants:
		var act: String = {"idle": "resting", "talk": "talking", "watch": "watching", "inspect": "looking things over", "heat": "tending the fire",
			"hammer": "at the anvil", "grind": "at the grindstone", "try": "trying a weapon", "walk": "moving about"}.get(a.state, a.state)
		lines.append("·  %s — %s" % [a.data["name"], act])
	ctx_list.text = "\n".join(lines) if not lines.is_empty() else "·  nobody at the moment"


func show_person(a) -> void:
	if a == null:
		person.visible = false
		return
	person.visible = true
	person_name.text = a.data["name"]
	person_sub.text = a.data.get("title", "")
	var t := ""
	for slot in DemoData.SLOTS:
		var id: String = a.loadout.get(slot, "")
		if id == "":
			continue
		var it: Dictionary = DemoData.ITEMS.get(id, {})
		var el := Equipment.ench(id)
		var nm: String = it.get("name", id).replace(" (pilot)", "")
		if el != "":
			t += "[color=%s][b]%s[/b] — %s[/color]\n" % [ELEMENT_COL.get(el, "#20140c"), nm, el]
		else:
			t += "%s\n" % nm
	person_kit.text = t.strip_edges()


func show_hover(text: String, at: Vector2) -> void:
	hover.visible = text != ""
	hover.text = text
	hover.position = at + Vector2(16, -30)
