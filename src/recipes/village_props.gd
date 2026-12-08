class_name VillageProps
extends RefCounted
## Pilot 002 recipes for the village: outdoor furniture, trees and the
## furniture of ordinary homes and the tavern. Same part vocabulary and same
## seeded-variation rules as Props (Pilot 001); unknown types fall back to
## Props so every Pilot 001 recipe is usable in the village too.

const VOX := {
	"tree": 1.0 / 16.0, "tree_pine": 1.0 / 16.0, "bush": 1.0 / 24.0, "haystack": 1.0 / 24.0,
	"fence": 1.0 / 32.0, "well": 1.0 / 32.0, "market_stall": 1.0 / 32.0, "cart": 1.0 / 32.0,
}


static func vox_size(type: String) -> float:
	return VOX.get(type, Props.vox_size(type))


static func build(type: String, params: Dictionary = {}) -> Array:
	var seed: int = params.get("seed", 1)
	Props.rng.seed = hash(type) ^ (seed * 7919)
	P._seed = absi(hash(type) % 10000) * 100 + seed * 1000
	match type:
		"well": return well()
		"market_stall": return market_stall(params)
		"cart": return cart()
		"fence": return fence(params.get("len", 3.0))
		"tree": return tree(params)
		"tree_pine": return tree_pine(params)
		"bush": return bush()
		"haystack": return haystack()
		"bench": return bench()
		"signpost": return signpost()
		"trough": return trough()
		"garden": return garden(params)
		"bed": return bed(params)
		"hearth": return hearth()
		"dining_table": return dining_table()
		"bar": return bar()
		"chest": return chest()
		"relic_stand": return relic_stand(params)
		"lamp_post": return lamp_post()
		"woodpile": return woodpile()
		"noticeboard": return noticeboard()
		"rack_tools": return rack_tools()
	return Props.build(type, params)


static func _r(a: float, b: float) -> float:
	return Props._r(a, b)


static func _t(hex: String, amt := 0.08) -> Color:
	return Props._tone(hex, amt)


# --- outdoors -----------------------------------------------------------------------

static func well() -> Array:
	var o := []
	# round stone drum
	var n := 16
	for ring in 4:
		for i in n:
			var a := TAU * (float(i) + 0.5 * (ring % 2)) / n
			o.append(P.box(Vector3(0.36, 0.2, 0.22), Vector3(cos(a) * 0.72, 0.1 + ring * 0.21, sin(a) * 0.72), "stone", _t("#7a7268", 0.12), Vector3(0, -rad_to_deg(a) + 90, 0), 0.03))
	o.append(P.cyl(0.62, 0.7, Vector3(0, 0.0, 0), "stone", "#2a2826", Vector3.ZERO, -1.0, 20))
	o.append(P.cyl(0.6, 0.02, Vector3(0, 0.5, 0), "water", "#1e2a2a", Vector3.ZERO, -1.0, 20))
	o.append(P.torus(0.74, 0.08, Vector3(0, 0.86, 0), "stone", "#857c70", Vector3.ZERO))
	# posts, roof and winch
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.12, 1.75, 0.12), Vector3(sx * 0.72, 0.95, 0), "wood_dark", _t("#4a3424"), Vector3.ZERO, 0.012))
	o.append(P.limb(Vector3(-0.8, 1.5, 0), Vector3(0.8, 1.5, 0), 0.05, 0.05, "wood", "#5a4030"))
	o.append(P.limb(Vector3(0.8, 1.5, 0), Vector3(0.95, 1.35, 0.15), 0.02, 0.02, "iron"))
	o.append(P.limb(Vector3(0.0, 1.48, 0), Vector3(0.0, 0.95, 0), 0.008, 0.008, "rope"))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.13, 0.2), Vector2(0, 0.2)], Vector3(0, 0.78, 0), "wood", "#6a4a2c"))
	for sz in [-1.0, 1.0]:
		o.append(P.box(Vector3(1.9, 0.04, 0.8), Vector3(0, 2.0, sz * 0.32), "shingle", _t("#5a4636"), Vector3(sz * -30.0, 0, 0), 0.01))
	o.append(P.box(Vector3(1.95, 0.08, 0.1), Vector3(0, 2.2, 0), "wood_dark", "#3e2e22", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.36, 0.2, 0.3), Vector3(0.95, 0.1, 0.55), "wood", "#6a4a2c", Vector3(0, 20, 0), 0.01))  # bucket stand
	o.append_array(P.moved(Props.bucket(), Vector3(0.95, 0.2, 0.55)))
	return o


