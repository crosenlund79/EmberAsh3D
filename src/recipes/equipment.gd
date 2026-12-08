class_name Equipment
extends RefCounted
## Equipment recipes. Each item is authored ONCE and used three ways:
##  - item_parts(id): the object itself (item frame: grip at the origin,
##    weapon pointing +Y, shields facing +Z) - used on racks, tables, barrels;
##  - wear_parts(id, dims, look): bone -> parts, fitted to any body build by
##    the same `dims` the body uses, so one helmet or harness fits a halfling,
##    a half-orc or a dwarf without a new model per combination;
##  - both visual directions draw the same parts (smooth or voxel).

const FIST := Vector3(90, 0, 0)  # item +Y -> along the fist (bone +Z)


static func info(id: String) -> Dictionary:
	return DemoData.ITEMS.get(id, {})


static func metal(id: String) -> Color:
	var m: String = info(id).get("mat", "steel")
	return Pal.METAL_TINT.get(m, Color("#9aa0a4"))


static func metal_mat(id: String) -> String:
	return "iron" if info(id).get("mat", "steel") in ["iron", "adamantine"] else "steel"


# --- objects ----------------------------------------------------------------------

static func item_parts(id: String) -> Array:
	var it := info(id)
	if it.is_empty():
		return []
	var c := metal(id)
	var mm := metal_mat(id)
	var o := []
	match it["kind"]:
		"longsword", "runeblade", "emberblade", "shortsword", "greatsword", "blank":
			var L := 0.78
			var grip := 0.1
			var w := 0.052
			var guard := 0.2
			if it["kind"] == "shortsword":
				L = 0.52
				guard = 0.16
			elif it["kind"] == "greatsword":
				L = 1.05
				grip = 0.2
				w = 0.066
				guard = 0.32
			var gold: bool = it["kind"] != "longsword" and it["kind"] != "shortsword" and it["kind"] != "greatsword"
			if it["kind"] == "blank":
				o.append(P.limb(Vector3(0, -0.08, 0), Vector3(0, 0.12, 0), 0.008, 0.008, "iron"))
				o.append(P.blade(0.55, 0.05, 0.012, 0.08, Vector3(0, 0.12, 0), "steel", Color("#6a6260")))
				return o
			o.append(P.limb(Vector3(0, -grip, 0), Vector3(0, grip, 0), 0.016, 0.016, "leather", "#3a2414"))
			for k in 3:
				o.append(P.torus(0.017, 0.004, Vector3(0, -grip * 0.6 + k * grip * 0.6, 0), "leather", "#5a3a22"))
			o.append(P.sph(0.026, Vector3(0, -grip - 0.02, 0), "gold" if gold else mm, Pal.GILT if gold else c))
			var gpoly := [Vector2(-guard * 0.5, -0.015), Vector2(guard * 0.5, -0.015), Vector2(guard * 0.5 + 0.015, 0.012), Vector2(0, 0.02), Vector2(-guard * 0.5 - 0.015, 0.012)]
			o.append(P.ext(gpoly, 0.03, Vector3(0, grip + 0.012, 0), "gold" if gold else mm, Pal.GILT if gold else c.darkened(0.15)))
			o.append(P.blade(L, w, 0.012, w * 2.2, Vector3(0, grip + 0.03, 0), "steel", c))
			if it["kind"] == "runeblade":
				o.append(P.box(Vector3(0.008, L * 0.6, 0.016), Vector3(0, grip + 0.06 + L * 0.3, 0), "rune", "#6ab8ff", Vector3.ZERO, 0.002))
			elif it["kind"] == "emberblade":
				o.append(P.box(Vector3(0.01, L * 0.75, 0.016), Vector3(0, grip + 0.06 + L * 0.37, 0), "glow", "#ff8a2a", Vector3.ZERO, 0.002))
		"dagger":
			o.append(P.limb(Vector3(0, -0.06, 0), Vector3(0, 0.05, 0), 0.014, 0.014, "leather", "#3a2414"))
			o.append(P.sph(0.02, Vector3(0, -0.07, 0), mm, c))
			o.append(P.box(Vector3(0.09, 0.016, 0.022), Vector3(0, 0.06, 0), mm, c.darkened(0.2), Vector3.ZERO, 0.005))
			o.append(P.blade(0.24, 0.038, 0.01, 0.07, Vector3(0, 0.068, 0), "steel", c))
		"hand_axe", "battle_axe", "great_axe", "pick":
			var haft: float = {"hand_axe": 0.48, "battle_axe": 0.8, "great_axe": 1.25, "pick": 0.65}[it["kind"]]
			var low := -0.1 if it["kind"] != "great_axe" else -0.32
			o.append(P.limb(Vector3(0, low, 0), Vector3(0, low + haft, 0), 0.017, 0.015, "wood", "#6a4628"))
			o.append(P.limb(Vector3(0, low, 0), Vector3(0, low + 0.14, 0), 0.019, 0.019, "leather", "#3a2414"))
			var top: float = low + haft
			if it["kind"] == "pick":
				o.append(P.limb(Vector3(0, top - 0.03, 0), Vector3(0.22, top - 0.1, 0), 0.022, 0.008, mm, c))
				o.append(P.limb(Vector3(0, top - 0.03, 0), Vector3(-0.16, top - 0.06, 0), 0.022, 0.012, mm, c))
				o.append(P.box(Vector3(0.05, 0.06, 0.045), Vector3(0, top - 0.03, 0), mm, c.darkened(0.2), Vector3.ZERO, 0.008))
			else:
				var s: float = {"hand_axe": 0.75, "battle_axe": 1.0, "great_axe": 1.45}[it["kind"]]
				var head := [Vector2(0.0, -0.05), Vector2(0.08, -0.04), Vector2(0.15, -0.1), Vector2(0.17, 0.0), Vector2(0.16, 0.09), Vector2(0.08, 0.04), Vector2(0.0, 0.05)]
				var hp := []
				for v in head:
					hp.append(v * s)
				o.append(P.ext(hp, 0.022 * sqrt(s), Vector3(0.012, top - 0.07 * s, 0), mm, c))
				if it["kind"] != "hand_axe":
					var hp2 := []
					for v in head:
						hp2.append(Vector2(-v.x, v.y) * s * 0.85)
					o.append(P.ext(hp2, 0.022 * sqrt(s), Vector3(-0.012, top - 0.07 * s, 0), mm, c))
				o.append(P.box(Vector3(0.04, 0.1 * s, 0.04), Vector3(0, top - 0.07 * s, 0), mm, c.darkened(0.25), Vector3.ZERO, 0.006))
				if it["kind"] == "great_axe":
					o.append(P.cyl(0.02, 0.12, Vector3(0, top - 0.02, 0), mm, c, Vector3.ZERO, 0.002, 8))
		"spear":
			o.append(P.limb(Vector3(0, -0.6, 0), Vector3(0, 1.1, 0), 0.016, 0.014, "wood", "#7a5634"))
			o.append(P.blade(0.24, 0.05, 0.014, 0.12, Vector3(0, 1.1, 0), "steel", c))
			o.append(P.cyl(0.022, 0.06, Vector3(0, 1.06, 0), mm, c.darkened(0.2), Vector3.ZERO, 0.016, 8))
		"mace":
			o.append(P.limb(Vector3(0, -0.1, 0), Vector3(0, 0.42, 0), 0.016, 0.016, "wood", "#5a3a22"))
			o.append(P.limb(Vector3(0, -0.1, 0), Vector3(0, 0.05, 0), 0.019, 0.019, "leather", "#3a2414"))
			o.append(P.sph(0.045, Vector3(0, 0.46, 0), mm, c))
			for k in 6:
				o.append(P.ext([Vector2(0, -0.06), Vector2(0.065, -0.03), Vector2(0.065, 0.03), Vector2(0, 0.06)], 0.012, Vector3(0, 0.46, 0), mm, c, Vector3(0, k * 30.0, 0)))
			o.append(P.cyl(0.012, 0.05, Vector3(0, 0.5, 0), mm, c, Vector3.ZERO, 0.002, 8))
		"warhammer", "smith_hammer":
			var big: bool = it["kind"] == "warhammer"
			var haft := 0.75 if big else 0.36
			o.append(P.limb(Vector3(0, -0.08, 0), Vector3(0, haft - 0.08, 0), 0.016, 0.015, "wood", "#6a4628"))
			o.append(P.limb(Vector3(0, -0.08, 0), Vector3(0, 0.06, 0), 0.019, 0.019, "leather", "#3a2414"))
			var hy := haft - 0.06
			if big:
				o.append(P.box(Vector3(0.07, 0.07, 0.11), Vector3(0, hy, 0.03), mm, c, Vector3.ZERO, 0.01))
				o.append(P.cyl(0.03, 0.12, Vector3(0, hy, -0.02), mm, c, Vector3(-90, 0, 0), 0.004, 8))
				o.append(P.cyl(0.012, 0.08, Vector3(0, hy + 0.03, 0), mm, c, Vector3.ZERO, 0.002, 8))
			else:
				o.append(P.box(Vector3(0.055, 0.055, 0.15), Vector3(0, hy, 0.0), mm, Color("#4a4846"), Vector3.ZERO, 0.01))
				o.append(P.cyl(0.03, 0.02, Vector3(0, hy, 0.075), "steel", Color("#7a7c7e"), Vector3(90, 0, 0), -1.0, 12))
		"bow":
			var pts := [Vector2(0.0, -0.75), Vector2(0.06, -0.5), Vector2(0.075, -0.25), Vector2(0.06, 0.0), Vector2(0.075, 0.25), Vector2(0.06, 0.5), Vector2(0.0, 0.75)]
			for k in pts.size() - 1:
				var a: Vector2 = pts[k]
				var b: Vector2 = pts[k + 1]
				var r := 0.016 if absf(a.y) < 0.4 else 0.011
				o.append(P.limb(Vector3(0, a.y, a.x), Vector3(0, b.y, b.x), r, r, "wood", "#7a4e2a"))
			o.append(P.limb(Vector3(0, -0.08, 0.06), Vector3(0, 0.08, 0.06), 0.02, 0.02, "leather", "#3a2414"))
			o.append(P.limb(Vector3(0, -0.74, 0.0), Vector3(0, 0.74, 0.0), 0.003, 0.003, "rope", "#d8ccb0"))
		"staff":
			o.append(P.limb(Vector3(0, -0.85, 0), Vector3(0, 0.7, 0), 0.02, 0.017, "wood", "#5a3e28"))
			for k in 3:
				var a := TAU * float(k) / 3.0
				o.append(P.limb(Vector3(0, 0.66, 0), Vector3(cos(a) * 0.05, 0.84, sin(a) * 0.05), 0.014, 0.008, "wood", "#5a3e28"))
			o.append(P.sph(0.042, Vector3(0, 0.8, 0), "rune", "#7ac8ff"))
			o.append(P.torus(0.022, 0.006, Vector3(0, 0.6, 0), "brass"))
		"tongs":
			o.append(P.limb(Vector3(-0.015, -0.1, 0), Vector3(0.0, 0.32, 0), 0.01, 0.009, "iron"))
			o.append(P.limb(Vector3(0.015, -0.1, 0), Vector3(0.0, 0.32, 0), 0.01, 0.009, "iron"))
			o.append(P.sph(0.016, Vector3(0, 0.3, 0), "iron"))
			o.append(P.limb(Vector3(0, 0.32, 0), Vector3(0, 0.38, 0.02), 0.01, 0.009, "iron"))
			o.append(P.box(Vector3(0.025, 0.22, 0.018), Vector3(0, 0.48, 0.02), "glow", "#ff9a3a", Vector3.ZERO, 0.004))
		"round_shield":
			o.append(P.cyl(0.3, 0.035, Vector3(0, 0, -0.018), "wood", "#6e2a22", Vector3(90, 0, 0), -1.0, 28))
			o.append(P.torus(0.3, 0.014, Vector3.ZERO, mm, c, Vector3(90, 0, 0)))
			o.append(P.sph(0.06, Vector3(0, 0, 0.015), mm, c))
			for k in 4:
				o.append(P.box(Vector3(0.58, 0.03, 0.006), Vector3(0, 0, 0.02), "wood_pale", "#c8a868", Vector3(0, 0, 45.0 * k), 0.002))
		"kite_shield":
			var kp := [Vector2(-0.24, 0.34), Vector2(0.24, 0.34), Vector2(0.25, 0.1), Vector2(0.17, -0.18), Vector2(0.0, -0.46), Vector2(-0.17, -0.18), Vector2(-0.25, 0.1)]
			o.append(P.ext(kp, 0.04, Vector3.ZERO, "paint", "#2e3a5e", Vector3.ZERO, 0.012))
			var kp2 := []
			for v in kp:
				kp2.append(v * 1.06)
			o.append(P.ext(kp2, 0.02, Vector3(0, 0.0, -0.016), mm, c, Vector3.ZERO, 0.006))
			o.append(P.ext([Vector2(-0.03, 0.26), Vector2(0.03, 0.26), Vector2(0.03, -0.3), Vector2(-0.03, -0.3)], 0.01, Vector3(0, 0, 0.022), "gold", Pal.GILT))
			o.append(P.ext([Vector2(-0.17, 0.08), Vector2(0.17, 0.08), Vector2(0.17, 0.02), Vector2(-0.17, 0.02)], 0.01, Vector3(0, 0, 0.022), "gold", Pal.GILT))
		"buckler":
			o.append(P.cyl(0.16, 0.03, Vector3(0, 0, -0.015), mm, c, Vector3(90, 0, 0), -1.0, 22))
			o.append(P.sph(0.05, Vector3(0, 0, 0.01), mm, c.lightened(0.1)))
			o.append(P.torus(0.155, 0.01, Vector3.ZERO, "brass", null, Vector3(90, 0, 0)))
		"tower_shield":
			o.append(P.box(Vector3(0.52, 0.95, 0.04), Vector3.ZERO, "paint", "#6e2a22", Vector3.ZERO, 0.02))
			o.append(P.box(Vector3(0.56, 0.06, 0.05), Vector3(0, 0.47, 0), mm, c, Vector3.ZERO, 0.01))
			o.append(P.box(Vector3(0.56, 0.06, 0.05), Vector3(0, -0.47, 0), mm, c, Vector3.ZERO, 0.01))
			o.append(P.box(Vector3(0.06, 0.95, 0.05), Vector3(0.27, 0, 0), mm, c, Vector3.ZERO, 0.01))
			o.append(P.box(Vector3(0.06, 0.95, 0.05), Vector3(-0.27, 0, 0), mm, c, Vector3.ZERO, 0.01))
			o.append(P.sph(0.07, Vector3(0, 0.05, 0.02), mm, c))
			o.append(P.ext([Vector2(0, 0.3), Vector2(0.12, 0.1), Vector2(0, -0.3), Vector2(-0.12, 0.1)], 0.01, Vector3(0, 0.0, 0.024), "gold", Pal.GILT))
		"quiver":
			o.append(P.cyl(0.06, 0.5, Vector3(0, -0.25, 0), "leather", "#5a3a22", Vector3.ZERO, 0.07, 14))
			o.append(P.torus(0.07, 0.01, Vector3(0, 0.24, 0), "leather", "#3a2414"))
			for k in 6:
				var a := TAU * float(k) / 6.0
				var p := Vector3(cos(a) * 0.035, 0.24, sin(a) * 0.035)
				o.append(P.limb(p, p + Vector3(0, 0.13, 0), 0.005, 0.005, "wood", "#c8a878"))
				o.append(P.ext([Vector2(0, 0), Vector2(0.02, 0.02), Vector2(0.02, 0.07), Vector2(0, 0.05)], 0.003, p + Vector3(0, 0.07, 0), "paper", "#e8e0d0" if k % 2 == 0 else "#a83a2a", Vector3(0, a * 57.0, 0), 0.001))
		"pack":
			o.append(P.box(Vector3(0.3, 0.36, 0.16), Vector3(0, 0, 0), "leather", "#6a4a2a", Vector3.ZERO, 0.04))
			o.append(P.box(Vector3(0.31, 0.14, 0.17), Vector3(0, 0.12, 0.005), "leather", "#5a3a22", Vector3.ZERO, 0.03))
			o.append(P.cyl(0.07, 0.4, Vector3(0.2, 0.25, 0), "cloth", "#7a6a4a", Vector3(0, 0, 90), -1.0, 12))
			o.append(P.box(Vector3(0.12, 0.1, 0.05), Vector3(0.0, -0.05, 0.1), "leather", "#5a3a22", Vector3.ZERO, 0.015))
			o.append(P.lathe([Vector2(0, -0.1), Vector2(0.05, -0.08), Vector2(0.06, 0.04), Vector2(0.03, 0.06), Vector2(0, 0.06)], Vector3(-0.19, 0.0, 0.03), "iron", "#5a5452"))
		"lute":
			o.append(P.ell(Vector3(0.15, 0.19, 0.07), Vector3(0, -0.05, 0), "wood", "#9a6a3a"))
			o.append(P.cyl(0.04, 0.005, Vector3(0, 0.0, 0.07), "wood_dark", "#2a1a10", Vector3(90, 0, 0), -1.0, 12))
			o.append(P.box(Vector3(0.05, 0.38, 0.03), Vector3(0, 0.3, 0.02), "wood_dark", "#4a3020", Vector3.ZERO, 0.006))
			o.append(P.box(Vector3(0.07, 0.1, 0.03), Vector3(0, 0.5, 0.0), "wood_dark", "#4a3020", Vector3(-25, 0, 0), 0.006))
		"cloak":
			pass
	_ench_parts(o, id, it)
	return o


