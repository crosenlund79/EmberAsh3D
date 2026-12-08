class_name Props
extends RefCounted
## Furniture, architecture and clutter recipes - written once, drawn by both
## directions. Each recipe returns shape parts (P) in prop-local metres, origin
## on the floor at the prop's centre, front facing +Z. Variation comes from a
## seeded RNG, so a recipe + params always yields the same object, and many
## distinct barrels, crates or walls come from one recipe.

## Voxel size per recipe (metres). Coarser for big architecture, finer for
## small focal props; see docs/ASSESSMENT.md for the reasoning.
const VOX := {
	"base_slab": 1.0 / 12.0, "floor_planks": 1.0 / 24.0, "floor_flags": 1.0 / 24.0, "cobbles": 1.0 / 24.0,
	"wall": 1.0 / 24.0, "beams": 1.0 / 24.0, "forge": 1.0 / 32.0, "grass_tufts": 1.0 / 32.0,
}
const VOX_DEFAULT := 1.0 / 40.0

static var rng := RandomNumberGenerator.new()


static func vox_size(type: String) -> float:
	return VOX.get(type, VOX_DEFAULT)


static func build(type: String, params: Dictionary = {}) -> Array:
	var seed: int = params.get("seed", 1)
	rng.seed = hash(type) ^ (seed * 7919)
	P._seed = absi(hash(type) % 10000) * 100 + seed * 1000
	match type:
		"base_slab": return base_slab()
		"floor_planks": return floor_planks()
		"floor_flags": return floor_flags()
		"cobbles": return cobbles()
		"wall": return wall(params)
		"beams": return beams()
		"forge": return forge()
		"bellows": return bellows()
		"anvil": return anvil()
		"quench_trough": return quench_trough()
		"coal_bin": return coal_bin()
		"firewood": return firewood()
		"tool_wall": return tool_wall()
		"grindstone": return grindstone()
		"grind_wheel": return grind_wheel()
		"bucket": return bucket()
		"ingot_stack": return ingot_stack()
		"workbench": return workbench()
		"wall_shelf": return wall_shelf()
		"stool": return stool()
		"barrel": return barrel(params)
		"crate": return crate(params.get("size", 0.56))
		"sacks": return sacks()
		"weapon_rack": return weapon_rack()
		"armor_stand": return armor_stand(params)
		"display_table": return display_table()
		"weapon_barrel": return weapon_barrel()
		"shield_rack": return shield_rack()
		"counter": return counter()
		"rug": return rug()
		"lantern_hanging": return lantern_hanging()
		"street_lamp": return street_lamp()
		"shop_sign": return shop_sign()
		"grass_tufts": return grass_tufts()
	push_warning("unknown prop " + type)
	return []


static func _r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


static func _tone(hex: String, amount := 0.08) -> Color:
	var c := Color(hex)
	var k := 1.0 + _r(-amount, amount)
	return Color(c.r * k, c.g * k, c.b * k)


# --- ground and floors --------------------------------------------------------------

static func base_slab() -> Array:
	var o := []
	# layered earth block the whole diorama sits on
	o.append(P.box(Vector3(13.4, 0.12, 12.2), Vector3(0, -0.12, 0.55), "earth", "#5e4a34", Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(13.3, 0.32, 12.1), Vector3(0, -0.34, 0.55), "earth", "#4a3828", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(13.1, 0.26, 11.9), Vector3(0, -0.62, 0.55), "stone", "#3c3530", Vector3.ZERO, 0.02))
	# rocks poking out of the strata
	for i in 26:
		var side := i % 4
		var t := _r(-0.45, 0.45)
		var p := Vector3.ZERO
		if side == 0:
			p = Vector3(t * 13.0, _r(-0.6, -0.25), -5.55)
		elif side == 1:
			p = Vector3(t * 13.0, _r(-0.6, -0.25), 6.65)
		elif side == 2:
			p = Vector3(-6.7, _r(-0.6, -0.25), 0.55 + t * 11.8)
		else:
			p = Vector3(6.7, _r(-0.6, -0.25), 0.55 + t * 11.8)
		o.append(P.box(Vector3(_r(0.25, 0.6), _r(0.14, 0.26), _r(0.25, 0.6)), p, "stone", _tone("#6a625a", 0.12), Vector3(0, _r(0, 90), 0), 0.04))
	# grass border on top of the outside ground
	o.append(P.box(Vector3(13.4, 0.04, 1.05), Vector3(0, -0.04, -4.98), "grass", "#58683a", Vector3.ZERO, 0.015))
	o.append(P.box(Vector3(1.25, 0.04, 9.9), Vector3(-6.07, -0.04, -0.5), "grass", "#5c6c3c", Vector3.ZERO, 0.015))
	o.append(P.box(Vector3(1.25, 0.04, 9.9), Vector3(6.07, -0.04, -0.5), "grass", "#5c6c3c", Vector3.ZERO, 0.015))
	return o


static func floor_planks() -> Array:
	var o := []
	var w := 0.235
	var z := -4.0 + w * 0.5
	var row := 0
	while z < 4.0:
		var x := -5.0 + _r(0.0, 1.2) - (0.0 if row % 2 == 0 else 0.6)
		var x_start := -5.0
		if z < -1.3 and z > -4.1:
			x_start = -0.9  # flagstones round the forge
		x = maxf(x, x_start) if x > x_start else x_start - _r(0, 0.4)
		while x < 5.0:
			var L := _r(1.3, 3.1)
			var a := maxf(x, x_start)
			var b := minf(x + L, 5.0)
			if b - a > 0.15:
				var c := _tone("#8a6440", 0.1)
				o.append(P.box(Vector3(b - a - 0.008, 0.05, w - 0.008), Vector3((a + b) * 0.5, -0.025 + _r(-0.003, 0.003), z), "wood", c, Vector3.ZERO, 0.007))
			x += L
		z += w
		row += 1
	return o


static func floor_flags() -> Array:
	var o := []
	var x := -1.7
	while x < 1.7:
		var cw := _r(0.42, 0.62)
		var x2 := minf(x + cw, 1.7)
		var z := -1.35
		while z < 1.35:
			var ch := _r(0.36, 0.6)
			var z2 := minf(z + ch, 1.35)
			if x2 - x > 0.1 and z2 - z > 0.1:
				o.append(P.box(Vector3(x2 - x - 0.03, 0.07, z2 - z - 0.03), Vector3((x + x2) * 0.5, -0.03 + _r(-0.006, 0.006), (z + z2) * 0.5),
					"stone", _tone("#5c5650", 0.12), Vector3(0, _r(-2, 2), 0), 0.018))
			z = z2
		x = x2
	o.append(P.box(Vector3(3.4, 0.05, 2.7), Vector3(0, -0.06, 0), "coal", "#211c18", Vector3.ZERO, 0.0))
	return o


static func cobbles() -> Array:
	var o := []
	# street along the front, and a path to the door
	o.append(P.box(Vector3(13.4, 0.06, 2.1), Vector3(0, -0.09, 5.55), "earth", "#4a3e30", Vector3.ZERO, 0.0))
	var s := 0.24
	var zz := 4.62
	while zz < 6.5:
		var xx := -6.6 + (_r(0, s) if int(zz * 10) % 2 == 0 else 0.0)
		while xx < 6.6:
			var in_path := zz < 5.0
			if (not in_path) or (xx > -2.5 and xx < -0.7):
				o.append(P.box(Vector3(s * _r(0.75, 0.95), 0.07, s * _r(0.72, 0.9)), Vector3(xx, -0.05 + _r(-0.01, 0.01), zz),
					"stone", _tone("#7a7268", 0.14), Vector3(0, _r(-10, 10), 0), 0.03))
			xx += s * _r(0.95, 1.1)
		zz += s * 0.92
	return o


# --- walls --------------------------------------------------------------------------

