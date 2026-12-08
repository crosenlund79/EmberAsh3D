class_name UnderforgeProps
extends RefCounted
## Operation 003 recipes for the Underforge: an ancient occult sanctuary that
## a necromancer has turned into his workshop. Old dressed stone, soot,
## candle wax, bone kept with a craftsman's order; light is scarce and the
## only strong colour is the restrained purple of the furnace and the seals.
## Deliberately no skull-piles, spikes or glowing green slime: it should feel
## inhabited and purposeful, not like a villain's lair.
## Unknown types fall back to Furnishings.

const PURPLE := "#9a5ce0"
const PURPLE_DK := "#5a2e8a"
const STONE := "#57524c"
const STONE_OLD := "#4a4642"
const BONE := "#cbbf9f"

const VOX := {
	"passage": 1.0 / 12.0, "stair_old": 1.0 / 20.0, "room_walls": 1.0 / 12.0, "flue": 1.0 / 20.0,
	"furnace": 1.0 / 28.0, "ritual_ring": 1.0 / 28.0, "pillar": 1.0 / 24.0, "relief": 1.0 / 28.0,
	"niche": 1.0 / 24.0, "rubble": 1.0 / 20.0, "props_timber": 1.0 / 24.0, "cell": 1.0 / 32.0,
}


static func vox_size(type: String) -> float:
	return VOX.get(type, Furnishings.vox_size(type))


static func build(type: String, params: Dictionary = {}) -> Array:
	var seed: int = params.get("seed", 1)
	Props.rng.seed = hash(type) ^ (seed * 7919)
	P._seed = absi(hash(type) % 10000) * 100 + seed * 1000
	match type:
		"furnace": return furnace()
		"flue": return flue()
		"bellows_old": return Props.bellows()
		"anvil_dark": return anvil_dark()
		"rack_bones": return rack_bones()
		"ritual_ring": return ritual_ring()
		"pillar": return pillar()
		"altar_old": return altar_old()
		"relief": return relief()
		"necro_bench": return necro_bench()
		"sarcophagus": return sarcophagus()
		"candles_cluster": return candles_cluster()
		"jar_shelf": return jar_shelf()
		"cell": return cell(params)
		"brazier": return brazier()
		"chains_wall": return chains_wall()
		"niche": return niche()
		"props_timber": return props_timber()
		"rubble": return rubble()
		"pick_cart": return pick_cart()
		"stair_old": return stair_old()
		"sealed_seal": return sealed_seal()
		"passage": return passage()
		"room_walls": return room_walls(params)
	return Furnishings.build(type, params)


static func _r(a: float, b: float) -> float:
	return Props._r(a, b)


static func _t(hex, amt := 0.08) -> Color:
	if hex is Color:
		return Props._tone((hex as Color).to_html(false), amt)
	return Props._tone(hex, amt)


