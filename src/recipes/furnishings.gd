class_name Furnishings
extends RefCounted
## Operation 003 recipes: the furniture of the town's establishments, the
## harbour, the animals and the outdoor pieces of the districts. Presentation
## only: nothing here has a gameplay function. Same part vocabulary and seeded
## variation as Props / VillageProps; unknown types fall back to VillageProps
## (which falls back to Props), so every earlier recipe is usable here.
##
## The Underforge's pieces live in UnderforgeProps.

const VOX := {
	"ship": 1.0 / 16.0, "pier": 1.0 / 16.0, "crane": 1.0 / 20.0, "rowboat": 1.0 / 24.0,
	"pen": 1.0 / 24.0, "wagon": 1.0 / 24.0, "pond": 1.0 / 16.0, "thicket": 1.0 / 20.0,
	"garden_wall": 1.0 / 20.0, "quay_wall": 1.0 / 12.0, "tree_autumn": 1.0 / 14.0,
	"leaf_litter": 1.0 / 24.0, "field": 1.0 / 12.0, "fountain": 1.0 / 24.0, "stair": 1.0 / 24.0,
	"pew": 1.0 / 32.0, "nets": 1.0 / 32.0, "horse": 1.0 / 32.0, "cow": 1.0 / 32.0,
	"bear": 1.0 / 32.0, "drake": 1.0 / 40.0,
}


static func vox_size(type: String) -> float:
	return VOX.get(type, VillageProps.vox_size(type))


static func build(type: String, params: Dictionary = {}) -> Array:
	var seed: int = params.get("seed", 1)
	Props.rng.seed = hash(type) ^ (seed * 7919)
	P._seed = absi(hash(type) % 10000) * 100 + seed * 1000
	match type:
		"stair": return stair(params)
		"bed_plain": return bed_plain(params)
		"bed_fine": return bed_fine(params)
		"wardrobe": return wardrobe(params)
		"washstand": return washstand()
		"screen": return screen(params)
		"settee": return settee(params)
		"bathtub": return bathtub()
		"drape": return drape(params)
		"side_table": return side_table(params)
		"fireplace": return fireplace(params)
		"chair": return chair(params)
		"card_table": return card_table(params)
		"round_table": return round_table(params)
		"shelf_goods": return shelf_goods(params)
		"shop_counter": return shop_counter(params)
		"desk": return desk(params)
		"bookcase": return bookcase(params)
		"pew": return pew(params)
		"altar": return altar_dawn()
		"candle_rack": return candle_rack()
		"nets": return nets()
		"rope_coil": return rope_coil()
		"cage": return cage(params)
		"kennel": return kennel()
		"pen": return pen(params)
		"hay_rack": return hay_rack()
		"perch": return perch(params)
		"horse": return horse(params)
		"cow": return cow(params)
		"goat": return goat(params)
		"pig": return pig(params)
		"dog": return dog(params)
		"hen": return hen(params)
		"bear": return bear(params)
		"drake": return drake(params)
		"fox": return glimmer_fox(params)
		"toad": return stone_toad(params)
		"falcon": return falcon(params)
		"moth_jar": return moth_jar()
		"ship": return ship(params)
		"rowboat": return rowboat(params)
		"pier": return pier(params)
		"crane": return crane()
		"bollard": return bollard()
		"quay_wall": return quay_wall(params)
		"wagon": return wagon(params)
		"pond": return pond(params)
		"thicket": return thicket(params)
		"reeds": return reeds(params)
		"tree_autumn": return tree_autumn(params)
		"leaf_litter": return leaf_litter(params)
		"garden_wall": return garden_wall(params)
		"red_lamp": return red_lamp(params)
		"fountain": return fountain()
		"field": return field(params)
		"music_stand": return lute_corner()
		"keg_rack": return keg_rack()
		"pawn_case": return pawn_case()
		"herb_rack": return herb_rack()
		"display_arms": return display_arms()
		"weapon_rack_town": return Props.weapon_rack()
		"lectern": return lectern()
		"chandelier": return chandelier(params)
		"vase": return vase(params)
		"mirror": return mirror()
		"partition": return partition(params)
		"candle_holder": return candle_holder()
		"campfire": return campfire()
	return VillageProps.build(type, params)


static func _r(a: float, b: float) -> float:
	return Props._r(a, b)


static func _t(hex, amt := 0.08) -> Color:
	if hex is Color:
		return Props._tone((hex as Color).to_html(false), amt)
	return Props._tone(hex, amt)


# --- structure ---------------------------------------------------------------------

## A straight flight of stairs rising along +x from x = 0 to x = run, centred on
## z = 0, to the height h (the next storey's floor), with a rail on the open side.
static func stair(p: Dictionary) -> Array:
	var o := []
	var h: float = p.get("h", 2.9)
	var run: float = p.get("run", h * 1.15)
	var w: float = p.get("w", 0.95)
	var n := int(ceil(h / 0.2))
	var rise := h / n
	var go := run / n
	var wood := "#5e4430"
	for i in n:
		var x := (i + 0.5) * go
		var y := (i + 1) * rise
		o.append(P.box(Vector3(go + 0.03, 0.05, w), Vector3(x, y - 0.025, 0), "wood", _t(wood, 0.1), Vector3.ZERO, 0.006))
		o.append(P.box(Vector3(0.03, rise, w - 0.04), Vector3(x - go * 0.5 + 0.015, y - rise * 0.5, 0), "wood_dark", _t("#3e2c1e"), Vector3.ZERO, 0.004))
	# stringers
	var ang := rad_to_deg(atan2(h, run))
	var L := Vector2(run, h).length()
	for sz in [-1.0, 1.0]:
		o.append(P.box(Vector3(L, 0.22, 0.06), Vector3(run * 0.5, h * 0.5 - 0.1, sz * (w * 0.5 + 0.03)), "wood_dark", _t("#3e2c1e"), Vector3(0, 0, ang), 0.01))
	# rail with posts on the open (+z) side
	o.append(P.box(Vector3(L, 0.06, 0.06), Vector3(run * 0.5, h * 0.5 + 0.86, w * 0.5 + 0.03), "wood_dark", _t("#4a3424"), Vector3(0, 0, ang), 0.01))
	for i in range(0, n, 3):
		var x := (i + 0.5) * go
		o.append(P.box(Vector3(0.05, 0.9, 0.05), Vector3(x, (i + 1) * rise + 0.45, w * 0.5 + 0.03), "wood_dark", _t("#4a3424"), Vector3.ZERO, 0.006))
	return o


## An interior partition, shown cut down like the dollhouse walls around it
## (a full-height wall would hide the room behind it from the camera).
## L long along x, door gaps at the x offsets in "doors".
static func partition(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 4.0)
	var hh := 1.25
	var holes := []
	for dx in p.get("doors", []):
		holes.append(Rect2(float(dx) - 0.45, 0, 0.9, 2.1))
	var x := -L * 0.5
	var posts := []
	while x <= L * 0.5 + 0.01:
		posts.append(x)
		x += 1.2
	TownBuildings._span(o, Rect2(-L * 0.5, 0, L, hh), holes, "plaster", "#cdbf9f", 0.12, 0.0)
	for px in posts:
		if not Props._hits(Rect2(px - 0.06, 0, 0.12, hh), holes):
			o.append(P.box(Vector3(0.12, hh + _r(-0.06, 0.04), 0.15), Vector3(px, hh * 0.5, 0), "wood_dark", _t("#45301f"), Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(L, 0.08, 0.15), Vector3(0, 0.04, 0), "wood_dark", "#3a281a", Vector3.ZERO, 0.004))
	for h in holes:
		var r: Rect2 = h
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.1, hh + 0.1, 0.18), Vector3(r.get_center().x + sx * 0.5, (hh + 0.1) * 0.5, 0), "wood_dark", "#3a281a", Vector3.ZERO, 0.01))
		if p.get("kind", "") == "rooms_plain":
			# a curtain instead of a door
			o.append(P.box(Vector3(0.9, 1.1, 0.03), Vector3(r.get_center().x, 0.7, 0.1), "cloth", _t("#6a2a22", 0.06), Vector3.ZERO, 0.004))
	return o


static func candle_holder() -> Array:
	var o := []
	o.append(P.cyl(0.07, 0.03, Vector3(0, 0.015, 0), "brass", "#a8803e", Vector3.ZERO, -1.0, 10))
	o.append(P.cyl(0.015, 1.1, Vector3(0, 0.56, 0), "iron", "#2a2622", Vector3.ZERO, -1.0, 6))
	o.append(P.cyl(0.06, 0.02, Vector3(0, 1.1, 0), "brass", "#a8803e", Vector3.ZERO, -1.0, 10))
	o.append_array(Props.candle(Vector3(0, 1.12, 0), 0.16))
	return o


static func campfire() -> Array:
	var o := []
	for k in 9:
		var a := TAU * k / 9.0
		o.append(P.ell(Vector3(0.14, 0.1, 0.12), Vector3(cos(a) * 0.5, 0.06, sin(a) * 0.5), "stone", _t("#6a645a", 0.1)))
	for k in 4:
		o.append(P.limb(Vector3(cos(k * 1.6) * 0.32, 0.05, sin(k * 1.6) * 0.32), Vector3(0, 0.3, 0), 0.05, 0.03, "wood_dark", "#3a2a1e"))
	o.append(P.ell(Vector3(0.22, 0.06, 0.22), Vector3(0, 0.04, 0), "coal", "#1a1412"))
	o.append(P.ell(Vector3(0.12, 0.05, 0.12), Vector3(0, 0.08, 0), "glow", "#ff7a2a"))
	return o


# --- bedrooms ----------------------------------------------------------------------

static func bed_plain(p: Dictionary) -> Array:
	var o := []
	var wood := "#6a4a30"
	var blanket: String = p.get("cloth", ["#6e5a3e", "#5a4a3a", "#4e5a5e", "#6a3a2e"][int(p.get("seed", 1)) % 4])
	o.append(P.box(Vector3(0.95, 0.32, 1.95), Vector3(0, 0.22, 0), "wood", _t(wood), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.85, 0.12, 1.85), Vector3(0, 0.44, 0), "cloth", _t("#bcae8c", 0.04), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(0.9, 0.08, 1.2), Vector3(0, 0.52, 0.32), "cloth", _t(blanket, 0.06), Vector3(_r(-2, 2), 0, 0), 0.03))
	o.append(P.ell(Vector3(0.3, 0.07, 0.17), Vector3(0, 0.55, -0.7), "cloth", "#d8ccb0"))
	o.append(P.box(Vector3(1.0, 0.75, 0.08), Vector3(0, 0.38, -0.98), "wood_dark", _t(wood), Vector3.ZERO, 0.02))
	return o


