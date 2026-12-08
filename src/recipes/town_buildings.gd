class_name TownBuildings
extends RefCounted
## Operation 003: multi-storey town buildings, as shape-part recipes.
##
## A building is a stack of storeys on one rectangle (interior w x d), with an
## optional jetty (each upper storey overhangs front and back), one roof, and
## per-storey wall styles: "timber" (half-timbered plaster on a stone plinth),
## "stone" (coursed rubble), "plank" (vertical boards: warehouse, stable).
##
## Floors are raised: the ground floor's top is FLOOR_Y above the street. The
## Pilot 002 floors sat exactly on the terrain's top face (y = 0), and the two
## coplanar surfaces Z-fought; see docs/IMPLEMENTATION_STATUS.md.
##
## Groups returned (all in the building's local frame; origin = centre of the
## footprint at street level, door side +Z):
##   shell            every exterior wall of every storey
##   s<k>_shell       storey k's exterior walls (storey 0: with signs, awnings)
##   roof             roof, gables, chimney
##   s<k>_low         storey k: wall stub below CUT m (always drawn when open)
##   s<k>_up_<side>   storey k: the rest of each wall (cut away camera-side)
##   s<k>_floor       storey k: the floor slab (stair hole left open)
## and info: base (Array of storey floor heights), top (eave height), dk (Array
## of storey depths, with the jetty).

const T := 0.36
const FLOOR_Y := 1.0 / 12.0     # ground floor top above the street
const SLAB := 0.24              # upper floor thickness (planks + joists)
const CUT := 0.62               # height of the wall stub left when cut away
const SIDES := ["front", "back", "left", "right"]


static func _r(a: float, b: float) -> float:
	return Props._r(a, b)


static func _t(hex, amt := 0.08) -> Color:
	if hex is Color:
		return Props._tone((hex as Color).to_html(false), amt)
	return Props._tone(hex, amt)


static func storey_bases(spec: Dictionary) -> Array:
	var out := []
	var y := FLOOR_Y
	for s in spec["storeys"]:
		out.append(y)
		y += float(s.get("h", 2.8))
	out.append(y)   # eave line
	return out


static func depth_of(spec: Dictionary, k: int) -> float:
	return float(spec.get("d", 6.0)) + 2.0 * float(spec.get("jetty", 0.0)) * k