## A wall along local X, interior on +Z. params: len, windows (x centres),
## door (x centre), chimney (x centre), section ("lower" stub / "upper" / all).
static func wall(params: Dictionary) -> Array:
	var o := []
	var L: float = params.get("len", 8.0)
	var H: float = params.get("h", 3.4)
	var T := 0.36
	var plaster: String = params.get("plaster", "#d6c8aa")
	var timber: String = params.get("timber", "#4a3222")
	var glass_mat := "window" if params.get("lit", false) else "glass"
	var windows: Array = params.get("windows", [])
	var door = params.get("door", null)
	var holes := []
	for wx in windows:
		holes.append(Rect2(wx - 0.6, 1.3, 1.2, 1.2))
	if door != null:
		holes.append(Rect2(door - 0.66, 0.0, 1.32, 2.3))
	var hx := L * 0.5
	# stone plinth: courses of irregular stones
	var y := 0.0
	while y < 1.04:
		var ch := _r(0.2, 0.27)
		var y2 := minf(y + ch, 1.06)
		var x := -hx
		while x < hx:
			var cw := _r(0.32, 0.62)
			var x2 := minf(x + cw, hx)
			var r := Rect2(x, y, x2 - x, y2 - y)
			if not _hits(r, holes):
				var c := _tone("#8a8070" if rng.randf() > 0.2 else "#78706a", 0.1)
				o.append(P.box(Vector3(x2 - x - 0.02, y2 - y - 0.02, T + _r(-0.01, 0.03)), Vector3((x + x2) * 0.5, (y + y2) * 0.5, _r(0.0, 0.015)),
					"stone", c, Vector3(0, 0, _r(-1.0, 1.0)), 0.03))
			x = x2
		y = y2
	o.append(P.box(Vector3(L, 1.0, T - 0.1), Vector3(0, 0.5, 0), "stone", "#3a3430", Vector3.ZERO, 0.0))  # mortar core
	# sill beam, posts, braces, plaster, top plate (half-timbered upper wall)
	_wall_span(o, Rect2(-hx, 1.06, L, 0.14), holes, "wood_dark", "#4e3524", T + 0.04, 0.0)
	_wall_span(o, Rect2(-hx, H - 0.16, L, 0.16), [], "wood_dark", "#4e3524", T + 0.04, 0.0)
	var posts := []
	var n := int(round(L / 1.35))
	for i in n + 1:
		posts.append(-hx + 0.08 + (L - 0.16) * float(i) / float(n))
	for px in posts:
		var pr := Rect2(px - 0.08, 1.2, 0.16, H - 1.36)
		if not _hits(pr, holes):
			o.append(P.box(Vector3(0.16, H - 1.36, T + 0.03), Vector3(px, 1.2 + (H - 1.36) * 0.5, 0.0), "wood_dark", _tone(timber, 0.08), Vector3.ZERO, 0.012))
	# plaster panels between posts, with braces in some
	for i in posts.size() - 1:
		var a: float = posts[i] + 0.08
		var b: float = posts[i + 1] - 0.08
		var panel := Rect2(a, 1.2, b - a, H - 1.36)
		var cut := false
		for h in holes:
			if panel.intersects(h):
				cut = true
		if cut:
			_wall_span(o, panel, holes, "plaster", plaster, T - 0.04, 0.0)
		else:
			o.append(P.box(Vector3(b - a, H - 1.36, T - 0.04), Vector3((a + b) * 0.5, 1.2 + (H - 1.36) * 0.5, 0), "plaster", _tone(plaster, 0.05), Vector3.ZERO, 0.004))
			if rng.randf() < 0.6:
				var ang := rad_to_deg(atan2(H - 1.36, b - a)) * (1.0 if rng.randf() < 0.5 else -1.0)
				var dl := Vector2(b - a, H - 1.36).length()
				o.append(P.box(Vector3(dl - 0.1, 0.13, T + 0.02), Vector3((a + b) * 0.5, 1.2 + (H - 1.36) * 0.5, 0.0), "wood_dark", _tone(timber, 0.08), Vector3(0, 0, ang), 0.01))
	# windows: frame, mullions, glass, sill
	for wx in windows:
		var cx: float = wx
		var r := Rect2(cx - 0.6, 1.3, 1.2, 1.2)
		var fc := "#5a3e28"
		o.append(P.box(Vector3(1.32, 0.1, T + 0.12), Vector3(cx, r.position.y - 0.05, 0.03), "wood_dark", fc, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(1.32, 0.1, T + 0.04), Vector3(cx, r.end.y + 0.05, 0), "wood_dark", fc, Vector3.ZERO, 0.01))
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.1, 1.3, T + 0.04), Vector3(cx + sx * 0.65, r.get_center().y, 0), "wood_dark", fc, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(0.05, 1.2, 0.06), Vector3(cx, r.get_center().y, 0.0), "wood_dark", fc, Vector3.ZERO, 0.006))
		o.append(P.box(Vector3(1.2, 0.05, 0.06), Vector3(cx, r.get_center().y + 0.1, 0.0), "wood_dark", fc, Vector3.ZERO, 0.006))
		o.append(P.box(Vector3(1.2, 1.2, 0.015), Vector3(cx, r.get_center().y, -0.02), glass_mat, "#a8c0b8" if glass_mat == "glass" else "#e8a24e", Vector3.ZERO, 0.0))
		# a pot of herbs on the sill
		o.append(P.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.08, 0.12), Vector2(0, 0.12)], Vector3(cx + 0.35, r.position.y, 0.14), "brick", "#9a5a40"))
		for k in 5:
			o.append(P.limb(Vector3(cx + 0.35, r.position.y + 0.1, 0.14), Vector3(cx + 0.35 + _r(-0.08, 0.08), r.position.y + _r(0.2, 0.3), 0.14 + _r(-0.06, 0.06)), 0.012, 0.006, "grass", "#6a8a40"))
	# door: frame, lintel and an open plank door with iron straps
	if door != null:
		var dx: float = door
		o.append(P.box(Vector3(1.5, 0.18, T + 0.06), Vector3(dx, 2.34, 0), "wood_dark", "#4a3222", Vector3.ZERO, 0.012))
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.12, 2.3, T + 0.06), Vector3(dx + sx * 0.69, 1.15, 0), "wood_dark", "#4a3222", Vector3.ZERO, 0.012))
		var hinge := Vector3(dx - 0.6, 0, 0.18)
		var leaf := []
		for k in 5:
			leaf.append(P.box(Vector3(0.235, 2.2, 0.05), Vector3(0.12 + k * 0.24, 1.12, 0), "wood", _tone("#7a5232", 0.08), Vector3.ZERO, 0.008))
		for yy in [0.45, 1.75]:
			leaf.append(P.box(Vector3(1.0, 0.07, 0.02), Vector3(0.55, yy, 0.035), "iron", null, Vector3.ZERO, 0.004))
		leaf.append(P.torus(0.05, 0.01, Vector3(1.0, 1.1, 0.07), "iron", null, Vector3(90, 0, 0)))
		o.append_array(P.moved(leaf, hinge, -100.0 if params.get("door_open", true) else 0.0))
	# chimney stack on the back wall
	if params.has("chimney"):
		var cx: float = params["chimney"]
		var yy := 2.0
		while yy < 5.0:
			for k in 4:
				var bw := 0.25
				o.append(P.box(Vector3(bw - 0.012, 0.1, 0.5), Vector3(cx - 0.5 + bw * 0.5 + k * bw + (0.12 if int(yy * 10) % 2 == 0 else 0.0) * 0.0, yy + 0.05, -0.05),
					"brick", _tone("#8e5442", 0.12), Vector3.ZERO, 0.008))
			yy += 0.1
		o.append(P.box(Vector3(1.04, 3.0, 0.42), Vector3(cx, 3.5, -0.05), "brick", "#5a3a2e", Vector3.ZERO, 0.0))
		o.append(P.box(Vector3(1.14, 0.12, 0.6), Vector3(cx, 5.04, -0.05), "stone", "#5a5450", Vector3.ZERO, 0.02))
	# split into the always-visible stub and the cut-away upper wall
	var section: String = params.get("section", "all")
	if section == "all":
		return o
	var keep := []
	for part in o:
		var low: bool = (part["p"] as Vector3).y < 0.62
		if (section == "lower") == low:
			keep.append(part)
	return keep


