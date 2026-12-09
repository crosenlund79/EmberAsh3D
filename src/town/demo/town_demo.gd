class_name TownDemo
extends Node
## Operation 003 TEMPORARY DEMO BEHAVIOUR. Moves the people of TownWorld so
## the town looks inhabited. It stands in for systems that do not exist yet
## and implements none of their rules:
##   - townsfolk walk the roads (back and forth along a lane), stand at
##     stalls, the caravan's fire, the quays and the paddocks;
##   - every functional establishment has its keeper and a few people at the
##     spots of its furnished floors, alternating their spot's activity with
##     idling and talk;
##   - the Underforge's servants keep to their places; three of the four
##     cells hold a bound captive in a fixed pose (no prisoner behaviour);
##   - the protagonist is at the anvil above or the furnace below, and
##     changes form or goes below when the demo controls say so;
##   - the inner voice speaks a line now and then (text only).
## Only world state is written (positions, activity, pose targets); nothing
## here reads what is rendered, selected or looked at.

signal voice(line: String, speaker: String)

var world: TownWorld
var rng := RandomNumberGenerator.new()
var voice_t := 6.0
var _vi := {"human": 0, "necro": 0}
var _prot_i := 0
## Benchmarking only (Operation 004, `--crowd=N`): N times the walkers on
## every demo route, to measure larger populations. Not a game option.
var crowd := 1

## Lanes the passers-by walk: [points, closed ring, walkers, lane half-offset].
const ROUTES := [
	[[Vector3(-22, 0, 2), Vector3(70, 0, 2)], false, 8, 0.9],                       # High Street
	[[Vector3(-2, 0, -22), Vector3(-2, 0, -14.5)], false, 2, 0.4],                  # North Road
	[[Vector3(4, 0, 4), Vector3(4, 0, 70)], false, 4, 0.5],                         # Smith's Lane
	[[Vector3(50, 0, 4), Vector3(50, 0, 47)], false, 3, 0.6],                       # Harbour Road
	[[Vector3(6, 0, 46), Vector3(70, 0, 46)], false, 4, 0.6],                       # Quay Street
	[[Vector3(40, 0, 53.6), Vector3(70, 0, 53.6)], false, 3, 0.3],                  # the quay apron
]