static func build(spec: Dictionary) -> Dictionary:
	var w: float = spec.get("w", 7.0)
	var seed: int = spec.get("seed", 1)
	Props.rng.seed = seed * 9341 + 17
	var bases := storey_bases(spec)
	var storeys: Array = spec["storeys"]
	var out := {"shell": [], "roof": [], "base": bases, "top": bases[-1], "dk": []}
	for k in storeys.size():
		var st: Dictionary = storeys[k]
		var dk := depth_of(spec, k)
		out["dk"].append(dk)
		var y0: float = 0.0 if k == 0 else float(bases[k]) - SLAB
		var hh: float = float(bases[k + 1]) - y0
		var walls: Dictionary = st.get("walls", {})
		var style: String = st.get("style", "timber")
		var sides := {
			"back": [Vector3(0, y0, -(dk * 0.5 + T * 0.5)), 0.0, w + 2.0 * T],
			"front": [Vector3(0, y0, dk * 0.5 + T * 0.5), 180.0, w + 2.0 * T],
			"left": [Vector3(-(w * 0.5 + T * 0.5), y0, 0), 90.0, dk],
			"right": [Vector3(w * 0.5 + T * 0.5, y0, 0), -90.0, dk],
		}
		var low := []
		var sk := []
		var i := 0
		for side in SIDES:
			i += 1
			var wd: Dictionary = walls.get(side, {})
			var sgn: float = {"back": 1.0, "front": -1.0, "left": -1.0, "right": 1.0}[side]
			var p := {"len": sides[side][2], "h": hh, "style": style, "ground": k == 0,
				"sill": float(st.get("sill", 0.95)) + (0.0 if k == 0 else SLAB), "win_h": float(st.get("win_h", 1.15)), "win_w": float(st.get("win_w", 1.0)),
				"plaster": st.get("plaster", spec.get("plaster", "#cbbd9e")), "timber": st.get("timber", spec.get("timber", "#45301f")),
				"stone": st.get("stone", spec.get("stone", "#8a8070")), "lit": spec.get("lit", true), "shutters": st.get("shutters", spec.get("shutters", "")),
				"plinth": float(st.get("plinth", 0.7 if k == 0 else 0.0)), "seed": seed * 31 + k * 7 + i}
			var wins := []
			for wx in wd.get("windows", []):
				wins.append(float(wx) * sgn)
			p["windows"] = wins
			if wd.has("door"):
				p["door"] = float(wd["door"]) * sgn
				p["door_w"] = float(wd.get("door_w", 1.2))
				p["door_open"] = bool(wd.get("open", spec.get("door_open", false)))
				p["door_col"] = wd.get("door_col", "#4a3020")
			if wd.has("sealed"):
				p["sealed"] = float(wd["sealed"]) * sgn
			var parts := wall(p)
			var moved := P.moved(parts, sides[side][0], sides[side][1])
			var lo := []
			var up := []
			for part in moved:
				if (part["p"] as Vector3).y < y0 + CUT + (0.0 if k == 0 else SLAB):
					lo.append(part)
				else:
					up.append(part)
			low.append_array(lo)
			out["s%d_up_%s" % [k, side]] = up
			sk.append_array(moved)
		# corner posts / quoins tie the walls together
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				var cp := Vector3(cx * (w * 0.5 + T * 0.5), y0 + hh * 0.5, cz * (dk * 0.5 + T * 0.5))
				var post: Dictionary
				if style == "timber":
					post = P.box(Vector3(T + 0.06, hh, T + 0.06), cp, "wood_dark", _t(st.get("timber", spec.get("timber", "#45301f"))), Vector3.ZERO, 0.02)
				elif style == "plank":
					post = P.box(Vector3(T + 0.04, hh, T + 0.04), cp, "wood_dark", _t("#3e2c1e"), Vector3.ZERO, 0.02)
				else:
					post = P.box(Vector3(T + 0.08, hh, T + 0.08), cp, "stone", _t(st.get("stone", spec.get("stone", "#8a8070"))), Vector3.ZERO, 0.03)
				sk.append(post)
				if cp.y - hh * 0.5 < y0 + CUT:
					low.append(P.box(Vector3(post["size"].x, CUT, post["size"].z), Vector3(cp.x, y0 + CUT * 0.5, cp.z), post["m"], post["c"], Vector3.ZERO, 0.02))
		# jetty: the floor beams of an overhanging storey show on the outside
		if k > 0 and float(spec.get("jetty", 0.0)) > 0.0:
			for zs in [-1.0, 1.0]:
				var x := -w * 0.5 - T
				while x <= w * 0.5 + T:
					sk.append(P.box(Vector3(0.14, 0.16, float(spec["jetty"]) + 0.3), Vector3(x, y0 - 0.02, zs * (depth_of(spec, k - 1) * 0.5 + T + float(spec["jetty"]) * 0.5 - 0.15)), "wood_dark", _t("#3a281a"), Vector3.ZERO, 0.01))
					x += 0.6
		out["s%d_low" % k] = low
		out["s%d_shell" % k] = sk
		(out["shell"] as Array).append_array(sk)
		out["s%d_floor" % k] = floor_slab(w, dk, k, st, seed + k)
	# roof on the top storey
	var rs := spec.duplicate()
	rs["d"] = depth_of(spec, storeys.size() - 1)
	rs["h"] = bases[-1]
	rs["plaster"] = (storeys[-1] as Dictionary).get("plaster", spec.get("plaster", "#cbbd9e"))
	out["roof"] = Buildings.roof(rs)
	# signs and awnings belong to the shell
	if spec.has("sign"):
		(out["s0_shell"] as Array).append_array(shop_sign(spec["sign"], w, depth_of(spec, 0)))
	if spec.has("awning"):
		var aw: Dictionary = spec["awning"]
		(out["s0_shell"] as Array).append_array(awning(float(aw.get("x", 0.0)), float(aw.get("w", 2.4)), depth_of(spec, 0), aw.get("col", "#6e2a22"), float(aw.get("y", 2.45))))
	return out


