class_name VillageData
extends RefCounted
## Pilot 002 shared data: one description of the village section that the
## presentation layer builds from. Like DemoData (Pilot 001) it knows nothing
## about meshes. The blacksmith workshop is Pilot 001's workshop, unchanged,
## standing at the origin; the village is built around it.
##
## Coordinates: metres, ground at y = 0. Buildings: pos = floor centre,
## rot = yaw in degrees of the building's front (door side), 0 = facing +Z.

const BLOCK := Rect2(-23.0, -15.0, 46.0, 44.0)   # the diorama block (x, z)
const CENTRE := Vector3(0.0, 0.0, 7.0)

## Building specs (Buildings.build) + presentation info.
static func buildings() -> Array:
	return [
		{"id": "smithy", "name": "The Ember & Ash Smithy", "kind": "workshop", "pos": Vector3(0, 0, 0), "rot": 0.0,
			"spec": {"w": 10.0, "d": 8.0, "h": 3.4, "roof": "slate", "pitch": 36.0, "chimney": -2.6, "chimney_z": -3.55, "seed": 11,
				"plaster": "#c2b496", "timber": "#3e2a1c", "door_open": true,
				"walls": {"back": {"windows": [2.1]}, "left": {"windows": [-0.9]}, "right": {"windows": [-0.4]}, "front": {"windows": [2.6], "door": -1.6}}},
			"blurb": "Brannoc Ironhand's forge. Adventurers come to buy, haggle and have their gear mended."},
		{"id": "tavern", "name": "The Banked Coals", "kind": "tavern", "pos": Vector3(-13.5, 0, 4.0), "rot": 90.0,
			"spec": {"w": 9.0, "d": 7.0, "h": 3.4, "roof": "thatch", "chimney": 2.6, "seed": 21,
				"plaster": "#bcae90", "timber": "#3a281c",
				"walls": {"front": {"windows": [-2.8, 2.6], "door": -0.2}, "back": {"windows": [2.0]}, "left": {"windows": [0.0]}, "right": {"windows": [-1.2]}}},
			"blurb": "The village tavern. Warm, loud, and where every rumour starts."},
		{"id": "miller", "name": "Miller's Cottage", "kind": "house", "pos": Vector3(13.0, 0, 2.0), "rot": -90.0,
			"spec": {"w": 7.0, "d": 5.0, "h": 3.0, "roof": "thatch", "chimney": -1.8, "seed": 31, "plaster": "#c6b898",
				"walls": {"front": {"windows": [1.6], "door": -1.2}, "left": {"windows": [0.0]}, "back": {"windows": [-1.5]}}},
			"blurb": "Home of the miller's family."},
		{"id": "weaver", "name": "Weaver's House", "kind": "house", "pos": Vector3(13.0, 0, 19.5), "rot": 180.0,
			"spec": {"w": 6.5, "d": 5.0, "h": 3.0, "roof": "shingle", "chimney": 1.6, "seed": 41, "plaster": "#b8ab8e", "timber": "#4a3424",
				"walls": {"front": {"windows": [1.5], "door": -1.0}, "right": {"windows": [0.0]}, "back": {"windows": [0.8]}}},
			"blurb": "A weaver and her apprentice."},
		{"id": "reeve", "name": "Reeve's House", "kind": "house", "pos": Vector3(-1.5, 0, 20.5), "rot": 180.0,
			"spec": {"w": 7.5, "d": 5.5, "h": 3.2, "roof": "slate", "chimney": -2.2, "seed": 51, "plaster": "#c8bc9e",
				"walls": {"front": {"windows": [-2.2, 2.2], "door": 0.0}, "left": {"windows": [0.5]}, "right": {"windows": [0.5]}, "back": {"windows": [-1.0, 1.5]}}},
			"blurb": "The reeve keeps the tallies of the village."},
		{"id": "chandler", "name": "Chandler's Cottage", "kind": "house", "pos": Vector3(-14.0, 0, 19.5), "rot": 180.0,
			"spec": {"w": 6.0, "d": 5.0, "h": 3.0, "roof": "thatch", "chimney": 1.5, "seed": 61, "plaster": "#bfb194",
				"walls": {"front": {"windows": [1.4], "door": -1.0}, "left": {"windows": [0.0]}}},
			"blurb": "Candles, tallow and lamp oil."},
		{"id": "barn", "name": "Storehouse", "kind": "house", "pos": Vector3(-15.0, 0, -8.0), "rot": 90.0,
			"spec": {"w": 6.5, "d": 4.8, "h": 3.0, "roof": "thatch", "seed": 71, "plaster": "#a89c82", "lit": false,
				"walls": {"front": {"door": 0.0}, "back": {"windows": [0.0]}}},
			"blurb": "Grain and winter stores."},
		{"id": "cooper", "name": "Cooper's House", "kind": "house", "pos": Vector3(14.0, 0, -9.0), "rot": -90.0,
			"spec": {"w": 6.0, "d": 5.0, "h": 3.0, "roof": "shingle", "chimney": 1.4, "seed": 81, "plaster": "#c4b698",
				"walls": {"front": {"windows": [1.4], "door": -1.0}, "back": {"windows": [0.0]}}},
			"blurb": "Barrels for the smithy, the tavern and the mill."},
	]


