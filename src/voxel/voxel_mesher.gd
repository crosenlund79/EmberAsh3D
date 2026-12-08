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

const AO_CURVE := [0.45, 0.65, 0.84, 1.0]
const NORMALS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const TAN_U := [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]
const TAN_V := [Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0)]
const NORMAL_I := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const CORNER_UV := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const FACE_SHADE := [0.93, 0.93, 1.0, 0.7, 0.9, 0.9]
const EMIT := [0.0, 0.0, 0.0, 1.0, 0.0, 2.0, 3.0]
const GLOSS := [0.0, 0.0, 1.0, 0.0, 0.5, 0.0, 0.0]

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
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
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
	var ao_curve := PackedFloat32Array(AO_CURVE)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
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
				var fuv := Vector2(EMIT[m], GLOSS[m])
				var c0 := Color.hex((col[i] << 8) | 0xff)
				for d in 6:
					var ni := i + dn[d]
					if mat[ni] != 0 and (mat[ni] != 4 or m == 4):
						continue
					var sh: float = FACE_SHADE[d]
					var c := Color(c0.r * sh, c0.g * sh, c0.b * sh)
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
					var f_um := 1.0 if (mat[i - u] != 0 and mat[ni - u] == 0) else 0.0
					var f_up := 2.0 if (mat[i + u] != 0 and mat[ni + u] == 0) else 0.0
					var f_vm := 1.0 if (mat[i - v] != 0 and mat[ni - v] == 0) else 0.0
					var f_vp := 2.0 if (mat[i + v] != 0 and mat[ni + v] == 0) else 0.0
					var mask := Vector2(f_um + f_up, f_vm + f_vp) * 2.0
					var cs: PackedVector3Array = corners[d]
					var nrm: Vector3 = NORMALS[d]
					for k in 4:
						verts.append(base + cs[k])
						norms.append(nrm)
						uvs.append(fuv)
						uv2s.append(CORNER_UV[k] + mask)
					cols.append(Color(c.r, c.g, c.b, ao_curve[ao0]))
					cols.append(Color(c.r, c.g, c.b, ao_curve[ao1]))
					cols.append(Color(c.r, c.g, c.b, ao_curve[ao2]))
					cols.append(Color(c.r, c.g, c.b, ao_curve[ao3]))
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
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = inds
	return arrays