## The enclosed furnace: a squat dressed-stone kiln with an iron door, its
## seams and grate glowing purple. Its flue rises straight up to the forge.
static func furnace() -> Array:
	var o := []
	o.append(P.box(Vector3(2.6, 0.3, 2.2), Vector3(0, 0.15, 0), "stone", _t(STONE_OLD), Vector3.ZERO, 0.04))
	var y := 0.3
	for row in 6:
		var ch := 0.32
		var r := 1.05 - row * 0.06
		var n := 12
		for k in n:
			var a := TAU * (k + (0.5 if row % 2 == 1 else 0.0)) / n
			if row < 3 and absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.5:
				continue   # the door opening (+z)
			o.append(P.box(Vector3(r * TAU / n - 0.03, ch - 0.03, 0.34), Vector3(cos(a) * r, y + ch * 0.5, sin(a) * r), "stone", _t(STONE if row % 2 == 0 else STONE_OLD, 0.08), Vector3(0, -rad_to_deg(a) + 90.0, 0), 0.03))
		y += ch
	o.append(P.cyl(0.85, 0.3, Vector3(0, y + 0.15, 0), "stone", _t(STONE_OLD), Vector3.ZERO, 0.5, 16))
	# the glow inside and through the seams
	o.append(P.cyl(0.78, 1.5, Vector3(0, 1.1, 0), "glow", PURPLE_DK, Vector3.ZERO, -1.0, 14))
	o.append(P.ell(Vector3(0.55, 0.3, 0.55), Vector3(0, 0.55, 0), "glow", PURPLE))
	# iron door ajar, banded, with a grille
	o.append(P.box(Vector3(0.9, 0.95, 0.08), Vector3(0.55, 0.85, 1.25), "iron", "#2a2628", Vector3(0, -38, 0), 0.01))
	for yy in [0.5, 1.15]:
		o.append(P.box(Vector3(0.92, 0.07, 0.1), Vector3(0.55, yy, 1.25), "iron", "#3a3436", Vector3(0, -38, 0), 0.004))
	for sx in [-0.3, 0.0, 0.3]:
		o.append(P.box(Vector3(0.04, 0.8, 0.05), Vector3(sx, 0.8, 1.06), "iron", "#2a2628", Vector3.ZERO, 0.0))
	o.append(P.box(Vector3(0.8, 0.12, 0.4), Vector3(0, 0.36, 1.1), "iron", "#2a2628", Vector3.ZERO, 0.01))
	# chains and a crucible hook from the hood
	o.append(P.limb(Vector3(1.3, 2.3, 0), Vector3(1.3, 1.2, 0.4), 0.02, 0.02, "iron", "#2e2a2a"))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.14, 0.0), Vector2(0.17, 0.22), Vector2(0, 0.22)], Vector3(1.3, 0.95, 0.4), "stone", "#3a3434", Vector3.ZERO, 10))
	# old runes cut in the stone, faintly lit
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.5:
			continue
		o.append(P.box(Vector3(0.12, 0.2, 0.02), Vector3(cos(a) * 1.13, 1.55, sin(a) * 1.13), "rune", PURPLE_DK, Vector3(0, -rad_to_deg(a) + 90.0, 0), 0.0))
	return o


## The flue: from the furnace hood up through the rock to the forge above.
static func flue() -> Array:
	var o := []
	var top := -UnderforgeData.CUT - 0.1
	var y := 0.0
	while y < top:
		o.append(P.box(Vector3(0.9, 0.3, 0.9), Vector3(0, y + 0.15, 0), "stone", _t(STONE_OLD, 0.1), Vector3(0, _r(-4, 4), 0), 0.03))
		y += 0.32
	o.append(P.box(Vector3(1.2, 0.18, 1.2), Vector3(0, top, 0), "stone", "#6a645c", Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(0.5, 0.06, 0.5), Vector3(0, top + 0.1, 0), "glow", PURPLE_DK, Vector3.ZERO, 0.0))
	return o


static func anvil_dark() -> Array:
	var o := Props.anvil()
	return o


static func rack_bones() -> Array:
	var o := []
	o.append(P.box(Vector3(1.8, 1.8, 0.4), Vector3(0, 0.9, -0.05), "wood_dark", "#2a201a", Vector3.ZERO, 0.01))
	for s in 3:
		var y := 0.35 + s * 0.55
		o.append(P.box(Vector3(1.7, 0.04, 0.38), Vector3(0, y, 0), "wood", "#3e3028", Vector3.ZERO, 0.004))
		for k in 5:
			var x := -0.7 + k * 0.34
			match (s + k) % 3:
				0: o.append(P.limb(Vector3(x - 0.12, y + 0.04, 0), Vector3(x + 0.12, y + 0.04, 0.02), 0.02, 0.018, "paper", BONE))
				1: o.append(P.ell(Vector3(0.07, 0.08, 0.08), Vector3(x, y + 0.1, 0), "paper", BONE))
				2: o.append(P.box(Vector3(0.18, 0.12, 0.14), Vector3(x, y + 0.08, 0), "wood", "#4a3a2a", Vector3.ZERO, 0.01))
		o.append(P.box(Vector3(0.12, 0.04, 0.005), Vector3(-0.75, y + 0.02, 0.19), "paper", "#d8ccb0", Vector3.ZERO, 0.0))
	return o


