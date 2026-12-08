class_name TownAudio
extends Node3D
## Operation 003 ambience. Presentation only.
##
## Sources: the legacy project's own synthesised ambience loops and effects
## (copied from DNDBlacksmith assets/audio, converted to Ogg Vorbis), plus the
## Underforge drone and the furnace roar synthesised for this operation by
## tools/audio/synth_underforge.py. No paid services, no generated voices.
##
## Each district has a quiet bed (non-positional) and positional sources at
## the places that make noise: the smithy, the inn, the pond, the fountain,
## the quays. Animals call now and then from their pens. Only the viewed
## district (or the Underforge) plays; the rest is silent and costs nothing.

const A := "res://assets/audio/"
const BED := {
	"market": ["amb/village_day_loop.ogg", "amb/village_night_loop.ogg"],
	"lantern": ["amb/village_day_loop.ogg", "amb/village_night_loop.ogg"],
	"ironhand": ["amb/village_day_loop.ogg", "amb/village_night_loop.ogg"],
	"harbour": ["amb/harbour_loop.ogg", "amb/harbour_loop.ogg"],
	"underforge": ["amb/underforge_loop.ogg", "amb/underforge_loop.ogg"],
}

var beds := {}                # stream path -> AudioStreamPlayer
var spots := {}               # key -> {player, realm, district}
var calls: Array = []         # {pos, sfx, district}
var district := ""
var under := false
var night := false
var master := 1.0
var rng := RandomNumberGenerator.new()
var _call_t := 8.0


func _ready() -> void:
	rng.seed = 77
	for d in BED:
		for p in BED[d]:
			if not beds.has(p):
				var pl := AudioStreamPlayer.new()
				pl.stream = _loop(p)
				pl.volume_db = -80.0
				add_child(pl)
				beds[p] = pl
	var smithy := Vector3.ZERO
	var inn := Vector3.ZERO
	for b in TownData.buildings():
		if b["id"] == "smithy":
			smithy = b["pos"]
		elif b["id"] == "inn":
			inn = b["pos"]
	_spot("smithy", "amb/workshop_loop.ogg", smithy + Vector3(0, 1.5, 0), "surface", "ironhand", -4.0, 16.0)
	_spot("pond", "amb/pond_loop.ogg", Vector3(-15, 0.3, 29), "surface", "ironhand", -8.0, 10.0)
	_spot("inn", "amb/tavern_loop.ogg", inn + Vector3(0, 1.5, 0), "surface", "lantern", -6.0, 14.0)
	_spot("fountain", "amb/pond_loop.ogg", Vector3(-4, 0.5, -7), "surface", "market", -12.0, 8.0)
	_spot("furnace", "amb/furnace_loop.ogg", UnderforgeData.forge_xz() + Vector3(0, 1.0, 0), "underforge", "", -2.0, 12.0)
	_spot("seal", "sfx/rune_hum.wav", UnderforgeData.seal_xz(), "underforge", "", -14.0, 6.0, true)
	for e in TownData.props("harbour") + TownData.props("ironhand"):
		match e["type"]:
			"horse":
				calls.append({"pos": e["pos"], "sfx": "sfx/neigh.wav", "district": TownData.district_at(e["pos"])})
			"cow":
				calls.append({"pos": e["pos"], "sfx": "sfx/moo.wav", "district": TownData.district_at(e["pos"])})


func _loop(path: String) -> AudioStream:
	var s = load(A + path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	return s


func _spot(key: String, path: String, pos: Vector3, realm: String, did: String, db: float, unit: float, wav_loop := false) -> void:
	var pl := AudioStreamPlayer3D.new()
	pl.stream = _loop(path) if (path.ends_with(".ogg") or wav_loop) else load(A + path)
	pl.position = pos
	pl.unit_size = unit
	pl.max_distance = 120.0
	pl.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	pl.volume_db = db
	pl.set_meta("db", db)
	pl.panning_strength = 0.8
	add_child(pl)
	spots[key] = {"player": pl, "realm": realm, "district": did}


func set_view(did: String, is_under: bool, is_night: bool) -> void:
	district = did
	under = is_under
	night = is_night
	for k in spots:
		var s: Dictionary = spots[k]
		var on: bool = (s["realm"] == "underforge") == under and (under or s["district"] == did)
		var pl: AudioStreamPlayer3D = s["player"]
		if on and not pl.playing:
			pl.play(rng.randf() * maxf(0.1, pl.stream.get_length() - 0.5))
		elif not on and pl.playing:
			pl.stop()


func _process(delta: float) -> void:
	var want := ""
	if under:
		want = BED["underforge"][0]
	elif district != "":
		want = BED[district][1 if night else 0]
	for p in beds:
		var pl: AudioStreamPlayer = beds[p]
		var target := (-10.0 if under else -14.0) if p == want else -80.0
		if p == want and not pl.playing:
			pl.play(rng.randf() * 20.0)
		pl.volume_db = move_toward(pl.volume_db, target, delta * (40.0 if target > pl.volume_db else 25.0))
		if pl.volume_db <= -79.0 and pl.playing:
			pl.stop()
	# an animal calls now and then from the viewed district's pens
	_call_t -= delta
	if _call_t <= 0.0:
		_call_t = rng.randf_range(12.0, 28.0)
		if not under:
			var here := []
			for c in calls:
				if c["district"] == district:
					here.append(c)
			if not here.is_empty():
				var c: Dictionary = here[rng.randi_range(0, here.size() - 1)]
				var pl := AudioStreamPlayer3D.new()
				pl.stream = load(A + c["sfx"])
				pl.position = c["pos"] + Vector3(0, 1, 0)
				pl.unit_size = 10.0
				pl.volume_db = -6.0
				pl.pitch_scale = rng.randf_range(0.9, 1.1)
				add_child(pl)
				pl.play()
				pl.finished.connect(pl.queue_free)
