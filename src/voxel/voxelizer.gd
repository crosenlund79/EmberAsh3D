class_name Voxelizer
extends RefCounted
## Direction B builder, step 1: rasterises the same shape parts (P) that
## Direction A meshes, at a chosen voxel size. Each part is filled over its own
## bounding box (point-in-shape test at voxel centres, thin parts inflated to
## at least one voxel so detail never vanishes), and coloured with
## material-aware variation: wood grain rows, mottled stone, cloth checks.
## Colour variation happens here (not in the mesher) so it can follow grain.


static func hash3(x: int, y: int, z: int) -> float:
	# deterministic hash (VoxelRacing src/voxel/vox.gd)
	var h := (x * 374761393 + y * 668265263 + z * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


static func part_aabb(part: Dictionary) -> AABB:
	var lb := _local_aabb(part)
	return P.xform(part) * lb


static func _local_aabb(part: Dictionary) -> AABB:
	match part["t"]:
		"box":
			var s: Vector3 = part["size"]
			return AABB(-s * 0.5, s)
		"cyl":
			var r := maxf(part["rad"], part["rad2"])
			return AABB(Vector3(-r, 0, -r), Vector3(r * 2, part["h"], r * 2))
		"lathe":
			var rmax := 0.0
			var y0 := INF
			var y1 := -INF
			for v in part["prof"]:
				rmax = maxf(rmax, v.x)
				y0 = minf(y0, v.y)
				y1 = maxf(y1, v.y)
			return AABB(Vector3(-rmax, y0, -rmax), Vector3(rmax * 2, y1 - y0, rmax * 2))
		"ell":
			var r: Vector3 = part["rad"]
			return AABB(-r, r * 2)
		"limb":
			var L: float = (part["b"] - part["a"]).length()
			var r := maxf(part["ra"], part["rb"])
			return AABB(Vector3(-r, -r, -r), Vector3(r * 2, L + r * 2, r * 2))
		"torus":
			var e: float = part["R"] + part["rr"]
			return AABB(Vector3(-e, -part["rr"], -e), Vector3(e * 2, part["rr"] * 2, e * 2))
		"ext":
			var r2 := Rect2()
			var first := true
			for v in part["poly"]:
				if first:
					r2 = Rect2(v, Vector2.ZERO)
					first = false
				else:
					r2 = r2.expand(v)
			return AABB(Vector3(r2.position.x, r2.position.y, -part["d"] * 0.5), Vector3(r2.size.x, r2.size.y, part["d"]))
		"blade":
			return AABB(Vector3(-part["w"] * 0.5, 0, -part["th"] * 0.5), Vector3(part["w"], part["len"], part["th"]))
	return AABB()


## Builds a grid for `parts` at voxel size vs. Returns null when empty.
static func build(parts: Array, vs: float) -> VoxelGrid:
	var use := []
	var box := AABB()
	for part in parts:
		if part.get("only", "vox") != "vox":
			continue
		var ab := part_aabb(part).grow(vs * 0.5)
		box = ab if use.is_empty() else box.merge(ab)
		use.append(part)
	if use.is_empty():
		return null
	var lo := (box.position / vs).floor()
	var hi := (box.end / vs).ceil()
	var size := Vector3i(hi - lo)
	var g := VoxelGrid.new(size, vs, lo * vs)
	for part in use:
		_fill(g, part)
	return g


static func _fill(g: VoxelGrid, part: Dictionary) -> void:
	var vs := g.vs
	var ab := part_aabb(part).grow(vs * 0.5)
	var x0 := maxi(1, int(floor((ab.position.x - g.origin.x) / vs)))
	var y0 := maxi(1, int(floor((ab.position.y - g.origin.y) / vs)))
	var z0 := maxi(1, int(floor((ab.position.z - g.origin.z) / vs)))
	var x1 := mini(g.sx - 2, int(ceil((ab.end.x - g.origin.x) / vs)))
	var y1 := mini(g.sy - 2, int(ceil((ab.end.y - g.origin.y) / vs)))
	var z1 := mini(g.sz - 2, int(ceil((ab.end.z - g.origin.z) / vs)))
	var inv := P.xform(part).affine_inverse()
	var t: String = part["t"]
	var minh := vs * 0.52
	var md := Pal.mat(part["m"])
	var vm: int = md["vox"]
	var pat: int = md["pat"]
	var jit: float = md["jit"]
	var base: Color = part["c"]
	var seed: int = part["s"]
	var pvar := 1.0 + (hash3(seed, 7, 3) - 0.5) * 0.14
	# grain axis (same rule as the 3D builder)
	var gaxis := 0
	if t == "box":
		var s: Vector3 = part["size"]
		gaxis = 1 if (s.y >= s.x and s.y >= s.z) else (2 if (s.z >= s.x and s.z >= s.y) else 0)
	elif t in ["cyl", "lathe", "limb", "blade"]:
		gaxis = 1
	# precompute shape params
	var hs := Vector3.ZERO
	if t == "box":
		hs = (part["size"] as Vector3) * 0.5
		hs = Vector3(maxf(hs.x, minh), maxf(hs.y, minh), maxf(hs.z, minh))
	var rad := Vector3.ONE
	if t == "ell":
		rad = part["rad"]
		rad = Vector3(maxf(rad.x, minh), maxf(rad.y, minh), maxf(rad.z, minh))
	var L := 0.0
	if t == "limb":
		L = (part["b"] - part["a"]).length()
	var prof: Array = part.get("prof", [])
	var poly: PackedVector2Array = part.get("poly", PackedVector2Array())
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			var row := (y * g.sz + z) * g.sx
			for x in range(x0, x1 + 1):
				var wp := g.origin + Vector3(x + 0.5, y + 0.5, z + 0.5) * vs
				var q := inv * wp
				var inside := false
				match t:
					"box":
						inside = absf(q.x) <= hs.x and absf(q.y) <= hs.y and absf(q.z) <= hs.z
					"cyl":
						var hh: float = part["h"]
						if q.y >= -vs * 0.3 and q.y <= hh + vs * 0.3:
							var r: float = lerpf(part["rad"], part["rad2"], clampf(q.y / hh, 0.0, 1.0))
							r = maxf(r, minh)
							inside = q.x * q.x + q.z * q.z <= r * r
					"lathe":
						var r := _lathe_r(prof, q.y)
						if r > 0.0:
							r = maxf(r, minh)
							inside = q.x * q.x + q.z * q.z <= r * r
					"ell":
						var e := q / rad
						inside = e.length_squared() <= 1.0
					"limb":
						var tt := clampf(q.y / L, 0.0, 1.0) if L > 0.0 else 0.0
						var r := maxf(lerpf(part["ra"], part["rb"], tt), minh)
						inside = (q - Vector3(0, tt * L, 0)).length_squared() <= r * r
					"torus":
						var R: float = part["R"]
						var rr: float = maxf(part["rr"], minh)
						var dxz := Vector2(q.x, q.z).length() - R
						if dxz * dxz + q.y * q.y <= rr * rr:
							var arc: float = part["arc"]
							if arc >= 359.0:
								inside = true
							else:
								var a := fposmod(atan2(q.z, q.x), TAU)
								inside = a <= deg_to_rad(arc)
					"ext":
						var hd: float = maxf(part["d"] * 0.5, minh)
						if absf(q.z) <= hd:
							inside = Geometry2D.is_point_in_polygon(Vector2(q.x, q.y), poly)
					"blade":
						var bl: float = part["len"]
						if q.y >= 0.0 and q.y <= bl:
							var hw: float = part["w"] * 0.5
							var tip: float = part["tip"]
							var y1b := bl - tip
							var w := hw if q.y <= y1b else hw * (bl - q.y) / maxf(tip, 0.001)
							w = maxf(w, minh)
							if absf(q.x) <= w:
								var th := maxf(part["th"] * 0.5 * (1.0 - absf(q.x) / w), minh)
								inside = absf(q.z) <= th
				if not inside:
					continue
				var i := row + x
				g.mat[i] = vm
				g.col[i] = _shade(base, pat, jit, pvar, q, gaxis, vs, seed, x, y, z)


static func _lathe_r(prof: Array, y: float) -> float:
	var best := -1.0
	for k in prof.size() - 1:
		var a: Vector2 = prof[k]
		var b: Vector2 = prof[k + 1]
		var lo := minf(a.y, b.y)
		var hi := maxf(a.y, b.y)
		if y < lo or y > hi:
			continue
		var r := a.x if hi - lo < 0.00001 else lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
		if hi - lo < 0.00001:
			r = maxf(a.x, b.x)
		best = maxf(best, r)
	return best


static func _shade(base: Color, pat: int, jit: float, pvar: float, q: Vector3, gaxis: int,
		vs: float, seed: int, x: int, y: int, z: int) -> int:
	var k := pvar * (1.0 + (hash3(x, y, z) - 0.5) * 2.0 * jit)
	var qi := Vector3i((q / vs).floor())
	match pat:
		1:  # wood: rows along the grain share a tone, plus dark grain lines
			var a := qi.y if gaxis == 0 else qi.x
			var b := qi.z if gaxis != 2 else qi.y
			var along := qi.x if gaxis == 0 else (qi.y if gaxis == 1 else qi.z)
			var row := hash3(a + seed, b, 11)
			k *= 0.9 + 0.2 * row
			if hash3(a, b + seed, int(floor(along / 7.0))) > 0.9:
				k *= 0.84
		2:  # stone: soft blotches
			var blot := hash3(int(floor(qi.x / 3.0)) + seed, int(floor(qi.y / 3.0)), int(floor(qi.z / 3.0)))
			k *= 0.9 + 0.2 * blot
		3:  # cloth: faint check
			k *= 0.97 + 0.06 * float((qi.x + qi.y + qi.z) & 1)
		5:  # leather: worn patches
			var w := hash3(int(floor(qi.x / 2.0)), int(floor(qi.y / 2.0)) + seed, int(floor(qi.z / 2.0)))
			k *= 0.9 + 0.18 * w
		7:  # hair: strands down
			k *= 0.85 + 0.3 * hash3(qi.x + seed, 3, qi.z)
		10:
			k *= 0.85 + 0.3 * hash3(int(floor(qi.x / 2.0)), int(floor(qi.y / 2.0)), int(floor(qi.z / 2.0)) + seed)
	var c := Color(clampf(base.r * k, 0, 1), clampf(base.g * k, 0, 1), clampf(base.b * k, 0, 1))
	return (int(c.r * 255.0) << 16) | (int(c.g * 255.0) << 8) | int(c.b * 255.0)