static func _hits(r: Rect2, holes: Array) -> bool:
	if r.size.x <= 0.03 or r.size.y <= 0.03:
		return false
	for h in holes:
		if r.grow(-0.01).intersects(h):
			return true
	return false


## Fills a rectangle of wall with one material, leaving the holes open.
static func _wall_span(o: Array, r: Rect2, holes: Array, mat: String, col: String, T: float, z: float) -> void:
	var xs := [r.position.x, r.end.x]
	for h in holes:
		if h.position.x > r.position.x and h.position.x < r.end.x:
			xs.append(h.position.x)
		if h.end.x > r.position.x and h.end.x < r.end.x:
			xs.append(h.end.x)
	xs.sort()
	for i in xs.size() - 1:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		if b - a < 0.01:
			continue   # sliver between coincident edges (its cells were skipped below anyway)
		var y_cuts := [r.position.y, r.end.y]
		for h in holes:
			if Rect2(a + 0.001, r.position.y, b - a - 0.002, r.size.y).intersects(h):
				if h.position.y > r.position.y:
					y_cuts.append(h.position.y)
				if h.end.y < r.end.y:
					y_cuts.append(h.end.y)
		y_cuts.sort()
		for j in y_cuts.size() - 1:
			var cell := Rect2(a, y_cuts[j], b - a, y_cuts[j + 1] - y_cuts[j])
			if cell.size.x < 0.01 or cell.size.y < 0.01:
				continue
			var inside := false
			for h in holes:
				if h.encloses(cell.grow(-0.005)):
					inside = true
			if not inside:
				o.append(P.box(Vector3(cell.size.x, cell.size.y, T), Vector3(cell.get_center().x, cell.get_center().y, z), mat, col, Vector3.ZERO, 0.006))


static func beams() -> Array:
	var o := []
	for x in [-0.9, 2.7]:
		o.append(P.box(Vector3(0.2, 0.24, 8.7), Vector3(x, 3.28, 0), "wood_dark", _tone("#4a3222", 0.06), Vector3.ZERO, 0.015))
	return o


# --- the forge corner ---------------------------------------------------------------

static func forge() -> Array:
	var o := []
	# hearth: stone core faced with bricks
	o.append(P.box(Vector3(2.1, 0.8, 1.1), Vector3(0, 0.4, -0.05), "stone", "#3e3632", Vector3.ZERO, 0.0))
	var row := 0
	var y := 0.0
	while y < 0.8:
		var off := 0.0 if row % 2 == 0 else 0.13
		var x := -1.08 - off
		while x < 1.08:
			var a := maxf(x, -1.08)
			var b := minf(x + 0.26, 1.08)
			if b - a > 0.05:
				o.append(P.box(Vector3(b - a - 0.016, 0.085, 0.06), Vector3((a + b) * 0.5, y + 0.05, 0.53), "brick", _tone("#9a5a44", 0.14), Vector3.ZERO, 0.01))
			x += 0.26
		for side in [-1.0, 1.0]:
			var z := -0.6 + (0.13 if row % 2 == 1 else 0.0)
			while z < 0.5:
				var za := maxf(z, -0.6)
				var zb := minf(z + 0.26, 0.5)
				if zb - za > 0.05:
					o.append(P.box(Vector3(0.06, 0.085, zb - za - 0.016), Vector3(side * 1.08, y + 0.05, (za + zb) * 0.5), "brick", _tone("#9a5a44", 0.14), Vector3.ZERO, 0.01))
				z += 0.26
		y += 0.1
		row += 1
	# stone rim around the fire pit
	o.append(P.box(Vector3(2.3, 0.1, 0.32), Vector3(0, 0.86, 0.44), "stone", "#6a625a", Vector3.ZERO, 0.025))
	o.append(P.box(Vector3(2.3, 0.1, 0.32), Vector3(0, 0.86, -0.5), "stone", "#6a625a", Vector3.ZERO, 0.025))
	for side in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.62, 0.1, 0.62), Vector3(side * 0.84, 0.86, -0.03), "stone", "#6a625a", Vector3.ZERO, 0.025))
	# coal bed: dark lumps outside, glowing lumps in the heart
	o.append(P.box(Vector3(1.06, 0.06, 0.62), Vector3(0, 0.8, -0.03), "coal", "#181412", Vector3.ZERO, 0.0))
	for i in 46:
		var p := Vector3(_r(-0.5, 0.5), 0.83 + _r(0.0, 0.05), _r(-0.3, 0.26))
		var hot: bool = absf(p.x) < 0.33 and absf(p.z + 0.02) < 0.2 and rng.randf() < 0.85
		var r := _r(0.035, 0.06)
		o.append(P.ell(Vector3(r, r * 0.7, r * _r(0.8, 1.1)), p, "glow" if hot else "coal", ("#ff7a24" if rng.randf() < 0.6 else "#ffb046") if hot else _tone("#2a2420", 0.2), Vector3(0, _r(0, 90), 0)))
	# tuyere (air pipe from the bellows)
	o.append(P.cyl(0.05, 0.9, Vector3(-1.05, 0.72, -0.1), "iron", null, Vector3(0, 0, 90)))
	# hood: stepped brick hood narrowing into the flue
	var steps := [[2.2, 1.15, 1.72], [1.85, 0.95, 1.95], [1.5, 0.8, 2.18], [1.15, 0.68, 2.4]]
	for s in steps:
		o.append(P.box(Vector3(s[0], 0.24, s[1]), Vector3(0, s[2], -0.55 + s[1] * 0.5), "brick", _tone("#8a5040", 0.06), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(2.24, 0.06, 1.18), Vector3(0, 1.6, -0.55 + 0.59), "iron", "#3a3634", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.9, 1.0, 0.6), Vector3(0, 3.0, -0.42), "brick", "#7a4a3a", Vector3.ZERO, 0.02))
	# hood supports (iron brackets) and hanging tools
	for side in [-1.0, 1.0]:
		o.append(P.limb(Vector3(side * 1.08, 0.9, 0.45), Vector3(side * 1.08, 1.62, 0.5), 0.025, 0.025, "iron"))
	o.append(P.limb(Vector3(0.9, 1.55, 0.62), Vector3(0.95, 0.95, 0.72), 0.012, 0.012, "iron"))  # poker
	o.append(P.limb(Vector3(0.75, 1.55, 0.62), Vector3(0.72, 1.05, 0.7), 0.012, 0.012, "iron"))
	o.append(P.box(Vector3(0.1, 0.12, 0.02), Vector3(0.72, 1.0, 0.71), "iron", null, Vector3(10, 0, 0), 0.004))
	return o


static func bellows() -> Array:
	var o := []
	# trestle frame
	for x in [-0.32, 0.32]:
		for z in [-0.45, 0.45]:
			o.append(P.box(Vector3(0.08, 0.6, 0.08), Vector3(x, 0.3, z), "wood_dark", null, Vector3.ZERO, 0.01))
	for z in [-0.45, 0.45]:
		o.append(P.box(Vector3(0.74, 0.07, 0.08), Vector3(0, 0.62, z), "wood_dark", null, Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.08, 0.07, 1.0), Vector3(0.0, 0.2, 0), "wood_dark", null, Vector3.ZERO, 0.01))
	# teardrop boards with the leather bag between
	var drop := []
	for k in 13:
		var a := PI * float(k) / 12.0
		drop.append(Vector2(cos(a) * 0.34, -sin(a) * 0.34 - 0.0))
	drop.append(Vector2(-0.08, 0.62))
	drop.append(Vector2(0.08, 0.62))
	for yb in [0.68, 0.98]:
		o.append(P.ext(drop, 0.04, Vector3(0, yb, 0.05), "wood", "#7a5230", Vector3(-90, 0, 0)))
	o.append(P.ell(Vector3(0.34, 0.13, 0.42), Vector3(0, 0.83, -0.02), "leather", "#5a3a22"))
	for k in 4:
		o.append(P.torus(0.33 - k * 0.01, 0.008, Vector3(0, 0.76 + k * 0.05, -0.02), "leather", "#3a2414", Vector3.ZERO))
	o.append(P.cyl(0.035, 0.32, Vector3(0, 0.83, 0.64), "brass", null, Vector3(90, 0, 0), 0.02))
	# lever and chain
	o.append(P.limb(Vector3(0, 1.0, -0.2), Vector3(0, 1.55, -0.75), 0.03, 0.025, "wood_dark"))
	o.append(P.limb(Vector3(0, 1.55, -0.75), Vector3(0, 1.0, -0.76), 0.01, 0.01, "iron"))
	o.append(P.limb(Vector3(0, 1.0, -0.2), Vector3(0, 1.15, 0.2), 0.012, 0.012, "iron"))
	return o


