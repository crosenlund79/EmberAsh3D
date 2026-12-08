class_name TownCast
extends RefCounted
## Operation 003 DEMO DATA: who the town demo puts on stage. Everything here
## is temporary demonstration content, kept apart from the world model
## (TownWorld) and the presentation (TownPeople):
##   - the protagonist's two looks (Brannoc Ironhand and the Necro-smith);
##   - a small pool of townsfolk looks, reused across the town so the cost of
##     baking characters stays bounded (every distinct look + kit is baked
##     once and cached);
##   - the Underforge's servants and the bound captives;
##   - the inner-voice lines of the text demo.
## Names of the protagonist come from the constitution; everyone else is a
## placeholder. Backstories are deliberately not written (brief: "Do not
## finalize their backstories").

const BRANNOC := {"build": "heavy", "female": false, "skin": "#d9a87e", "hair": "bald_fringe", "hair_col": "#a8a094",
	"beard": "braided", "beard_col": "#c8c2b4", "shirt": "#a89270"}
const NECRO := {"form": "necro", "build": "heavy", "female": false}

## Townsfolk: autumn wool, linen and leather; a few richer cloths.
const SKINS := ["#e8c0a0", "#d9a884", "#c8946e", "#b8805e", "#e4bc96", "#9a6a4a", "#ecc8a6", "#7a5236"]
const HAIR_COLS := ["#3a2a1e", "#6a4426", "#2e2018", "#a86a34", "#8a7a6a", "#c8c4bc", "#4a3428", "#1e1814", "#b89058"]
const SHIRTS := ["#7a4a3a", "#4e5a6a", "#6a5e44", "#5e3a2e", "#6a7a4a", "#7a6a3a", "#5a4a6a", "#8a5a2e", "#4a5a3a", "#6e3e30"]
const FINE := ["#5a1e2e", "#2e3a5a", "#3e2a4a", "#1e3a32", "#6a3a1e"]
const CLOAKS := ["#3a3e48", "#5a5446", "#3e2a22", "#6a5030", "#2e2c3e", "#4a3a22"]


## A deterministic pool of ordinary looks: [{look, loadout}].
static func pool(n := 18) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3003
	var builds := ["average", "average", "slim", "heavy", "average", "slim", "halfling", "dwarf"]
	var out := []
	for i in n:
		var female := i % 2 == 1
		var b: String = builds[i % builds.size()]
		if b == "dwarf" and female:
			b = "heavy"
		var hair: String
		if female:
			hair = ["long", "braid", "bun", "ponytail", "curly"][rng.randi_range(0, 4)]
		else:
			hair = ["short", "cropped", "curly", "bald_fringe", "long", "short"][rng.randi_range(0, 5)]
		var look := {"build": b, "female": female, "skin": SKINS[rng.randi_range(0, SKINS.size() - 1)], "hair": hair,
			"hair_col": HAIR_COLS[rng.randi_range(0, HAIR_COLS.size() - 1)],
			"beard": "none" if female else ["none", "short", "stubble", "long", "braided", "none"][rng.randi_range(0, 5)],
			"shirt": SHIRTS[i % SHIRTS.size()]}
		if b == "dwarf":
			look["beard"] = "braided"
		var lo := {"armour": ["tunic_linen", "tunic_linen", "jerkin_leather", "gambeson", "apron_smith", "tunic_linen"][rng.randi_range(0, 5)]}
		if rng.randf() < 0.3:
			look["cloak"] = CLOAKS[rng.randi_range(0, CLOAKS.size() - 1)]
			lo["cloak"] = "cloak"
		if rng.randf() < 0.25:
			lo["head"] = "hood_wool" if rng.randf() < 0.6 else "hood_leather"
		out.append({"look": look, "loadout": lo})
	return out


## Richer dress (the Velvet Lantern, the card house's private room, the chapel).
static func fine_pool(n := 6) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3004
	var out := []
	for i in n:
		var female := i % 3 != 2
		var look := {"build": "slim" if female else "average", "female": female, "skin": SKINS[rng.randi_range(0, 4)],
			"hair": ["long", "bun", "braid"][i % 3] if female else "short", "hair_col": HAIR_COLS[rng.randi_range(0, HAIR_COLS.size() - 1)],
			"beard": "none" if female else "short", "shirt": FINE[i % FINE.size()], "cloak": FINE[(i + 2) % FINE.size()]}
		out.append({"look": look, "loadout": {"armour": "robe_scholar" if female else "gambeson", "cloak": "cloak"}})
	return out


