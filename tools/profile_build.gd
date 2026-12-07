extends SceneTree
## Times recipe -> mesh per layout entry for both directions (development aid).

func _init() -> void:
	var rows := []
	for sid in ["3d", "vox"]:
		var st := Style.make(sid)
		var tot := 0
		for e in DemoData.layout():
			var t0 := Time.get_ticks_usec()
			var params: Dictionary = e.get("params", {}).duplicate()
			var vs := Props.vox_size(e["type"])
			var parts := Props.build(e["type"], params)
			var t1 := Time.get_ticks_usec()
			var m := st.mesh(parts, vs)
			var t2 := Time.get_ticks_usec()
			var tri := 0
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				tri += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tot += t2 - t0
			rows.append([sid, e["type"], parts.size(), (t1 - t0) / 1000, (t2 - t1) / 1000, tri])
		print(sid, " total ms ", tot / 1000)
	# characters: body + current loadout, then a wardrobe sweep (every item on
	# every body build) to measure the cost of equipment combinations
	for sid in ["3d", "vox"]:
		var st := Style.make(sid)
		var t0 := Time.get_ticks_usec()
		var tri := 0
		for c in DemoData.cast():
			var d := Body.dims(c["look"])
			var body := Body.parts(c["look"], d)
			for bone in body:
				if not body[bone].is_empty():
					tri += _tris(st.mesh(body[bone], Style.CHAR_VOX))
			for slot in c["loadout"]:
				var wp := Equipment.wear_parts(c["loadout"][slot], d, c["look"])
				for bone in wp:
					tri += _tris(st.mesh(wp[bone], Style.CHAR_VOX))
		print(sid, " cast of 8: ms ", (Time.get_ticks_usec() - t0) / 1000, " tris ", tri)
		var t1 := Time.get_ticks_usec()
		var n := 0
		for b in Body.BUILDS:
			for fem in [false, true]:
				var look := {"build": b, "female": fem, "skin": "#d0a080", "hair": "short", "hair_col": "#40302a", "beard": "none", "shirt": "#6a5a4a", "cloak": "#5a3a3a", "extras": []}
				var d := Body.dims(look)
				for id in DemoData.ITEMS:
					var wp := Equipment.wear_parts(id, d, look)
					for bone in wp:
						st.mesh(wp[bone], Style.CHAR_VOX)
					n += 1
		print(sid, " wardrobe sweep: ", n, " item x body fits in ms ", (Time.get_ticks_usec() - t1) / 1000)
	rows.sort_custom(func(a, b): return a[4] > b[4])
	for r in rows.slice(0, 30):
		print(r)
	quit()


func _tris(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
