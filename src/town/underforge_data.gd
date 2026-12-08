class_name UnderforgeData
extends RefCounted
## Operation 003: the Underforge, as data. It lies under Ironhand Lane in the
## same world coordinates as the town (x east, z south), its floor UY metres
## below the street. Shown as its own diorama: a block of rock cut through at
## ceiling height (CUT) so the rooms read from above; the stair to the sealed
## door, the forge flue and the passage from the pond rise above the cut.
##
## Spatial relationships (world XZ):
##   the enclosed furnace stands directly beneath the smithy's forge;
##   the stair climbs west-to-east to the old door in the smithy's back wall;
##   the passage from the pond thicket descends along the west side.
## Presentation data only. WORKING MODEL: room purposes are a first draft.

const UY := -7.0          # floor of the Underforge
const CUT := -3.6         # the section plane: rock is shown up to here
const BOUNDS := Rect2(-24.0, 24.0, 34.0, 34.0)

## The smithy, for the relationships (TownData "smithy": pos (-6, 0, 40), rot 90).
static func smithy_to_world(local: Vector3) -> Vector3:
	return Vector3(-6, 0, 40) + Basis(Vector3.UP, deg_to_rad(90.0)) * local


static func forge_xz() -> Vector3:
	var p := smithy_to_world(TownData.SMITHY_FORGE)
	return Vector3(p.x, UY, p.z)


## The old door: smithy back wall, local x 0.9 (TownData spec "sealed").
static func seal_xz() -> Vector3:
	var p := smithy_to_world(Vector3(0.9, 0, -(7.0 * 0.5 + TownBuildings.T)))
	return Vector3(p.x - 0.75, -0.25, p.z)


## Rooms: carved out of the rock between UY and CUT.
const ROOMS := [
	{"id": "sanctuary", "name": "The old sanctuary", "rect": Rect2(-20.5, 38.0, 8.5, 12.0),
		"blurb": "An occult sanctuary far older than the town: carved reliefs, a ritual ring in the floor. Now a necromancer's study."},
	{"id": "furnace", "name": "The furnace chamber", "rect": Rect2(-12.0, 40.0, 7.5, 6.5),
		"blurb": "The enclosed furnace burns with a cold purple fire directly beneath the forge above."},
	{"id": "cells", "name": "The holding cells", "rect": Rect2(-4.5, 39.5, 12.0, 10.0),
		"blurb": "Four cells. No more."},
	{"id": "quarters", "name": "The servants' niches", "rect": Rect2(-20.5, 50.0, 8.5, 5.5),
		"blurb": "Where the undead servants stand when there is no work: niches cut in the rock, nothing more."},
	{"id": "dig", "name": "Unfinished gallery", "rect": Rect2(-12.0, 47.0, 7.5, 8.0),
		"blurb": "Half-dug, propped with timber. Room for whatever comes next."},
]
## Openings between rooms (carved through the walls): rect + which walls skip.
const DOORS := [
	Rect2(-12.6, 41.0, 1.2, 1.6),     # sanctuary <-> furnace
	Rect2(-5.1, 42.6, 1.2, 1.6),      # furnace <-> cells
	Rect2(-17.0, 49.4, 1.6, 1.2),     # sanctuary <-> quarters
	Rect2(-9.6, 46.0, 1.6, 1.6),      # furnace <-> dig
	Rect2(-21.2, 43.4, 1.4, 1.6),     # sanctuary <-> passage
]
## The stair: from the sanctuary floor (west, low) up to the sealed door (east).
const STAIR_Z := 39.1
const STAIR_X0 := -19.2           # foot (y = UY)
const STAIR_W := 1.3

static func stair_x1() -> float:
	return seal_xz().x - 0.6

## Height of the stair's tread at x.
static func stair_y(x: float) -> float:
	var t := clampf((x - STAIR_X0) / (stair_x1() - STAIR_X0), 0.0, 1.0)
	return lerpf(UY, -0.25, t)


## The passage from the pond: a polyline of floor points (rough earth near the
## top, ancient dressed stone lower down).
const PASSAGE := [
	Vector3(-19.5, -0.5, 27.4), Vector3(-21.0, -1.6, 29.4), Vector3(-21.8, -3.6, 33.0),
	Vector3(-21.9, -5.6, 37.6), Vector3(-21.8, UY, 41.6), Vector3(-21.4, UY, 44.2),
]
const PASSAGE_R := 0.85

## The four cells: rects (world XZ). Doors face the corridor (z 43.6 .. 45.4).
const CELL_RECTS := [
	Rect2(-4.2, 39.8, 3.8, 3.6), Rect2(0.0, 39.8, 3.8, 3.6),
	Rect2(-4.2, 45.6, 3.8, 3.6), Rect2(0.0, 45.6, 3.8, 3.6),
]
const CORRIDOR := Rect2(-4.5, 43.6, 12.0, 1.8)


static func cell_centre(i: int) -> Vector3:
	var r: Rect2 = CELL_RECTS[i]
	return Vector3(r.get_center().x, UY, r.get_center().y)