## A curtained bed for the guest rooms of quality and the elegant house.
static func bed_fine(p: Dictionary) -> Array:
	var o := []
	var wood := "#4a2e1e"
	var cloth: String = p.get("cloth", "#6a1e2a")
	var trim: String = p.get("trim", "#c09048")
	o.append(P.box(Vector3(1.6, 0.36, 2.1), Vector3(0, 0.24, 0), "wood_dark", _t(wood), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.5, 0.16, 2.0), Vector3(0, 0.5, 0), "cloth", _t("#e2d6bc", 0.03), Vector3.ZERO, 0.04))
	o.append(P.box(Vector3(1.56, 0.1, 1.3), Vector3(0, 0.6, 0.36), "cloth", _t(cloth, 0.04), Vector3.ZERO, 0.04))
	o.append(P.box(Vector3(1.6, 0.04, 0.12), Vector3(0, 0.62, -0.3), "cloth", trim, Vector3.ZERO, 0.01))
	for sx in [-0.4, 0.4]:
		o.append(P.ell(Vector3(0.32, 0.09, 0.18), Vector3(sx, 0.64, -0.78), "cloth", "#ece2cc"))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			o.append(P.cyl(0.05, 2.2, Vector3(cx * 0.78, 1.1, cz * 1.02), "wood_dark", _t(wood), Vector3.ZERO, -1.0, 10))
	o.append(P.box(Vector3(1.7, 0.12, 2.16), Vector3(0, 2.22, 0), "wood_dark", _t(wood), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.68, 0.3, 2.14), Vector3(0, 2.05, 0), "cloth", _t(cloth, 0.03), Vector3.ZERO, 0.02))
	# drawn-back curtains at the four posts
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			o.append(P.limb(Vector3(cx * 0.74, 1.95, cz * 0.98), Vector3(cx * 0.7, 0.4, cz * 0.94), 0.12, 0.16, "cloth", _t(cloth, 0.05)))
	o.append(P.box(Vector3(1.6, 1.1, 0.1), Vector3(0, 0.95, -1.04), "wood_dark", _t(wood), Vector3.ZERO, 0.03))
	return o


static func wardrobe(p: Dictionary) -> Array:
	var o := []
	var wood: String = p.get("wood", "#5a3e28")
	o.append(P.box(Vector3(1.1, 1.9, 0.55), Vector3(0, 0.98, 0), "wood", _t(wood), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.2, 0.08, 0.62), Vector3(0, 1.96, 0), "wood_dark", _t(wood, 0.05), Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.02, 1.7, 0.02), Vector3(0, 1.0, 0.285), "wood_dark", "#2e2016", Vector3.ZERO, 0.0))
	for sx in [-0.08, 0.08]:
		o.append(P.sph(0.025, Vector3(sx, 1.0, 0.3), "brass", null))
	return o


static func washstand() -> Array:
	var o := []
	Props._table(o, 0.6, 0.45, 0.8, "#6a4a30")
	o.append(P.lathe([Vector2(0, 0), Vector2(0.18, 0.02), Vector2(0.2, 0.1), Vector2(0.17, 0.1), Vector2(0, 0.03)], Vector3(0, 0.8, 0), "paper", "#d8d0c0", Vector3.ZERO, 16))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.08, 0.12), Vector2(0.05, 0.2), Vector2(0.06, 0.24), Vector2(0, 0.24)], Vector3(0.12, 0.82, -0.08), "paper", "#c8c0b0", Vector3.ZERO, 12))
	o.append(P.box(Vector3(0.4, 0.5, 0.03), Vector3(0, 1.35, -0.2), "glass", "#a8b8b8", Vector3.ZERO, 0.0))
	o.append(P.box(Vector3(0.46, 0.56, 0.02), Vector3(0, 1.35, -0.215), "wood_dark", "#3a2a1c", Vector3.ZERO, 0.0))
	return o


static func screen(p: Dictionary) -> Array:
	var o := []
	var cloth: String = p.get("cloth", "#7a5a4a")
	for i in 3:
		var a := (i - 1) * 28.0
		var x := (i - 1) * 0.52
		var z := absf(i - 1) * 0.12
		o.append(P.box(Vector3(0.52, 1.6, 0.04), Vector3(x, 0.85, z), "cloth", _t(cloth, 0.05), Vector3(0, a, 0), 0.006))
		o.append(P.box(Vector3(0.56, 1.66, 0.03), Vector3(x, 0.85, z - 0.01), "wood_dark", "#3a281a", Vector3(0, a, 0), 0.006))
	return o


static func settee(p: Dictionary) -> Array:
	var o := []
	var cloth: String = p.get("cloth", "#5a1e2a")
	var wood := "#3a2418"
	o.append(P.box(Vector3(1.8, 0.24, 0.7), Vector3(0, 0.3, 0), "wood_dark", wood, Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.7, 0.16, 0.62), Vector3(0, 0.48, 0.02), "cloth", _t(cloth, 0.03), Vector3.ZERO, 0.05))
	o.append(P.box(Vector3(1.8, 0.5, 0.16), Vector3(0, 0.75, -0.28), "cloth", _t(cloth, 0.03), Vector3(-8, 0, 0), 0.06))
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.86, 0.5, -0.3), Vector3(sx * 0.86, 0.6, 0.3), 0.1, 0.1, "cloth", _t(cloth, 0.03)))
		for sz in [-1.0, 1.0]:
			o.append(P.cyl(0.03, 0.2, Vector3(sx * 0.8, 0.1, sz * 0.28), "wood_dark", wood, Vector3.ZERO, 0.02, 8))
	for k in 2:
		o.append(P.ell(Vector3(0.18, 0.14, 0.07), Vector3(-0.5 + k * 1.0, 0.68, -0.16), "cloth", _t(p.get("cushion", "#c09048"), 0.06), Vector3(-15, k * 20 - 10, 0)))
	return o


static func bathtub() -> Array:
	var o := []
	o.append(P.lathe([Vector2(0, 0.06), Vector2(0.5, 0.06), Vector2(0.56, 0.6), Vector2(0.5, 0.62), Vector2(0.46, 0.14), Vector2(0, 0.14)], Vector3.ZERO, "wood", "#7a5432", Vector3.ZERO, 22))
	for y in [0.18, 0.48]:
		o.append(P.torus(0.53 + y * 0.08, 0.016, Vector3(0, y, 0), "iron", "#3a3634"))
	o.append(P.cyl(0.47, 0.02, Vector3(0, 0.5, 0), "water", "#4a5a5a"))
	o.append(P.box(Vector3(0.9, 0.01, 0.5), Vector3(0.2, 0.63, 0.3), "cloth", "#e2dac8", Vector3(0, 30, -8), 0.0))
	return o


static func drape(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 1.6)
	var cloth: String = p.get("cloth", "#5a1e2a")
	o.append(P.cyl(0.025, w + 0.3, Vector3(0, 2.3, 0.0), "brass", "#a8803e", Vector3(0, 0, 90), -1.0, 8))
	var n := int(w / 0.18)
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		var gather := 1.0 - absf(float(i) / float(n - 1) - 0.5) * 0.3
		o.append(P.box(Vector3(w / n + 0.02, 2.25 * gather, 0.06), Vector3(x, 2.28 - 2.25 * gather * 0.5, 0.04 * (i % 2)), "cloth", _t(cloth, 0.05), Vector3.ZERO, 0.01))
	return o


static func side_table(p: Dictionary) -> Array:
	var o := []
	o.append(P.cyl(0.32, 0.04, Vector3(0, 0.66, 0), "wood_dark", "#4a2e1e", Vector3.ZERO, -1.0, 16))
	o.append(P.cyl(0.04, 0.64, Vector3(0, 0.33, 0), "wood_dark", "#3a2418", Vector3.ZERO, -1.0, 8))
	o.append(P.cyl(0.18, 0.04, Vector3(0, 0.02, 0), "wood_dark", "#3a2418", Vector3.ZERO, -1.0, 12))
	if p.get("wine", true):
		o.append(P.lathe([Vector2(0, 0), Vector2(0.06, 0.0), Vector2(0.06, 0.16), Vector2(0.02, 0.24), Vector2(0.02, 0.3), Vector2(0, 0.3)], Vector3(-0.1, 0.68, 0.05), "glass", "#3a1a2a", Vector3.ZERO, 10))
		for k in 2:
			o.append(P.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.006, 0.02), Vector2(0.006, 0.08), Vector2(0.035, 0.1), Vector2(0.035, 0.14), Vector2(0, 0.12)], Vector3(0.08 + k * 0.08, 0.68, -0.06 + k * 0.1), "glass", "#c0b0a0", Vector3.ZERO, 8))
	o.append_array(Props.candle(Vector3(0.12, 0.68, 0.14), 0.14))
	return o


static func fireplace(p: Dictionary) -> Array:
	var o := []
	var stone: String = p.get("stone", "#8a8072")
	o.append(P.box(Vector3(1.8, 1.3, 0.5), Vector3(0, 0.65, 0), "stone", _t(stone), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.0, 0.8, 0.52), Vector3(0, 0.4, 0.02), "coal", "#14100e", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(2.1, 0.12, 0.66), Vector3(0, 1.36, 0.06), "stone", _t(stone, 0.04), Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(1.4, 1.5, 0.4), Vector3(0, 2.15, -0.05), "stone", _t(stone, 0.06), Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(0.7, 0.14, 0.3), Vector3(0, 0.12, 0.05), "glow", "#ff7a2a", Vector3.ZERO, 0.02))
	for k in 3:
		o.append(P.cyl(0.06, 0.6, Vector3(-0.2 + k * 0.2, 0.22, 0.05), "wood_dark", "#3a2418", Vector3(0, 20 * k, 90), -1.0, 8))
	if p.get("fine", false):
		o.append(P.box(Vector3(0.5, 0.6, 0.04), Vector3(0, 2.2, 0.17), "paint", "#3a4a5a", Vector3.ZERO, 0.0))
		o.append(P.box(Vector3(0.58, 0.68, 0.03), Vector3(0, 2.2, 0.16), "gold", "#b8903e", Vector3.ZERO, 0.0))
		for sx in [-0.7, 0.7]:
			o.append_array(Props.candle(Vector3(sx, 1.42, 0.1), 0.18))
	return o


# --- tables and seating -------------------------------------------------------------

static func chair(p: Dictionary) -> Array:
	var o := []
	var wood: String = p.get("wood", "#6a4a30")
	o.append(P.box(Vector3(0.44, 0.05, 0.42), Vector3(0, 0.45, 0), "wood", _t(wood), Vector3.ZERO, 0.008))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.045, 0.45, 0.045), Vector3(sx * 0.18, 0.225, sz * 0.17), "wood_dark", _t(wood, 0.04), Vector3.ZERO, 0.004))
		o.append(P.box(Vector3(0.045, 0.5, 0.045), Vector3(sx * 0.18, 0.72, -0.18), "wood_dark", _t(wood, 0.04), Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(0.42, 0.14, 0.04), Vector3(0, 0.9, -0.18), "wood", _t(wood), Vector3.ZERO, 0.006))
	if p.has("cushion"):
		o.append(P.box(Vector3(0.4, 0.05, 0.38), Vector3(0, 0.49, 0), "cloth", _t(p["cushion"], 0.05), Vector3.ZERO, 0.02))
	return o


