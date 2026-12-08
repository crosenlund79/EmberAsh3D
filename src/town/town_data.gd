class_name TownData
extends RefCounted
## Operation 003: the market town, as data. The presentation layer (Town,
## District, TownBuilding) builds from this; nothing here knows about meshes.
##
## The town is shown as square district dioramas of one size (S x S metres),
## laid edge to edge on a grid. World coordinates: metres, x east, z south,
## street level y = 0. District (col, row) is centred on (col * S, row * S).
## Buildings: pos = footprint centre (world), rot = yaw of the door side
## (0 = facing +z), spec = TownBuildings spec. Interiors: per storey, a list of
## furniture (Furnishings types, building-local, storey floor at y = 0) and of
## spots where people stand (building-local) with what they do.
##
## WORKING MODEL (presentation only): names and roles of establishments come
## from the legacy game (DNDBlacksmith) where one existed; they have no
## gameplay function in this build. See docs/TOWN_INVENTORY.md.

const S := 48.0
const H0 := 3.0      # ground storey height (floor to next floor top)
const H1 := 2.8
const H2 := 2.6

const DISTRICTS := {
	"market": {"name": "Market Cross", "cell": Vector2i(0, 0),
		"sub": "The square, the shops and the chapel at the heart of the town",
		"audio": "market"},
	"lantern": {"name": "Lantern Row", "cell": Vector2i(1, 0),
		"sub": "Inns, card rooms and the houses that keep late hours",
		"audio": "tavern"},
	"ironhand": {"name": "Ironhand Lane", "cell": Vector2i(0, 1),
		"sub": "Craftsmen's quarter on the edge of the fields — Brannoc's smithy",
		"audio": "workshop"},
	"harbour": {"name": "The Harbour", "cell": Vector2i(1, 1),
		"sub": "Quays, warehouses, ships and the Hales' menagerie",
		"audio": "harbour"},
}
const ORDER := ["market", "lantern", "ironhand", "harbour"]


static func centre(did: String) -> Vector3:
	var c: Vector2i = DISTRICTS[did]["cell"]
	return Vector3(c.x * S, 0, c.y * S)


static func rect(did: String) -> Rect2:
	var c := centre(did)
	return Rect2(c.x - S * 0.5, c.z - S * 0.5, S, S)


static func district_at(p: Vector3) -> String:
	for did in ORDER:
		if rect(did).has_point(Vector2(p.x, p.z)):
			return did
	return ""


static func neighbour(did: String, dir: Vector2i) -> String:
	var c: Vector2i = DISTRICTS[did]["cell"] + dir
	for k in DISTRICTS:
		if DISTRICTS[k]["cell"] == c:
			return k
	return ""


## Roads: [from, to, half width, surface] in world XZ. They run off the edges
## of the dioramas: the town goes on beyond what is shown.
const ROADS := [
	[Vector2(-25, 2), Vector2(73, 2), 2.0, "cobble"],        # High Street
	[Vector2(-2, -25), Vector2(-2, 2), 1.4, "cobble"],       # North Road (to the upper town)
	[Vector2(4, 2), Vector2(4, 73), 1.5, "dirt"],           # Smith's Lane (to the fields)
	[Vector2(50, 2), Vector2(50, 58), 1.6, "cobble"],        # Harbour Road
	[Vector2(4, 46), Vector2(73, 46), 1.6, "dirt"],          # Quay Street / the back lane
	[Vector2(24, 52), Vector2(73, 52), 5.5, "planks"],       # the quay apron
]
const SQUARE := {"c": Vector2(-4, -7), "r": Vector2(9.5, 6.8)}
const POND := {"c": Vector2(-15, 29), "rx": 3.6, "rz": 2.5}
## The sea: everything south of the quay wall in the harbour district.
const SEA_Z := 58.5
const SEA_X := Vector2(24, 72)
## The hidden way in: under the thicket on the pond's north-west bank.
const HIDDEN_ENTRANCE := Vector3(-19.5, 0, 26.6)
const ROAD_NAMES := {
	"High Street": Vector3(-20, 0, 2), "North Road": Vector3(-2, 0, -21), "Smith's Lane": Vector3(4, 0, 70),
	"Harbour Road": Vector3(50, 0, 22), "Quay Street": Vector3(70, 0, 46),
}


static func is_sea(x: float, z: float) -> bool:
	return z > SEA_Z and x > SEA_X.x and x < SEA_X.y + 2.0


# --- buildings ------------------------------------------------------------------------

static func _st(h: float, style: String, walls: Dictionary, extra := {}) -> Dictionary:
	var s := {"h": h, "style": style, "walls": walls}
	s.merge(extra, true)
	return s