static func market_stall(params: Dictionary) -> Array:
	var o := []
	var cloth: String = params.get("cloth", ["#6e2a22", "#3e4a5a", "#6a5a2e", "#4a5a3a"][Props.rng.randi() % 4])
	Props._table(o, 2.2, 0.95, 0.9, "wood")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.1, 2.3 if sz < 0 else 2.0, 0.1), Vector3(sx * 1.08, (2.3 if sz < 0 else 2.0) * 0.5, sz * 0.5), "wood_dark", _t("#4a3424"), Vector3.ZERO, 0.01))
	# striped awning, slightly sagging
	var stripes := 7
	for i in stripes:
		var x := -1.15 + 2.3 * (float(i) + 0.5) / stripes
		var c: String = cloth if i % 2 == 0 else "#bcae8a"
		o.append(P.box(Vector3(2.3 / stripes + 0.005, 0.03, 1.3), Vector3(x, 2.17, 0.02), "cloth", _t(c, 0.05), Vector3(-13, 0, 0), 0.0))
	o.append(P.box(Vector3(2.3, 0.18, 0.02), Vector3(0, 1.97, 0.66), "cloth", _t(cloth, 0.04), Vector3.ZERO, 0.0))
	# goods: produce baskets, cloth bolts or pots
	var goods: String = params.get("goods", ["produce", "cloth", "pots"][Props.rng.randi() % 3])
	for i in 4:
		var x := -0.78 + i * 0.52
		match goods:
			"produce":
				o.append(P.lathe([Vector2(0, 0), Vector2(0.16, 0.0), Vector2(0.2, 0.14), Vector2(0, 0.14)], Vector3(x, 0.9, 0.05), "rope", "#8a7048"))
				var fc: String = ["#8a2a1e", "#a8822e", "#5a6a2a", "#6a3a52"][i]
				for k in 6:
					o.append(P.sph(0.045, Vector3(x + _r(-0.1, 0.1), 1.05, 0.05 + _r(-0.1, 0.1)), "leaf", _t(fc, 0.1)))
			"cloth":
				o.append(P.cyl(0.09, 0.5, Vector3(x, 0.99, 0.05), "cloth", _t(["#6a3a2a", "#3a4a5e", "#7a6a42", "#4a3a5a"][i], 0.05), Vector3(0, 0, 90), -1.0, 12))
			"pots":
				o.append(P.lathe([Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.12, 0.1), Vector2(0.06, 0.2), Vector2(0.07, 0.24), Vector2(0, 0.24)], Vector3(x, 0.9, 0.05), "brick", _t("#8a5a40", 0.12)))
	o.append_array(P.moved(Props.crate(0.5), Vector3(0.7, 0, -0.85), 15.0))
	o.append_array(P.moved(Props.sacks(), Vector3(-0.6, 0, -0.9), 0.0, 0.7))
	return o


