class_name VoxBake
extends RefCounted
## Build pipeline for voxel meshes (Pilot 002, reworked in Operation 004).
##
## A job is {parts, vs} or {gen: Callable -> VoxelGrid, key}; build() fills
## job["mesh"]. Where a mesh comes from, fastest first:
##  1. memory: a strong LRU of recently used meshes within a byte budget
##     (BUDGET), plus a weak map so a mesh some node still shows is never
##     loaded twice. A return visit to a district finds its meshes here.
##     Identical recipes share one mesh: ten identical cottages cost one.
##  2. the disk cache, user://voxcache/<key>.vxm: the compact vertex arrays
##     (see VoxelMesher), zstd-compressed. Read, decoded and uploaded on worker
##     threads, never on the main thread (Operation 003 loaded compressed
##     .res files synchronously, freezing the game for 1.6-3.1 s per district).
##  3. a bake: voxelised and meshed on worker threads, then saved to disk.
## build() never blocks the main thread: it awaits frames until its workers
## are done. A ticket (Dictionary) passed to build() reports progress
## ("done", "total") and can be cancelled ("cancelled" = true): work nobody
## waits for any more is skipped. A key already in flight in another batch
## is waited for, not loaded twice.

const VERSION := "v4"
const DIR := "user://voxcache"
const EXT := ".vxm"
const MAGIC := 0x344d5856   # "VXM4"
## Strong cache budget (estimated vertex + index bytes). One district at full
## detail is about 300-400 MB in the compact format; this keeps the active
## district plus roughly one more (and recent interiors) resident.
const BUDGET := 768 * 1024 * 1024
## Disk cache cap: once a start finds more than this on disk, the files
## written longest ago go until it holds DISK_KEEP. A complete town (every
## district, interior, person and the Underforge) is about 0.4 GB.
const DISK_CAP := 1536 * 1024 * 1024
const DISK_KEEP := 1024 * 1024 * 1024

static var _mem := {}          # key -> WeakRef(ArrayMesh)
static var _lru := {}          # key -> [ArrayMesh, bytes], oldest first
static var _lru_bytes := 0
static var _inflight := {}     # key -> entry (see _entry)
static var _mx := Mutex.new()
static var _mat: ShaderMaterial
static var _purged := false
static var _purge_tid := -1
static var _stop := false
static var stats := {"jobs": 0, "mem_hits": 0, "disk_hits": 0, "built": 0, "build_ms": 0,
	"load_ms": 0, "evicted": 0, "skipped": 0, "waited": 0}
static var use_disk := true
## Meshes are created (uploaded) on the worker threads with a real renderer;
## the headless dummy renderer's mesh storage is not thread-safe, so there the
## main thread creates them (tools and tests; this only makes their main-thread
## numbers conservative).
static var upload_on_main := DisplayServer.get_name() == "headless"


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel_surface.gdshader")
	return _mat


static func job(parts: Array, vs: float, tag := "") -> Dictionary:
	return {"parts": parts, "vs": vs, "tag": tag}


## The cache key: the recipe's content hash and voxel size. j["hash"] may
## carry a precomputed hash_parts(parts) (TownBuilding memoises its own).
static func key_of(j: Dictionary) -> String:
	if j.has("_k"):
		return j["_k"]
	if j.has("key"):
		return "%s_%s" % [VERSION, j["key"]]
	var h: String = j["hash"] if j.has("hash") else hash_parts(j["parts"])
	return "%s_%s_%d" % [VERSION, h, int(round(1.0 / float(j["vs"]) * 1000.0))]


## MD5 of a recipe's binary serialisation (thread-safe; about 6x faster than
## hashing its text form, which cost ~0.5 s per district on the main thread).
static func hash_parts(parts: Array) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(var_to_bytes(parts))
	return h.finish().hex_encode()


static func _path(k: String) -> String:
	return "%s/%s%s" % [DIR, k, EXT]


## Cache statistics for the developer overlay.
static func cache_info() -> Dictionary:
	return {"lru_n": _lru.size(), "lru_mb": _lru_bytes / 1048576.0, "budget_mb": BUDGET / 1048576.0,
		"inflight": _inflight.size()}


## Synchronous single mesh (small things built on demand).
static func mesh_now(parts: Array, vs: float) -> Mesh:
	material()
	var j := job(parts, vs)
	stats["jobs"] += 1
	var k := key_of(j)
	j["_k"] = k
	var m := _mem_get(k)
	if m == null:
		var e := _entry(k, j)
		_produce(e)
		m = e["mesh"]
		_keep(k, m, e["bytes"])
	return m