## Inlaid in the floor: concentric rings of dark stone with a faint purple
## line and old sigils. It is older than its current owner.
static func ritual_ring() -> Array:
	var o := []
	o.append(P.cyl(2.3, 0.04, Vector3(0, 0.02, 0), "stone", "#3a3634", Vector3.ZERO, -1.0, 32))
	o.append(P.torus(2.05, 0.035, Vector3(0, 0.045, 0), "rune", PURPLE_DK, Vector3.ZERO))
	o.append(P.torus(1.35, 0.025, Vector3(0, 0.045, 0), "stone", "#6a645c", Vector3.ZERO))
	for k in 7:
		var a := TAU * k / 7.0
		o.append(P.box(Vector3(0.22, 0.02, 0.3), Vector3(cos(a) * 1.7, 0.05, sin(a) * 1.7), "stone", "#7a7268", Vector3(0, -rad_to_deg(a), 0), 0.0))
		o.append(P.box(Vector3(0.06, 0.02, 0.18), Vector3(cos(a) * 1.7, 0.062, sin(a) * 1.7), "rune", PURPLE_DK, Vector3(0, -rad_to_deg(a) + 30.0, 0), 0.0))
		o.append(P.limb(Vector3(cos(a) * 1.35, 0.05, sin(a) * 1.35), Vector3(cos(a + TAU * 3.0 / 7.0) * 1.35, 0.05, sin(a + TAU * 3.0 / 7.0) * 1.35), 0.012, 0.012, "stone", "#6a645c"))
	# five candle stubs, cold
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		o.append(P.cyl(0.04, _r(0.06, 0.14), Vector3(cos(a) * 2.3, 0.08, sin(a) * 2.3), "paper", "#d8ccb0", Vector3.ZERO, -1.0, 8))
	return o


static func pillar() -> Array:
	var o := []
	o.append(P.box(Vector3(0.9, 0.3, 0.9), Vector3(0, 0.15, 0), "stone", _t(STONE), Vector3.ZERO, 0.03))
	var y := 0.3
	while y < 3.1:
		o.append(P.cyl(0.32, 0.36, Vector3(0, y + 0.18, 0), "stone", _t(STONE, 0.1), Vector3(0, _r(0, 40), 0), 0.31, 10))
		y += 0.38
	o.append(P.box(Vector3(0.8, 0.3, 0.8), Vector3(0, 3.35, 0), "stone", _t(STONE), Vector3.ZERO, 0.03))
	# a carved band, worn
	o.append(P.torus(0.33, 0.03, Vector3(0, 1.6, 0), "stone", "#6a645c"))
	return o


static func altar_old() -> Array:
	var o := []
	o.append(P.box(Vector3(2.2, 0.2, 1.2), Vector3(0, 0.1, 0), "stone", _t(STONE_OLD), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.8, 0.85, 0.9), Vector3(0, 0.62, 0), "stone", _t(STONE), Vector3.ZERO, 0.04))
	o.append(P.box(Vector3(2.0, 0.14, 1.05), Vector3(0, 1.1, 0), "stone", _t("#625c54"), Vector3.ZERO, 0.03))
	# now: a cloth, a ledger, a lamp, tools laid out
	o.append(P.box(Vector3(1.4, 0.01, 0.6), Vector3(0, 1.175, 0), "cloth", "#2a2230", Vector3.ZERO, 0.0))
	o.append_array(Props.book(Vector3(-0.4, 1.19, 0.05), Vector3(0.42, 0.06, 0.3), "#3a2a2a", Vector3(0, 12, 0)))
	o.append(P.box(Vector3(0.26, 0.03, 0.04), Vector3(0.2, 1.19, 0.1), "steel", "#8a9094", Vector3(0, 30, 0), 0.0))
	o.append(P.box(Vector3(0.3, 0.03, 0.03), Vector3(0.35, 1.19, -0.08), "steel", "#8a9094", Vector3(0, -10, 0), 0.0))
	o.append_array(Props.candle(Vector3(0.7, 1.18, -0.2), 0.12))
	# carved front panel
	for k in 3:
		o.append(P.box(Vector3(0.36, 0.5, 0.03), Vector3(-0.55 + k * 0.55, 0.62, 0.46), "stone", "#6a645c", Vector3.ZERO, 0.01))
		o.append(P.torus(0.1, 0.012, Vector3(-0.55 + k * 0.55, 0.65, 0.48), "stone", "#4a4440", Vector3(90, 0, 0)))
	return o


