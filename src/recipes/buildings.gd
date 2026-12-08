class_name Buildings
extends RefCounted
## Pilot 002: whole buildings from the Pilot 001 wall recipe plus roofs.
## A building is returned in separable groups so the presentation layer can
## hide what it does not need:
##   shell_low  - walls below 0.62 m (always drawn, the cut-away stub)
##   shell_up   - the rest of the walls (hidden on the side facing the camera
##                when the building is opened)
##   roof       - roof, gables, chimney (removed when the building is opened)
##   floor      - interior floor (only drawn when opened)
## Local frame: origin at the interior floor centre, front (door side) +Z.
## spec keys: w, d (interior size), h (wall height), roof ("shingle",
## "thatch", "slate"), pitch (deg), plaster, timber, roof_col, seed,
## walls: {front|back|left|right: {windows:[x..], door: x}}, chimney: x (or null)

const T := 0.36
const OVER := 0.38


static func build(spec: Dictionary) -> Dictionary:
	var w: float = spec.get("w", 7.0)
	var d: float = spec.get("d", 5.5)
	var h: float = spec.get("h", 3.0)
	var seed: int = spec.get("seed", 1)
	var walls: Dictionary = spec.get("walls", {})
	var out := {"shell_low": [], "shell_up": [], "roof": [], "floor": []}
	# the four walls; each wall's local +Z faces the interior
	var sides := {
		"back": [Vector3(0, 0, -(d * 0.5 + T * 0.5)), 0.0, w + 2.0 * T],
		"front": [Vector3(0, 0, d * 0.5 + T * 0.5), 180.0, w + 2.0 * T],
		"left": [Vector3(-(w * 0.5 + T * 0.5), 0, 0), 90.0, d],
		"right": [Vector3(w * 0.5 + T * 0.5, 0, 0), -90.0, d],
	}
	var k := 0
	for side in sides:
		k += 1
		var wd: Dictionary = walls.get(side, {})
		# spec gives positions along the wall in building coordinates (x for
		# front/back, z for left/right); the wall recipe wants its own local x
		var sgn: float = {"back": 1.0, "front": -1.0, "left": -1.0, "right": 1.0}[side]
		var wins := []
		for wx in wd.get("windows", []):
			wins.append(float(wx) * sgn)
		var p := {"len": sides[side][2], "h": h, "windows": wins, "seed": seed * 10 + k,
			"plaster": spec.get("plaster", "#cbbd9e"), "timber": spec.get("timber", "#45301f"),
			"lit": spec.get("lit", true), "door_open": spec.get("door_open", false)}
		if wd.has("door"):
			p["door"] = float(wd["door"]) * sgn
		for section in ["lower", "upper"]:
			p["section"] = section
			var parts := Props.build("wall", p)
			var key := "shell_low" if section == "lower" else "shell_up"
			var moved := P.moved(parts, sides[side][0], sides[side][1])
			(out[key] as Array).append_array(moved)
			if section == "upper":
				out["up_" + side] = moved   # per side, for the selected cutaway
	out["roof"] = roof(spec)
	out["floor"] = floor_parts(w, d, spec.get("floor", "planks"), seed)
	return out


