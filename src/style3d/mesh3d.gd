class_name Mesh3DBuilder
extends RefCounted
## Direction A builder: turns shape parts (P) into smooth, bevelled meshes.
## One surface per material class; per-vertex colour carries the part tint and
## CUSTOM0 carries the part-local "grain" coordinate + seed, which the
## procedural surface shader (shaders/stylized_surface.gdshader) uses for wood
## grain, stone, cloth weave, brushed metal and so on. No textures are stored:
## every surface is generated, so new props cost a recipe, not a texture set.

const SMOOTH_DEG := 38.0

var _surf := {}  # material -> {v, n, c, u, i}


static func build(parts: Array) -> ArrayMesh:
	var b := Mesh3DBuilder.new()
	for part in parts:
		if part.get("only", "3d") != "3d":
			continue
		b._add_part(part)
	return b._commit()


func _s(mat: String) -> Dictionary:
	if not _surf.has(mat):
		_surf[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
			"u": PackedFloat32Array(), "i": PackedInt32Array()}
	return _surf[mat]


func _commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var names := _surf.keys()
	names.sort()
	for mat in names:
		var s: Dictionary = _surf[mat]
		if s["i"].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s["v"]
		arr[Mesh.ARRAY_NORMAL] = s["n"]
		arr[Mesh.ARRAY_COLOR] = s["c"]
		arr[Mesh.ARRAY_CUSTOM0] = s["u"]
		arr[Mesh.ARRAY_INDEX] = s["i"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Materials3D.get_mat(mat))
		mesh.surface_set_name(mesh.get_surface_count() - 1, mat)
	return mesh


# --- emit helpers -----------------------------------------------------------

## Appends local geometry (verts/normals in part space, grain coords) to the
## material surface, transformed by xf.
func _emit(part: Dictionary, xf: Transform3D, lv: PackedVector3Array, ln: PackedVector3Array,
		li: PackedInt32Array, grain_perm: int) -> void:
	var s := _s(part["m"])
	var base: int = s["v"].size()
	var col: Color = part["c"]
	var seed := float(part["s"] % 997) * 0.731
	var nb := xf.basis.inverse().transposed()
	var vv: PackedVector3Array = s["v"]
	var nn: PackedVector3Array = s["n"]
	var cc: PackedColorArray = s["c"]
	var uu: PackedFloat32Array = s["u"]
	for k in lv.size():
		var p := lv[k]
		vv.append(xf * p)
		nn.append((nb * ln[k]).normalized())
		cc.append(col)
		var g := p
		if grain_perm == 1:
			g = Vector3(p.y, p.x, p.z)
		elif grain_perm == 2:
			g = Vector3(p.z, p.y, p.x)
		uu.append(g.x)
		uu.append(g.y)
		uu.append(g.z)
		uu.append(seed)
	var ii: PackedInt32Array = s["i"]
	for k in li:
		ii.append(base + k)
	s["v"] = vv
	s["n"] = nn
	s["c"] = cc
	s["u"] = uu
	s["i"] = ii


func _add_part(part: Dictionary) -> void:
	var xf := P.xform(part)
	match part["t"]:
		"box":
			var size: Vector3 = part["size"]
			var g := _box(size * 0.5, part["bev"])
			var perm := 0
			if size.y >= size.x and size.y >= size.z:
				perm = 1
			elif size.z >= size.x and size.z >= size.y:
				perm = 2
			_emit(part, xf, g[0], g[1], g[2], perm)
		"cyl":
			var r: float = part["rad"]
			var r2: float = part["rad2"]
			var h: float = part["h"]
			var b: float = part["bev"]
			var prof := [Vector2(0, 0), Vector2(r - b, 0), Vector2(r, b), Vector2(r2, h - b), Vector2(maxf(r2 - b, 0.0), h), Vector2(0, h)]
			var g := _lathe(prof, part["sides"])
			_emit(part, xf, g[0], g[1], g[2], 1)
		"lathe":
			var g := _lathe(part["prof"], part["sides"])
			_emit(part, xf, g[0], g[1], g[2], 1)
		"ell":
			var g := _ellipsoid(part["rad"])
			_emit(part, xf, g[0], g[1], g[2], 0)
		"limb":
			var L: float = (part["b"] - part["a"]).length()
			var g := _capsule(L, part["ra"], part["rb"])
			_emit(part, xf, g[0], g[1], g[2], 1)
		"torus":
			var g := _torus(part["R"], part["rr"], part["arc"])
			_emit(part, xf, g[0], g[1], g[2], 0)
		"ext":
			var g := _extrude(part["poly"], part["d"], part["bev"])
			_emit(part, xf, g[0], g[1], g[2], 0)
		"blade":
			var g := _blade(part["len"], part["w"], part["th"], part["tip"])
			_emit(part, xf, g[0], g[1], g[2], 1)