# --- enchantment (Pilot 002) ----------------------------------------------------------

## Element -> glowing voxel material and colour, plus the aura colours used by
## the Aura effect. Glow voxels are part of the item's mesh, so an enchanted
## item stays recognisable even where particle auras are culled.
const ENCH := {
	"fire": {"mat": "glow", "col": "#ff7a28", "light": Color(1.0, 0.48, 0.18)},
	"frost": {"mat": "rune", "col": "#a8dcff", "light": Color(0.55, 0.78, 1.0)},
	"lightning": {"mat": "rune", "col": "#d8e4ff", "light": Color(0.7, 0.8, 1.0)},
	"poison": {"mat": "rune", "col": "#8cc43c", "light": Color(0.5, 0.85, 0.25)},
	"holy": {"mat": "rune", "col": "#ffd884", "light": Color(1.0, 0.85, 0.5)},
	"cursed": {"mat": "rune", "col": "#8e4ad0", "light": Color(0.5, 0.2, 0.75)},
	"arcane": {"mat": "rune", "col": "#7c9cff", "light": Color(0.45, 0.55, 1.0)},
}


static func ench(id: String) -> String:
	return info(id).get("ench", "")


## Where the enchanted "business end" of an item lies in the item frame:
## [y0, y1, radius] along +Y.
static func ench_span(id: String) -> Array:
	var it := info(id)
	match it.get("kind", ""):
		"longsword", "runeblade", "emberblade":
			return [0.14, 0.9, 0.04]
		"shortsword":
			return [0.14, 0.64, 0.035]
		"greatsword":
			return [0.24, 1.26, 0.05]
		"dagger":
			return [0.07, 0.31, 0.03]
		"hand_axe":
			return [0.28, 0.4, 0.1]
		"battle_axe":
			return [0.52, 0.72, 0.14]
		"great_axe":
			return [0.78, 0.98, 0.18]
		"mace":
			return [0.38, 0.54, 0.07]
		"warhammer":
			return [0.6, 0.76, 0.08]
		"staff":
			return [0.7, 0.9, 0.06]
		"spear":
			return [1.04, 1.36, 0.04]
	return [0.0, 0.4, 0.06]


