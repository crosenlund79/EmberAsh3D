class_name VillageSim
extends Node
## Pilot 002: life in the village outside the smithy. Pure simulation, like
## Pilot 001's Sim (whose Actor and Anim it reuses): it never looks at what
## is rendered. Villagers walk the lanes, linger at the well, the stalls and
## the notice board, and go in and out of houses and the tavern. Inside a
## building they keep their activity and pose; whether anyone draws them is
## decided by the presentation layer (PeopleView) from the selected building.
##
## Several copies of the village block (benchmark "settlement" scenarios)
## share one navigation grid: villagers move in block coordinates and carry a
## tile offset.

class Villager:
	extends Sim.Actor
	var inside := ""          # building id, "" = outdoors
	var home := ""
	var role := ""
	var tile := Vector3.ZERO
	var spot := ""
	var lantern := false
	var stay := 0.0


const CELL := 0.5
var org := Vector2.ZERO
var size := Vector2i.ZERO
var grid := AStarGrid2D.new()
var actors: Array = []
var buildings := {}           # id -> Building (block coordinates; tile 0)
var pois := {}                # name -> {pos, face, anim}
var reserved := {}
var night := false
var paused := false
var rng := RandomNumberGenerator.new()
var time := 0.0


func setup(blds: Array, props: Array, population: int, tiles: Array) -> void:
	rng.seed = 2026
	for b in blds:
		buildings[(b as Building).id] = b
	_build_grid(props)
	_build_pois(props)
	var looks := _looks()
	var homes := ["miller", "weaver", "reeve", "chandler", "cooper", "tavern"]
	for t in tiles:
		for i in population:
			var v := Villager.new()
			var L: Dictionary = looks[i % looks.size()]
			v.id = "%s_%d_%d" % [L["id"], i, tiles.find(t)]
			v.data = L.duplicate(true)
			if i >= looks.size():
				v.data["name"] = L["name"] + " (%d)" % (i / looks.size() + 1)
			v.dims = Body.dims(L["look"])
			v.loadout = (L["loadout"] as Dictionary).duplicate()
			v.base_main = v.loadout.get("main", "")
			v.role = L.get("role", "")
			v.home = L.get("home", homes[i % homes.size()])
			v.tile = t
			v.phase = rng.randf() * TAU
			v.speed = 1.0 * clampf(v.dims["hip_h"] / 0.9, 0.65, 1.1) * rng.randf_range(0.88, 1.08)
			v.holds_main = v.base_main != ""
			v.upright_left = DemoData.ITEMS.get(v.base_main, {}).get("hand", "r") == "l"
			v.lantern = v.role == "watch"
			# start somewhere sensible
			var keys := pois.keys()
			var k: String = keys[rng.randi_range(0, keys.size() - 1)]
			v.pos = _free_near(pois[k]["pos"] + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
			v.state = "idle"
			v.timer = rng.randf_range(1.0, 6.0)
			v.face = v.pos + Vector3(0, 1, 1)
			v.pose = Anim.target("idle", v, 0.0)
			actors.append(v)


# --- the people of the village -----------------------------------------------

func _looks() -> Array:
	var tunic := "tunic_linen"
	return [
		{"id": "watch", "name": "Hale the Watchman", "title": "Keeps the night watch", "cls": "Watch", "race": "Human", "role": "watch", "home": "reeve",
			"look": {"build": "heavy", "female": false, "skin": "#c8946e", "hair": "short", "hair_col": "#3a2a1e", "beard": "short", "armor": "leather", "shirt": "#5a4a3a", "cloak": "#3a3e48"},
			"loadout": {"armour": "gambeson", "head": "helm_iron", "main": "spear", "cloak": "cloak"}},
		{"id": "priest", "name": "Sister Aldis", "title": "Keeper of the wayside shrine", "cls": "Cleric", "race": "Human", "home": "chandler",
			"look": {"build": "slim", "female": true, "skin": "#e6c4a2", "hair": "bun", "hair_col": "#7a6a5a", "beard": "none", "armor": "robe", "shirt": "#8a8270", "cloak": "#5a5446"},
			"loadout": {"armour": "robe_scholar", "main": "mace_dawn", "cloak": "cloak"}},
		{"id": "hedge", "name": "Old Corwin", "title": "Hedge-wizard, mends wards for coin", "cls": "Wizard", "race": "Human", "home": "weaver",
			"look": {"build": "slim", "female": false, "skin": "#d8b494", "hair": "long", "hair_col": "#c8c4bc", "beard": "long", "beard_col": "#d0ccc4", "armor": "robe", "shirt": "#3e3a52", "cloak": "#2e2c3e"},
			"loadout": {"armour": "robe_scholar", "main": "staff_ashwood", "head": "hat_wizard"}},
		{"id": "stranger", "name": "A hooded stranger", "title": "Nobody knows where they came from", "cls": "?", "race": "?", "home": "tavern",
			"look": {"build": "average", "female": false, "skin": "#b88c6c", "hair": "short", "hair_col": "#1e1814", "beard": "stubble", "armor": "leather", "shirt": "#2e2a2a", "cloak": "#22201e"},
			"loadout": {"armour": "jerkin_leather", "main": "blade_hollow", "head": "hood_leather", "cloak": "cloak"}},
		{"id": "miller", "name": "Dunstan Miller", "title": "Miller", "cls": "Villager", "race": "Human", "home": "miller",
			"look": {"build": "heavy", "female": false, "skin": "#e0b08a", "hair": "bald_fringe", "hair_col": "#8a7a6a", "beard": "short", "armor": "cloth", "shirt": "#b8a888"},
			"loadout": {"armour": "apron_smith"}},
		{"id": "millerwife", "name": "Agnes Miller", "title": "Bakes for the market", "cls": "Villager", "race": "Human", "home": "miller",
			"look": {"build": "average", "female": true, "skin": "#e8c0a0", "hair": "braid", "hair_col": "#6a4426", "beard": "none", "armor": "cloth", "shirt": "#7a4a3a"},
			"loadout": {"armour": tunic}},
		{"id": "weaver", "name": "Maud Weaver", "title": "Weaver", "cls": "Villager", "race": "Human", "home": "weaver",
			"look": {"build": "slim", "female": true, "skin": "#d8a884", "hair": "long", "hair_col": "#2e2018", "beard": "none", "armor": "cloth", "shirt": "#4e5a6a"},
			"loadout": {"armour": tunic, "head": "hood_wool"}},
		{"id": "reeve", "name": "Osric the Reeve", "title": "Keeps the tallies", "cls": "Villager", "race": "Human", "home": "reeve",
			"look": {"build": "average", "female": false, "skin": "#d4a07c", "hair": "cropped", "hair_col": "#4a3a2a", "beard": "short", "armor": "cloth", "shirt": "#5e3a2e", "cloak": "#3e2a22"},
			"loadout": {"armour": "gambeson", "cloak": "cloak"}},
		{"id": "chandler", "name": "Wat Chandler", "title": "Candles and lamp oil", "cls": "Villager", "race": "Halfling", "home": "chandler",
			"look": {"build": "halfling", "female": false, "skin": "#e4bc96", "hair": "curly", "hair_col": "#8a5a2e", "beard": "none", "armor": "cloth", "shirt": "#7a6a3a"},
			"loadout": {"armour": tunic}},
		{"id": "cooper", "name": "Bryn Cooper", "title": "Cooper", "cls": "Villager", "race": "Dwarf", "home": "cooper",
			"look": {"build": "dwarf", "female": false, "skin": "#c8966e", "hair": "short", "hair_col": "#4a2e1e", "beard": "braided", "beard_col": "#5a3622", "armor": "leather", "shirt": "#5a4e3a"},
			"loadout": {"armour": "jerkin_leather"}},
		{"id": "girl", "name": "Elsie", "title": "The reeve's daughter, runs errands", "cls": "Villager", "race": "Human", "home": "reeve",
			"look": {"build": "halfling", "female": true, "skin": "#ecc8a6", "hair": "ponytail", "hair_col": "#a86a34", "beard": "none", "armor": "cloth", "shirt": "#6a7a4a"},
			"loadout": {"armour": tunic}},
		{"id": "farmer", "name": "Gil Thatcher", "title": "Farmhand", "cls": "Villager", "race": "Human", "home": "cooper",
			"look": {"build": "average", "female": false, "skin": "#b8805e", "hair": "short", "hair_col": "#5a3a22", "beard": "stubble", "armor": "cloth", "shirt": "#6a5e44"},
			"loadout": {"armour": tunic, "head": "hood_wool"}},
		{"id": "innkeep", "name": "Mother Hulda", "title": "Keeps the Banked Coals", "cls": "Villager", "race": "Human", "home": "tavern", "role": "tavern",
			"look": {"build": "heavy", "female": true, "skin": "#e4b894", "hair": "bun", "hair_col": "#4a3428", "beard": "none", "armor": "cloth", "shirt": "#6e3e30"},
			"loadout": {"armour": "apron_smith"}},
		{"id": "pedlar", "name": "Fenn the Pedlar", "title": "Sells ribbons and gossip", "cls": "Villager", "race": "Human", "home": "tavern",
			"look": {"build": "slim", "female": false, "skin": "#c89a7a", "hair": "curly", "hair_col": "#2a2018", "beard": "short", "armor": "cloth", "shirt": "#5a4a6a", "cloak": "#6a5030"},
			"loadout": {"armour": tunic, "back": "pack", "cloak": "cloak"}},
	]


# --- navigation ----------------------------------------------------------------

func _build_grid(props: Array) -> void:
	var block: Rect2 = VillageData.BLOCK
	org = block.position
	size = Vector2i(int(block.size.x / CELL), int(block.size.y / CELL))
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var R := {"well": 1.2, "market_stall": 1.5, "cart": 1.3, "trough": 0.9, "tree": 0.7, "tree_pine": 0.6, "bush": 0.6,
		"haystack": 1.1, "bench": 0.6, "noticeboard": 0.5, "street_lamp": 0.3, "barrel": 0.4, "crate": 0.45, "woodpile": 0.9, "signpost": 0.3}
	for x in size.x:
		for y in size.y:
			var w := cell_world(Vector2i(x, y))
			var p := Vector3(w.x, 0, w.y)
			var solid := false
			for id in buildings:
				if (buildings[id] as Building).contains_xz(p, 0.6):
					solid = true
			if not solid:
				for e in props:
					var t: String = e["type"]
					var ep: Vector3 = e["pos"]
					if R.has(t):
						if Vector2(ep.x - p.x, ep.z - p.z).length() < R[t] + 0.15:
							solid = true
							break
					elif t == "garden" or t == "fence":
						var prm: Dictionary = e.get("params", {})
						var hw: float = prm.get("w", prm.get("len", 3.0)) * 0.5 + 0.2
						var hd: float = prm.get("d", 0.2) * 0.5 + 0.2
						var l := Basis(Vector3.UP, -deg_to_rad(e.get("rot", 0.0))) * (p - ep)
						if absf(l.x) < hw and absf(l.z) < hd:
							solid = true
							break
			if solid:
				grid.set_point_solid(Vector2i(x, y), true)
	for id in buildings:
		var c := cell_of((buildings[id] as Building).door_out)
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var q := c + Vector2i(dx, dy)
				if grid.is_in_boundsv(q):
					grid.set_point_solid(q, false)


func cell_world(c: Vector2i) -> Vector2:
	return org + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func cell_of(p: Vector3) -> Vector2i:
	var v := ((Vector2(p.x, p.z) - org) / CELL).floor()
	return Vector2i(clampi(int(v.x), 0, size.x - 1), clampi(int(v.y), 0, size.y - 1))


func _free_near(p: Vector3) -> Vector3:
	var c := cell_of(p)
	for r in 8:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
					var w := cell_world(q)
					return Vector3(w.x, 0, w.y)
	return p


func _path(from: Vector3, to: Vector3) -> Array:
	var ids := grid.get_id_path(cell_of(from), cell_of(to), true)
	var pts := []
	for c in ids:
		var w := cell_world(c)
		pts.append(Vector3(w.x, 0, w.y))
	if pts.size() > 0:
		pts[pts.size() - 1] = to
	else:
		pts.append(to)
	var out := [from]
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not _clear(out[out.size() - 1], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j + 1
	out.remove_at(0)
	return out


func _clear(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) / (CELL * 0.5)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / maxf(1.0, float(n)))
		if grid.is_point_solid(cell_of(p)):
			return false
	return true


# --- places to be ----------------------------------------------------------------

func _build_pois(props: Array) -> void:
	var n := 0
	for e in props:
		var t: String = e["type"]
		var p: Vector3 = e["pos"]
		var bas := Basis(Vector3.UP, deg_to_rad(e.get("rot", 0.0)))
		match t:
			"well":
				for a in 4:
					var d := Vector3(sin(a * 1.57 + 0.4), 0, cos(a * 1.57 + 0.4))
					_poi("well_%d" % a, p + d * 1.55, p + Vector3(0, 0.8, 0), ["talk", "idle", "inspect", "talk"][a])
			"market_stall":
				n += 1
				_poi("stall_%d_a" % n, p + bas * Vector3(-0.5, 0, 1.6), p + bas * Vector3(-0.5, 0.9, 0), "inspect")
				_poi("stall_%d_b" % n, p + bas * Vector3(0.7, 0, 1.7), p + bas * Vector3(0.6, 0.9, 0), "talk")
			"noticeboard":
				_poi("notice", p + bas * Vector3(0, 0, 1.2), p + Vector3(0, 1.4, 0), "inspect")
			"bench", "trough", "cart":
				n += 1
				_poi("%s_%d" % [t, n], p + bas * Vector3(0, 0, 1.3), p + Vector3(0, 0.6, 0), "idle")
			"garden":
				n += 1
				_poi("garden_%d" % n, p + bas * Vector3(0, 0, -(e.get("params", {}).get("d", 3.0) * 0.5 + 0.6)), p, "inspect")
	# a few places on the square just to stand and talk
	for i in 6:
		var a := i * TAU / 6.0
		_poi("square_%d" % i, Vector3(1.0 + cos(a) * 4.2, 0, 11.2 + sin(a) * 3.2), Vector3(1.0, 1.0, 11.2), ["talk", "watch", "idle"][i % 3])
	# watch route: lamp posts
	for e in props:
		if e.get("lamp", false):
			n += 1
			_poi("lamp_%d" % n, e["pos"] + Vector3(0.9, 0, 0.6), e["pos"] + Vector3(0, 1.6, 0), "watch")


func _poi(k: String, p: Vector3, f: Vector3, anim: String) -> void:
	p = _free_near(p)
	pois[k] = {"pos": p, "face": f, "anim": anim}


# --- behaviour --------------------------------------------------------------------

func set_night(v: bool) -> void:
	night = v
	# break off whatever they are doing at dusk / dawn, staggered
	for a in actors:
		var v2: Villager = a
		v2.timer = minf(v2.timer, rng.randf_range(0.5, 9.0))


func _process(delta: float) -> void:
	if paused:
		return
	delta = minf(delta, 0.1)
	time += delta
	for a in actors:
		_update(a, delta)


func _choose(v: Villager) -> void:
	reserved.erase(v.spot)
	v.spot = ""
	if v.inside != "":
		# leave the building
		var b: Building = buildings[v.inside]
		if night and v.role != "watch" and rng.randf() < 0.85:
			_stay_inside(v, b, rng.randf_range(20.0, 50.0))
			return
		v.inside = ""
		v.pos = _free_near(b.door_out)
		v.yaw = b.rotation.y
	if night:
		if v.role == "watch":
			_go_poi(v, _pick(["lamp_"]))
			return
		var dest := v.home
		if rng.randf() < 0.35 or v.home == "tavern":
			dest = "tavern"
		_go_building(v, dest)
		return
	if v.role == "tavern" and rng.randf() < 0.7:
		_go_building(v, "tavern")
		return
	var r := rng.randf()
	if r < 0.28:
		var ids := buildings.keys().filter(func(k): return k != "smithy" and k != "barn")
		_go_building(v, v.home if rng.randf() < 0.5 else ids[rng.randi_range(0, ids.size() - 1)])
	else:
		_go_poi(v, _pick(["well", "stall", "notice", "square", "bench", "trough", "garden", "cart"]))


func _pick(prefixes: Array) -> String:
	var free := []
	for k in pois:
		if reserved.has(k):
			continue
		for p in prefixes:
			if (k as String).begins_with(p):
				free.append(k)
				break
	if free.is_empty():
		return ""
	return free[rng.randi_range(0, free.size() - 1)]


func _go_poi(v: Villager, k: String) -> void:
	if k == "":
		v.state = "idle"
		v.timer = 3.0
		return
	reserved[k] = v.id
	v.spot = k
	v.goal = k
	v.path = _path(v.pos, pois[k]["pos"])
	v.state = "walk"
	v.t = 0.0


func _go_building(v: Villager, bid: String) -> void:
	if not buildings.has(bid):
		_go_poi(v, _pick(["square"]))
		return
	v.goal = "@" + bid
	v.path = _path(v.pos, (buildings[bid] as Building).door_out)
	v.state = "walk"
	v.t = 0.0


func _stay_inside(v: Villager, b: Building, dur: float) -> void:
	var spots := VillageData.interior_spots(b.data)
	var pick := -1
	var order := range(spots.size())
	order.shuffle()
	for i in order:
		var k := "%s#%d#%s" % [b.id, i, str(v.tile)]
		if not reserved.has(k):
			pick = i
			reserved[k] = v.id
			v.spot = k
			break
	v.inside = b.id
	if pick < 0:
		pick = 0
	var s: Dictionary = spots[pick]
	if v.role == "tavern" and b.id == "tavern":
		s = spots[0]
	v.pos = b.to_world(s["pos"])
	v.face = b.to_world(s["face"])
	v.state = s["anim"]
	v.t = 0.0
	v.timer = dur
	v.path.clear()


func _update(v: Villager, dt: float) -> void:
	v.t += dt
	var target_yaw := v.yaw
	if v.state == "walk":
		if v.path.is_empty():
			if (v.goal as String).begins_with("@"):
				var b: Building = buildings[(v.goal as String).substr(1)]
				_stay_inside(v, b, rng.randf_range(14.0, 40.0) * (2.5 if night else 1.0))
			else:
				var P0: Dictionary = pois.get(v.goal, {})
				v.state = P0.get("anim", "idle")
				v.face = P0.get("face", v.pos + Vector3(0, 1, 1))
				v.timer = rng.randf_range(7.0, 18.0)
				v.t = 0.0
		else:
			var tgt: Vector3 = v.path[0]
			var d := tgt - v.pos
			d.y = 0
			var step := v.speed * dt
			if d.length() <= step:
				v.pos = tgt
				v.path.remove_at(0)
			else:
				v.pos += d.normalized() * step
				target_yaw = atan2(d.x, d.z)
			v.walk_phase += step / Sim.stride_len(v.dims) * TAU
	else:
		target_yaw = atan2(v.face.x - v.pos.x, v.face.z - v.pos.z)
		v.timer -= dt
		if v.timer <= 0.0:
			_choose(v)
	v.yaw = lerp_angle(v.yaw, target_yaw, 1.0 - exp(-dt * 7.0))
	# the pose target is cheap; PeopleView only applies it to drawn rigs
	var tp := Anim.target(v.state, v, v.t)
	# walking follows the cycle almost directly: a slow blend shrinks and
	# delays the leg swing, so the feet would slide (Operation 003 fix)
	var k := 1.0 - exp(-dt * (30.0 if v.state == "walk" else 9.0))
	for b in tp:
		if b == "_bob":
			v.pose[b] = lerpf(v.pose.get(b, 0.0), tp[b], k)
		else:
			v.pose[b] = (v.pose.get(b, Vector3.ZERO) as Vector3).lerp(tp[b], k)


func count_inside(bid: String) -> Array:
	var out := []
	for a in actors:
		if (a as Villager).inside == bid and (a as Villager).tile == Vector3.ZERO:
			out.append(a)
	return out
