extends SceneTree
## Relative render cost of the two directions from the same overview camera.
## On this machine only a software Vulkan rasteriser (lavapipe) is available,
## so absolute numbers are NOT representative of a GPU; the A/B ratio is.
##   tools/xrun.sh 1280x720 -s tools/bench.gd

var main: Node


func _init() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> float:
	var t0 := Time.get_ticks_usec()
	for i in n:
		await process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0 / n


func _run() -> void:
	await main.all_built
	main.hud.set_visible_ui(false)
	main.camrig.set_view(Vector3(0.0, 0.6, 0.0), 32.0, 48.0, 13.5, true)
	for night in [false, true]:
		main.lighting.set_night(night)
		main.lighting.snap()
		for s in ["3d", "vox", "3d", "vox"]:
			main.set_style(s)
			await _frames(4)
			var ms: float = await _frames(10)
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			print("BENCH %s %s frame_ms=%.1f draw_calls=%d primitives=%d" % ["night" if night else "day", s, ms, dc, pr])
	print("BENCH build ", main.dioramas["3d"].stats, " ", main.dioramas["vox"].stats, " tris ", main.tris)
	print("BENCH mem static MB %.1f video MB %.1f" % [OS.get_static_memory_usage() / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	quit()
