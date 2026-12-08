class_name P
extends RefCounted
## Shape-part constructors: the single, style-agnostic vocabulary every recipe
## (furniture, architecture, bodies, equipment) is written in.
##
## A part is a plain Dictionary. Both presentation builders understand every
## part type: Mesh3DBuilder turns it into smooth, bevelled geometry with a
## procedural material; Voxelizer rasterises it into voxels at the recipe's
## resolution. Recipes therefore never know which style they are drawn in.
##
## Common keys: t (type), p (position), r (rotation, degrees, YXZ), m (material
## class, see Pal.MATERIALS), c (Color tint), s (seed for variation).
## Types:  box{size, bev}  cyl{rad, rad2, h, sides, bev}  ell{rad}
##         lathe{prof (Vector2 r,y list), sides}  limb{a, b, ra, rb}
##         torus{R, rr, arc}  ext{poly, d, bev}  blade{len, w, th, tip}
## Optional: only "3d" / "vox" restricts a part to one style (used sparingly,
## for detail that only makes sense in one medium).

static var _seed := 0


static func _base(t: String, pos: Vector3, mat: String, col, rot: Vector3) -> Dictionary:
	_seed += 1
	return {"t": t, "p": pos, "r": rot, "m": mat, "c": Pal.col(col, mat), "s": _seed}


static func box(size: Vector3, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO, bev := -1.0) -> Dictionary:
	var d := _base("box", pos, mat, col, rot)
	d["size"] = size
	d["bev"] = bev if bev >= 0.0 else minf(0.012, minf(size.x, minf(size.y, size.z)) * 0.25)
	return d


## Cylinder along local Y, base at pos (rad2 = top radius for a frustum/cone).
static func cyl(rad: float, h: float, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO, rad2 := -1.0, sides := 18) -> Dictionary:
	var d := _base("cyl", pos, mat, col, rot)
	d["rad"] = rad
	d["rad2"] = rad if rad2 < 0.0 else rad2
	d["h"] = h
	d["sides"] = sides
	d["bev"] = minf(0.01, minf(rad, h) * 0.2)
	return d


static func ell(rad: Vector3, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO) -> Dictionary:
	var d := _base("ell", pos, mat, col, rot)
	d["rad"] = rad
	return d


static func sph(r: float, pos: Vector3, mat: String, col = null) -> Dictionary:
	return ell(Vector3(r, r, r), pos, mat, col)


## Surface of revolution around local Y; prof = [Vector2(radius, y), ...]
## bottom to top. Radius 0 at an end closes it.
static func lathe(prof: Array, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO, sides := 20) -> Dictionary:
	var d := _base("lathe", pos, mat, col, rot)
	d["prof"] = prof
	d["sides"] = sides
	return d


## Tapered capsule from a to b (radii ra, rb) - limbs, handles, rods.
static func limb(a: Vector3, b: Vector3, ra: float, rb: float, mat: String, col = null) -> Dictionary:
	var d := _base("limb", a, mat, col, Vector3.ZERO)
	d["a"] = a
	d["b"] = b
	d["ra"] = ra
	d["rb"] = rb
	return d


## Torus in the local XZ plane (ring of radius R, tube radius rr).
static func torus(R: float, rr: float, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO, arc := 360.0) -> Dictionary:
	var d := _base("torus", pos, mat, col, rot)
	d["R"] = R
	d["rr"] = rr
	d["arc"] = arc
	return d


## Extruded 2D polygon (local XY), depth d along Z, centred.
static func ext(poly: Array, depth: float, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO, bev := 0.006) -> Dictionary:
	var d := _base("ext", pos, mat, col, rot)
	d["poly"] = PackedVector2Array(poly)
	d["d"] = depth
	d["bev"] = bev
	return d


## Blade along local +Y from pos: diamond cross-section, edges sharp, tip.
static func blade(length: float, w: float, th: float, tip: float, pos: Vector3, mat: String, col = null, rot := Vector3.ZERO) -> Dictionary:
	var d := _base("blade", pos, mat, col, rot)
	d["len"] = length
	d["w"] = w
	d["th"] = th
	d["tip"] = tip
	return d


static func only(part: Dictionary, style: String) -> Dictionary:
	part["only"] = style
	return part


## Transform a list of parts (used to place a sub-recipe inside another).
static func moved(parts: Array, offset: Vector3, rot_y_deg := 0.0, scale := 1.0) -> Array:
	var out := []
	var b := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	for src in parts:
		var q: Dictionary = src.duplicate(true)
		q["p"] = b * (src["p"] * scale) + offset
		if q["t"] == "limb":
			q["a"] = b * (src["a"] * scale) + offset
			q["b"] = b * (src["b"] * scale) + offset
			q["ra"] = src["ra"] * scale
			q["rb"] = src["rb"] * scale
		else:
			var r: Vector3 = src["r"]
			# compose rotation: parent Y rotation applied after the part's own
			var pb := Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Basis.from_euler(r * (PI / 180.0), EULER_ORDER_YXZ)
			q["r"] = pb.get_euler(EULER_ORDER_YXZ) * (180.0 / PI)
			if scale != 1.0:
				_scale_part(q, scale)
		out.append(q)
	return out


## Transform a list of parts by a full rigid transform (no scale): used to
## bake a posed character (bone transforms) into one mesh.
static func xformed(parts: Array, T: Transform3D) -> Array:
	var out := []
	for src in parts:
		var q: Dictionary = src.duplicate(true)
		q["p"] = T * (src["p"] as Vector3)
		if q["t"] == "limb":
			q["a"] = T * (src["a"] as Vector3)
			q["b"] = T * (src["b"] as Vector3)
		else:
			var r: Vector3 = src["r"]
			var pb := T.basis * Basis.from_euler(r * (PI / 180.0), EULER_ORDER_YXZ)
			q["r"] = pb.get_euler(EULER_ORDER_YXZ) * (180.0 / PI)
		out.append(q)
	return out


static func _scale_part(q: Dictionary, k: float) -> void:
	for key in ["size", "rad", "rad2", "h", "R", "rr", "d", "len", "w", "th", "tip", "bev"]:
		if q.has(key):
			q[key] = q[key] * k
	if q.has("prof"):
		var np := []
		for v in q["prof"]:
			np.append(v * k)
		q["prof"] = np
	if q.has("poly"):
		var pp := PackedVector2Array()
		for v in q["poly"]:
			pp.append(v * k)
		q["poly"] = pp


## The part's local frame (position + rotation).
static func xform(part: Dictionary) -> Transform3D:
	if part["t"] == "limb":
		var a: Vector3 = part["a"]
		var b: Vector3 = part["b"]
		var dir := b - a
		var y := dir.normalized() if dir.length() > 0.0001 else Vector3.UP
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y).normalized()
		return Transform3D(Basis(x, y, z), a)
	var r: Vector3 = part["r"]
	return Transform3D(Basis.from_euler(r * (PI / 180.0), EULER_ORDER_YXZ), part["p"])