static func anvil() -> Array:
	var o := []
	# stump with bark ring and iron band
	o.append(P.lathe([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.31, 0.06), Vector2(0.28, 0.4), Vector2(0.29, 0.44), Vector2(0, 0.44)], Vector3.ZERO, "wood_dark", "#4e3626", Vector3.ZERO, 20))
	o.append(P.cyl(0.272, 0.012, Vector3(0, 0.44, 0), "wood_pale", "#a07a52"))
	o.append(P.torus(0.29, 0.012, Vector3(0, 0.32, 0), "iron"))
	var c := "#3c3a3a"
	o.append(P.box(Vector3(0.34, 0.08, 0.26), Vector3(0, 0.49, 0), "iron", c, Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.2, 0.16, 0.14), Vector3(0, 0.6, 0), "iron", c, Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(0.46, 0.12, 0.16), Vector3(-0.02, 0.74, 0), "iron", c, Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.44, 0.012, 0.15), Vector3(-0.02, 0.806, 0), "steel", "#7a7c7e", Vector3.ZERO, 0.004))
	o.append(P.cyl(0.07, 0.3, Vector3(0.2, 0.75, 0), "iron", c, Vector3(0, 0, -90), 0.006))  # horn
	o.append(P.box(Vector3(0.1, 0.08, 0.13), Vector3(-0.29, 0.76, 0), "iron", c, Vector3.ZERO, 0.015))  # heel
	# hardy tools and scale on the stump
	o.append(P.box(Vector3(0.12, 0.03, 0.05), Vector3(0.05, 0.455, 0.2), "iron", null, Vector3(0, 30, 0), 0.006))
	return o


static func quench_trough() -> Array:
	var o := []
	for z in [-0.22, 0.22]:
		o.append(P.box(Vector3(1.15, 0.42, 0.05), Vector3(0, 0.27, z), "wood", "#6a4a30", Vector3.ZERO, 0.01))
	for x in [-0.55, 0.55]:
		o.append(P.box(Vector3(0.05, 0.42, 0.44), Vector3(x, 0.27, 0), "wood", "#6a4a30", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(1.1, 0.04, 0.4), Vector3(0, 0.07, 0), "wood", "#5a3e28", Vector3.ZERO, 0.0))
	o.append(P.box(Vector3(1.06, 0.01, 0.38), Vector3(0, 0.42, 0), "water", "#26363a", Vector3.ZERO, 0.0))
	for x in [-0.45, 0.45]:
		o.append(P.box(Vector3(0.05, 0.47, 0.52), Vector3(x, 0.27, 0), "iron", null, Vector3.ZERO, 0.005))
	for x in [-0.5, 0.5]:
		o.append(P.box(Vector3(0.08, 0.06, 0.08), Vector3(x, 0.03, 0.18), "wood_dark", null))
		o.append(P.box(Vector3(0.08, 0.06, 0.08), Vector3(x, 0.03, -0.18), "wood_dark", null))
	# a blade cooling in the water
	o.append(P.blade(0.5, 0.05, 0.01, 0.1, Vector3(0.2, 0.3, 0.05), "steel", "#4a4c50", Vector3(0, 0, -50)))
	return o


static func coal_bin() -> Array:
	var o := []
	for z in [-0.3, 0.3]:
		o.append(P.box(Vector3(0.9, 0.42, 0.04), Vector3(0, 0.21, z), "wood_dark", null, Vector3.ZERO, 0.008))
	for x in [-0.45, 0.45]:
		o.append(P.box(Vector3(0.04, 0.48, 0.64), Vector3(x, 0.24, 0), "wood_dark", null, Vector3.ZERO, 0.008))
	o.append(P.box(Vector3(0.86, 0.3, 0.56), Vector3(0, 0.15, 0), "coal", "#1e1a18", Vector3.ZERO, 0.0))
	for i in 40:
		var p := Vector3(_r(-0.38, 0.38), 0.3, _r(-0.24, 0.24))
		p.y += 0.12 * (1.0 - absf(p.x) / 0.4) * (1.0 - absf(p.z) / 0.25)
		var r := _r(0.03, 0.055)
		o.append(P.ell(Vector3(r, r * 0.75, r), p, "coal", _tone("#2a2622", 0.25)))
	# shovel stuck in the heap
	o.append(P.limb(Vector3(0.1, 0.35, 0.05), Vector3(0.32, 1.05, -0.12), 0.016, 0.016, "wood"))
	o.append(P.box(Vector3(0.2, 0.22, 0.02), Vector3(0.06, 0.33, 0.07), "iron", null, Vector3(-15, 0, 18), 0.006))
	return o


static func firewood() -> Array:
	var o := []
	var rows := [[0.0, 5], [0.17, 4], [0.33, 3], [0.48, 2]]
	for r in rows:
		var n: int = r[1]
		for i in n:
			var x := (float(i) - float(n - 1) * 0.5) * 0.17
			var rad := _r(0.065, 0.085)
			o.append(P.cyl(rad, _r(0.62, 0.72), Vector3(x, r[0] + 0.08, -0.33), "wood", _tone("#6a4a30", 0.12), Vector3(90, 0, 0), rad * _r(0.9, 1.0), 10))
			o.append(P.cyl(rad * 0.85, 0.01, Vector3(x, r[0] + 0.08, 0.33 + _r(-0.04, 0.03)), "wood_pale", _tone("#b89068", 0.1), Vector3(90, 0, 0), -1.0, 10))
	o.append(P.limb(Vector3(0.45, 0.0, 0.1), Vector3(0.52, 0.75, 0.0), 0.02, 0.02, "wood"))  # axe leaning
	o.append(P.ext([Vector2(0, 0), Vector2(0.14, -0.03), Vector2(0.16, 0.08), Vector2(0, 0.06)], 0.02, Vector3(0.52, 0.68, 0.0), "iron", null, Vector3(0, 90, 0)))
	return o


static func tool_wall() -> Array:
	var o := []
	o.append(P.box(Vector3(1.5, 0.9, 0.04), Vector3(0, 0, 0.0), "wood", "#7a5432", Vector3.ZERO, 0.01))
	for y in [-0.42, 0.42]:
		o.append(P.box(Vector3(1.56, 0.07, 0.05), Vector3(0, y, 0.01), "wood_dark", null, Vector3.ZERO, 0.008))
	var xs := [-0.6, -0.38, -0.16, 0.08, 0.3, 0.5]
	for i in xs.size():
		var x: float = xs[i]
		o.append(P.cyl(0.012, 0.06, Vector3(x, 0.32, 0.02), "wood_dark", null, Vector3(90, 0, 0)))
		match i % 3:
			0:  # tongs
				o.append(P.limb(Vector3(x, 0.32, 0.05), Vector3(x - 0.05, -0.3, 0.05), 0.01, 0.009, "iron"))
				o.append(P.limb(Vector3(x, 0.32, 0.05), Vector3(x + 0.05, -0.3, 0.05), 0.01, 0.009, "iron"))
				o.append(P.sph(0.02, Vector3(x, 0.26, 0.05), "iron"))
			1:  # hammer hanging head-down
				o.append(P.limb(Vector3(x, 0.3, 0.05), Vector3(x, -0.12, 0.05), 0.014, 0.016, "wood"))
				o.append(P.box(Vector3(0.14, 0.06, 0.06), Vector3(x, -0.15, 0.05), "iron", null, Vector3.ZERO, 0.01))
			2:  # file / chisel
				o.append(P.box(Vector3(0.025, 0.3, 0.01), Vector3(x, 0.12, 0.04), "steel", "#6a6c70", Vector3.ZERO, 0.003))
				o.append(P.limb(Vector3(x, 0.3, 0.04), Vector3(x, 0.38, 0.04), 0.012, 0.012, "wood"))
	# horseshoes on a peg
	for k in 3:
		o.append(P.torus(0.07, 0.012, Vector3(0.68, 0.1 - k * 0.02, 0.04 + k * 0.012), "iron", null, Vector3(90, 0, 90), 260.0))
	return o


