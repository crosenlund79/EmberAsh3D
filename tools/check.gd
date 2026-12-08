extends SceneTree
## Development aid: compiles every script under src/ and reports errors fast.
func _init() -> void:
	var bad := 0
	for dir in ["res://src/core", "res://src/recipes", "res://src/voxel", "res://src/style3d", "res://src/ui", "res://src/main", "res://src/village", "res://src/town", "res://src/town/demo"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".gd"):
				var s := load(dir + "/" + f) as GDScript
				if s == null or not s.can_instantiate():
					printerr("BAD ", dir + "/" + f)
					bad += 1
	printerr("check done, bad=", bad)
	quit()
