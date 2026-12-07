class_name Body
extends RefCounted
## Character body recipes driven by Ember & Ash's existing `look` spec
## (characters.json: build, female, skin, hair, hair_col, beard, beard_col,
## shirt, extras). One parametric body per build (average, heavy, slim, dwarf,
## orc, halfling) shared by every character: proportions come from `dims`,
## identity from colours, hair, beard and extras, never from a bespoke model.
## Parts are returned per bone of the shared rig (Rig.BONES), in bone space;
## limb bones point down -Y in their rest pose, the character faces +Z and its
## left side is +X.

const BUILDS := {
	#            hip_h  torso  sh     hip_w  girth  head   ua     fa     depth
	"average": [0.9, 0.5, 0.19, 0.1, 1.0, 1.0, 0.29, 0.26, 0.12],
	"heavy": [0.86, 0.54, 0.22, 0.12, 1.3, 1.06, 0.29, 0.26, 0.15],
	"slim": [0.92, 0.48, 0.175, 0.095, 0.86, 0.97, 0.29, 0.26, 0.105],
	"dwarf": [0.5, 0.47, 0.22, 0.12, 1.32, 1.1, 0.22, 0.2, 0.15],
	"orc": [0.98, 0.58, 0.26, 0.13, 1.3, 1.12, 0.33, 0.3, 0.15],
	"halfling": [0.44, 0.34, 0.13, 0.08, 0.95, 0.94, 0.17, 0.15, 0.1],
}


static func dims(look: Dictionary) -> Dictionary:
	var b: Array = BUILDS.get(look.get("build", "average"), BUILDS["average"])
	var d := {"hip_h": b[0], "torso": b[1], "sh": b[2], "hip_w": b[3], "g": b[4], "hs": b[5], "ua": b[6], "fa": b[7], "depth": b[8],
		"build": look.get("build", "average")}
	if look.get("female", false):
		d["sh"] *= 0.9
		d["hip_w"] *= 1.12
		d["g"] *= 0.92
		d["hip_h"] *= 0.97
		d["torso"] *= 0.96
		d["depth"] *= 0.94
		d["ua"] *= 0.96
		d["fa"] *= 0.96
	d["hs"] *= 1.1   # slightly heroic heads: faces read from the elevated camera
	d["th"] = (d["hip_h"] - 0.105) * 0.52
	d["shin"] = (d["hip_h"] - 0.105) * 0.48
	d["height"] = d["hip_h"] + 0.04 + d["torso"] + 0.06 + 0.25 * d["hs"]
	return d


## bone -> [parent, offset] for the shared rig.
static func bone_tree(d: Dictionary) -> Dictionary:
	var t: float = d["torso"]
	return {
		"hips": ["", Vector3(0, d["hip_h"], 0)],
		"spine": ["hips", Vector3(0, 0.04, 0)],
		"head": ["spine", Vector3(0, t + 0.06, 0.0)],
		"cape": ["spine", Vector3(0, t - 0.03, -d["depth"] - 0.02)],
		"ua_l": ["spine", Vector3(d["sh"], t - 0.07, 0)],
		"fa_l": ["ua_l", Vector3(0, -d["ua"], 0)],
		"hand_l": ["fa_l", Vector3(0, -d["fa"], 0)],
		"ua_r": ["spine", Vector3(-d["sh"], t - 0.07, 0)],
		"fa_r": ["ua_r", Vector3(0, -d["ua"], 0)],
		"hand_r": ["fa_r", Vector3(0, -d["fa"], 0)],
		"th_l": ["hips", Vector3(d["hip_w"], -0.03, 0)],
		"sh_l": ["th_l", Vector3(0, -d["th"], 0)],
		"ft_l": ["sh_l", Vector3(0, -d["shin"], 0)],
		"th_r": ["hips", Vector3(-d["hip_w"], -0.03, 0)],
		"sh_r": ["th_r", Vector3(0, -d["th"], 0)],
		"ft_r": ["sh_r", Vector3(0, -d["shin"], 0)],
	}


## Character-space rest position of every bone (all rotations identity).
static func rest_bones(d: Dictionary) -> Dictionary:
	var tree := bone_tree(d)
	var out := {}
	for bone in tree:
		var p := Vector3.ZERO
		var b: String = bone
		while b != "":
			p += tree[b][1]
			b = tree[b][0]
		out[bone] = p
	return out