static func round_table(p: Dictionary) -> Array:
	var o := []
	var r: float = p.get("r", 0.6)
	o.append(P.cyl(r, 0.06, Vector3(0, 0.74, 0), "wood", _t(p.get("wood", "#6a4a30")), Vector3.ZERO, -1.0, 20))
	o.append(P.cyl(0.08, 0.72, Vector3(0, 0.36, 0), "wood_dark", "#4a3424", Vector3.ZERO, -1.0, 10))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		o.append(P.box(Vector3(0.5, 0.06, 0.08), Vector3(cos(a) * 0.22, 0.03, sin(a) * 0.22), "wood_dark", "#4a3424", Vector3(0, -rad_to_deg(a), 0), 0.006))
	if p.get("mugs", true):
		for k in int(p.get("n", 2)):
			var a := TAU * k / 3.0 + _r(0, 1)
			o.append_array(Props.mug(Vector3(cos(a) * r * 0.6, 0.77, sin(a) * r * 0.6)))
	return o


## A card table for the future Ironfront: baize top, cards, coin stacks, chairs.
static func card_table(p: Dictionary) -> Array:
	var o := []
	var baize: String = p.get("baize", "#2e4a34")
	o.append(P.cyl(0.78, 0.07, Vector3(0, 0.74, 0), "wood_dark", "#3e2818", Vector3.ZERO, -1.0, 24))
	o.append(P.cyl(0.7, 0.02, Vector3(0, 0.785, 0), "cloth", baize, Vector3.ZERO, -1.0, 24))
	o.append(P.cyl(0.1, 0.72, Vector3(0, 0.36, 0), "wood_dark", "#3e2818", Vector3.ZERO, -1.0, 10))
	o.append(P.cyl(0.4, 0.05, Vector3(0, 0.025, 0), "wood_dark", "#3e2818", Vector3.ZERO, -1.0, 14))
	var seats := int(p.get("seats", 4))
	for k in seats:
		var a := TAU * k / seats
		var d := Vector3(sin(a), 0, cos(a))
		# a hand of cards, face down, and a coin stack before each seat
		for c in 3:
			o.append(P.box(Vector3(0.06, 0.004, 0.09), d * 0.48 + Vector3(0, 0.8 + c * 0.004, 0) + d.cross(Vector3.UP) * (c - 1) * 0.04, "paper", "#7e2418" if c % 2 == 0 else "#e6dcc0", Vector3(0, rad_to_deg(a) + (c - 1) * 12.0, 0), 0.0))
		for c in 2 + k % 3:
			o.append(P.cyl(0.022, 0.008, d * 0.34 + d.cross(Vector3.UP) * 0.12 + Vector3(0, 0.8 + c * 0.009, 0), "gold", "#d4a840", Vector3.ZERO, -1.0, 10))
		o.append_array(P.moved(chair({"wood": "#4a3020"}), d * 1.05, rad_to_deg(a) + 180.0))
	# the pot and the deck in the middle
	o.append(P.box(Vector3(0.07, 0.05, 0.1), Vector3(0.05, 0.815, -0.02), "paper", "#e6dcc0", Vector3(0, 20, 0), 0.004))
	for c in 6:
		o.append(P.cyl(0.024, 0.009, Vector3(-0.08 + (c % 2) * 0.05, 0.8 + (c / 2) * 0.01, 0.06), "gold", "#d4a840", Vector3.ZERO, -1.0, 10))
	o.append_array(Props.candle(Vector3(-0.2, 0.79, -0.25), 0.1))
	return o


static func desk(p: Dictionary) -> Array:
	var o := []
	var wood: String = p.get("wood", "#5a3e28")
	o.append(P.box(Vector3(1.4, 0.06, 0.7), Vector3(0, 0.76, 0), "wood", _t(wood), Vector3.ZERO, 0.01))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.4, 0.73, 0.64), Vector3(sx * 0.48, 0.365, 0), "wood_dark", _t(wood, 0.04), Vector3.ZERO, 0.01))
	o.append_array(Props.book(Vector3(-0.3, 0.79, 0.05), Vector3(0.36, 0.04, 0.26), "#6a3a2a", Vector3(0, 8, 0)))
	o.append(P.box(Vector3(0.42, 0.004, 0.3), Vector3(0.15, 0.795, 0.05), "paper", "#e6d6b0", Vector3(0, -6, 0), 0.0))
	o.append(P.cyl(0.03, 0.06, Vector3(0.45, 0.82, -0.2), "glass", "#202028", Vector3.ZERO, -1.0, 8))
	o.append(P.limb(Vector3(0.45, 0.84, -0.2), Vector3(0.5, 1.0, -0.26), 0.006, 0.002, "paper", "#e8e0d0"))
	o.append_array(Props.candle(Vector3(-0.55, 0.79, -0.22), 0.12))
	if p.get("map", false):
		o.append(P.box(Vector3(0.7, 0.004, 0.5), Vector3(0.1, 0.797, 0.0), "paper", "#d8c8a0", Vector3(0, 4, 0), 0.0))
		o.append(P.limb(Vector3(-0.1, 0.8, -0.1), Vector3(0.3, 0.8, 0.12), 0.004, 0.004, "paint", "#7e2418"))
	return o


static func bookcase(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 1.2)
	var wood: String = p.get("wood", "#4a3424")
	o.append(P.box(Vector3(w, 2.0, 0.36), Vector3(0, 1.0, 0), "wood_dark", _t(wood), Vector3.ZERO, 0.01))
	for s in 5:
		var y := 0.12 + s * 0.4
		o.append(P.box(Vector3(w - 0.06, 0.03, 0.34), Vector3(0, y, 0.03), "wood", _t(wood, 0.04), Vector3.ZERO, 0.004))
		var x := -w * 0.5 + 0.06
		while x < w * 0.5 - 0.12:
			var bw := _r(0.04, 0.08)
			var bh := _r(0.22, 0.33)
			if Props.rng.randf() < 0.88:
				o.append(P.box(Vector3(bw, bh, 0.22), Vector3(x + bw * 0.5, y + 0.015 + bh * 0.5, 0.06), "leather", ["#6a2a1e", "#2a3a4a", "#4a3a1e", "#2e4a2e", "#5a4a3a"][Props.rng.randi() % 5], Vector3(0, 0, _r(-3, 3)), 0.004))
			x += bw + 0.008
	return o


static func shelf_goods(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 1.6)
	var goods: String = p.get("goods", "jars")
	o.append(P.box(Vector3(w, 2.0, 0.08), Vector3(0, 1.0, -0.2), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.008))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.06, 2.0, 0.42), Vector3(sx * w * 0.5, 1.0, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.008))
	for s in 4:
		var y := 0.3 + s * 0.48
		o.append(P.box(Vector3(w, 0.04, 0.42), Vector3(0, y, 0), "wood", "#6a4a30", Vector3.ZERO, 0.004))
		var x := -w * 0.5 + 0.12
		while x < w * 0.5 - 0.1:
			match goods:
				"jars":
					var hh := _r(0.12, 0.22)
					o.append(P.cyl(_r(0.045, 0.07), hh, Vector3(x, y + 0.02 + hh * 0.5, 0.02), "glass", ["#5a7a5a", "#8a6a3a", "#6a5a7a", "#9a8a5a", "#5a6a7a"][Props.rng.randi() % 5], Vector3.ZERO, -1.0, 10))
					o.append(P.cyl(0.04, 0.03, Vector3(x, y + 0.04 + hh, 0.02), "wood", "#8a6a4a", Vector3.ZERO, -1.0, 8))
					x += 0.16
				"bottles":
					o.append(P.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.16), Vector2(0.016, 0.22), Vector2(0.016, 0.28), Vector2(0, 0.28)], Vector3(x, y + 0.02, 0.02), "glass", ["#3a5a3a", "#5a2a2a", "#7a6a3a", "#3a3a5a"][Props.rng.randi() % 4], Vector3.ZERO, 8))
					x += 0.12
				"cloth":
					var cw := _r(0.25, 0.4)
					for k in int(_r(2, 5)):
						o.append(P.box(Vector3(cw, 0.06, 0.3), Vector3(x + cw * 0.5, y + 0.05 + k * 0.065, 0.02), "cloth", ["#6e2a22", "#3e4a5a", "#6a5a2e", "#4a5a3a", "#8a7a5a"][Props.rng.randi() % 5], Vector3(0, _r(-4, 4), 0), 0.01))
					x += cw + 0.05
				"provisions":
					var r := Props.rng.randf()
					if r < 0.35:
						o.append(P.ell(Vector3(0.12, 0.07, 0.08), Vector3(x + 0.1, y + 0.09, 0.02), "wood_pale", "#c08a4a"))
						x += 0.24
					elif r < 0.65:
						o.append(P.cyl(0.09, 0.2, Vector3(x + 0.09, y + 0.12, 0.02), "cloth", "#b8a880", Vector3.ZERO, 0.07, 10))
						x += 0.22
					else:
						o.append(P.box(Vector3(0.22, 0.16, 0.24), Vector3(x + 0.11, y + 0.1, 0.02), "wood_pale", "#9a7a50", Vector3.ZERO, 0.01))
						x += 0.26
				"candles":
					for k in 3:
						o.append(P.cyl(0.02, _r(0.2, 0.3), Vector3(x + k * 0.05, y + 0.14, 0.02), "paper", "#e8dcbc", Vector3.ZERO, -1.0, 8))
					x += 0.2
				"pawn":
					var r2 := Props.rng.randf()
					if r2 < 0.3:
						o.append(P.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.08, 0.1), Vector2(0.04, 0.18), Vector2(0, 0.18)], Vector3(x + 0.08, y + 0.02, 0.02), "brass", "#b08a3e", Vector3.ZERO, 12))
						x += 0.2
					elif r2 < 0.55:
						o.append(P.box(Vector3(0.2, 0.14, 0.14), Vector3(x + 0.1, y + 0.09, 0.02), "wood", "#7a4a2a", Vector3.ZERO, 0.01))
						o.append(P.box(Vector3(0.05, 0.03, 0.02), Vector3(x + 0.1, y + 0.13, 0.1), "brass", null, Vector3.ZERO, 0.0))
						x += 0.26
					elif r2 < 0.75:
						o.append(P.box(Vector3(0.36, 0.03, 0.06), Vector3(x + 0.18, y + 0.04, 0.0), "steel", "#9aa0a4", Vector3(0, 0, 0), 0.004))
						x += 0.4
					else:
						o.append(P.ell(Vector3(0.07, 0.09, 0.06), Vector3(x + 0.08, y + 0.11, 0.02), "gold", "#c8a040"))
						x += 0.18
				_:
					x += 0.3
	return o