## Outdoor props: VillageProps types (fall back to Props).
static func props() -> Array:
	var L := []
	# plaza
	L.append({"type": "well", "pos": Vector3(3.0, 0, 12.6)})
	L.append({"type": "market_stall", "pos": Vector3(-4.6, 0, 14.6), "rot": 10.0, "params": {"seed": 1, "goods": "produce", "cloth": "#6e2a22"}})
	L.append({"type": "market_stall", "pos": Vector3(8.0, 0, 14.4), "rot": -25.0, "params": {"seed": 2, "goods": "pots", "cloth": "#3e4a5a"}})
	L.append({"type": "market_stall", "pos": Vector3(1.6, 0, 16.6), "rot": 180.0, "params": {"seed": 3, "goods": "cloth", "cloth": "#6a5a2e"}})
	L.append({"type": "bench", "pos": Vector3(5.6, 0, 10.6), "rot": -60.0})
	L.append({"type": "bench", "pos": Vector3(0.2, 0, 13.0), "rot": 75.0})
	L.append({"type": "noticeboard", "pos": Vector3(-3.6, 0, 8.6), "rot": 20.0})
	L.append({"type": "cart", "pos": Vector3(-8.0, 0, 11.6), "rot": 60.0})
	L.append({"type": "trough", "pos": Vector3(-8.2, 0, 7.6), "rot": 90.0})
	L.append({"type": "signpost", "pos": Vector3(-20.0, 0, 13.4), "rot": 90.0})
	L.append({"type": "signpost", "pos": Vector3(20.0, 0, 9.0), "rot": -90.0, "params": {"seed": 2}})
	# lamp posts (lit at night)
	for p in [Vector3(5.2, 0, 8.4), Vector3(-6.2, 0, 13.2), Vector3(9.6, 0, 16.2), Vector3(-9.8, 0, 17.0), Vector3(8.4, 0, 3.6), Vector3(-8.8, 0, -1.0)]:
		L.append({"type": "street_lamp", "pos": p, "rot": 0.0, "lamp": true})
	# around the buildings
	L.append({"type": "barrel", "pos": Vector3(-8.9, 0, 1.4), "params": {"seed": 3}})
	L.append({"type": "barrel", "pos": Vector3(-8.7, 0, 2.2), "params": {"seed": 4}})
	L.append({"type": "crate", "pos": Vector3(-8.9, 0, 6.3), "rot": 12.0, "params": {"seed": 5}})
	L.append({"type": "woodpile", "pos": Vector3(9.3, 0, -1.2), "rot": 90.0})
	L.append({"type": "woodpile", "pos": Vector3(-18.8, 0, 6.5), "rot": 0.0, "params": {"seed": 2}})
	L.append({"type": "barrel", "pos": Vector3(10.6, 0, -9.0), "params": {"seed": 6}})
	L.append({"type": "barrel", "pos": Vector3(10.4, 0, -8.2), "params": {"seed": 7}})
	L.append({"type": "barrel", "pos": Vector3(10.8, 0, -7.4), "params": {"seed": 12}})
	L.append({"type": "haystack", "pos": Vector3(-19.5, 0, -11.5)})
	L.append({"type": "haystack", "pos": Vector3(-11.0, 0, -12.6), "params": {"seed": 2}})
	L.append({"type": "cart", "pos": Vector3(-10.8, 0, -6.0), "rot": -20.0, "params": {"seed": 2}})
	L.append({"type": "trough", "pos": Vector3(6.2, 0, 5.6), "rot": 0.0, "params": {"seed": 2}})
	# gardens and fences behind the northern houses
	L.append({"type": "garden", "pos": Vector3(13.0, 0, 25.4), "params": {"w": 5.0, "d": 3.0}})
	L.append({"type": "garden", "pos": Vector3(-1.5, 0, 26.0), "params": {"w": 6.0, "d": 3.2, "seed": 2}})
	L.append({"type": "garden", "pos": Vector3(-14.0, 0, 25.2), "params": {"w": 4.5, "d": 2.8, "seed": 3}})
	for f in [[Vector3(13.0, 0, 27.3), 0.0, 6.0], [Vector3(10.4, 0, 25.4), 90.0, 4.0], [Vector3(15.6, 0, 25.4), 90.0, 4.0],
			[Vector3(-1.5, 0, 28.0), 0.0, 7.0], [Vector3(-14.0, 0, 27.0), 0.0, 5.5], [Vector3(-16.8, 0, 25.2), 90.0, 3.6],
			[Vector3(17.5, 0, -4.0), 90.0, 8.0], [Vector3(-19.0, 0, -4.0), 90.0, 8.0]]:
		L.append({"type": "fence", "pos": f[0], "rot": f[1], "params": {"len": f[2], "seed": int(f[0].x * 3.0)}})
	# trees and bushes round the edge
	var trees := [[-20.5, -12.5, "tree"], [-21.0, -1.5, "tree_pine"], [-21.0, 8.0, "tree"], [-20.5, 25.5, "tree_pine"], [-8.0, 27.0, "tree"],
		[5.5, 27.2, "tree"], [20.0, 26.0, "tree_pine"], [20.5, 15.5, "tree"], [20.5, -1.0, "tree_pine"], [20.0, -12.5, "tree"],
		[7.0, -12.8, "tree_pine"], [-5.0, -12.6, "tree"], [-21.0, 19.0, "tree"], [8.8, 24.0, "tree_pine"], [-7.5, -8.5, "tree"],
		[6.5, -6.6, "tree"]]
	var i := 0
	for t in trees:
		i += 1
		L.append({"type": t[2], "pos": Vector3(t[0], 0, t[1]), "rot": float(i * 47 % 360), "params": {"seed": i}})
	for b in [[-17.0, 12.0], [17.5, 6.5], [-6.0, 24.5], [6.5, 21.5], [17.0, 14.0], [-11.5, 22.5], [3.0, -8.0], [-3.0, -9.5], [16.5, -13.0]]:
		i += 1
		L.append({"type": "bush", "pos": Vector3(b[0], 0, b[1]), "rot": float(i * 31 % 360), "params": {"seed": i}})
	return L


