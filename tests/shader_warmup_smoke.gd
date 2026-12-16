# tier: map
extends "res://tests/test_support.gd"

# The shader warm-up (ShaderWarmup; archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "followups: the warm-up, 2026-10-02"): the kinds
# of surface the game draws, compiled ahead of the first view, a few a frame. It holds:
#
#   - the shipped list (data/render/warm_kinds.json) has kinds, among them the project's own shaders (the floor, the
#     palette, the land, the water, the distant map), plain materials, and a skinned figure's; every one of them can
#     be made again: a plain material from its id (the same combination of features back), a mesh of its vertex
#     format, a shader of its path or one the lighting's list gives;
#   - the see-through twin's id is MaterialLibrary.see_through()'s own combination;
#   - a piece's kinds are read off it: its mesh's format with the material it is drawn in;
#   - the pass spreads over frames: no more than STEP_MOST kinds in one, no frame's own script over SCRIPT_MS, every
#     kind shown, and it ends; a load is held while it runs and no longer, the twins left out of what holds it and
#     shown by the tail after the view opens (`--warm-twins=held`: in it); a view opened after a pass that was not
#     cold is not hidden, one after a cold pass is, until its rooms are built, and then shown;
#   - the stamp (ADR 0242): a start whose stamp matches (same Godot, build, device, view settings, no fewer shader cache
#     files, the pipeline cache there) holds neither the load nor the view, every kind in the tail; one field changed
#     or no stamp holds the load; a warm start whose tail grew the shader cache deletes its stamp;
#   - the modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"), each through the same made-up set: `--warm-hold=none` holds
#     nothing after a cold pass; `--warm-free-view=early` frees the pass's view in the frame the held view is shown; `--warm-hold=hidden`
#     holds the load until the pass's view is gone, leaves the root's 3D on with its camera seeing nothing (whichever
#     camera it is by then), lets the world in by the camera's far plane, a line said before each step is drawn, and
#     puts the cull mask and the far plane back exactly, the far plane its owner set meanwhile; `--warm-pass=plain`
#     makes no view of its own, shows a kind every second frame in the main view and holds nothing; the pipeline
#     cache's chunk is put back;
#   - the record: a kind met that the lists lack is written to the record's file, at most RECORD_MOST of them, and
#     is in the next run's set, after the view (held_and_later(): a first start holds the shipped kinds only); a kind
#     known is not, nor a shader made in code; a recorded kind that cannot be made is forgotten;
#   - in the game on adra.xml with the shipped layers: a walk into Bree and one into Moria's gate meet at most
#     UNKNOWN_MOST kinds the shipped list lacks (they are printed: run tools/warm_kinds.sh --walk when they grow);
#   - where the renderer draws and counts (off screen under xvfb on Mobile or Forward+, with --warm-up=on): the load
#     waits for the pass, and the walks after it ask the renderer for no pipeline at a draw and for at most
#     ASKED_MOST in all (headless nothing is compiled and this part is skipped: four checks, named in a line
#     "SKIPPED, not checked" of the output. No tier runs the test off screen, so the suite never runs them: they are
#     for the second command below, by hand).
#
#   ./run.sh --headless --script tests/shader_warmup_smoke.gd -- --map=$(tools/store_paths.py map)
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method mobile --script tests/shader_warmup_smoke.gd -- --map=$(tools/store_paths.py map) --warm-up=on
#
# The shipped list is written by tools/warm_kinds.sh (ADR 0271).
#
# Map tier.