# --- generators (part-local space) -----------------------------------------------

static func _box(h: Vector3, bev: float) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var r := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	var inner := h - Vector3(r, r, r)
	var coords := []
	for ax in 3:
		var e: float = h[ax]
		if r < 0.0008:
			coords.append([-e, e])
		else:
			coords.append([-e, -e + r * 0.29, -e + r, e - r, e - r * 0.29, e])
	for ax in 3:
		for sgn in [-1.0, 1.0]:
			var ua := (ax + 1) % 3
			var va := (ax + 2) % 3
			var cu: Array = coords[ua]
			var cv: Array = coords[va]
			var base := v.size()
			for j in cv.size():
				for i in cu.size():
					var q := Vector3.ZERO
					q[ax] = h[ax] * sgn
					q[ua] = cu[i]
					q[va] = cv[j]
					var c := q.clamp(-inner, inner)
					var d := q - c
					var nrm := Vector3.ZERO
					nrm[ax] = sgn
					if d.length() > 0.00001:
						nrm = d.normalized()
					v.append(c + nrm * r if r >= 0.0008 else q)
					n.append(nrm)
			var w := cu.size()
			for j in cv.size() - 1:
				for i in w - 1:
					var a := base + j * w + i
					if sgn > 0.0:
						idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
					else:
						idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	return [v, n, idx]


static func _lathe(prof_in: Array, sides: int) -> Array:
	# orient the profile counter-clockwise in the (radius, y) plane so normals face out
	var prof := prof_in
	var area := 0.0
	for i in prof_in.size():
		var a: Vector2 = prof_in[i]
		var b: Vector2 = prof_in[(i + 1) % prof_in.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		prof = prof_in.duplicate()
		prof.reverse()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var cnt := prof.size()
	var seg_n := []
	for i in cnt - 1:
		var d: Vector2 = prof[i + 1] - prof[i]
		seg_n.append(Vector2(d.y, -d.x).normalized() if d.length() > 0.00001 else Vector2(1, 0))
	var cos_lim := cos(deg_to_rad(SMOOTH_DEG))
	for i in cnt - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if (a - b).length() < 0.00001:
			continue
		var ns: Vector2 = seg_n[i]
		var na := ns
		var nb := ns
		if i > 0 and (seg_n[i - 1] as Vector2).dot(ns) > cos_lim:
			na = ((seg_n[i - 1] as Vector2) + ns).normalized()
		if i < cnt - 2 and (seg_n[i + 1] as Vector2).dot(ns) > cos_lim:
			nb = ((seg_n[i + 1] as Vector2) + ns).normalized()
		var base := v.size()
		for k in sides + 1:
			var ang := TAU * float(k) / float(sides)
			var cs := cos(ang)
			var sn := sin(ang)
			v.append(Vector3(a.x * cs, a.y, a.x * sn))
			n.append(Vector3(na.x * cs, na.y, na.x * sn).normalized())
			v.append(Vector3(b.x * cs, b.y, b.x * sn))
			n.append(Vector3(nb.x * cs, nb.y, nb.x * sn).normalized())
		for k in sides:
			var p0 := base + k * 2
			idx.append_array([p0, p0 + 2, p0 + 1, p0 + 2, p0 + 3, p0 + 1])
	return [v, n, idx]


static func _ellipsoid(rad: Vector3) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var rings := 12
	var segs := 20
	var inv := Vector3(1.0 / (rad.x * rad.x), 1.0 / (rad.y * rad.y), 1.0 / (rad.z * rad.z))
	for j in rings + 1:
		var phi := PI * float(j) / float(rings) - PI * 0.5
		for i in segs + 1:
			var th := TAU * float(i) / float(segs)
			var u := Vector3(cos(phi) * cos(th), sin(phi), cos(phi) * sin(th))
			var p := u * rad
			v.append(p)
			n.append((p * inv).normalized())
	for j in rings:
		for i in segs:
			var a := j * (segs + 1) + i
			var b := a + segs + 1
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	return [v, n, idx]


static func _capsule(L: float, ra: float, rb: float) -> Array:
	var prof := []
	var steps := 5
	for k in steps + 1:
		var t := -PI * 0.5 + PI * 0.5 * float(k) / float(steps)
		prof.append(Vector2(cos(t) * ra, sin(t) * ra))
	for k in steps + 1:
		var t := PI * 0.5 * float(k) / float(steps)
		prof.append(Vector2(cos(t) * rb, L + sin(t) * rb))
	return _lathe(prof, 16)


static func _torus(R: float, rr: float, arc: float) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var segs := int(clampf(arc / 12.0, 6, 30))
	var tube := 10
	var a_max := deg_to_rad(arc)
	for i in segs + 1:
		var a := a_max * float(i) / float(segs)
		var cdir := Vector3(cos(a), 0, sin(a))
		for j in tube + 1:
			var b := TAU * float(j) / float(tube)
			var nrm := cdir * cos(b) + Vector3.UP * sin(b)
			v.append(cdir * R + nrm * rr)
			n.append(nrm)
	for i in segs:
		for j in tube:
			var p0 := i * (tube + 1) + j
			var p1 := p0 + tube + 1
			idx.append_array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1])
	return [v, n, idx]