## A carved relief on a wall slab: figures around a central eye, worn soft.
static func relief() -> Array:
	var o := []
	o.append(P.box(Vector3(2.8, 2.4, 0.2), Vector3(0, 1.6, 0), "stone", "#5e5852", Vector3.ZERO, 0.03))
	o.append(P.ell(Vector3(0.36, 0.2, 0.05), Vector3(0, 1.8, 0.11), "stone", "#6e6860"))
	o.append(P.sph(0.1, Vector3(0, 1.8, 0.14), "rune", PURPLE_DK))
	for sx in [-1.0, 1.0]:
		for k in 3:
			var x: float = sx * (0.65 + k * 0.32)
			o.append(P.ell(Vector3(0.08, 0.08, 0.04), Vector3(x, 2.15 - k * 0.05, 0.12), "stone", "#6e6860"))
			o.append(P.box(Vector3(0.14, 0.5, 0.05), Vector3(x, 1.78 - k * 0.05, 0.12), "stone", "#6a645c", Vector3(0, 0, sx * -12.0), 0.01))
	o.append(P.box(Vector3(2.4, 0.08, 0.06), Vector3(0, 0.9, 0.11), "stone", "#6a645c", Vector3.ZERO, 0.0))
	o.append(P.box(Vector3(2.4, 0.08, 0.06), Vector3(0, 2.6, 0.11), "stone", "#6a645c", Vector3.ZERO, 0.0))
	return o


## The necromancer's workbench: tools laid out in order, jars, a ledger, an
## articulated hand on a stand, chalk diagrams pinned above.
static func necro_bench() -> Array:
	var o := []
	Props._table(o, 2.2, 0.8, 0.92, "wood_dark")
	o.append(P.box(Vector3(2.0, 0.04, 0.62), Vector3(0, 0.24, 0), "wood_dark", "#2a201a", Vector3.ZERO, 0.004))
	for k in 5:
		o.append(P.box(Vector3(0.03, 0.02, _r(0.14, 0.24)), Vector3(-0.8 + k * 0.08, 0.94, 0.15), "steel", "#8a9094", Vector3(0, _r(-5, 5), 0), 0.0))
	for k in 4:
		var x := 0.3 + k * 0.2
		o.append(P.cyl(0.06, _r(0.16, 0.26), Vector3(x, 1.05, -0.2), "glass", ["#4a3a5a", "#5a5a3a", "#3a4a4a", "#6a4a5a"][k], Vector3.ZERO, -1.0, 10))
	o.append(P.cyl(0.05, 0.04, Vector3(0.6, 0.94, 0.12), "glow", PURPLE_DK, Vector3.ZERO, -1.0, 8))
	o.append_array(Props.book(Vector3(-0.3, 0.95, -0.1), Vector3(0.4, 0.05, 0.3), "#2a2028", Vector3(0, -8, 0)))
	# a hand of bone wired on a stand
	o.append(P.cyl(0.08, 0.03, Vector3(-0.75, 0.94, -0.18), "wood", "#3e3028", Vector3.ZERO, -1.0, 10))
	o.append(P.limb(Vector3(-0.75, 0.95, -0.18), Vector3(-0.75, 1.15, -0.18), 0.01, 0.01, "iron", "#2a2626"))
	for f in 4:
		o.append(P.limb(Vector3(-0.78 + f * 0.02, 1.15, -0.18), Vector3(-0.8 + f * 0.03, 1.28, -0.16), 0.007, 0.006, "paper", BONE))
	# pinned diagrams
	for k in 3:
		o.append(P.box(Vector3(0.4, 0.5, 0.01), Vector3(-0.6 + k * 0.55, 1.7, -0.42), "paper", "#d8c8a4", Vector3(0, 0, _r(-4, 4)), 0.0))
		o.append(P.torus(0.12, 0.006, Vector3(-0.6 + k * 0.55, 1.72, -0.41), "paint", "#3a2a2a", Vector3(90, 0, 0)))
	o.append(P.box(Vector3(2.2, 1.2, 0.04), Vector3(0, 1.6, -0.45), "wood_dark", "#2a201a", Vector3.ZERO, 0.006))
	o.append_array(Props.candle(Vector3(0.95, 0.94, 0.2), 0.1))
	return o