func setup(w: TownWorld) -> void:
	world = w
	rng.seed = 30031
	world.form_changed.connect(_on_form)
	_protagonist()
	var pool := TownCast.pool()
	var fine := TownCast.fine_pool()
	var n := 0
	# passers-by
	var square := []
	for k in 12:
		var a := TAU * k / 12.0
		square.append(Vector3(-4 + cos(a) * 5.2, 0, -7 + sin(a) * 3.7))
	var routes: Array = ROUTES.duplicate()
	routes.append([square, true, 4, 0.0])
	for r in routes:
		for i in int(r[2]) * crowd:
			n += 1
			var L: Dictionary = pool[n % pool.size()]
			var p := _person("walker_%d" % n, L, "walker")
			p.route = r[0]
			var closed: bool = r[1]
			var off := (rng.randf() * 2.0 - 1.0) * float(r[3])
			var seg := rng.randi_range(0, p.route.size() - (1 if closed else 2))
			var t := rng.randf()
			var a: Vector3 = p.route[seg]
			var b: Vector3 = p.route[(seg + 1) % p.route.size()]
			p.set_meta("closed", closed)
			p.set_meta("off", off)
			p.route_i = (seg + 1) % p.route.size()
			p.route_dir = 1
			p.pos = _lane(a.lerp(b, t), a, b, off)
			p.state = "walk"
			p.wait = rng.randf_range(4.0, 25.0)
			if n == 3:
				p.role = "watch"
				p.title = "The town watch"
				p.name = "A watchman"
				p.loadout = {"armour": "gambeson", "head": "helm_iron", "main": "spear", "cloak": "cloak"}
				p.look["cloak"] = "#3a3e48"
				p.holds_main = true
			_place(p)
	# people standing about outdoors
	for did in TownData.ORDER:
		for e in TownData.props(did):
			var t: String = e["type"]
			var bas := Basis(Vector3.UP, deg_to_rad(e.get("rot", 0.0)))
			var at: Vector3 = e["pos"]
			match t:
				"market_stall":
					n += 1
					_stand(pool[n % pool.size()], "stall_%d" % n, at + bas * Vector3(0, 0, -0.9), at + bas * Vector3(0, 1, 1), "idle", "stall")
					if n % 2 == 0:
						n += 1
						_stand(pool[n % pool.size()], "buyer_%d" % n, at + bas * Vector3(0.4, 0, 1.4), at + Vector3(0, 1, 0), "inspect", "customer")
				"campfire":
					n += 2
					_stand(pool[n % pool.size()], "carter_%d" % n, at + Vector3(-1.2, 0, 0.3), at + Vector3(0, 0.4, 0), "talk", "carter")
					_stand(pool[(n + 5) % pool.size()], "carter_%d" % (n + 1), at + Vector3(1.1, 0, 0.8), at + Vector3(0, 0.4, 0), "idle", "carter")
				"crane":
					n += 1
					_stand(pool[n % pool.size()], "docker_%d" % n, at + Vector3(-1.6, 0, -1.2), at + Vector3(0, 1.4, 0), "watch", "docker")
				"nets":
					n += 1
					_stand(pool[n % pool.size()], "docker_%d" % n, at + Vector3(0, 0, -1.1), at + Vector3(0, 0.3, 0), "inspect", "docker")
				"pen":
					if e.has("name"):
						n += 1
						var ph := _stand(pool[n % pool.size()], "herder_%d" % n, at + Vector3(0.4, 0, -float(e["params"].get("d", 4.0)) * 0.5 - 0.7), at + Vector3(0, 0.6, 0), "watch", "herder")
						if (e["name"] as String).begins_with("Bram"):
							ph.name = "Bram Hale"
							ph.title = "Animal handler (the Hales' Menagerie)"
				"field":
					n += 1
					_stand(pool[n % pool.size()], "farmer_%d" % n, at + Vector3(-2.0, 0, -float(e["params"].get("d", 4.0)) * 0.5 - 0.5), at + Vector3(-2.0, 0.2, 0), "inspect", "worker")
	var crates := Vector3(43.3, 0, 51.4)
	n += 1
	_stand(pool[n % pool.size()], "docker_%d" % n, crates + Vector3(-1.6, 0, 0.2), crates + Vector3(0, 0.6, 0), "inspect", "docker")
	var yard := Vector3(0.6, 0, 38.0)
	var jm := _stand({"look": pool[4]["look"], "loadout": {"armour": "apron_smith", "main": "smith_hammer"}}, "journeyman", yard + Vector3(0, 0, -0.66), yard + Vector3(0, 0.8, 0.2), "hammer", "worker")
	jm.name = "A journeyman"
	jm.title = "Works the yard anvil for Brannoc"
	jm.holds_main = false
	var gate := Vector3(64.0, 0, -7.6)
	var dm := _stand(pool[2], "doorman", gate + Vector3(1.3, 0, 0.2), gate + Vector3(1.3, 1, 3.0), "watch", "servant")
	dm.name = "The Velvet Lantern's doorman"
	# every functional establishment: keeper and a few people at their places
	for b in TownData.buildings():
		if not TownData.accessible(b):
			continue
		var named := false
		var bas := Basis(Vector3.UP, deg_to_rad(b["rot"]))
		var bases := TownBuildings.storey_bases(b["spec"])
		for k in (b["floors"] as Array).size():
			var fl: Dictionary = b["floors"][k]
			var spots: Array = TownData.interior(b, k)["spots"]
			var placed := 0
			for s in spots:
				var tag: String = s["tag"]
				if b["id"] == "smithy" and tag in ["smith", "keeper", "resident"]:
					continue      # Brannoc himself works and lives in the smithy (the protagonist)
				var must := tag in ["keeper", "musician", "serving", "smith", "worker"]
				if not must and (placed >= 4 or rng.randf() > 0.7):
					continue
				var fancy: bool = fl.get("fine", false) or b["id"] == "velvet"
				n += 1
				var L: Dictionary = (fine[n % fine.size()] if fancy and tag != "serving" else pool[n % pool.size()])
				var p := _person("%s_%d_%d" % [b["id"], k, n], L, tag)
				if not named and tag in ["keeper", "resident"]:
					p.name = b["keeper"] if b.has("keeper") else p.name
					p.title = "%s, %s" % [b.get("role", ""), b["name"]]
					named = true
				p.realm = "surface"
				p.district = b["district"]
				p.building = b["id"]
				p.floor = k
				var y := Vector3(0, float(bases[k]), 0)
				p.pos = (b["pos"] as Vector3) + bas * (s["pos"] as Vector3) + y
				p.face = (b["pos"] as Vector3) + bas * (s["face"] as Vector3) + y
				p.set_meta("spot_anim", s["anim"])
				p.state = s["anim"]
				p.timer = rng.randf_range(6.0, 20.0)
				p.t = rng.randf() * 4.0
				placed += 1
				_place(p)
	# the Underforge
	var spots := UnderforgeData.spots()
	var sk := 0
	for s in spots:
		if s["tag"] in ["anvil", "dig", "niche", "warden"]:
			if s["tag"] == "niche" and sk >= 3:
				continue
			var p := _person("servant_%d" % sk, {"look": TownCast.skeleton(sk), "loadout": {"main": "pick_miner"} if s["tag"] == "dig" else ({"main": "smith_hammer"} if s["tag"] == "anvil" else {})}, "servant")
			p.kind = "undead"
			p.name = "An undead servant"
			p.title = "Bound to the Underforge"
			p.realm = "underforge"
			p.district = "ironhand"
			p.pos = s["pos"]
			p.face = s["face"]
			p.state = s["anim"]
			p.set_meta("spot_anim", s["anim"])
			p.holds_main = false
			p.speed = 0.8
			sk += 1
			_place(p)
	# three of the four cells hold someone (capacity: four, constitution v0.2)
	for i in 3:
		var ci: int = [0, 1, 3][i]
		var r: Rect2 = UnderforgeData.CELL_RECTS[ci]
		var south: bool = ci >= 2
		var bas := Basis(Vector3.UP, PI if south else 0.0)
		var cc := UnderforgeData.cell_centre(ci)
		var p := _person("captive_%d" % i, {"look": TownCast.captive(i), "loadout": {}}, "captive")
		p.kind = "captive"
		p.bound = true
		p.cell = ci
		p.name = "A captive"
		p.title = "Held by the binding circle of cell %d" % (ci + 1)
		p.realm = "underforge"
		p.district = "ironhand"
		p.pos = cc + bas * Vector3(0, 0, -0.05)
		p.face = cc + bas * Vector3(0, 0, 2.0)
		p.yaw = atan2(p.face.x - p.pos.x, p.face.z - p.pos.z)
		p.state = "bound"
		p.pose = TownCast.bound_pose(p.dims, i)
		world.cells[ci] = p.id
		world.add(p)


