class_name Terrain
extends RefCounted
## Pilot 002: the diorama block the village stands on. One voxel grid at
## 1/4 m: grass, dirt lanes and a cobbled square on top, and the cut faces of
## the block show soil strata, roots and stones, as if a slice of country had
## been lifted out and set on a display plinth. Generated on a worker thread
## through VoxBake (custom `gen` job), cached on disk like every other mesh.

const VS := 0.25
const DEPTH := 2.0          # metres of soil shown on the cut faces

## Lanes: [from, to, half width]. Plaza: centre + radii. Everything in XZ.
static func lanes(buildings: Array) -> Array:
	var L := [
		[Vector2(-24, 11.0), Vector2(24, 11.0), 1.55],     # the high road
		[Vector2(-1.5, 11.0), Vector2(-1.5, 18.0), 0.9],   # to the reeve
		[Vector2(-5.5, 6.4), Vector2(5.5, 6.4), 1.7],      # in front of the smithy
		[Vector2(-1.6, 5.0), Vector2(-1.6, 11.0), 1.0],
		[Vector2(-15.0, -4.0), Vector2(-15.0, 11.0), 0.8], # back lane to the storehouse
		[Vector2(14.0, -5.0), Vector2(14.0, 11.0), 0.8],
	]
	for b in buildings:
		var bd: Dictionary = b
		if bd["id"] == "smithy":
			continue
		var spec: Dictionary = bd["spec"]
		var dx: float = (spec.get("walls", {}).get("front", {}) as Dictionary).get("door", 0.0)
		var bas := Basis(Vector3.UP, deg_to_rad(bd["rot"]))
		var p0: Vector3 = bd["pos"] + bas * Vector3(dx, 0, spec["d"] * 0.5 + 0.4)
		var p1: Vector3 = bd["pos"] + bas * Vector3(dx, 0, spec["d"] * 0.5 + 2.6)
		L.append([Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), 0.7])
		# and on to the road
		L.append([Vector2(p1.x, p1.z), Vector2(p1.x, 11.0), 0.7])
	return L


static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _h(x: int, z: int, s: int) -> float:
	return Voxelizer.hash3(x, z, s)


static func _c(c: Color) -> int:
	return (int(clampf(c.r, 0, 1) * 255.0) << 16) | (int(clampf(c.g, 0, 1) * 255.0) << 8) | int(clampf(c.b, 0, 1) * 255.0)


## Thread-safe generator (pure data in, VoxelGrid out).
static func gen(block: Rect2, lane_list: Array, plaza_c: Vector2, plaza_r: Vector2, foot: Array) -> VoxelGrid:
	var nx := int(block.size.x / VS)
	var nz := int(block.size.y / VS)
	var ny := int(DEPTH / VS)
	var g := VoxelGrid.new(Vector3i(nx, ny, nz), VS, Vector3(block.position.x, -DEPTH, block.position.y))
	var grass := Color("#56603a")
	var grass_dry := Color("#6e6a42")
	var dirt := Color("#6a563e")
	var dirt_dark := Color("#54442f")
	var cob := Color("#6e675c")
	var mortar := Color("#3e3830")
	var soil := Color("#3e2e22")
	var clay := Color("#6a4e36")
	var rock := Color("#57524c")
	for z in nz:
		for x in nx:
			var wx := block.position.x + (x + 0.5) * VS
			var wz := block.position.y + (z + 0.5) * VS
			var p := Vector2(wx, wz)
			# ragged, hand-cut edge of the block
			var edge := minf(minf(x, nx - 1 - x), minf(z, nz - 1 - z))
			var drop := 0
			if edge < 1.0 and _h(x, z, 7) < 0.35:
				drop = 1 + int(_h(x, z, 8) * 3.0)
			# what is the surface here?
			var lane := 99.0
			for l in lane_list:
				lane = minf(lane, _seg_d(p, l[0], l[1]) - l[2])
			var pq := (p - plaza_c) / plaza_r
			var in_plaza := pq.length() < 1.0
			var under := false
			var inside := false
			for f in foot:
				if (f as Rect2).grow(0.1).has_point(p):
					under = true
				# Operation 003: no ground surface inside a building. Its floor
				# (planks or flags, top at y = 0) used to lie in the same plane
				# as this top layer, and the two Z-fought. The walls cover the
				# cut edge (the footprint includes their thickness).
				if (f as Rect2).grow(-0.18).has_point(p):
					inside = true
			var top: Color
			if in_plaza or under:
				# cobbles: stones of 2x2 cells with mortar lines
				var cx := (x + (z / 2) % 2) / 2
				var cz := z / 2
				var m := (x + (z / 2) % 2) % 2 == 0 and z % 2 == 0
				top = cob.lerp(Color("#857c6c"), _h(cx, cz, 3) * 0.7).darkened(_h(cx, cz, 4) * 0.15)
				if m and _h(x, z, 5) < 0.5:
					top = mortar
				if in_plaza and pq.length() > 0.93 and not under:
					top = top.lerp(dirt, 0.5)
			elif lane < 0.0:
				top = dirt.lerp(dirt_dark, _h(x, z, 9) * 0.6)
				if lane > -0.35:
					top = top.lerp(grass, 0.35)
				# wheel ruts on the high road
				if absf(absf(wz - 11.0) - 0.75) < 0.13 and absf(wz - 11.0) < 1.6:
					top = top.darkened(0.18)
			else:
				var k := _h(x / 3, z / 3, 11) * 0.6 + _h(x, z, 12) * 0.4
				top = grass.lerp(grass_dry, k * 0.7)
				if lane < 0.5:
					top = top.lerp(dirt, 0.3)
				if _h(x, z, 13) < 0.04:
					top = top.lightened(0.12)
			for y in ny:
				if y >= ny - drop:
					continue
				if inside and y == ny - 1:
					continue
				var depth := ny - 1 - y           # 0 = surface layer
				var c: Color
				if depth == 0:
					c = top
				elif depth <= 1:
					c = soil.lerp(dirt_dark, _h(x, z + y * 31, 14) * 0.5)
				elif depth <= 4:
					c = clay.lerp(soil, _h(x + y * 17, z, 15) * 0.6)
					if _h(x, y, z) < 0.06:
						c = rock.lightened(0.1)
				else:
					c = rock.lerp(clay, _h(x + y, z - y, 16) * 0.4).darkened(_h(x, y * 3, z) * 0.2)
				var i := g.idx(x + 1, y + 1, z + 1)
				g.mat[i] = 1
				g.col[i] = _c(c)
	return g


## The wooden display plinth under the block (ordinary parts).
static func plinth(block: Rect2) -> Array:
	var o := []
	var c := block.get_center()
	var s := block.size
	o.append(P.box(Vector3(s.x + 0.9, 0.5, s.y + 0.9), Vector3(c.x, -DEPTH - 0.25, c.y), "wood_dark", "#2e2018", Vector3.ZERO, 0.05))
	o.append(P.box(Vector3(s.x + 1.3, 0.16, s.y + 1.3), Vector3(c.x, -DEPTH - 0.58, c.y), "wood_dark", "#241810", Vector3.ZERO, 0.04))
	# a brass label plate on the front
	o.append(P.box(Vector3(3.6, 0.28, 0.06), Vector3(c.x, -DEPTH - 0.25, block.end.y + 0.48), "brass", "#9a7a3a", Vector3.ZERO, 0.02))
	return o