const MapSource = preload("res://tests/map_source.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## A room of each town, which finds its space (space_holding()).
const BREE_ROOM: String = "mume:5449420"
const MORIA_ROOM: String = "mume:14605767"
## The shaders of the project's the shipped list must have.
const SHADERS: Array[String] = ["terrain", "palette", "water_surface", "horizon"]
## The most one frame of the pass may take its own script (ms), by the wall clock on a busy machine.
const SCRIPT_MS: float = 250.0
## The most kinds the walks may meet that the shipped list lacks, and the most pipelines they may ask for after the
## pass where the renderer counts.
const UNKNOWN_MOST: int = 12
const ASKED_MOST: int = 24
const PACE: int = 6

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	# The first four need no map (made-up sets and the shipped list); the map is asked for first all the same, so that
	# a run without one says so at once. Only in_the_game() loads it.
	shipped_list()
	pieces()
	await pass_spreads()
	record()
	await in_the_game(map_path)
	print("shader_warmup_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func shipped_list() -> void:
	var kinds: Array[Dictionary] = ShaderWarmup.read_file(ShaderWarmup.SHIPPED)
	check(kinds.size() > 20, "the shipped list has kinds (%d)" % kinds.size())
	var materials: Dictionary[String, bool] = {}
	var plain: int = 0
	var skinned: int = 0
	for kind: Dictionary in kinds:
		materials[str(kind["m"])] = true
		plain += int(str(kind["m"]).begins_with(ShaderWarmup.STD))
		skinned += int(bool(kind["i"]))
	var missing: Array[String] = []
	for shader: String in SHADERS:
		if not materials.has("%s/%s.gdshader" % [ShaderWarmup.SHADER_FOLDER, shader]):
			missing.append(shader)
	check(missing.is_empty(), "among them the project's own shaders (missing: %s)" % [missing])
	check(plain > 0 and skinned > 0, "plain materials' (%d) and skinned figures' (%d)" % [plain, skinned])
	# Every one can be made again.
	var given: Dictionary[String, bool] = {}
	for material: Material in WarmMaterials.all():
		given[ShaderWarmup.id_of(material)] = true
	var unmade: Array[String] = []
	var meshes: Dictionary[String, bool] = {}
	for kind: Dictionary in kinds:
		var id: String = str(kind["m"])
		var made: bool = true
		if id.begins_with(ShaderWarmup.STD):
			made = ShaderWarmup.plain_from(id) != null
		elif id.begins_with(ShaderWarmup.NODE):
			made = id.get_slice(":", 1).get_slice("|", 0) in ["Label3D", "Sprite3D"]
		else:
			made = given.has(id)
		var format: String = "%d#%d" % [int(kind["f"]), int(kind["p"])]
		if made and int(kind["f"]) != ShaderWarmup.ANY_FORMAT and not meshes.has(format):
			meshes[format] = ShaderWarmup.make_mesh(int(kind["f"]), int(kind["p"])) != null
			made = meshes[format]
		if not made or not meshes.get(format, true):
			unmade.append("%s on %s" % [id.left(48), format])
	# A warning, not a failure (the user, 2026-10-21: "make a warning to watch out for big drops"): the kinds named are
	# those the shipped list holds and this build cannot make again; record the list again when they are meant.
	if not unmade.is_empty():
		print("WARNING: shipped kinds that cannot be made again (%d of %d, %d vertex formats): %s" % [
			unmade.size(), kinds.size(), meshes.size(), unmade])
	else:
		print("  ok: every shipped kind can be made again: its material and a mesh of its %d vertex formats" % meshes.size())

func pieces() -> void:
	var base: StandardMaterial3D = MaterialLibrary.standard(Color(0.4, 0.5, 0.6), 0.8)
	var twin := MaterialLibrary.see_through(base, 0.4) as BaseMaterial3D
	var id: String = ShaderWarmup.id_of(base)
	check(ShaderWarmup.see_through_id(id) == ShaderWarmup.id_of(twin) and ShaderWarmup.see_through_id(id) != id,
		"the see-through twin's id is the library's own twin's")
	var again: BaseMaterial3D = ShaderWarmup.plain_from(ShaderWarmup.id_of(twin))
	check(again != null and again.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and ShaderWarmup.id_of(again) == ShaderWarmup.id_of(twin),
		"and a plain material made from an id has that id's combination of features")
	var warmup := ShaderWarmup.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP]:
		tool.set_normal(Vector3.BACK)
		tool.set_color(Color.WHITE)
		tool.add_vertex(point)
	var mesh: ArrayMesh = tool.commit()
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = base
	var kinds: Array[Dictionary] = warmup.kinds_of(piece)
	# The engine stores a tangent with every normal: a surface with normals has the tangents' bit too.
	var wanted: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR
	check(kinds.size() == 1 and kinds[0]["m"] == id and int(kinds[0]["f"]) == wanted and not bool(kinds[0]["i"]),
		"a piece's kind is its material on its mesh's vertex format: %s" % [kinds.map(func(kind: Dictionary) -> String:
			return ShaderWarmup.kind_id(kind).right(12))])
	var made: ArrayMesh = ShaderWarmup.make_mesh(wanted, Mesh.PRIMITIVE_TRIANGLES)
	check(made != null and (made.surface_get_format(0) & ShaderWarmup.FORMAT_BITS) == wanted, "and a mesh made of a format has it")
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = twin
	kinds = warmup.kinds_of(box)
	check(kinds.size() == 1 and int(kinds[0]["f"]) == ShaderWarmup.PRIMITIVE_FORMAT and kinds[0]["m"] == ShaderWarmup.id_of(twin),
		"a box is of the primitive meshes' format")
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kinds = warmup.kinds_of(label)
	check(kinds.size() == 1 and str(kinds[0]["m"]).begins_with(ShaderWarmup.NODE + "Label3D|1|"), "a label is a kind by what chooses its shader")
	piece.free()
	box.free()
	label.free()
	warmup.free()

## The pass over a made-up set, in this tree: forced, since headless wants none.
## The stamp (ShaderWarmup.warm_by(), ADR 0242): a start whose stamp matches holds nothing, every kind in the tail;
## one field changed, fewer shader cache files, the pipeline cache gone, or no stamp: the load is held. A warm start
## whose tail compiles a shader from its source deletes its stamp; one gone through cleanly writes it.
## WorkerClock.through() (FIX.821 P2): with the pool idle it is true within a few frames, not CLEAR_MS on; while a
## worker thread is held in one unbroken run (a compile's shape) it stays false, and turns true once that run ends.
func clock_through() -> void:
	var clock := WorkerClock.new()
	if not clock.readable():
		print("WorkerClock: the threads' clocks cannot be read here; through() not checked")
		return
	clock.restart()
	var frames: int = 0
	while not clock.through() and frames < 600:
		await process_frame
		frames += 1
	check(clock.through(), "an idle pool is through within a few looks (%d frames)" % frames)
	var stop: Array[bool] = [false]
	var tasks: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		tasks.append(WorkerThreadPool.add_task(func() -> void:
			var until: int = Time.get_ticks_msec() + 800
			while Time.get_ticks_msec() < until and not stop[0]:
				pass))
	await process_frame
	clock.restart()
	var early: bool = false
	var started: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 300:
		early = early or clock.through()
		await process_frame
	check(not early, "while every worker is in one long run, through() is false")
	for task: int in tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	frames = 0
	while not clock.through() and frames < 600:
		await process_frame
		frames += 1
	check(clock.through(), "once the runs end, through() is true (%d frames)" % frames)

func stamp_across_scales(make: Callable) -> void:
	var probe: ShaderWarmup = make.call()
	var own: float = root.scaling_3d_scale
	var views: PackedStringArray = []
	for scale: float in [1.0, 0.7, 0.5]:
		RenderScale.choose(root, scale, "forward_plus")
		await process_frame
		views.append(str(probe.stamp_now()["view"]))
	RenderScale.choose(root, own)
	check(views[0] == views[1] and views[1] == views[2] and not views[0].is_empty(),
		"the stamp's view is the same at every live render scale and mode: %s" % ", ".join(views))
	probe.queue_free()

func warm_stamp(list: String, folder: String, wanted: int) -> void:
	var now: Dictionary = {"engine": "e1", "build": "b1", "device": "d1", "view": "msaa=0", "shader_cache_files": 50,
		"pipeline_cache": "present", "pipeline_cache_bytes": 4096}
	check(ShaderWarmup.warm_by(now.duplicate(), now), "a stamp equal to now proves the start warm")
	for key: String in ["engine", "build", "device", "view"]:
		var changed: Dictionary = now.duplicate()
		changed[key] = "other"
		check(not ShaderWarmup.warm_by(changed, now), "a stamp of another %s does not" % key)
	var fewer: Dictionary = now.duplicate()
	fewer["shader_cache_files"] = 40
	check(not ShaderWarmup.warm_by(now.duplicate(), fewer), "nor one where the shader cache has fewer files now")
	var gone: Dictionary = now.duplicate()
	gone["pipeline_cache"] = "missing"
	check(not ShaderWarmup.warm_by(now.duplicate(), gone), "nor one whose pipeline cache is gone")
	var shorter: Dictionary = now.duplicate()
	shorter["pipeline_cache_bytes"] = 2048
	check(not ShaderWarmup.warm_by(now.duplicate(), shorter), "nor one whose pipeline cache is shorter than when it was stamped (FIX.1009)")
	var unbound: Dictionary = now.duplicate()
	unbound.erase("pipeline_cache_bytes")
	check(not ShaderWarmup.warm_by(unbound, now), "nor a stamp that says nothing of the saved cache's size")
	check(not ShaderWarmup.warm_by({}, now), "nor no stamp at all")
	var stamp: String = folder + "/stamp.json"
	var pipes: String = folder + "/vulkan"
	DirAccess.make_dir_recursive_absolute(pipes)
	var cache: String = pipes + "/pipelines.test.cache"
	FileAccess.open(cache, FileAccess.WRITE).store_string("x")
	var files: Array[int] = [50]
	var saves: Array[int] = [0]
	var save := func() -> void:
		saves[0] += 1
		FileAccess.open(cache, FileAccess.WRITE).store_string("x".repeat(64 + saves[0]))
	var make := func() -> ShaderWarmup:
		var made := ShaderWarmup.new()
		made.shipped_path = list
		made.record_path = ""
		made.stamp_path = stamp
		made.sentinel_key = "test|device"
		made.ladder_path = folder + "/ladder.json"
		made.hold = ShaderWarmup.Hold.NONE
		made.pipeline_cache_folder = pipes
		made.pipeline_cache_file = cache
		made.seal.trigger = save
		made.seal.in_flight_ms = 50
		made.seal.quiet_ms = 200
		made.seal.settle_ms = 0
		made.cache_files = func() -> int: return files[0]
		made.materials_provider = WarmMaterials.of
		root.add_child(made)
		return made
	await stamp_across_scales(make)
	# No stamp: the load is held, and the pass gone through writes one.
	var chunk_before: float = float(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING))
	var first: ShaderWarmup = make.call()
	first.begin(true)
	check(first.holding_load() and not first.warm_start and first.holds_play(), "no stamp: the load is held, and online Play")
	var frames: int = 0
	while first.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	first.view_opening(root)
	while first.progress()["active"] and frames < 4000:
		await process_frame
		frames += 1
	check(first.cold and not ShaderWarmup.read_stamps(stamp).has("test|device") and first.seal.running(),
		"a cold pass gone through writes no stamp before its pipeline cache is saved (FIX.1009)")
	while first.seal.running() and frames < 8000:
		await process_frame
		frames += 1
	var written: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	check(saves[0] == 1 and int(written.get("pipeline_cache_bytes", -1)) == 65,
		"its stamp is written once the cache was saved after the pass, with the saved size: %s" % [written])
	check(is_equal_approx(float(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING)), chunk_before),
		"and the pipeline cache's chunk is put back")
	first.queue_free()
	# The stamp matches: nothing held from the first frame, every kind in the tail.
	var warm: ShaderWarmup = make.call()
	warm.begin(true)
	check(warm.warm_start and not warm.holding_load() and warm.set_done and int(warm.progress()["left"]) == wanted,
		"a matching stamp: the load is not held from the first frame, all %d kinds left for the tail (%d)" % [wanted, int(warm.progress()["left"])])
	await process_frame
	check(not warm.holding_load(), "nor in the frame after")
	warm.view_opening(root)
	check(not warm.holding_view(), "and the view is not held")
	check(not warm.done() and not warm.holds_play(), "a warm start's pass, still running, keeps Play shut no longer (ADR 0242 item 9)")
	files[0] = 51
	frames = 0
	while warm.progress()["active"] and frames < 4000:
		await process_frame
		frames += 1
	check(warm.tail_done and warm.stamp_stale and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"a warm start whose tail grew the shader cache deletes its stamp")
	# A warm tail waits on WorkerClock.through(), not CLEAR_MS a batch (a timing: a warning, not a check), and only after
	# its last batch: the batches before it go on without a marker (ShaderWarmup._overlaps()).
	var tail_pace: Dictionary = warm.pace["tail"]
	check(int(tail_pace["batches"]) > 2 and int(tail_pace["marks"]) == 2,
		"a warm tail of %d batches waits on two markers, its materials' and its last batch's (%d)" % [int(tail_pace["batches"]), int(tail_pace["marks"])])
	if int(tail_pace["quiet"]) >= WorkerClock.CLEAR_MS * maxi(int(tail_pace["batches"]), 1):
		push_warning("the warm tail still waited %d ms over %d batches: %s" % [int(tail_pace["quiet"]), int(tail_pace["batches"]), ShaderWarmup.pace_words("tail", tail_pace)])
	print(ShaderWarmup.pace_words("warm tail", tail_pace))
	warm.queue_free()
	# A stamp of another build: held again.
	ShaderWarmup.write_stamp(stamp, "test|device", {"engine": "other"})
	var changed_build: ShaderWarmup = make.call()
	changed_build.begin(true)
	check(changed_build.holding_load() and not changed_build.warm_start, "a stamp that does not match: the load is held")
	# A load that failed opens no view: told so (view_opening(null), StartupWatch.finish_load()), the pass still ends,
	# else online Play waits on it for the session (FIX.821 review C).
	frames = 0
	while changed_build.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	changed_build.view_opening(null)
	while not changed_build.done() and frames < 6000:
		await process_frame
		frames += 1
	check(changed_build.done(), "a load that failed (no view) still lets the pass end: done()")
	var other := func() -> bool: return str((ShaderWarmup.read_stamps(stamp).get("test|device", {}) as Dictionary).get("engine", "")) == "other"
	check(changed_build.seal.running() and other.call(), "its stamp waits for the pipeline cache's save")
	changed_build.queue_free()
	await process_frame
	check(other.call(),
		"a start that ends before its pipeline cache is saved leaves no stamp: the next start holds again (FIX.1009)")
	DirAccess.remove_absolute(cache)
	DirAccess.remove_absolute(pipes)
	DirAccess.remove_absolute(stamp)