## Props: UnderforgeProps / Furnishings types, world coordinates.
static func props() -> Array:
	var L := []
	var f := forge_xz()
	L.append({"type": "furnace", "pos": f, "rot": 0.0, "name": "The enclosed furnace"})
	L.append({"type": "flue", "pos": Vector3(f.x, CUT, f.z), "rot": 0.0})
	L.append({"type": "bellows_old", "pos": f + Vector3(-1.9, 0, 0.3), "rot": 90.0})
	L.append({"type": "anvil_dark", "pos": f + Vector3(0.6, 0, 2.2), "rot": 20.0})
	L.append({"type": "rack_bones", "pos": Vector3(-5.0, UY, 41.0), "rot": -90.0})
	L.append({"type": "coal_bin", "pos": f + Vector3(2.4, 0, 1.6), "rot": -90.0})
	# the sanctuary
	L.append({"type": "ritual_ring", "pos": Vector3(-16.2, UY, 44.4), "rot": 0.0, "name": "Ritual ring"})
	for p in [Vector3(-18.6, UY, 41.2), Vector3(-13.8, UY, 41.2), Vector3(-18.6, UY, 47.6), Vector3(-13.8, UY, 47.6)]:
		L.append({"type": "pillar", "pos": p, "rot": 0.0})
	L.append({"type": "altar_old", "pos": Vector3(-16.2, UY, 49.0), "rot": 180.0, "name": "The old altar"})
	L.append({"type": "relief", "pos": Vector3(-20.4, UY, 46.8), "rot": 90.0})
	L.append({"type": "necro_bench", "pos": Vector3(-12.9, UY, 46.2), "rot": -90.0, "name": "Work bench"})
	L.append({"type": "bookcase", "pos": Vector3(-20.25, UY, 40.6), "rot": 90.0, "params": {"w": 1.4, "wood": "#2e241e"}})
	L.append({"type": "lectern", "pos": Vector3(-18.0, UY, 45.6), "rot": 60.0})
	L.append({"type": "sarcophagus", "pos": Vector3(-14.0, UY, 39.0), "rot": 90.0})
	L.append({"type": "candles_cluster", "pos": Vector3(-17.4, UY, 48.4), "rot": 0.0})
	L.append({"type": "candles_cluster", "pos": Vector3(-15.0, UY, 48.6), "rot": 50.0})
	L.append({"type": "jar_shelf", "pos": Vector3(-12.2, UY, 43.9), "rot": -90.0})
	# the cells
	for i in 4:
		var r: Rect2 = CELL_RECTS[i]
		var south := i >= 2
		L.append({"type": "cell", "pos": Vector3(r.get_center().x, UY, r.get_center().y), "rot": 180.0 if south else 0.0,
			"params": {"w": r.size.x, "d": r.size.y, "seed": i}, "name": "Holding cell %d" % (i + 1)})
	L.append({"type": "brazier", "pos": Vector3(5.6, UY, 44.5), "rot": 0.0})
	L.append({"type": "chains_wall", "pos": Vector3(7.25, UY, 44.5), "rot": -90.0})
	L.append({"type": "chair", "pos": Vector3(5.2, UY, 42.2), "rot": 200.0, "params": {"wood": "#3a2a20"}})
	# the servants' niches
	for k in 4:
		L.append({"type": "niche", "pos": Vector3(-19.6 + k * 2.0, UY, 55.3), "rot": 180.0, "params": {"seed": k}})
	L.append({"type": "rack_tools", "pos": Vector3(-12.3, UY, 52.6), "rot": -90.0})
	# the unfinished gallery: props and rubble, space left for the future
	L.append({"type": "props_timber", "pos": Vector3(-8.3, UY, 51.0), "rot": 0.0})
	L.append({"type": "rubble", "pos": Vector3(-6.4, UY, 53.4), "rot": 20.0})
	L.append({"type": "rubble", "pos": Vector3(-10.4, UY, 54.0), "rot": 140.0, "params": {"seed": 2}})
	L.append({"type": "pick_cart", "pos": Vector3(-9.0, UY, 49.0), "rot": 70.0})
	# stair, sealed door, passage
	L.append({"type": "stair_old", "pos": Vector3(STAIR_X0, UY, STAIR_Z), "rot": 0.0})
	L.append({"type": "sealed_seal", "pos": seal_xz(), "rot": -90.0, "name": "The sealed door (smithy above)"})
	L.append({"type": "passage", "pos": Vector3.ZERO, "rot": 0.0, "name": "The passage from the pond"})
	return L


## Where people stand below: [pos, face, anim, tag].
static func spots() -> Array:
	var f := forge_xz()
	return [
		{"pos": f + Vector3(0, 0, 1.45), "face": f + Vector3(0, 0.9, 0), "anim": "heat", "tag": "furnace"},
		{"pos": Vector3(-13.6, UY, 46.2), "face": Vector3(-12.9, UY + 0.9, 46.2), "anim": "grind", "tag": "bench"},
		{"pos": f + Vector3(1.2, 0, 2.6), "face": f + Vector3(0.6, UY * 0.0 + 0.8, 2.2), "anim": "hammer", "tag": "anvil"},
		{"pos": Vector3(-19.6, UY, 54.6), "face": Vector3(-19.6, UY + 1, 50.0), "anim": "idle", "tag": "niche"},
		{"pos": Vector3(-17.6, UY, 54.6), "face": Vector3(-17.6, UY + 1, 50.0), "anim": "idle", "tag": "niche"},
		{"pos": Vector3(4.8, UY, 44.0), "face": Vector3(0.0, UY + 1, 44.5), "anim": "watch", "tag": "warden"},
		{"pos": Vector3(-8.0, UY, 52.6), "face": Vector3(-6.4, UY + 0.5, 53.4), "anim": "grind", "tag": "dig"},
	]