## Gable roof, ridge along X.
static func roof(spec: Dictionary) -> Array:
	var w: float = spec.get("w", 7.0) + 2.0 * T
	var d: float = spec.get("d", 5.5) + 2.0 * T
	var h: float = spec.get("h", 3.0)
	var kind: String = spec.get("roof", "shingle")
	var pitch: float = spec.get("pitch", 42.0 if kind != "thatch" else 48.0)
	var a := deg_to_rad(pitch)
	var seed: int = spec.get("seed", 1)
	Props.rng.seed = seed * 7717 + 3
	var o := []
	var rise := d * 0.5 * tan(a)
	var span := d * 0.5 + OVER
	var slope_len := span / cos(a)
	var eave_y := h - OVER * tan(a)
	var col: String = spec.get("roof_col", {"shingle": "#5a4636", "thatch": "#76653f", "slate": "#4a484c"}[kind])
	var mat: String = kind
	var wl := w + 2.0 * OVER
	var front := []
	if kind == "thatch":
		# thick straw courses, ragged eave, sagging slightly with age
		var th := 0.34
		var rows := int(slope_len / 0.42) + 1
		for r in rows:
			var v := slope_len * (float(r) + 0.5) / float(rows)
			var y := eave_y + v * sin(a)
			var z := span - v * cos(a)
			front.append(P.box(Vector3(wl + Props._r(-0.06, 0.06), th, slope_len / rows + 0.12), Vector3(Props._r(-0.03, 0.03), y + th * 0.4, z),
				mat, Props._tone(col, 0.06), Vector3(rad_to_deg(a), 0, 0), 0.06))
		# ragged eave bundles
		var x := -wl * 0.5
		while x < wl * 0.5:
			var bw := Props._r(0.28, 0.42)
			front.append(P.ell(Vector3(bw * 0.6, 0.16, 0.2), Vector3(x + bw * 0.5, eave_y + 0.08, span - 0.02), mat, Props._tone(col, 0.1), Vector3(rad_to_deg(a) * 0.6, 0, 0)))
			x += bw
	else:
		# shingles / slates: overlapping courses of individual pieces
		var course := 0.2 if kind == "shingle" else 0.17
		var rows := int(slope_len / course) + 1
		var pw := 0.3 if kind == "shingle" else 0.26
		for r in rows:
			var v := course * float(r) + course * 0.5
			if v > slope_len:
				break
			var y := eave_y + v * sin(a)
			var z := span - v * cos(a)
			var x := -wl * 0.5 - (pw * 0.5 if r % 2 == 1 else 0.0)
			var tone := Props._r(-0.06, 0.06)
			while x < wl * 0.5:
				var sw := pw * Props._r(0.8, 1.15)
				var x0 := maxf(x, -wl * 0.5)
				var x1 := minf(x + sw, wl * 0.5)
				if x1 - x0 > 0.04:
					var c := Props._tone(col, 0.1)
					c = Color(c.r * (1.0 + tone), c.g * (1.0 + tone), c.b * (1.0 + tone))
					if Props.rng.randf() < 0.05:
						c = c.lerp(Color("#5a6040"), 0.35)  # moss
					front.append(P.box(Vector3(x1 - x0 - 0.015, 0.045, course * 1.65), Vector3((x0 + x1) * 0.5, y + 0.06, z),
						mat, c, Vector3(rad_to_deg(a) + Props._r(-2.0, 2.0), Props._r(-1.5, 1.5), 0), 0.008))
				x += sw
		# battens under the courses keep the roof closed seen from below
		front.append(P.box(Vector3(wl, 0.05, slope_len), Vector3(0, eave_y + slope_len * 0.5 * sin(a) - 0.01, span - slope_len * 0.5 * cos(a)),
			"wood_dark", "#3a2a1e", Vector3(rad_to_deg(a), 0, 0), 0.0))
	o.append_array(front)
	o.append_array(P.moved(front, Vector3.ZERO, 180.0))
	# ridge
	var ridge_y := h + rise
	if kind == "thatch":
		o.append(P.limb(Vector3(-wl * 0.5, ridge_y + 0.18, 0), Vector3(wl * 0.5, ridge_y + 0.18, 0), 0.24, 0.24, mat, Color(col).darkened(0.12)))
	else:
		o.append(P.box(Vector3(wl + 0.04, 0.12, 0.26), Vector3(0, ridge_y + 0.08, 0), "wood_dark" if kind == "shingle" else "slate", "#3e2e22" if kind == "shingle" else "#3c3a3e", Vector3.ZERO, 0.02))
	# gable ends: plaster triangle with timber, barge boards
	var plaster: String = spec.get("plaster", "#cbbd9e")
	var timber: String = spec.get("timber", "#45301f")
	for sx in [-1.0, 1.0]:
		var gx: float = sx * (w * 0.5 - T * 0.5)
		var tri := [Vector2(-d * 0.5, 0.0), Vector2(d * 0.5, 0.0), Vector2(0.0, rise)]
		o.append(P.ext(tri, T - 0.06, Vector3(gx, h, 0), "plaster", Props._tone(plaster, 0.04), Vector3(0, 90, 0), 0.0))
		o.append(P.box(Vector3(T + 0.02, 0.16, d), Vector3(gx, h + 0.08, 0), "wood_dark", timber, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(T + 0.03, rise, 0.16), Vector3(gx, h + rise * 0.5, 0), "wood_dark", timber, Vector3.ZERO, 0.01))
		for sz in [-1.0, 1.0]:
			# braces and barge boards
			var ang := rad_to_deg(a)
			o.append(P.box(Vector3(T + 0.02, 0.12, d * 0.36), Vector3(gx, h + rise * 0.28, sz * d * 0.2), "wood_dark", timber, Vector3(sz * ang * -1.0, 0, 0), 0.01))
			var bl := slope_len + 0.05
			o.append(P.box(Vector3(0.08, 0.22, bl), Vector3(sx * (wl * 0.5 + 0.02), eave_y + bl * 0.5 * sin(a) + 0.08, sz * (span - bl * 0.5 * cos(a))),
				"wood_dark", Color(timber).darkened(0.1), Vector3(sz * ang, 0, 0), 0.01))
		# a small vent / owl hole in the gable
		o.append(P.box(Vector3(T + 0.04, 0.22, 0.3), Vector3(gx, h + rise * 0.6, 0), "wood_dark", "#1a120c", Vector3.ZERO, 0.0))
	# chimney
	var cx = spec.get("chimney", null)
	if cx != null:
		var cz: float = spec.get("chimney_z", -d * 0.25)
		var top := ridge_y + 0.7
		var y := h - 0.4
		var row := 0
		while y < top:
			for kx in 3:
				for kz in 2:
					var bw := 0.25
					o.append(P.box(Vector3(bw - 0.014, 0.11, 0.3 - 0.014), Vector3(cx - 0.25 + kx * 0.25 + (0.06 if row % 2 == 0 else -0.06), y + 0.055, cz - 0.15 + kz * 0.3),
						"brick" if kind != "slate" else "stone", Props._tone("#7a4a3a" if kind != "slate" else "#6a6460", 0.12), Vector3.ZERO, 0.008))
			y += 0.11
			row += 1
		o.append(P.box(Vector3(0.7, top - h + 0.4, 0.56), Vector3(cx, h - 0.4 + (top - h + 0.4) * 0.5, cz), "brick", "#3a2620", Vector3.ZERO, 0.0))
		o.append(P.box(Vector3(0.86, 0.1, 0.72), Vector3(cx, top + 0.05, cz), "stone", "#4e4a46", Vector3.ZERO, 0.02))
	return o