static func shop_counter(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 2.4)
	var wood: String = p.get("wood", "#5e4228")
	o.append(P.box(Vector3(w, 0.92, 0.6), Vector3(0, 0.46, 0), "wood", _t(wood), Vector3.ZERO, 0.015))
	o.append(P.box(Vector3(w + 0.1, 0.06, 0.7), Vector3(0, 0.95, 0), "wood_dark", _t(wood, 0.04), Vector3.ZERO, 0.01))
	var x := -w * 0.5 + 0.3
	while x < w * 0.5:
		o.append(P.box(Vector3(0.04, 0.8, 0.02), Vector3(x, 0.46, 0.31), "wood_dark", "#3a281a", Vector3.ZERO, 0.0))
		x += 0.6
	# scales and a ledger on top
	o.append(P.cyl(0.015, 0.35, Vector3(w * 0.3, 1.15, 0), "brass", null, Vector3.ZERO, -1.0, 8))
	o.append(P.box(Vector3(0.34, 0.015, 0.015), Vector3(w * 0.3, 1.32, 0), "brass", null, Vector3.ZERO, 0.0))
	for sx in [-0.16, 0.16]:
		o.append(P.cyl(0.07, 0.02, Vector3(w * 0.3 + sx, 1.2, 0), "brass", null, Vector3.ZERO, -1.0, 12))
	o.append_array(Props.book(Vector3(-w * 0.25, 0.98, 0.0), Vector3(0.34, 0.04, 0.26), "#5a3a2a", Vector3(0, -10, 0)))
	match p.get("goods", ""):
		"bread":
			for k in 5:
				o.append(P.ell(Vector3(0.12, 0.07, 0.08), Vector3(-0.1 + k * 0.16, 1.03, 0.1), "wood_pale", "#c08a4a", Vector3(0, k * 30, 0)))
		"herbs":
			for k in 4:
				o.append(P.ell(Vector3(0.08, 0.06, 0.08), Vector3(-0.2 + k * 0.18, 1.02, 0.12), "leaf", ["#5a7a3a", "#7a6a3a", "#4a6a4a", "#8a5a6a"][k]))
		"candles":
			for k in 6:
				o.append(P.cyl(0.025, 0.22, Vector3(-0.3 + k * 0.1, 1.09, 0.12), "paper", "#ece0c0", Vector3.ZERO, -1.0, 8))
		"pawn":
			o.append(P.ell(Vector3(0.05, 0.03, 0.05), Vector3(-0.1, 1.0, 0.1), "gold", "#d4a840"))
			o.append(P.box(Vector3(0.3, 0.12, 0.2), Vector3(0.1, 1.04, 0.05), "glass", "#a0b0b0", Vector3.ZERO, 0.004))
	return o


static func display_arms() -> Array:
	var o := Props.display_table()
	return o


static func pawn_case() -> Array:
	var o := []
	o.append(P.box(Vector3(1.2, 0.85, 0.55), Vector3(0, 0.425, 0), "wood_dark", "#3a281a", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(1.16, 0.25, 0.5), Vector3(0, 0.98, 0), "glass", "#a8b8b8", Vector3.ZERO, 0.0))
	for k in 5:
		var x := -0.45 + k * 0.22
		match k % 3:
			0: o.append(P.torus(0.04, 0.012, Vector3(x, 0.9, 0.0), "gold", "#d4a840", Vector3(80, 0, 0)))
			1: o.append(P.ell(Vector3(0.06, 0.03, 0.05), Vector3(x, 0.89, 0.05), "brass", "#b08a3e"))
			2: o.append(P.box(Vector3(0.18, 0.02, 0.04), Vector3(x, 0.88, -0.05), "steel", "#9aa0a4", Vector3(0, 30, 0), 0.0))
	return o


static func herb_rack() -> Array:
	var o := []
	o.append(P.box(Vector3(2.0, 0.06, 0.06), Vector3(0, 2.3, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	for k in 9:
		var x := -0.9 + k * 0.22
		o.append(P.limb(Vector3(x, 2.28, 0), Vector3(x, 2.1, 0), 0.004, 0.004, "rope", null))
		o.append(P.ell(Vector3(0.07, 0.16, 0.07), Vector3(x, 1.98, 0), "leaf", ["#6a7a3a", "#7a6a3a", "#5a6a4a", "#8a6a5a"][k % 4], Vector3(180, 0, 0)))
	return o


static func lectern() -> Array:
	var o := []
	o.append(P.cyl(0.08, 1.0, Vector3(0, 0.5, 0), "wood_dark", "#4a3020", Vector3.ZERO, -1.0, 10))
	o.append(P.box(Vector3(0.5, 0.05, 0.4), Vector3(0, 1.08, 0), "wood", "#6a4a30", Vector3(-20, 0, 0), 0.01))
	o.append_array(Props.book(Vector3(0, 1.13, 0.0), Vector3(0.4, 0.05, 0.3), "#5a2a1e", Vector3(-20, 0, 0)))
	return o


# --- the chapel ---------------------------------------------------------------------

static func pew(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 2.6)
	o.append(P.box(Vector3(L, 0.06, 0.4), Vector3(0, 0.45, 0), "wood", "#6a4a30", Vector3.ZERO, 0.008))
	o.append(P.box(Vector3(L, 0.5, 0.05), Vector3(0, 0.72, -0.2), "wood", "#5a3e28", Vector3(-6, 0, 0), 0.008))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.06, 0.95, 0.46), Vector3(sx * L * 0.5, 0.47, -0.02), "wood_dark", "#4a3020", Vector3.ZERO, 0.01))
	return o


static func altar_dawn() -> Array:
	var o := []
	o.append(P.box(Vector3(1.8, 1.0, 0.8), Vector3(0, 0.5, 0), "stone", "#a09888", Vector3.ZERO, 0.03))
	o.append(P.box(Vector3(1.9, 0.04, 0.9), Vector3(0, 1.02, 0), "cloth", "#e8dcc0", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(0.4, 1.05, 0.04), Vector3(0, 0.5, 0.42), "cloth", "#b8903e", Vector3.ZERO, 0.0))
	# the dawn disc
	o.append(P.cyl(0.36, 0.04, Vector3(0, 1.9, -0.3), "gold", "#d4a840", Vector3(90, 0, 0), -1.0, 24))
	for k in 12:
		var a := TAU * k / 12.0
		o.append(P.box(Vector3(0.04, 0.22, 0.03), Vector3(cos(a) * 0.48, 1.9 + sin(a) * 0.48, -0.3), "gold", "#d4a840", Vector3(0, 0, rad_to_deg(a) - 90.0), 0.0))
	for sx in [-0.7, 0.7]:
		o.append(P.cyl(0.05, 0.5, Vector3(sx, 1.29, 0), "brass", null, Vector3.ZERO, 0.08, 10))
		o.append_array(Props.candle(Vector3(sx, 1.54, 0), 0.3))
	return o


