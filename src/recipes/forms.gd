class_name Forms
extends RefCounted
## Operation 003: bodies that are not ordinary living people, on the shared
## rig (same bones, same animation as Body):
##   "necro"     the Necro-smith: Brannoc's undead form, an ancient skeletal
##               necromancer in dark layered robes, restrained purple light in
##               the eye sockets and one sigil at the breast. No horns, no
##               spikes, no flames: old, patient, dangerous.
##   "skeleton"  a servant of the Underforge: bare bones and rags.
## A look with no "form" key is an ordinary body (Body.parts).
## Presentation only; what the forms are and can do is not decided here.

const BONE := "#cfc2a2"
const BONE_DK := "#a89878"
const ROBE := "#1c1820"
const ROBE_2 := "#2a2230"
const TRIM := "#4a2e5a"
const GLOW := "#b46cff"


static func parts(look: Dictionary, d: Dictionary) -> Dictionary:
	match look.get("form", ""):
		"necro":
			return necro(look, d)
		"skeleton":
			return skeleton(look, d)
	return Body.parts(look, d)


static func dims(look: Dictionary) -> Dictionary:
	var d := Body.dims(look)
	if look.get("form", "") in ["necro", "skeleton"]:
		d["g"] = d["g"] * 0.72
	return d


static func _bones(o: Dictionary, d: Dictionary, bone: String, bone_dk: String, eye: String, eye_mat: String) -> void:
	var t: float = d["torso"]
	var sh: float = d["sh"]
	var hs: float = d["hs"]
	# spine column and ribcage
	for k in 7:
		o["spine"].append(P.ell(Vector3(0.028, 0.026, 0.028), Vector3(0, 0.03 + k * t * 0.14, -d["depth"] * 0.55), "paper", bone))
	for k in 5:
		var y := t * (0.42 + k * 0.1)
		var r := sh * (0.62 + 0.18 * sin(float(k + 1) / 6.0 * PI))
		o["spine"].append(P.torus(r, 0.014, Vector3(0, y, -0.01), "paper", bone if k % 2 == 0 else bone_dk, Vector3(0, 0, 0), 280.0))
	o["spine"].append(P.box(Vector3(0.03, t * 0.34, 0.03), Vector3(0, t * 0.66, d["depth"] * 0.6), "paper", bone, Vector3.ZERO, 0.006))
	for sx in [-1.0, 1.0]:
		o["spine"].append(P.limb(Vector3(sx * 0.03, t * 0.92, d["depth"] * 0.4), Vector3(sx * sh * 0.95, t * 0.9, 0.0), 0.016, 0.014, "paper", bone))
	o["spine"].append(P.limb(Vector3(0, t - 0.04, -0.02), Vector3(0, t + 0.08, 0.0), 0.022, 0.02, "paper", bone_dk))
	# pelvis
	o["hips"].append(P.ell(Vector3(d["hip_w"] + 0.05, 0.07, 0.07), Vector3(0, 0.0, -0.01), "paper", bone))
	# limbs: paired thin bones, knobbed joints
	for s in ["l", "r"]:
		o["ua_" + s].append(P.sph(0.04, Vector3(0, -0.01, 0), "paper", bone))
		o["ua_" + s].append(P.limb(Vector3(0, -0.02, 0), Vector3(0, -d["ua"] + 0.02, 0), 0.02, 0.016, "paper", bone))
		o["fa_" + s].append(P.sph(0.03, Vector3(0, 0, 0), "paper", bone_dk))
		for dx in [-0.012, 0.012]:
			o["fa_" + s].append(P.limb(Vector3(dx, -0.02, 0), Vector3(dx * 1.4, -d["fa"] + 0.02, 0), 0.011, 0.009, "paper", bone))
		var sgn := 1.0 if s == "l" else -1.0
		o["hand_" + s].append(P.box(Vector3(0.05, 0.04, 0.025), Vector3(0, -0.025, 0.004), "paper", bone, Vector3.ZERO, 0.006))
		for f in 4:
			var fx := (f - 1.5) * 0.013
			o["hand_" + s].append(P.limb(Vector3(fx, -0.045, 0.006), Vector3(fx * 1.2, -0.1, 0.02 + f * 0.002), 0.006, 0.005, "paper", bone))
		o["hand_" + s].append(P.limb(Vector3(-sgn * 0.024, -0.03, 0.012), Vector3(-sgn * 0.04, -0.07, 0.035), 0.007, 0.006, "paper", bone))
		o["th_" + s].append(P.sph(0.04, Vector3(0, 0, 0), "paper", bone_dk))
		o["th_" + s].append(P.limb(Vector3(0, -0.02, 0), Vector3(0, -d["th"] + 0.02, 0), 0.024, 0.02, "paper", bone))
		o["sh_" + s].append(P.sph(0.034, Vector3(0, 0, 0.01), "paper", bone))
		for dx in [-0.012, 0.014]:
			o["sh_" + s].append(P.limb(Vector3(dx, -0.02, 0), Vector3(dx, -d["shin"] + 0.02, 0), 0.013, 0.011, "paper", bone))
		o["ft_" + s].append(P.box(Vector3(0.06, 0.03, 0.08), Vector3(0, -0.04, -0.01), "paper", bone, Vector3.ZERO, 0.008))
		for f in 4:
			o["ft_" + s].append(P.limb(Vector3((f - 1.5) * 0.014, -0.05, 0.03), Vector3((f - 1.5) * 0.018, -0.065, 0.13), 0.007, 0.006, "paper", bone))
	# skull
	var hd := o["head"] as Array
	hd.append(P.ell(Vector3(0.096, 0.112, 0.11) * hs, Vector3(0, 0.14, -0.006) * hs, "paper", bone))
	hd.append(P.ell(Vector3(0.07, 0.05, 0.07) * hs, Vector3(0, 0.07, 0.03) * hs, "paper", bone))
	for sx in [-1.0, 1.0]:
		hd.append(P.ell(Vector3(0.03, 0.028, 0.016) * hs, Vector3(sx * 0.04, 0.122, 0.096) * hs, "eye", "#0a0808"))
		hd.append(P.sph(0.017 * hs, Vector3(sx * 0.04, 0.122, 0.1) * hs, eye_mat, eye))
		hd.append(P.ell(Vector3(0.022, 0.016, 0.03) * hs, Vector3(sx * 0.07, 0.092, 0.07) * hs, "paper", bone))
	hd.append(P.ell(Vector3(0.014, 0.022, 0.01) * hs, Vector3(0, 0.088, 0.112) * hs, "eye", "#0a0808"))
	hd.append(P.ell(Vector3(0.06, 0.03, 0.06) * hs, Vector3(0, 0.03, 0.042) * hs, "paper", bone_dk))
	for k in 6:
		hd.append(P.box(Vector3(0.009, 0.014, 0.008) * hs, Vector3((k - 2.5) * 0.012, 0.055, 0.1) * hs, "paper", "#e6dcc0", Vector3.ZERO, 0.0))


