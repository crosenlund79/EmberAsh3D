class_name CharFrames
extends RefCounted
## Operation 003: baked pose frames for distant characters.
##
## Pilot 002 drew a far character as one static mesh in the rest pose, slid
## along the ground by the simulation with a small bob: the legs never moved,
## which read as gliding. A far character is now a small flipbook: one merged
## mesh per frame of the same walk cycle the near rig plays (Anim._walk), and
## the view picks the frame from the actor's walk phase, which advances with
## distance walked (Sim.stride_len). Feet therefore plant at the pace of travel,
## near or far. Frames are VoxBake jobs (cached like every other mesh).

const WALK_FRAMES := 8


## Character-space transform of every bone for a pose (Rig.apply_pose maths).
static func bone_xforms(dims: Dictionary, pose: Dictionary) -> Dictionary:
	var tree := Body.bone_tree(dims)
	var out := {}
	var todo: Array = tree.keys()
	while not todo.is_empty():
		var rest := []
		for bone in todo:
			var parent: String = tree[bone][0]
			if parent != "" and not out.has(parent):
				rest.append(bone)
				continue
			var off: Vector3 = tree[bone][1]
			if bone == "hips":
				off.y = float(dims["hip_h"]) + float(pose.get("_bob", 0.0))
			var r: Vector3 = pose.get(bone, Vector3.ZERO)
			var local := Transform3D(Basis.from_euler(r), off)
			out[bone] = local if parent == "" else (out[parent] as Transform3D) * local
		todo = rest
	return out


## Merge bone-local parts ({bone: [parts]}) into one character-space list.
static func posed(by_bone: Array, dims: Dictionary, pose: Dictionary) -> Array:
	var X := bone_xforms(dims, pose)
	var out := []
	for layer in by_bone:
		for bone in layer:
			if X.has(bone):
				out.append_array(P.xformed(layer[bone], X[bone]))
	return out


## Pose dictionaries: [idle, walk 0 .. WALK_FRAMES-1].
static func poses(dims: Dictionary, holds_main := false, upright_left := false) -> Array:
	var a := Sim.Actor.new()
	a.dims = dims
	a.holds_main = holds_main
	a.upright_left = upright_left
	var out := [Anim.target("idle", a, 0.0)]
	for i in WALK_FRAMES:
		a.walk_phase = TAU * float(i) / float(WALK_FRAMES)
		out.append(Anim.target("walk", a, 0.0))
	return out


## Which frame to draw for an actor (index into poses()).
static func frame_of(state: String, walk_phase: float) -> int:
	if state != "walk":
		return 0
	return 1 + int(floor(fposmod(walk_phase, TAU) / TAU * WALK_FRAMES + 0.5)) % WALK_FRAMES