static func grindstone() -> Array:
	var o := []
	for x in [-0.2, 0.2]:
		o.append(P.box(Vector3(0.07, 0.08, 0.9), Vector3(x, 0.04, 0), "wood_dark", null, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(0.07, 0.62, 0.07), Vector3(x, 0.34, -0.1), "wood_dark", null, Vector3(-8, 0, 0), 0.01))
		o.append(P.box(Vector3(0.07, 0.62, 0.07), Vector3(x, 0.34, 0.15), "wood_dark", null, Vector3(8, 0, 0), 0.01))
	o.append(P.limb(Vector3(-0.32, 0.62, 0), Vector3(0.32, 0.62, 0), 0.018, 0.018, "iron"))
	o.append(P.limb(Vector3(0.32, 0.62, 0), Vector3(0.32, 0.5, 0.1), 0.014, 0.014, "iron"))
	o.append(P.limb(Vector3(0.32, 0.5, 0.1), Vector3(0.45, 0.5, 0.1), 0.016, 0.02, "wood"))
	# water drip trough under the wheel
	o.append(P.box(Vector3(0.26, 0.12, 0.6), Vector3(0, 0.18, 0), "wood", "#6a4a30", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.22, 0.01, 0.56), Vector3(0, 0.23, 0), "water", null, Vector3.ZERO, 0.0))
	# treadle
	o.append(P.box(Vector3(0.12, 0.03, 0.5), Vector3(0.25, 0.06, -0.45), "wood", null, Vector3(8, 0, 0), 0.006))
	return o


static func grind_wheel() -> Array:
	var o := []
	o.append(P.cyl(0.33, 0.12, Vector3(-0.06, 0, 0), "stone", "#a09888", Vector3(0, 0, -90), -1.0, 28))
	o.append(P.cyl(0.07, 0.15, Vector3(-0.075, 0, 0), "wood_dark", null, Vector3(0, 0, -90)))
	# marks so the spin reads
	for k in 4:
		var a := TAU * float(k) / 4.0
		o.append(P.box(Vector3(0.124, 0.03, 0.03), Vector3(0, sin(a) * 0.29, cos(a) * 0.29), "stone", "#7a7266", Vector3(rad_to_deg(a), 0, 0), 0.004))
	return o


static func bucket() -> Array:
	var o := []
	o.append(P.lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.16, 0.3), Vector2(0.14, 0.3), Vector2(0.14, 0.28), Vector2(0, 0.28)], Vector3.ZERO, "wood", "#7a5634", Vector3.ZERO, 16))
	o.append(P.cyl(0.14, 0.005, Vector3(0, 0.27, 0), "water", null))
	for y in [0.06, 0.24]:
		o.append(P.torus(0.14 + y * 0.1, 0.008, Vector3(0, y, 0), "iron"))
	o.append(P.torus(0.15, 0.007, Vector3(0, 0.3, 0), "iron", null, Vector3(90, 0, 0), 180.0))
	return o


static func ingot_stack() -> Array:
	var o := []
	for layer in 4:
		for k in 3:
			var off := (float(k) - 1.0) * 0.1
			var p := Vector3(off, 0.03 + layer * 0.05, 0) if layer % 2 == 0 else Vector3(0, 0.03 + layer * 0.05, off)
			o.append(P.box(Vector3(0.26, 0.045, 0.08), p, "iron", _tone("#5c5a58", 0.08), Vector3(0, 0 if layer % 2 == 0 else 90, 0), 0.01))
	o.append(P.box(Vector3(0.24, 0.045, 0.075), Vector3(0.15, 0.025, 0.25), "steel", "#a8a8a8", Vector3(0, 30, 0), 0.01))
	return o


# --- furniture ----------------------------------------------------------------------

static func _table(o: Array, w: float, d: float, h: float, wood: String) -> void:
	var n := int(ceil(d / 0.16))
	for k in n:
		var z := -d * 0.5 + (float(k) + 0.5) * d / float(n)
		o.append(P.box(Vector3(w, 0.06, d / float(n) - 0.006), Vector3(0, h - 0.03, z), wood, _tone("#8a6240", 0.08), Vector3.ZERO, 0.008))
	for x in [-w * 0.5 + 0.08, w * 0.5 - 0.08]:
		for z in [-d * 0.5 + 0.07, d * 0.5 - 0.07]:
			o.append(P.box(Vector3(0.08, h - 0.06, 0.08), Vector3(x, (h - 0.06) * 0.5, z), "wood_dark", null, Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(w - 0.2, 0.06, 0.05), Vector3(0, h - 0.1, d * 0.5 - 0.07), "wood_dark", null, Vector3.ZERO, 0.008))
	o.append(P.box(Vector3(w - 0.2, 0.06, 0.05), Vector3(0, h - 0.1, -d * 0.5 + 0.07), "wood_dark", null, Vector3.ZERO, 0.008))


static func candle(pos: Vector3, h := 0.12) -> Array:
	return [
		P.cyl(0.045, 0.015, pos, "brass"),
		P.cyl(0.02, h, pos + Vector3(0, 0.015, 0), "paper", "#e8dcc0"),
		P.ell(Vector3(0.012, 0.03, 0.012), pos + Vector3(0, 0.015 + h + 0.03, 0), "lamp", "#ffc060"),
	]


static func mug(pos: Vector3) -> Array:
	return [
		P.lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.045, 0.1), Vector2(0, 0.1)], pos, "wood", "#7a5232", Vector3.ZERO, 12),
		P.torus(0.03, 0.008, pos + Vector3(0.05, 0.05, 0), "wood", "#6a4628", Vector3(90, 0, 0)),
		P.torus(0.043, 0.005, pos + Vector3(0, 0.08, 0), "iron"),
	]


static func book(pos: Vector3, size: Vector3, col: String, rot := Vector3.ZERO) -> Array:
	return [P.box(size, pos, "leather", col, rot, 0.006), P.box(size * Vector3(0.96, 0.9, 1.02) - Vector3(0.012, 0, 0), pos + Basis.from_euler(rot * PI / 180.0) * Vector3(0.008, 0, 0), "paper", "#e6d8b8", rot, 0.003)]