static func candle_rack() -> Array:
	var o := []
	o.append(P.box(Vector3(0.06, 1.6, 0.06), Vector3(-0.8, 0.8, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(0.06, 1.6, 0.06), Vector3(0.8, 0.8, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(1.66, 0.06, 0.06), Vector3(0, 1.58, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	for k in 10:
		var x := -0.7 + k * 0.155
		o.append(P.limb(Vector3(x, 1.55, 0), Vector3(x, 1.4, 0), 0.003, 0.003, "rope", null))
		for c in [-0.03, 0.03]:
			o.append(P.cyl(0.014, 0.34, Vector3(x + c, 1.22, 0), "paper", "#ece0c0", Vector3.ZERO, 0.01, 6))
	o.append(P.cyl(0.3, 0.35, Vector3(0.2, 0.175, 0.5), "iron", "#2e2c2a", Vector3.ZERO, 0.32, 14))
	o.append(P.cyl(0.27, 0.02, Vector3(0.2, 0.34, 0.5), "paper", "#d8c8a0", Vector3.ZERO, -1.0, 14))
	return o


# --- harbour ------------------------------------------------------------------------

static func nets() -> Array:
	var o := []
	o.append(P.box(Vector3(2.4, 0.06, 0.06), Vector3(0, 2.1, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	for k in 6:
		var x := -1.0 + k * 0.4
		o.append(P.box(Vector3(0.36, 1.5, 0.03), Vector3(x, 1.35, _r(-0.05, 0.05)), "rope", "#8a7a5a", Vector3(0, 0, _r(-4, 4)), 0.0))
		if k % 2 == 0:
			o.append(P.sph(0.07, Vector3(x, 0.62, 0.04), "cloth", "#c8b880"))
	return o


static func rope_coil() -> Array:
	var o := []
	for k in 4:
		o.append(P.torus(0.24 - k * 0.012, 0.04, Vector3(0, 0.04 + k * 0.07, 0), "rope", "#a8905e"))
	return o


static func bollard() -> Array:
	return [P.lathe([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.13, 0.5), Vector2(0.18, 0.6), Vector2(0.16, 0.68), Vector2(0, 0.68)], Vector3.ZERO, "iron", "#2e2c2a", Vector3.ZERO, 12)]


## The stone quay edge: L long along x, top at y = 0, face towards +z.
static func quay_wall(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 12.0)
	var depth: float = p.get("depth", 2.0)
	var x := -L * 0.5
	var row := 0
	var y := 0.0
	while y > -depth:
		var ch := _r(0.35, 0.45)
		x = -L * 0.5 - (0.3 if row % 2 == 1 else 0.0)
		while x < L * 0.5:
			var cw := _r(0.6, 1.0)
			var a := maxf(x, -L * 0.5)
			var b := minf(x + cw, L * 0.5)
			if b - a > 0.1:
				o.append(P.box(Vector3(b - a - 0.03, ch - 0.03, 0.6), Vector3((a + b) * 0.5, y - ch * 0.5, -0.3), "stone", _t("#6a645a" if y > -0.6 else "#4a4e46", 0.1), Vector3.ZERO, 0.03))
			x += cw
		y -= ch
		row += 1
	o.append(P.box(Vector3(L, 0.14, 0.9), Vector3(0, 0.0, -0.4), "stone", "#7a7468", Vector3.ZERO, 0.03))
	return o


## A plank pier on posts, L long along +z from z = 0, deck at y = deck.
static func pier(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 10.0)
	var w: float = p.get("w", 2.4)
	var deck: float = p.get("deck", 0.0)
	var z := 0.0
	while z < L:
		o.append(P.box(Vector3(w, 0.06, 0.26), Vector3(0, deck - 0.03, z + 0.14), "wood", _t("#7a6248", 0.12), Vector3(0, _r(-1, 1), 0), 0.006))
		z += 0.28
	for k in int(L / 2.0) + 1:
		for sx in [-1.0, 1.0]:
			o.append(P.cyl(0.14, 3.4, Vector3(sx * (w * 0.5 - 0.1), deck - 1.6, minf(k * 2.0, L - 0.2)), "wood_dark", _t("#3a2e24"), Vector3.ZERO, -1.0, 10))
		o.append(P.box(Vector3(w, 0.16, 0.14), Vector3(0, deck - 0.16, minf(k * 2.0, L - 0.2)), "wood_dark", _t("#3a2e24"), Vector3.ZERO, 0.01))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.14, 0.18, L), Vector3(sx * (w * 0.5 - 0.07), deck - 0.15, L * 0.5), "wood_dark", _t("#3a2e24"), Vector3.ZERO, 0.01))
	return o


## A small trading cog moored by its port side (+x is starboard, bow +z).
static func ship(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 13.0)
	var B: float = p.get("beam", 4.2)
	var wood := "#5a4030"
	var n := 14
	for i in n:
		var z := -L * 0.5 + (i + 0.5) * L / n
		var t := (z / (L * 0.5))
		var half := B * 0.5 * sqrt(maxf(0.04, 1.0 - pow(absf(t), 2.4)))
		var sheer := 0.4 * t * t
		for k in 5:
			var y := -1.0 + k * 0.42
			var hw := half * (0.55 + 0.45 * sqrt(float(k + 1) / 5.0))
			for sx in [-1.0, 1.0]:
				o.append(P.box(Vector3(0.14, 0.42, L / n + 0.04), Vector3(sx * hw, y + sheer, z), "wood", _t(wood if k != 3 else "#3a2a1e", 0.07), Vector3(0, 0, -sx * (20.0 - k * 4.0)), 0.01))
		o.append(P.box(Vector3(half * 1.9, 0.08, L / n), Vector3(0, 0.95 + sheer, z), "wood_pale", _t("#8a7050", 0.08), Vector3.ZERO, 0.006))
		o.append(P.box(Vector3(half * 1.2, 0.3, L / n), Vector3(0, -1.1 + sheer * 0.5, z), "wood_dark", "#2e2418", Vector3.ZERO, 0.01))
	# castles fore and aft
	for zs in [-1.0, 1.0]:
		var z0: float = zs * L * 0.36
		o.append(P.box(Vector3(B * 0.72, 1.0, L * 0.18), Vector3(0, 1.5 + 0.2, z0), "wood", _t("#6a4a32"), Vector3.ZERO, 0.02))
		o.append(P.box(Vector3(B * 0.76, 0.1, L * 0.2), Vector3(0, 2.05 + 0.2, z0), "wood_dark", "#3a2a1e", Vector3.ZERO, 0.01))
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.08, 0.5, L * 0.2), Vector3(sx * B * 0.37, 2.35, z0), "wood_dark", "#3a2a1e", Vector3.ZERO, 0.01))
	# mast, yard, furled sail, rigging
	o.append(P.cyl(0.16, 11.0, Vector3(0, 6.4, 0.3), "wood_dark", "#4a3424", Vector3.ZERO, 0.1, 12))
	o.append(P.cyl(0.08, 6.0, Vector3(0, 9.2, 0.3), "wood_dark", "#4a3424", Vector3(0, 0, 90), -1.0, 8))
	o.append(P.limb(Vector3(-2.8, 9.0, 0.4), Vector3(2.8, 9.0, 0.4), 0.2, 0.2, "cloth", "#c8b898"))
	for sx in [-1.0, 1.0]:
		for zz in [-1.6, 2.2]:
			o.append(P.limb(Vector3(sx * B * 0.45, 1.2, zz), Vector3(0, 10.6, 0.3), 0.02, 0.02, "rope", "#6a5a3e"))
	o.append(P.limb(Vector3(0, 11.6, 0.3), Vector3(0, 2.0, L * 0.5 + 1.2), 0.02, 0.02, "rope", "#6a5a3e"))
	o.append(P.limb(Vector3(0, 1.0, L * 0.5 - 0.4), Vector3(0, 1.8, L * 0.5 + 1.6), 0.12, 0.06, "wood_dark", "#4a3424"))
	# cargo on deck
	for k in 3:
		o.append_array(P.moved(Props.crate(0.6), Vector3(_r(-0.8, 0.8), 0.99, -1.6 + k * 1.1), _r(0, 30)))
	o.append_array(P.moved(Props.barrel({"seed": 4}), Vector3(1.0, 0.99, 1.6)))
	o.append_array(P.moved(rope_coil(), Vector3(-0.9, 0.99, 2.0)))
	# a lantern at the stern
	o.append(P.box(Vector3(0.2, 0.3, 0.2), Vector3(0, 2.75, -L * 0.45), "lamp", "#ffb45a", Vector3.ZERO, 0.01))
	return o


static func rowboat(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 3.6)
	var n := 8
	for i in n:
		var z := -L * 0.5 + (i + 0.5) * L / n
		var t := z / (L * 0.5)
		var half := 0.62 * sqrt(maxf(0.05, 1.0 - t * t))
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.06, 0.36, L / n + 0.02), Vector3(sx * half, 0.1 + 0.12 * t * t, z), "wood", _t("#6a5040", 0.08), Vector3(0, 0, -sx * 18.0), 0.006))
		o.append(P.box(Vector3(half * 1.7, 0.05, L / n), Vector3(0, -0.06, z), "wood_dark", "#3a2a1e", Vector3.ZERO, 0.004))
	for zz in [-0.5, 0.5]:
		o.append(P.box(Vector3(1.0, 0.05, 0.22), Vector3(0, 0.18, zz), "wood_pale", "#8a7050", Vector3.ZERO, 0.004))
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.3, 0.25, -0.2), Vector3(sx * 0.4, 0.2, 1.2), 0.025, 0.025, "wood_pale", "#9a7a54"))
	return o


static func crane() -> Array:
	var o := []
	var wood := "#4a3628"
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.2, 4.6, 0.2), Vector3(sx * 0.7, 2.3, sz * 0.7), "wood_dark", _t(wood), Vector3(sz * 4.0, 0, -sx * 4.0), 0.01))
	for y in [0.4, 2.2, 4.4]:
		o.append(P.box(Vector3(1.7, 0.16, 1.7), Vector3(0, y, 0), "wood_dark", _t(wood), Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.22, 0.22, 5.4), Vector3(0, 4.7, 1.9), "wood_dark", _t(wood), Vector3(-10, 0, 0), 0.01))
	o.append(P.limb(Vector3(0, 4.3, 4.4), Vector3(0, 1.6, 4.4), 0.02, 0.02, "rope", "#8a7a5a"))
	o.append(P.limb(Vector3(0, 4.8, 4.4), Vector3(0, 4.6, -0.6), 0.018, 0.018, "rope", "#8a7a5a"))
	o.append_array(P.moved(Props.crate(0.7), Vector3(0, 1.0, 4.4)))
	# the treadwheel
	o.append(P.torus(1.1, 0.07, Vector3(-1.2, 1.3, 0), "wood_dark", _t(wood), Vector3(0, 0, 90)))
	o.append(P.torus(1.1, 0.07, Vector3(-1.9, 1.3, 0), "wood_dark", _t(wood), Vector3(0, 0, 90)))
	for k in 10:
		var a := TAU * k / 10.0
		o.append(P.box(Vector3(0.8, 0.05, 0.12), Vector3(-1.55, 1.3 + sin(a) * 1.08, cos(a) * 1.08), "wood", _t("#6a5040"), Vector3(rad_to_deg(-a), 0, 0), 0.004))
	return o


static func wagon(p: Dictionary) -> Array:
	var o := []
	var cloth: String = p.get("cloth", "#8a6a3a")
	o.append(P.box(Vector3(1.6, 0.12, 3.4), Vector3(0, 0.75, 0), "wood", "#6a4a30", Vector3.ZERO, 0.01))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.06, 0.5, 3.4), Vector3(sx * 0.78, 1.05, 0), "wood", "#5a3e28", Vector3.ZERO, 0.006))
		for zz in [-1.1, 1.1]:
			o.append(P.torus(0.42, 0.06, Vector3(sx * 0.9, 0.45, zz), "wood_dark", "#3a2a1e", Vector3(0, 0, 90)))
			o.append(P.cyl(0.08, 0.12, Vector3(sx * 0.9, 0.45, zz), "iron", "#2e2c2a", Vector3(0, 0, 90), -1.0, 8))
	# canvas cover on hoops
	for k in 5:
		var z := -1.4 + k * 0.7
		o.append(P.torus(0.8, 0.05, Vector3(0, 1.3, z), "cloth", _t(cloth, 0.05), Vector3(90, 0, 0), 180.0))
	o.append(P.limb(Vector3(0, 1.85, -1.5), Vector3(0, 1.85, 1.5), 0.78, 0.78, "cloth", _t(cloth, 0.03)))
	o.append(P.box(Vector3(1.62, 0.8, 3.0), Vector3(0, 1.1, 0), "cloth", _t(cloth, 0.03), Vector3.ZERO, 0.02))
	o.append(P.limb(Vector3(-0.3, 0.6, 1.7), Vector3(-0.3, 0.4, 3.2), 0.04, 0.04, "wood_dark", "#3a2a1e"))
	o.append(P.limb(Vector3(0.3, 0.6, 1.7), Vector3(0.3, 0.4, 3.2), 0.04, 0.04, "wood_dark", "#3a2a1e"))
	if p.get("goods", true):
		o.append_array(P.moved(Props.crate(0.5), Vector3(0.2, 0.81, -1.85), 12.0))
		o.append_array(P.moved(Props.barrel({"seed": 9}), Vector3(-0.4, 0.81, -1.9)))
	return o


# --- animals (static poses; the demo moves them as a whole) ---------------------------

static func _quad(o: Array, body: Vector3, leg_h: float, col: String, belly: String, head_at: Vector3, head: Vector3, mat := "leather") -> void:
	# body, four legs, neck and head of a generic four-legged animal (facing +z)
	o.append(P.ell(body * 0.5, Vector3(0, leg_h + body.y * 0.45, 0), mat, col))
	o.append(P.ell(Vector3(body.x * 0.42, body.y * 0.3, body.z * 0.4), Vector3(0, leg_h + body.y * 0.25, 0), mat, belly))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var top := Vector3(sx * body.x * 0.28, leg_h + body.y * 0.3, sz * body.z * 0.34)
			o.append(P.limb(top, Vector3(top.x, 0.06, top.z + 0.02), body.x * 0.14, body.x * 0.08, mat, col))
			o.append(P.cyl(body.x * 0.085, 0.07, Vector3(top.x, 0.035, top.z + 0.03), "leather", "#2a2018", Vector3.ZERO, -1.0, 8))
	o.append(P.limb(Vector3(0, leg_h + body.y * 0.6, body.z * 0.4), head_at, body.x * 0.22, body.x * 0.15, mat, col))
	o.append(P.ell(head * 0.5, head_at + Vector3(0, 0, head.z * 0.25), mat, col))
	for sx in [-1.0, 1.0]:
		o.append(P.ell(Vector3(0.012, 0.016, 0.01), head_at + Vector3(sx * head.x * 0.42, head.y * 0.15, head.z * 0.2), "eye", "#141010"))