## One wall in its own frame: x along the wall, y up from its base, z through
## (interior towards +z).
static func wall(p: Dictionary) -> Array:
	var o := []
	var L: float = p["len"]
	var H: float = p["h"]
	var style: String = p["style"]
	var hx := L * 0.5
	Props.rng.seed = int(p["seed"]) * 7919 + 3
	var holes := []
	var sill: float = p["sill"]
	var wh: float = p["win_h"]
	var ww: float = p["win_w"]
	var glass_mat := "window" if p.get("lit", true) else "glass"
	for wx in p["windows"]:
		holes.append(Rect2(wx - ww * 0.5, sill, ww, wh))
	var dw: float = p.get("door_w", 1.2)
	if p.has("door"):
		holes.append(Rect2(float(p["door"]) - dw * 0.5, 0.0, dw, 2.2 if p["ground"] else 2.0))
	var plaster: String = p["plaster"]
	var timber: String = p["timber"]
	var stone: String = p["stone"]
	var plinth: float = p["plinth"]
	match style:
		"stone":
			_courses(o, Rect2(-hx, 0.0, L, H), holes, stone, T, 0.26, 0.34)
			# lintels and sills in dressed stone
			for h in holes:
				var r: Rect2 = h
				o.append(P.box(Vector3(r.size.x + 0.3, 0.18, T + 0.04), Vector3(r.get_center().x, r.end.y + 0.09, 0.0), "stone", _t(Color(stone).lightened(0.12)), Vector3.ZERO, 0.02))
		"plank":
			_courses(o, Rect2(-hx, 0.0, L, minf(0.5, H)), holes, stone, T, 0.2, 0.3)
			var x := -hx
			while x < hx - 0.02:
				var bw := _r(0.2, 0.3)
				var x2 := minf(x + bw, hx)
				_span(o, Rect2(x, 0.5, x2 - x - 0.012, H - 0.6), holes, "wood_dark", _t("#5a4030", 0.1), T - 0.06, 0.0)
				x = x2
			_span(o, Rect2(-hx, H - 0.14, L, 0.14), [], "wood_dark", _t("#3a2a1c"), T + 0.02, 0.0)
		_:
			# half-timbered: optional stone plinth, sill beam, posts, braces, plaster
			var y := 0.0
			if plinth > 0.0:
				_courses(o, Rect2(-hx, 0.0, L, plinth), holes, stone, T + 0.02, 0.2, 0.27)
				y = plinth
			_span(o, Rect2(-hx, y, L, 0.14), holes, "wood_dark", _t(timber), T + 0.04, 0.0)
			_span(o, Rect2(-hx, H - 0.16, L, 0.16), [], "wood_dark", _t(timber), T + 0.04, 0.0)
			var y0 := y + 0.14
			var ph := H - 0.16 - y0
			var posts := []
			var n := int(round(L / 1.3))
			for i in n + 1:
				posts.append(-hx + 0.08 + (L - 0.16) * float(i) / float(maxi(1, n)))
			for px in posts:
				var pr := Rect2(px - 0.08, y0, 0.16, ph)
				if not Props._hits(pr, holes):
					o.append(P.box(Vector3(0.16, ph, T + 0.03), Vector3(px, y0 + ph * 0.5, 0.0), "wood_dark", _t(timber), Vector3.ZERO, 0.012))
			for i in posts.size() - 1:
				var a: float = posts[i] + 0.08
				var b: float = posts[i + 1] - 0.08
				var panel := Rect2(a, y0, b - a, ph)
				var cut := false
				for h in holes:
					if panel.intersects(h):
						cut = true
				if cut:
					_span(o, panel, holes, "plaster", _t(plaster, 0.04), T - 0.04, 0.0)
				else:
					o.append(P.box(Vector3(b - a, ph, T - 0.04), Vector3((a + b) * 0.5, y0 + ph * 0.5, 0), "plaster", _t(plaster, 0.05), Vector3.ZERO, 0.004))
					if Props.rng.randf() < 0.55:
						var ang := rad_to_deg(atan2(ph, b - a)) * (1.0 if Props.rng.randf() < 0.5 else -1.0)
						var dl := Vector2(b - a, ph).length()
						o.append(P.box(Vector3(dl - 0.12, 0.12, T + 0.02), Vector3((a + b) * 0.5, y0 + ph * 0.5, 0.0), "wood_dark", _t(timber), Vector3(0, 0, ang), 0.01))
					elif ph > 1.4:
						o.append(P.box(Vector3(b - a, 0.12, T + 0.02), Vector3((a + b) * 0.5, y0 + ph * 0.55, 0.0), "wood_dark", _t(timber), Vector3.ZERO, 0.01))
	# windows: frame, mullions, glazing (lit at night), optional shutters
	for wx in p["windows"]:
		var r := Rect2(wx - ww * 0.5, sill, ww, wh)
		var fc := "#4a3220"
		o.append(P.box(Vector3(ww + 0.16, 0.09, T + 0.14), Vector3(wx, sill - 0.045, 0.02), "wood_dark", fc, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(ww + 0.16, 0.09, T + 0.04), Vector3(wx, r.end.y + 0.045, 0), "wood_dark", fc, Vector3.ZERO, 0.01))
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.09, wh + 0.1, T + 0.04), Vector3(wx + sx * (ww * 0.5 + 0.03), r.get_center().y, 0), "wood_dark", fc, Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(0.045, wh, 0.06), Vector3(wx, r.get_center().y, 0.0), "wood_dark", fc, Vector3.ZERO, 0.005))
		o.append(P.box(Vector3(ww, 0.045, 0.06), Vector3(wx, r.get_center().y + wh * 0.1, 0.0), "wood_dark", fc, Vector3.ZERO, 0.005))
		o.append(P.box(Vector3(ww, wh, 0.015), Vector3(wx, r.get_center().y, -0.02), glass_mat, "#9cb0a8" if glass_mat == "glass" else "#e6a04a", Vector3.ZERO, 0.0))
		var sh: String = p.get("shutters", "")
		if sh != "":
			for sx in [-1.0, 1.0]:
				var sc := _t(sh, 0.06)
				o.append(P.box(Vector3(ww * 0.5, wh, 0.05), Vector3(wx + sx * (ww * 0.75 + 0.06), r.get_center().y, -T * 0.5 - 0.05), "wood", sc, Vector3.ZERO, 0.008))
				o.append(P.box(Vector3(ww * 0.5 - 0.06, 0.05, 0.03), Vector3(wx + sx * (ww * 0.75 + 0.06), r.get_center().y + wh * 0.3, -T * 0.5 - 0.09), "wood_dark", Color(sc).darkened(0.25), Vector3.ZERO, 0.004))
	# door: frame, leaf (closed, or swung in), threshold stone
	if p.has("door"):
		var dx: float = p["door"]
		var dh := 2.2 if p["ground"] else 2.0
		var fc2 := "#3a281a"
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.14, dh + 0.08, T + 0.08), Vector3(dx + sx * (dw * 0.5 + 0.05), dh * 0.5, 0), "wood_dark", fc2, Vector3.ZERO, 0.012))
		o.append(P.box(Vector3(dw + 0.3, 0.16, T + 0.1), Vector3(dx, dh + 0.06, 0), "wood_dark", fc2, Vector3.ZERO, 0.012))
		var dc: String = p.get("door_col", "#4a3020")
		if p.get("door_open", false):
			o.append(P.box(Vector3(0.07, dh - 0.04, dw - 0.06), Vector3(dx - dw * 0.5 + 0.06, dh * 0.5, dw * 0.5 + 0.1), "wood", _t(dc), Vector3.ZERO, 0.008))
		else:
			var nb := int(dw / 0.2)
			for b in nb:
				o.append(P.box(Vector3(dw / nb - 0.012, dh - 0.04, 0.07), Vector3(dx - dw * 0.5 + (b + 0.5) * dw / nb, dh * 0.5, -0.02), "wood", _t(dc, 0.06), Vector3.ZERO, 0.006))
			for yy in [0.45, dh - 0.45]:
				o.append(P.box(Vector3(dw - 0.08, 0.08, 0.04), Vector3(dx, yy, -0.07), "iron", "#2e2c2a", Vector3.ZERO, 0.004))
			o.append(P.torus(0.05, 0.012, Vector3(dx + dw * 0.32, 1.05, -0.09), "iron", "#3a3634", Vector3(90, 0, 0)))
		if p["ground"]:
			o.append(P.box(Vector3(dw + 0.3, 0.1, 0.55), Vector3(dx, 0.04, -T * 0.5 - 0.22), "stone", _t("#7a7268", 0.06), Vector3.ZERO, 0.02))
	# a sealed doorway: the old door bricked up behind its planks, barred and chained
	if p.has("sealed"):
		var sx0: float = p["sealed"]
		o.append_array(sealed_door(sx0))
	return o