static func skeleton(i: int) -> Dictionary:
	return {"form": "skeleton", "build": ["average", "slim", "heavy"][i % 3], "female": false, "rag": ["#3a3226", "#2e2a24", "#40362a"][i % 3],
		"apron": i % 2 == 0}


static func captive(i: int) -> Dictionary:
	var looks := [
		{"build": "average", "female": false, "skin": "#c8946e", "hair": "short", "hair_col": "#3a2a1e", "beard": "stubble", "shirt": "#4a4238"},
		{"build": "slim", "female": true, "skin": "#e4bc96", "hair": "long", "hair_col": "#6a4426", "beard": "none", "shirt": "#5a4e40"},
		{"build": "heavy", "female": false, "skin": "#9a6a4a", "hair": "cropped", "hair_col": "#1e1814", "beard": "short", "shirt": "#3e3a34"},
	]
	return looks[i % looks.size()]


## Bound in a cell: kneeling inside the binding circle, wrists to the floor
## ring, head bowed. A fixed pose (no animation, no prisoner behaviour).
static func bound_pose(dims: Dictionary, variant: int) -> Dictionary:
	var p := Anim.base()
	var hip: float = dims["hip_h"]
	p["_bob"] = -hip * 0.47
	p["hips"] = Vector3(0.1, 0, 0)
	p["spine"] = Vector3(0.32 + 0.05 * variant, 0.06 * (variant - 1), 0)
	p["head"] = Vector3(0.55, 0.15 * (variant - 1), 0.05)
	p["th_l"] = Vector3(-0.15, 0, 0.08)
	p["th_r"] = Vector3(-0.15, 0, -0.08)
	p["sh_l"] = Vector3(1.55, 0, 0)
	p["sh_r"] = Vector3(1.55, 0, 0)
	p["ft_l"] = Vector3(0.5, 0, 0)
	p["ft_r"] = Vector3(0.5, 0, 0)
	p["ua_l"] = Vector3(-0.55, 0, 0.05)
	p["ua_r"] = Vector3(-0.55, 0, -0.05)
	p["fa_l"] = Vector3(-0.5, 0, -0.35)
	p["fa_r"] = Vector3(-0.5, 0, 0.35)
	p["hand_l"] = Vector3(0.3, 0, 0)
	p["hand_r"] = Vector3(0.3, 0, 0)
	return p


## Spot tag -> how the context panel names an unnamed person there.
const TAG_NAMES := {
	"keeper": "Keeper", "customer": "A customer", "patron": "A patron", "musician": "A musician", "serving": "Serving staff",
	"guest": "A guest", "companion": "A companion of the house", "visitor": "A visitor", "player": "A card player",
	"onlooker": "An onlooker", "resident": "A resident", "worker": "A worker", "servant": "A servant", "smith": "The smith",
	"walker": "A passer-by", "stall": "A stallholder", "docker": "A docker", "carter": "A carter", "herder": "An animal handler",
}


## Inner voices (text demo, WORKING MODEL; no voice recordings, no paid audio).
## In human form Brannoc hears the necromancer; as the Necro-smith he hears
## Brannoc. How the two relate is an open decision (constitution v0.2, §3).
## Said when a private house is clicked (it cannot be entered): the brief's
## example line in human form, Brannoc's answer in undead form.
const VOICE_PRIVATE := {
	"human": "Commoners... utterly beneath my stature.",
	"necro": "That's somebody's home. We don't go in. Not like this.",
}
const VOICE_NECRO := [
	"Commoners... utterly beneath my stature.",
	"You smile at them, smith. I count them.",
	"That anvil is a child's toy. Below, there is real work.",
	"Your knees ache. Mine do not. Consider it.",
	"They call you kindly. How very small of them.",
	"The seal holds. For now, it holds.",
	"Horseshoes. Centuries of craft, and you make horseshoes.",
]
const VOICE_BRANNOC := [
	"Easy now. They're good folk, most of them.",
	"Mind the furnace, and leave the neighbours be.",
	"Bread at Pell's, then home. That's all a man needs.",
	"I shod three horses this morning. Honest work. Remember it.",
	"Don't you look at me like that. I've seen my own bones.",
	"Hilde's keeping a seat at the Wyvern. Don't make me late.",
	"Quiet down there. The whole lane can hear you thinking.",
]