static func _ench_parts(o: Array, id: String, it: Dictionary) -> void:
	var e: String = it.get("ench", "")
	if e == "" or not ENCH.has(e):
		return
	var m: String = ENCH[e]["mat"]
	var c: String = ENCH[e]["col"]
	var span := ench_span(id)
	var y0: float = span[0]
	var y1: float = span[1]
	match it["kind"]:
		"longsword", "shortsword", "greatsword", "dagger", "spear":
			o.append(P.box(Vector3(0.01, (y1 - y0) * 0.72, 0.016), Vector3(0, y0 + (y1 - y0) * 0.4, 0), m, c, Vector3.ZERO, 0.002))
		"hand_axe", "battle_axe", "great_axe":
			var s: float = {"hand_axe": 0.75, "battle_axe": 1.0, "great_axe": 1.45}[it["kind"]]
			var top := (y0 + y1) * 0.5
			o.append(P.box(Vector3(0.014, 0.16 * s, 0.028 * sqrt(s)), Vector3(0.158 * s, top, 0), m, c, Vector3.ZERO, 0.002))
		"mace":
			o.append(P.torus(0.052, 0.009, Vector3(0, 0.46, 0), m, c))
		"warhammer":
			o.append(P.box(Vector3(0.076, 0.016, 0.116), Vector3(0, 0.69, 0.03), m, c, Vector3.ZERO, 0.002))
		"staff":
			o.append(P.sph(0.046, Vector3(0, 0.8, 0), m, c))