static func sarcophagus() -> Array:
	var o := []
	o.append(P.box(Vector3(1.0, 0.75, 2.3), Vector3(0, 0.375, 0), "stone", _t(STONE), Vector3.ZERO, 0.04))
	o.append(P.box(Vector3(1.08, 0.18, 2.4), Vector3(0.12, 0.85, 0.15), "stone", _t("#625c54"), Vector3(0, 6, 0), 0.04))
	o.append(P.ell(Vector3(0.3, 0.08, 0.9), Vector3(0.12, 0.98, 0.15), "stone", "#6e6860"))
	o.append(P.ell(Vector3(0.14, 0.08, 0.14), Vector3(0.12, 0.99, -0.8), "stone", "#6e6860"))
	return o


static func candles_cluster() -> Array:
	var o := []
	for k in 7:
		var a := _r(0, TAU)
		var r := _r(0.0, 0.25)
		var h := _r(0.08, 0.34)
		o.append_array(Props.candle(Vector3(cos(a) * r, 0, sin(a) * r), h))
	o.append(P.ell(Vector3(0.32, 0.04, 0.3), Vector3(0, 0.02, 0), "paper", "#d8ccb0"))
	return o


static func jar_shelf() -> Array:
	var o := Furnishings.shelf_goods({"w": 1.4, "goods": "jars"})
	o.append(P.cyl(0.09, 0.22, Vector3(0.3, 1.38, 0.02), "glass", "#4a3a6a", Vector3.ZERO, -1.0, 10))
	o.append(P.sph(0.05, Vector3(0.3, 1.36, 0.02), "rune", PURPLE_DK))
	return o


## A holding cell, w x d, bars and door along its front (+z), straw, a bucket,
## a ring in the floor and the binding: a faint purple circle and shackles.
static func cell(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 3.8)
	var d: float = p.get("d", 3.6)
	var fz := d * 0.5
	# bars and the cell door
	var x := -w * 0.5 + 0.1
	while x < w * 0.5:
		if absf(x - 0.9) > 0.55:
			o.append(P.cyl(0.025, 2.6, Vector3(x, 1.3, fz), "iron", "#2a2626", Vector3.ZERO, -1.0, 6))
		x += 0.16
	for y in [0.15, 2.55]:
		o.append(P.box(Vector3(w, 0.08, 0.08), Vector3(0, y, fz), "iron", "#2e2a2a", Vector3.ZERO, 0.004))
	# the door: closed, barred, locked
	for k in 6:
		o.append(P.cyl(0.025, 2.2, Vector3(0.45 + k * 0.18, 1.2, fz + 0.06), "iron", "#2a2626", Vector3.ZERO, -1.0, 6))
	for y in [0.4, 1.2, 2.0]:
		o.append(P.box(Vector3(1.0, 0.06, 0.05), Vector3(0.9, y, fz + 0.06), "iron", "#3a3434", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(0.14, 0.18, 0.08), Vector3(1.38, 1.15, fz + 0.12), "iron", "#3a3030", Vector3.ZERO, 0.01))
	o.append(P.sph(0.03, Vector3(1.38, 1.15, fz + 0.17), "rune", "#7a4ab0"))
	# inside
	o.append(P.box(Vector3(1.4, 0.06, 1.0), Vector3(-w * 0.5 + 0.9, 0.03, -d * 0.5 + 0.7), "thatch", "#7a6a42", Vector3(0, _r(-10, 10), 0), 0.01))
	o.append_array(P.moved(Props.bucket(), Vector3(w * 0.5 - 0.4, 0, -d * 0.5 + 0.4)))
	o.append(P.torus(0.08, 0.02, Vector3(0, 0.03, -0.2), "iron", "#2a2626"))
	o.append(P.torus(0.9, 0.02, Vector3(0, 0.015, -0.2), "rune", "#5a2e8a"))
	for k in 5:
		var a := TAU * k / 5.0
		o.append(P.box(Vector3(0.1, 0.01, 0.1), Vector3(cos(a) * 0.9, 0.02, -0.2 + sin(a) * 0.9), "rune", "#7a4ab0", Vector3(0, rad_to_deg(a) + 45.0, 0), 0.0))
	o.append(P.limb(Vector3(0, 0.05, -0.2), Vector3(-0.15, 0.25, -0.1), 0.012, 0.012, "iron", "#2e2a2a"))
	return o