static func workbench() -> Array:
	var o := []
	_table(o, 2.2, 0.75, 0.9, "wood")
	o.append(P.box(Vector3(2.0, 0.04, 0.6), Vector3(0, 0.22, 0), "wood_dark", null, Vector3.ZERO, 0.006))
	# vise
	o.append(P.box(Vector3(0.16, 0.14, 0.12), Vector3(0.75, 0.97, 0.3), "iron", null, Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.16, 0.12, 0.04), Vector3(0.75, 0.96, 0.4), "iron", null, Vector3.ZERO, 0.008))
	o.append(P.limb(Vector3(0.75, 0.95, 0.42), Vector3(0.75, 0.95, 0.55), 0.012, 0.012, "iron"))
	o.append(P.limb(Vector3(0.67, 0.95, 0.55), Vector3(0.83, 0.95, 0.55), 0.01, 0.01, "iron"))
	# clutter: tools, a half-made helm, bread, mug, ledger, candle, leather scraps
	o.append(P.limb(Vector3(-0.2, 0.92, 0.15), Vector3(0.1, 0.92, 0.22), 0.013, 0.015, "wood"))
	o.append(P.box(Vector3(0.05, 0.05, 0.12), Vector3(0.12, 0.925, 0.225), "iron", null, Vector3(0, 13, 0), 0.008))
	o.append(P.box(Vector3(0.03, 0.01, 0.22), Vector3(-0.35, 0.905, 0.05), "steel", "#6a6c70", Vector3(0, 40, 0), 0.003))
	o.append(P.lathe([Vector2(0.14, 0), Vector2(0.14, 0.06), Vector2(0.12, 0.13), Vector2(0.07, 0.18), Vector2(0, 0.195)], Vector3(0.35, 0.9, -0.1), "steel", "#8a8e92", Vector3.ZERO, 18))
	o.append(P.ell(Vector3(0.11, 0.05, 0.06), Vector3(-0.75, 0.94, -0.15), "wood_pale", "#c0884a", Vector3(0, 20, 0)))
	o.append_array(mug(Vector3(-0.55, 0.9, 0.12)))
	o.append_array(book(Vector3(-0.85, 0.915, 0.15), Vector3(0.22, 0.03, 0.3), "#5a2a22", Vector3(0, -12, 0)))
	o.append_array(candle(Vector3(-0.98, 0.9, -0.22)))
	o.append(P.box(Vector3(0.3, 0.006, 0.2), Vector3(0.0, 0.903, -0.18), "leather", "#8a5a34", Vector3(0, 25, 0), 0.0))
	for k in 6:
		o.append(P.limb(Vector3(_r(-0.3, 0.3), 0.905, _r(-0.3, 0.3)), Vector3(_r(-0.3, 0.3), 0.905, _r(-0.3, 0.3)).normalized() * 0.05 + Vector3(0, 0.905, 0), 0.004, 0.004, "iron"))
	return o


static func wall_shelf() -> Array:
	var o := []
	for y in [0.0, 0.48]:
		o.append(P.box(Vector3(1.6, 0.04, 0.3), Vector3(0, y, 0.15), "wood", "#7a5432", Vector3.ZERO, 0.006))
		for x in [-0.65, 0.65]:
			o.append(P.ext([Vector2(0, 0), Vector2(0.24, 0), Vector2(0, -0.2)], 0.03, Vector3(x, y - 0.02, 0.02), "wood_dark", null, Vector3(0, -90, 0)))
	var cols := ["#5a2a22", "#2e3a4e", "#4e5a2e", "#6a4a22", "#3a2a3a"]
	var x := -0.7
	for i in 7:
		var h := _r(0.18, 0.26)
		var w := _r(0.035, 0.06)
		o.append_array(book(Vector3(x, 0.5 + h * 0.5, 0.15), Vector3(w, h, 0.18), cols[i % cols.size()], Vector3(0, 0, -12.0 if i == 6 else 0.0)))
		x += w + 0.008
	# jars and pots
	for k in 4:
		var p := Vector3(-0.55 + k * 0.2, 0.02, 0.15)
		var hj := _r(0.14, 0.22)
		o.append(P.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.075, hj * 0.6), Vector2(0.045, hj), Vector2(0.05, hj + 0.02), Vector2(0, hj + 0.02)], p, "brick" if k % 2 == 0 else "glass", "#8a5a40" if k % 2 == 0 else "#7a9a7a", Vector3.ZERO, 14))
	o.append_array(candle(Vector3(0.55, 0.02, 0.15), 0.1))
	o.append(P.box(Vector3(0.22, 0.14, 0.16), Vector3(0.45, 0.57, 0.15), "wood_dark", "#5a3a22", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.23, 0.03, 0.17), Vector3(0.45, 0.65, 0.15), "brass", null, Vector3.ZERO, 0.005))
	return o


static func stool() -> Array:
	var o := []
	o.append(P.cyl(0.19, 0.05, Vector3(0, 0.45, 0), "wood", "#7a5232", Vector3.ZERO, -1.0, 20))
	for k in 3:
		var a := TAU * float(k) / 3.0
		o.append(P.limb(Vector3(cos(a) * 0.1, 0.46, sin(a) * 0.1), Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2), 0.022, 0.018, "wood_dark"))
	return o


static func barrel(params: Dictionary) -> Array:
	var o := []
	var h: float = 0.9 * _r(0.92, 1.05)
	var r := 0.3
	var prof := [Vector2(0, 0), Vector2(r * 0.86, 0)]
	for k in 7:
		var t := float(k) / 6.0
		prof.append(Vector2(r * (0.86 + 0.14 * sin(t * PI)), h * t))
	prof.append(Vector2(0, h))
	o.append(P.lathe(prof, Vector3.ZERO, "wood", _tone("#7e5634", 0.1), Vector3.ZERO, 24))
	o.append(P.cyl(r * 0.8, 0.012, Vector3(0, h - 0.02, 0), "wood_dark", "#5a3e28"))
	for t in [0.1, 0.32, 0.68, 0.9]:
		o.append(P.torus(r * (0.87 + 0.14 * sin(t * PI)), 0.012, Vector3(0, h * t, 0), "iron"))
	if params.get("seed", 1) % 3 == 0:
		o.append_array(mug(Vector3(0.08, h, 0.05)))
	return o


static func crate(s: float) -> Array:
	var o := []
	o.append(P.box(Vector3(s - 0.04, s - 0.04, s - 0.04), Vector3(0, s * 0.5, 0), "wood", "#5a3e28", Vector3.ZERO, 0.0))
	var n := 3
	for face in 4:
		var rot := float(face) * 90.0
		var b := Basis(Vector3.UP, deg_to_rad(rot))
		for k in n:
			var y := (float(k) + 0.5) * s / float(n)
			o.append(P.box(Vector3(s - 0.06, s / float(n) - 0.012, 0.025), b * Vector3(0, 0, s * 0.5 - 0.0125) + Vector3(0, y, 0), "wood", _tone("#9a7048", 0.1), Vector3(0, rot, 0), 0.006))
		o.append(P.box(Vector3(Vector2(s, s).length() - 0.12, 0.06, 0.02), b * Vector3(0, 0, s * 0.5 + 0.008) + Vector3(0, s * 0.5, 0), "wood", "#7a5434", Vector3(0, rot, 45), 0.006))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.05, s, 0.05), Vector3(x * (s * 0.5 - 0.02), s * 0.5, z * (s * 0.5 - 0.02)), "wood_dark", null, Vector3.ZERO, 0.008))
	for k in n:
		o.append(P.box(Vector3(s - 0.02, 0.02, s / float(n) - 0.012), Vector3(0, s - 0.01, -s * 0.5 + (float(k) + 0.5) * s / float(n)), "wood", _tone("#9a7048", 0.1), Vector3.ZERO, 0.005))
	return o


static func sacks() -> Array:
	var o := []
	for k in 3:
		var p := Vector3(float(k) * 0.42 - 0.42, 0, _r(-0.1, 0.1))
		var h := _r(0.42, 0.55)
		o.append(P.ell(Vector3(0.2, h * 0.5, 0.17), p + Vector3(0, h * 0.5, 0), "cloth", _tone("#b09a6a", 0.08), Vector3(_r(-8, 8), _r(0, 90), _r(-8, 8))))
		o.append(P.lathe([Vector2(0.06, 0), Vector2(0.04, 0.06), Vector2(0.07, 0.12), Vector2(0, 0.13)], p + Vector3(0, h * 0.94, 0), "cloth", "#a08a5a"))
		o.append(P.torus(0.045, 0.01, p + Vector3(0, h * 0.97, 0), "rope"))
	return o