# --- worn on a body ------------------------------------------------------------------

## bone -> parts for item `id` worn by a body with `dims` (and `look` colours).
static func wear_parts(id: String, d: Dictionary, look: Dictionary) -> Dictionary:
	var it := info(id)
	if it.is_empty():
		return {}
	var slot: String = it["slot"]
	var kind: String = it["kind"]
	var out := {}
	match slot:
		"main":
			var hand := "hand_l" if it.get("hand", "r") == "l" else "hand_r"
			var upright := kind in ["bow", "staff"]
			out[hand] = P.moved(_rot(item_parts(id), Vector3.ZERO if upright else FIST), Vector3(0, -0.055, 0.005))
		"off":
			if kind.ends_with("shield") or kind == "buckler":
				var g: float = d["g"]
				out["fa_l"] = P.moved(_rot(item_parts(id), Vector3(0, 90, 0)), Vector3(0.075 * g + 0.03, -d["fa"] * 0.5, 0.0))
			else:
				out["hand_l"] = P.moved(_rot(item_parts(id), FIST), Vector3(0, -0.055, 0.005))
		"back":
			var t: float = d["torso"]
			var z: float = -d["depth"] - 0.04
			var parts := item_parts(id)
			if kind.ends_with("shield") or kind == "buckler":
				out["spine"] = P.moved(_rot(parts, Vector3(0, 180, 0)), Vector3(0, t * 0.52, z - 0.02))
			elif kind == "quiver":
				out["spine"] = P.moved(_rot(parts, Vector3(0, 0, -22)), Vector3(-0.05, t * 0.5, z - 0.02))
				out["spine"].append(P.limb(Vector3(d["sh"] * 0.7, t * 0.95, 0.02), Vector3(-d["sh"] * 0.6, t * 0.2, d["depth"] + 0.01), 0.012, 0.012, "leather", "#3a2414"))
			elif kind == "lute":
				out["spine"] = P.moved(_rot(parts, Vector3(0, 180, 28)), Vector3(0, t * 0.48, z - 0.03))
				out["spine"].append(P.limb(Vector3(-d["sh"] * 0.7, t * 0.95, 0.02), Vector3(d["sh"] * 0.6, t * 0.2, d["depth"] + 0.01), 0.01, 0.01, "leather", "#3a2414"))
			else:
				out["spine"] = P.moved(parts, Vector3(0, t * 0.55, z - 0.06))
				for sx in [-1.0, 1.0]:
					out["spine"].append(P.limb(Vector3(sx * d["sh"] * 0.55, t * 0.96, 0.0), Vector3(sx * d["sh"] * 0.6, t * 0.3, d["depth"] * 0.9), 0.014, 0.014, "leather", "#3a2414"))
		"head":
			out["head"] = _helm(kind, d, it, id, look)
			if kind == "hood":
				out["spine"] = [P.lathe([Vector2(d["sh"] * 0.95, d["torso"] * 0.82), Vector2(d["sh"] * 0.7, d["torso"] * 0.98), Vector2(0.075 * sqrt(d["g"]), d["torso"] + 0.06)], Vector3.ZERO, it["mat"], _hood_col(it, look), Vector3.ZERO, 20)]
		"cloak":
			var c: Color = Color(look.get("cloak")) if look.get("cloak") != null else Color("#4a3e30")
			var L: float = d["torso"] * 0.75 + d["hip_h"] * 0.62
			var w: float = d["sh"] * 2.3
			out["cape"] = [
				P.box(Vector3(w, L, 0.03), Vector3(0, -L * 0.5, -0.01), "cloth", c, Vector3(4, 0, 0), 0.012),
				P.box(Vector3(w * 0.96, 0.05, 0.035), Vector3(0, -L + 0.02, -0.012), "cloth", c.darkened(0.2), Vector3.ZERO, 0.01),
			]
			out["spine"] = [P.torus(0.09 * sqrt(d["g"]) + 0.02, 0.028, Vector3(0, d["torso"] + 0.0, -0.01), "cloth", c, Vector3(-8, 0, 0)),
				P.sph(0.022, Vector3(0.05, d["torso"] - 0.03, d["depth"] * 0.6), "brass")]
		"armour":
			out = _armour(kind, d, it, look, id)
	return out