static func brazier() -> Array:
	var o := []
	for k in 3:
		var a := TAU * k / 3.0
		o.append(P.limb(Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), Vector3(cos(a) * 0.12, 0.75, sin(a) * 0.12), 0.02, 0.02, "iron", "#2a2626"))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.28, 0.0), Vector2(0.32, 0.18), Vector2(0.28, 0.2), Vector2(0, 0.06)], Vector3(0, 0.75, 0), "iron", "#2a2626", Vector3.ZERO, 12))
	o.append(P.ell(Vector3(0.22, 0.08, 0.22), Vector3(0, 0.88, 0), "glow", "#5a2e8a"))
	return o


static func chains_wall() -> Array:
	var o := []
	for k in 3:
		var x := -0.6 + k * 0.6
		o.append(P.box(Vector3(0.12, 0.12, 0.06), Vector3(x, 2.0, 0), "iron", "#2a2626", Vector3.ZERO, 0.01))
		for j in 8:
			o.append(P.torus(0.03, 0.009, Vector3(x, 1.95 - j * 0.07, 0.04 + j * 0.006), "iron", "#34302e", Vector3(0, 90.0 * float(j % 2), 0)))
	return o


## A niche cut in the rock where a servant stands when idle.
static func niche() -> Array:
	var o := []
	o.append(P.box(Vector3(1.6, 0.2, 0.5), Vector3(0, 0.1, -0.1), "stone", _t(STONE_OLD), Vector3.ZERO, 0.03))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.3, 2.6, 0.5), Vector3(sx * 0.65, 1.3, -0.1), "stone", _t(STONE), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.6, 0.4, 0.5), Vector3(0, 2.8, -0.1), "stone", _t(STONE), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.0, 2.4, 0.05), Vector3(0, 1.4, -0.33), "coal", "#14110f", Vector3.ZERO, 0.0))
	return o


static func props_timber() -> Array:
	var o := []
	for k in 3:
		var z := -1.5 + k * 1.5
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.18, 3.2, 0.18), Vector3(sx * 1.6, 1.6, z), "wood_dark", _t("#4a3a2a"), Vector3(0, 0, sx * -3.0), 0.01))
		o.append(P.box(Vector3(3.6, 0.22, 0.22), Vector3(0, 3.25, z), "wood_dark", _t("#4a3a2a"), Vector3.ZERO, 0.01))
	return o


static func rubble() -> Array:
	var o := []
	for k in 16:
		var a := _r(0, TAU)
		var r := _r(0, 1.2)
		var s := _r(0.12, 0.35)
		o.append(P.ell(Vector3(s, s * 0.7, s), Vector3(cos(a) * r, s * 0.5 + (1.2 - r) * 0.3, sin(a) * r), "stone", _t("#5a5650", 0.1), Vector3(0, _r(0, 180), 0)))
	return o


static func pick_cart() -> Array:
	var o := []
	o.append(P.box(Vector3(0.9, 0.5, 1.4), Vector3(0, 0.55, 0), "wood", "#4a3a2a", Vector3.ZERO, 0.02))
	for sx in [-1.0, 1.0]:
		o.append(P.torus(0.22, 0.05, Vector3(sx * 0.5, 0.25, 0.3), "wood_dark", "#2e241e", Vector3(0, 0, 90)))
	o.append(P.ell(Vector3(0.4, 0.2, 0.6), Vector3(0, 0.85, 0), "stone", "#5a5650"))
	o.append_array(P.moved(Equipment.item_parts("pick_miner"), Vector3(0.6, 0.9, -0.3), 40.0))
	return o