static func _dark(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


static func torso_parts(d: Dictionary, col, mat := "cloth") -> Array:
	var g: float = d["g"]
	var t: float = d["torso"]
	var sh: float = d["sh"]
	var dp: float = d["depth"]
	var o := []
	o.append(P.ell(Vector3(sh * 0.92, t * 0.34, dp), Vector3(0, t * 0.64, 0), mat, col))
	o.append(P.ell(Vector3(sh * 0.72 * clampf(g, 0.9, 1.2), t * 0.32, dp * 0.92), Vector3(0, t * 0.3, 0.0), mat, col))
	if d["build"] in ["heavy", "dwarf", "orc"]:
		o.append(P.ell(Vector3(sh * 0.7, t * 0.26, dp * 0.95), Vector3(0, t * 0.28, dp * 0.25), mat, col))
	return o


## Body parts per bone for a look. Clothing colours: shirt from the look,
## trousers and boots from a muted palette keyed on the character.
static func parts(look: Dictionary, d: Dictionary) -> Dictionary:
	var g: float = d["g"]
	var hs: float = d["hs"]
	var t: float = d["torso"]
	var skin := Color(look.get("skin", "#d9a87e"))
	var shirt := Color(look.get("shirt", "#7a6a50"))
	var hair_c := Color(look.get("hair_col", "#4a3020"))
	var beard_c := Color(look.get("beard_col", look.get("hair_col", "#4a3020")) if look.get("beard_col") != null else look.get("hair_col", "#4a3020"))
	# trousers: a dark, muted counterpoint to the shirt so figures never read monochrome
	var trousers := Color("#3a3026").lerp(shirt.darkened(0.45), 0.3)
	var boots := Color("#3e2a1a")
	var o := {}
	for bone in bone_tree(d):
		o[bone] = []
	# torso, neck, pelvis
	o["spine"].append_array(torso_parts(d, shirt))
	if look.get("female", false):
		for sx in [-1.0, 1.0]:
			o["spine"].append(P.ell(Vector3(0.055, 0.05, 0.05) * g, Vector3(sx * d["sh"] * 0.35, t * 0.66, d["depth"] * 0.72), "cloth", shirt))
	o["spine"].append(P.limb(Vector3(0, t - 0.04, -0.01), Vector3(0, t + 0.09, 0.0), 0.05 * sqrt(g), 0.045 * sqrt(g), "skin", skin))
	o["hips"].append(P.ell(Vector3(d["hip_w"] + 0.07 * g, 0.1, d["depth"] * 0.9), Vector3(0, -0.005, 0), "cloth", trousers))
	o["hips"].append(P.cyl(d["hip_w"] + 0.07 * g + 0.004, 0.05, Vector3(0, 0.02, 0), "leather", "#3a2616", Vector3.ZERO, -1.0, 20))
	o["hips"].append(P.box(Vector3(0.05, 0.045, 0.012), Vector3(0, 0.045, d["depth"] * 0.92 + 0.004), "brass", null, Vector3.ZERO, 0.004))
	# arms
	for s in ["l", "r"]:
		var ua: float = d["ua"]
		var fa: float = d["fa"]
		o["ua_" + s].append(P.sph(0.066 * g, Vector3(0, -0.01, 0), "cloth", shirt))
		o["ua_" + s].append(P.limb(Vector3(0, 0, 0), Vector3(0, -ua, 0), 0.056 * g, 0.046 * g, "cloth", shirt))
		o["fa_" + s].append(P.limb(Vector3(0, 0, 0), Vector3(0, -fa + 0.01, 0), 0.044 * g, 0.034 * g, "skin", skin))
		o["fa_" + s].append(P.torus(0.046 * g, 0.012, Vector3(0, -0.03, 0), "cloth", shirt))
		var sgn := 1.0 if s == "l" else -1.0
		o["hand_" + s].append(P.ell(Vector3(0.04, 0.054, 0.028) * hs * sqrt(g), Vector3(0, -0.045, 0.005), "skin", skin))
		o["hand_" + s].append(P.limb(Vector3(-sgn * 0.022, -0.02, 0.02), Vector3(-sgn * 0.034, -0.065, 0.038), 0.015, 0.012, "skin", skin))
	# legs and boots
	for s in ["l", "r"]:
		o["th_" + s].append(P.limb(Vector3(0, 0.0, 0), Vector3(0, -d["th"], 0), 0.072 * g, 0.056 * g, "cloth", trousers))
		o["sh_" + s].append(P.limb(Vector3(0, 0, 0), Vector3(0, -d["shin"] * 0.5, 0), 0.054 * g, 0.046 * g, "cloth", trousers))
		o["sh_" + s].append(P.cyl(0.052 * g, d["shin"] * 0.58, Vector3(0, -d["shin"] - 0.01, 0), "leather", boots, Vector3.ZERO, 0.058 * g, 14))
		o["sh_" + s].append(P.torus(0.058 * g, 0.012, Vector3(0, -d["shin"] * 0.44, 0), "leather", _dark(boots, 1.3)))
		o["ft_" + s].append(P.box(Vector3(0.1 * sqrt(g), 0.07, 0.23 * clampf(d["hip_h"] / 0.9, 0.7, 1.05)), Vector3(0, -0.04, 0.045), "leather", boots, Vector3.ZERO, 0.025))
		o["ft_" + s].append(P.box(Vector3(0.104 * sqrt(g), 0.02, 0.235 * clampf(d["hip_h"] / 0.9, 0.7, 1.05)), Vector3(0, -0.068, 0.045), "leather", "#1e140c", Vector3.ZERO, 0.006))
	o["head"].append_array(head_parts(look, d, skin, hair_c, beard_c))
	return o


static func head_parts(look: Dictionary, d: Dictionary, skin: Color, hair_c: Color, beard_c: Color) -> Array:
	var hs: float = d["hs"]
	var o := []
	var build: String = d["build"]
	var wide := 1.08 if build in ["heavy", "dwarf", "orc"] else 1.0
	o.append(P.ell(Vector3(0.102 * wide, 0.122, 0.112) * hs, Vector3(0, 0.125, 0) * hs, "skin", skin))
	o.append(P.ell(Vector3(0.084 * wide, 0.07, 0.09) * hs, Vector3(0, 0.06, 0.022) * hs, "skin", skin))
	# nose, ears, eyes, brows, mouth
	var nose := Vector3(0.019, 0.032, 0.026) * (1.25 if build in ["heavy", "dwarf"] else 1.0)
	if build == "orc":
		nose = Vector3(0.026, 0.022, 0.02)
	o.append(P.ell(nose * hs, Vector3(0, 0.1, 0.118) * hs, "skin", skin.lerp(Color("#c06050"), 0.12)))
	for sx in [-1.0, 1.0]:
		if "pointed_ears" in look.get("extras", []):
			o.append(P.limb(Vector3(sx * 0.098, 0.12, 0.0) * hs, Vector3(sx * 0.15, 0.19, -0.04) * hs, 0.022 * hs, 0.006, "skin", skin))
		else:
			o.append(P.ell(Vector3(0.016, 0.03, 0.022) * hs, Vector3(sx * 0.1 * wide, 0.12, 0.0) * hs, "skin", skin))
		if not ("eyepatch" in look.get("extras", []) and sx < 0.0):
			o.append(P.ell(Vector3(0.018, 0.022, 0.009) * hs, Vector3(sx * 0.041, 0.135, 0.104) * hs, "eye", "#1a1410"))
		o.append(P.box(Vector3(0.05, 0.017, 0.018) * hs, Vector3(sx * 0.042, 0.163, 0.106) * hs, "hair", beard_c if look.get("hair") == "bald_fringe" else hair_c, Vector3(0, 0, -sx * 9.0), 0.004))
	o.append(P.box(Vector3(0.036, 0.007, 0.012) * hs, Vector3(0, 0.058, 0.104) * hs, "skin", skin.darkened(0.35), Vector3.ZERO, 0.002))
	for ex in look.get("extras", []):
		match ex:
			"eyepatch":
				o.append(P.ell(Vector3(0.026, 0.024, 0.01) * hs, Vector3(-0.04, 0.136, 0.108) * hs, "leather", "#1e140c"))
				o.append(P.torus(0.108 * hs, 0.005, Vector3(0, 0.15, 0.0) * hs, "leather", "#1e140c", Vector3(0, 0, -16)))
			"scalp_scar":
				o.append(P.box(Vector3(0.008, 0.006, 0.07) * hs, Vector3(0.03, 0.245, 0.02) * hs, "skin", skin.darkened(0.25).lerp(Color("#a04040"), 0.3), Vector3(-20, 30, 0), 0.002))
			"tusks":
				for sx in [-1.0, 1.0]:
					o.append(P.cyl(0.011 * hs, 0.04 * hs, Vector3(sx * 0.034, 0.05, 0.1) * hs, "paper", "#ece4cc", Vector3(-10, 0, sx * 10), 0.002, 8))
	o.append_array(hair_parts(look.get("hair", "short"), hs, hair_c))
	o.append_array(beard_parts(look.get("beard", "none"), hs, beard_c, skin))
	return o


static func _cap(hs: float, c: Color, k := 1.0) -> Dictionary:
	return P.ell(Vector3(0.113, 0.1, 0.118) * hs * k, Vector3(0, 0.168, -0.018) * hs, "hair", c)


static func hair_parts(style: String, hs: float, c: Color) -> Array:
	var o := []
	match style:
		"bald_fringe":
			o.append(P.torus(0.096 * hs, 0.024 * hs, Vector3(0, 0.12, -0.008) * hs, "hair", c, Vector3(0, 168, 0), 205.0))
		"short":
			o.append(_cap(hs, c))
		"cropped":
			o.append(_cap(hs, c, 0.97))
		"braid":
			o.append(_cap(hs, c))
			for k in 7:
				o.append(P.sph(0.028 * hs * (1.0 - k * 0.06), Vector3(0, 0.1 - k * 0.045, -0.118 - k * 0.004) * hs, "hair", c))
			o.append(P.torus(0.018 * hs, 0.006, Vector3(0, -0.2, -0.14) * hs, "leather", "#5a2a1a"))
		"ponytail":
			o.append(_cap(hs, c))
			o.append(P.torus(0.022 * hs, 0.008, Vector3(0, 0.17, -0.118) * hs, "leather", "#3a2214", Vector3(70, 0, 0)))
			o.append(P.limb(Vector3(0, 0.17, -0.13) * hs, Vector3(0, -0.02, -0.17) * hs, 0.034 * hs, 0.014 * hs, "hair", c))
		"long":
			o.append(_cap(hs, c, 1.02))
			o.append(P.ell(Vector3(0.105, 0.16, 0.05) * hs, Vector3(0, 0.04, -0.085) * hs, "hair", c))
			for sx in [-1.0, 1.0]:
				o.append(P.limb(Vector3(sx * 0.09, 0.16, 0.02) * hs, Vector3(sx * 0.085, -0.02, -0.02) * hs, 0.03 * hs, 0.02 * hs, "hair", c))
		"curly":
			o.append(_cap(hs, c, 1.02))
			for k in 14:
				var a := TAU * float(k) / 14.0
				var up := 0.12 + 0.07 * float(k % 3)
				o.append(P.sph(0.036 * hs, Vector3(cos(a) * 0.1, up + 0.06, sin(a) * 0.1 - 0.02) * hs, "hair", c.lightened(0.05 * float(k % 2))))
		"mohawk":
			for k in 7:
				var a := deg_to_rad(-30.0 + k * 25.0)
				var r := 0.122
				o.append(P.box(Vector3(0.026, 0.06, 0.04) * hs, Vector3(0, 0.125 + cos(a) * r, sin(a) * r * -1.0 + 0.0) * hs, "hair", c, Vector3(rad_to_deg(a) * -1.0, 0, 0), 0.006))
		"bun":
			o.append(_cap(hs, c))
			o.append(P.sph(0.05 * hs, Vector3(0, 0.2, -0.1) * hs, "hair", c))
	return o


static func beard_parts(style: String, hs: float, c: Color, skin: Color) -> Array:
	var o := []
	var mous := P.ell(Vector3(0.05, 0.016, 0.022) * hs, Vector3(0, 0.074, 0.108) * hs, "hair", c)
	match style:
		"stubble":
			o.append(P.ell(Vector3(0.087, 0.062, 0.092) * hs, Vector3(0, 0.052, 0.024) * hs, "skin", skin.lerp(c, 0.35).darkened(0.1)))
		"short":
			o.append(P.ell(Vector3(0.09, 0.07, 0.095) * hs, Vector3(0, 0.045, 0.03) * hs, "hair", c))
			o.append(mous)
		"long":
			o.append(P.ell(Vector3(0.092, 0.075, 0.097) * hs, Vector3(0, 0.045, 0.03) * hs, "hair", c))
			o.append(P.ell(Vector3(0.075, 0.13, 0.055) * hs, Vector3(0, -0.04, 0.075) * hs, "hair", c, Vector3(-10, 0, 0)))
			o.append(mous)
		"braided":
			o.append(P.ell(Vector3(0.092, 0.075, 0.097) * hs, Vector3(0, 0.045, 0.03) * hs, "hair", c))
			o.append(mous)
			for sx in [-1.0, 1.0]:
				for k in 5:
					o.append(P.sph(0.024 * hs, Vector3(sx * 0.03, 0.0 - k * 0.04, 0.095 + k * 0.006) * hs, "hair", c))
				o.append(P.cyl(0.02 * hs, 0.03 * hs, Vector3(sx * 0.03, -0.2, 0.12) * hs, "brass", null, Vector3.ZERO, -1.0, 10))
	return o
