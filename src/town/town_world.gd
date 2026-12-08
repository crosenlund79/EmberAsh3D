class_name TownWorld
extends Node
## Operation 003: the authoritative world state of the town demo. The
## presentation layer reads it every frame and never writes it; what the
## camera looks at, which building is selected and which floor is shown are
## view state and live in TownMain, not here.
##
## Held here: who exists, where each person is (realm, district, building,
## floor, position), what they are doing (activity + pose target), what they
## carry, the protagonist's form and location, and who occupies the
## Underforge's four holding cells.
##
## Not decided here (excluded from Operation 003 by the brief): any rule for
## transformation, suspicion, detection, captives, undead, population change.
## The values are moved by TownDemo, temporary demo behaviour that stands in
## for systems that do not exist yet.

signal form_changed(form: String)
signal protagonist_moved

const CELLS := 4   # the Underforge has exactly four holding cells (constitution v0.2, §4)


class Person:
	extends Sim.Actor
	var name := ""
	var title := ""
	var role := ""
	var realm := "surface"       # "surface" | "underforge"
	var district := ""
	var building := ""           # "" = outdoors
	var floor := 0
	var look := {}
	var kind := "person"         # person | protagonist | undead | captive
	var bound := false           # captive: held in a fixed pose
	var cell := -1
	# demo behaviour bookkeeping (TownDemo only)
	var route: Array = []
	var route_i := 0
	var route_dir := 1
	var wait := 0.0


var people: Array = []
var by_id := {}
var protagonist: Person
var form := "human"
var cells: Array = []          # CELLS entries: person id or ""
var time := 0.0
var paused := false


func _init() -> void:
	cells.resize(CELLS)
	cells.fill("")


func add(p: Person) -> void:
	people.append(p)
	by_id[p.id] = p
	if p.kind == "protagonist":
		protagonist = p


func get_person(id: String) -> Person:
	return by_id.get(id)


## Demo control: change the protagonist's form. No restriction of any kind.
func set_form(f: String) -> void:
	if f == form:
		return
	form = f
	form_changed.emit(f)


## Demo control: place the protagonist (no travel rules).
func place_protagonist(realm: String, district: String, building: String, floor: int, pos: Vector3, face: Vector3, activity: String) -> void:
	var p := protagonist
	p.realm = realm
	p.district = district
	p.building = building
	p.floor = floor
	p.pos = pos
	p.face = face
	p.state = activity
	p.path.clear()
	p.route.clear()
	p.t = 0.0
	protagonist_moved.emit()


func occupants(realm: String, district: String) -> Array:
	var out := []
	for p in people:
		var q := p as Person
		if q.realm == realm and (realm != "surface" or q.district == district):
			out.append(q)
	return out


func inside(building: String) -> Array:
	var out := []
	for p in people:
		if (p as Person).building == building:
			out.append(p)
	return out