## The old door to the undercroft: boarded, barred, chained and bricked up behind.
static func sealed_door(x: float) -> Array:
	var o := []
	var dw := 1.0
	var dh := 2.0
	# frame of an older, heavier doorway (stone arch voussoirs)
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.22, dh, T + 0.1), Vector3(x + sx * (dw * 0.5 + 0.11), dh * 0.5, 0.0), "stone", _t("#6e665c"), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(dw + 0.5, 0.26, T + 0.1), Vector3(x, dh + 0.13, 0.0), "stone", _t("#5e5850"), Vector3.ZERO, 0.02))
	# rubble infill set back in the opening
	var y := 0.0
	while y < dh - 0.02:
		var ch := _r(0.16, 0.24)
		var xx := x - dw * 0.5
		while xx < x + dw * 0.5 - 0.02:
			var cw := _r(0.22, 0.36)
			var x2 := minf(xx + cw, x + dw * 0.5)
			o.append(P.box(Vector3(x2 - xx - 0.02, minf(ch, dh - y) - 0.02, T - 0.12), Vector3((xx + x2) * 0.5, y + minf(ch, dh - y) * 0.5, 0.04), "stone", _t("#5a544e", 0.1), Vector3.ZERO, 0.02))
			xx = x2
		y += ch
	# old oak planks nailed across, on the room side (+z)
	for b in 4:
		o.append(P.box(Vector3(dw / 4.0 - 0.015, dh - 0.1, 0.06), Vector3(x - dw * 0.5 + (b + 0.5) * dw / 4.0, dh * 0.5, T * 0.5 + 0.02), "wood_dark", _t("#3a2a1e", 0.08), Vector3.ZERO, 0.006))
	for yy in [0.5, 1.45]:
		o.append(P.box(Vector3(dw + 0.5, 0.14, 0.08), Vector3(x, yy, T * 0.5 + 0.09), "wood_dark", _t("#2e2218"), Vector3(0, 0, _r(-6.0, 6.0)), 0.01))
	# an iron bar across in staples, and a chain with a heavy padlock
	o.append(P.box(Vector3(dw + 0.6, 0.07, 0.06), Vector3(x, 1.0, T * 0.5 + 0.16), "iron", "#2a2826", Vector3.ZERO, 0.006))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.08, 0.16, 0.1), Vector3(x + sx * (dw * 0.5 + 0.2), 1.0, T * 0.5 + 0.14), "iron", "#2a2826", Vector3.ZERO, 0.004))
	for k in 7:
		var t := float(k) / 6.0
		var cp := Vector3(x - 0.35 + t * 0.7, 1.24 - sin(t * PI) * 0.22, T * 0.5 + 0.2)
		o.append(P.torus(0.035, 0.01, cp, "iron", "#34302c", Vector3(0, 0, 90.0 if k % 2 == 0 else 0.0)))
	o.append(P.box(Vector3(0.12, 0.14, 0.06), Vector3(x, 0.95, T * 0.5 + 0.24), "iron", "#3a3430", Vector3.ZERO, 0.01))
	o.append(P.torus(0.04, 0.012, Vector3(x, 1.05, T * 0.5 + 0.24), "iron", "#3a3430", Vector3(90, 0, 0)))
	return o