## The old stair: from the sanctuary floor, rising east along STAIR_Z to the
## sealed door. Local frame: origin at the foot, x towards the door, y up.
static func stair_old() -> Array:
	var o := []
	var x0 := UnderforgeData.STAIR_X0
	var x1 := UnderforgeData.stair_x1()
	var run := x1 - x0
	var rise := -0.25 - UnderforgeData.UY
	var n := int(rise / 0.22)
	var go := run / n
	var w := UnderforgeData.STAIR_W
	for i in n:
		var x := (i + 0.5) * go
		var y := (i + 1) * rise / n
		o.append(P.box(Vector3(go + 0.04, y, w), Vector3(x, y * 0.5, 0), "stone", _t(STONE if i % 2 == 0 else STONE_OLD, 0.08), Vector3(0, _r(-1, 1), 0), 0.03))
	# side walls where the stair climbs above the section plane
	var cut_h := UnderforgeData.CUT - UnderforgeData.UY
	for sz in [-1.0, 1.0]:
		var x := 0.0
		while x < run + 0.6:
			var top := maxf(cut_h, (x / run) * rise + 1.4)
			var hh := top
			o.append(P.box(Vector3(0.6, hh, 0.35), Vector3(x + 0.3, hh * 0.5, sz * (w * 0.5 + 0.18)), "stone", _t(STONE_OLD, 0.08), Vector3.ZERO, 0.03))
			x += 0.6
	# the landing under the door
	o.append(P.box(Vector3(1.2, rise, w + 0.7), Vector3(run + 0.6, rise * 0.5, 0), "stone", _t(STONE), Vector3.ZERO, 0.03))
	return o


## The sealed door, seen from below: an iron-bound slab in an old arch,
## closed by a seal of purple light cut into its face. Local +z faces down
## the stair (west).
static func sealed_seal() -> Array:
	var o := []
	o.append(P.box(Vector3(1.4, 2.4, 0.3), Vector3(0, 1.2, -0.15), "stone", _t(STONE), Vector3.ZERO, 0.03))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.3, 2.5, 0.5), Vector3(sx * 0.8, 1.25, 0), "stone", _t(STONE_OLD), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.9, 0.35, 0.5), Vector3(0, 2.6, 0), "stone", _t(STONE_OLD), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.0, 2.0, 0.1), Vector3(0, 1.0, 0.05), "wood_dark", "#2a1e18", Vector3.ZERO, 0.01))
	for y in [0.4, 1.6]:
		o.append(P.box(Vector3(1.02, 0.08, 0.04), Vector3(0, y, 0.12), "iron", "#2a2626", Vector3.ZERO, 0.004))
	# the seal: a ring, an inner ring and seven strokes, in restrained purple
	o.append(P.torus(0.42, 0.025, Vector3(0, 1.05, 0.15), "rune", UnderforgeProps.PURPLE, Vector3(90, 0, 0)))
	o.append(P.torus(0.24, 0.018, Vector3(0, 1.05, 0.15), "rune", UnderforgeProps.PURPLE_DK, Vector3(90, 0, 0)))
	for k in 7:
		var a := TAU * k / 7.0
		o.append(P.box(Vector3(0.03, 0.16, 0.02), Vector3(cos(a) * 0.33, 1.05 + sin(a) * 0.33, 0.16), "rune", UnderforgeProps.PURPLE, Vector3(0, 0, rad_to_deg(a)), 0.0))
	o.append(P.sph(0.05, Vector3(0, 1.05, 0.16), "rune", "#c8a0ff"))
	# marks of the old lock, scraped and filled
	o.append(P.box(Vector3(0.14, 0.2, 0.04), Vector3(0.38, 1.0, 0.12), "iron", "#3a3030", Vector3.ZERO, 0.004))
	return o