## Resolves every job without blocking the main thread. Await from a Node
## context. progress: called once a frame while waiting. ticket: optional
## Dictionary; gets "total" and "done", and "cancelled" = true abandons the
## batch (its jobs may be left without a mesh). high: use every worker
## (interactive loads); false for background work.
static func build(jobs: Array, tree: SceneTree, progress: Callable = Callable(), ticket = null, high := true) -> void:
	material()
	_purge_old()
	_collect_purge()
	var t := {} if ticket == null else (ticket as Dictionary)
	t["total"] = jobs.size()
	t["done"] = 0
	var own := []       # entries this batch produces
	var waits := []     # [job, entry] produced by another batch
	var by_key := {}    # key -> entry, for duplicates inside the batch
	var pending := []   # jobs to fill from an entry
	var hits := 0
	var t0 := Time.get_ticks_msec()
	for j in jobs:
		stats["jobs"] += 1
		var k := key_of(j)
		j["_k"] = k
		var m := _mem_get(k)
		if m != null:
			j["mesh"] = m
			hits += 1
			continue
		pending.append(j)
		if by_key.has(k):
			continue
		if _inflight.has(k):
			var e: Dictionary = _inflight[k]
			_mx.lock()
			e["refs"] += 1
			_mx.unlock()
			by_key[k] = e
			waits.append(e)
			stats["waited"] += 1
		else:
			var e := _entry(k, j)
			_inflight[k] = e
			by_key[k] = e
			own.append(e)
	t["total"] = hits + own.size() + waits.size()
	t["done"] = hits
	if pending.is_empty():
		return
	var tid := -1
	if not own.is_empty():
		tid = _group(func(i: int): _run(own[i]), own.size(), -1, high, "voxel load")
	while true:
		var done := hits
		if tid >= 0:
			done += WorkerThreadPool.get_group_processed_element_count(tid)
		var all_waits := true
		for e in waits:
			if e["done"]:
				done += 1
			else:
				all_waits = false
		t["done"] = done
		if all_waits and (tid < 0 or WorkerThreadPool.is_group_task_completed(tid)):
			break
		if t.get("cancelled", false):
			_release(own)
			_release(waits)
			t["cancelled_seen"] = true
			# our group task must still be collected; its skipped elements end fast
			if tid >= 0:
				while not WorkerThreadPool.is_group_task_completed(tid):
					await tree.process_frame
				_collect(tid)
				await _upload(own, tree)
				_finish(own)
			return
		if progress.is_valid():
			progress.call()
		await tree.process_frame
	if tid >= 0:
		_collect(tid)
		await _upload(own, tree)
		_finish(own)
	_release(waits)
	for j in pending:
		var e: Dictionary = by_key[j["_k"]]
		if e["mesh"] != null:
			j["mesh"] = e["mesh"]
		else:
			# its producer was cancelled and skipped it before we asked: do it now
			var again := [_entry(j["_k"], j)]
			_inflight[j["_k"]] = again[0]
			var tid2 := _group(func(i: int): _run(again[i]), 1, -1, high, "voxel load")
			while not WorkerThreadPool.is_group_task_completed(tid2):
				await tree.process_frame
			_collect(tid2)
			await _upload(again, tree)
			_finish(again)
			j["mesh"] = again[0]["mesh"]
			by_key[j["_k"]] = again[0]
	t["done"] = t["total"]
	stats["load_ms"] += Time.get_ticks_msec() - t0


## Background: make sure every job has a disk cache file (bakes the missing
## ones on low-priority workers, loads nothing). For the first start: the
## other districts are prepared while the player looks at the first one.
static func prewarm(jobs: Array, tree: SceneTree, ticket = null) -> void:
	if not use_disk:
		return
	_purge_old()
	var t := {} if ticket == null else (ticket as Dictionary)
	var work := jobs
	t["total"] = work.size()
	t["done"] = 0
	if work.is_empty():
		return
	var one := func(i: int) -> void:
		if t.get("cancelled", false):
			return
		if _stop:
			return
		var jj: Dictionary = work[i]
		var k := key_of(jj)
		if FileAccess.file_exists(_path(k)):
			return
		_save(k, _bake(jj))
	var tid := _group(one, work.size(), -1, false, "voxel prewarm")
	while not WorkerThreadPool.is_group_task_completed(tid):
		t["done"] = WorkerThreadPool.get_group_processed_element_count(tid)
		await tree.process_frame
	_collect(tid)
	t["done"] = work.size()