static func cart() -> Array:
	var o := []
	o.append(P.box(Vector3(1.0, 0.08, 1.8), Vector3(0, 0.62, 0), "wood", "#6a4a2c", Vector3.ZERO, 0.01))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.05, 0.36, 1.8), Vector3(sx * 0.5, 0.82, 0), "wood", _t("#6a4a2c"), Vector3.ZERO, 0.01))
		var hub := Vector3(sx * 0.6, 0.45, -0.2)
		o.append(P.torus(0.42, 0.04, hub, "wood_dark", "#4a3424", Vector3(0, 0, 90)))
		for k in 8:
			var a := TAU * k / 8.0
			o.append(P.limb(hub, hub + Vector3(0, sin(a), cos(a)) * 0.4, 0.02, 0.02, "wood_dark", "#4a3424"))
		o.append(P.cyl(0.07, 0.1, hub - Vector3(0.05, 0, 0), "iron", null, Vector3(0, 0, 90), -1.0, 10))
		o.append(P.limb(Vector3(sx * 0.35, 0.6, 0.85), Vector3(sx * 0.3, 0.32, 2.0), 0.035, 0.03, "wood", "#6a4a2c"))
	o.append(P.box(Vector3(0.36, 0.05, 1.8), Vector3(0, 0.52, 0), "wood_dark", "#3e2e20", Vector3.ZERO, 0.0))
	# load: sacks and a barrel
	o.append_array(P.moved(Props.sacks(), Vector3(0, 0.66, -0.3), 90.0, 0.7))
	o.append_array(P.moved(Props.barrel({"seed": 4}), Vector3(0.1, 0.66, 0.45), 0.0, 0.7))
	return o


static func fence(L: float) -> Array:
	var o := []
	var n := maxi(1, int(L / 1.2))
	for i in n + 1:
		var x := -L * 0.5 + L * float(i) / n
		o.append(P.box(Vector3(0.1, 1.0 + _r(-0.06, 0.05), 0.1), Vector3(x, 0.48, 0), "wood_dark", _t("#4e3a2a", 0.12), Vector3(_r(-3, 3), _r(0, 20), _r(-3, 3)), 0.01))
	for y in [0.4, 0.8]:
		o.append(P.box(Vector3(L, 0.08, 0.05), Vector3(0, y + _r(-0.03, 0.03), 0.06), "wood", _t("#6a503a", 0.1), Vector3(0, 0, _r(-1.5, 1.5)), 0.006))
	return o


static func tree(params: Dictionary) -> Array:
	var o := []
	var hgt: float = params.get("h", _r(4.5, 6.5))
	var lean := Vector3(_r(-0.3, 0.3), 0, _r(-0.3, 0.3))
	var top := Vector3(0, hgt * 0.55, 0) + lean
	o.append(P.limb(Vector3(0, -0.1, 0), top, 0.26, 0.16, "bark", _t("#4a3a2c")))
	# roots
	for k in 4:
		var a := TAU * k / 4.0 + _r(-0.3, 0.3)
		o.append(P.limb(Vector3(0, 0.25, 0), Vector3(cos(a) * 0.6, -0.05, sin(a) * 0.6), 0.14, 0.05, "bark", "#46382a"))
	# boughs and leaf clusters
	var leaf: String = params.get("leaf", ["#465630", "#4e5a2e", "#3e4e2c"][Props.rng.randi() % 3])
	for k in 5:
		var a := TAU * k / 5.0 + _r(-0.4, 0.4)
		var tip := top + Vector3(cos(a) * _r(0.9, 1.5), _r(0.4, 1.2), sin(a) * _r(0.9, 1.5))
		o.append(P.limb(top - Vector3(0, 0.4, 0), tip, 0.1, 0.05, "bark", "#4a3a2c"))
		o.append(P.ell(Vector3(_r(1.0, 1.5), _r(0.8, 1.1), _r(1.0, 1.5)), tip + Vector3(0, 0.2, 0), "leaf", _t(leaf, 0.1)))
	o.append(P.ell(Vector3(1.6, 1.3, 1.6), top + Vector3(0, 1.4, 0), "leaf", _t(leaf, 0.08)))
	o.append(P.ell(Vector3(1.1, 0.9, 1.1), top + Vector3(_r(-0.4, 0.4), 2.4, _r(-0.4, 0.4)), "leaf", _t(leaf, 0.1).lightened(0.05)))
	return o