static func horse(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", ["#6a4228", "#3a2a20", "#8a7a6a", "#a8763e"][int(p.get("seed", 1)) % 4])
	_quad(o, Vector3(0.6, 0.62, 1.6), 0.82, col, col, Vector3(0, 1.75, 1.05), Vector3(0.24, 0.28, 0.6), "leather")
	o.append(P.box(Vector3(0.06, 0.5, 0.5), Vector3(0, 1.75, 0.78), "hair", "#2a1e16", Vector3(-40, 0, 0), 0.01))
	o.append(P.limb(Vector3(0, 1.25, -0.78), Vector3(0, 0.7, -0.95), 0.07, 0.03, "hair", "#2a1e16"))
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.08, 1.92, 0.98), Vector3(sx * 0.1, 2.06, 0.94), 0.03, 0.01, "leather", col))
	return o


static func cow(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", "#8a5a3a")
	_quad(o, Vector3(0.8, 0.75, 1.7), 0.62, col, "#d8ccb8", Vector3(0, 1.15, 1.0), Vector3(0.3, 0.32, 0.46), "leather")
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.12, 1.32, 1.02), Vector3(sx * 0.26, 1.42, 1.02), 0.025, 0.012, "paper", "#e0d8c4"))
		o.append(P.ell(Vector3(0.18, 0.14, 0.02), Vector3(sx * 0.32, 1.2 + _r(-0.1, 0.1), _r(-0.4, 0.4)), "cloth", "#e8e0d0"))
	o.append(P.limb(Vector3(0, 1.2, -0.84), Vector3(0, 0.5, -0.92), 0.03, 0.02, "leather", col))
	return o


static func goat(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", ["#d8d0c0", "#6a5a4a", "#a89a84"][int(p.get("seed", 1)) % 3])
	_quad(o, Vector3(0.36, 0.4, 0.86), 0.4, col, col, Vector3(0, 0.82, 0.5), Vector3(0.16, 0.18, 0.3), "cloth")
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.04, 0.92, 0.48), Vector3(sx * 0.07, 1.02, 0.36), 0.018, 0.008, "paper", "#8a7a6a"))
	o.append(P.limb(Vector3(0, 0.72, 0.62), Vector3(0, 0.62, 0.64), 0.02, 0.008, "hair", col))
	return o


static func pig(p: Dictionary) -> Array:
	var o := []
	_quad(o, Vector3(0.5, 0.45, 0.95), 0.24, "#d8a090", "#d8a090", Vector3(0, 0.48, 0.5), Vector3(0.28, 0.26, 0.3), "skin")
	o.append(P.cyl(0.07, 0.04, Vector3(0, 0.46, 0.68), "skin", "#c88a7a", Vector3(90, 0, 0), -1.0, 10))
	return o


