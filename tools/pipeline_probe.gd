extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# What makes the renderer compile a pipeline, and when a frame waits for it (archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21),
# "followups: the warm-up, 2026-10-02"): the experiment the shader warm-up (ShaderWarmup) is built on. Pieces of the
# project's spatial shaders and a few plain materials are put in the world where no camera draws them (--unseen=far:
# far outside every frustum; hidden: visible = false; off3d: in view, the root viewport's 3D off; layer: on a layer no camera's cull mask has), the engine's
# pipeline counters and the frames' lengths are printed while they stand there, and then they are brought in front of
# the camera (--show=main: the root's; view: a 128 x 128 SubViewport's sharing the world, then the root's), all at
# once. --unseen=none shows them in the frame they are made in, which is what a first sight is.
#
#   XDG_DATA_HOME=$(mktemp -d) XDG_CACHE_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY \
#       ./run.sh --display-driver x11 --rendering-method mobile --script tools/pipeline_probe.gd -- \
#       [--unseen=far|hidden|layer|off3d|none] [--show=main|view] [--wait=600] [--hold=0] [--first=plain] [--label=run]
#
# One line a frame in which a counter rose or which took over 50 ms:
#   FRAME label phase frame ms canvas mesh surface draw specialization
# and PHASE lines with each phase's worst frame, its time and what it compiled. A probe, not a test: exit 0.

const KINDS: Array[int] = [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]

var label: String = "run"
var last: PackedInt32Array = [0, 0, 0, 0, 0]
var stamp: int = 0

func _initialize() -> void:
	call_deferred("run")

func counts() -> PackedInt32Array:
	var now: PackedInt32Array = []
	for kind: int in KINDS:
		now.append(RenderingServer.get_rendering_info(kind))
	return now

func materials() -> Array[Material]:
	# One of each of the project's spatial shaders and a plain one (MapLighting's list), and the library's kinds.
	var found: Array[Material] = WarmMaterials.all()
	found.append(MaterialLibrary.standard(Color(0.6, 0.6, 0.6), 0.85, MaterialLibrary.ALPHA))
	found.append(MaterialLibrary.standard(Color(0.6, 0.6, 0.6), 0.85, MaterialLibrary.CULL_OFF))
	found.append(MaterialLibrary.standard(Color(0.6, 0.6, 0.6), 0.85, MaterialLibrary.UNSHADED))
	return found

## Frames until `frames` have gone by with no counter rising (or `most` frames), each long or busy one printed.
func watch(phase: String, quiet: int, most: int) -> void:
	var worst: float = 0.0
	var began: int = Time.get_ticks_msec()
	var start: PackedInt32Array = counts()
	var still: int = 0
	var frames: int = 0
	while still < quiet and frames < most:
		await process_frame
		frames += 1
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - stamp) / 1000.0
		stamp = now
		var seen: PackedInt32Array = counts()
		var rose: bool = seen != last
		still = 0 if rose else still + 1
		worst = maxf(worst, ms)
		if rose or ms > 50.0:
			frame_line(phase, frames, ms, seen)
		last = seen
	var end: PackedInt32Array = counts()
	print("PHASE %s %s frames=%d ms=%d worst_ms=%.1f canvas=+%d mesh=+%d surface=+%d draw=+%d specialization=+%d cached_scene=%d cached_all=%d pipeline_cache_kb=%d" % [label, phase, frames,
		Time.get_ticks_msec() - began, worst, end[0] - start[0], end[1] - start[1], end[2] - start[2], end[3] - start[3], end[4] - start[4],
		files_under("user://shader_cache", "Scene"), files_under("user://shader_cache", ""), bytes_under("user://vulkan") / 1024])

func frame_line(phase: String, frames: int, ms: float, seen: PackedInt32Array) -> void:
	var view: RID = root.get_viewport_rid()
	print("FRAME %s %s frame=%d ms=%.1f render_cpu_ms=%.2f gpu_ms=%.2f canvas=%d mesh=%d surface=%d draw=%d specialization=%d" % [label,
		phase, frames, ms, RenderingServer.viewport_get_measured_render_time_cpu(view)
		+ RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(view),
		seen[0], seen[1], seen[2], seen[3], seen[4]])

## How many files the shader cache holds under the folders whose name begins with `prefix`.
func files_under(path: String, prefix: String) -> int:
	var found: int = 0
	for folder: String in DirAccess.get_directories_at(path):
		if folder.begins_with(prefix):
			found += files_in(path.path_join(folder))
	return found

