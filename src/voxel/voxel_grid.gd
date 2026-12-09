class_name VoxelGrid
extends RefCounted
## Dense voxel volume: one material byte + one 0xRRGGBB colour per cell, with
## an always-empty one-cell border so the mesher never bounds-checks.
## Technique adapted from VoxelRacing src/voxel/voxel_grid.gd.
## Cell (x,y,z) occupies [origin + (x,y,z)*vs, origin + (x+1,y+1,z+1)*vs).

var sx: int
var sy: int
var sz: int
var vs: float
var origin: Vector3
var mat: PackedByteArray
var col: PackedInt32Array
## Operation 004: skip the downward faces of the lowest layer (never seen:
## the underside of a terrain slab).
var skip_bottom := false


func _init(size: Vector3i, voxel_size: float, org: Vector3) -> void:
	sx = size.x + 2
	sy = size.y + 2
	sz = size.z + 2
	vs = voxel_size
	origin = org - Vector3(vs, vs, vs)
	mat = PackedByteArray()
	mat.resize(sx * sy * sz)
	col = PackedInt32Array()
	col.resize(sx * sy * sz)


func idx(x: int, y: int, z: int) -> int:
	return (y * sz + z) * sx + x


func count() -> int:
	var n := 0
	for m in mat:
		if m != 0:
			n += 1
	return n