static func dog(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", ["#5a4030", "#2a2420", "#a8865a"][int(p.get("seed", 1)) % 3])
	_quad(o, Vector3(0.3, 0.32, 0.72), 0.32, col, col, Vector3(0, 0.66, 0.42), Vector3(0.18, 0.18, 0.3), "hair")
	o.append(P.limb(Vector3(0, 0.6, -0.34), Vector3(0, 0.78, -0.5), 0.03, 0.015, "hair", col))
	for sx in [-1.0, 1.0]:
		o.append(P.ell(Vector3(0.04, 0.07, 0.02), Vector3(sx * 0.08, 0.74, 0.42), "hair", col))
	return o


static func hen(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", ["#8a5a32", "#e8e0d0", "#3a2a20"][int(p.get("seed", 1)) % 3])
	o.append(P.ell(Vector3(0.12, 0.11, 0.15), Vector3(0, 0.2, 0), "cloth", col))
	o.append(P.sph(0.06, Vector3(0, 0.33, 0.1), "cloth", col))
	o.append(P.ell(Vector3(0.015, 0.03, 0.03), Vector3(0, 0.39, 0.1), "paint", "#a82418"))
	o.append(P.ell(Vector3(0.02, 0.015, 0.03), Vector3(0, 0.32, 0.17), "gold", "#d4a030"))
	o.append(P.ell(Vector3(0.04, 0.08, 0.06), Vector3(0, 0.27, -0.14), "cloth", col, Vector3(-30, 0, 0)))
	for sx in [-0.04, 0.04]:
		o.append(P.limb(Vector3(sx, 0.11, 0), Vector3(sx, 0.0, 0.02), 0.01, 0.01, "gold", "#c89030"))
	return o


static func bear(p: Dictionary) -> Array:
	var o := []
	_quad(o, Vector3(0.9, 0.85, 1.6), 0.5, "#3e2e22", "#4a382a", Vector3(0, 1.05, 0.95), Vector3(0.44, 0.4, 0.5), "hair")
	for sx in [-1.0, 1.0]:
		o.append(P.sph(0.08, Vector3(sx * 0.16, 1.28, 0.92), "hair", "#3e2e22"))
	o.append(P.ell(Vector3(0.1, 0.08, 0.1), Vector3(0, 1.0, 1.28), "hair", "#6a5a4a"))
	o.append(P.torus(0.22, 0.03, Vector3(0, 0.95, 0.8), "iron", "#3a3634", Vector3(60, 0, 0)))
	return o


## Exotic: a pocket drake, the size of a dog, coiled on a warm stone.
static func drake(p: Dictionary) -> Array:
	var o := []
	var col: String = p.get("col", "#5a7a4a")
	o.append(P.box(Vector3(0.5, 0.3, 0.5), Vector3(0, 0.15, 0), "stone", "#6a6258", Vector3(0, 12, 0), 0.06))
	o.append(P.ell(Vector3(0.16, 0.14, 0.26), Vector3(0, 0.42, 0), "leather", col))
	o.append(P.limb(Vector3(0, 0.48, 0.18), Vector3(0, 0.66, 0.32), 0.07, 0.05, "leather", col))
	o.append(P.ell(Vector3(0.07, 0.06, 0.12), Vector3(0, 0.68, 0.4), "leather", col))
	for sx in [-1.0, 1.0]:
		o.append(P.ell(Vector3(0.015, 0.015, 0.012), Vector3(sx * 0.05, 0.71, 0.44), "glow", "#ffb030"))
		o.append(P.limb(Vector3(sx * 0.03, 0.72, 0.34), Vector3(sx * 0.07, 0.8, 0.28), 0.015, 0.004, "paper", "#d8d0b8"))
		# folded wing
		o.append(P.ext([Vector2(0, 0), Vector2(0.3, 0.05), Vector2(0.2, -0.2), Vector2(0.05, -0.12)], 0.02, Vector3(sx * 0.12, 0.52, -0.05), "leather", _t(col, 0.1).darkened(0.2), Vector3(0, -sx * 90, sx * 20)))
	var prev := Vector3(0, 0.38, -0.22)
	for k in 6:
		var a := float(k) * 0.6
		var nxt := Vector3(sin(a) * 0.22, 0.34, -0.22 - cos(a) * 0.1 + k * 0.02)
		o.append(P.limb(prev, nxt, 0.05 - k * 0.007, 0.045 - k * 0.007, "leather", col))
		prev = nxt
	return o


static func glimmer_fox(p: Dictionary) -> Array:
	var o := []
	_quad(o, Vector3(0.24, 0.24, 0.6), 0.26, "#c87a3a", "#e8d8c0", Vector3(0, 0.52, 0.36), Vector3(0.14, 0.13, 0.26), "hair")
	o.append(P.limb(Vector3(0, 0.44, -0.28), Vector3(0, 0.5, -0.62), 0.07, 0.05, "hair", "#c87a3a"))
	o.append(P.sph(0.05, Vector3(0, 0.5, -0.66), "rune", "#e0d8a0"))
	for sx in [-1.0, 1.0]:
		o.append(P.limb(Vector3(sx * 0.05, 0.6, 0.36), Vector3(sx * 0.07, 0.7, 0.34), 0.03, 0.008, "hair", "#c87a3a"))
	return o


static func stone_toad(p: Dictionary) -> Array:
	var o := []
	o.append(P.ell(Vector3(0.24, 0.16, 0.26), Vector3(0, 0.16, 0), "stone", "#7a7a6a"))
	o.append(P.ell(Vector3(0.18, 0.1, 0.12), Vector3(0, 0.22, 0.18), "stone", "#6a6a5a"))
	for sx in [-1.0, 1.0]:
		o.append(P.sph(0.04, Vector3(sx * 0.1, 0.3, 0.2), "gold", "#c8a040"))
		o.append(P.ell(Vector3(0.08, 0.05, 0.12), Vector3(sx * 0.2, 0.06, -0.06), "stone", "#6a6a5a"))
		for k in 3:
			o.append(P.sph(0.03, Vector3(sx * _r(0.04, 0.16), 0.28, _r(-0.15, 0.05)), "stone", "#8a8a76"))
	return o


static func perch(p: Dictionary) -> Array:
	var o := []
	o.append(P.cyl(0.04, 1.5, Vector3(0, 0.75, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, -1.0, 8))
	o.append(P.cyl(0.03, 0.5, Vector3(0, 1.5, 0), "wood_dark", "#3e2c1e", Vector3(0, 0, 90), -1.0, 8))
	o.append(P.cyl(0.25, 0.05, Vector3(0, 0.025, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, -1.0, 12))
	if p.get("bird", true):
		o.append_array(P.moved(falcon({}), Vector3(0, 1.52, 0)))
	return o


static func falcon(p: Dictionary) -> Array:
	var o := []
	o.append(P.ell(Vector3(0.08, 0.13, 0.08), Vector3(0, 0.13, 0), "cloth", "#6a5240"))
	o.append(P.ell(Vector3(0.06, 0.1, 0.06), Vector3(0, 0.12, 0.03), "cloth", "#d8ccb0"))
	o.append(P.sph(0.05, Vector3(0, 0.28, 0.01), "cloth", "#5a4434"))
	o.append(P.box(Vector3(0.04, 0.05, 0.06), Vector3(0, 0.28, 0.04), "leather", "#4a2a1a", Vector3.ZERO, 0.01))
	o.append(P.ell(Vector3(0.012, 0.02, 0.03), Vector3(0, 0.26, 0.07), "gold", "#c89030"))
	for sx in [-1.0, 1.0]:
		o.append(P.ell(Vector3(0.03, 0.13, 0.08), Vector3(sx * 0.07, 0.1, -0.02), "cloth", "#4a3a2c", Vector3(15, 0, 0)))
	o.append(P.box(Vector3(0.06, 0.12, 0.02), Vector3(0, -0.03, -0.06), "cloth", "#4a3a2c", Vector3(20, 0, 0), 0.006))
	return o


static func moth_jar() -> Array:
	var o := []
	o.append(P.cyl(0.14, 0.34, Vector3(0, 0.17, 0), "glass", "#8aa0a8", Vector3.ZERO, -1.0, 14))
	o.append(P.cyl(0.15, 0.05, Vector3(0, 0.36, 0), "wood", "#6a4a30", Vector3.ZERO, -1.0, 14))
	for sx in [-1.0, 1.0]:
		o.append(P.ell(Vector3(0.06, 0.04, 0.012), Vector3(sx * 0.05, 0.2, 0), "rune", "#c8d8ff", Vector3(0, 0, sx * 30)))
	o.append(P.ell(Vector3(0.012, 0.04, 0.012), Vector3(0, 0.2, 0), "cloth", "#6a6a7a"))
	return o


static func cage(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 1.0)
	var d: float = p.get("d", 0.8)
	var h: float = p.get("h", 0.9)
	var base: float = p.get("base", 0.0)
	if base > 0.0:
		o.append(P.box(Vector3(w + 0.1, base, d + 0.1), Vector3(0, base * 0.5, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(w, 0.05, d), Vector3(0, base + 0.025, 0), "wood", "#6a5040", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(w, 0.05, d), Vector3(0, base + h, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.004))
	var x := -w * 0.5
	while x <= w * 0.5 + 0.01:
		for sz in [-1.0, 1.0]:
			o.append(P.cyl(0.012, h, Vector3(x, base + h * 0.5, sz * d * 0.5), "iron", "#2e2c2a", Vector3.ZERO, -1.0, 6))
		x += 0.12
	var z := -d * 0.5
	while z <= d * 0.5 + 0.01:
		for sx in [-1.0, 1.0]:
			o.append(P.cyl(0.012, h, Vector3(sx * w * 0.5, base + h * 0.5, z), "iron", "#2e2c2a", Vector3.ZERO, -1.0, 6))
		z += 0.12
	o.append(P.box(Vector3(w * 0.7, 0.04, d * 0.6), Vector3(0, base + 0.07, 0), "thatch", "#8a7a4a", Vector3.ZERO, 0.004))
	var who: String = p.get("animal", "")
	if who != "":
		o.append_array(P.moved(build(who, {"seed": int(p.get("seed", 1))}), Vector3(0, base + 0.05, 0), _r(-30, 30), float(p.get("scale", 1.0))))
	return o


static func kennel() -> Array:
	var o := []
	o.append(P.box(Vector3(1.1, 0.8, 1.2), Vector3(0, 0.4, 0), "wood", "#6a5040", Vector3.ZERO, 0.02))
	o.append(P.box(Vector3(0.5, 0.55, 0.06), Vector3(0, 0.28, 0.6), "coal", "#14100e", Vector3.ZERO, 0.0))
	for sx in [-1.0, 1.0]:
		o.append(P.box(Vector3(0.72, 0.06, 1.3), Vector3(sx * 0.3, 1.0, 0), "shingle", "#4a3a2c", Vector3(0, 0, sx * -38.0), 0.01))
	return o


## A post-and-rail paddock, w x d, gate on the +z side.
static func pen(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 4.0)
	var d: float = p.get("d", 3.0)
	var gate: float = p.get("gate", 0.0)
	for side in 4:
		var L := w if side % 2 == 0 else d
		var n := int(ceil(L / 1.4))
		for i in n + 1:
			var t := -L * 0.5 + L * float(i) / n
			var pos := Vector3(t, 0.6, d * 0.5) if side == 0 else (Vector3(t, 0.6, -d * 0.5) if side == 2 else Vector3(w * 0.5 * (1.0 if side == 1 else -1.0), 0.6, t))
			o.append(P.box(Vector3(0.12, 1.2, 0.12), pos, "wood_dark", _t("#4a3a2a"), Vector3.ZERO, 0.01))
		for y in [0.45, 0.95]:
			if side == 0:
				for seg in [[-w * 0.5, gate - 0.7], [gate + 0.7, w * 0.5]]:
					if seg[1] > seg[0]:
						o.append(P.box(Vector3(seg[1] - seg[0], 0.08, 0.06), Vector3((seg[0] + seg[1]) * 0.5, y, d * 0.5), "wood", _t("#6a5040"), Vector3.ZERO, 0.006))
			elif side == 2:
				o.append(P.box(Vector3(w, 0.08, 0.06), Vector3(0, y, -d * 0.5), "wood", _t("#6a5040"), Vector3.ZERO, 0.006))
			else:
				o.append(P.box(Vector3(0.06, 0.08, d), Vector3(w * 0.5 * (1.0 if side == 1 else -1.0), y, 0), "wood", _t("#6a5040"), Vector3.ZERO, 0.006))
	# straw and a trough inside
	o.append(P.box(Vector3(w - 0.4, 0.03, d - 0.4), Vector3(0, 0.015, 0), "thatch", "#8a7a4e", Vector3.ZERO, 0.0))
	if p.get("trough", true):
		o.append_array(P.moved(VillageProps.trough(), Vector3(-w * 0.5 + 0.6, 0, -d * 0.5 + 0.6), 90.0, 0.7))
	return o


static func hay_rack() -> Array:
	var o := []
	o.append(P.box(Vector3(1.6, 0.9, 0.5), Vector3(0, 1.0, 0), "wood_dark", "#4a3a2a", Vector3.ZERO, 0.01))
	o.append(P.ell(Vector3(0.75, 0.3, 0.25), Vector3(0, 1.5, 0), "thatch", "#a8945a"))
	return o


# --- outdoors: water, plants, walls ------------------------------------------------

## The pond by the smithy: rx x rz ellipse, water surface a little below the
## ground, muddy bank, stones, reeds and lily pads.
static func pond(p: Dictionary) -> Array:
	var o := []
	var rx: float = p.get("rx", 3.4)
	var rz: float = p.get("rz", 2.4)
	o.append(P.ell(Vector3(rx, 0.04, rz), Vector3(0, -0.16, 0), "water", "#26343a"))
	o.append(P.ell(Vector3(rx + 0.3, 0.12, rz + 0.3), Vector3(0, -0.2, 0), "earth", "#3a2e22"))
	for k in 22:
		var a := TAU * k / 22.0 + _r(-0.1, 0.1)
		var r := 1.0 + _r(-0.02, 0.1)
		var pos := Vector3(cos(a) * (rx + 0.15) * r, -0.04, sin(a) * (rz + 0.15) * r)
		if Props.rng.randf() < 0.55:
			o.append(P.ell(Vector3(_r(0.12, 0.26), _r(0.06, 0.12), _r(0.12, 0.22)), pos, "stone", _t("#6a665c", 0.12), Vector3(0, _r(0, 180), 0)))
		else:
			o.append(P.ell(Vector3(0.2, 0.05, 0.2), pos, "earth", "#4a3a2a"))
	for k in 7:
		var a := _r(0, TAU)
		var r := _r(0.2, 0.75)
		o.append(P.cyl(_r(0.12, 0.2), 0.01, Vector3(cos(a) * rx * r, -0.11, sin(a) * rz * r), "leaf", "#4a6a34", Vector3.ZERO, -1.0, 10))
	o.append_array(reeds({"n": 18, "rx": rx * 0.9, "rz": rz * 0.9, "arc": [PI * 0.2, PI * 0.9]}))
	return o


static func reeds(p: Dictionary) -> Array:
	var o := []
	var n: int = p.get("n", 12)
	var rx: float = p.get("rx", 1.0)
	var rz: float = p.get("rz", 1.0)
	var arc: Array = p.get("arc", [0.0, TAU])
	for k in n:
		var a := _r(arc[0], arc[1])
		var base := Vector3(cos(a) * rx, -0.12, sin(a) * rz)
		var h := _r(0.7, 1.4)
		var lean := Vector3(_r(-0.15, 0.15), h, _r(-0.15, 0.15))
		o.append(P.limb(base, base + lean, 0.02, 0.008, "leaf", _t(["#6a6a34", "#7a6a3a", "#5a6030"][k % 3], 0.1)))
		if k % 3 == 0:
			o.append(P.cyl(0.03, 0.16, base + lean * 0.86, "leather", "#5a3a22", Vector3.ZERO, -1.0, 6))
	return o


## Dense shrubbery: a thicket of autumn bushes, rx x rz; with "opening" the
## low earth mouth of the old passage is tucked under its far side.
static func thicket(p: Dictionary) -> Array:
	var o := []
	var rx: float = p.get("rx", 2.2)
	var rz: float = p.get("rz", 1.6)
	var cols := ["#5a5a2e", "#6e5a2a", "#7a4a22", "#4a5230", "#8a6a2a"]
	for k in 26:
		var a := _r(0, TAU)
		var r := sqrt(Props.rng.randf())
		var pos := Vector3(cos(a) * rx * r, 0, sin(a) * rz * r)
		var s := _r(0.45, 0.9) * (1.2 - r * 0.4)
		o.append(P.ell(Vector3(s, s * 0.8, s), pos + Vector3(0, s * 0.6, 0), "leaf", _t(cols[k % cols.size()], 0.1)))
	for k in 8:
		var a := _r(0, TAU)
		var b := Vector3(cos(a) * rx * 0.6, 0, sin(a) * rz * 0.6)
		o.append(P.limb(b, b + Vector3(_r(-0.3, 0.3), _r(0.6, 1.1), _r(-0.3, 0.3)), 0.03, 0.015, "bark", "#3a2a1e"))
	if p.get("opening", false):
		# the earth mouth, half hidden at the thicket's foot (towards -z)
		var m := Vector3(0, 0, -rz * 0.55)
		o.append(P.ell(Vector3(0.75, 0.55, 0.5), m + Vector3(0, 0.12, 0), "coal", "#0c0a08"))
		o.append(P.ell(Vector3(0.95, 0.35, 0.55), m + Vector3(0, 0.0, -0.1), "earth", "#3a2a1e"))
		for k in 6:
			var x := -0.6 + k * 0.24
			o.append(P.limb(m + Vector3(x, 0.62, 0.1), m + Vector3(x + _r(-0.1, 0.1), _r(0.1, 0.4), -0.25), 0.012, 0.006, "bark", "#2e2018"))
		for k in 3:
			o.append(P.box(Vector3(_r(0.3, 0.45), _r(0.2, 0.3), 0.2), m + Vector3(-0.55 + k * 0.55, 0.15, -0.35), "stone", "#5a564e", Vector3(_r(-8, 8), _r(-20, 20), 0), 0.04))
	return o


## An autumn tree: trunk and a few rounded crowns in turning colours, with
## fallen leaves at its foot. kind: oak | birch | maple.
static func tree_autumn(p: Dictionary) -> Array:
	var o := []
	var s: float = p.get("scale", 1.0) * _r(0.85, 1.15)
	var kind: String = p.get("kind", ["oak", "maple", "birch"][int(p.get("seed", 1)) % 3])
	var bark := "#e0dcd0" if kind == "birch" else "#4a3a2c"
	var h := (3.2 if kind == "birch" else 2.6) * s
	o.append(P.limb(Vector3.ZERO, Vector3(_r(-0.2, 0.2), h, _r(-0.2, 0.2)), 0.22 * s, 0.14 * s, "bark", bark))
	o.append(P.limb(Vector3(0, h * 0.55, 0), Vector3(0.9 * s, h + 0.4, 0.3), 0.09 * s, 0.05 * s, "bark", bark))
	o.append(P.limb(Vector3(0, h * 0.6, 0), Vector3(-0.8 * s, h + 0.6, -0.3), 0.09 * s, 0.05 * s, "bark", bark))
	var cols: Array
	match kind:
		"maple": cols = ["#a8421e", "#c25a22", "#8a2e1a", "#b8702a"]
		"birch": cols = ["#c8a032", "#b88a2a", "#d8b24a", "#a89a3a"]
		_: cols = ["#8a6a2a", "#7a5a26", "#9a7a32", "#6a6a30", "#a8582a"]
	for k in 7:
		var a := TAU * k / 7.0 + _r(-0.3, 0.3)
		var r := _r(0.5, 1.2) * s
		var c := Vector3(cos(a) * r, h + _r(0.2, 1.4) * s, sin(a) * r)
		var rr := _r(0.8, 1.25) * s * (0.8 if kind == "birch" else 1.0)
		o.append(P.ell(Vector3(rr, rr * 0.82, rr), c, "leaf", _t(cols[k % cols.size()], 0.08)))
	o.append(P.ell(Vector3(0.9, 0.9, 0.9) * s, Vector3(0, h + 1.5 * s, 0), "leaf", _t(cols[0], 0.08)))
	o.append_array(leaf_litter({"r": 2.0 * s, "n": 26, "cols": cols}))
	return o


static func leaf_litter(p: Dictionary) -> Array:
	var o := []
	var r: float = p.get("r", 1.5)
	var n: int = p.get("n", 20)
	var cols: Array = p.get("cols", ["#a8421e", "#c8a032", "#8a6a2a", "#b8702a", "#7a4a22"])
	for k in n:
		var a := _r(0, TAU)
		var d := r * sqrt(Props.rng.randf())
		o.append(P.box(Vector3(_r(0.08, 0.14), 0.02, _r(0.06, 0.1)), Vector3(cos(a) * d, 0.01, sin(a) * d), "leaf", _t(cols[k % cols.size()], 0.12), Vector3(_r(-6, 6), _r(0, 180), 0), 0.0))
	return o


## A stone garden wall, L long along x, with an optional gate gap at x = gate.
static func garden_wall(p: Dictionary) -> Array:
	var o := []
	var L: float = p.get("len", 6.0)
	var h: float = p.get("h", 1.6)
	var gate = p.get("gate", null)
	var holes := []
	if gate != null:
		holes.append(Rect2(float(gate) - 0.75, 0, 1.5, h + 1.0))
	TownBuildings._courses(o, Rect2(-L * 0.5, 0, L, h), holes, p.get("stone", "#8a8072"), 0.4, 0.2, 0.28)
	var x := -L * 0.5
	while x < L * 0.5:
		var x2 := minf(x + 0.5, L * 0.5)
		if not Props._hits(Rect2(x, h, x2 - x, 0.2), holes):
			o.append(P.box(Vector3(x2 - x - 0.02, 0.12, 0.5), Vector3((x + x2) * 0.5, h + 0.06, 0), "stone", "#7a7266", Vector3.ZERO, 0.02))
		x = x2
	if gate != null:
		var gx := float(gate)
		for sx in [-1.0, 1.0]:
			o.append(P.box(Vector3(0.45, h + 0.5, 0.5), Vector3(gx + sx * 0.97, (h + 0.5) * 0.5, 0), "stone", "#7a7266", Vector3.ZERO, 0.03))
			o.append(P.sph(0.16, Vector3(gx + sx * 0.97, h + 0.66, 0), "stone", "#8a8276"))
		# a wrought-iron gate standing ajar
		for k in 6:
			o.append(P.cyl(0.015, 1.5, Vector3(gx - 0.6 + k * 0.12, 0.8, 0.1 + k * 0.06), "iron", "#1e1c1c", Vector3.ZERO, -1.0, 6))
		o.append(P.box(Vector3(0.75, 0.04, 0.04), Vector3(gx - 0.3, 1.5, 0.25), "iron", "#1e1c1c", Vector3(0, -27, 0), 0.0))
		o.append(P.box(Vector3(0.75, 0.04, 0.04), Vector3(gx - 0.3, 0.3, 0.25), "iron", "#1e1c1c", Vector3(0, -27, 0), 0.0))
	return o


## A lantern behind red glass on a bracket (the brothels; at night only).
static func red_lamp(p: Dictionary) -> Array:
	var o := []
	var c: String = p.get("col", "#c8302a")
	o.append(P.box(Vector3(0.05, 0.05, 0.5), Vector3(0, 0.0, 0.25), "iron", "#1e1c1c", Vector3.ZERO, 0.004))
	o.append(P.box(Vector3(0.22, 0.32, 0.22), Vector3(0, -0.22, 0.48), "iron", "#2a2622", Vector3.ZERO, 0.01))
	o.append(P.box(Vector3(0.18, 0.26, 0.18), Vector3(0, -0.22, 0.48), "lamp", c, Vector3.ZERO, 0.004))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.0, 0.12)], Vector3(0, -0.06, 0.48), "iron", "#2a2622", Vector3.ZERO, 4))
	return o


static func fountain() -> Array:
	var o := []
	o.append(P.cyl(1.7, 0.5, Vector3(0, 0.25, 0), "stone", "#8a8276", Vector3.ZERO, -1.0, 24))
	o.append(P.cyl(1.5, 0.05, Vector3(0, 0.44, 0), "water", "#2a3a40", Vector3.ZERO, -1.0, 24))
	o.append(P.cyl(1.82, 0.14, Vector3(0, 0.52, 0), "stone", "#9a9286", Vector3.ZERO, 1.82, 24))
	o.append(P.cyl(0.22, 1.4, Vector3(0, 1.1, 0), "stone", "#8a8276", Vector3.ZERO, 0.3, 12))
	o.append(P.cyl(0.7, 0.14, Vector3(0, 1.7, 0), "stone", "#9a9286", Vector3.ZERO, 0.5, 18))
	o.append(P.cyl(0.6, 0.04, Vector3(0, 1.76, 0), "water", "#2a3a40", Vector3.ZERO, -1.0, 18))
	o.append(P.lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.18, 0.3), Vector2(0.08, 0.5), Vector2(0, 0.6)], Vector3(0, 1.78, 0), "stone", "#a09a8e", Vector3.ZERO, 12))
	return o


