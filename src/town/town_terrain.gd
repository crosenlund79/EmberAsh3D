class_name TownTerrain
extends RefCounted
## Operation 003: the ground of one district diorama. One voxel grid at 1/4 m
## (Pilot 002's terrain technique): autumn grass and leaf-strewn verges,
## cobbled and dirt roads that run on into the neighbouring dioramas and off
## the edge of the town, the market square, the plank quay, the pond hollow
## and the sea bed. Generated on a worker thread through VoxBake, cached.
##
## No ground surface is generated inside a building's walls: the building has
## its own raised floor (TownBuildings.FLOOR_Y). The Pilot 002 floors lay in
## the terrain's top plane and Z-fought with it.

const VS := 0.25
const DEPTH := 2.0
const SEA_BED := -1.75
## Bumped whenever the generator's output changes (part of the cache key).
const GEN_VERSION := 2


static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _h(x: int, z: int, s: int) -> float:
	return Voxelizer.hash3(x, z, s)


static func _c(c: Color) -> int:
	return (int(clampf(c.r, 0, 1) * 255.0) << 16) | (int(clampf(c.g, 0, 1) * 255.0) << 8) | int(clampf(c.b, 0, 1) * 255.0)


## Thread-safe generator. rect: the district (world XZ). foot: building
## footprints (Rect2, world XZ, walls included).
static func gen(rect: Rect2, foot: Array) -> VoxelGrid:
	var nx := int(rect.size.x / VS)
	var nz := int(rect.size.y / VS)
	var ny := int(DEPTH / VS)
	var g := VoxelGrid.new(Vector3i(nx, ny, nz), VS, Vector3(rect.position.x, -DEPTH, rect.position.y))
	g.skip_bottom = true   # the slab's underside is never seen (Operation 004)
	# autumn: dry, ochre-shot grass, dark earth, wet cobbles
	var grass := Color("#4e5a30")
	var grass_dry := Color("#6c6a38")
	var grass_red := Color("#6a4a2a")
	var dirt := Color("#5e4a36")
	var dirt_dark := Color("#463626")
	var cob := Color("#625c52")
	var cob_l := Color("#7a7264")
	var mortar := Color("#34302a")
	var plank := Color("#5e4a36")
	var soil := Color("#3a2c20")
	var clay := Color("#5e4632")
	var rock := Color("#4e4a44")
	var silt := Color("#2e3430")
	var leaves := [Color("#9a4a22"), Color("#b8862e"), Color("#7a3a1c"), Color("#a8702a"), Color("#6a4a22")]
	var sq_c: Vector2 = TownData.SQUARE["c"]
	var sq_r: Vector2 = TownData.SQUARE["r"]
	var pc: Vector2 = TownData.POND["c"]
	var prx: float = TownData.POND["rx"] + 0.4
	var prz: float = TownData.POND["rz"] + 0.4
	for z in nz:
		for x in nx:
			var wx := rect.position.x + (x + 0.5) * VS
			var wz := rect.position.y + (z + 0.5) * VS
			var p := Vector2(wx, wz)
			var gx := int(floor(wx / VS))
			var gz := int(floor(wz / VS))
			# surfaces
			var road := 99.0
			var surf := ""
			for r in TownData.ROADS:
				var dd := _seg_d(p, r[0], r[1]) - float(r[2])
				if dd < road:
					road = dd
					if dd < 0.0:
						surf = r[3]
			var in_sq := ((p - sq_c) / sq_r).length() < 1.0
			var pq := Vector2((wx - pc.x) / prx, (wz - pc.y) / prz).length()
			var sea := TownData.is_sea(wx, wz)
			var inside := false
			for f in foot:
				if (f as Rect2).grow(-0.18).has_point(p):
					inside = true
			var top: Color
			var top_y := ny - 1          # index of the top voxel layer
			if sea:
				top_y = int((SEA_BED + DEPTH) / VS) - 1
				top = silt.lerp(Color("#3e3e34"), _h(gx, gz, 21) * 0.5)
				if _h(gx, gz, 22) < 0.06:
					top = rock
			elif pq < 1.0:
				# the pond hollow: shelving mud
				top_y = ny - 1 - (2 if pq < 0.8 else 1)
				top = Color("#2a2820").lerp(dirt_dark, pq * 0.6)
			elif in_sq or surf == "cobble":
				var cx := (gx + (gz / 2) % 2) / 2
				var cz := gz / 2
				top = cob.lerp(cob_l, _h(cx, cz, 3) * 0.7).darkened(_h(cx, cz, 4) * 0.15)
				if (gx + (gz / 2) % 2) % 2 == 0 and gz % 2 == 0 and _h(gx, gz, 5) < 0.5:
					top = mortar
				if road > -0.3 and not in_sq:
					top = top.lerp(dirt, 0.4)
			elif surf == "planks":
				var row := gz / 1
				var seam := (gx + int(_h(0, row, 31) * 13.0)) % 11 == 0
				top = plank.lerp(Color("#6e5a44"), _h(gx / 6, row, 32) * 0.6).darkened(0.3 if seam else _h(gx, gz, 33) * 0.1)
			elif surf == "dirt":
				top = dirt.lerp(dirt_dark, _h(gx, gz, 9) * 0.6)
				if road > -0.35:
					top = top.lerp(grass, 0.35)
				if absf(road + 0.75) < 0.14:
					top = top.darkened(0.16)   # wheel ruts
			else:
				var k := _h(gx / 3, gz / 3, 11) * 0.6 + _h(gx, gz, 12) * 0.4
				top = grass.lerp(grass_dry, k * 0.8)
				if _h(gx / 5, gz / 5, 14) < 0.25:
					top = top.lerp(grass_red, 0.4)
				if road < 0.6:
					top = top.lerp(dirt, 0.35)
			# fallen leaves everywhere that is not a busy road
			if not sea and pq >= 1.0 and (surf != "cobble" or road > -0.6 or in_sq):
				var lk := _h(gx, gz, 41)
				var drift := _h(gx / 4, gz / 4, 42)
				if lk < 0.025 + 0.11 * drift * drift * (1.0 if surf == "" else 0.35):
					top = (leaves[int(_h(gx, gz, 43) * 5.0) % 5] as Color).lerp(top, 0.15)
			for y in ny:
				if y > top_y:
					continue
				if inside and y >= ny - 1:
					continue
				var depth := top_y - y
				var c: Color
				if depth == 0:
					c = top
				elif depth <= 1:
					c = soil.lerp(dirt_dark, _h(gx, gz + y * 31, 14) * 0.5)
				elif depth <= 4:
					c = clay.lerp(soil, _h(gx + y * 17, gz, 15) * 0.6)
					if _h(gx, y, gz) < 0.06:
						c = rock.lightened(0.1)
				else:
					c = rock.lerp(clay, _h(gx + y, gz - y, 16) * 0.4).darkened(_h(gx, y * 3, gz) * 0.2)
				var i := g.idx(x + 1, y + 1, z + 1)
				g.mat[i] = 1
				g.col[i] = _c(c)
	return g