static func _courses(o: Array, r: Rect2, holes: Array, stone: String, th: float, ch0: float, ch1: float) -> void:
	var y := r.position.y
	while y < r.end.y - 0.01:
		var ch := _r(ch0, ch1)
		var y2 := minf(y + ch, r.end.y)
		var x := r.position.x
		while x < r.end.x - 0.01:
			var cw := _r(0.3, 0.62)
			var x2 := minf(x + cw, r.end.x)
			var cell := Rect2(x, y, x2 - x, y2 - y)
			if not Props._hits(cell, holes):
				var c := _t(stone if Props.rng.randf() > 0.2 else Color(stone).darkened(0.12), 0.1)
				o.append(P.box(Vector3(x2 - x - 0.02, y2 - y - 0.02, th + _r(-0.01, 0.03)), Vector3((x + x2) * 0.5, (y + y2) * 0.5, _r(-0.01, 0.01)), "stone", c, Vector3.ZERO, 0.03))
			else:
				_span(o, cell, holes, "stone", c_hex(_t(stone, 0.1)), th, 0.0)
			x = x2
		y = y2
	_span(o, Rect2(r.position.x, r.position.y, r.size.x, r.size.y), holes, "stone", "#3a3430", th - 0.12, 0.0)


static func c_hex(c: Color) -> String:
	return "#" + c.to_html(false)