## Interior furniture per building kind (building-local coordinates).
## The smithy uses Pilot 001's workshop layout instead.
static func interior(b: Dictionary) -> Array:
	var spec: Dictionary = b["spec"]
	var w: float = spec["w"]
	var d: float = spec["d"]
	var seed: int = spec.get("seed", 1)
	var L := []
	match b["kind"]:
		"tavern":
			L.append({"type": "bar", "pos": Vector3(0.0, 0, -d * 0.5 + 1.2), "rot": 0.0})
			L.append({"type": "hearth", "pos": Vector3(w * 0.5 - 0.4, 0, 0.6), "rot": -90.0})
			L.append({"type": "dining_table", "pos": Vector3(-2.4, 0, 1.0), "rot": 8.0, "params": {"seed": 1}})
			L.append({"type": "dining_table", "pos": Vector3(1.0, 0, 1.6), "rot": -6.0, "params": {"seed": 2}})
			L.append({"type": "dining_table", "pos": Vector3(-2.2, 0, -1.0), "rot": 90.0, "params": {"seed": 3}})
			L.append({"type": "barrel", "pos": Vector3(-w * 0.5 + 0.5, 0, -d * 0.5 + 0.5), "params": {"seed": 31}})
			L.append({"type": "barrel", "pos": Vector3(-w * 0.5 + 1.2, 0, -d * 0.5 + 0.5), "params": {"seed": 32}})
			L.append({"type": "lantern_hanging", "pos": Vector3(-1.5, h_of(spec) - 0.1, 0.5)})
			L.append({"type": "lantern_hanging", "pos": Vector3(1.8, h_of(spec) - 0.1, 0.0)})
			L.append({"type": "relic_stand", "pos": Vector3(-w * 0.5 + 0.5, 0, 2.6), "rot": 90.0, "params": {"item": "sword_frostbite"}, "relic": "sword_frostbite"})
		_:
			L.append({"type": "hearth", "pos": Vector3(-w * 0.5 + 0.4, 0, -0.4), "rot": 90.0, "params": {"seed": seed}})
			L.append({"type": "bed", "pos": Vector3(w * 0.5 - 0.65, 0, -d * 0.5 + 1.1), "rot": 0.0, "params": {"seed": seed}})
			if w > 6.4:
				L.append({"type": "bed", "pos": Vector3(w * 0.5 - 1.85, 0, -d * 0.5 + 1.1), "rot": 0.0, "params": {"seed": seed + 1}})
			L.append({"type": "dining_table", "pos": Vector3(0.0, 0, 0.6), "rot": 90.0, "params": {"seed": seed}})
			L.append({"type": "chest", "pos": Vector3(w * 0.5 - 0.6, 0, d * 0.5 - 0.5), "rot": 180.0, "params": {"seed": seed}})
			L.append({"type": "wall_shelf", "pos": Vector3(-0.8, 1.7, -d * 0.5 + 0.1), "rot": 0.0})
			L.append({"type": "barrel", "pos": Vector3(-w * 0.5 + 0.45, 0, d * 0.5 - 0.5), "params": {"seed": seed}})
			L.append({"type": "sacks", "pos": Vector3(-w * 0.5 + 1.3, 0, d * 0.5 - 0.45), "rot": 10.0})
			L.append({"type": "rug", "pos": Vector3(0.6, 0, 0.6), "rot": 90.0})
	return L