## The game is closing: background work stops at its next element.
static func shutdown() -> void:
	_stop = true
	# collect every running group before the tree goes (an uncollected
	# group at exit aborts the engine); their remaining elements skip
	for tid in _tids.duplicate():
		_collect(tid)
	if _purge_tid >= 0:
		WorkerThreadPool.wait_for_task_completion(_purge_tid)
		_purge_tid = -1
	# let go of every mesh now, while the renderer still exists: static
	# variables and suspended loaders are otherwise freed after it
	_mx.lock()
	for e in _inflight.values():
		e["mesh"] = null
		e["arrays"] = null
	_inflight.clear()
	_mx.unlock()
	_lru.clear()
	_lru_bytes = 0
	_mem.clear()


static var _tids: Array[int] = []


static func _group(f: Callable, n: int, _elements: int, high: bool, label: String) -> int:
	var tid := WorkerThreadPool.add_group_task(f, n, _elements, high, label)
	_tids.append(tid)
	return tid


static func _collect(tid: int) -> void:
	if _tids.has(tid):
		_tids.erase(tid)
		WorkerThreadPool.wait_for_group_task_completion(tid)


## Drops every strong reference (meshes still shown stay alive).
static func clear_memory() -> void:
	_lru.clear()
	_lru_bytes = 0


static func _entry(k: String, j: Dictionary) -> Dictionary:
	return {"k": k, "j": j, "mesh": null, "bytes": 0, "refs": 1, "done": false, "src": "", "us": 0, "arrays": null}


static func _release(entries: Array) -> void:
	_mx.lock()
	for e in entries:
		e["refs"] -= 1
	_mx.unlock()


## Worker: one entry, unless nobody wants it any more.
static func _run(e: Dictionary) -> void:
	_mx.lock()
	var live: bool = e["refs"] > 0 and not _stop
	_mx.unlock()
	if not live:
		e["src"] = "skip"
		return
	_produce(e)


