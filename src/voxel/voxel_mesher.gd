class_name VoxelMesher
extends RefCounted
## Direction B builder, step 2: face-culled voxel mesher with baked per-vertex
## ambient occlusion. Adapted from VoxelRacing src/voxel/voxel_mesher.gd
## (itself from SirensWentQuiet): one quad per exposed face, 0fps-style vertex
## AO in COLOR.a, quads split along the diagonal that keeps the AO gradient
## smooth, painted face shading, UV2 = face corner for the shader bevel
## plus 2 x (flat-edge mask) so only true corners are bevelled.
## EmberAsh3D: UV = (emit kind 0 none / 1 forge / 2 lamp / 3 steady,
## surface kind 0 matte / 1 metal / 0.5 glass).
##
## Operation 004, compact vertex: 20 bytes instead of 56 (positions, normals,
## colours, UV and UV2 as floats). Same values, same precision:
##   VERTEX   float x3
##   CUSTOM0  RGBA8: the face's shaded sRGB colour, AO in alpha (the colour
##            attribute was already stored as 8 bits per channel)
##   CUSTOM1  RGBA8: x, y = UV2 (corner 0/1 + 2 x flat-edge mask, 0..7) x 32;
##            z = face direction (0..5) + 8 x gloss (0 matte, 1 glass, 2 metal)
##                + 32 x emit kind (0..3); w unused
## The shader rebuilds NORMAL from the face direction. Grids may set
## skip_bottom: the downward faces of their lowest layer are never seen (the
## terrain's underside) and are not generated.

const AO_CURVE := [0.45, 0.65, 0.84, 1.0]
const NORMALS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const TAN_U := [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]
const TAN_V := [Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0)]
const NORMAL_I := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const CORNER_UV := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const FACE_SHADE := [0.93, 0.93, 1.0, 0.7, 0.9, 0.9]
const EMIT := [0.0, 0.0, 0.0, 1.0, 0.0, 2.0, 3.0]
const GLOSS := [0.0, 0.0, 1.0, 0.0, 0.5, 0.0, 0.0]
## Per material: the byte z of CUSTOM1 without the direction (8 x gloss code + 32 x emit).
const MAT_Z := [0, 0, 16, 32, 8, 64, 96]
## Corner UV2 x 32 (byte units) per corner k.
const CORNER_B := [Vector2i(0, 0), Vector2i(32, 0), Vector2i(32, 32), Vector2i(0, 32)]
const CUSTOM_FLAGS := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

static var _CORNERS := _corners()


static func _corners() -> Array:
	var out := []
	for d in 6:
		var n := Vector3(NORMAL_I[d])
		var u := Vector3(TAN_U[d])
		var v := Vector3(TAN_V[d])
		var c := Vector3(0.5, 0.5, 0.5) + n * 0.5
		out.append([c - (u + v) * 0.5, c + (u - v) * 0.5, c + (u + v) * 0.5, c + (v - u) * 0.5])
	return out


static func build_mesh(g: VoxelGrid, material: Material) -> ArrayMesh:
	return mesh_from_arrays(build_arrays(g), material)


static func mesh_from_arrays(arrays: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if arrays.is_empty():
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, CUSTOM_FLAGS)
	if material != null:
		mesh.surface_set_material(0, material)
	return mesh


