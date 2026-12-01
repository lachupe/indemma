# ticket: PERF.40 (study)
extends "res://tools/frame_cost_probe.gd"

# The HLOD / visibility-range study (2026-11-27): frame_cost_probe's rows and census, plus per view one HS line of memory
# (RSS, the renderer's video, texture and buffer memory, nodes, objects) and per class the triangles that stand within
# 60 / 120 / 250 units of the camera and beyond (node AABB centre), with how many nodes already have a visibility range
# end, a range begin, a visibility parent, or meshes with levels of detail. Same arguments as frame_cost_probe.

func measure_room() -> void:
	collect()
	memory_line()
	distance_census()
	await super.measure_room()

func rss_mb() -> float:
	var out: Array = []
	OS.execute("ps", ["-o", "rss=", "-p", str(OS.get_process_id())], out)
	return float(str(out[0]).strip_edges()) / 1024.0 if not out.is_empty() else -1.0

func memory_line() -> void:
	print("HS mem room=%s rss_mb=%.0f video_mb=%.0f texture_mb=%.0f buffer_mb=%.0f static_mb=%.0f nodes=%d objects=%d resources=%d camera_size=%.1f fps=%s" % [
		room, rss_mb(), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), (app.rig.camera as Camera3D).size,
		str(HeadlessWorld.flag("fps"))])

func distance_census() -> void:
	var camera: Camera3D = root.get_viewport().get_camera_3d()
	var eye: Vector3 = camera.global_position if camera != null else Vector3.ZERO
	var bands: Array[float] = [60.0, 120.0, 250.0]
	var totals: Array[int] = [0, 0, 0, 0]
	var kinds: Array = groups.keys()
	kinds.sort()
	for kind: String in kinds:
		var tris: Array[int] = [0, 0, 0, 0]
		var ranged: int = 0
		var begun: int = 0
		var parented: int = 0
		var lodded: int = 0
		var nodes: int = 0
		for geo: GeometryInstance3D in groups[kind]:
			nodes += 1
			var mesh: Mesh = null
			var instances: int = 1
			if geo is MeshInstance3D:
				mesh = (geo as MeshInstance3D).mesh
			elif geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
				var mm: MultiMesh = (geo as MultiMeshInstance3D).multimesh
				mesh = mm.mesh
				instances = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if mesh == null:
				continue
			var count: int = triangles(mesh) * instances
			if int(_lods.get(mesh.get_instance_id(), 0)) > 0:
				lodded += 1
			ranged += int(geo.visibility_range_end > 0.0)
			begun += int(geo.visibility_range_begin > 0.0)
			parented += int(not geo.visibility_parent.is_empty())
			var centre: Vector3 = geo.global_transform * geo.get_aabb().get_center()
			var distance: float = centre.distance_to(eye)
			var band: int = bands.size()
			for i: int in range(bands.size()):
				if distance < bands[i]:
					band = i
					break
			tris[band] += count
			totals[band] += count
		print("HS dist room=%s class=%s nodes=%d ranged=%d begun=%d parented=%d lodded=%d tris_60=%d tris_120=%d tris_250=%d tris_far=%d" % [
			room, kind, nodes, ranged, begun, parented, lodded, tris[0], tris[1], tris[2], tris[3]])
	print("HS dist room=%s class=ALL tris_60=%d tris_120=%d tris_250=%d tris_far=%d" % [room, totals[0], totals[1], totals[2], totals[3]])
