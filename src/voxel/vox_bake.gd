class_name VoxBake
extends RefCounted
## Pilot 002 build pipeline for voxel meshes:
##  1. memory cache (same recipe + voxel size -> same Mesh, shared by every
##     instance: ten identical cottages cost one mesh). WEAK since Operation
##     003: a mesh lives while some node (or job) uses it and is freed with
##     the last one; coming back reloads it from the disk cache. The strong
##     cache kept every district and interior ever visited in video memory
##     (measured: 1.2 GB after one district, 3.1 GB after visiting all).
##  2. disk cache in user://voxcache (a baked mesh is loaded, not rebuilt, on
##     every later start - the "offline bake" that Pilot 001 only proposed),
##  3. misses are voxelised and meshed on worker threads (pure data), and only
##     the ArrayMesh is created on the main thread.
## A job is {parts, vs} or {gen: Callable -> VoxelGrid, key}; build() fills
## job["mesh"].

const VERSION := "v3"
const DIR := "user://voxcache"

static var _mem := {}          # key -> WeakRef(ArrayMesh)
static var _mat: ShaderMaterial
static var stats := {"jobs": 0, "mem_hits": 0, "disk_hits": 0, "built": 0, "build_ms": 0, "load_ms": 0}
static var use_disk := true


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel_surface.gdshader")
	return _mat


static func job(parts: Array, vs: float, tag := "") -> Dictionary:
	return {"parts": parts, "vs": vs, "tag": tag}


static func key_of(j: Dictionary) -> String:
	if j.has("key"):
		return "%s_%s" % [VERSION, j["key"]]
	return "%s_%s" % [VERSION, (str(j["parts"]) + "|" + str(j["vs"])).md5_text()]


## Synchronous single mesh (small things built on demand, e.g. a re-equip).
static func mesh_now(parts: Array, vs: float) -> Mesh:
	var j := job(parts, vs)
	_resolve(j)
	if not j.has("mesh"):
		_work(j)
		_finish(j)
	return j["mesh"]


## Resolves every job, threading the misses. Await from a Node context.
static func build(jobs: Array, tree: SceneTree, progress: Callable = Callable()) -> void:
	var misses := []
	var t0 := Time.get_ticks_msec()
	for j in jobs:
		_resolve(j)
		if not j.has("mesh"):
			misses.append(j)
	stats["load_ms"] += Time.get_ticks_msec() - t0
	if misses.is_empty():
		return
	# de-duplicate identical misses inside this batch
	var uniq := {}
	var work := []
	for j in misses:
		var k: String = j["_k"]
		if not uniq.has(k):
			uniq[k] = j
			work.append(j)
	var t1 := Time.get_ticks_msec()
	var tid := WorkerThreadPool.add_group_task(func(i: int): _work(work[i]), work.size(), -1, false, "voxel bake")
	while not WorkerThreadPool.is_group_task_completed(tid):
		if progress.is_valid():
			progress.call()
		await tree.process_frame
	WorkerThreadPool.wait_for_group_task_completion(tid)
	for j in work:
		_finish(j)
	for j in misses:
		if not j.has("mesh"):
			j["mesh"] = (uniq[j["_k"]] as Dictionary)["mesh"]
	stats["build_ms"] += Time.get_ticks_msec() - t1


static func _resolve(j: Dictionary) -> void:
	stats["jobs"] += 1
	var k := key_of(j)
	j["_k"] = k
	if _mem.has(k):
		var hit = (_mem[k] as WeakRef).get_ref()
		if hit != null:
			j["mesh"] = hit
			stats["mem_hits"] += 1
			return
		_mem.erase(k)
	if use_disk:
		var path := "%s/%s.res" % [DIR, k]
		if ResourceLoader.exists(path):
			var m := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
			if m != null:
				if m.get_surface_count() > 0:
					m.surface_set_material(0, material())
				_mem[k] = weakref(m)
				j["mesh"] = m
				stats["disk_hits"] += 1


static func _work(j: Dictionary) -> void:
	var g: VoxelGrid
	if j.has("gen"):
		g = (j["gen"] as Callable).call()
	else:
		g = Voxelizer.build(j["parts"], j["vs"])
	j["arrays"] = VoxelMesher.build_arrays(g)


static func _finish(j: Dictionary) -> void:
	var m := VoxelMesher.mesh_from_arrays(j["arrays"], null)
	j.erase("arrays")
	if use_disk:
		DirAccess.make_dir_recursive_absolute(DIR)
		ResourceSaver.save(m, "%s/%s.res" % [DIR, j["_k"]], ResourceSaver.FLAG_COMPRESS)
	if m.get_surface_count() > 0:
		m.surface_set_material(0, material())
	_mem[j["_k"]] = weakref(m)
	j["mesh"] = m
	stats["built"] += 1


static func tris(m: Mesh) -> int:
	var n := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		n += m.surface_get_array_index_len(s) / 3
	return n