func pass_spreads() -> void:
	var folder: String = "user://shader_warmup_smoke-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var list: String = folder + "/shipped.json"
	var plain: String = ShaderWarmup.id_of(MaterialLibrary.standard(Color(0.4, 0.5, 0.6), 0.8))
	var plain_format: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT
	var formats: Array[int] = [ShaderWarmup.PRIMITIVE_FORMAT, plain_format, plain_format | Mesh.ARRAY_FORMAT_COLOR,
		plain_format | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS]
	var lines: PackedStringArray = []
	for shader: String in SHADERS + ["fire", "eyes", "spirit"]:
		check(ResourceLoader.exists("%s/%s.gdshader" % [ShaderWarmup.SHADER_FOLDER, shader]), "the set's shader %s is a shipped file" % shader)
		for format: int in formats.slice(0, 3):
			lines.append(JSON.stringify({"m": "%s/%s.gdshader" % [ShaderWarmup.SHADER_FOLDER, shader], "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	for format: int in formats:
		lines.append(JSON.stringify({"m": plain, "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": (format & Mesh.ARRAY_FORMAT_BONES) != 0}))
	lines.append(JSON.stringify({"m": "node:Label3D|1|0|1|0|0|0|0|3", "f": 0, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	lines.append(JSON.stringify({"m": "res://no/such.gdshader", "f": formats[0], "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string("{\"kinds\": [%s]}" % ",".join(lines))
	file.close()
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = list
	warmup.record_path = folder + "/record.json"
	warmup.materials_provider = WarmMaterials.of
	root.add_child(warmup)
	check(not warmup.holding_load() and not warmup.progress()["active"], "before it begins nothing is held")
	warmup.begin(true)
	# The shipped, their twins (the see-through plain ones, the palette's faded), less the one that cannot be made.
	var wanted: int = lines.size() + formats.size() + 3
	check(warmup.total == wanted and warmup.holding_load() and warmup.progress()["active"] and int(warmup.progress()["left"]) == wanted,
		"the set is the shipped kinds and the twins made of them (%d of %d), and the load is held" % [warmup.total, wanted])
	var most_in_frame: int = 0
	var frames: int = 0
	var seen: int = 0
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		most_in_frame = maxi(most_in_frame, warmup.shown - seen)
		seen = warmup.shown
	check(warmup.set_done and frames < 2000, "the set that holds the load ends (%d frames)" % frames)
	# The twins (formats.size() see-through plain ones and the 3 palette fades) are left for after the view (the tail).
	var twins: int = formats.size() + 3
	check(warmup.shown == wanted - 1 - twins and warmup.skipped == 1 and int(warmup.progress()["left"]) == twins,
		"the load is let go with the twins left for after the view: %d shown, %d left, the one that cannot be made counted (%d)" % [
		warmup.shown, int(warmup.progress()["left"]), warmup.skipped])
	check(most_in_frame <= ShaderWarmup.STEP_MOST and frames >= 6,
		"spread over frames: at most %d kinds in one (%d)" % [ShaderWarmup.STEP_MOST, most_in_frame])
	# A warning only on a big drop (the user, 2026-10-21): the frame's own script over twice SCRIPT_MS.
	if warmup.worst_script_usec / 1000.0 > 2.0 * SCRIPT_MS:
		print("WARNING: a warm-up frame's own script took %.1f ms, over twice %.0f ms" % [warmup.worst_script_usec / 1000.0, SCRIPT_MS])
	check(warmup.progress()["active"] and not warmup.holding_load(), "it stays up for the view, holding the load no longer")
	# Not cold (as headless, where nothing compiles; said so here for a run that draws): the view is not hidden.
	warmup.cold = false
	warmup.view_opening(root)
	check(not warmup.holding_view() and not root.disable_3d, "a view opened after a pass that was not cold is not hidden")
	frames = 0
	var tail_seen: bool = false
	var tail_held: bool = false
	while warmup.progress()["active"] and frames < 2000:
		await process_frame
		frames += 1
		tail_seen = tail_seen or warmup.tail
		tail_held = tail_held or warmup.holding_load() or warmup.holding_view()
	check(not tail_held, "the tail holds neither the load nor the view")
	check(tail_seen and warmup.tail_done and warmup.tail_kinds == twins and warmup.shown == wanted - 1 and warmup.skipped == 1,
		"after the view the tail shows the twins (%d of %d), so every kind that can be made was shown (%d)" % [
		warmup.tail_kinds, twins, warmup.shown])
	check(not warmup.progress()["active"] and warmup.stage == ShaderWarmup.Stage.OFF and warmup.get_node_or_null("WarmView") == null
		and warmup.get_node_or_null("WarmStage") == null and warmup.summary().contains("kinds in play")
		and warmup.summary().contains("the set paced:") and warmup.summary().contains("the tail paced:")
		and int(warmup.pace["set"]["batches"]) > 0,
		"and the pass is over, its view gone: %s" % warmup.summary())
	# Cold or warm (ShaderWarmup.cold_by()): no stamp for this device is cold; with one, the shader cache's growth
	# decides, and an unreadable cache says nothing. The time a pipeline took is no verdict (FIX.821).
	check(ShaderWarmup.cold_by(false, 100, 100) and ShaderWarmup.cold_by(true, 100, 101) and not ShaderWarmup.cold_by(true, 100, 100)
		and not ShaderWarmup.cold_by(true, -1, -1) and ShaderWarmup.cold_by(false, -1, -1),
		"a set is cold with no stamp or where the shader cache grew, warm otherwise")
	await warm_stamp(list, folder, wanted)
	await clock_through()
	# `--warm-twins=held`: the twins are in the set that holds the load, as before 2026-10-29.
	var held_modes: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-twins=held"]))
	check(not bool(held_modes["twins_after"]) and bool(ShaderWarmup.modes_by(PackedStringArray())["twins_after"]),
		"--warm-twins=held keeps the twins in the held set; after is the default")
	var held := ShaderWarmup.new()
	held.shipped_path = list
	held.record_path = ""
	held.twins_after = false
	held.materials_provider = WarmMaterials.of
	root.add_child(held)
	held.begin(true)
	frames = 0
	while held.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	check(held.shown == wanted - 1 and int(held.progress()["left"]) == 0, "and with it every kind is shown before the load goes on (%d)" % held.shown)
	held.queue_free()
	warmup.queue_free()
	# A cold pass: the view opens with the root's 3D off, and is shown once its rooms are built.
	var cold := ShaderWarmup.new()
	cold.shipped_path = list
	cold.record_path = ""
	cold.materials_provider = WarmMaterials.of
	root.add_child(cold)
	cold.begin(true)
	frames = 0
	while cold.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	cold.cold = true
	cold.view_opening(root)
	check(cold.holding_view() and root.disable_3d, "after a cold pass the view opens with the root's 3D off")
	for index: int in range(6):
		cold.view_built(false)
		await process_frame
	check(cold.holding_view() and root.disable_3d and str(cold.progress()["piece"]) == "the first view", "held while its rooms are built")
	frames = 0
	while cold.holding_view() and frames < 600:
		cold.view_built(true)
		await process_frame
		frames += 1
	check(not root.disable_3d and frames < 600, "and shown once they are (%d frames after)" % frames)
	root.disable_3d = false
	cold.queue_free()
	await process_frame
	await modes(list)

## A warm-up over the made-up set at `list`, in the tree, not begun.
func made(list: String) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = list
	warmup.record_path = ""
	warmup.materials_provider = WarmMaterials.of
	root.add_child(warmup)
	return warmup

## Runs a pass begun until it holds the load no longer: the frames it took.
func through(warmup: ShaderWarmup) -> int:
	var frames: int = 0
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	return frames

## The modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"), each over the made-up set.
func modes(list: String) -> void:
	var none: ShaderWarmup = made(list)
	none.hold = ShaderWarmup.Hold.NONE
	none.begin(true)
	await through(none)
	none.cold = true
	none.view_opening(root)
	check(not none.holding_view() and not root.disable_3d, "--warm-hold=none: a view after a cold pass is not held")
	none.queue_free()
	await process_frame
	var hurried: ShaderWarmup = made(list)
	hurried.begin(true)
	check(hurried.holding_load() and hurried.holds_play() and hurried.offers_let_in(), "a pass holding the load offers LET ME IN")
	for frame: int in range(6):
		await process_frame
	var left_before: int = int(hurried.progress()["left"])
	hurried.let_in()
	check(not hurried.holds_play() and not hurried.offers_let_in(), "LET ME IN: online Play is open and the button goes")
	check(int(hurried.progress()["left"]) >= left_before, "no kind is dropped: %d left before, %d after" % [left_before,
		int(hurried.progress()["left"])])
	var let_go: int = await through(hurried)
	check(let_go < 10, "and the load is let go at once (%d frames)" % let_go)
	hurried.cold = true
	hurried.view_opening(root)
	check(not hurried.holding_view() and not root.disable_3d, "nor is the first view held after a cold pass")
	var tail_frames: int = 0
	while hurried.progress()["active"] and tail_frames < 4000:
		await process_frame
		tail_frames += 1
	check(hurried.tail_done and hurried.tail_kinds >= left_before and not hurried.progress()["active"],
		"every kind the set had left is compiled in the tail after the view (%d of %d)" % [hurried.tail_kinds, left_before])
	hurried.queue_free()
	await process_frame
	var held: ShaderWarmup = made(list)
	held.begin(true)
	await through(held)
	held.cold = true
	held.view_opening(root)
	check(held.holding_view() and root.disable_3d and held.offers_let_in(), "a cold pass's held first view offers LET ME IN")
	held.let_in()
	var opened: int = 0
	while (held.holding_view() or root.disable_3d) and opened < 30:
		await process_frame
		opened += 1
	check(not held.holding_view() and not root.disable_3d, "LET ME IN opens the held first view within a few frames (%d)" % opened)
	root.disable_3d = false
	held.queue_free()
	await process_frame
	# The blind hold with the pass's view freed early: gone in the frame the view is shown.
	var early: ShaderWarmup = made(list)
	early.free_early = true
	early.begin(true)
	await through(early)
	early.cold = true
	early.view_opening(root)
	check(early.holding_view() and root.disable_3d and early.get_node_or_null("WarmView") != null,
		"--warm-free-view=early: held blind as ever, the pass's view standing meanwhile")
	var waited: int = 0
	while early.holding_view() and waited < 600:
		early.view_built(true)
		await process_frame
		waited += 1
	check(not root.disable_3d and early.get_node_or_null("WarmView") == null and early.get_node_or_null("WarmStage") == null,
		"and its view and stage are gone in the frame the held view is shown")
	root.disable_3d = false
	early.queue_free()
	await process_frame
	# Hidden: the root's camera sees nothing while the view is built, then the world comes in by its far plane.
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.cull_mask = 0xFFFFF & ~4
	camera.far = 500.0
	camera.current = true
	var other := Camera3D.new()
	root.add_child(other)
	other.cull_mask = 0xFFFFF & ~8
	other.far = 300.0
	var hidden: ShaderWarmup = made(list)
	hidden.hold = ShaderWarmup.Hold.HIDDEN
	hidden.begin(true)
	var had_view: bool = false
	var frames: int = 0
	while hidden.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		had_view = had_view or hidden.get_node_or_null("WarmView") != null
	check(had_view and hidden.set_done and hidden.get_node_or_null("WarmView") == null and hidden.get_node_or_null("WarmStage") == null,
		"--warm-hold=hidden: the load is held until the pass's own view and stage are freed")
	hidden.cold = true
	hidden.view_opening(root)
	check(hidden.holding_view() and not root.disable_3d and camera.cull_mask == 0 and camera.far == 500.0,
		"the view opens with the root's 3D on and its camera seeing nothing")
	for index: int in range(4):
		hidden.view_built(false)
		await process_frame
	check(hidden.holding_view() and camera.cull_mask == 0 and str(hidden.progress()["piece"]) == "the first view", "held so while its rooms are built")
	# Another camera takes the view over (as the first-person view's does): the first has its own back, exactly.
	other.current = true
	hidden.view_built(false)
	await process_frame
	await process_frame
	check(camera.cull_mask == 0xFFFFF & ~4 and camera.far == 500.0 and other.cull_mask == 0 and other.far == 300.0,
		"a camera that takes the view over sees nothing either, and the one before has its mask and far plane back")
	# Its owner sets its far plane meanwhile (OrbitRig.update_camera() does): that is its own from then on.
	other.far = 600.0
	var seen: Array[Vector3i] = []
	var watch: Callable = func() -> void: seen.append(Vector3i(roundi(other.far), hidden.step_lines.size(), other.cull_mask))
	# Looked at just before each frame is drawn, where frames are drawn; headless none is, and the look is after the
	# frame's processing, in which the line is said before the far plane is set.
	var drawing: bool = DisplayServer.get_name() != "headless"
	if drawing: # only off screen (xvfb): headless no frame is drawn
		RenderingServer.frame_pre_draw.connect(watch)
	waited = 0
	while hidden.holding_view() and waited < 600:
		hidden.view_built(true)
		await process_frame
		waited += 1
		if not drawing:
			watch.call()
	if drawing:
		RenderingServer.frame_pre_draw.disconnect(watch)
	var fars: Array[int] = []
	var late: Array[String] = []
	for entry: Vector3i in seen:
		if entry.z == 0:
			continue
		if fars.is_empty() or fars[fars.size() - 1] != entry.x:
			fars.append(entry.x)
			# The frame drawn with the step's far plane has the step's line said already.
			if entry.y < fars.size():
				late.append("far %d with %d lines" % [entry.x, entry.y])
	var doubling: Array[int] = [8, 16, 32, 64, 128, 256, 512, 600]
	check(fars == doubling, "then the world is let in by the camera's far plane, doubling up to its own: %s" % [fars])
	check(late.is_empty() and not fars.is_empty(), "each step's line said before its frame is drawn (late: %s)" % [late])
	check(hidden.steps == 8 and hidden.step_lines.size() == 9 and hidden.step_lines[0].begins_with("WARM step 1 far=8 objects=")
		and hidden.step_lines[0].contains(" draw_calls=") and hidden.step_lines[0].contains(" primitives=")
		and hidden.step_lines[7].begins_with("WARM step 8 far=600 ") and hidden.step_lines[8].begins_with("WARM step done far=600 "),
		"the lines name the step, how far the camera sees and what was drawn: %s" % hidden.step_lines[0])
	check(not hidden.holding_view() and other.cull_mask == 0xFFFFF & ~8 and other.far == 600.0 and not root.disable_3d,
		"and the camera has its cull mask and its far plane back exactly (%d, %s)" % [other.cull_mask, other.far])
	# Then the tail (the twins, after the view) and the end.
	var after: int = 0
	while hidden.stage != ShaderWarmup.Stage.OFF and after < 2000:
		await process_frame
		after += 1
	check(hidden.stage == ShaderWarmup.Stage.OFF and hidden.tail_done and hidden.summary().contains("let in over 8 steps") and hidden.summary().contains("hold=hidden"),
		"the pass is over: %s" % hidden.summary())
	hidden.queue_free()
	await process_frame
	# Hidden, and the warm-up leaves the tree while it holds: the camera has its own back.
	var left: ShaderWarmup = made(list)
	left.hold = ShaderWarmup.Hold.HIDDEN
	left.begin(true)
	await through(left)
	left.cold = true
	left.view_opening(root)
	check(other.cull_mask == 0, "held hidden once more")
	root.remove_child(left)
	left.free()
	check(other.cull_mask == 0xFFFFF & ~8 and other.far == 600.0, "a warm-up that leaves the tree while it holds gives the camera its own back")
	# The plain pass: no view of its own, a kind every second frame in the main view, no hold.
	var plain: ShaderWarmup = made(list)
	plain.pass_mode = ShaderWarmup.Pass.PLAIN
	plain.hold = ShaderWarmup.Hold.NONE
	plain.begin(true)
	var wanted: int = plain.total
	var most_in_frame: int = 0
	var most_visible: int = 0
	var views: int = 0
	var last_shown: int = 0
	var near_camera: bool = true
	frames = 0
	while plain.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		views += int(plain.get_node_or_null("WarmView") != null)
		most_in_frame = maxi(most_in_frame, plain.shown - last_shown)
		last_shown = plain.shown
		var stage_root := plain.get_node_or_null("WarmStage") as Node3D
		var visible: int = 0
		if stage_root != null:
			for piece: Node in stage_root.get_children():
				visible += int(piece is GeometryInstance3D and (piece as Node3D).visible)
			if visible > 0:
				near_camera = near_camera and other.global_position.distance_to(stage_root.global_position) < other.near + 2.0
		most_visible = maxi(most_visible, visible)
	check(plain.set_done and views == 0 and plain.shown == wanted - 1 and plain.skipped == 1,
		"--warm-pass=plain: the pass ends with no view of its own, every kind that can be made shown (%d of %d)" % [plain.shown, wanted])
	check(most_in_frame == 1 and most_visible == 1 and frames >= 2 * (wanted - 1) and near_camera,
		"a kind a frame, alone, before the camera, and a frame of rest after each (%d frames for %d kinds)" % [frames, wanted - 1])
	check(plain.get_node_or_null("WarmStage") == null, "its pieces are gone when the set ends")
	plain.cold = true
	plain.view_opening(root)
	check(not plain.holding_view() and not root.disable_3d and other.cull_mask == 0xFFFFF & ~8, "and the view after it is not held")
	for index: int in range(8):
		await process_frame
	check(plain.stage == ShaderWarmup.Stage.OFF and plain.summary().contains("pass=plain"), "the plain pass is over: %s" % plain.summary())
	# The pipeline cache's chunk: the flag's for the start, the project's own after it.
	var chunk: Variant = ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING)
	plain.chunk_mb = 64.0
	plain.raise_chunk()
	var raised: float = float(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING))
	plain.restore_chunk()
	check(is_equal_approx(raised, 64.0) and ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING) == chunk,
		"--pipeline-cache-chunk: the chunk is the flag's for the start and the project's own (%s) is put back" % str(chunk))
	plain.queue_free()
	camera.queue_free()
	other.queue_free()
	await process_frame

func record() -> void:
	var folder: String = "user://shader_warmup_smoke-%d" % OS.get_process_id()
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = folder + "/shipped.json"
	warmup.record_path = folder + "/record.json"
	warmup.read_kinds()
	var before: int = warmup.kinds.size()
	var known: Dictionary = warmup.kinds[0]
	check(not warmup.note(known) and warmup.recorded.is_empty(), "a kind the lists have is not recorded")
	var plain: String = str(known["m"])
	for index: int in range(ShaderWarmup.RECORD_MOST + 10):
		warmup.note({"m": "res://made/up_%d.gdshader" % index, "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
	check(warmup.recorded.size() == ShaderWarmup.RECORD_MOST, "a kind they lack is, at most %d of them" % ShaderWarmup.RECORD_MOST)
	warmup.save_record()
	var again := ShaderWarmup.new()
	again.shipped_path = warmup.shipped_path
	again.record_path = warmup.record_path
	again.read_kinds()
	check(again.kinds.size() == before + ShaderWarmup.RECORD_MOST and again.recorded_count == ShaderWarmup.RECORD_MOST
		and again.shipped_count == before and again.known.has("res://made/up_%d.gdshader#3#3#0" % (ShaderWarmup.RECORD_MOST + 9))
		and not again.known.has("res://made/up_0.gdshader#3#3#0"),
		"and the next run's set has them, the newest kept (%d kinds, %d recorded; %s)" % [again.kinds.size(), again.recorded_count, plain.left(20)])
	# A shader made in code is known by a hash the next start cannot make: not recorded (FIX.821 P3).
	check(not warmup.note({"m": ShaderWarmup.CODE + "12345", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}),
		"a shader made in code is not recorded")
	# A recorded kind that cannot be made leaves the record.
	var gone: Dictionary = again.recorded.back()
	again.forget(gone)
	check(again.recorded.size() == ShaderWarmup.RECORD_MOST - 1 and not again.recorded.has(gone), "a recorded kind that cannot be made is forgotten")
	# Which kinds hold a first start (ShaderWarmup.held_and_later(), ADR 0243): the shipped ones; the twins, then the
	# recorded ones, newest first, after the view; all held where the twins are not after.
	var shipped_kind: Dictionary = {"m": "res://a.gdshader", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	var old_mine: Dictionary = {"m": "res://b.gdshader", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	var new_mine: Dictionary = {"m": "res://c.gdshader", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	var twin: Dictionary = {"m": "res://a.gdshader#twin", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	var drawable: Array[Dictionary] = [shipped_kind, old_mine, new_mine, twin]
	var record_list: Array[Dictionary] = [old_mine, new_mine]
	var twins_made: Array[Dictionary] = [twin]
	var parts: Array = ShaderWarmup.held_and_later(drawable, record_list, twins_made, true)
	check(str(parts[0]) == str([shipped_kind]) and str(parts[1]) == str([twin, new_mine, old_mine]),
		"a first start holds the shipped kinds only; the twins, then the record newest first, after the view: %s" % str(parts))
	var all_held: Array = ShaderWarmup.held_and_later(drawable, record_list, twins_made, false)
	check(str(all_held[0]) == str(drawable) and (all_held[1] as Array).is_empty(), "without the tail every kind holds")
	warmup.free()
	again.free()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "/" + name))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))

func in_the_game(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	var warmup: ShaderWarmup = app.startup_watch.warmup
	# Every kind met is looked at, and nothing is written.
	warmup.record_all = true
	warmup.record_path = ""
	app.initial_reference = "local:117089"
	app.startup.log_path = ""
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	# Whether the renderer draws and counts: only off screen under xvfb with --warm-up=on. Headless the pass never
	# begins, and the four checks under `if drawn` below are not run; the line at the end says so.
	var drawn: bool = warmup.begun
	var held: int = 0
	while app.loading:
		await process_frame
		held += int(app.startup.view_held)
	if app.catalogue == null:
		push_error("shader_warmup_smoke: the map did not load: " + app.contexts.ui.notice())
		failed = true
		return
	app.window.budget.log_path = ""
	if drawn:
		check(warmup.set_done and warmup.shown > 0, "the load waited for the pass (%d frames held): %d of %d kinds shown, %d not made" % [
			held, warmup.shown, warmup.total, warmup.skipped])
		# The Compatibility renderer's pass (MapLighting.warm_up()) is not this renderer's, with --warm-up=on either.
		var old: Dictionary = app.lighting.warm_progress()
		check(not MapLighting.warm_wanted() and not bool(old["warmed"]) and not bool(old["active"])
			and app.lighting.get_node_or_null("WarmUp") == null, "and MapLighting's own pass did not run beside it")
	await settle_scene()
	var waited: int = 0
	while warmup.progress()["active"] and waited < 3000:
		await process_frame
		waited += 1
	if drawn:
		check(not warmup.progress()["active"] and not root.disable_3d, "the pass is over and the view shown: %s" % warmup.summary())
	var unknown_before: int = warmup.recorded.size()
	var asked_before: int = CompileWait.pipelines_asked()
	var draw_before: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	await visit(space_holding(app.catalogue.layout, BREE_ROOM), 10, 24)
	await visit(space_holding(app.catalogue.layout, MORIA_ROOM), 10, 24)
	await settle_scene()
	var unknown: Array[Dictionary] = warmup.recorded.slice(unknown_before)
	for kind: Dictionary in warmup.recorded:
		print("  a kind the shipped list lacks: %s" % ShaderWarmup.kind_id(kind).left(160))
	if warmup.recorded.size() > UNKNOWN_MOST:
		print("WARNING: the start and the walks into Bree and Moria's gate meet %d kinds the shipped list lacks, more than %d (%d of them in the walks): run tools/warm_kinds.sh --walk" % [
			warmup.recorded.size(), UNKNOWN_MOST, unknown.size()])
	if drawn:
		var asked: int = CompileWait.pipelines_asked() - asked_before
		var at_draw: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - draw_before
		check(at_draw == 0 and asked <= ASKED_MOST, "after the pass the walks ask for no pipeline at a draw (%d) and for at most %d in all (%d)" % [
			at_draw, ASKED_MOST, asked])
	else:
		print(("  SKIPPED, not checked (%s, %s: nothing is compiled or counted here), 4 checks: the load waited for the pass; "
			+ "MapLighting's own pass did not run beside it; the pass is over and the view shown; after the pass the walks ask "
			+ "for no pipeline at a draw and for at most %d in all. They run only off screen (xvfb) with --warm-up=on, "
			+ "which no tier of the suite does.") % [DisplayServer.get_name(), RenderPath.method(), ASKED_MOST])

func settle_scene() -> void:
	var quiet: int = 0
	var frames: int = 0
	while frames < 3000 and quiet < 30:
		await process_frame
		frames += 1
		var busy: bool = not app.window.settled() or app.window.surround.building or app.window.horizon.building \
			or app.world_terrain.progress().y > 0
		quiet = 0 if busy else quiet + 1

## Up to a place from `approach` steps out, in, and `inside` steps round it.
func visit(space: StringName, approach: int, inside: int) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(space)
	if record.is_empty():
		push_error("shader_warmup_smoke: no space %s" % space)
		failed = true
		return
	var anchor: String = str(layout.front_way(space).get("room", ""))
	var entrance: String = str(layout.front_way(space).get("to", ""))
	var path: Array[String] = way_out(anchor, approach, space)
	app.navigator.request_room(path[path.size() - 1] if not path.is_empty() else anchor, true)
	await settle_scene()
	path.reverse()
	for id: String in path.slice(1) + [anchor]:
		await step(id)
	if app.body_view.body_room == anchor and not entrance.is_empty():
		await step(entrance)
		var visits: Dictionary[String, int] = {entrance: 1}
		for index: int in range(inside):
			var next: String = ""
			var least: int = 1 << 30
			for direction: String in DIRECTIONS:
				for target: String in ExitRule.of_room(catalogue.rooms, app.body_view.body_room, direction):
					var at: StringName = layout.space_of(target)
					if MapPresentation.is_deathtrap(catalogue, target) or (at != space and not SpaceRead.within(layout, at, space)):
						continue
					if int(visits.get(target, 0)) < least:
						least = int(visits.get(target, 0))
						next = target
			if next.is_empty():
				break
			visits[next] = int(visits.get(next, 0)) + 1
			await step(next)

func step(id: String) -> void:
	app.navigator.request_room(id)
	for index: int in range(PACE):
		await process_frame

## The rooms from `anchor` outwards through the world, `steps` of them, each a step from the one before.
func way_out(anchor: String, steps: int, space: StringName) -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var came: Dictionary[String, String] = {anchor: ""}
	var depth: Dictionary[String, int] = {anchor: 0}
	var queue: Array[String] = [anchor]
	var head: int = 0
	var best: String = anchor
	while head < queue.size() and depth[best] < steps:
		var here: String = queue[head]
		head += 1
		if depth[here] > depth[best]:
			best = here
		for direction: String in ["north", "east", "south", "west"]:
			for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if came.has(target) or MapPresentation.is_deathtrap(catalogue, target) or layout.frame_of(target) != MapLayout.WORLD \
						or layout.space_of(target) == space:
					continue
				var back: bool = false
				for way: String in DIRECTIONS:
					back = back or here in ExitRule.of_room(catalogue.rooms, target, way)
				if not back:
					continue
				came[target] = here
				depth[target] = depth[here] + 1
				queue.append(target)
	var path: Array[String] = []
	var at: String = best
	while at != anchor:
		path.append(at)
		at = came[at]
	path.reverse()
	return path
