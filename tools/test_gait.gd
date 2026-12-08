extends SceneTree
## Operation 003: measures foot sliding ("gliding") of the walk cycle.
## A character walks in a straight line at its sim speed; every frame the pose
## is blended toward the walk target exactly as the simulation does, and the
## ankle of the foot in stance is tracked in world space. Stance is defined by
## the walk phase: the left foot is planted while cos(phase) < 0 (thigh moving
## back), the right foot the other half of the cycle. A planted foot should
## not move: its horizontal speed relative to the body speed is the slip
## ratio (0 = planted, 1 = the foot moves with the body, i.e. pure gliding).
## The first and last 8% of each stance are skipped (heel strike, toe-off).
##   godot --headless --path . -s tools/test_gait.gd
## "old" = Pilot 001/002 gait: thighs 0.5 * sin(phase), stride 1.45 hip
## heights, pose blend 9/s. "new" = Operation 003: Anim.leg_angle,
## Sim.stride_len(dims), blend 30/s; "new@9" isolates the blend rate.

func _init() -> void:
	printerr("| Build | Gait | Stride (m) | Slip mean | Slip p90 |")
	printerr("|---|---|---|---|---|")
	for build in ["average", "heavy", "slim", "halfling", "dwarf"]:
		for cfg in [["old", true, 9.0], ["new@9", false, 9.0], ["new", false, 30.0]]:
			var r := _run(build, cfg[1], cfg[2])
			printerr("| %s | %s | %.3f | %.3f | %.3f |" % [build, cfg[0], r[2], r[0], r[1]])
	quit()


func _target(a: Sim.Actor, old: bool) -> Dictionary:
	var tp := Anim.target("walk", a, a.t)
	if old:
		var s := sin(a.walk_phase)
		tp["th_l"] = Vector3(-0.5 * s, 0, 0.02)
		tp["th_r"] = Vector3(0.5 * s, 0, -0.02)
	return tp


func _run(build: String, old: bool, rate: float) -> Array:
	var a := Sim.Actor.new()
	a.dims = Body.dims({"build": build})
	a.speed = 1.0 * clampf(a.dims["hip_h"] / 0.9, 0.65, 1.1)
	a.state = "walk"
	var stride: float = a.dims["hip_h"] * 1.45 if old else Sim.stride_len(a.dims)
	a.pose = _target(a, old)
	var dt := 1.0 / 120.0
	var prev := Vector3.INF
	var prev_side := ""
	var slips := []
	for i in 1200:
		var step: float = a.speed * dt
		a.pos += Vector3(0, 0, step)
		a.walk_phase += step / stride * TAU
		var tp := _target(a, old)
		var k := 1.0 - exp(-dt * rate)
		for b in tp:
			if b == "_bob":
				a.pose[b] = lerpf(a.pose.get(b, 0.0), tp[b], k)
			else:
				a.pose[b] = (a.pose.get(b, Vector3.ZERO) as Vector3).lerp(tp[b], k)
		var X := CharFrames.bone_xforms(a.dims, a.pose)
		var c := cos(a.walk_phase)
		var side := "l" if c < 0.0 else "r"
		var p: Vector3 = a.pos + (X["ft_" + side] as Transform3D).origin
		# position within this stance, 0..1, to skip contact transitions
		var x := fposmod(a.walk_phase - PI * 0.5 - (0.0 if side == "l" else PI), TAU) / PI
		if i > 120 and side == prev_side and prev != Vector3.INF and x > 0.08 and x < 0.92:
			var v := Vector2(p.x - prev.x, p.z - prev.z).length() / dt
			slips.append(v / a.speed)
		prev = p
		prev_side = side
	slips.sort()
	var m := 0.0
	for s in slips:
		m += s
	return [m / maxf(1.0, slips.size()), slips[int(slips.size() * 0.9)], stride]