func _protagonist() -> void:
	var p := TownWorld.Person.new()
	p.id = "brannoc"
	p.kind = "protagonist"
	p.name = "Brannoc Ironhand"
	p.title = "Blacksmith of Ironhand Lane"
	p.phase = 0.7
	_set_look(p, "human")
	world.add(p)
	_go_above()


func _set_look(p: TownWorld.Person, form: String) -> void:
	if form == "necro":
		p.look = TownCast.NECRO.duplicate()
		p.loadout = {}
		p.name = "The Necro-smith"
		p.title = "Ancient necromancer, Brannoc's other self"
	else:
		p.look = TownCast.BRANNOC.duplicate()
		p.loadout = {"armour": "apron_smith", "main": "smith_hammer", "off": "tongs"}
		p.name = "Brannoc Ironhand"
		p.title = "Blacksmith of Ironhand Lane"
	p.data = {"look": p.look, "name": p.name, "title": p.title}
	p.dims = Forms.dims(p.look)
	p.holds_main = false
	p.speed = 1.0 * clampf(p.dims["hip_h"] / 0.9, 0.65, 1.1)


func _go_above() -> void:
	var b := {}
	for q in TownData.buildings():
		if q["id"] == "smithy":
			b = q
	var bas := Basis(Vector3.UP, deg_to_rad(b["rot"]))
	var anvil := TownData.SMITHY_ANVIL
	var pos: Vector3 = b["pos"] + bas * (anvil + Vector3(0, 0, -0.66))
	var face: Vector3 = b["pos"] + bas * (anvil + Vector3(0, 0.8, 0.2))
	world.place_protagonist("surface", "ironhand", "smithy", 0, pos, face, "hammer")
	world.protagonist.yaw = atan2(face.x - pos.x, face.z - pos.z)
	world.protagonist.set_meta("spot_anim", "hammer")
	world.protagonist.timer = 20.0


func _go_below() -> void:
	var s: Dictionary = UnderforgeData.spots()[0]
	world.place_protagonist("underforge", "ironhand", "", 0, s["pos"], s["face"], "heat")
	world.protagonist.yaw = atan2(s["face"].x - s["pos"].x, s["face"].z - s["pos"].z)
	world.protagonist.timer = 16.0
	_prot_i = 0


## Demo control (no rules): go below or come back up.
func toggle_realm() -> void:
	if world.protagonist.realm == "surface":
		_go_below()
	else:
		_go_above()