## The passage from the pond: rough earth with roots near the top, steps of
## ancient dressed stone lower down. World coordinates (pos = origin).
static func passage() -> Array:
	var o := []
	var pts: Array = UnderforgeData.PASSAGE
	var R := UnderforgeData.PASSAGE_R
	var cut := UnderforgeData.CUT
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var L := Vector2(b.x - a.x, b.z - a.z).length()
		var n := maxi(2, int(L / 0.45))
		for k in n:
			var t := (k + 0.5) / n
			var p := a.lerp(b, t)
			var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			var stone := p.y < -3.0
			# the tread
			o.append(P.box(Vector3(R * 2.0, 0.3, L / n + 0.05), Vector3(p.x, p.y - 0.15, p.z), "stone" if stone else "earth", _t(STONE if stone else "#3e3024", 0.1), Vector3(0, yaw, 0), 0.03))
			# walls where the passage runs above the section plane
			if p.y + 2.2 > cut:
				var side := Vector3(dir.y, 0, -dir.x)
				for sgn in [-1.0, 1.0]:
					var top := p.y + 2.2
					var base := minf(p.y - 0.3, cut)
					var wp: Vector3 = p + side * sgn * (R + 0.25)
					o.append(P.box(Vector3(0.5, top - base, L / n + 0.06), Vector3(wp.x, (top + base) * 0.5, wp.z), "stone" if stone else "earth", _t(STONE_OLD if stone else "#3a2c20", 0.1), Vector3(0, yaw, 0), 0.04))
					if not stone and Props.rng.randf() < 0.6:
						o.append(P.limb(wp + Vector3(0, top - p.y - 0.2, 0) - side * sgn * 0.2, wp + Vector3(_r(-0.2, 0.2), top - p.y - _r(0.6, 1.2), 0) - side * sgn * 0.35, 0.02, 0.008, "bark", "#3a2a1e"))
	# the mouth under the thicket: a curtain of roots and a ring of earth
	var m: Vector3 = pts[0]
	o.append(P.ell(Vector3(1.2, 0.5, 1.0), m + Vector3(0, 0.45, -0.6), "earth", "#3a2c20"))
	for k in 9:
		o.append(P.limb(m + Vector3(-0.7 + k * 0.17, 0.9, -0.2), m + Vector3(-0.7 + k * 0.17 + _r(-0.1, 0.1), _r(0.0, 0.4), 0.0), 0.012, 0.005, "bark", "#2e2018"))
	o.append(P.ell(Vector3(0.9, 0.35, 0.7), m + Vector3(0.0, 1.05, -0.4), "leaf", "#5a5a2e"))
	return o


## Dressed-stone facing on the inside of every room wall, UY .. CUT, with the
## openings of DOORS left out. World coordinates.
static func room_walls(p: Dictionary) -> Array:
	var o := []
	var H := UnderforgeData.CUT - UnderforgeData.UY
	var th := 0.35
	for room in UnderforgeData.ROOMS:
		var r: Rect2 = room["rect"]
		var rough: bool = room["id"] == "dig"
		var col: String = STONE if room["id"] != "cells" else "#4e4a46"
		# four walls: [start, end] along an edge, as world lines
		var edges := [
			[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(0, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(0, -1)],
			[Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(1, 0)],
			[Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(-1, 0)],
		]
		for e in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var inward: Vector2 = e[2]
			var L := a.distance_to(b)
			var along := (b - a) / L
			var x := 0.0
			var row := 0
			var y := 0.0
			while y < H - 0.01:
				var ch := _r(0.32, 0.46) if not rough else _r(0.5, 0.8)
				var y2 := minf(y + ch, H)
				x = -0.3 if row % 2 == 1 else 0.0
				while x < L:
					var cw := _r(0.5, 0.9)
					var x0 := maxf(x, 0.0)
					var x1 := minf(x + cw, L)
					if x1 - x0 > 0.08:
						var c := a + along * (x0 + x1) * 0.5 + inward * th * 0.5
						var hole := false
						for dr in UnderforgeData.DOORS:
							if (dr as Rect2).grow(0.05).has_point(c) and y < 2.4:
								hole = true
						if room["id"] == "sanctuary" and inward == Vector2(0, 1) and c.x < UnderforgeData.stair_x1() + 0.6:
							hole = true   # the stair runs along this wall
						if not hole:
							var size := Vector3(x1 - x0 - 0.03, y2 - y - 0.03, th) if absf(along.x) > 0.5 else Vector3(th, y2 - y - 0.03, x1 - x0 - 0.03)
							o.append(P.box(size, Vector3(c.x, UnderforgeData.UY + (y + y2) * 0.5, c.y), "stone", _t(col if not rough else "#4a443c", 0.1), Vector3.ZERO, 0.03))
					x += cw
				y = y2
				row += 1
	return o