## Load from disk, or bake (and save); then create the mesh. Any thread.
static func _produce(e: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var arrays = null
	if use_disk:
		arrays = _load(e["k"])
	if arrays != null:
		e["src"] = "disk"
	else:
		arrays = _bake(e["j"])
		if use_disk:
			_save(e["k"], arrays)
		e["src"] = "bake"
	var bytes := 0
	if not (arrays as Array).is_empty():
		bytes = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 20 + (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * 4
	e["bytes"] = bytes
	if upload_on_main and OS.get_thread_caller_id() != OS.get_main_thread_id():
		e["arrays"] = arrays
	else:
		e["mesh"] = VoxelMesher.mesh_from_arrays(arrays, material())
	e["us"] = Time.get_ticks_usec() - t0


## Headless only (upload_on_main): create the batch's meshes a few
## milliseconds per frame, as the workers would with a real renderer.
static func _upload(own: Array, tree: SceneTree) -> void:
	if not upload_on_main:
		return
	var t0 := Time.get_ticks_usec()
	for e in own:
		if e["arrays"] != null:
			e["mesh"] = VoxelMesher.mesh_from_arrays(e["arrays"], material())
			e["arrays"] = null
			if Time.get_ticks_usec() - t0 > 4000:
				await tree.process_frame
				t0 = Time.get_ticks_usec()


## Main thread: publish a batch's meshes to the caches.
static func _finish(own: Array) -> void:
	for e in own:
		if e["arrays"] != null:
			e["mesh"] = VoxelMesher.mesh_from_arrays(e["arrays"], material())
			e["arrays"] = null
		e["done"] = true
		if is_same(_inflight.get(e["k"]), e):
			_inflight.erase(e["k"])
		match e["src"]:
			"skip":
				stats["skipped"] += 1
			"disk":
				stats["disk_hits"] += 1
			"bake":
				stats["built"] += 1
				stats["build_ms"] += int(e.get("us", 0) / 1000)
		if e["mesh"] != null:
			_keep(e["k"], e["mesh"], e["bytes"])


static func _bake(j: Dictionary) -> Array:
	var g: VoxelGrid
	if j.has("gen"):
		g = (j["gen"] as Callable).call()
	else:
		g = Voxelizer.build(j["parts"], j["vs"])
	return VoxelMesher.build_arrays(g)


static func _save(k: String, arrays: Array) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var payload := var_to_bytes([] if arrays.is_empty() else [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_CUSTOM0], arrays[Mesh.ARRAY_CUSTOM1], arrays[Mesh.ARRAY_INDEX]])
	var packed := payload.compress(FileAccess.COMPRESSION_ZSTD)
	# write to a temporary name and rename, so a crash never leaves half a file
	var tmp := _path(k) + ".tmp%d" % OS.get_thread_caller_id()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_32(MAGIC)
	f.store_32(payload.size())
	f.store_buffer(packed)
	f.close()
	DirAccess.rename_absolute(tmp, _path(k))


static func _load(k: String):
	var path := _path(k)
	if not FileAccess.file_exists(path):
		return null
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 8 or b.decode_u32(0) != MAGIC:
		return null
	var raw := b.slice(8).decompress(b.decode_u32(4), FileAccess.COMPRESSION_ZSTD)
	var v = bytes_to_var(raw)
	if not (v is Array):
		return null
	var arr: Array = v
	if arr.is_empty():
		return []
	if arr.size() != 4:
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = arr[0]
	arrays[Mesh.ARRAY_CUSTOM0] = arr[1]
	arrays[Mesh.ARRAY_CUSTOM1] = arr[2]
	arrays[Mesh.ARRAY_INDEX] = arr[3]
	return arrays


static func _mem_get(k: String) -> ArrayMesh:
	if _lru.has(k):
		var rec: Array = _lru[k]
		_lru.erase(k)
		_lru[k] = rec    # most recently used goes last
		stats["mem_hits"] += 1
		return rec[0]
	if _mem.has(k):
		var hit = (_mem[k] as WeakRef).get_ref()
		if hit != null:
			stats["mem_hits"] += 1
			_keep(k, hit, _bytes_of(hit))
			return hit
		_mem.erase(k)
	return null


static func _keep(k: String, m: ArrayMesh, bytes: int) -> void:
	_mem[k] = weakref(m)
	if _lru.has(k):
		_lru_bytes -= (_lru[k] as Array)[1]
		_lru.erase(k)
	_lru[k] = [m, bytes]
	_lru_bytes += bytes
	while _lru_bytes > BUDGET and _lru.size() > 1:
		var old := ""
		for kk in _lru:    # the oldest is first (insertion order)
			old = kk
			break
		_lru_bytes -= (_lru[old] as Array)[1]
		_lru.erase(old)
		stats["evicted"] += 1
	# keep the weak map from collecting dead entries forever
	if _mem.size() > 4 * maxi(256, _lru.size()):
		for kk in _mem.keys():
			if (_mem[kk] as WeakRef).get_ref() == null:
				_mem.erase(kk)


static func _bytes_of(m: ArrayMesh) -> int:
	if m.get_surface_count() == 0:
		return 0
	return m.surface_get_array_len(0) * 20 + m.surface_get_array_index_len(0) * 4


## Once per run, in the background: delete cache files of older formats,
## then the oldest files if the cache is over DISK_CAP.
static func _purge_old() -> void:
	if _purged or not use_disk:
		return
	_purged = true
	var purge := func() -> void:
		var d := DirAccess.open(DIR)
		if d == null:
			return
		var keep := []
		var total := 0
		for f in d.get_files():
			if not f.begins_with(VERSION + "_"):
				d.remove(f)
				continue
			var p := DIR.path_join(f)
			var fa := FileAccess.open(p, FileAccess.READ)
			var n := fa.get_length() if fa != null else 0
			fa = null
			total += n
			keep.append([FileAccess.get_modified_time(p), n, f])
		if total > DISK_CAP:
			keep.sort_custom(func(a, b): return a[0] < b[0])
			for e in keep:
				if total <= DISK_KEEP or _stop:
					break
				d.remove(e[2])
				total -= int(e[1])
	_purge_tid = WorkerThreadPool.add_task(purge, false, "voxel cache purge")


static func _collect_purge() -> void:
	if _purge_tid >= 0 and WorkerThreadPool.is_task_completed(_purge_tid):
		WorkerThreadPool.wait_for_task_completion(_purge_tid)
		_purge_tid = -1


static func tris(m: Mesh) -> int:
	var n := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		n += m.surface_get_array_index_len(s) / 3
	return n