static func tree_pine(params: Dictionary) -> Array:
	var o := []
	var hgt: float = params.get("h", _r(6.0, 8.0))
	o.append(P.limb(Vector3(0, -0.1, 0), Vector3(0, hgt, 0), 0.22, 0.06, "bark", "#3e2e24"))
	var tiers := 6
	for k in tiers:
		var f := float(k) / tiers
		var y := 1.4 + f * (hgt - 1.6)
		var r := lerpf(1.6, 0.35, f)
		o.append(P.cyl(r, 1.1, Vector3(0, y, 0), "leaf", _t("#2e4030", 0.08), Vector3(0, _r(0, 40), 0), 0.05, 9))
	return o


static func bush() -> Array:
	var o := []
	for k in 5:
		o.append(P.ell(Vector3(_r(0.35, 0.55), _r(0.3, 0.45), _r(0.35, 0.55)), Vector3(_r(-0.4, 0.4), 0.3, _r(-0.3, 0.3)), "leaf", _t("#4a5a30", 0.12)))
	return o


static func haystack() -> Array:
	var o := []
	o.append(P.lathe([Vector2(0, 0), Vector2(1.0, 0), Vector2(1.05, 0.5), Vector2(0.8, 1.2), Vector2(0.3, 1.7), Vector2(0, 1.8)], Vector3.ZERO, "thatch", "#8a7a4a"))
	o.append(P.limb(Vector3(0, 1.5, 0), Vector3(0, 2.2, 0), 0.04, 0.03, "wood_dark", "#4a3424"))
	return o


static func bench() -> Array:
	var o := []
	o.append(P.box(Vector3(1.6, 0.07, 0.36), Vector3(0, 0.45, 0), "wood", _t("#6a4a2c"), Vector3.ZERO, 0.01))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.08, 0.42, 0.3), Vector3(sx * 0.6, 0.21, 0), "wood_dark", "#4a3424", Vector3.ZERO, 0.01))
	return o


static func signpost() -> Array:
	var o := []
	o.append(P.box(Vector3(0.12, 2.2, 0.12), Vector3(0, 1.1, 0), "wood_dark", "#4a3424", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.9, 0.2, 0.04), Vector3(0.35, 1.85, 0.07), "wood", "#7a5a3a", Vector3(0, 0, 4), 0.01))
	o.append(P.box(Vector3(0.8, 0.18, 0.04), Vector3(-0.3, 1.55, -0.07), "wood", "#6a4a2c", Vector3(0, 20, -6), 0.01))
	return o


static func trough() -> Array:
	var o := []
	o.append(P.box(Vector3(1.6, 0.45, 0.55), Vector3(0, 0.3, 0), "wood", _t("#5a4030"), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.45, 0.02, 0.42), Vector3(0, 0.46, 0), "water", "#22302e", Vector3.ZERO, 0.0))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.1, 0.12, 0.6), Vector3(sx * 0.6, 0.06, 0), "wood_dark", "#3e2e20", Vector3.ZERO, 0.01))
	return o


static func garden(params: Dictionary) -> Array:
	var o := []
	var w: float = params.get("w", 3.0)
	var d: float = params.get("d", 2.0)
	o.append(P.box(Vector3(w, 0.1, d), Vector3(0, 0.02, 0), "earth", "#4a3828", Vector3.ZERO, 0.02))
	var rows := int(d / 0.45)
	for r in rows:
		var z := -d * 0.5 + 0.25 + r * 0.45
		var x := -w * 0.5 + 0.2
		var crop: String = ["#5a6a2e", "#6a7a3a", "#4e5e2c"][r % 3]
		while x < w * 0.5 - 0.15:
			o.append(P.ell(Vector3(0.12, _r(0.1, 0.2), 0.12), Vector3(x, 0.12, z), "leaf", _t(crop, 0.12)))
			x += _r(0.25, 0.35)
	return o