static func _hood_col(it: Dictionary, look: Dictionary) -> Color:
	if look.get("cloak") != null:
		return Color(look["cloak"])
	return Color("#6a4a2e") if it["mat"] == "leather" else Color("#7a6a50")


static func _rot(parts: Array, deg: Vector3) -> Array:
	var b := Basis.from_euler(deg * PI / 180.0, EULER_ORDER_YXZ)
	var out := []
	for src in parts:
		var q: Dictionary = src.duplicate(true)
		if q["t"] == "limb":
			q["a"] = b * src["a"]
			q["b"] = b * src["b"]
			q["p"] = q["a"]
		else:
			q["p"] = b * src["p"]
			q["r"] = (b * Basis.from_euler(src["r"] * PI / 180.0, EULER_ORDER_YXZ)).get_euler(EULER_ORDER_YXZ) * 180.0 / PI
		out.append(q)
	return out


static func _helm(kind: String, d: Dictionary, it: Dictionary, id: String, look: Dictionary) -> Array:
	var hs: float = d["hs"] * (1.08 if d["build"] in ["heavy", "dwarf", "orc"] else 1.0)
	var c := metal(id)
	var mm := metal_mat(id)
	var o := []
	var dome := [Vector2(0.128, 0.1), Vector2(0.127, 0.15), Vector2(0.112, 0.2), Vector2(0.08, 0.245), Vector2(0.0, 0.265)]
	var dp := []
	for v in dome:
		dp.append(v * hs)
	match kind:
		"nasal_helm":
			o.append(P.lathe(dp, Vector3(0, 0, -0.008 * hs), mm, c, Vector3.ZERO, 22))
			o.append(P.torus(0.128 * hs, 0.012, Vector3(0, 0.1 * hs, -0.008 * hs), mm, c.darkened(0.15)))
			o.append(P.box(Vector3(0.022, 0.09, 0.012) * hs, Vector3(0, 0.08, 0.128) * hs, mm, c, Vector3(-6, 0, 0), 0.004))
			o.append(P.box(Vector3(0.016, 0.16, 0.012) * hs, Vector3(0, 0.2, 0.1) * hs, mm, c.darkened(0.1), Vector3(-40, 0, 0), 0.003))
		"kettle_hat":
			o.append(P.lathe(dp, Vector3(0, 0.005, -0.008 * hs), mm, c, Vector3.ZERO, 22))
			o.append(P.lathe([Vector2(0.11, 0.0), Vector2(0.21, -0.035), Vector2(0.215, -0.025), Vector2(0.12, 0.012)], Vector3(0, 0.12 * hs, -0.008 * hs), mm, c.darkened(0.08), Vector3.ZERO, 26))
		"barbute":
			var full := [Vector2(0.13, -0.02), Vector2(0.132, 0.1), Vector2(0.128, 0.16), Vector2(0.11, 0.21), Vector2(0.078, 0.25), Vector2(0, 0.27)]
			var fp := []
			for v in full:
				fp.append(v * hs)
			o.append(P.lathe(fp, Vector3(0, 0, -0.03 * hs), mm, c, Vector3.ZERO, 22))
			o.append(P.box(Vector3(0.05, 0.18, 0.02) * hs, Vector3(0, 0.12, 0.112) * hs, mm, c, Vector3.ZERO, 0.004))
			o.append(P.box(Vector3(0.24, 0.035, 0.03) * hs, Vector3(0, 0.162, 0.098) * hs, mm, c, Vector3.ZERO, 0.004))
			o.append(P.box(Vector3(0.016, 0.24, 0.03) * hs, Vector3(0, 0.2, 0.0) * hs, "gold", Pal.GILT, Vector3(90, 0, 0), 0.003))
		"hood":
			var col := _hood_col(it, look)
			o.append(P.ell(Vector3(0.138, 0.155, 0.135) * hs, Vector3(0, 0.135, -0.038) * hs, it["mat"], col))
			o.append(P.limb(Vector3(0, 0.2, -0.12) * hs, Vector3(0, 0.08, -0.22) * hs, 0.05 * hs, 0.01, it["mat"], col))
			o.append(P.torus(0.12 * hs, 0.022 * hs, Vector3(0, 0.13, 0.02) * hs, it["mat"], col.darkened(0.15), Vector3(-75, 0, 0), 360.0))
		"wizard_hat":
			var col := Color(look.get("shirt", "#3e4a6e")).darkened(0.1)
			o.append(P.cyl(0.24 * hs, 0.016, Vector3(0, 0.2 * hs, -0.01), "cloth", col, Vector3(-6, 0, 0), -1.0, 26))
			o.append(P.lathe([Vector2(0.125, 0), Vector2(0.11, 0.08), Vector2(0.07, 0.2), Vector2(0.03, 0.3), Vector2(0, 0.36)], Vector3(0, 0.2 * hs, -0.01), "cloth", col, Vector3(-14, 0, 6), 18))
			o.append(P.cyl(0.124 * hs, 0.03, Vector3(0, 0.21 * hs, -0.01), "cloth", Pal.GILT.darkened(0.2), Vector3(-6, 0, 0), -1.0, 22))
			o.append(P.sph(0.02, Vector3(0.12, 0.23, 0.05) * hs, "rune", "#ffd080"))
		"miner_helm":
			o.append(P.lathe(dp, Vector3(0, 0, -0.008 * hs), "brass", Color("#9a7a3a"), Vector3.ZERO, 22))
			o.append(P.lathe([Vector2(0.12, 0), Vector2(0.17, -0.02), Vector2(0.17, -0.01), Vector2(0.12, 0.01)], Vector3(0, 0.11 * hs, -0.008 * hs), "brass", Color("#8a6a2a"), Vector3.ZERO, 22))
			o.append(P.cyl(0.03, 0.03, Vector3(0, 0.2, 0.11) * hs, "iron", null, Vector3(-30, 0, 0), -1.0, 10))
			o.append(P.cyl(0.012, 0.04, Vector3(0, 0.225, 0.118) * hs, "paper", "#e8dcc0", Vector3(-10, 0, 0)))
			o.append(P.ell(Vector3(0.01, 0.022, 0.01), Vector3(0, 0.275, 0.13) * hs, "lamp", "#ffc060"))
	return o