## Demo control (no rules): change form.
func toggle_form() -> void:
	world.set_form("necro" if world.form == "human" else "human")


func _on_form(f: String) -> void:
	_set_look(world.protagonist, f)
	world.protagonist.pose = Anim.target(world.protagonist.state, world.protagonist, 0.0)
	voice_t = 0.6


func _person(id: String, L: Dictionary, tag: String) -> TownWorld.Person:
	var p := TownWorld.Person.new()
	p.id = id
	p.role = tag
	p.look = (L["look"] as Dictionary).duplicate()
	p.loadout = (L["loadout"] as Dictionary).duplicate()
	p.name = TownCast.TAG_NAMES.get(tag, "Townsfolk")
	p.dims = Forms.dims(p.look)
	p.phase = rng.randf() * TAU
	p.speed = 1.0 * clampf(p.dims["hip_h"] / 0.9, 0.65, 1.1) * rng.randf_range(0.85, 1.08)
	p.base_main = p.loadout.get("main", "")
	p.holds_main = p.base_main != ""
	p.data = {"look": p.look}
	return p


func _stand(L: Dictionary, id: String, pos: Vector3, face: Vector3, anim: String, tag: String) -> TownWorld.Person:
	var p := _person(id, L, tag)
	p.pos = pos
	p.face = face
	p.state = anim
	p.set_meta("spot_anim", anim)
	p.timer = rng.randf_range(6.0, 18.0)
	p.t = rng.randf() * 4.0
	_place(p)
	return p


func _place(p: TownWorld.Person) -> void:
	if p.realm == "surface" and p.district == "":
		p.district = TownData.district_at(p.pos)
	if p.face == Vector3.ZERO:
		p.face = p.pos + Vector3(0, 1, 1)
	p.yaw = atan2(p.face.x - p.pos.x, p.face.z - p.pos.z) if p.state != "walk" else 0.0
	p.data["name"] = p.name
	p.data["title"] = p.title
	p.pose = Anim.target(p.state, p, p.t)
	world.add(p)


static func _lane(p: Vector3, a: Vector3, b: Vector3, off: float) -> Vector3:
	var d := (b - a)
	d.y = 0
	var side := Vector3(d.z, 0, -d.x).normalized()
	return p + side * off


# --- per frame -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if world == null or world.paused:
		return
	var dt := minf(delta, 0.1)
	world.time += dt
	for p in world.people:
		_update(p, dt)
	voice_t -= dt
	if voice_t <= 0.0:
		voice_t = rng.randf_range(13.0, 20.0)
		var form := world.form
		var lines: Array = TownCast.VOICE_NECRO if form == "human" else TownCast.VOICE_BRANNOC
		var i: int = _vi[form] % lines.size()
		_vi[form] = i + 1
		voice.emit(lines[i], "The necromancer within" if form == "human" else "Brannoc within")


## Demo: the inner voice reacts to a private house the viewer tried to open.
## Text only; nothing about the house or the world changes.
func private_house() -> void:
	var form := world.form
	voice.emit(TownCast.VOICE_PRIVATE.get(form, TownCast.VOICE_PRIVATE["human"]), "The necromancer within" if form == "human" else "Brannoc within")
	voice_t = maxf(voice_t, 10.0)