static func counter() -> Array:
	var o := []
	var w := 2.3
	o.append(P.box(Vector3(w, 0.08, 0.66), Vector3(0, 1.0, 0), "wood", "#7e5634", Vector3.ZERO, 0.015))
	var n := 13
	for k in n:
		var x := -w * 0.5 + 0.06 + (w - 0.12) * (float(k) + 0.5) / float(n)
		o.append(P.box(Vector3((w - 0.12) / float(n) - 0.01, 0.92, 0.04), Vector3(x, 0.48, -0.27), "wood", _tone("#8a6240", 0.1), Vector3.ZERO, 0.006))
	o.append(P.box(Vector3(w - 0.08, 0.9, 0.5), Vector3(0, 0.47, 0.03), "wood_dark", "#4a3222", Vector3.ZERO, 0.0))
	for y in [0.12, 0.85]:
		o.append(P.box(Vector3(w, 0.08, 0.06), Vector3(0, y, -0.29), "wood_dark", null, Vector3.ZERO, 0.01))
	# goods and the business of selling
	o.append_array(book(Vector3(-0.55, 1.055, 0.05), Vector3(0.34, 0.03, 0.26), "#5a2a22", Vector3(0, 8, 0)))
	o.append(P.ext([Vector2(0, 0), Vector2(0.02, 0.0), Vector2(0.03, 0.22), Vector2(0.0, 0.26)], 0.004, Vector3(-0.3, 1.07, 0.08), "paper", "#f0e8d8", Vector3(-70, 30, 0), 0.001))
	o.append(P.cyl(0.07, 0.015, Vector3(0.35, 1.04, 0.05), "brass"))
	o.append(P.limb(Vector3(0.35, 1.04, 0.05), Vector3(0.35, 1.32, 0.05), 0.01, 0.01, "brass"))
	o.append(P.limb(Vector3(0.2, 1.3, 0.05), Vector3(0.5, 1.3, 0.05), 0.008, 0.008, "brass"))
	for sx in [0.2, 0.5]:
		o.append(P.lathe([Vector2(0, 0), Vector2(0.06, 0.02), Vector2(0.065, 0.03), Vector2(0, 0.03)], Vector3(sx, 1.15, 0.05), "brass", null, Vector3.ZERO, 14))
	for k in 5:
		o.append(P.cyl(0.022, 0.006, Vector3(0.6 + _r(-0.02, 0.02), 1.04 + k * 0.007, 0.15), "gold"))
	o.append_array(candle(Vector3(1.0, 1.04, -0.15)))
	o.append(P.box(Vector3(0.3, 0.18, 0.2), Vector3(-0.95, 1.13, 0.0), "wood_dark", "#5a3a22", Vector3(0, -10, 0), 0.012))
	o.append(P.box(Vector3(0.31, 0.03, 0.21), Vector3(-0.95, 1.21, 0.0), "brass", null, Vector3(0, -10, 0), 0.005))
	o.append_array(P.moved(Equipment.item_parts("dagger"), Vector3(0.0, 1.05, -0.1), 70.0))
	return o


static func rug() -> Array:
	var o := []
	o.append(P.box(Vector3(2.1, 0.012, 1.35), Vector3(0, 0.006, 0), "cloth", "#6e2a22", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(1.8, 0.012, 1.05), Vector3(0, 0.01, 0), "cloth", "#a8864a", Vector3.ZERO, 0.002))
	o.append(P.box(Vector3(1.6, 0.012, 0.85), Vector3(0, 0.014, 0), "cloth", "#7e3428", Vector3.ZERO, 0.002))
	for k in 5:
		o.append(P.box(Vector3(0.1, 0.012, 0.65), Vector3(-0.6 + k * 0.3, 0.018, 0), "cloth", "#2e3a4e" if k % 2 == 0 else "#c8a868", Vector3.ZERO, 0.0))
	return o


# --- display furniture: reuses the equipment recipes ----------------------------------

static func _hang(o: Array, id: String, pos: Vector3, rot: Vector3) -> void:
	var parts := Equipment.item_parts(id)
	var b := Basis.from_euler(rot * PI / 180.0, EULER_ORDER_YXZ)
	for src in parts:
		var q: Dictionary = src.duplicate(true)
		if q["t"] == "limb":
			q["a"] = b * src["a"] + pos
			q["b"] = b * src["b"] + pos
			q["p"] = q["a"]
		else:
			q["p"] = b * src["p"] + pos
			q["r"] = (b * Basis.from_euler(src["r"] * PI / 180.0, EULER_ORDER_YXZ)).get_euler(EULER_ORDER_YXZ) * 180.0 / PI
		o.append(q)


static func weapon_rack() -> Array:
	var o := []
	for x in [-0.82, 0.82]:
		o.append(P.box(Vector3(0.1, 2.0, 0.12), Vector3(x, 1.0, -0.1), "wood_dark", null, Vector3.ZERO, 0.012))
		o.append(P.box(Vector3(0.24, 0.06, 0.4), Vector3(x, 0.03, 0.02), "wood_dark", null, Vector3.ZERO, 0.01))
	for y in [0.35, 1.6]:
		o.append(P.box(Vector3(1.74, 0.08, 0.1), Vector3(0, y, -0.08), "wood", "#7a5432", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(1.9, 0.1, 0.18), Vector3(0, 2.04, -0.1), "wood_dark", null, Vector3.ZERO, 0.012))
	o.append(P.box(Vector3(1.55, 0.6, 0.03), Vector3(0, 1.85, -0.0), "paint", "#6e2a22", Vector3.ZERO, 0.004))
	var ids := ["sword_steel", "axe_battle", "sword_great", "hammer_war", "sword_iron"]
	var xs := [-0.6, -0.3, 0.0, 0.3, 0.6]
	for i in ids.size():
		o.append(P.cyl(0.012, 0.08, Vector3(xs[i], 1.6, -0.03), "wood_dark", null, Vector3(90, 0, 0)))
		_hang(o, ids[i], Vector3(xs[i], 0.26 if ids[i] != "sword_great" else 0.12, 0.02), Vector3(0, 0, 0))
	return o


static func armor_stand(params: Dictionary) -> Array:
	var o := []
	o.append(P.cyl(0.26, 0.06, Vector3.ZERO, "wood_dark", null, Vector3.ZERO, 0.24, 6))
	o.append(P.limb(Vector3(0, 0.05, 0), Vector3(0, 1.0, 0), 0.03, 0.03, "wood"))
	var dims := Body.dims({"build": "average", "female": false})
	# a dress form standing in for the body
	var pose := Body.rest_bones(dims)
	var torso := Body.torso_parts(dims, "#b8a078", "cloth")
	o.append_array(P.moved(torso, pose["spine"], 0.0))
	o.append(P.ell(Vector3(0.14, 0.1, 0.11), pose["hips"] + Vector3(0, 0.02, 0), "cloth", "#a89068"))
	o.append(P.ell(Vector3(0.08, 0.1, 0.085), pose["head"] + Vector3(0, 0.1, 0), "wood_pale", "#b08a5e"))
	var gear := Equipment.wear_parts(params.get("armour", "chainmail"), dims, {})
	gear.merge(Equipment.wear_parts(params.get("helm", "helm_iron"), dims, {}), false)
	for bone in gear:
		if bone in ["sh_l", "sh_r", "ft_l", "ft_r", "th_l", "th_r", "fa_l", "fa_r", "hand_l", "hand_r"]:
			continue
		o.append_array(P.moved(gear[bone], pose[bone], 0.0))
	for side in [-1.0, 1.0]:
		o.append(P.limb(pose["ua_l"] * Vector3(side, 1, 1), pose["ua_l"] * Vector3(side, 1, 1) + Vector3(side * 0.05, -0.2, 0), 0.045, 0.04, "cloth", "#a89068"))
	return o


static func display_table() -> Array:
	var o := []
	_table(o, 1.7, 0.85, 0.82, "wood")
	o.append(P.box(Vector3(0.55, 0.008, 0.95), Vector3(0, 0.824, 0), "cloth", "#7e2c30", Vector3.ZERO, 0.002))
	_hang(o, "sword_mithril", Vector3(-0.5, 0.86, -0.15), Vector3(90, 90, 0))
	_hang(o, "dagger", Vector3(-0.55, 0.85, 0.22), Vector3(90, 75, 0))
	_hang(o, "mace_flanged", Vector3(0.05, 0.88, -0.22), Vector3(90, 95, 0))
	_hang(o, "sword_emberwarden", Vector3(-0.35, 0.86, 0.1), Vector3(90, 95, 0))
	_hang(o, "axe_hand", Vector3(0.45, 0.87, 0.2), Vector3(90, 100, 0))
	_hang(o, "sword_short", Vector3(0.55, 0.86, -0.2), Vector3(90, 80, 0))
	return o