static func lamp_post() -> Array:
	return Props.street_lamp()


static func woodpile() -> Array:
	return Props.firewood()


static func noticeboard() -> Array:
	var o := []
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.1, 2.0, 0.1), Vector3(sx * 0.6, 1.0, 0), "wood_dark", "#4a3424", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(1.3, 0.9, 0.05), Vector3(0, 1.35, 0), "wood", "#6a4a2c", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(1.5, 0.06, 0.3), Vector3(0, 1.88, 0.06), "shingle", "#4a3a2e", Vector3(-15, 0, 0), 0.01))
	for k in 5:
		o.append(P.box(Vector3(_r(0.18, 0.3), _r(0.2, 0.32), 0.01), Vector3(_r(-0.45, 0.45), _r(1.1, 1.6), 0.035), "paper", _t("#d8c8a0", 0.06), Vector3(0, 0, _r(-8, 8)), 0.0))
	return o


static func rack_tools() -> Array:
	var o := []
	o.append(P.box(Vector3(1.2, 0.08, 0.08), Vector3(0, 1.4, 0), "wood_dark", "#4a3424", Vector3.ZERO, 0.01))
	for k in 4:
		var x := -0.45 + k * 0.3
		o.append(P.limb(Vector3(x, 1.5, 0.05), Vector3(x + _r(-0.05, 0.05), 0.05, 0.25), 0.02, 0.02, "wood", "#7a5a3a"))
	o.append(P.box(Vector3(0.25, 0.04, 0.2), Vector3(-0.45, 0.05, 0.3), "iron", null, Vector3(0, 0, 70), 0.005))
	return o


# --- homes and tavern ---------------------------------------------------------------

static func bed(params: Dictionary) -> Array:
	var o := []
	var blanket: String = params.get("blanket", ["#5a3a32", "#3e4a4a", "#5a5038", "#4a3a4e"][Props.rng.randi() % 4])
	o.append(P.box(Vector3(1.0, 0.3, 2.0), Vector3(0, 0.25, 0), "wood", _t("#5e422a"), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.04, 0.7, 0.08), Vector3(0, 0.4, -0.98), "wood_dark", "#4a3424", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.92, 0.12, 1.9), Vector3(0, 0.45, 0.02), "cloth", "#c8b894", Vector3.ZERO, 0.04))
	o.append(P.box(Vector3(0.96, 0.08, 1.3), Vector3(0, 0.52, 0.3), "cloth", _t(blanket, 0.05), Vector3(-1, 0, 0), 0.03))
	o.append(P.ell(Vector3(0.3, 0.08, 0.18), Vector3(0, 0.55, -0.72), "cloth", "#d8ccb0"))
	return o


static func hearth() -> Array:
	var o := []
	# stone fireplace against a wall (back at -Z), cooking pot on a crane
	for i in 7:
		for j in 6:
			var x := -0.75 + i * 0.25
			var y := 0.12 + j * 0.24
			if absf(x) < 0.4 and y < 0.9:
				continue
			o.append(P.box(Vector3(0.24, 0.23, 0.5), Vector3(x, y, 0), "stone", _t("#6e665c", 0.14), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.9, 0.14, 0.62), Vector3(0, 1.5, 0.04), "wood_dark", "#3e2c20", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.8, 0.9, 0.4), Vector3(0, 0.45, -0.08), "stone", "#1e1a18", Vector3.ZERO, 0.0))
	for k in 7:
		o.append(P.ell(Vector3(0.08, 0.05, 0.07), Vector3(_r(-0.25, 0.25), 0.06, _r(-0.1, 0.12)), "glow", "#ff7a28"))
	for k in 3:
		o.append(P.limb(Vector3(-0.25 + k * 0.2, 0.08, -0.1), Vector3(-0.1 + k * 0.15, 0.12, 0.15), 0.05, 0.05, "bark", "#2a2018"))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.14, 0.02), Vector2(0.17, 0.14), Vector2(0.14, 0.24), Vector2(0, 0.24)], Vector3(0.0, 0.42, 0.02), "iron", "#2e2e30"))
	o.append(P.limb(Vector3(0, 0.66, 0.02), Vector3(0, 0.88, -0.1), 0.008, 0.008, "iron"))
	# mantel clutter
	o.append_array(Props.candle(Vector3(-0.7, 1.57, 0.1)))
	o.append_array(Props.mug(Vector3(0.6, 1.57, 0.12)))
	return o