static func floor_parts(w: float, d: float, kind: String, seed: int) -> Array:
	Props.rng.seed = seed * 131 + 7
	var o := []
	if kind == "flags":
		var z := -d * 0.5
		while z < d * 0.5:
			var x := -w * 0.5
			var rh := Props._r(0.4, 0.6)
			while x < w * 0.5:
				var fw := Props._r(0.4, 0.75)
				var x1 := minf(x + fw, w * 0.5)
				var z1 := minf(z + rh, d * 0.5)
				o.append(P.box(Vector3(x1 - x - 0.03, 0.06, z1 - z - 0.03), Vector3((x + x1) * 0.5, -0.03, (z + z1) * 0.5), "stone", Props._tone("#6e665c", 0.12), Vector3.ZERO, 0.015))
				x = x1
			z += rh
		return o
	var pw := 0.235
	var z := -d * 0.5 + pw * 0.5
	while z < d * 0.5:
		var x := -w * 0.5 - Props._r(0.0, 1.0)
		while x < w * 0.5:
			var L := Props._r(1.3, 2.8)
			var a := maxf(x, -w * 0.5)
			var b := minf(x + L, w * 0.5)
			o.append(P.box(Vector3(b - a - 0.012, 0.05, pw - 0.012), Vector3((a + b) * 0.5, -0.025, z), "wood", Props._tone("#6e4c30", 0.1), Vector3.ZERO, 0.006))
			x += L
		z += pw
	return o