## Pure data (no engine objects), so it can run on a worker thread.
static func build_arrays(g: VoxelGrid) -> Array:
	if g == null:
		return []
	var mat := g.mat
	var col := g.col
	var sx := g.sx
	var sz := g.sz
	var vs := g.vs
	var dn := PackedInt32Array()
	var du := PackedInt32Array()
	var dv := PackedInt32Array()
	var corners := []
	for d in 6:
		var ni: Vector3i = NORMAL_I[d]
		var ui: Vector3i = TAN_U[d]
		var vi: Vector3i = TAN_V[d]
		dn.append(ni.x + ni.z * sx + ni.y * sx * sz)
		du.append(ui.x + ui.z * sx + ui.y * sx * sz)
		dv.append(vi.x + vi.z * sx + vi.y * sx * sz)
		var cs := PackedVector3Array()
		for k in 4:
			cs.append(_CORNERS[d][k] * vs)
		corners.append(cs)
	var ao_b := PackedInt32Array([int(0.45 * 255.0 + 0.5), int(0.65 * 255.0 + 0.5), int(0.84 * 255.0 + 0.5), 255])
	var skip_bottom := g.skip_bottom
	var verts := PackedVector3Array()
	var c0s := PackedInt32Array()
	var c1s := PackedInt32Array()
	var inds := PackedInt32Array()
	var nverts := 0
	for y in range(1, g.sy - 1):
		for z in range(1, sz - 1):
			var row := (y * sz + z) * sx
			for x in range(1, sx - 1):
				var i := row + x
				var m := mat[i]
				if m == 0:
					continue
				var base := g.origin + Vector3(x, y, z) * vs
				var mz: int = MAT_Z[m]
				var c0 := Color.hex((col[i] << 8) | 0xff)
				for d in 6:
					if d == 3 and skip_bottom and y == 1:
						continue
					var ni := i + dn[d]
					if mat[ni] != 0 and (mat[ni] != 4 or m == 4):
						continue
					var sh: float = FACE_SHADE[d]
					# the colour as the 8-bit sRGB the colour attribute stored
					var rgb := int(clampf(c0.r * sh, 0.0, 1.0) * 255.0 + 0.5) | (int(clampf(c0.g * sh, 0.0, 1.0) * 255.0 + 0.5) << 8) | (int(clampf(c0.b * sh, 0.0, 1.0) * 255.0 + 0.5) << 16)
					var u := du[d]
					var v := dv[d]
					var s_um := 1 if mat[ni - u] != 0 else 0
					var s_up := 1 if mat[ni + u] != 0 else 0
					var s_vm := 1 if mat[ni - v] != 0 else 0
					var s_vp := 1 if mat[ni + v] != 0 else 0
					var c_mm := 1 if mat[ni - u - v] != 0 else 0
					var c_pm := 1 if mat[ni + u - v] != 0 else 0
					var c_pp := 1 if mat[ni + u + v] != 0 else 0
					var c_mp := 1 if mat[ni - u + v] != 0 else 0
					var ao0 := 0 if (s_um and s_vm) else 3 - (s_um + s_vm + c_mm)
					var ao1 := 0 if (s_up and s_vm) else 3 - (s_up + s_vm + c_pm)
					var ao2 := 0 if (s_up and s_vp) else 3 - (s_up + s_vp + c_pp)
					var ao3 := 0 if (s_um and s_vp) else 3 - (s_um + s_vp + c_mp)
					# an edge is "flat" when the same surface simply continues into the
					# neighbouring voxel; only real corners get the bevel, so walls and
					# floors read as continuous surfaces, not as graph paper
					var f_um := 1 if (mat[i - u] != 0 and mat[ni - u] == 0) else 0
					var f_up := 2 if (mat[i + u] != 0 and mat[ni + u] == 0) else 0
					var f_vm := 1 if (mat[i - v] != 0 and mat[ni - v] == 0) else 0
					var f_vp := 2 if (mat[i + v] != 0 and mat[ni + v] == 0) else 0
					# UV2 = corner + 2 x mask, in units of 1/32 (byte = value x 32)
					var mx := (f_um + f_up) * 64
					var my := (f_vm + f_vp) * 64
					var zb := (mz + d) << 16
					var cs: PackedVector3Array = corners[d]
					for k in 4:
						verts.append(base + cs[k])
						var cb: Vector2i = CORNER_B[k]
						c1s.append((cb.x + mx) | ((cb.y + my) << 8) | zb)
					c0s.append(rgb | (ao_b[ao0] << 24))
					c0s.append(rgb | (ao_b[ao1] << 24))
					c0s.append(rgb | (ao_b[ao2] << 24))
					c0s.append(rgb | (ao_b[ao3] << 24))
					if ao0 + ao2 >= ao1 + ao3:
						inds.append_array([nverts, nverts + 2, nverts + 1, nverts, nverts + 3, nverts + 2])
					else:
						inds.append_array([nverts, nverts + 3, nverts + 1, nverts + 1, nverts + 3, nverts + 2])
					nverts += 4
	if nverts == 0:
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_CUSTOM0] = c0s.to_byte_array()
	arrays[Mesh.ARRAY_CUSTOM1] = c1s.to_byte_array()
	arrays[Mesh.ARRAY_INDEX] = inds
	return arrays