static func dining_table() -> Array:
	var o := []
	Props._table(o, 1.6, 0.85, 0.76, "wood")
	for sx in [-1.0, 1.0]:
		o.append_array(P.moved(Props.stool(), Vector3(sx * 0.5, 0, 0.7), _r(-20, 20)))
		o.append_array(P.moved(Props.stool(), Vector3(sx * 0.5, 0, -0.7), _r(-20, 20)))
	o.append_array(Props.mug(Vector3(0.3, 0.78, 0.1)))
	o.append_array(Props.mug(Vector3(-0.4, 0.78, -0.15)))
	o.append_array(Props.candle(Vector3(0.0, 0.78, 0.0)))
	o.append(P.ell(Vector3(0.14, 0.03, 0.1), Vector3(-0.1, 0.8, 0.2), "wood_pale", "#a88a5e"))
	return o


static func bar() -> Array:
	var o := []
	o.append(P.box(Vector3(3.2, 1.0, 0.6), Vector3(0, 0.5, 0), "wood", _t("#5a3e28"), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(3.3, 0.07, 0.72), Vector3(0, 1.03, 0.04), "wood_dark", "#4a3020", Vector3.ZERO, 0.01))
	for k in 3:
		o.append_array(P.moved(Props.barrel({"seed": 20 + k}), Vector3(-1.0 + k * 1.0, 0, -0.9), 90.0, 0.75))
	for k in 4:
		o.append_array(Props.mug(Vector3(-1.2 + k * 0.7, 1.07, 0.1)))
	return o


static func chest() -> Array:
	var o := []
	o.append(P.box(Vector3(0.9, 0.48, 0.5), Vector3(0, 0.24, 0), "wood", _t("#5e422a"), Vector3.ZERO, 0.02))
	o.append(P.cyl(0.25, 0.9, Vector3(-0.45, 0.48, 0), "wood", "#5a3e28", Vector3(0, 0, -90), -1.0, 14))
	for sx in [-0.3, 0.3]:
		o.append(P.box(Vector3(0.06, 0.75, 0.56), Vector3(sx, 0.4, 0), "iron", null, Vector3.ZERO, 0.004))
	return o


## An upright stand presenting one item (Equipment item frame: grip at the
## origin, +Y along the weapon). params: item.
static func relic_stand(params: Dictionary) -> Array:
	var o := []
	o.append(P.box(Vector3(0.55, 0.14, 0.55), Vector3(0, 0.07, 0), "stone", "#4e4842", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.36, 0.7, 0.36), Vector3(0, 0.49, 0), "wood_dark", "#3a2a1e", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.46, 0.06, 0.46), Vector3(0, 0.87, 0), "wood", "#5a3e28", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.4, 0.02, 0.4), Vector3(0, 0.91, 0), "cloth", "#4a1e1c", Vector3.ZERO, 0.0))
	var id: String = params.get("item", "")
	if id != "":
		o.append_array(P.moved(Equipment.item_parts(id), Vector3(0, 1.08, 0)))
		o.append(P.limb(Vector3(-0.08, 0.92, 0), Vector3(-0.05, 1.3, -0.04), 0.012, 0.012, "iron"))
		o.append(P.limb(Vector3(0.08, 0.92, 0), Vector3(0.05, 1.3, -0.04), 0.012, 0.012, "iron"))
	return o