## The Necro-smith.
static func necro(look: Dictionary, d: Dictionary) -> Dictionary:
	var o := {}
	for bone in Body.bone_tree(d):
		o[bone] = []
	_bones(o, d, look.get("bone", BONE), BONE_DK, GLOW, "rune")
	var t: float = d["torso"]
	var sh: float = d["sh"]
	var dp: float = d["depth"]
	var hs: float = d["hs"]
	var robe: String = look.get("robe", ROBE)
	# an open-fronted outer robe over the ribs: back, shoulders, high collar
	o["spine"].append(P.ell(Vector3(sh * 0.98, t * 0.4, dp * 0.7), Vector3(0, t * 0.6, -dp * 0.45), "cloth", robe))
	for sx in [-1.0, 1.0]:
		o["spine"].append(P.ell(Vector3(sh * 0.42, t * 0.42, dp * 0.6), Vector3(sx * sh * 0.62, t * 0.58, 0.0), "cloth", robe))
		o["spine"].append(P.box(Vector3(0.05, t * 0.9, 0.04), Vector3(sx * sh * 0.32, t * 0.5, dp * 0.62), "cloth", TRIM, Vector3(0, 0, sx * 6.0), 0.006))
		o["spine"].append(P.ell(Vector3(sh * 0.5, 0.06, 0.13), Vector3(sx * sh * 0.6, t * 0.95, -0.01), "cloth", ROBE_2))
	o["spine"].append(P.torus(0.1, 0.035, Vector3(0, t + 0.02, -0.02), "cloth", ROBE_2, Vector3(-10, 0, 0), 260.0))
	# the sigil at the breast, on a chain: the only bright thing about him
	o["spine"].append(P.torus(0.12, 0.006, Vector3(0, t * 0.82, 0.04), "brass", "#7a6a3a", Vector3(70, 0, 0), 180.0))
	o["spine"].append(P.cyl(0.032, 0.012, Vector3(0, t * 0.55, dp * 0.66), "brass", "#6a5a30", Vector3(90, 0, 0), -1.0, 8))
	o["spine"].append(P.sph(0.016, Vector3(0, t * 0.55, dp * 0.7), "rune", GLOW))
	# hood (down over the skull's crown) and a tarnished circlet
	o["head"].append(P.ell(Vector3(0.13, 0.135, 0.13) * hs, Vector3(0, 0.16, -0.04) * hs, "cloth", robe))
	o["head"].append(P.torus(0.12 * hs, 0.022 * hs, Vector3(0, 0.13, 0.02) * hs, "cloth", ROBE_2, Vector3(-75, 0, 0), 200.0))
	o["head"].append(P.torus(0.098 * hs, 0.007, Vector3(0, 0.19, 0.0) * hs, "brass", "#7a6a3a", Vector3(-8, 0, 0)))
	o["head"].append(P.sph(0.011 * hs, Vector3(0, 0.205, 0.1) * hs, "rune", "#8a4ad0"))
	# long robe: skirt from the hips, panels on the thighs, hem over the shins
	o["hips"].append(P.lathe([Vector2(0, 0.06), Vector2(d["hip_w"] + 0.09, 0.06), Vector2(d["hip_w"] + 0.14, -0.2), Vector2(0, -0.2)], Vector3.ZERO, "cloth", robe, Vector3.ZERO, 16))
	o["hips"].append(P.torus(d["hip_w"] + 0.07, 0.02, Vector3(0, 0.03, 0), "leather", "#2a1e18"))
	for s in ["l", "r"]:
		o["th_" + s].append(P.limb(Vector3(0, 0.0, 0), Vector3(0, -d["th"], 0), 0.1, 0.12, "cloth", robe))
		o["sh_" + s].append(P.limb(Vector3(0, 0.02, 0), Vector3(0, -d["shin"] * 0.72, -0.01), 0.125, 0.15, "cloth", robe))
		o["sh_" + s].append(P.torus(0.148, 0.012, Vector3(0, -d["shin"] * 0.72, -0.01), "cloth", TRIM))
		# wide sleeves, the bones showing past the cuff
		o["ua_" + s].append(P.limb(Vector3(0, 0.02, 0), Vector3(0, -d["ua"], 0), 0.07, 0.08, "cloth", robe))
		o["fa_" + s].append(P.limb(Vector3(0, 0.0, 0), Vector3(0, -d["fa"] * 0.6, 0.01), 0.085, 0.11, "cloth", robe))
		o["fa_" + s].append(P.torus(0.105, 0.012, Vector3(0, -d["fa"] * 0.6, 0.01), "cloth", TRIM, Vector3.ZERO))
	o["cape"].append(P.box(Vector3(sh * 2.0, t + d["hip_h"] * 0.92, 0.04), Vector3(0, -(t + d["hip_h"]) * 0.46 + 0.02, -0.02), "cloth", ROBE_2, Vector3.ZERO, 0.02))
	for k in 5:
		o["cape"].append(P.box(Vector3(sh * 0.36, 0.12, 0.045), Vector3(-sh * 0.8 + k * sh * 0.4, -(t + d["hip_h"] * 0.92) + 0.02 - float(k % 2) * 0.05, -0.02), "cloth", ROBE_2, Vector3(0, 0, (k - 2) * 7.0), 0.01))
	return o


## A plain undead servant: bones, a few rags, a faint glow.
static func skeleton(look: Dictionary, d: Dictionary) -> Dictionary:
	var o := {}
	for bone in Body.bone_tree(d):
		o[bone] = []
	_bones(o, d, look.get("bone", "#bfb294"), "#9a8a6c", "#7a4ab0", "rune")
	var rag: String = look.get("rag", "#3e3428")
	o["hips"].append(P.lathe([Vector2(0, 0.05), Vector2(d["hip_w"] + 0.06, 0.05), Vector2(d["hip_w"] + 0.1, -0.18), Vector2(0, -0.18)], Vector3.ZERO, "cloth", rag, Vector3.ZERO, 10))
	if look.get("apron", false):
		o["spine"].append(P.box(Vector3(d["sh"] * 1.3, d["torso"] * 0.7, 0.03), Vector3(0, d["torso"] * 0.42, d["depth"] * 0.7), "leather", "#3a2818", Vector3.ZERO, 0.01))
	o["spine"].append(P.limb(Vector3(d["sh"] * 0.8, d["torso"] * 0.9, 0.02), Vector3(-d["sh"] * 0.5, d["torso"] * 0.2, 0.04), 0.03, 0.03, "cloth", rag))
	return o