func files_in(path: String) -> int:
	var found: int = DirAccess.get_files_at(path).size()
	for folder: String in DirAccess.get_directories_at(path):
		found += files_in(path.path_join(folder))
	return found

func bytes_under(path: String) -> int:
	var sum: int = 0
	for file: String in DirAccess.get_files_at(path):
		var opened := FileAccess.open(path.path_join(file), FileAccess.READ)
		sum += opened.get_length() if opened != null else 0
	return sum

func proven() -> void:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	var worst: float = 0.0
	stamp = Time.get_ticks_usec()
	var wanted: int = 0
	while wanted == 0 or not CompileWait.shared().through(wanted):
		await process_frame
		frames += 1
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - stamp) / 1000.0
		worst = maxf(worst, ms)
		stamp = now
		if ms > 50.0:
			frame_line("proof", frames, ms, counts())
		if frames == 2:
			wanted = CompileWait.shared().ticket()
	var seen: PackedInt32Array = counts()
	print("PROOF %s frames=%d ms=%d worst_ms=%.1f rounds=%d threads=%d mesh=%d surface=%d draw=%d specialization=%d" % [label, frames,
		Time.get_ticks_msec() - began, worst, CompileWait.shared().rounds(), CompileWait.shared().threads(), seen[1], seen[2],
		seen[3], seen[4]])
	stamp = Time.get_ticks_usec()

func run() -> void:
	label = HeadlessWorld.argument("label", "run")
	var unseen: String = HeadlessWorld.argument("unseen", "far")
	var show: String = HeadlessWorld.argument("show", "main")
	var wait: int = int(HeadlessWorld.argument("wait", "600"))
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void: quit(2))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("ENV label=%s method=%s adapter=%s unseen=%s show=%s low_priority_ratio=%s" % [label, RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), unseen, show,
		str(ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio"))])
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	world.add_child(sun)
	var omni := OmniLight3D.new()
	omni.shadow_enabled = true
	omni.position = Vector3(0.0, 3.0, 0.0)
	world.add_child(omni)
	var camera := Camera3D.new()
	camera.far = 200.0
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 24.0), Vector3.ZERO, Vector3.UP)
	camera.current = true
	stamp = Time.get_ticks_usec()
	await watch("empty", 30, 300)
	var box := BoxMesh.new()
	var holder := Node3D.new()
	var away := Vector3(0.0, -5000.0, 0.0)
	match unseen:
		"far":
			holder.position = away
		"hidden":
			holder.visible = false
		"off3d":
			root.disable_3d = true
	world.add_child(holder)
	var index: int = 0
	for material: Material in materials():
		var single := MeshInstance3D.new()
		single.mesh = box
		single.material_override = material
		single.position = Vector3((index % 8 - 4) * 1.5, 0.0, (index / 8) * -1.5)
		if unseen == "layer":
			single.layers = 1 << 15
			camera.cull_mask &= ~(1 << 15)
		holder.add_child(single)
		index += 1
	print("MADE %s pieces=%d" % [label, index])
	if HeadlessWorld.argument("proof", "") == "on":
		await proven()
	elif unseen != "none":
		await watch("unseen", 90, wait)
		var hold: float = float(HeadlessWorld.argument("hold", "0"))
		if hold > 0.0:
			await create_timer(hold).timeout
			stamp = Time.get_ticks_usec()
			await watch("held", 5, 5)
	var view: SubViewport = null
	if show == "view":
		view = SubViewport.new()
		view.size = Vector2i(128, 128)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		world.add_child(view)
		var eye := Camera3D.new()
		eye.far = 200.0
		view.add_child(eye)
		eye.look_at_from_position(away + Vector3(0.0, 14.0, 24.0), away, Vector3.UP)
		eye.current = true
		if unseen == "hidden":
			holder.position = away
			holder.visible = true
		for child: Node in holder.get_children():
			(child as MeshInstance3D).layers = 1
		await watch("shown_in_view", 90, wait)
	if HeadlessWorld.argument("first", "") == "plain":
		var first := MeshInstance3D.new()
		first.mesh = BoxMesh.new()
		first.material_override = MaterialLibrary.standard(Color(0.5, 0.4, 0.3), 0.7)
		world.add_child(first)
		await watch("first_plain", 90, wait)
	holder.position = Vector3.ZERO
	holder.visible = true
	root.disable_3d = false
	for child: Node in holder.get_children():
		(child as MeshInstance3D).layers = 1
	await watch("shown", 90, wait)
	quit(0)