static func _armour(kind: String, d: Dictionary, it: Dictionary, look: Dictionary, id: String) -> Dictionary:
	var g: float = d["g"]
	var t: float = d["torso"]
	var sh: float = d["sh"]
	var dp: float = d["depth"]
	var c := metal(id)
	var mm := metal_mat(id)
	var shirt := Color(look.get("shirt", "#7a6a50"))
	var leather := Color("#6a4426")
	var o := {}
	var add := func(bone: String, part: Dictionary) -> void:
		if not o.has(bone):
			o[bone] = []
		o[bone].append(part)
	var skirt := func(len_: float, mat: String, col: Color, flare := 1.25) -> void:
		var r0: float = d["hip_w"] + 0.08 * g
		add.call("hips", P.lathe([Vector2(r0, 0.06), Vector2(r0 * 1.05, -0.04), Vector2(r0 * flare, -len_), Vector2(r0 * flare - 0.01, -len_ - 0.02)], Vector3.ZERO, mat, col, Vector3.ZERO, 22))
	match kind:
		"apron":
			add.call("spine", P.box(Vector3(sh * 1.45, t * 0.72, 0.018), Vector3(0, t * 0.4, dp * 0.98 + 0.01), "leather", Color("#5a3a22"), Vector3(-4, 0, 0), 0.008))
			add.call("hips", P.box(Vector3((d["hip_w"] + 0.07 * g) * 2.0, d["th"] + 0.08, 0.02), Vector3(0, -d["th"] * 0.5 + 0.02, dp * 0.95 + 0.02), "leather", Color("#5a3a22"), Vector3(3, 0, 0), 0.008))
			for sx in [-1.0, 1.0]:
				add.call("spine", P.limb(Vector3(sx * sh * 0.6, t * 0.75, dp + 0.01), Vector3(sx * 0.06, t + 0.02, 0.0), 0.012, 0.012, "leather", Color("#3a2414")))
			add.call("spine", P.box(Vector3(0.12, 0.08, 0.02), Vector3(sh * 0.3, t * 0.25, dp + 0.03), "leather", Color("#4a2e1a"), Vector3.ZERO, 0.006))
		"tunic":
			add.call("spine", P.ell(Vector3(sh * 0.96, t * 0.36, dp * 1.06), Vector3(0, t * 0.6, 0), "cloth", shirt.lightened(0.1)))
			skirt.call(d["th"] * 0.45, "cloth", shirt.lightened(0.1))
		"gambeson":
			var q := shirt.lerp(Color("#b8a47a"), 0.35)
			add.call("spine", P.ell(Vector3(sh * 0.98, t * 0.4, dp * 1.12), Vector3(0, t * 0.58, 0), "cloth", q))
			for k in 4:
				add.call("spine", P.torus(sh * 0.9 - absf(k - 1.5) * 0.02, 0.01, Vector3(0, t * (0.32 + 0.14 * k), 0), "cloth", q.darkened(0.15), Vector3.ZERO))
			skirt.call(d["th"] * 0.55, "cloth", q, 1.3)
			for s in ["l", "r"]:
				add.call("ua_" + s, P.limb(Vector3(0, 0, 0), Vector3(0, -d["ua"], 0), 0.064 * g, 0.054 * g, "cloth", q))
				add.call("fa_" + s, P.limb(Vector3(0, 0, 0), Vector3(0, -d["fa"] * 0.8, 0), 0.052 * g, 0.044 * g, "cloth", q))
		"jerkin", "studded", "hide":
			var lc := leather if kind != "hide" else Color("#7a5a3a")
			add.call("spine", P.ell(Vector3(sh * 0.97, t * 0.37, dp * 1.1), Vector3(0, t * 0.58, 0), "leather", lc))
			skirt.call(d["th"] * 0.4, "leather", lc.darkened(0.1), 1.18)
			for k in 4:
				add.call("spine", P.box(Vector3(0.06, 0.008, 0.01), Vector3(0, t * (0.4 + 0.1 * k), dp * 1.08 + 0.01), "leather", Color("#2a1a10"), Vector3(0, 0, 20.0 * (1 if k % 2 == 0 else -1)), 0.002))
			for s in ["l", "r"]:
				add.call("ua_" + s, P.ell(Vector3(0.075, 0.05, 0.07) * g, Vector3(0, 0.01, 0), "leather", lc.darkened(0.1)))
				add.call("fa_" + s, P.cyl(0.05 * g, d["fa"] * 0.45, Vector3(0, -d["fa"] * 0.85, 0), "leather", lc.darkened(0.2), Vector3.ZERO, 0.045 * g, 12))
			add.call("hips", P.box(Vector3(0.1, 0.09, 0.05), Vector3(d["hip_w"] + 0.05, -0.02, dp * 0.6), "leather", Color("#4a2e1a"), Vector3(0, 30, 0), 0.015))
			if kind == "studded":
				for k in 12:
					var a := -1.0 + 2.0 * float(k % 4) / 3.0
					var yy: float = t * (0.4 + 0.13 * float(k / 4))
					add.call("spine", P.sph(0.011, Vector3(a * sh * 0.45, yy, dp * 1.07 * sqrt(maxf(0.0, 1.0 - a * a * 0.25)) + 0.004), "brass"))
			if kind == "hide":
				add.call("spine", P.torus(0.11 * sqrt(g) + 0.03, 0.045, Vector3(0, t - 0.01, 0), "hair", Color("#5a4632"), Vector3.ZERO))
				for s in ["l", "r"]:
					add.call("ua_" + s, P.ell(Vector3(0.085, 0.06, 0.08) * g, Vector3(0, 0.02, 0), "hair", Color("#4e3e2c")))
		"chainmail":
			var mc := Color("#7a7e82")
			add.call("spine", P.ell(Vector3(sh * 0.98, t * 0.4, dp * 1.1), Vector3(0, t * 0.58, 0), "iron", mc))
			skirt.call(d["th"] * 0.65, "iron", mc, 1.22)
			for s in ["l", "r"]:
				add.call("ua_" + s, P.limb(Vector3(0, 0.01, 0), Vector3(0, -d["ua"] * 0.7, 0), 0.066 * g, 0.058 * g, "iron", mc))
			add.call("hips", P.cyl(d["hip_w"] + 0.09 * g, 0.045, Vector3(0, 0.02, 0), "leather", Color("#3a2414"), Vector3.ZERO, -1.0, 20))
		"cuirass", "half_plate", "full_plate":
			# mail underneath, plate on top
			skirt.call(d["th"] * 0.6, "iron", Color("#6e7276"), 1.2)
			add.call("spine", P.ell(Vector3(sh * 0.98, t * 0.37, dp * 1.12), Vector3(0, t * 0.6, -0.005), mm, c))
			add.call("spine", P.ell(Vector3(sh * 0.8, t * 0.18, dp * 1.06), Vector3(0, t * 0.3, 0.012), mm, c.darkened(0.06)))
			add.call("spine", P.box(Vector3(0.016, t * 0.5, 0.02), Vector3(0, t * 0.6, dp * 1.1), mm, c.lightened(0.08), Vector3(-6, 0, 0), 0.004))
			add.call("hips", P.cyl(d["hip_w"] + 0.09 * g, 0.045, Vector3(0, 0.02, 0), "leather", Color("#3a2414"), Vector3.ZERO, -1.0, 20))
			if kind != "cuirass":
				for s in ["l", "r"]:
					var sx := 1.0 if s == "l" else -1.0
					add.call("ua_" + s, P.ell(Vector3(0.095, 0.075, 0.09) * g, Vector3(sx * 0.012, 0.025, 0), mm, c))
					add.call("ua_" + s, P.ell(Vector3(0.085, 0.06, 0.082) * g, Vector3(sx * 0.02, -0.035, 0), mm, c.darkened(0.08)))
					add.call("fa_" + s, P.cyl(0.052 * g, d["fa"] * 0.55, Vector3(0, -d["fa"] * 0.9, 0), mm, c, Vector3.ZERO, 0.046 * g, 14))
					add.call("sh_" + s, P.cyl(0.062 * g, d["shin"] * 0.55, Vector3(0, -d["shin"] * 0.7, 0), mm, c, Vector3.ZERO, 0.058 * g, 14))
					add.call("sh_" + s, P.sph(0.05 * g, Vector3(0, 0.0, 0.03), mm, c.lightened(0.05)))
					for k in 3:
						add.call("hips", P.box(Vector3(d["hip_w"] * 1.1, 0.05, 0.03), Vector3(sx * (d["hip_w"] * 0.55), -0.05 - k * 0.045, dp * 0.92 + 0.02 + k * 0.004), mm, c.darkened(0.04 * k), Vector3(-8, 0, sx * 4.0), 0.006))
				add.call("spine", P.torus(0.07 * sqrt(g) + 0.02, 0.022, Vector3(0, t - 0.005, 0), mm, c))
				if look.get("cloak") != null:
					add.call("spine", P.box(Vector3(0.012, t * 0.1, 0.016), Vector3(sh * 0.4, t * 0.82, dp * 1.12), "gold", Pal.GILT, Vector3.ZERO, 0.003))
			if kind == "full_plate":
				for s in ["l", "r"]:
					add.call("th_" + s, P.cyl(0.078 * g, d["th"] * 0.7, Vector3(0, -d["th"] * 0.9, 0.004), mm, c, Vector3.ZERO, 0.072 * g, 14))
					add.call("hand_" + s, P.ell(Vector3(0.042, 0.055, 0.032) * g, Vector3(0, -0.04, 0.005), mm, c.darkened(0.1)))
					add.call("ft_" + s, P.box(Vector3(0.106 * sqrt(g), 0.06, 0.2), Vector3(0, -0.032, 0.06), mm, c, Vector3.ZERO, 0.02))
		"robe":
			var rc := shirt
			add.call("spine", P.ell(Vector3(sh * 0.95, t * 0.38, dp * 1.06), Vector3(0, t * 0.6, 0), "cloth", rc))
			var r0: float = d["hip_w"] + 0.08 * g
			add.call("hips", P.lathe([Vector2(r0, 0.08), Vector2(r0 * 1.08, -0.05), Vector2(r0 * 1.55, -d["th"] - d["shin"] * 0.6), Vector2(r0 * 1.7, -d["th"] - d["shin"] - 0.04), Vector2(r0 * 1.62, -d["th"] - d["shin"] - 0.06)], Vector3.ZERO, "cloth", rc, Vector3.ZERO, 24))
			add.call("hips", P.cyl(r0 * 1.04, 0.05, Vector3(0, 0.0, 0), "cloth", Pal.GILT.darkened(0.25), Vector3.ZERO, -1.0, 22))
			add.call("spine", P.box(Vector3(0.05, t * 0.8, 0.014), Vector3(0, t * 0.45, dp * 1.04), "cloth", Pal.GILT.darkened(0.25), Vector3(-3, 0, 0), 0.004))
			for s in ["l", "r"]:
				add.call("ua_" + s, P.limb(Vector3(0, 0, 0), Vector3(0, -d["ua"], 0), 0.062 * g, 0.056 * g, "cloth", rc))
				add.call("fa_" + s, P.lathe([Vector2(0.05, 0.0), Vector2(0.065, -d["fa"] * 0.5), Vector2(0.085, -d["fa"] * 0.85), Vector2(0.08, -d["fa"] * 0.88)], Vector3.ZERO, "cloth", rc, Vector3.ZERO, 16))
	return o