func _update(p: TownWorld.Person, dt: float) -> void:
	if p.bound:
		return
	p.t += dt
	var target_yaw: float = p.yaw
	if p.state == "walk":
		if p.route.is_empty() and p.path.is_empty():
			_arrive(p)
		else:
			var tgt: Vector3
			if not p.path.is_empty():
				tgt = p.path[0]
			else:
				var a: Vector3 = p.route[(p.route_i - p.route_dir + p.route.size()) % p.route.size()]
				var b: Vector3 = p.route[p.route_i]
				tgt = _lane(b, a, b, float(p.get_meta("off", 0.0)) * p.route_dir)
			var d: Vector3 = tgt - p.pos
			d.y = 0
			var step: float = p.speed * dt
			if d.length() <= step:
				p.pos = Vector3(tgt.x, p.pos.y, tgt.z)
				if not p.path.is_empty():
					p.path.remove_at(0)
					if p.path.is_empty():
						_arrive(p)
				else:
					_next_waypoint(p)
			else:
				p.pos += d.normalized() * step
				target_yaw = atan2(d.x, d.z)
			p.walk_phase += step / Sim.stride_len(p.dims) * TAU
			p.wait -= dt
			if p.wait <= 0.0 and p.path.is_empty():
				# pause on the way: look at something, then walk on
				p.wait = rng.randf_range(10.0, 30.0)
				p.state = ["idle", "watch", "talk", "inspect"][rng.randi_range(0, 3)]
				p.face = p.pos + Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1)) * 2.0
				p.timer = rng.randf_range(3.0, 8.0)
				p.t = 0.0
			if p.realm == "surface" and p.building == "":
				p.district = TownData.district_at(p.pos)
	else:
		target_yaw = atan2(p.face.x - p.pos.x, p.face.z - p.pos.z)
		p.timer -= dt
		if p.timer <= 0.0:
			_choose(p)
	p.yaw = lerp_angle(p.yaw, target_yaw, 1.0 - exp(-dt * 7.0))
	var tp := Anim.target(p.state, p, p.t)
	if p.state != "walk" and p.state != "hammer":
		var rel := wrapf(atan2(p.face.x - p.pos.x, p.face.z - p.pos.z) - p.yaw, -PI, PI)
		var h: Vector3 = tp["head"]
		tp["head"] = Vector3(h.x, clampf(h.y * 0.4 + rel, -0.8, 0.8), h.z)
	# walking follows the cycle almost directly (Operation 003 gliding fix)
	var rate := 22.0 if p.state == "hammer" else (30.0 if p.state == "walk" else 9.0)
	var k := 1.0 - exp(-dt * rate)
	for bn in tp:
		if bn == "_bob":
			p.pose[bn] = lerpf(p.pose.get(bn, 0.0), tp[bn], k)
		else:
			p.pose[bn] = (p.pose.get(bn, Vector3.ZERO) as Vector3).lerp(tp[bn], k)


func _next_waypoint(p: TownWorld.Person) -> void:
	var n: int = p.route.size()
	if p.get_meta("closed", false):
		p.route_i = (p.route_i + 1) % n
		return
	var nx: int = p.route_i + p.route_dir
	if nx < 0 or nx >= n:
		p.route_dir = -p.route_dir
		nx = p.route_i + p.route_dir
		# turn back at the end of the lane after a pause (the road goes on, but
		# the passer-by's errand ends here)
		p.state = "idle"
		p.timer = rng.randf_range(2.0, 6.0)
		p.face = p.pos + Vector3(0, 1, 0) + (p.route[nx] - p.pos).normalized()
		p.t = 0.0
	p.route_i = nx


func _arrive(p: TownWorld.Person) -> void:
	var sa: String = p.get_meta("arrive_anim", "idle")
	p.state = sa
	p.face = p.get_meta("arrive_face", p.pos + Vector3(0, 1, 1))
	p.timer = float(p.get_meta("arrive_time", 18.0))
	p.t = 0.0


func _choose(p: TownWorld.Person) -> void:
	p.t = 0.0
	if not p.route.is_empty():
		# walkers: back on the road; a stretch of the lane picked at random
		p.state = "walk"
		p.wait = rng.randf_range(8.0, 30.0)
		return
	if p.kind == "protagonist" and p.realm == "underforge":
		_prot_cycle(p)
		return
	var sa: String = p.get_meta("spot_anim", "idle")
	if p.kind == "protagonist" or p.role in ["keeper", "musician", "smith", "worker", "servant", "stall", "docker"] or p.kind == "undead":
		p.state = sa
		p.timer = rng.randf_range(10.0, 20.0)
		return
	# others alternate their spot's activity with idling and conversation
	if p.state == sa:
		p.state = ["idle", "talk"][rng.randi_range(0, 1)]
		p.timer = rng.randf_range(4.0, 9.0)
	else:
		p.state = sa
		p.timer = rng.randf_range(8.0, 18.0)


## Below: the Necro-smith goes between the furnace and the work bench.
func _prot_cycle(p: TownWorld.Person) -> void:
	var s: Array = UnderforgeData.spots()
	var furn: Dictionary = s[0]
	var bench: Dictionary = s[1]
	var via := [Vector3(-10.6, UnderforgeData.UY, 42.0), Vector3(-12.9, UnderforgeData.UY, 41.8), Vector3(-13.3, UnderforgeData.UY, 44.5)]
	_prot_i = 1 - _prot_i
	var to: Dictionary = bench if _prot_i == 1 else furn
	var pts: Array = via.duplicate()
	if _prot_i == 0:
		pts.reverse()
	pts.append(to["pos"])
	p.path = pts
	p.state = "walk"
	p.set_meta("arrive_anim", to["anim"])
	p.set_meta("arrive_face", to["face"])
	p.set_meta("arrive_time", 16.0)