static func weapon_barrel() -> Array:
	var o := barrel({"seed": 4})
	o.append(P.cyl(0.24, 0.02, Vector3(0, 0.6, 0), "coal", "#1e1a16"))
	var ids := ["sword_iron", "spear", "sword_short", "spear", "sword_iron"]
	for i in ids.size():
		var a := TAU * float(i) / float(ids.size())
		_hang(o, ids[i], Vector3(cos(a) * 0.12, 0.45, sin(a) * 0.12), Vector3(_r(-10, 10), _r(0, 360), _r(-12, 12)))
	return o


static func shield_rack() -> Array:
	var o := []
	for z in [-0.6, 0.6]:
		o.append(P.limb(Vector3(-0.3, 0, z), Vector3(0, 1.3, z), 0.03, 0.025, "wood_dark"))
		o.append(P.limb(Vector3(0.3, 0, z), Vector3(0, 1.3, z), 0.03, 0.025, "wood_dark"))
	o.append(P.limb(Vector3(0, 1.3, -0.65), Vector3(0, 1.3, 0.65), 0.03, 0.03, "wood"))
	o.append(P.limb(Vector3(-0.2, 0.25, -0.65), Vector3(-0.2, 0.25, 0.65), 0.025, 0.025, "wood"))
	o.append(P.limb(Vector3(0.2, 0.25, -0.65), Vector3(0.2, 0.25, 0.65), 0.025, 0.025, "wood"))
	_hang(o, "shield_round", Vector3(0.24, 0.62, -0.3), Vector3(0, 90, 12))
	_hang(o, "shield_kite", Vector3(0.24, 0.72, 0.3), Vector3(0, 90, 12))
	_hang(o, "shield_tower", Vector3(-0.24, 0.68, 0.0), Vector3(0, -90, -12))
	_hang(o, "shield_buckler", Vector3(0.0, 1.12, 0.45), Vector3(0, 90, 0))
	return o


# --- lights and outside -------------------------------------------------------------

static func lantern(pos: Vector3) -> Array:
	var o := []
	o.append(P.lathe([Vector2(0.09, 0), Vector2(0.1, 0.02), Vector2(0, 0.1)], pos + Vector3(0, 0.22, 0), "iron", null, Vector3.ZERO, 8))
	o.append(P.cyl(0.085, 0.03, pos, "iron", null, Vector3.ZERO, -1.0, 8))
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		o.append(P.limb(pos + Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), pos + Vector3(cos(a) * 0.08, 0.23, sin(a) * 0.08), 0.008, 0.008, "iron"))
	o.append(P.cyl(0.07, 0.2, pos + Vector3(0, 0.025, 0), "glass", "#e8c890", Vector3.ZERO, -1.0, 8))
	o.append(P.ell(Vector3(0.022, 0.045, 0.022), pos + Vector3(0, 0.11, 0), "lamp", "#ffc060"))
	o.append(P.torus(0.03, 0.006, pos + Vector3(0, 0.34, 0), "iron", null, Vector3(90, 0, 0)))
	return o


static func lantern_hanging() -> Array:
	var o := []
	for k in 5:
		o.append(P.torus(0.022, 0.005, Vector3(0, -0.04 - k * 0.055, 0), "iron", null, Vector3(90, 90.0 * float(k % 2), 0)))
	o.append_array(lantern(Vector3(0, -0.72, 0)))
	return o


static func street_lamp() -> Array:
	var o := []
	o.append(P.box(Vector3(0.36, 0.2, 0.36), Vector3(0, 0.1, 0), "stone", "#6a645c", Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(0.12, 2.9, 0.12), Vector3(0, 1.6, 0), "wood_dark", null, Vector3.ZERO, 0.012))
	o.append(P.box(Vector3(0.6, 0.08, 0.08), Vector3(0.24, 3.0, 0), "wood_dark", null, Vector3.ZERO, 0.01))
	o.append(P.limb(Vector3(0.03, 2.65, 0), Vector3(0.4, 2.98, 0), 0.015, 0.015, "iron"))
	o.append(P.limb(Vector3(0.45, 3.0, 0), Vector3(0.45, 2.8, 0), 0.006, 0.006, "iron"))
	o.append_array(lantern(Vector3(0.45, 2.43, 0)))
	return o


static func shop_sign() -> Array:
	var o := []
	o.append(P.limb(Vector3(0, 0.0, 0), Vector3(0, 0.0, 0.95), 0.018, 0.018, "iron"))
	o.append(P.limb(Vector3(0, -0.35, 0), Vector3(0, 0.0, 0.6), 0.012, 0.012, "iron"))
	var board := []
	for k in 13:
		var a := PI * float(k) / 12.0
		board.append(Vector2(cos(a) * 0.36, sin(a) * 0.12 - 0.5))
	board.append(Vector2(-0.36, -0.5))
	var pts := [Vector2(-0.36, -0.08), Vector2(0.36, -0.08), Vector2(0.36, -0.5)]
	for k in 13:
		var a := PI * float(k) / 12.0
		pts.append(Vector2(cos(a) * 0.36, -0.5 - sin(a) * 0.14))
	o.append(P.ext(pts, 0.04, Vector3(0, 0, 0.5), "wood", "#7a5232", Vector3(0, 90, 0), 0.01))
	o.append(P.ext([Vector2(-0.2, -0.22), Vector2(0.18, -0.22), Vector2(0.24, -0.26), Vector2(0.1, -0.3), Vector2(0.06, -0.38), Vector2(0.12, -0.44), Vector2(-0.12, -0.44), Vector2(-0.06, -0.38), Vector2(-0.12, -0.3), Vector2(-0.2, -0.28)], 0.06, Vector3(0, 0, 0.5), "iron", "#2a2420", Vector3(0, 90, 0), 0.004))
	for z in [0.25, 0.75]:
		o.append(P.limb(Vector3(0, -0.07, z), Vector3(0, 0.0, z), 0.006, 0.006, "iron"))
	o.append(P.ext([Vector2(-0.33, -0.1), Vector2(0.33, -0.1), Vector2(0.33, -0.13), Vector2(-0.33, -0.13)], 0.05, Vector3(0, 0, 0.5), "gold", "#b8923e", Vector3(0, 90, 0), 0.003))
	return o


static func grass_tufts() -> Array:
	var o := []
	var spots := []
	for i in 70:
		var p := Vector3(_r(-6.5, 6.5), -0.02, _r(-5.3, 4.5))
		if absf(p.x) < 5.6 and p.z > -4.75:
			continue
		spots.append(p)
	for i in 18:
		spots.append(Vector3(_r(-6.5, 6.5), -0.02, _r(6.35, 6.55)))
	for p in spots:
		var n := rng.randi_range(3, 6)
		var g := _tone("#6a7a3a", 0.15)
		for k in n:
			var tip: Vector3 = p + Vector3(_r(-0.08, 0.08), _r(0.1, 0.24), _r(-0.08, 0.08))
			o.append(P.limb(p + Vector3(_r(-0.03, 0.03), 0, _r(-0.03, 0.03)), tip, 0.014, 0.004, "grass", g))
		if rng.randf() < 0.25:
			o.append(P.sph(0.025, p + Vector3(0, _r(0.15, 0.22), 0), "paint", "#e0c050" if rng.randf() < 0.5 else "#c05a6a"))
		if rng.randf() < 0.3:
			o.append(P.ell(Vector3(_r(0.06, 0.12), _r(0.04, 0.07), _r(0.06, 0.1)), p + Vector3(0.12, 0.02, 0.05), "stone", _tone("#7a746a", 0.1)))
	return o