static func _extrude(poly: PackedVector2Array, d: float, bev: float) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var cnt := poly.size()
	var area := 0.0
	for i in cnt:
		var a := poly[i]
		var b := poly[(i + 1) % cnt]
		area += a.x * b.y - b.x * a.y
	var ccw := area > 0.0
	var en := []
	for i in cnt:
		var dd := poly[(i + 1) % cnt] - poly[i]
		var o := Vector2(dd.y, -dd.x).normalized()
		en.append(o if ccw else -o)
	bev = minf(bev, d * 0.45)
	var inset := PackedVector2Array()
	for i in cnt:
		var n1: Vector2 = en[(i - 1 + cnt) % cnt]
		var n2: Vector2 = en[i]
		var bis := (n1 + n2).normalized()
		inset.append(poly[i] - bis * bev / maxf(0.35, bis.dot(n1)))
	var tris := Geometry2D.triangulate_polygon(inset)
	var hz := d * 0.5
	# caps
	for sgn in [1.0, -1.0]:
		var base := v.size()
		for p in inset:
			v.append(Vector3(p.x, p.y, hz * sgn))
			n.append(Vector3(0, 0, sgn))
		for t in range(0, tris.size(), 3):
			if (sgn > 0.0) == ccw:
				idx.append_array([base + tris[t], base + tris[t + 2], base + tris[t + 1]])
			else:
				idx.append_array([base + tris[t], base + tris[t + 1], base + tris[t + 2]])
	# sides (flat per edge): inset front -> outer front -> outer back -> inset back
	for i in cnt:
		var j := (i + 1) % cnt
		var o: Vector2 = en[i]
		var nside := Vector3(o.x, o.y, 0)
		var rings := [
			[Vector3(inset[i].x, inset[i].y, hz), Vector3(inset[j].x, inset[j].y, hz), (nside + Vector3(0, 0, 1)).normalized()],
			[Vector3(poly[i].x, poly[i].y, hz - bev), Vector3(poly[j].x, poly[j].y, hz - bev), nside],
			[Vector3(poly[i].x, poly[i].y, -hz + bev), Vector3(poly[j].x, poly[j].y, -hz + bev), nside],
			[Vector3(inset[i].x, inset[i].y, -hz), Vector3(inset[j].x, inset[j].y, -hz), (nside - Vector3(0, 0, 1)).normalized()],
		]
		for r in 3:
			var A: Array = rings[r]
			var B: Array = rings[r + 1]
			var fn: Vector3 = ((A[2] as Vector3) + (B[2] as Vector3)).normalized()
			var base := v.size()
			v.append_array([A[0], A[1], B[0], B[1]])
			n.append_array([fn, fn, fn, fn])
			if ccw:
				idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
			else:
				idx.append_array([base, base + 2, base + 1, base + 1, base + 2, base + 3])
	return [v, n, idx]


static func _blade(L: float, w: float, th: float, tip: float) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var hw := w * 0.5
	var ht := th * 0.5
	var y1 := maxf(L - tip, 0.0)
	var ring0 := [Vector3(hw, 0, 0), Vector3(0, 0, ht), Vector3(-hw, 0, 0), Vector3(0, 0, -ht)]
	var ring1 := [Vector3(hw * 0.92, y1, 0), Vector3(0, y1, ht * 0.9), Vector3(-hw * 0.92, y1, 0), Vector3(0, y1, -ht * 0.9)]
	var apex := Vector3(0, L, 0)
	for k in 4:
		var k2 := (k + 1) % 4
		_flat_quad(v, n, idx, ring0[k], ring0[k2], ring1[k2], ring1[k])
		_flat_tri(v, n, idx, ring1[k], ring1[k2], apex)
	_flat_quad(v, n, idx, ring0[3], ring0[2], ring0[1], ring0[0])
	return [v, n, idx]


static func _flat_quad(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var nrm := (b - a).cross(d - a).normalized()
	var base := v.size()
	v.append_array([a, b, c, d])
	n.append_array([-nrm, -nrm, -nrm, -nrm])
	idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


static func _flat_tri(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	var base := v.size()
	v.append_array([a, b, c])
	n.append_array([-nrm, -nrm, -nrm])
	idx.append_array([base, base + 1, base + 2])