## Ploughed field strips beyond the last houses: w x d, rows along z.
static func field(p: Dictionary) -> Array:
	var o := []
	var w: float = p.get("w", 8.0)
	var d: float = p.get("d", 6.0)
	var x := -w * 0.5
	var i := 0
	while x < w * 0.5:
		o.append(P.box(Vector3(0.35, 0.14, d), Vector3(x + 0.2, 0.07, 0), "earth", _t("#5a4430" if i % 2 == 0 else "#4e3a28", 0.06), Vector3.ZERO, 0.04))
		if p.get("stubble", true) and i % 2 == 0:
			var z := -d * 0.5 + 0.2
			while z < d * 0.5:
				o.append(P.box(Vector3(0.06, 0.12, 0.06), Vector3(x + 0.2 + _r(-0.08, 0.08), 0.2, z), "thatch", "#a8904e", Vector3.ZERO, 0.0))
				z += _r(0.25, 0.45)
		x += 0.6
		i += 1
	return o


static func lute_corner() -> Array:
	var o := []
	o.append_array(chair({"wood": "#4a3020"}))
	o.append(P.ell(Vector3(0.16, 0.22, 0.07), Vector3(0.3, 0.55, 0.1), "wood", "#9a6a3a", Vector3(0, 0, -25)))
	o.append(P.box(Vector3(0.05, 0.42, 0.03), Vector3(0.18, 0.86, 0.1), "wood_dark", "#3a2418", Vector3(0, 0, -25), 0.004))
	return o


static func keg_rack() -> Array:
	var o := []
	o.append(P.box(Vector3(2.0, 0.1, 0.7), Vector3(0, 0.5, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.01))
	for sx in [-0.9, 0.9]:
		o.append(P.box(Vector3(0.1, 0.5, 0.7), Vector3(sx, 0.25, 0), "wood_dark", "#3e2c1e", Vector3.ZERO, 0.01))
	for k in 3:
		o.append(P.cyl(0.3, 0.6, Vector3(-0.65 + k * 0.65, 0.86, 0), "wood", "#7a5432", Vector3(90, 0, 0), 0.26, 14))
		o.append(P.cyl(0.035, 0.12, Vector3(-0.65 + k * 0.65, 0.76, 0.36), "brass", null, Vector3(90, 0, 0), -1.0, 8))
	return o


static func chandelier(p: Dictionary) -> Array:
	var o := []
	var r: float = p.get("r", 0.5)
	o.append(P.limb(Vector3(0, 0.0, 0), Vector3(0, -0.6, 0), 0.01, 0.01, "iron", "#2a2622"))
	o.append(P.torus(r, 0.03, Vector3(0, -0.62, 0), "iron" if not p.get("fine", false) else "brass", "#2a2622" if not p.get("fine", false) else "#b08a3e"))
	for k in 6:
		var a := TAU * k / 6.0
		o.append_array(Props.candle(Vector3(cos(a) * r, -0.6, sin(a) * r), 0.1))
	return o


static func vase(p: Dictionary) -> Array:
	var o := []
	o.append(P.lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.15, 0.2), Vector2(0.07, 0.42), Vector2(0.1, 0.5), Vector2(0, 0.5)], Vector3.ZERO, "paper", p.get("col", "#3a4a6a"), Vector3.ZERO, 14))
	for k in 5:
		o.append(P.limb(Vector3(0, 0.45, 0), Vector3(_r(-0.2, 0.2), _r(0.75, 0.95), _r(-0.2, 0.2)), 0.008, 0.006, "leaf", "#4a5a2e"))
		o.append(P.sph(0.05, Vector3(_r(-0.2, 0.2), _r(0.8, 0.95), _r(-0.2, 0.2)), "paint", ["#a82a3a", "#d8a830", "#e8e0d0"][k % 3]))
	return o


static func mirror() -> Array:
	var o := []
	o.append(P.box(Vector3(0.7, 1.5, 0.04), Vector3(0, 1.2, 0), "glass", "#b8c4c8", Vector3.ZERO, 0.0))
	o.append(P.box(Vector3(0.82, 1.62, 0.05), Vector3(0, 1.2, -0.02), "gold", "#a8803e", Vector3.ZERO, 0.01))
	return o