static func h_of(spec: Dictionary) -> float:
	return spec.get("h", 3.0)


## Where people stand inside a building (local), with what they do.
static func interior_spots(b: Dictionary) -> Array:
	var spec: Dictionary = b["spec"]
	var w: float = spec["w"]
	var d: float = spec["d"]
	match b["kind"]:
		"tavern":
			return [
				{"pos": Vector3(0.0, 0, -d * 0.5 + 0.55), "face": Vector3(0, 1, 2), "anim": "idle"},     # behind the bar
				{"pos": Vector3(-1.0, 0, -d * 0.5 + 1.95), "face": Vector3(-1, 1, -3), "anim": "talk"},
				{"pos": Vector3(0.8, 0, -d * 0.5 + 1.95), "face": Vector3(0.8, 1, -3), "anim": "talk"},
				{"pos": Vector3(-2.4, 0, 1.75), "face": Vector3(-2.4, 1, 1.0), "anim": "talk"},
				{"pos": Vector3(-1.6, 0, 1.0), "face": Vector3(-2.4, 1, 1.0), "anim": "idle"},
				{"pos": Vector3(1.0, 0, 2.4), "face": Vector3(1.0, 1, 1.6), "anim": "talk"},
				{"pos": Vector3(1.9, 0, 1.6), "face": Vector3(1.0, 1, 1.6), "anim": "watch"},
				{"pos": Vector3(2.6, 0, 0.4), "face": Vector3(w * 0.5, 1, 0.6), "anim": "watch"},
			]
	return [
		{"pos": Vector3(-w * 0.5 + 1.2, 0, -0.4), "face": Vector3(-w * 0.5, 0.6, -0.4), "anim": "heat"},
		{"pos": Vector3(0.0, 0, 1.4), "face": Vector3(0, 0.8, 0.6), "anim": "talk"},
		{"pos": Vector3(1.0, 0, -0.4), "face": Vector3(0, 0.8, 0.6), "anim": "idle"},
	]


## Pilot 002 loadout changes for the workshop cast, so every element of magic
## is on show (presentation only).
const CAST_KIT := {
	"sigrun": {"main": "sword_frostbite"},
	"varn": {"main": "axe_cinder"},
	"borin": {"main": "hammer_storm"},
	"pip": {"main": "dagger_venom"},
}

## Relic stands in the smithy (local = world: the smithy is at the origin).
const SMITHY_RELICS := [
	{"pos": Vector3(0.2, 0, 3.6), "rot": 180.0, "item": "mace_dawn"},
	{"pos": Vector3(4.62, 0, -1.5), "rot": -90.0, "item": "blade_hollow"},
]