static func _span(o: Array, r: Rect2, holes: Array, mat: String, col, th: float, z: float) -> void:
	var hex: String = col if col is String else c_hex(col)
	Props._wall_span(o, r, holes, mat, hex, th, z)


## Floor slab of storey k: planks (or flagstones) on joists; leaves the stair
## hole (storey key "hole": [x, z, w, d]) open.
static func floor_slab(w: float, d: float, k: int, st: Dictionary, seed: int) -> Array:
	Props.rng.seed = seed * 131 + 7
	var o := []
	var kind: String = st.get("floor", "planks")
	var top := FLOOR_Y   # in the storey frame the floor top is at 0: shift later
	var hole := Rect2()
	if st.has("hole"):
		var h: Array = st["hole"]
		hole = Rect2(h[0] - h[2] * 0.5, h[1] - h[3] * 0.5, h[2], h[3])
	var th := FLOOR_Y if k == 0 else SLAB
	if kind == "flags":
		var z := -d * 0.5
		while z < d * 0.5 - 0.01:
			var x := -w * 0.5
			var rh := _r(0.4, 0.62)
			var z1 := minf(z + rh, d * 0.5)
			while x < w * 0.5 - 0.01:
				var fw := _r(0.4, 0.75)
				var x1 := minf(x + fw, w * 0.5)
				var cell := Rect2(x, z, x1 - x, z1 - z)
				if not (hole.has_area() and hole.intersects(cell.grow(-0.02))):
					o.append(P.box(Vector3(x1 - x - 0.03, th, z1 - z - 0.03), Vector3((x + x1) * 0.5, -th * 0.5, (z + z1) * 0.5), "stone", _t(st.get("floor_col", "#6e665c"), 0.12), Vector3.ZERO, 0.012))
				x = x1
			z = z1
	else:
		var pw := 0.235
		var z := -d * 0.5 + pw * 0.5
		var col: String = st.get("floor_col", "#6e4c30")
		while z < d * 0.5:
			var x := -w * 0.5 - _r(0.0, 1.0)
			while x < w * 0.5:
				var Lp := _r(1.3, 2.8)
				var a := maxf(x, -w * 0.5)
				var b := minf(x + Lp, w * 0.5)
				var cell := Rect2(a, z - pw * 0.5, maxf(b - a, 0.05), pw)
				if b - a > 0.05 and hole.has_area() and hole.intersects(cell.grow(-0.02)):
					# split the plank around the hole
					if hole.position.x > a + 0.05:
						o.append(P.box(Vector3(hole.position.x - a - 0.01, 0.06, pw - 0.012), Vector3((a + hole.position.x) * 0.5, -0.03, z), "wood", _t(col, 0.1), Vector3.ZERO, 0.006))
					if hole.end.x < b - 0.05:
						o.append(P.box(Vector3(b - hole.end.x - 0.01, 0.06, pw - 0.012), Vector3((hole.end.x + b) * 0.5, -0.03, z), "wood", _t(col, 0.1), Vector3.ZERO, 0.006))
				elif b - a > 0.05:
					o.append(P.box(Vector3(b - a - 0.012, 0.06, pw - 0.012), Vector3((a + b) * 0.5, -0.03, z), "wood", _t(col, 0.1), Vector3.ZERO, 0.006))
				x += Lp
			z += pw
		if k == 0:
			# sleepers under a raised ground floor
			o.append(P.box(Vector3(w, th - 0.06, d), Vector3(0, -0.06 - (th - 0.06) * 0.5, 0), "wood_dark", "#2e2016", Vector3.ZERO, 0.0))
	if k > 0:
		# joists (seen from the room below as the ceiling)
		var x := -w * 0.5 + 0.3
		while x < w * 0.5:
			if not (hole.has_area() and x > hole.position.x - 0.1 and x < hole.end.x + 0.1):
				o.append(P.box(Vector3(0.14, SLAB - 0.06, d), Vector3(x, -0.06 - (SLAB - 0.06) * 0.5, 0), "wood_dark", _t("#3e2a1c"), Vector3.ZERO, 0.01))
			x += 0.7
	return o


