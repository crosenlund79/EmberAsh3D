class_name Rig
extends Node3D
## The shared character rig: a hierarchy of bone nodes built from Body.dims.
## Both visual directions attach their meshes (smooth or voxel) to the same
## bones and receive the same pose every frame, so one animation set drives
## every character in both styles. Meshes live in named layers ("body",
## "head", "armour", "main", ...) so equipping an item replaces one layer.

var bones := {}
var layers := {}
var dims := {}


func setup(d: Dictionary) -> void:
	dims = d
	var tree := Body.bone_tree(d)
	for name in tree:
		var n := Node3D.new()
		n.name = name
		bones[name] = n
	for name in tree:
		var parent: String = tree[name][0]
		var n: Node3D = bones[name]
		if parent == "":
			add_child(n)
		else:
			(bones[parent] as Node3D).add_child(n)
		n.position = tree[name][1]


## Replace a layer with bone -> Mesh.
func set_layer(layer: String, meshes: Dictionary) -> void:
	for mi in layers.get(layer, []):
		(mi as Node).queue_free()
	var list := []
	for bone in meshes:
		if not bones.has(bone):
			continue
		var mesh: Mesh = meshes[bone]
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		(bones[bone] as Node3D).add_child(mi)
		list.append(mi)
	layers[layer] = list


func apply_pose(pose: Dictionary) -> void:
	for name in pose:
		if bones.has(name):
			(bones[name] as Node3D).rotation = pose[name]
	if pose.has("_bob"):
		(bones["hips"] as Node3D).position.y = dims["hip_h"] + float(pose["_bob"])