## Every building of the town. Accessible ones have "floors" (one entry per
## storey); the rest are private houses: exterior only.
static func buildings() -> Array:
	var L := []
	# ===== Market Cross ===============================================================
	L.append({"id": "pell", "district": "market", "name": "Pell's Provisions", "kind": "shop", "role": "Provisioner",
		"pos": Vector3(-17, 0, -7), "rot": 90.0, "keeper": "Pell",
		"blurb": "Flour, salt, lamp oil, rope and everything else a household runs out of. The Pells live above the shop.",
		"spec": {"w": 8.0, "d": 6.5, "roof": "shingle", "roof_col": "#6a4a32", "pitch": 44.0, "chimney": 2.6, "seed": 101, "jetty": 0.35,
			"plaster": "#d0c0a0", "timber": "#3e2a1c", "shutters": "#4a5a3a",
			"sign": {"x": 1.6, "icon": "barrel", "col": "#6a4a2a"}, "awning": {"x": -1.6, "w": 2.6, "col": "#6e5a2a"},
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [-1.6, 2.6], "door": 0.6, "open": true}, "back": {"windows": [1.5]}, "left": {"windows": [0.0]}}),
				_st(H1, "timber", {"front": {"windows": [-2.2, 0.6, 2.6]}, "back": {"windows": [-1.5, 1.5]}, "right": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Shop", "tpl": "shop", "goods": "provisions"}, {"name": "The Pells' rooms", "tpl": "home"}]})
	L.append({"id": "fennimore", "district": "market", "name": "Fennimore's Simples", "kind": "shop", "role": "Herbalist",
		"pos": Vector3(-10, 0, -18.5), "rot": 0.0, "keeper": "Maud Fennimore",
		"blurb": "Maud Fennimore's herbalist shop: drying bundles, jars of simples, salves and teas. She sleeps among the stock upstairs.",
		"spec": {"w": 7.0, "d": 5.6, "roof": "thatch", "roof_col": "#7a6640", "chimney": -2.2, "seed": 102, "jetty": 0.3,
			"plaster": "#c8bfa0", "timber": "#4a3424", "shutters": "#5a6a4a",
			"sign": {"x": -1.9, "icon": "leaf", "col": "#4a5a3a"},
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [-2.1, 2.2], "door": 0.4, "open": true}, "left": {"windows": [0.0]}, "right": {"windows": [-0.8]}}),
				_st(H1, "timber", {"front": {"windows": [-1.6, 1.6]}, "back": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Shop", "tpl": "herbalist"}, {"name": "Drying loft and bedroom", "tpl": "loft_herbs"}]})
	L.append({"id": "chapel", "district": "market", "name": "Chapel of the Dawn", "kind": "chapel", "role": "Chapel",
		"pos": Vector3(6, 0, -17.5), "rot": 0.0, "keeper": "Father Oswin",
		"blurb": "A plain stone chapel to the Dawn. Father Oswin keeps it open from first light.",
		"spec": {"w": 7.0, "d": 10.5, "roof": "slate", "roof_col": "#4e4c50", "pitch": 50.0, "seed": 103, "lit": true,
			"stone": "#8e8676",
			"storeys": [
				_st(5.0, "stone", {"front": {"windows": [], "door": 0.0, "door_w": 1.5, "open": true}, "left": {"windows": [-3.0, 0.0, 3.0]}, "right": {"windows": [-3.0, 0.0, 3.0]}, "back": {"windows": [0.0]}},
					{"sill": 1.6, "win_h": 2.3, "win_w": 0.8, "floor": "flags", "floor_col": "#8a8070"}),
			]},
		"floors": [{"name": "Nave", "tpl": "chapel"}]})
	L.append({"id": "pawn", "district": "market", "name": "The Three Brass Balls", "kind": "shop", "role": "Pawnbroker",
		"pos": Vector3(10, 0, -4), "rot": -90.0, "keeper": "Silas Quell",
		"blurb": "Silas Quell lends against anything and remembers everything. Three floors of other people's belongings.",
		"spec": {"w": 6.5, "d": 6.0, "roof": "slate", "roof_col": "#454348", "pitch": 48.0, "chimney": -2.0, "seed": 104, "jetty": 0.3,
			"plaster": "#bcb096", "timber": "#2e2018", "shutters": "#3a3030",
			"sign": {"x": 1.8, "icon": "balls", "col": "#2e2420"},
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [1.8], "door": -1.3}, "back": {"windows": [0.0]}, "left": {"windows": [0.0]}}),
				_st(H1, "timber", {"front": {"windows": [-1.4, 1.4]}, "right": {"windows": [0.0]}}),
				_st(H2, "timber", {"front": {"windows": [0.0]}, "back": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Shop", "tpl": "pawn"}, {"name": "Silas's rooms", "tpl": "home", "fine": true}, {"name": "Unredeemed pledges", "tpl": "storage"}]})
	L.append({"id": "chandlery", "district": "market", "name": "Wick & Tallow Chandlery", "kind": "shop", "role": "Chandler",
		"pos": Vector3(16, 0, -15), "rot": 0.0, "keeper": "the chandler",
		"blurb": "Tallow dips for the poor, beeswax for the chapel and the better houses. The smell of hot fat never leaves.",
		"spec": {"w": 6.5, "d": 5.6, "roof": "shingle", "roof_col": "#5e4436", "chimney": 2.0, "seed": 105,
			"plaster": "#c4b494", "timber": "#3e2a1c", "sign": {"x": -1.6, "icon": "candle", "col": "#5a3a2a"},
			"storeys": [_st(3.2, "timber", {"front": {"windows": [1.7], "door": -0.8, "open": true}, "left": {"windows": [0.0]}, "back": {"windows": [0.0]}})]},
		"floors": [{"name": "Workshop and shop", "tpl": "chandlery"}]})
	L.append({"id": "martha", "district": "market", "name": "Martha's Cottage", "kind": "home", "role": "Residence",
		"pos": Vector3(-15, 0, 13), "rot": 180.0, "keeper": "Martha",
		"blurb": "A widow's cottage on the High Street: one warm room, a garden of late cabbages, and a cat.",
		"spec": {"w": 6.5, "d": 5.5, "roof": "thatch", "roof_col": "#7a6844", "chimney": -2.0, "seed": 106, "plaster": "#cfc4a6",
			"storeys": [_st(3.0, "timber", {"front": {"windows": [1.6], "door": -1.0}, "left": {"windows": [0.0]}, "back": {"windows": [0.0]}})]},
		"floors": [{"name": "Cottage", "tpl": "cottage"}]})
	L.append(_house("house_m1", "market", Vector3(-6, 0, 14), 180.0, 6.0, 5.0, 2, 111, "shingle"))
	L.append(_house("house_m2", "market", Vector3(13, 0, 13.5), 180.0, 7.0, 5.5, 2, 112, "slate"))
	L.append(_house("house_m3", "market", Vector3(19.5, 0, -3), -90.0, 5.5, 5.0, 2, 113, "thatch"))
	L.append(_house("house_m4", "market", Vector3(-19.5, 0, -19), 0.0, 6.0, 5.0, 2, 114, "shingle"))
	# ===== Lantern Row ================================================================
	L.append({"id": "inn", "district": "lantern", "name": "The Tipsy Wyvern", "kind": "inn", "role": "Inn and tavern",
		"pos": Vector3(36, 0, -8), "rot": 0.0, "keeper": "Hilde Brask",
		"blurb": "Hilde Brask's inn: a loud taproom with a big hearth, honest food, and two floors of rooms for travellers.",
		"spec": {"w": 12.0, "d": 8.5, "roof": "shingle", "roof_col": "#6a4a32", "pitch": 42.0, "chimney": 4.6, "seed": 201, "jetty": 0.35,
			"plaster": "#d4c4a0", "timber": "#3a281c", "shutters": "#6a2a22",
			"sign": {"x": -3.6, "icon": "mug", "col": "#6a2a22", "y": 2.9},
			"storeys": [
				_st(3.1, "timber", {"front": {"windows": [-4.2, 1.4, 4.2], "door": -1.6, "door_w": 1.4, "open": true}, "back": {"windows": [-2.5, 2.5]}, "left": {"windows": [-1.4, 1.6]}, "right": {"windows": [0.0]}}),
				_st(H1, "timber", {"front": {"windows": [-4.4, -1.6, 1.6, 4.4]}, "back": {"windows": [-3.0, 0.0, 3.0]}, "left": {"windows": [0.0]}, "right": {"windows": [0.0]}}),
				_st(H2, "timber", {"front": {"windows": [-3.6, 0.0, 3.6]}, "back": {"windows": [-2.0, 2.0]}}),
			]},
		"floors": [{"name": "Taproom", "tpl": "taproom"}, {"name": "Guest rooms", "tpl": "guest_rooms", "fine": true}, {"name": "Garret rooms", "tpl": "guest_rooms"}]})
	L.append({"id": "barnaby", "district": "lantern", "name": "Barnaby's", "kind": "cards", "role": "Card house",
		"pos": Vector3(54.5, 0, -8), "rot": 0.0, "keeper": "Barnaby Quill",
		"blurb": "Barnaby Quill's card room. Tables, low lamps and a long memory for debts. (Future home of Ironfront.)",
		"spec": {"w": 8.0, "d": 7.0, "roof": "slate", "roof_col": "#48464c", "chimney": -2.6, "seed": 202,
			"plaster": "#a89a84", "timber": "#2a1e16", "shutters": "#2e3a2e",
			"sign": {"x": 2.0, "icon": "cards", "col": "#2a2420"},
			"storeys": [
				_st(H0, "stone", {"front": {"windows": [-2.4, 2.4], "door": 0.0, "door_col": "#2e3a2e"}, "left": {"windows": [0.0]}, "right": {"windows": [-1.0]}}, {"stone": "#7a7064"}),
				_st(H1, "timber", {"front": {"windows": [-2.4, 0.0, 2.4]}, "back": {"windows": [1.2]}}),
			]},
		"floors": [{"name": "Card room", "tpl": "card_room"}, {"name": "Private room and office", "tpl": "card_private"}]})
	L.append({"id": "velvet", "district": "lantern", "name": "The Velvet Lantern", "kind": "house_fine", "role": "Discreet house (nobles)",
		"pos": Vector3(64, 0, -14), "rot": 0.0, "keeper": "Madam Rosalind",
		"blurb": "A quiet stone townhouse behind a garden wall. Madam Rosalind receives gentlefolk by appointment; nothing about the door says why.",
		"spec": {"w": 9.0, "d": 8.0, "roof": "slate", "roof_col": "#3e3c44", "pitch": 46.0, "chimney": -3.0, "chimney_z": -2.0, "seed": 203,
			"plaster": "#d8cfc0", "timber": "#2a2020", "stone": "#9a9080", "shutters": "#24342c",
			"storeys": [
				_st(3.3, "stone", {"front": {"windows": [-2.8, 2.8], "door": 0.0, "door_w": 1.4, "door_col": "#2a1e1e"}, "left": {"windows": [-1.5, 1.5]}, "right": {"windows": [0.0]}, "back": {"windows": [-2.0, 2.0]}},
					{"stone": "#9a9080", "win_h": 1.6, "sill": 1.0, "floor": "flags", "floor_col": "#7a6e60"}),
				_st(3.0, "stone", {"front": {"windows": [-2.8, 0.0, 2.8]}, "left": {"windows": [0.0]}, "right": {"windows": [0.0]}, "back": {"windows": [-2.0, 2.0]}}, {"stone": "#a09686", "win_h": 1.5}),
				_st(H2, "timber", {"front": {"windows": [-2.2, 2.2]}, "back": {"windows": [0.0]}}, {"plaster": "#d8cfc0"}),
			]},
		"floors": [{"name": "Salon", "tpl": "salon_fine"}, {"name": "Private chambers", "tpl": "rooms_fine"}, {"name": "Madam's apartment", "tpl": "home", "fine": true}]})
	L.append({"id": "jory", "district": "lantern", "name": "Jory's Lodgings", "kind": "home", "role": "Residence",
		"pos": Vector3(40, 0, 13), "rot": 180.0, "keeper": "Jory",
		"blurb": "Jory the carter rents the upper floor; the ground floor is his landlady's kitchen.",
		"spec": {"w": 7.0, "d": 5.2, "roof": "shingle", "roof_col": "#5e4436", "chimney": 2.2, "seed": 204, "jetty": 0.3, "plaster": "#c8bc9c",
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [1.8], "door": -1.0}, "back": {"windows": [0.0]}}),
				_st(H1, "timber", {"front": {"windows": [-1.5, 1.5]}, "left": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Kitchen", "tpl": "kitchen"}, {"name": "Jory's room", "tpl": "home"}]})
	L.append(_house("house_l1", "lantern", Vector3(30, 0, 13), 180.0, 6.5, 5.5, 2, 211, "thatch"))
	L.append(_house("house_l2", "lantern", Vector3(58.5, 0, 13), 180.0, 6.5, 6.0, 2, 212, "slate"))
	L.append(_house("house_l3", "lantern", Vector3(67, 0, 13.5), 180.0, 6.0, 5.5, 3, 213, "shingle"))
	L.append(_house("house_l4", "lantern", Vector3(45, 0, -19.5), 0.0, 6.5, 5.0, 2, 214, "shingle"))
	L.append(_house("house_l5", "lantern", Vector3(27.5, 0, -19.5), 0.0, 5.5, 5.0, 2, 215, "thatch"))
	# ===== Ironhand Lane ==============================================================
	L.append({"id": "smithy", "district": "ironhand", "name": "Ironhand Forge", "kind": "smithy", "role": "Blacksmith",
		"pos": Vector3(-6, 0, 40), "rot": 90.0, "keeper": "Brannoc Ironhand",
		"blurb": "Brannoc Ironhand's smithy. A modest forge, an honest counter, and the smith's rooms upstairs.",
		"spec": {"w": 9.0, "d": 7.0, "roof": "slate", "roof_col": "#4a464a", "pitch": 38.0, "chimney": -2.6, "chimney_z": -2.0, "seed": 301,
			"plaster": "#c6b494", "timber": "#3a281a", "shutters": "#5a3a22",
			"sign": {"x": 2.6, "icon": "anvil", "col": "#4a3020"},
			"storeys": [
				_st(3.2, "timber", {"front": {"windows": [2.6], "door": -0.9, "door_w": 1.6, "open": true}, "back": {"windows": [2.8], "sealed": 0.9}, "left": {"windows": [0.0]}, "right": {"windows": [-1.0]}},
					{"plinth": 1.0, "floor": "flags", "floor_col": "#5e5850"}),
				_st(H1, "timber", {"front": {"windows": [-2.0, 2.0]}, "back": {"windows": [1.6]}, "right": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Forge and shop", "tpl": "smithy"}, {"name": "Brannoc's quarters", "tpl": "smith_quarters"}]})
	L.append({"id": "cooper", "district": "ironhand", "name": "Coopers' Workshop", "kind": "workshop", "role": "Cooper",
		"pos": Vector3(14, 0, 33), "rot": -90.0, "keeper": "the coopers",
		"blurb": "Barrels for the harbour, the inn and the smithy's quench. Staves dry in stacks under the eaves.",
		"spec": {"w": 7.0, "d": 6.0, "roof": "thatch", "roof_col": "#6e5e3e", "chimney": 2.2, "seed": 302, "plaster": "#c0b292",
			"sign": {"x": 2.0, "icon": "barrel", "col": "#5a3a22"},
			"storeys": [_st(3.2, "timber", {"front": {"windows": [2.2], "door": -0.6, "door_w": 1.6, "open": true}, "left": {"windows": [0.0]}, "back": {"windows": [-1.2]}})]},
		"floors": [{"name": "Workshop", "tpl": "cooper"}]})
	L.append({"id": "stable", "district": "ironhand", "name": "Brindle Stable", "kind": "stable", "role": "Stable and livery",
		"pos": Vector3(14, 0, 58), "rot": 180.0, "keeper": "the ostler",
		"blurb": "Livery stable for the carters and travellers coming in by the field road.",
		"spec": {"w": 10.0, "d": 6.5, "roof": "thatch", "roof_col": "#76643e", "pitch": 44.0, "seed": 303, "lit": false,
			"sign": {"x": 3.0, "icon": "horse", "col": "#4a3020"},
			"storeys": [_st(3.4, "plank", {"front": {"door": -2.0, "door_w": 2.0, "open": true, "windows": [2.6]}, "back": {"windows": [-2.5, 2.5]}}, {"floor": "flags", "floor_col": "#5a5248"})]},
		"floors": [{"name": "Stalls", "tpl": "stable"}]})
	L.append({"id": "tobin", "district": "ironhand", "name": "Tobin's House", "kind": "home", "role": "Residence",
		"pos": Vector3(-8, 0, 58), "rot": 90.0, "keeper": "Tobin",
		"blurb": "Tobin the charcoal-burner and his family: a crowded ground floor and a sleeping loft.",
		"spec": {"w": 6.4, "d": 5.6, "roof": "thatch", "roof_col": "#7a6640", "chimney": -1.8, "seed": 304, "plaster": "#c8b898",
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [1.6], "door": -1.0}, "back": {"windows": [0.0]}, "left": {"windows": [0.0]}}),
				_st(2.5, "timber", {"front": {"windows": [0.0]}, "right": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Hall", "tpl": "home_ground"}, {"name": "Sleeping loft", "tpl": "loft"}]})
	L.append(_house("house_i1", "ironhand", Vector3(-17.5, 0, 47), 90.0, 6.0, 5.0, 2, 311, "thatch"))
	L.append(_house("house_i2", "ironhand", Vector3(-16, 0, 64), 0.0, 6.5, 5.0, 1, 312, "thatch"))
	L.append(_house("house_i3", "ironhand", Vector3(15, 0, 43.5), -90.0, 5.5, 5.0, 2, 313, "shingle"))
	# ===== The Harbour ================================================================
	L.append({"id": "menagerie", "district": "harbour", "name": "Hales' Menagerie", "kind": "menagerie", "role": "Animal handlers",
		"pos": Vector3(31, 0, 36), "rot": 0.0, "keeper": "Bram and Ellery Hale",
		"blurb": "Bram Hale, keeper of beasts, sells and stables working animals in the pens on the quay. His sister Ellery keeps the curious creatures indoors.",
		"spec": {"w": 9.0, "d": 7.0, "roof": "shingle", "roof_col": "#5a4636", "chimney": 3.0, "seed": 401,
			"plaster": "#b8aa8c", "timber": "#3a2a1e", "shutters": "#5a4a2a",
			"sign": {"x": 2.6, "icon": "paw", "col": "#5a4020"},
			"storeys": [
				_st(3.2, "plank", {"front": {"windows": [2.8], "door": -1.0, "door_w": 1.6, "open": true}, "left": {"windows": [0.0]}, "right": {"windows": [0.0]}}, {"floor": "planks"}),
				_st(H1, "timber", {"front": {"windows": [-2.4, 2.4]}, "back": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Curious creatures", "tpl": "menagerie"}, {"name": "The Hales' rooms", "tpl": "home"}]})
	L.append({"id": "warehouse", "district": "harbour", "name": "Brask Warehouse", "kind": "warehouse", "role": "Warehouse",
		"pos": Vector3(42, 0, 35), "rot": 0.0, "keeper": "the Brask company clerk",
		"blurb": "Bonded stores of the Brask caravan company: cloth, wine, salt fish and whatever came in on the last ship.",
		"spec": {"w": 8.5, "d": 8.0, "roof": "shingle", "roof_col": "#544234", "pitch": 40.0, "seed": 402, "lit": false,
			"storeys": [
				_st(3.4, "plank", {"front": {"door": 0.0, "door_w": 2.2, "open": true}, "left": {"windows": [0.0]}}, {"floor": "planks", "floor_col": "#5a4430"}),
				_st(3.0, "plank", {"front": {"door": 0.0, "door_w": 1.4}, "back": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Goods floor", "tpl": "warehouse"}, {"name": "Loft", "tpl": "warehouse_loft"}]})
	L.append({"id": "harbourmaster", "district": "harbour", "name": "Harbourmaster's House", "kind": "office", "role": "Harbourmaster",
		"pos": Vector3(56, 0, 37), "rot": 0.0, "keeper": "Captain Hal Brackwater",
		"blurb": "Captain Hal Brackwater keeps the tide tables, the berth book and a sharp eye on who lands what.",
		"spec": {"w": 6.5, "d": 6.0, "roof": "slate", "roof_col": "#46444a", "chimney": -2.0, "seed": 403, "stone": "#7e7868", "shutters": "#2a3a4a",
			"sign": {"x": 2.0, "icon": "anchor", "col": "#2a3a4a"},
			"storeys": [
				_st(H0, "stone", {"front": {"windows": [-1.9, 1.9], "door": 0.0}, "left": {"windows": [0.0]}, "back": {"windows": [0.0]}}, {"floor": "flags", "floor_col": "#6e665a"}),
				_st(H1, "stone", {"front": {"windows": [-1.6, 1.6]}, "right": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Office", "tpl": "harbour_office"}, {"name": "The captain's rooms", "tpl": "home"}]})
	L.append({"id": "gulls", "district": "harbour", "name": "The Gull's Nest", "kind": "house_plain", "role": "Brothel (townsfolk and sailors)",
		"pos": Vector3(65.5, 0, 36), "rot": 0.0, "keeper": "Old Nell",
		"blurb": "A tall, tired house on the quay with a red lamp by the door. Cheap rooms by the hour for sailors, carters and anyone with coin; Old Nell keeps order.",
		"spec": {"w": 7.0, "d": 6.5, "roof": "shingle", "roof_col": "#5a4232", "chimney": 2.4, "seed": 404, "jetty": 0.35,
			"plaster": "#b8a88a", "timber": "#3a2818", "shutters": "#6a2a22",
			"storeys": [
				_st(H0, "timber", {"front": {"windows": [1.9], "door": -1.2, "door_col": "#5a2a1e"}, "left": {"windows": [0.0]}, "right": {"windows": [-1.0]}}),
				_st(2.6, "timber", {"front": {"windows": [-1.8, 1.8]}, "back": {"windows": [-1.6, 1.6]}, "right": {"windows": [0.0]}}),
				_st(2.5, "timber", {"front": {"windows": [-1.5, 1.5]}, "back": {"windows": [0.0]}}),
			]},
		"floors": [{"name": "Common room", "tpl": "parlour_plain"}, {"name": "Rooms", "tpl": "rooms_plain"}, {"name": "Rooms under the roof", "tpl": "rooms_plain"}]})
	L.append({"id": "saltanvil", "district": "harbour", "name": "The Salt Anvil", "kind": "shop", "role": "Import smith",
		"pos": Vector3(66, 0, 54), "rot": 180.0, "keeper": "a foreign smith",
		"blurb": "A narrow quayside shop selling sea-bronze and ripple-steel brought in from over the water: work no local forge makes yet.",
		"spec": {"w": 6.0, "d": 5.0, "roof": "slate", "roof_col": "#3e4446", "chimney": -1.8, "seed": 405, "stone": "#6a6e6a",
			"sign": {"x": -1.6, "icon": "anvil", "col": "#2a4a4a"},
			"storeys": [_st(3.2, "stone", {"front": {"windows": [1.6], "door": -1.0, "open": true}, "left": {"windows": [0.0]}}, {"floor": "flags"})]},
		"floors": [{"name": "Shop", "tpl": "salt_anvil"}]})
	L.append(_house("house_h1", "harbour", Vector3(27, 0, 27.5), 0.0, 5.5, 4.5, 2, 411, "shingle"))
	L.append(_house("house_h2", "harbour", Vector3(68, 0, 27.5), 0.0, 6.0, 4.5, 2, 412, "slate"))
	for b in L:
		_finish(b)
	return L


static func _house(id: String, did: String, pos: Vector3, rot: float, w: float, d: float, n: int, seed: int, roof: String) -> Dictionary:
	var plasters := ["#cbbd9e", "#c4b090", "#d2c6aa", "#bfae90", "#c8b8a0", "#b8ac94"]
	var rcols := {"thatch": ["#76653f", "#6e5e3a"], "shingle": ["#5e4636", "#6a4a32", "#56443a"], "slate": ["#4a484c", "#44464a"]}
	var st := []
	for k in n:
		var walls := {"front": {"windows": [w * 0.25] if k == 0 else [-w * 0.25, w * 0.25]}, "back": {"windows": [0.0]}}
		if k == 0:
			walls["front"]["door"] = -w * 0.22
		if (seed + k) % 2 == 0:
			walls["left"] = {"windows": [0.0]}
		st.append(_st(H0 if k == 0 else (H1 if k == 1 else H2), "timber" if (k > 0 or seed % 3 != 0) else "stone", walls))
	var rc: Array = rcols[roof]
	return {"id": id, "district": did, "name": "A private house", "kind": "private", "role": "Private home",
		"pos": pos, "rot": rot, "blurb": "Somebody's home. The door is shut.",
		"spec": {"w": w, "d": d, "roof": roof, "roof_col": rc[seed % rc.size()], "chimney": (w * 0.3) * (1.0 if seed % 2 == 0 else -1.0), "seed": seed,
			"plaster": plasters[seed % plasters.size()], "jetty": 0.3 if n > 1 and seed % 2 == 1 else 0.0,
			"shutters": ["", "#4a5a3a", "#5a3a2a", "#3a4a5a"][seed % 4], "storeys": st}}


## Stairs and stair holes: every storey below the top one has a straight stair
## along a side wall, alternating left (even storeys) and right (odd), rising
## towards the back; the floor above has a hole over its upper end.
static func stair_of(spec: Dictionary, k: int) -> Dictionary:
	var w: float = spec["w"]
	var d: float = spec["d"] + 2.0 * float(spec.get("jetty", 0.0)) * k
	var h: float = (spec["storeys"][k] as Dictionary)["h"]
	var run := h * 1.15
	var sx := -1.0 if k % 2 == 0 else 1.0
	var x := sx * (w * 0.5 - 0.52)
	var z0 := minf(d * 0.5 - 0.5, -d * 0.5 + run + 0.4)
	return {"type": "stair", "pos": Vector3(x, 0, z0), "rot": 90.0, "params": {"h": h, "run": run, "w": 0.95},
		"hole": [x, z0 - run + 1.15, 1.1, 2.3], "keep": Rect2(minf(x - 0.55, x + 0.55 * sx), z0 - run - 0.3, 1.1, run + 0.6)}


static func _finish(b: Dictionary) -> void:
	var spec: Dictionary = b["spec"]
	var st: Array = spec["storeys"]
	for k in st.size() - 1:
		var s := stair_of(spec, k)
		(st[k + 1] as Dictionary)["hole"] = s["hole"]


static func accessible(b: Dictionary) -> bool:
	return b.has("floors")


# --- interiors -----------------------------------------------------------------------

## Furniture and spots for storey k of building b: {"furn": [...], "spots": [...]}.
## Spots: {"pos", "face", "anim", "tag"}. Free floor excludes the stairs.
static func interior(b: Dictionary, k: int) -> Dictionary:
	var spec: Dictionary = b["spec"]
	var st: Array = spec["storeys"]
	var w: float = spec["w"]
	var d: float = spec["d"] + 2.0 * float(spec.get("jetty", 0.0)) * k
	var h: float = (st[k] as Dictionary)["h"]
	var fl: Dictionary = (b["floors"] as Array)[k]
	var F := []
	var S2 := []
	# free x range: away from the stair going up (this storey) and the hole (from below)
	var xa := -w * 0.5 + 0.3
	var xb := w * 0.5 - 0.3
	if k < st.size() - 1:
		F.append(stair_of(spec, k))
		if k % 2 == 0:
			xa = -w * 0.5 + 1.25
		else:
			xb = w * 0.5 - 1.25
	if k > 0:
		if (k - 1) % 2 == 0:
			xa = maxf(xa, -w * 0.5 + 1.25)
		else:
			xb = minf(xb, w * 0.5 - 1.25)
	var zb := -d * 0.5 + 0.35       # back wall line
	var zf := d * 0.5 - 0.35        # front wall line
	var seed: int = spec.get("seed", 1) * 10 + k
	var fine: bool = fl.get("fine", false)
	var cx := (xa + xb) * 0.5
	match fl["tpl"]:
		"shop":
			F.append(_f("shop_counter", Vector3(cx, 0, -0.2), 0.0, {"w": minf(2.6, xb - xa - 1.0), "goods": "bread"}))
			F.append(_f("shelf_goods", Vector3(cx - 1.0, 0, zb + 0.15), 0.0, {"w": 1.6, "goods": fl.get("goods", "provisions"), "seed": seed}))
			F.append(_f("shelf_goods", Vector3(cx + 1.0, 0, zb + 0.15), 0.0, {"w": 1.6, "goods": "jars", "seed": seed + 1}))
			F.append(_f("barrel", Vector3(xb - 0.4, 0, zf - 0.4), 0.0, {"seed": seed}))
			F.append(_f("barrel", Vector3(xb - 0.4, 0, zf - 1.1), 0.0, {"seed": seed + 2}))
			F.append(_f("sacks", Vector3(xa + 0.6, 0, zf - 0.5), 15.0))
			F.append(_f("crate", Vector3(xa + 0.5, 0, zf - 1.4), 10.0, {"seed": seed}))
			F.append(_f("lantern_hanging", Vector3(cx, h - 0.12, 0.6), 0.0))
			S2.append(_s(Vector3(cx, 0, -0.95), Vector3(cx, 1, 0.5), "idle", "keeper"))
			S2.append(_s(Vector3(cx + 0.4, 0, 0.6), Vector3(cx, 1, -0.2), "talk", "customer"))
			S2.append(_s(Vector3(xb - 1.2, 0, zf - 0.9), Vector3(xb - 0.4, 0.8, zf - 0.6), "inspect", "customer"))
		"herbalist":
			F.append(_f("shop_counter", Vector3(cx + 0.3, 0, 0.2), 0.0, {"w": 2.2, "goods": "herbs", "wood": "#5a4028"}))
			F.append(_f("shelf_goods", Vector3(cx - 0.9, 0, zb + 0.15), 0.0, {"w": 1.6, "goods": "jars", "seed": seed}))
			F.append(_f("shelf_goods", Vector3(cx + 1.0, 0, zb + 0.15), 0.0, {"w": 1.4, "goods": "bottles", "seed": seed + 3}))
			F.append(_f("herb_rack", Vector3(cx, h - 2.45, -0.8), 0.0))
			F.append(_f("workbench", Vector3(xa + 0.5, 0, zf - 1.1), 90.0))
			F.append(_f("stool", Vector3(xa + 1.2, 0, zf - 1.0), 0.0))
			S2.append(_s(Vector3(cx + 0.3, 0, -0.5), Vector3(cx + 0.3, 1, 0.8), "idle", "keeper"))
			S2.append(_s(Vector3(cx + 0.6, 0, 1.0), Vector3(cx + 0.3, 1, 0.2), "talk", "customer"))
		"pawn":
			F.append(_f("shop_counter", Vector3(cx, 0, -0.3), 0.0, {"w": 2.2, "goods": "pawn", "wood": "#3e2a1c"}))
			F.append(_f("shelf_goods", Vector3(cx, 0, zb + 0.15), 0.0, {"w": 2.4, "goods": "pawn", "seed": seed}))
			F.append(_f("pawn_case", Vector3(xb - 0.6, 0, zf - 1.2), -90.0))
			F.append(_f("weapon_rack_town", Vector3(xa + 0.2, 0, 0.6), 90.0))
			F.append(_f("chest", Vector3(xb - 0.6, 0, zb + 0.6), 0.0, {"seed": seed}))
			F.append(_f("lantern_hanging", Vector3(cx, h - 0.12, 0.4), 0.0))
			S2.append(_s(Vector3(cx, 0, -1.0), Vector3(cx, 1, 0.5), "inspect", "keeper"))
			S2.append(_s(Vector3(cx - 0.3, 0, 0.5), Vector3(cx, 1, -0.3), "talk", "customer"))
		"storage":
			for i in 6:
				F.append(_f("crate", Vector3(lerpf(xa + 0.5, xb - 0.5, float(i % 3) / 2.0), 0, zb + 0.5 + float(i / 3) * 1.2), float(i * 17), {"seed": seed + i}))
			F.append(_f("chest", Vector3(cx, 0, zf - 0.6), 180.0, {"seed": seed}))
			F.append(_f("armor_stand", Vector3(xb - 0.5, 0, 0.4), -90.0, {"seed": seed}))
			F.append(_f("barrel", Vector3(xa + 0.4, 0, zf - 0.5), 0.0, {"seed": seed + 7}))
			F.append(_f("candle_holder", Vector3(cx, 0, 0), 0.0))
		"chandlery":
			F.append(_f("candle_rack", Vector3(cx - 0.6, 0, zb + 0.5), 0.0))
			F.append(_f("shelf_goods", Vector3(xb - 0.25, 0, 0.0), -90.0, {"w": 1.8, "goods": "candles", "seed": seed}))
			F.append(_f("shop_counter", Vector3(cx - 0.4, 0, 1.0), 0.0, {"w": 2.0, "goods": "candles"}))
			F.append(_f("barrel", Vector3(xa + 0.5, 0, zf - 0.5), 0.0, {"seed": seed}))
			F.append(_f("hearth", Vector3(xa + 0.25, 0, -0.6), 90.0, {"seed": seed}))
			S2.append(_s(Vector3(cx - 0.6, 0, zb + 1.2), Vector3(cx - 0.6, 1, zb + 0.5), "inspect", "keeper"))
			S2.append(_s(Vector3(cx - 0.4, 0, 1.75), Vector3(cx - 0.4, 1, 1.0), "talk", "customer"))
		"chapel":
			F.append(_f("altar", Vector3(0, 0, zb + 0.9), 0.0))
			F.append(_f("lectern", Vector3(1.6, 0, zb + 2.2), -30.0))
			for i in 5:
				var z := zb + 3.4 + i * 1.2
				for sx in [-1.0, 1.0]:
					F.append(_f("pew", Vector3(sx * 1.75, 0, z), 0.0, {"len": 2.3}))
			F.append(_f("candle_holder", Vector3(-2.6, 0, zb + 1.0), 0.0))
			F.append(_f("candle_holder", Vector3(2.6, 0, zb + 1.0), 0.0))
			S2.append(_s(Vector3(0.0, 0, zb + 1.8), Vector3(0, 1, zf), "talk", "keeper"))
			S2.append(_s(Vector3(-1.6, 0, zb + 4.4), Vector3(-1.6, 1, zb), "idle", "visitor"))
			S2.append(_s(Vector3(1.9, 0, zb + 6.8), Vector3(1.9, 1, zb), "idle", "visitor"))
		"cottage", "home_ground", "kitchen":
			F.append(_f("hearth", Vector3(xa + 0.15, 0, -0.3), 90.0, {"seed": seed}))
			F.append(_f("dining_table", Vector3(cx + 0.4, 0, 0.5), 90.0, {"seed": seed}))
			F.append(_f("wall_shelf", Vector3(cx, 1.7, zb - 0.05), 0.0))
			F.append(_f("barrel", Vector3(xb - 0.4, 0, zb + 0.4), 0.0, {"seed": seed}))
			F.append(_f("sacks", Vector3(xb - 0.5, 0, zf - 0.5), 20.0))
			if fl["tpl"] == "cottage":
				F.append(_f("bed_plain", Vector3(xb - 0.6, 0, -0.4), 0.0, {"seed": seed}))
				F.append(_f("chest", Vector3(xb - 0.6, 0, 1.0), 180.0, {"seed": seed}))
				F.append(_f("rug", Vector3(cx - 0.2, 0, 0.6), 90.0))
			else:
				F.append(_f("chair", Vector3(cx + 0.4, 0, -0.3), 0.0))
				F.append(_f("chest", Vector3(cx, 0, zb + 0.45), 0.0, {"seed": seed}))
			S2.append(_s(Vector3(xa + 1.0, 0, -0.3), Vector3(xa, 0.6, -0.3), "heat", "resident"))
			S2.append(_s(Vector3(cx + 0.4, 0, 1.6), Vector3(cx + 0.4, 0.8, 0.5), "talk", "resident"))
		"home", "loft", "smith_quarters":
			if fine:
				F.append(_f("bed_fine", Vector3(xb - 0.95, 0, zb + 1.2), 0.0, {"cloth": "#3a3a5a", "seed": seed}))
				F.append(_f("wardrobe", Vector3(xa + 0.4, 0, zb + 0.3), 0.0))
				F.append(_f("desk", Vector3(cx - 0.6, 0, zf - 0.6), 180.0))
				F.append(_f("chair", Vector3(cx - 0.6, 0, zf - 1.2), 0.0, {"cushion": "#5a3a3a"}))
				F.append(_f("rug", Vector3(cx, 0, 0.2), 0.0))
				F.append(_f("side_table", Vector3(xb - 0.4, 0, zf - 0.5), 0.0))
			else:
				F.append(_f("bed_plain", Vector3(xb - 0.55, 0, zb + 1.05), 0.0, {"seed": seed}))
				if xb - xa > 4.0 and fl["tpl"] != "smith_quarters":
					F.append(_f("bed_plain", Vector3(xb - 1.7, 0, zb + 1.05), 0.0, {"seed": seed + 1}))
				F.append(_f("chest", Vector3(xa + 0.5, 0, zb + 0.45), 0.0, {"seed": seed}))
				F.append(_f("stool", Vector3(cx, 0, zf - 0.9), 0.0))
				F.append(_f("rug", Vector3(cx, 0, 0.3), 0.0))
				if fl["tpl"] != "loft":
					F.append(_f("washstand", Vector3(xa + 0.4, 0, zf - 0.5), 90.0))
					F.append(_f("wardrobe", Vector3(xa + 0.35, 0, 0.0), 90.0, {"wood": "#5a3e28"}))
			if fl["tpl"] == "smith_quarters":
				# Brannoc's own rooms: a table for one, a shelf of ledgers, a pipe rack, his old helm
				F.append(_f("dining_table", Vector3(cx - 0.2, 0, 0.7), 0.0, {"seed": seed}))
				F.append(_f("chair", Vector3(cx - 0.2, 0, 0.0), 180.0))
				F.append(_f("bookcase", Vector3(cx + 0.8, 0, zb + 0.2), 0.0, {"w": 1.0}))
				F.append(_f("barrel", Vector3(xb - 0.4, 0, zf - 0.4), 0.0, {"seed": seed + 5}))
			S2.append(_s(Vector3(cx, 0, 0.6), Vector3(cx, 0.8, zb), "idle", "resident"))
		"loft_herbs":
			F.append(_f("herb_rack", Vector3(cx, h - 2.5, 0.0), 0.0))
			F.append(_f("herb_rack", Vector3(cx, h - 2.5, -1.2), 0.0))
			F.append(_f("bed_plain", Vector3(xb - 0.55, 0, zb + 1.0), 0.0, {"seed": seed}))
			F.append(_f("chest", Vector3(xa + 0.5, 0, zf - 0.5), 180.0, {"seed": seed}))
			F.append(_f("sacks", Vector3(xa + 0.6, 0, zb + 0.5), 0.0))
			S2.append(_s(Vector3(cx, 0, 0.9), Vector3(cx, 1.8, 0.0), "inspect", "resident"))
		"taproom":
			F.append(_f("bar", Vector3(xb - 1.6, 0, zb + 1.1), 0.0))
			F.append(_f("keg_rack", Vector3(xb - 1.6, 0, zb + 0.25), 0.0))
			F.append(_f("fireplace", Vector3(xa + 1.6, 0, zb + 0.25), 0.0, {"stone": "#7a7064"}))
			F.append(_f("dining_table", Vector3(cx - 1.6, 0, 0.5), 90.0, {"seed": 1}))
			F.append(_f("dining_table", Vector3(cx + 1.4, 0, 1.4), 0.0, {"seed": 2}))
			F.append(_f("round_table", Vector3(xa + 1.0, 0, 1.9), 0.0, {"n": 3}))
			F.append(_f("round_table", Vector3(xb - 1.2, 0, zf - 1.0), 0.0, {"n": 2}))
			F.append(_f("music_stand", Vector3(xa + 0.6, 0, -0.4), 70.0))
			F.append(_f("barrel", Vector3(xb - 0.4, 0, 0.6), 0.0, {"seed": 31}))
			F.append(_f("chandelier", Vector3(cx - 1.0, h - 0.1, 0.6), 0.0, {"r": 0.6}))
			F.append(_f("chandelier", Vector3(cx + 2.0, h - 0.1, 0.4), 0.0, {"r": 0.5}))
			S2.append(_s(Vector3(xb - 1.6, 0, zb + 0.55), Vector3(xb - 1.6, 1, zf), "idle", "keeper"))
			S2.append(_s(Vector3(xb - 2.4, 0, zb + 1.85), Vector3(xb - 2.4, 1, zb), "talk", "patron"))
			S2.append(_s(Vector3(xb - 1.2, 0, zb + 1.85), Vector3(xb - 1.2, 1, zb), "talk", "patron"))
			S2.append(_s(Vector3(cx - 1.6, 0, 1.6), Vector3(cx - 1.6, 1, 0.5), "talk", "patron"))
			S2.append(_s(Vector3(cx - 0.9, 0, 0.5), Vector3(cx - 1.6, 1, 0.5), "watch", "patron"))
			S2.append(_s(Vector3(cx + 1.4, 0, 2.3), Vector3(cx + 1.4, 1, 1.4), "talk", "patron"))
			S2.append(_s(Vector3(xa + 0.95, 0, -0.4), Vector3(xa + 3.0, 1, 0.5), "talk", "musician"))
			S2.append(_s(Vector3(cx + 0.4, 0, -0.6), Vector3(cx + 1.4, 1, 1.4), "idle", "serving"))
			S2.append(_s(Vector3(xa + 1.0, 0, 2.7), Vector3(xa + 1.0, 1, 1.9), "talk", "patron"))
		"guest_rooms", "rooms_plain", "rooms_fine":
			# partitions split the floor into rooms off a passage along the front
			var n := 3 if xb - xa > 6.5 else 2
			var rw := (xb - xa) / n
			var pz := zf - 1.3
			F.append(_f("partition", Vector3(cx, 0, pz), 0.0, {"len": xb - xa, "h": h - (0.0 if k == 0 else 0.0) - 0.1, "doors": _doors(xa, rw, n, cx), "kind": fl["tpl"]}))
			for i in n:
				var rx := xa + rw * (i + 0.5)
				if i < n - 1:
					F.append(_f("partition", Vector3(xa + rw * (i + 1), 0, (zb - 0.35 + pz) * 0.5), 90.0, {"len": pz - zb + 0.35, "h": h - 0.1, "doors": [], "kind": fl["tpl"]}))
				match fl["tpl"]:
					"rooms_fine":
						F.append(_f("bed_fine", Vector3(rx, 0, zb + 1.15), 0.0, {"cloth": ["#5a1a26", "#2a2a4a", "#3a2a1e"][i % 3], "seed": seed + i}))
						F.append(_f("screen", Vector3(rx - rw * 0.32, 0, pz - 0.7), 30.0, {"cloth": "#6a4a3a"}))
						F.append(_f("side_table", Vector3(rx + rw * 0.36, 0, zb + 0.4), 0.0))
						if i == 1:
							F.append(_f("bathtub", Vector3(rx + rw * 0.25, 0, pz - 0.75), 0.0))
						F.append(_f("drape", Vector3(rx, 0, zb + 0.05), 0.0, {"w": 1.8, "cloth": "#5a1e2a"}))
					"rooms_plain":
						F.append(_f("bed_plain", Vector3(rx - rw * 0.2, 0, zb + 1.05), 0.0, {"seed": seed + i, "cloth": ["#6a3a2e", "#5a4a3a", "#4a3a3a"][i % 3]}))
						F.append(_f("stool", Vector3(rx + rw * 0.3, 0, zb + 0.5), 0.0))
						F.append(_f("bucket", Vector3(rx + rw * 0.32, 0, pz - 0.4), 0.0))
						F.append(_f("candle_holder", Vector3(rx + rw * 0.3, 0.45, zb + 0.5), 0.0))
					_:
						F.append(_f("bed_fine" if fine else "bed_plain", Vector3(rx, 0, zb + 1.1), 0.0, {"seed": seed + i, "cloth": "#4a5a3e"}))
						F.append(_f("chest", Vector3(rx - rw * 0.34, 0, pz - 0.5), 0.0, {"seed": seed + i}))
						F.append(_f("washstand", Vector3(rx + rw * 0.33, 0, pz - 0.45), 180.0))
			F.append(_f("candle_holder", Vector3(cx, 0, zf - 0.6), 0.0))
			match fl["tpl"]:
				"rooms_fine":
					S2.append(_s(Vector3(xa + rw * 0.7, 0, pz - 0.6), Vector3(xa + rw * 0.2, 1, pz - 1.0), "talk", "guest"))
					S2.append(_s(Vector3(xa + rw * 0.25, 0, pz - 1.1), Vector3(xa + rw * 0.7, 1, pz - 0.6), "idle", "companion"))
					S2.append(_s(Vector3(cx, 0, zf - 0.6), Vector3(cx + 2, 1, zf - 0.6), "idle", "servant"))
				"rooms_plain":
					S2.append(_s(Vector3(xa + rw * 0.5, 0, zf - 0.65), Vector3(xa + rw * 1.5, 1, zf - 0.65), "talk", "companion"))
					S2.append(_s(Vector3(xa + rw * 1.2, 0, zf - 0.65), Vector3(xa + rw * 0.5, 1, zf - 0.65), "talk", "visitor"))
				_:
					S2.append(_s(Vector3(xa + rw * 0.5, 0, zb + 2.2), Vector3(xa + rw * 0.5, 1, zb + 1.1), "idle", "guest"))
					S2.append(_s(Vector3(cx + 1.0, 0, zf - 0.65), Vector3(cx - 1.0, 1, zf - 0.65), "idle", "serving"))
		"card_room":
			F.append(_f("card_table", Vector3(cx - 1.5, 0, 0.6), 10.0, {"seats": 4}))
			F.append(_f("card_table", Vector3(cx + 1.6, 0, -0.4), -12.0, {"seats": 3, "baize": "#3a2a4a"}))
			F.append(_f("bar", Vector3(cx + 0.8, 0, zb + 0.9), 0.0))
			F.append(_f("drape", Vector3(xa + 0.05, 0, 0.0), 90.0, {"w": 2.0, "cloth": "#2e3a2e"}))
			F.append(_f("chandelier", Vector3(cx - 1.5, h - 0.1, 0.6), 0.0, {"r": 0.4}))
			F.append(_f("chandelier", Vector3(cx + 1.6, h - 0.1, -0.4), 0.0, {"r": 0.4}))
			F.append(_f("bookcase", Vector3(xb - 0.25, 0, 1.4), -90.0, {"w": 1.0, "wood": "#2e2018"}))
			S2.append(_s(Vector3(cx - 1.5, 0, 1.75), Vector3(cx - 1.5, 1, 0.6), "talk", "player"))
			S2.append(_s(Vector3(cx - 0.4, 0, 0.4), Vector3(cx - 1.5, 1, 0.6), "inspect", "player"))
			S2.append(_s(Vector3(cx - 2.6, 0, 0.3), Vector3(cx - 1.5, 1, 0.6), "watch", "player"))
			S2.append(_s(Vector3(cx + 1.6, 0, 0.7), Vector3(cx + 1.6, 1, -0.4), "talk", "player"))
			S2.append(_s(Vector3(cx + 0.8, 0, zb + 0.35), Vector3(cx + 0.8, 1, zf), "idle", "keeper"))
			S2.append(_s(Vector3(cx + 2.6, 0, 0.4), Vector3(cx + 1.6, 1, -0.4), "watch", "onlooker"))
		"card_private":
			F.append(_f("card_table", Vector3(cx + 0.6, 0, 0.0), 0.0, {"seats": 2, "baize": "#4a1e22"}))
			F.append(_f("desk", Vector3(cx - 1.0, 0, zb + 0.6), 0.0, {"wood": "#3a2418"}))
			F.append(_f("chair", Vector3(cx - 1.0, 0, zb + 1.2), 180.0, {"cushion": "#4a1e22"}))
			F.append(_f("chest", Vector3(xb - 0.5, 0, zb + 0.5), 0.0, {"seed": seed}))
			F.append(_f("drape", Vector3(cx, 0, zf - 0.05), 180.0, {"w": 2.4, "cloth": "#2e3a2e"}))
			S2.append(_s(Vector3(cx - 1.0, 0, zb + 1.4), Vector3(cx - 1.0, 1, zb), "inspect", "keeper"))
			S2.append(_s(Vector3(cx + 0.6, 0, 1.1), Vector3(cx + 0.6, 1, 0.0), "talk", "player"))
		"salon_fine":
			F.append(_f("fireplace", Vector3(cx, 0, zb + 0.25), 0.0, {"fine": true, "stone": "#a09484"}))
			F.append(_f("settee", Vector3(cx - 1.6, 0, 0.0), 60.0, {"cloth": "#5a1e2a"}))
			F.append(_f("settee", Vector3(cx + 1.6, 0, 0.0), -60.0, {"cloth": "#5a1e2a"}))
			F.append(_f("side_table", Vector3(cx, 0, 0.4), 0.0))
			F.append(_f("rug", Vector3(cx, 0, 0.0), 0.0, {"col": "#4a1e22"}))
			F.append(_f("drape", Vector3(cx - 2.8, 0, zf + 0.05), 180.0, {"w": 1.6, "cloth": "#4a1a22"}))
			F.append(_f("drape", Vector3(cx + 2.8, 0, zf + 0.05), 180.0, {"w": 1.6, "cloth": "#4a1a22"}))
			F.append(_f("chandelier", Vector3(cx, h - 0.1, 0.2), 0.0, {"r": 0.7, "fine": true}))
			F.append(_f("mirror", Vector3(xb - 0.05, 0, -1.4), -90.0))
			F.append(_f("vase", Vector3(xb - 0.45, 0, zb + 0.5), 0.0))
			F.append(_f("music_stand", Vector3(xa + 0.6, 0, zb + 1.2), 60.0))
			F.append(_f("desk", Vector3(xa + 0.6, 0, zf - 1.3), 90.0, {"wood": "#3a2418"}))
			S2.append(_s(Vector3(xa + 1.35, 0, zf - 1.3), Vector3(xa + 0.6, 1, zf - 1.3), "inspect", "keeper"))
			S2.append(_s(Vector3(cx - 1.0, 0, 0.9), Vector3(cx + 0.6, 1, 0.6), "talk", "guest"))
			S2.append(_s(Vector3(cx + 0.7, 0, 0.9), Vector3(cx - 1.0, 1, 0.9), "talk", "companion"))
			S2.append(_s(Vector3(xa + 0.95, 0, zb + 1.2), Vector3(cx, 1, 0.5), "talk", "musician"))
			S2.append(_s(Vector3(cx + 2.4, 0, -0.9), Vector3(cx + 1.4, 1, 0.0), "idle", "companion"))
		"parlour_plain":
			F.append(_f("bar", Vector3(cx + 0.6, 0, zb + 0.9), 0.0))
			F.append(_f("hearth", Vector3(xb - 0.1, 0, -0.2), -90.0, {"seed": seed}))
			F.append(_f("dining_table", Vector3(cx - 0.6, 0, 1.0), 90.0, {"seed": 7}))
			F.append(_f("bench", Vector3(xa + 0.3, 0, 0.0), 90.0))
			F.append(_f("drape", Vector3(xa + 0.6, 0, zb + 0.4), 0.0, {"w": 1.0, "cloth": "#6a2a22"}))
			F.append(_f("lantern_hanging", Vector3(cx, h - 0.12, 0.4), 0.0))
			F.append(_f("barrel", Vector3(xb - 0.4, 0, zf - 0.4), 0.0, {"seed": 41}))
			S2.append(_s(Vector3(cx + 0.6, 0, zb + 0.35), Vector3(cx + 0.6, 1, zf), "idle", "keeper"))
			S2.append(_s(Vector3(cx - 0.6, 0, 1.75), Vector3(cx - 0.6, 1, 1.0), "talk", "visitor"))
			S2.append(_s(Vector3(cx + 0.1, 0, 1.1), Vector3(cx - 0.6, 1, 1.75), "talk", "companion"))
			S2.append(_s(Vector3(xa + 0.8, 0, -0.8), Vector3(cx, 1, 0.5), "idle", "companion"))
		"smithy":
			_smithy_ground(F, S2, w, d, zb, zf)
		"cooper":
			F.append(_f("workbench", Vector3(cx, 0, zb + 0.6), 0.0))
			for i in 4:
				F.append(_f("barrel", Vector3(xa + 0.5 + i * 0.75, 0, zf - 0.5), 0.0, {"seed": 50 + i}))
			F.append(_f("hearth", Vector3(xb - 0.1, 0, 0.0), -90.0, {"seed": seed}))
			F.append(_f("woodpile", Vector3(xa + 0.6, 0, 0.0), 90.0))
			F.append(_f("rack_tools", Vector3(cx + 1.8, 0, zb + 0.15), 0.0))
			S2.append(_s(Vector3(cx, 0, zb + 1.3), Vector3(cx, 0.9, zb + 0.6), "hammer", "keeper"))
			S2.append(_s(Vector3(xb - 1.0, 0, 0.6), Vector3(xb, 0.6, 0.0), "heat", "keeper"))
		"stable":
			for i in 4:
				var sx2 := xa + 1.2 + i * 2.2
				F.append(_f("pen", Vector3(sx2, 0, zb + 1.6), 0.0, {"w": 2.1, "d": 3.0, "gate": 0.0, "trough": false}))
				F.append(_f("hay_rack", Vector3(sx2, 0, zb + 0.3), 0.0))
				if i != 2:
					F.append(_f("horse", Vector3(sx2, 0, zb + 1.6), 180.0 + float(i * 13), {"seed": i}))
			F.append(_f("haystack", Vector3(xb - 0.8, 0, zf - 0.9), 0.0))
			F.append(_f("cart", Vector3(cx - 1.0, 0, zf - 1.0), 90.0))
			S2.append(_s(Vector3(cx, 0, zf - 1.8), Vector3(cx, 1, zb), "inspect", "keeper"))
		"menagerie":
			F.append(_f("cage", Vector3(xa + 0.8, 0, zb + 0.7), 0.0, {"animal": "fox", "w": 1.2, "d": 1.0, "h": 0.9, "base": 0.5}))
			F.append(_f("cage", Vector3(xa + 2.3, 0, zb + 0.7), 0.0, {"animal": "toad", "w": 0.9, "d": 0.8, "h": 0.6, "base": 0.6}))
			F.append(_f("cage", Vector3(xb - 1.0, 0, zb + 0.9), 0.0, {"animal": "drake", "w": 1.6, "d": 1.4, "h": 1.3, "base": 0.25}))
			F.append(_f("perch", Vector3(cx, 0, zb + 0.8), 0.0))
			F.append(_f("shelf_goods", Vector3(xa + 0.25, 0, 0.6), 90.0, {"w": 1.4, "goods": "jars", "seed": seed}))
			F.append(_f("moth_jar", Vector3(cx + 0.9, 0.95, 0.5), 0.0))
			F.append(_f("desk", Vector3(cx + 0.9, 0, 0.5), 0.0))
			F.append(_f("chair", Vector3(cx + 0.9, 0, 1.1), 180.0))
			F.append(_f("sacks", Vector3(xb - 0.6, 0, zf - 0.5), 0.0))
			F.append(_f("lantern_hanging", Vector3(cx, h - 0.12, 0.0), 0.0))
			S2.append(_s(Vector3(cx + 0.9, 0, 1.2), Vector3(cx + 0.9, 1, 0.5), "inspect", "keeper"))
			S2.append(_s(Vector3(xb - 1.0, 0, zb + 2.1), Vector3(xb - 1.0, 0.6, zb + 0.9), "watch", "visitor"))
		"warehouse":
			for i in 8:
				var x := lerpf(xa + 0.6, xb - 0.6, float(i % 4) / 3.0)
				var z := zb + 0.6 + float(i / 4) * 1.5
				F.append(_f("crate", Vector3(x, 0, z), float(i * 23), {"seed": seed + i}))
			F.append(_f("barrel", Vector3(xb - 0.5, 0, 0.8), 0.0, {"seed": 61}))
			F.append(_f("barrel", Vector3(xb - 0.5, 0, 1.5), 0.0, {"seed": 62}))
			F.append(_f("sacks", Vector3(xa + 0.7, 0, 1.0), 0.0))
			F.append(_f("cart", Vector3(cx, 0, zf - 1.2), 0.0))
			F.append(_f("desk", Vector3(xa + 0.8, 0, zf - 0.6), 180.0))
			S2.append(_s(Vector3(xa + 0.8, 0, zf - 1.2), Vector3(xa + 0.8, 1, zf), "inspect", "keeper"))
			S2.append(_s(Vector3(cx - 0.6, 0, 0.6), Vector3(cx - 0.6, 0.6, zb + 2.1), "watch", "worker"))
		"warehouse_loft":
			for i in 6:
				F.append(_f("sacks", Vector3(lerpf(xa + 0.6, xb - 0.6, float(i % 3) / 2.0), 0, zb + 0.6 + float(i / 3) * 1.3), float(i * 40)))
			F.append(_f("crate", Vector3(cx, 0, zf - 0.6), 0.0, {"seed": seed}))
			F.append(_f("nets", Vector3(cx, 0, 0.2), 0.0))
		"harbour_office":
			F.append(_f("desk", Vector3(cx, 0, -0.4), 0.0, {"map": true}))
			F.append(_f("chair", Vector3(cx, 0, -1.0), 0.0, {"cushion": "#2a3a4a"}))
			F.append(_f("bookcase", Vector3(cx + 1.2, 0, zb + 0.2), 0.0, {"w": 1.4}))
			F.append(_f("chest", Vector3(xb - 0.5, 0, 0.8), -90.0, {"seed": seed}))
			F.append(_f("rope_coil", Vector3(xb - 0.5, 0, zf - 0.5), 0.0))
			F.append(_f("hearth", Vector3(xa + 0.15, 0, -0.6), 90.0, {"seed": seed}))
			S2.append(_s(Vector3(cx, 0, -1.05), Vector3(cx, 0.8, 0.0), "inspect", "keeper"))
			S2.append(_s(Vector3(cx + 0.3, 0, 0.7), Vector3(cx, 1, -0.4), "talk", "visitor"))
		"salt_anvil":
			F.append(_f("display_arms", Vector3(cx, 0, 0.3), 0.0))
			F.append(_f("weapon_rack_town", Vector3(cx, 0, zb + 0.2), 0.0))
			F.append(_f("armor_stand", Vector3(xb - 0.6, 0, 0.0), -90.0, {"seed": seed}))
			F.append(_f("shop_counter", Vector3(xa + 0.5, 0, 0.6), 90.0, {"w": 1.8}))
			F.append(_f("crate", Vector3(xb - 0.5, 0, zf - 0.5), 30.0, {"seed": seed}))
			S2.append(_s(Vector3(xa + 0.0, 0, 0.6), Vector3(xa + 1.0, 1, 0.6), "idle", "keeper"))
			S2.append(_s(Vector3(cx + 0.3, 0, 1.3), Vector3(cx, 0.8, 0.3), "inspect", "customer"))
	return {"furn": F, "spots": S2}


static func _doors(xa: float, rw: float, n: int, cx: float) -> Array:
	var out := []
	for i in n:
		out.append(xa + rw * (i + 0.5) - cx)
	return out


static func _f(type: String, pos: Vector3, rot: float, params := {}) -> Dictionary:
	return {"type": type, "pos": pos, "rot": rot, "params": params}


static func _s(pos: Vector3, face: Vector3, anim: String, tag: String) -> Dictionary:
	return {"pos": pos, "face": face, "anim": anim, "tag": tag}


## Ironhand Forge, ground floor (building local, door side +z; the back wall,
## -z, faces away from the lane). Forge and anvil back-left, the old sealed
## door in the back wall, the customer counter by the door.
const SMITHY_FORGE := Vector3(-2.6, 0, -2.4)
const SMITHY_ANVIL := Vector3(-1.9, 0, -0.9)


static func _smithy_ground(F: Array, S2: Array, w: float, d: float, zb: float, zf: float) -> void:
	F.append(_f("forge", SMITHY_FORGE, 0.0))
	F.append(_f("bellows", SMITHY_FORGE + Vector3(-1.45, 0, 0.1), 90.0))
	F.append(_f("anvil", SMITHY_ANVIL, 0.0))
	F.append(_f("quench_trough", SMITHY_FORGE + Vector3(1.9, 0, 0.6), 0.0))
	F.append(_f("coal_bin", SMITHY_FORGE + Vector3(-1.5, 0, 1.4), 90.0))
	F.append(_f("tool_wall", Vector3(-w * 0.5 + 0.06, 1.6, 0.4), 90.0))
	F.append(_f("grindstone", Vector3(-w * 0.5 + 1.6, 0, 1.6), 30.0))
	F.append(_f("ingot_stack", Vector3(2.3, 0, zb + 0.4), 0.0))
	F.append(_f("firewood", Vector3(-w * 0.5 + 0.5, 0, zf - 0.7), 90.0))
	# the customer side: counter, rack of finished work, a barrel of blades
	F.append(_f("shop_counter", Vector3(2.4, 0, 0.6), 90.0, {"w": 2.0, "wood": "#6a4a2e"}))
	F.append(_f("weapon_rack_town", Vector3(w * 0.5 - 0.25, 0, -1.4), -90.0))
	F.append(_f("weapon_barrel", Vector3(1.4, 0, zf - 0.6), 0.0))
	F.append(_f("armor_stand", Vector3(w * 0.5 - 0.6, 0, 1.4), -90.0, {"seed": 3}))
	F.append(_f("crate", Vector3(w * 0.5 - 0.5, 0, zb + 0.5), 15.0, {"seed": 4}))
	F.append(_f("barrel", Vector3(w * 0.5 - 1.2, 0, zb + 0.4), 0.0, {"seed": 5}))
	F.append(_f("sacks", Vector3(-0.7, 0, zb + 0.45), 0.0))
	F.append(_f("lantern_hanging", Vector3(1.6, 3.08, 0.4), 0.0))
	S2.append(_s(SMITHY_ANVIL + Vector3(0, 0, -0.66), SMITHY_ANVIL + Vector3(0, 0.8, 0.2), "hammer", "smith"))
	S2.append(_s(Vector3(3.2, 0, 0.6), Vector3(2.0, 1, 0.6), "idle", "keeper"))
	S2.append(_s(Vector3(1.4, 0, 1.2), Vector3(2.4, 1, 0.6), "talk", "customer"))
	S2.append(_s(Vector3(3.0, 0, -1.6), Vector3(w * 0.5, 1, -1.4), "inspect", "customer"))


# --- outdoors ---------------------------------------------------------------------------

## Outdoor props per district (world coordinates). Furnishings types.
static func props(did: String) -> Array:
	var L := []
	var c := centre(did)
	match did:
		"market":
			L.append({"type": "fountain", "pos": Vector3(-4, 0, -7)})
			var stalls := [[Vector3(-9.5, 0, -3.8), 20.0, "produce", "#6e2a22"], [Vector3(1.5, 0, -3.6), -15.0, "pots", "#3e4a5a"],
				[Vector3(-10, 0, -10.5), 160.0, "cloth", "#6a5a2e"], [Vector3(2.0, 0, -10.8), 200.0, "produce", "#4a5a2e"]]
			var i := 0
			for s in stalls:
				i += 1
				L.append({"type": "market_stall", "pos": s[0], "rot": s[1], "params": {"seed": i, "goods": s[2], "cloth": s[3]}})
			L.append({"type": "noticeboard", "pos": Vector3(-10.5, 0, 0.2), "rot": 0.0, "name": "Notice Board"})
			L.append({"type": "bench", "pos": Vector3(-6.5, 0, -2.6), "rot": 0.0})
			L.append({"type": "bench", "pos": Vector3(-1.0, 0, -11.6), "rot": 180.0})
			L.append({"type": "cart", "pos": Vector3(-13.0, 0, -12.0), "rot": 40.0})
			# the Brask caravan camped by the west road
			L.append({"type": "wagon", "pos": Vector3(-20.5, 0, 20.5), "rot": 80.0, "params": {"cloth": "#8a6a3a"}, "name": "Brask Caravan"})
			L.append({"type": "wagon", "pos": Vector3(-14.0, 0, 21.0), "rot": 100.0, "params": {"cloth": "#6a3a2a", "seed": 2}, "name": "Brask Caravan"})
			L.append({"type": "crate", "pos": Vector3(-17.4, 0, 19.0), "rot": 20.0, "params": {"seed": 3}})
			L.append({"type": "barrel", "pos": Vector3(-16.6, 0, 19.4), "params": {"seed": 8}})
			L.append({"type": "campfire", "pos": Vector3(-17.2, 0, 22.0)})
			L.append({"type": "garden", "pos": Vector3(-15.0, 0, 19.4), "params": {"w": 4.5, "d": 2.0}})
			for p in [Vector3(-12, 0, 4.6), Vector3(0.6, 0, 4.6), Vector3(10, 0, -0.6), Vector3(-14, 0, -1), Vector3(5.4, 0, -12.6), Vector3(-16, 0, 4.6)]:
				L.append({"type": "street_lamp", "pos": p, "lamp": true})
			for t in [[-21.5, -10.0, "oak"], [21.5, -21.0, "maple"], [-21.5, 6.0, "birch"], [21.0, 20.5, "oak"], [8.5, 21.0, "maple"], [-6.0, -21.5, "birch"], [13.0, -22.0, "oak"]]:
				i += 1
				L.append({"type": "tree_autumn", "pos": Vector3(t[0], 0, t[1]), "rot": float(i * 47 % 360), "params": {"seed": i, "kind": t[2]}})
		"lantern":
			L.append({"type": "garden_wall", "pos": Vector3(64, 0, -8.6), "rot": 0.0, "params": {"len": 9.6, "gate": 0.0, "h": 1.7}})
			L.append({"type": "garden_wall", "pos": Vector3(59.2, 0, -10.0), "rot": 90.0, "params": {"len": 3.0, "h": 1.7}})
			L.append({"type": "garden_wall", "pos": Vector3(68.8, 0, -10.0), "rot": 90.0, "params": {"len": 3.0, "h": 1.7}})
			L.append({"type": "red_lamp", "pos": Vector3(65.2, 2.4, -8.4), "rot": 0.0, "params": {"col": "#a8303a"}, "lamp": true, "lamp_col": Color(1.0, 0.35, 0.4), "small": true})
			L.append({"type": "bush", "pos": Vector3(61.0, 0, -9.6)})
			L.append({"type": "bush", "pos": Vector3(67.2, 0, -9.7), "params": {"seed": 3}})
			L.append({"type": "vase", "pos": Vector3(62.6, 0, -9.8), "params": {"col": "#6a6a6a"}})
			L.append({"type": "trough", "pos": Vector3(44.0, 0, -2.0), "rot": 0.0})
			L.append({"type": "barrel", "pos": Vector3(42.8, 0, -2.6), "params": {"seed": 11}})
			L.append({"type": "barrel", "pos": Vector3(43.4, 0, -3.2), "params": {"seed": 12}})
			L.append({"type": "bench", "pos": Vector3(31.5, 0, -2.4), "rot": 0.0})
			L.append({"type": "cart", "pos": Vector3(26.5, 0, -3.0), "rot": -30.0})
			for p in [Vector3(33, 0, 4.6), Vector3(47, 0, -2.6), Vector3(53, 0, 4.6), Vector3(62, 0, -2.6), Vector3(70, 0, 4.6), Vector3(26, 0, -2.6), Vector3(47.6, 0, 18)]:
				L.append({"type": "street_lamp", "pos": p, "lamp": true})
			var i := 20
			for t in [[26.0, -23.0, "maple"], [70.5, -22.5, "oak"], [70.5, 21.5, "birch"], [25.5, 21.0, "oak"], [53.5, -21.5, "maple"]]:
				i += 1
				L.append({"type": "tree_autumn", "pos": Vector3(t[0], 0, t[1]), "rot": float(i * 47 % 360), "params": {"seed": i, "kind": t[2]}})
		"ironhand":
			L.append({"type": "pond", "pos": Vector3(POND["c"].x, 0, POND["c"].y), "params": {"rx": POND["rx"], "rz": POND["rz"]}})
			L.append({"type": "thicket", "pos": HIDDEN_ENTRANCE + Vector3(0, 0, 0.9), "params": {"rx": 2.4, "rz": 1.8, "opening": true, "seed": 5}, "name": "A thicket by the pond", "entrance": true})
			L.append({"type": "thicket", "pos": Vector3(-21.4, 0, 30.5), "params": {"rx": 1.6, "rz": 1.4, "seed": 6}})
			L.append({"type": "tree_autumn", "pos": Vector3(-11.5, 0, 25.8), "params": {"seed": 3, "kind": "birch"}})
			L.append({"type": "tree_autumn", "pos": Vector3(-21.0, 0, 34.5), "params": {"seed": 8, "kind": "oak", "scale": 1.2}})
			L.append({"type": "reeds", "pos": Vector3(-15, 0, 29), "params": {"n": 10, "rx": 3.2, "rz": 2.2, "arc": [PI * 1.1, PI * 1.6]}})
			# the smithy yard between the forge and the lane
			L.append({"type": "anvil", "pos": Vector3(0.6, 0, 38.0), "rot": 30.0})
			L.append({"type": "woodpile", "pos": Vector3(-1.6, 0, 45.6), "rot": 0.0})
			L.append({"type": "barrel", "pos": Vector3(-1.4, 0, 34.8), "params": {"seed": 21}})
			L.append({"type": "barrel", "pos": Vector3(-0.8, 0, 34.4), "params": {"seed": 22}})
			L.append({"type": "trough", "pos": Vector3(1.0, 0, 42.6), "rot": 90.0})
			L.append({"type": "cart", "pos": Vector3(1.2, 0, 31.5), "rot": 10.0})
			L.append({"type": "pen", "pos": Vector3(21.0, 0, 64.0), "rot": 0.0, "params": {"w": 4.5, "d": 5.0, "gate": 0.0}})
			L.append({"type": "horse", "pos": Vector3(21.0, 0, 64.6), "rot": 200.0, "params": {"seed": 3}, "animal": true})
			L.append({"type": "field", "pos": Vector3(-12.0, 0, 68.5), "params": {"w": 14.0, "d": 5.5}})
			L.append({"type": "field", "pos": Vector3(12.0, 0, 69.0), "params": {"w": 10.0, "d": 4.5, "stubble": false}})
			L.append({"type": "haystack", "pos": Vector3(19.5, 0, 70.0)})
			L.append({"type": "garden", "pos": Vector3(-14.5, 0, 57.6), "params": {"w": 3.0, "d": 3.6, "seed": 4}})
			L.append({"type": "fence", "pos": Vector3(-12.6, 0, 62.4), "rot": 0.0, "params": {"len": 5.0}})
			for p in [Vector3(1.8, 0, 36.6), Vector3(6.2, 0, 50.0), Vector3(6.2, 0, 28.0), Vector3(1.8, 0, 62.0), Vector3(16, 0, 48.4)]:
				L.append({"type": "street_lamp", "pos": p, "lamp": true})
			var i := 40
			for t in [[-22.0, 70.0, "oak"], [22.5, 26.0, "maple"], [-22.0, 53.0, "birch"], [9.5, 26.5, "oak"], [22.0, 50.0, "birch"], [-3.0, 70.5, "maple"]]:
				i += 1
				L.append({"type": "tree_autumn", "pos": Vector3(t[0], 0, t[1]), "rot": float(i * 47 % 360), "params": {"seed": i, "kind": t[2]}})
			L.append({"type": "signpost", "pos": Vector3(6.4, 0, 70.0), "rot": 90.0})
		"harbour":
			L.append({"type": "quay_wall", "pos": Vector3(48, 0, SEA_Z), "params": {"len": 48.0, "depth": 2.0}})
			L.append({"type": "pier", "pos": Vector3(40, 0.05, SEA_Z - 0.4), "params": {"len": 11.0, "w": 2.6}})
			L.append({"type": "pier", "pos": Vector3(58, 0.05, SEA_Z - 0.4), "params": {"len": 9.0, "w": 2.2}})
			L.append({"type": "ship", "pos": Vector3(46.2, -0.9, 66.0), "rot": 0.0, "params": {"len": 13.0}, "name": "The Brine Hart (a trading cog)"})
			L.append({"type": "rowboat", "pos": Vector3(55.4, -0.45, 63.0), "rot": 10.0})
			L.append({"type": "rowboat", "pos": Vector3(61.0, -0.45, 64.5), "rot": -14.0, "params": {"seed": 2}})
			L.append({"type": "rowboat", "pos": Vector3(36.6, -0.45, 62.5), "rot": 170.0, "params": {"seed": 3}})
			L.append({"type": "crane", "pos": Vector3(51.5, 0, 55.6), "rot": 0.0, "name": "Harbour crane"})
			for x in [27.0, 33.0, 45.0, 52.0, 63.0, 70.0]:
				L.append({"type": "bollard", "pos": Vector3(x, 0, SEA_Z - 0.55)})
			for k in 7:
				L.append({"type": "crate", "pos": Vector3(42.5 + (k % 3) * 0.8, 0, 50.6 + (k / 3) * 0.8), "rot": float(k * 21), "params": {"seed": 70 + k}})
			for k in 5:
				L.append({"type": "barrel", "pos": Vector3(56.5 + (k % 3) * 0.7, 0, 50.4 + (k / 3) * 0.7), "params": {"seed": 80 + k}})
			L.append({"type": "nets", "pos": Vector3(60.0, 0, 48.6), "rot": 0.0})
			L.append({"type": "rope_coil", "pos": Vector3(48.0, 0, 57.0)})
			L.append({"type": "rope_coil", "pos": Vector3(38.4, 0, 57.4)})
			L.append({"type": "sacks", "pos": Vector3(47.6, 0, 50.2), "rot": 30.0})
			# Bram Hale's pens for the working animals, by the menagerie
			L.append({"type": "pen", "pos": Vector3(29.0, 0, 53.4), "rot": 0.0, "params": {"w": 6.0, "d": 4.6, "gate": 1.2}, "name": "Bram Hale's paddock"})
			L.append({"type": "horse", "pos": Vector3(27.6, 0, 53.0), "rot": 70.0, "params": {"seed": 1}, "animal": true})
			L.append({"type": "horse", "pos": Vector3(30.5, 0, 54.2), "rot": 250.0, "params": {"seed": 2}, "animal": true})
			L.append({"type": "pen", "pos": Vector3(35.6, 0, 53.6), "rot": 0.0, "params": {"w": 4.2, "d": 4.2, "gate": 0.0}, "name": "Goat and pig pen"})
			L.append({"type": "goat", "pos": Vector3(34.8, 0, 53.0), "rot": 30.0, "params": {"seed": 1}, "animal": true})
			L.append({"type": "goat", "pos": Vector3(36.4, 0, 54.6), "rot": 200.0, "params": {"seed": 2}, "animal": true})
			L.append({"type": "pig", "pos": Vector3(36.4, 0, 52.6), "rot": 120.0, "animal": true})
			L.append({"type": "kennel", "pos": Vector3(25.6, 0, 48.6), "rot": 90.0})
			L.append({"type": "dog", "pos": Vector3(26.8, 0, 49.2), "rot": 100.0, "params": {"seed": 1}, "animal": true})
			L.append({"type": "dog", "pos": Vector3(27.4, 0, 48.2), "rot": 60.0, "params": {"seed": 2}, "animal": true})
			L.append({"type": "cow", "pos": Vector3(25.8, 0, 42.2), "rot": 80.0, "animal": true})
			for k in 4:
				L.append({"type": "hen", "pos": Vector3(33.2 + k * 0.5, 0, 48.6 + (k % 2) * 0.6), "rot": float(k * 80), "params": {"seed": k}, "animal": true})
			L.append({"type": "cage", "pos": Vector3(35.2, 0, 41.0), "rot": 0.0, "params": {"animal": "bear", "w": 2.4, "d": 1.9, "h": 1.7, "scale": 0.9}, "name": "A bear in a travelling cage"})
			L.append({"type": "perch", "pos": Vector3(27.6, 0, 40.4), "rot": 30.0})
			for p in [Vector3(48, 0, 44.2), Vector3(52, 0, 30.0), Vector3(62, 0, 44.2), Vector3(37, 0, 44.2), Vector3(64.6, 2.4, 39.85), Vector3(26.6, 0, 47.8), Vector3(57.5, 0, 57.4)]:
				if p.y > 0.0:
					L.append({"type": "red_lamp", "pos": p, "rot": 0.0, "lamp": true, "lamp_col": Color(1.0, 0.3, 0.22), "small": true})
				else:
					L.append({"type": "street_lamp", "pos": p, "lamp": true})
			var i := 60
			for t in [[70.5, 24.5, "maple"], [24.5, 25.0, "oak"]]:
				i += 1
				L.append({"type": "tree_autumn", "pos": Vector3(t[0], 0, t[1]), "rot": float(i * 47 % 360), "params": {"seed": i, "kind": t[2]}})
	# a drift of fallen leaves along the roads of every district
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(did)
	for k in 14:
		var p := c + Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-22, 22))
		if is_sea(p.x, p.z):
			continue
		L.append({"type": "leaf_litter", "pos": p, "rot": rng.randf() * 360.0, "params": {"r": rng.randf_range(0.8, 1.6), "n": 14, "seed": k}, "decal": true})
	return L