## A hanging shop sign on a bracket by the door: {x, icon, col}.
static func shop_sign(s: Dictionary, w: float, d: float) -> Array:
	var o := []
	var x: float = s.get("x", 0.0)
	var z := d * 0.5 + T
	var y: float = s.get("y", 2.7)
	o.append(P.box(Vector3(0.06, 0.06, 0.9), Vector3(x, y + 0.42, z + 0.45), "iron", "#2a2826", Vector3.ZERO, 0.005))
	o.append(P.box(Vector3(0.04, 0.4, 0.04), Vector3(x, y + 0.24, z + 0.12), "iron", "#2a2826", Vector3(35, 0, 0), 0.004))
	for zz in [0.25, 0.7]:
		o.append(P.limb(Vector3(x, y + 0.4, z + zz), Vector3(x, y + 0.32, z + zz), 0.008, 0.008, "iron", "#2a2826"))
	var col: String = s.get("col", "#6a4a2a")
	o.append(P.box(Vector3(0.05, 0.5, 0.62), Vector3(x, y + 0.06, z + 0.48), "wood", _t(col, 0.05), Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.06, 0.54, 0.66), Vector3(x, y + 0.06, z + 0.48), "wood_dark", "#2e2016", Vector3.ZERO, 0.01))
	var ic: String = s.get("icon", "")
	var c := Vector3(x, y + 0.06, z + 0.48)
	for sx in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.045, 0, 0)
		match ic:
			"anvil":
				o.append(P.box(Vector3(0.03, 0.08, 0.3), e + Vector3(0, 0.06, 0), "iron", "#3a3a3c", Vector3.ZERO, 0.004))
				o.append(P.box(Vector3(0.03, 0.12, 0.12), e + Vector3(0, -0.06, 0), "iron", "#3a3a3c", Vector3.ZERO, 0.004))
			"mug":
				o.append(P.box(Vector3(0.03, 0.22, 0.16), e, "brass", "#c09040", Vector3.ZERO, 0.004))
				o.append(P.torus(0.06, 0.015, e + Vector3(0, 0, 0.12), "brass", "#c09040", Vector3(0, 0, 90)))
			"bottle":
				o.append(P.lathe([Vector2(0, -0.14), Vector2(0.07, -0.14), Vector2(0.07, 0.0), Vector2(0.025, 0.08), Vector2(0.025, 0.14), Vector2(0, 0.14)], e, "glass", "#5a8a5a", Vector3(0, 0, 0), 8))
			"leaf":
				o.append(P.ell(Vector3(0.02, 0.16, 0.08), e, "leaf", "#5a7a3a", Vector3(0, 0, 0)))
			"loaf":
				o.append(P.ell(Vector3(0.02, 0.08, 0.16), e, "wood_pale", "#c08a4a"))
			"balls":
				for k in 3:
					var a := TAU * k / 3.0 + PI * 0.5
					o.append(P.sph(0.06, e + Vector3(0, sin(a) * 0.09, cos(a) * 0.09), "brass", "#d4a840"))
			"cards":
				o.append(P.box(Vector3(0.02, 0.2, 0.14), e + Vector3(0, 0, -0.05), "paper", "#e6dcc0", Vector3(12, 0, 0), 0.004))
				o.append(P.box(Vector3(0.025, 0.2, 0.14), e + Vector3(0, 0, 0.05), "paint", "#7e2418", Vector3(-12, 0, 0), 0.004))
			"anchor":
				o.append(P.box(Vector3(0.025, 0.28, 0.03), e, "iron", "#3a3a3c", Vector3.ZERO, 0.003))
				o.append(P.torus(0.1, 0.014, e + Vector3(0, -0.06, 0), "iron", "#3a3a3c", Vector3(0, 0, 90), 180.0))
			"rose":
				o.append(P.sph(0.07, e + Vector3(0, 0.04, 0), "paint", "#8a1e2a"))
				o.append(P.box(Vector3(0.015, 0.16, 0.015), e + Vector3(0, -0.08, 0), "leaf", "#3a5a2a", Vector3.ZERO, 0.0))
			"swan":
				o.append(P.ell(Vector3(0.02, 0.06, 0.13), e + Vector3(0, -0.05, 0), "paper", "#e8e4dc"))
				o.append(P.limb(e + Vector3(0, -0.02, 0.08), e + Vector3(0, 0.12, 0.04), 0.018, 0.014, "paper", "#e8e4dc"))
			"horse":
				o.append(P.ell(Vector3(0.02, 0.07, 0.14), e, "wood_dark", "#4a3020"))
				o.append(P.limb(e + Vector3(0, 0.03, 0.12), e + Vector3(0, 0.14, 0.16), 0.03, 0.025, "wood_dark", "#4a3020"))
			"paw":
				o.append(P.sph(0.07, e + Vector3(0, -0.03, 0), "wood_dark", "#4a3020"))
				for k in 3:
					o.append(P.sph(0.03, e + Vector3(0, 0.07, (k - 1) * 0.06), "wood_dark", "#4a3020"))
			"sun":
				o.append(P.sph(0.07, e, "gold", "#d4a840"))
				for k in 8:
					var a := TAU * k / 8.0
					o.append(P.box(Vector3(0.015, 0.06, 0.02), e + Vector3(0, sin(a) * 0.12, cos(a) * 0.12), "gold", "#d4a840", Vector3(rad_to_deg(-a), 0, 0), 0.0))
			"candle":
				o.append(P.cyl(0.035, 0.2, e + Vector3(0, -0.12, 0), "paper", "#e6dcc0"))
				o.append(P.ell(Vector3(0.015, 0.035, 0.02), e + Vector3(0, 0.12, 0), "lamp", "#ffc060"))
			"boot":
				o.append(P.box(Vector3(0.03, 0.2, 0.08), e + Vector3(0, 0.02, -0.03), "leather", "#4a2e1a", Vector3.ZERO, 0.01))
				o.append(P.box(Vector3(0.03, 0.07, 0.18), e + Vector3(0, -0.1, 0.02), "leather", "#4a2e1a", Vector3.ZERO, 0.01))
			"barrel":
				o.append(P.cyl(0.08, 0.22, e + Vector3(0, -0.11, 0), "wood", "#7a5432", Vector3(0, 0, 90), 0.09))
	return o


## A cloth awning over a shop window.
static func awning(x: float, aw: float, d: float, col: String, y: float) -> Array:
	var o := []
	var z := d * 0.5 + T
	var n := int(aw / 0.32)
	for i in n:
		var c := _t(col, 0.05) if i % 2 == 0 else _t("#d8c8a0", 0.04)
		o.append(P.box(Vector3(aw / n + 0.005, 0.03, 1.1), Vector3(x - aw * 0.5 + (i + 0.5) * aw / n, y, z + 0.5), "cloth", c, Vector3(-18, 0, 0), 0.004))
	o.append(P.box(Vector3(aw + 0.04, 0.12, 0.03), Vector3(x, y - 0.22, z + 1.02), "cloth", _t(col, 0.05), Vector3.ZERO, 0.0))
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(x + sx * aw * 0.5, y - 0.12, z + 1.04), Vector3(x + sx * aw * 0.5, y + 0.25, z), 0.015, 0.015, "wood_dark", "#3a2a1c"))
	return o
