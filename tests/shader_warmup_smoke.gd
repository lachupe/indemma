# tier: fast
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
#     kind shown, and it ends; a load is held while it runs and no longer, the twins in what holds it; a view opened
#     after a pass that was not cold is not hidden, one after a cold pass is, until its rooms are built, and then shown;
#   - the stamp (ADR 0242): a start whose stamp matches (same Godot, build, shader text, device, view settings, no fewer
#     shader cache files, the pipeline cache there) holds neither the load nor the view, every kind in the tail; one
#     field changed or no stamp holds the load; a warm start whose tail grew the shader cache writes a new stamp;
#   - the modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"), each through the same made-up set: `--warm-hold=none` holds
#     nothing after a cold pass; `--warm-free-view=early` frees the pass's view in the frame the held view is shown; `--warm-hold=hidden`
#     holds the load until the pass's view is gone, leaves the root's 3D on with its camera seeing nothing (whichever
#     camera it is by then), lets the world in by the camera's far plane, a line said before each step is drawn, and
#     puts the cull mask and the far plane back exactly, the far plane its owner set meanwhile; `--warm-pass=plain`
#     makes no view of its own, shows a kind every second frame in the main view and holds nothing; the pipeline
#     cache's chunk is put back;
#   - a kind met that the shipped list lacks is counted once and written nowhere; a kind known is not, nor a shader
#     made in code; under --warm-record every kind met goes to the walk's file;
#   - in the game on the real map, only where the renderer draws and counts (off screen under xvfb on Mobile or Forward+,
#     with --warm-up=on: the second command below, by hand, no tier runs it): the load waits for the pass, a walk into
#     Bree and one into Moria's gate ask the renderer for no pipeline at a draw and for at most ASKED_MOST in all, and
#     the kinds they meet that the shipped list lacks are printed (tools/warm_kinds.sh --walk when they grow).
#
#   ./run.sh --headless --script tests/shader_warmup_smoke.gd
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method mobile --script tests/shader_warmup_smoke.gd -- --map=$(tools/store_paths.py map) --warm-up=on
#
# The shipped list is written by tools/warm_kinds.sh (ADR 0271).

const MapSource = preload("res://tests/map_source.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## A room of each town, which finds its space (space_holding()).
const BREE_ROOM: String = "mume:5449420"
const MORIA_ROOM: String = "mume:14605767"
## The shaders of the project's the shipped list must have.
const SHADERS: Array[String] = ["terrain_floor", "palette", "water_surface", "horizon"]
const FOLDER: String = "res://src/runtime/world/shaders"
const HEAVY: String = FOLDER + "/fire.gdshader"
## The most one frame of the pass may take its own script (ms), by the wall clock on a busy machine.
const SCRIPT_MS: float = 250.0
## The most kinds the walks may meet that the shipped list lacks, and the most pipelines they may ask for after the
## pass where the renderer counts.
const UNKNOWN_MOST: int = 12
const ASKED_MOST: int = 24
const PACE: int = 6

var failed: bool = false
var _writes: Array[int] = []
var app: MapExplorer
var project_chunk: Variant = null


class BatchFeedback extends ShaderWarmup:
	var tick_ms := 0
	var reveals := 0

	func resume_after_held() -> bool:
		clock_ms = func() -> int: return tick_ms
		cache_files = func() -> int: return 1
		shader_paths = Callable()
		resumed = true
		trace = false
		_showed = true
		_pause_until_ms = 90
		_begin_tail()
		_on_demand = true
		stage = Stage.MARK
		_after_mark = Stage.REVEAL
		_marker_wait = 0
		_settle = false
		_drawn_now = false
		_queue.append({})
		_batch.append(self)
		_advance(160.0)
		return stage == Stage.ATTACH and not _showed and _pause_until_ms == 0 and _show == 1

	func run_pair(draw_ms: int, later_ms: int, demand: bool) -> bool:
		clock_ms = func() -> int: return tick_ms
		stage = Stage.REVEAL
		tail = true
		warm_start = true
		trace = false
		_on_demand = demand
		_showing.append(self)
		_batch.append(self)
		_queue.append({})
		_advance(50.0)
		tick_ms = 250
		_advance(250.0)
		if reveals != 1 or stage != Stage.REVEAL or _pause_until_ms != 0:
			return false
		tick_ms += draw_ms
		_drawn_now = true
		_advance(float(draw_ms))
		if stage != Stage.ATTACH:
			return false
		var expected := tick_ms + 2 * draw_ms if demand and draw_ms > SLOW_MS else 0
		if _pause_until_ms != expected:
			return false
		stage = Stage.REVEAL
		tick_ms += 100 + later_ms
		_advance(float(later_ms))
		if not demand:
			return reveals == 1 and _pause_until_ms == tick_ms + 2 * later_ms
		if _pause_until_ms != expected or reveals != (1 if tick_ms < expected else 2):
			return false
		if tick_ms < expected:
			tick_ms = expected
			_advance(50.0)
		return reveals == 2

	func _reveal(sample: Node3D) -> void:
		reveals += 1
		_unfade.append(sample)

	func _count_drawn() -> bool:
		_unfade.clear()
		return false


class ReplayWatch extends ShaderWarmup:
	var watching := false
	var initial := -1
	var scheduled := 0
	var restored_draws := 0

	func _make_view() -> void:
		super()
		if watching:
			initial = _view.render_target_update_mode
			if DisplayServer.get_name() == "headless":
				_on_demand = true

	func _reveal(piece: Node3D) -> void:
		if watching and _on_demand and _unfade.is_empty():
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		super(piece)
		if watching and _view.render_target_update_mode == SubViewport.UPDATE_ONCE:
			scheduled += 1

	func _count_drawn() -> bool:
		if watching and _on_demand and not _unfade.is_empty():
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var restored: bool = super()
		if watching and restored and _view.render_target_update_mode == SubViewport.UPDATE_ONCE:
			restored_draws += _retire_after_draw.size()
		return restored


class PlantedClock extends WorkerClock:
	var stuck: bool = false

	func readable() -> bool:
		return true

	func restart() -> void:
		pass

	func working() -> bool:
		return false

	func compiled() -> bool:
		return not stuck

	func through() -> bool:
		return not stuck


class RoundClock extends PlantedClock:
	var still: bool = true
	var broke: bool = true
	var refused: int = 0
	var hung: bool = false
	var ran_a_frame: int = -1

	func working() -> bool:
		return not hung and (not still or not broke)

	func ran_usec() -> int:
		return -1 if ran_a_frame < 0 else Engine.get_process_frames() * ran_a_frame

	func compiled() -> bool:
		refused += int(not still)
		return still

	func through() -> bool:
		return broke


class ShaderLines extends Logger:
	var _lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_message(message: String, _error: bool) -> void:
		if message.contains("SHADER phase="):
			_lock.lock()
			_lines.append(message.strip_edges())
			_lock.unlock()

	func of(phase: String) -> PackedStringArray:
		var found: PackedStringArray = []
		_lock.lock()
		for line: String in _lines:
			if line.contains("SHADER phase=%s " % phase):
				found.append(line)
		_lock.unlock()
		return found


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	project_chunk = ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)
	var drawn: bool = DisplayServer.get_name() != "headless" and "--warm-up=on" in OS.get_cmdline_user_args()
	var map_path: String = real_map_path() if drawn else ""
	if drawn and map_path.is_empty():
		return
	shipped_list()
	replay_layouts()
	replay_inputs()
	pieces()
	shader_text()
	await pass_spreads()
	finish_writes()
	record()
	if drawn:
		await in_the_game(map_path)
	else:
		print("  SKIPPED: the walk in the game, checked only off screen (xvfb) with --warm-up=on")
	print("shader_warmup_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func shader_text() -> void:
	var shipped: String = ShaderCatalogue.scan().digest
	check(shipped.length() == 64 and shipped == ShaderCatalogue.scan().digest, "the shipped shaders' text has one hash, the same twice")
	var folder: String = "user://shader_text_smoke-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder + "/inner")
	check(ShaderCatalogue.scan(folder).digest.is_empty(), "a folder without shaders has none")
	var write := func(name: String, text: String) -> void:
		var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
		file.store_string(text)
		file.close()
	write.call("one.gdshader", "shader_type spatial;")
	write.call("inner/shared.gdshaderinc", "float a;")
	var before: String = ShaderCatalogue.scan(folder).digest
	write.call("inner/shared.gdshaderinc", "float b;")
	var changed: String = ShaderCatalogue.scan(folder).digest
	check(not before.is_empty() and before != changed, "a changed include changes it")
	write.call("inner/notes.txt", "no shader")
	check(ShaderCatalogue.scan(folder).digest == changed, "a file that is no shader does not")
	write.call("inner/shared.gdshaderinc", "float a;")
	check(ShaderCatalogue.scan(folder).digest == before, "and the old text has the old hash")
	write.call("inner/shared.gdshaderinc", "")
	check(ShaderCatalogue.scan(folder).digest.is_empty(), "a text that cannot be read gives none")
	write.call("inner/shared.gdshaderinc", "float a;")
	write.call("one.gdshader", "shader_type spatial;\n#include \"inner/shared.gdshaderinc\"")
	write.call("two.gdshader", "shader_type spatial;")
	var one: String = folder.path_join("one.gdshader")
	var two: String = folder.path_join("two.gdshader")
	var first_each: Dictionary = ShaderCatalogue.scan(folder).kinds
	write.call("inner/shared.gdshaderinc", "float b;")
	var second_each: Dictionary = ShaderCatalogue.scan(folder).kinds
	check(first_each[one] != second_each[one] and first_each[two] == second_each[two] and first_each[""] == second_each[""],
		"a changed include changes the kinds of the shaders that include it, and no other's")
	write.call("inner/deep.gdshaderinc", "float c;")
	write.call("inner/shared.gdshaderinc", "#include \"deep.gdshaderinc\"")
	var third_each: Dictionary = ShaderCatalogue.scan(folder).kinds
	write.call("inner/deep.gdshaderinc", "float d;")
	check(third_each[one] != ShaderCatalogue.scan(folder).kinds[one], "an include of an include changes them too")
	write.call("two.gdshader", "shader_type spatial;\n#include \"inner/shared.gdshaderinc\"")
	var reads: Array[String] = []
	var read_once := func(path: String) -> PackedByteArray:
		reads.append(path)
		return FileAccess.get_file_as_bytes(path)
	var both: ShaderCatalogue = ShaderCatalogue.scan(folder, read_once)
	var settings: String = "\n".join(ShaderCatalogue.code_settings())
	var expanded: String = "shader_type spatial;\n#include \"inner/shared.gdshaderinc\"\n#include \"deep.gdshaderinc\"\nfloat d;"
	var key: String = (settings + "\n" + expanded).sha256_text()
	var saved: String = "/inner/deep.gdshaderinc|8\nfloat d;/inner/shared.gdshaderinc|27\n#include \"deep.gdshaderinc\""
	saved += "/one.gdshader|56\nshader_type spatial;\n#include \"inner/shared.gdshaderinc\""
	saved += "/two.gdshader|56\nshader_type spatial;\n#include \"inner/shared.gdshaderinc\""
	check(both.digest == (saved + settings).sha256_text(), "the whole catalogue still matches the saved stamp")
	check(reads.size() == 4 and both.kinds[one] == key and both.kinds[two] == key,
		"shared nested includes read once, still expanded for each shader using the saved key format")
	write.call("two.gdshader", "shader_type spatial;")
	DirAccess.remove_absolute(folder.path_join("inner/deep.gdshaderinc"))
	var lacking: Dictionary = ShaderCatalogue.scan(folder).kinds
	check(not lacking.has(one) and lacking.has(two), "a shader with an include that cannot be read has no hash, so it is never counted as compiled")
	DirAccess.remove_absolute(two)
	for name: String in ["one.gdshader", "inner/shared.gdshaderinc", "inner/notes.txt", "inner"]:
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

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
		if not materials.has("%s/%s.gdshader" % [FOLDER, shader]):
			missing.append(shader)
	check(missing.is_empty(), "among them the project's own shaders (missing: %s)" % [missing])
	check(plain > 0 and skinned > 0, "plain materials' (%d) and skinned figures' (%d)" % [plain, skinned])
	# Every one can be made again.
	var given: Dictionary[String, bool] = {}
	for material: Material in WarmMaterials.made(ShaderCatalogue.spatial()):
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

func replay_layouts() -> void:
	var all: Array[Dictionary] = []
	var expected: Array[Dictionary] = []
	for shader: String in ["hover_rim", "ice_coat", "ice_coat_held", "palette_scan", "future"]:
		for format: int in [1, 9, 7, 23, 39, 3079, 536870919, 536870935, 3095, 8199]:
			var kind := {"m": WarmMaterials.WORLD_SHADERS + shader + ".gdshader", "f": format,
				"p": Mesh.PRIMITIVE_TRIANGLES, "i": format == 3095}
			all.append(kind)
			if shader == "future" or (shader == "palette_scan" and format not in [39, 3079]):
				expected.append(kind)
			elif shader != "palette_scan" and format in [1, 7, 536870919, 8199]:
				expected.append(kind)
	var line := all[1].duplicate()
	line["p"] = Mesh.PRIMITIVE_LINES
	all.append(line)
	expected.append(line)
	var before := all.duplicate(true)
	for method: String in ["mobile", "forward_plus"]:
		check(WarmMaterials.replay(all, method, "vulkan") == expected, method + " retains a draw per tested shader input layout")
	check(all == before, "the full proof list survives replay")
	check(WarmMaterials.replay(all, "gl_compatibility", "opengl3") == before, "Compatibility keeps all kinds")
	check(WarmMaterials.replay(all, "mobile", "metal") == before, "other drivers keep all kinds")
	var subset: Array[Dictionary] = [all[3], all[2]]
	check(WarmMaterials.replay(subset, "mobile", "vulkan") == [all[3]], "the first available kind represents its layout")

func replay_inputs() -> void:
	var material := StandardMaterial3D.new()
	var plain := ShaderWarmup.id_of(material)
	material.vertex_color_use_as_albedo = true
	var coloured := ShaderWarmup.id_of(material)
	var layouts := {
		plain: [7, 23, 39, 3127],
		coloured: [7, 15, 23, 39, 3127],
		"std:StandardMaterial3D|unknown": [7, 15, 23, 39, 3079, 3095, 3127],
		FOLDER + "/stand_in_held.gdshader": [7, 15],
		FOLDER + "/plain_held.gdshader": [7, 15, 23, 3127],
		FOLDER + "/water_surface.gdshader": [7, 15, 3079, 3095, 3127],
		FOLDER + "/terrain_floor.gdshader": [7, 15, 39, 3079, 3095, 3127],
	}
	var kinds: Array[Dictionary] = []
	var expected: Array[Dictionary] = []
	for path: String in layouts:
		for format: int in [7, 15, 23, 39, 3079, 3095, 3127]:
			var kind := {"m": path, "p": Mesh.PRIMITIVE_TRIANGLES, "f": format, "i": format in [3095, 3127]}
			kinds.append(kind)
			if format in layouts[path]:
				expected.append(kind)
	check(WarmMaterials.replay(kinds, "mobile", "vulkan") == expected, "keep colour, UV and UV2 inputs where read")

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
		Workers.wait(task)
	frames = 0
	while not clock.through() and frames < 600:
		await process_frame
		frames += 1
	check(clock.through(), "once the runs end, through() is true (%d frames)" % frames)

func clock_accounts() -> void:
	var tasks: String = test_path("worker_clock_tasks")
	var thread: String = tasks.path_join("7")
	DirAccess.make_dir_recursive_absolute(thread)
	write_line(thread + "/comm", "WorkerThread 0")
	var steps: Dictionary[String, Array] = {
		"a worker that waits for a processor, its wait not yet in its account": [["R", 0.0, 0.0], ["R", 0.0, 0.0], ["R", 0.0, 0.0]],
		"a worker whose wait enters its account once it runs": [["R", 0.0, 0.0], ["R", 0.1, 1.9], ["R", 1.0, 0.0]],
		"a worker that runs on": [["R", 1.0, 0.0], ["R", 1.0, 0.0]],
		"a worker that slept and then ran on": [["R", 0.0, 0.0], ["R", 1.0, 0.0]],
		"a worker asleep": [["S", 0.0, 0.0]],
	}
	var breaks: Array[String] = ["a worker that slept and then ran on", "a worker asleep"]
	for name: String in steps:
		var account := Vector2.ZERO
		write_line(thread + "/stat", "7 (WorkerThread 0) R 1 1")
		write_line(thread + "/schedstat", "0 0 1")
		var clock := WorkerClock.new(tasks)
		clock.restart()
		var read: int = Time.get_ticks_usec()
		var through: bool = false
		for step: Array in steps[name]:
			await create_timer(0.05).timeout
			var now: int = Time.get_ticks_usec()
			account += Vector2(float(step[1]), float(step[2])) * float(now - read) * 1000.0
			read = now
			write_line(thread + "/stat", "7 (WorkerThread 0) %s 1 1" % [step[0]])
			write_line(thread + "/schedstat", "%d %d 1" % [int(account.x), int(account.y)])
			through = clock.through()
		check(through == (name in breaks), "%s: through() is %s" % [name, through])
	for file: String in ["comm", "stat", "schedstat"]:
		DirAccess.remove_absolute(thread + "/" + file)
	DirAccess.remove_absolute(thread)
	DirAccess.remove_absolute(tasks)

func write_line(path: String, line: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_line(line)
	file.close()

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
	var resumed_batch := BatchFeedback.new()
	check(resumed_batch.resume_after_held(), "an undrawn first transition never consumes a previous pass's feedback")
	resumed_batch.free()
	for times: Vector2i in [Vector2i(160, 50), Vector2i(50, 160), Vector2i(120, 180)]:
		var feedback := BatchFeedback.new()
		check(feedback.run_pair(times.x, times.y, true), "use the confirmed draw across a replay batch boundary %s" % times)
		feedback.free()
	var continuous := BatchFeedback.new()
	check(continuous.run_pair(50, 160, false), "continuous rendering keeps its previous pause policy")
	continuous.free()
	var meter := ShaderWarmup.ReplayTime.new()
	meter.split(10, "show")
	meter.split(12, "frame", 32)
	meter.split(40, "marker")
	meter.split(45, "bind")
	meter.split(48, "pump")
	meter.split(52, "frame")
	check(meter.usec == {"pump": 4, "bind": 3, "show": 2, "marker": 5, "pause": 20, "frame": 18},
		"charge only the deliberate portion of a frame crossing the pause deadline")
	var now: Dictionary = {"engine": "e1", "build": "b1", "device": "d1", "view": "msaa=0", "shader_cache_files": 50,
		"pipeline_cache": "present", "pipeline_cache_bytes": 4096, "shaders": "t1", "features": []}
	check(ShaderWarmup.warm_by(now.duplicate(), now), "a stamp equal to now proves the start warm")
	for key: String in ["engine", "build", "device", "view", "shaders"]:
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
	check(ShaderWarmup.stamp_reason({}, now) == "no_device_stamp"
		and ShaderWarmup.stamp_reason(now, now) == "match"
		and ShaderWarmup.stamp_reason(now, shorter) == "pipeline_shrank"
		and ShaderWarmup.stamp_reason(now, fewer) == "shader_files_decreased",
		"cache evidence explains the warm decision")
	var older: Dictionary = now.duplicate()
	older.erase("shaders")
	var unread: Dictionary = now.duplicate()
	unread["shaders"] = ""
	var rewritten: Dictionary = now.duplicate()
	rewritten["shaders"] = "t2"
	var wider: Dictionary = now.duplicate()
	wider["features"] = ["sdfgi"]
	check(ShaderWarmup.stamp_reason(older, now) == "shaders_missing"
		and ShaderWarmup.stamp_reason(now, unread) == "shaders_unread"
		and ShaderWarmup.stamp_reason(now, rewritten) == "shaders_changed"
		and ShaderWarmup.stamp_reason(now, wider) == "features_new"
		and ShaderWarmup.stamp_reason(wider, now) == "match",
		"a stamp without the shaders' text, a text not read, another text and a feature not yet compiled each hold; a feature no longer used does not")
	var uncached: Dictionary = now.duplicate()
	uncached["pipeline_cache"] = "off"
	var uncached_rewritten: Dictionary = uncached.duplicate()
	uncached_rewritten["shaders"] = "t2"
	check(ShaderWarmup.stamp_reason(uncached, uncached) == "match" and ShaderWarmup.stamp_reason(uncached, uncached_rewritten) == "shaders_changed",
		"with the pipeline cache off the shaders' text still decides")
	check(not ShaderWarmup.warm_by({}, now), "nor no stamp at all")
	var stamp: String = folder + "/stamp.json"
	var pipes: String = folder + "/vulkan"
	DirAccess.make_dir_recursive_absolute(pipes)
	var cache: String = pipes + "/pipelines.test.cache"
	whole_cache(cache, 1)
	var files: Array[int] = [50]
	var text: Array[String] = ["t1"]
	var saves: Array[int] = [0]
	var edited: Dictionary[String, String] = {}
	var save := func() -> void:
		saves[0] += 1
		queued_write(cache, 16 + saves[0], 0)
	var make := func() -> ShaderWarmup:
		var made := ReplayWatch.new()
		made.shipped_path = list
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
		made.seal.drain_ms = 0
		made.cache_files = func() -> int: return files[0]
		made.shader_scan = func() -> ShaderCatalogue:
			var catalogue := ShaderCatalogue.new()
			catalogue.digest = text[0]
			catalogue.kinds = hashes_of(list, text[0], edited)
			return catalogue
		root.add_child(made)
		return made
	await stamp_across_scales(make)
	var chunk_before: float = float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING))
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
	check(first.cold, "the first start compiles")
	var written: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	check(saves[0] == 1 and int(written.get("pipeline_cache_bytes", -1)) == int(PipelineCacheSeal.state_of(cache)[0]),
		"its stamp is written once the cache was saved after the pass, with the saved size: %s" % [written])
	check(str(written.get("shaders", "")) == "t1", "and holds the shaders' text it compiled")
	var proven := TypedRead.dict(written, "proven")
	for kind: Dictionary in ShaderWarmup.read_file(list):
		var path: String = kind["m"]
		if path == FOLDER + "/spirit.gdshader":
			check(proven.has(ShaderWarmup.kind_id(kind)), "cold proof covers each separate spirit layout")
		elif path == "res://no/such.gdshader":
			check(not proven.has(ShaderWarmup.kind_id(kind)), "no proof for the skipped material")
	first.queue_free()
	await process_frame
	check(is_equal_approx(float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)), chunk_before),
		"and the pipeline cache's chunk is put back on leaving")
	var warm: ReplayWatch = make.call()
	warm.watching = true
	warm.trace = false
	warm.begin(true)
	check(warm.stage == ShaderWarmup.Stage.JUDGE and warm.holds_play() and not warm.warm_start, "until the shaders' text is read nothing opens")
	await verdict(warm)
	var shares_layouts := RenderPath.method() in ["mobile", "forward_plus"] and RenderingServer.get_current_rendering_driver_name() == "vulkan"
	var replay_count := wanted - 8 if shares_layouts else wanted
	check(warm.warm_start and not warm.holding_load() and warm.set_done and int(warm.progress()["left"]) == replay_count
		and warm.total == replay_count, "a matching stamp leaves %d draws for the tail with no hold" % replay_count)
	await process_frame
	check(not warm.holding_load(), "nor in the frame after")
	warm.view_opening(root)
	check(not warm.holding_view(), "and the view is not held")
	check(not warm.done() and not warm.holds_play(), "a warm start's pass, still running, keeps Play shut no longer (ADR 0242 item 9)")
	files[0] = 51
	var draws_seen: Array[int] = [0]
	warm.draw_count = func() -> int: return draws_seen[0]
	warm.draw_hidden = func() -> bool: return false
	var draw_paused := false
	var first_marker_ticks: int = 0
	var shown_frames: Dictionary[Node, int] = {}
	var fade_wrong: Array[String] = []
	var faded: float = WarmMaterials.FADED if RenderPath.method() == "forward_plus" else 0.0
	frames = 0
	while warm.progress()["active"] and frames < 4000:
		var first_marker: bool = warm.stage == ShaderWarmup.Stage.MARK and int(warm.pace["tail"]["batches"]) == 1
		if first_marker:
			first_marker_ticks += 1
		if not draw_paused and warm.shown > 0:
			draw_paused = true
		elif not first_marker or first_marker_ticks != 2:
			draws_seen[0] += 1
			fade_wrong.append_array(fade_steps(warm.get_node_or_null("WarmStage"), shown_frames, faded))
		await process_frame
		if first_marker and first_marker_ticks == 4:
			check(warm.stage == ShaderWarmup.Stage.ATTACH, "the transition tick also stages the next trusted batch")
		frames += 1
	check(first_marker_ticks == 4, "first trusted batch takes two draws, one undrawn frame and the transition tick: %d" % first_marker_ticks)
	var twice: int = shown_frames.values().count(2)
	check(warm.initial == (SubViewport.UPDATE_ONCE if shares_layouts else SubViewport.UPDATE_ALWAYS),
		"only trusted Vulkan replay draws on demand")
	if shares_layouts or DisplayServer.get_name() == "headless":
		check(warm.scheduled == warm.shown and warm.restored_draws == (warm.shown if faded > 0 else 0),
			"every reveal and restored opacity schedules a viewport update, including the last")
	check(draw_paused and warm.skipped == 1 and warm.shown == replay_count - 1 and twice == warm.shown
		and shown_frames.size() == warm.shown and fade_wrong.is_empty(),
		"trusted replay shows each sample for two draws even across an undrawn frame: %d of %d, fade errors %s" % [twice, replay_count - 1, fade_wrong])
	check(warm.tail_done and warm.stamp_stale and not ShaderWarmup.read_stamps(stamp).has("test|device") and not warm.seal.running(),
		"a warm start whose tail grew the shader cache takes the untrue stamp away, and saves nothing in play")
	frames = 0
	while warm.keeps_compiled() and frames < 4000:
		await process_frame
		frames += 1
	var anew: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	check(int(anew.get("shader_cache_files", -1)) == 51 and int(anew.get("pipeline_cache_bytes", -1)) == int(PipelineCacheSeal.state_of(cache)[0]),
		"and writes a true one with the quit's save: %s" % [anew])
	var measured := 0
	for duration: int in warm.replay_time.usec.values():
		measured += duration
	check(measured > 0 and measured / 1000 == warm.tail_ms, "all replay time counted exactly once")
	var tail_pace: Dictionary = warm.pace["tail"]
	check(int(tail_pace["batches"]) > 2 and int(tail_pace["marks"]) == 2,
		"a warm tail of %d batches waits on two markers, its materials' and its last batch's (%d)" % [int(tail_pace["batches"]), int(tail_pace["marks"])])
	if int(tail_pace["quiet"]) >= WorkerClock.CLEAR_MS * maxi(int(tail_pace["batches"]), 1):
		push_warning("the warm tail still waited %d ms over %d batches: %s" % [int(tail_pace["quiet"]), int(tail_pace["batches"]), ShaderWarmup.pace_words("tail", tail_pace)])
	print(ShaderWarmup.pace_words("warm tail", tail_pace))
	warm.queue_free()
	await two_starts(make, stamp, text, files, wanted)
	await quit_saves(make, stamp, saves)
	await updated_shader(make, list, stamp, edited, wanted)
	await late_and_lost_saves(make, stamp, cache)
	await quit_gives_up(make, stamp, cache)
	await let_in_during_save(make, stamp, cache, saves)
	await capped_tail(make, stamp, files)
	await seal_facts(cache)
	await slow_save_in_pass(make, stamp, cache)
	await slow_save_past_ten(make, stamp, cache)
	warm_up_off()
	await cut_short(make, stamp, files)
	note_of_saves(folder)
	await noted_starts(make, stamp, text, wanted)
	await batch_timed_out(make, stamp)
	await cold_proofs(make, stamp, list, folder)
	await cold_rounds_held(make, stamp)
	await cold_rounds_last(make, stamp)
	await cold_rounds_noted(make, stamp, folder)
	await cold_rounds_given_up(make, stamp, folder)
	await cold_tail_still(make, stamp)
	await worker_time(make, stamp)
	await heavy_held(make, stamp, folder)
	await pass_undrawn(make, stamp, wanted)
	await pass_hidden(make, stamp, wanted)
	await view_changed(make, stamp)
	ShaderWarmup.write_stamp(stamp, "test|device", {"engine": "other"})
	var changed_build: ShaderWarmup = make.call()
	changed_build.begin(true)
	check(changed_build.holding_load() and not changed_build.warm_start, "a stamp that does not match: the load is held")
	frames = 0
	while changed_build.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	changed_build.view_opening(null)
	while not changed_build.done() and frames < 6000:
		await process_frame
		frames += 1
	check(changed_build.done(), "a load that failed (no view) still lets the pass end: done()")
	changed_build.queue_free()
	await process_frame
	ShaderWarmup.write_stamp(stamp, "test|device", {"engine": "other"})
	var cut_in_save: ShaderWarmup = make.call()
	cut_in_save.begin(true)
	frames = 0
	while cut_in_save.stage != ShaderWarmup.Stage.SAVE and frames < 4000:
		await process_frame
		frames += 1
	var other := func() -> bool: return str((ShaderWarmup.read_stamps(stamp).get("test|device", {}) as Dictionary).get("engine", "")) == "other"
	check(cut_in_save.seal.running() and cut_in_save.holding_load() and other.call(), "the world is held while the pass's pipelines are saved, and the stamp waits for that")
	cut_in_save.queue_free()
	await process_frame
	check(other.call(),
		"a start that ends before its pipeline cache is saved leaves no stamp: the next start holds again (FIX.1009)")
	DirAccess.remove_absolute(cache)
	DirAccess.remove_absolute(pipes)
	DirAccess.remove_absolute(stamp)
	DirAccess.remove_absolute(WarmNote.path_of(stamp))

func verdict(pass_of: ShaderWarmup) -> void:
	var frames: int = 0
	while pass_of.stage == ShaderWarmup.Stage.JUDGE and frames < 600:
		await process_frame
		frames += 1

func sealed(pass_of: ShaderWarmup) -> void:
	var frames: int = 0
	while pass_of.seal.running() and frames < 4000:
		await process_frame
		frames += 1

func run_through(pass_of: ShaderWarmup) -> void:
	var frames: int = 0
	while pass_of.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	pass_of.view_opening(root)
	while pass_of.progress()["active"] and frames < 6000:
		await process_frame
		frames += 1
	await sealed(pass_of)

func two_starts(make: Callable, stamp: String, text: Array[String], files: Array[int], wanted: int) -> void:
	var waits := Workers.waited_count()
	var before: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	var same: ShaderWarmup = make.call()
	same.cold_rounds = true
	var journal := ShaderLines.new()
	OS.add_logger(journal)
	same.begin(true)
	await verdict(same)
	check(same.warm_start and not same.holding_load(), "the start after a compiling tail is warm again")
	await run_through(same)
	check_eq(Workers.waited_count(), waits, "a warm pass releases the wait records of its text and cache reads")
	check(not same.stamp_stale and ShaderWarmup.read_stamps(stamp).get("test|device", {}) == before, "a warm start that compiles nothing leaves the stamp as it was")
	OS.remove_logger(journal)
	var ended: PackedStringArray = journal.of("wait_end")
	var single: Array = Array(ended).filter(func(line: String) -> bool: return line.contains(" proof=one_round rounds=1 "))
	check(not ended.is_empty() and single.size() == ended.size(), "and waits one round each time, the cold trial on: %d of %d" % [single.size(), ended.size()])
	same.queue_free()
	text[0] = "t2"
	var updated: ShaderWarmup = make.call()
	updated.begin(true)
	await verdict(updated)
	check(not updated.warm_start and updated.holding_load() and updated.holds_play() and int(updated.progress()["left"]) == wanted,
		"a changed shader text: the load and Play are held, and all %d kinds are compiled first" % wanted)
	check(str(updated.cache_evidence["reason"]) == "shaders_changed", "and the log says why: %s" % [updated.cache_evidence["reason"]])
	files[0] += 3
	await run_through(updated)
	var after: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	check(str(after.get("shaders", "")) == "t2" and int(after.get("shader_cache_files", -1)) == files[0], "that start writes its stamp: %s" % [after])
	updated.queue_free()
	var second: ShaderWarmup = make.call()
	second.begin(true)
	await verdict(second)
	check(second.warm_start and not second.holding_load() and not second.holds_play() and second.set_done, "the second start after the change is warm and opens at once")
	await run_through(second)
	check(not second.stamp_stale and ShaderWarmup.read_stamps(stamp).get("test|device", {}) == after, "and it asks for nothing new")
	second.queue_free()

func hashes_of(list: String, text: String, edited: Dictionary[String, String]) -> Dictionary:
	var found: Dictionary = {}
	for shipped: String in ShaderCatalogue.files():
		found[shipped] = edited.get(shipped, text)
	for kind: Dictionary in ShaderWarmup.read_file(list):
		var material: String = str(kind["m"])
		var path: String = material if material.begins_with("res://") else ""
		found[path] = edited.get(path, text)
	return found

func updated_shader(make: Callable, list: String, stamp: String, edited: Dictionary[String, String], wanted: int) -> void:
	var path: String = ""
	var of_path: int = 0
	for kind: Dictionary in ShaderWarmup.read_file(list):
		var material: String = str(kind["m"])
		if path.is_empty() and material.begins_with("res://") and ResourceLoader.exists(material):
			path = material
		if material == path:
			of_path += 1
	var before: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	var proven: Dictionary = TypedRead.dict(before, "proven")
	check(of_path > 0 and proven.size() > of_path, "the stamp names what each kind was compiled from (%d)" % proven.size())
	var older: Dictionary = before.duplicate()
	older["build"] = "the last release"
	older["shaders"] = "the last release"
	ShaderWarmup.write_stamp(stamp, "test|device", older)
	edited[path] = "edited"
	var after: ShaderWarmup = make.call()
	after.begin(true)
	await verdict(after)
	check(not after.warm_start and after.resumed and after.holding_load() and after.holds_play(), "an update that edited one shader still holds the world")
	var selected := after.left_for_later()
	var note := after.stamp_now()
	note["sealed"] = after.pass_note.sealed
	var note_path := WarmNote.path_of(stamp)
	after.queue_free()
	await process_frame
	bytes_to(note_path, JSON.stringify(note).to_utf8_buffer())
	after = make.call()
	after.begin(true)
	await verdict(after)
	check(after.resumed and ShaderWarmup.stamp_reason(WarmNote.read(note_path), after.stamp_now()) == "match"
		and after.left_for_later() == selected, "a matching recovery note repeating the stamp's proof keeps the same replay")
	var frames: int = 0
	while after.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	var held: int = after.shown + after.skipped
	var of_shader := func(kind: Dictionary) -> bool: return str(kind.get("m", "")) == path
	var shares := RenderPath.method() in ["mobile", "forward_plus"] and RenderingServer.get_current_rendering_driver_name() == "vulkan"
	var replay := wanted - held - (7 if shares else 0)
	check(held == of_path + 1 and after.left_for_later().filter(of_shader).is_empty() and held < wanted and int(after.progress()["left"]) == replay
		and after.total == held + replay,
		"for that shader's kinds alone, every one of them: %d held of %d, %d left for after the view" % [held, wanted, int(after.progress()["left"])])
	await run_through(after)
	var before_quit := PipelineCacheSeal.state_of(after.cache_file())
	var markers: Array[int] = [0]
	after.seal.mark = func() -> int:
		markers[0] += 1
		return markers[0]
	after.seal.trigger = func() -> void: pass
	while after.keeps_compiled() and frames < 6000:
		await process_frame
		frames += 1
	check(after.seal.queued == PipelineCacheSeal.Queued.NONE and PipelineCacheSeal.state_of(after.cache_file()) == before_quit
		and WarmNote.read(note_path).is_empty(), "normal quit confirms an intact unchanged cache and retires the recovery note")
	var written: Dictionary = TypedRead.dict(ShaderWarmup.read_stamps(stamp).get("test|device", {}), "proven")
	for kind: Dictionary in ShaderWarmup.read_file(list):
		if kind["m"] == path:
			check(written.get(ShaderWarmup.kind_id(kind), "") == "edited", "each changed layout has its fresh proof")
		elif kind["m"] == FOLDER + "/spirit.gdshader":
			check(written.has(ShaderWarmup.kind_id(kind)), "the update retains proof for each shared spirit input")
	check(str(written.values()).contains("edited"), "and its stamp names the edited shader's new text")
	after.queue_free()
	await process_frame
	var whole: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
	var unlike: Dictionary[String, Array] = {"another engine": ["engine", "another engine"], "other view settings": ["view", "msaa=9"],
		"a shrunk pipeline cache": ["pipeline_cache_bytes", 1000000000], "another warm-up recipe": ["recipe", 0],
		"a lighting group switched since": ["features", Array(TypedRead.strings(whole, "features")) + [FeatureGroups.SDFGI]]}
	for what: String in unlike:
		var changed: Dictionary = whole.duplicate()
		changed["build"] = "the last release"
		changed[unlike[what][0]] = unlike[what][1]
		ShaderWarmup.write_stamp(stamp, "test|device", changed)
		DirAccess.remove_absolute(WarmNote.path_of(stamp))
		var moved: ShaderWarmup = make.call()
		moved.begin(true)
		await verdict(moved)
		check(not moved.resumed and moved.holding_load() and int(moved.progress()["left"]) == wanted, "%s holds for every kind" % what)
		moved.queue_free()
		await process_frame
	var recipe_only: Dictionary = whole.duplicate()
	recipe_only["recipe"] = 0
	ShaderWarmup.write_stamp(stamp, "test|device", recipe_only)
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var redrawn: ShaderWarmup = make.call()
	redrawn.begin(true)
	await verdict(redrawn)
	check(not redrawn.warm_start and not redrawn.resumed and int(redrawn.progress()["left"]) == wanted,
		"a raised recipe number alone holds for every kind")
	redrawn.queue_free()
	await process_frame
	var wrong: Dictionary = whole.duplicate()
	wrong["build"] = "the last release"
	ShaderWarmup.write_stamp(stamp, "test|device", wrong)
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var trusted: ShaderWarmup = make.call()
	trusted.begin(true)
	await verdict(trusted)
	frames = 0
	while trusted.holding_load() and frames < 4000:
		await process_frame
		frames += 1
	trusted.view_opening(root)
	while not trusted.tail and not trusted.done() and frames < 6000:
		await process_frame
		frames += 1
	var count: Callable = trusted.cache_files
	trusted.cache_files = func() -> int: return int(count.call()) + 1
	await run_through(trusted)
	while trusted.keeps_compiled() and frames < 8000:
		await process_frame
		frames += 1
	check(trusted.resumed and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"a kind trusted and then compiled after the view leaves no stamp")
	trusted.queue_free()
	await process_frame
	var old: Dictionary = whole.duplicate()
	old.erase("proven")
	old.erase("recipe")
	ShaderWarmup.write_stamp(stamp, "test|device", old)
	var matching: ShaderWarmup = make.call()
	matching.begin(true)
	await verdict(matching)
	await run_through(matching)
	check(matching.warm_start and not TypedRead.dict(ShaderWarmup.read_stamps(stamp).get("test|device", {}), "proven").is_empty(),
		"a matching stamp with no record of its kinds gets one once they are drawn")
	matching.queue_free()
	await process_frame
	edited.clear()
	ShaderWarmup.write_stamp(stamp, "test|device", before)

func quit_saves(make: Callable, stamp: String, saves: Array[int]) -> void:
	for grown: bool in [false, true]:
		ShaderWarmup.remove_stamp(stamp, "test|device")
		DirAccess.remove_absolute(WarmNote.path_of(stamp))
		var played: ShaderWarmup = make.call()
		var made: Array[int] = [5]
		played.seal.made = func() -> int: return made[0]
		var before_start: int = saves[0]
		played.begin(true)
		await verdict(played)
		var frames: int = 0
		while played.holding_load() and frames < 4000:
			await process_frame
			frames += 1
		var before_world: int = saves[0]
		check(before_world - before_start == 1, "a held start saves the pipeline cache once, before the world is shown")
		await run_through(played)
		check(float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)) >= 1000000.0,
			"once the world is shown no growth writes the pipeline cache, whether the start has settled or not")
		made[0] += 7 if grown else 0
		check(saves[0] == before_world and not played.seal.running(), "and nothing is saved between the world's opening and the quit")
		frames = 0
		while played.keeps_compiled() and frames < 4000:
			await process_frame
			frames += 1
		check(saves[0] - before_world == (1 if grown else 0),
			"a quit %s asks for %s" % ["after pipelines were made" if grown else "with none made since the save", "one save" if grown else "none"])
		played.queue_free()
		await process_frame

func late_and_lost_saves(make: Callable, stamp: String, cache: String) -> void:
	for lost: bool in [false, true]:
		ShaderWarmup.write_stamp(stamp, "test|device", {"engine": "other"})
		DirAccess.remove_absolute(WarmNote.path_of(stamp))
		whole_cache(cache, 1)
		var held: ShaderWarmup = make.call()
		var late := func() -> void:
			queued_write(cache, 0 if lost else 40, 300)
		held.seal.trigger = late
		held.begin(true)
		await verdict(held)
		await run_through(held)
		var kept: Dictionary = ShaderWarmup.read_stamps(stamp).get("test|device", {})
		if lost:
			check(str(kept.get("engine", "")) == "other",
				"a save that never reached the file writes no stamp: %s" % [kept])
		else:
			check(int(kept.get("pipeline_cache_bytes", -1)) == int(PipelineCacheSeal.state_of(cache)[0]) and int(PipelineCacheSeal.state_of(cache)[0]) > 49,
				"a save that starts late is waited for, and the stamp names it: %s" % [kept])
		held.queue_free()
		await process_frame

func quit_gives_up(make: Callable, stamp: String, cache: String) -> void:
	for held: String in ["nothing written", "a write under way", "a queued save running"]:
		ShaderWarmup.remove_stamp(stamp, "test|device")
		DirAccess.remove_absolute(WarmNote.path_of(stamp))
		whole_cache(cache, 1)
		var cut: ShaderWarmup = make.call()
		var skew: Array[int] = [0]
		cut.clock_ms = func() -> int: return Time.get_ticks_msec() + skew[0]
		var gate := Semaphore.new()
		var queued: Array[int] = []
		var stuck := func() -> void:
			if held == "a write under way":
				bytes_to(cache, "x".to_utf8_buffer())
			elif held == "a queued save running":
				queued.append(Workers.start(func() -> void: gate.wait(), null, true, "a fake engine save that stays"))
		cut.seal.trigger = stuck
		cut.seal.drain_ms = 600000
		cut.seal.quiet_ms = 600000
		cut.begin(true)
		await verdict(cut)
		check(cut.keeps_compiled(), "a quit in the pass waits for the save (%s)" % held)
		await process_frame
		await process_frame
		skew[0] = 9000
		check(cut.keeps_compiled(), "for nine seconds (%s)" % held)
		skew[0] = 11000
		var finishes: bool = held != "nothing written"
		check(cut.keeps_compiled() == finishes,
			"%s at ten seconds %s" % [held, "is let finish" if finishes else "lets the quit go on"])
		skew[0] = 31000
		check(not cut.keeps_compiled() and not ShaderWarmup.read_stamps(stamp).has("test|device"),
			"no quit waits past thirty, and it leaves no stamp (%s)" % held)
		for task: int in queued:
			gate.post()
			Workers.let_go(task)
		cut.queue_free()
		await process_frame

func let_in_during_save(make: Callable, stamp: String, cache: String, saves: Array[int]) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	whole_cache(cache, 1)
	var pressed: ShaderWarmup = make.call()
	pressed.seal.in_flight_ms = 600000
	var before: int = saves[0]
	pressed.begin(true)
	await verdict(pressed)
	var frames: int = 0
	while pressed.stage != ShaderWarmup.Stage.SAVE and frames < 4000:
		await process_frame
		frames += 1
	pressed.let_in()
	await process_frame
	pressed.view_opening(root)
	while pressed.progress()["active"] and frames < 6000:
		await process_frame
		frames += 1
	check(saves[0] == before and not pressed.seal.running(), "LET ME IN before the held save has begun: none is made in play")
	while pressed.keeps_compiled() and frames < 8000:
		await process_frame
		frames += 1
	check(saves[0] == before + 1 and ShaderWarmup.read_stamps(stamp).has("test|device"), "one is asked for at the quit, with the stamp")
	pressed.queue_free()
	await process_frame

func capped_tail(make: Callable, stamp: String, files: Array[int]) -> void:
	var warm: ShaderWarmup = make.call()
	warm.begin(true)
	await verdict(warm)
	warm.view_opening(root)
	var frames: int = 0
	while not warm.tail and frames < 2000:
		await process_frame
		frames += 1
	files[0] += 1
	while not warm.stamp_stale and not warm.done() and frames < 6000:
		await process_frame
		frames += 1
	warm.capped = true
	while warm.keeps_compiled() and frames < 8000:
		await process_frame
		frames += 1
	check(warm.stamp_stale and not ShaderWarmup.read_stamps(stamp).has("test|device"), "a tail that compiled and then gave up leaves no stamp")
	warm.queue_free()
	await process_frame

func warm_up_off() -> void:
	var chunk: Variant = ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)
	var off := ShaderWarmup.new()
	off.raise_chunk()
	off.view_opening(root, false)
	check(float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)) >= PipelineCacheSeal.NEVER_MB,
		"with no warm-up the world's opening alone puts the chunk out of reach")
	off.release_chunk()
	off.free()
	ProjectSettings.set_setting(PipelineCacheSeal.CHUNK_SETTING, chunk)

func queued_write(cache: String, bytes: int, delay_ms: int) -> int:
	var task: int = Workers.start(func() -> void:
		OS.delay_msec(delay_ms)
		if bytes > 0:
			whole_cache(cache, bytes), null, true, "a fake engine save")
	_writes.append(task)
	return task

func finish_writes() -> void:
	for task: int in _writes:
		Workers.wait(task)
	_writes.clear()

func slow_save_in_pass(make: Callable, stamp: String, cache: String) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	var note: String = WarmNote.path_of(stamp)
	DirAccess.remove_absolute(note)
	whole_cache(cache, 1)
	var cut: ShaderWarmup = make.call()
	var asks: Array[int] = [0]
	var once := func() -> void:
		asks[0] += 1
		if asks[0] == 1:
			queued_write(cache, 50, 300)
	cut.seal.trigger = once
	cut.begin(true)
	await verdict(cut)
	var frames: int = 0
	while WarmNote.read(note).is_empty() and cut.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	frames = 0
	while cut.keeps_compiled() and frames < 6000:
		await process_frame
		frames += 1
	check(asks[0] == 1 and not TypedRead.strings(WarmNote.read(note), "sealed").is_empty(),
		"a quit in the pass whose save takes time asks once and notes its kinds as saved (%d asks)" % asks[0])
	cut.queue_free()
	await process_frame

func slow_save_past_ten(make: Callable, stamp: String, cache: String) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	whole_cache(cache, 1)
	var slow: ShaderWarmup = make.call()
	var skew: Array[int] = [0]
	slow.clock_ms = func() -> int: return Time.get_ticks_msec() + skew[0]
	slow.seal.in_flight_ms = 600000
	slow.seal.trigger = func() -> void: queued_write(cache, 60, 500)
	slow.begin(true)
	await verdict(slow)
	var frames: int = 0
	while slow.stage != ShaderWarmup.Stage.SAVE and frames < 4000:
		await process_frame
		frames += 1
	slow.let_in()
	await process_frame
	slow.view_opening(root)
	while slow.progress()["active"] and frames < 6000:
		await process_frame
		frames += 1
	check(slow.keeps_compiled(), "the quit asks for the save the stamp waits for")
	await process_frame
	await process_frame
	skew[0] = 11000
	while slow.keeps_compiled() and frames < 20000:
		await process_frame
		frames += 1
	check(ShaderWarmup.read_stamps(stamp).has("test|device"), "a save that ends after ten seconds is counted as saved, with its stamp")
	slow.queue_free()
	await process_frame

func seal_facts(cache: String) -> void:
	var numbered: bool = false
	for attempt: int in range(5):
		var first: int = PipelineCacheSeal.number()
		numbered = numbered or PipelineCacheSeal.number() == first + 1
	check(numbered, "the engine numbers worker tasks one after the other, which the seal reads a queued save from")
	var chunk: Variant = ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)
	var asks: Array[int] = [0]
	var cases: Dictionary[String, Callable] = {
		"skipped": func() -> void:
			asks[0] += 1
			if asks[0] == 2:
				queued_write(cache, 33, 10),
		"longer": func() -> void: asks[0] += 1,
		"damaged": func() -> void: asks[0] += 1,
		"nothing": func() -> void: asks[0] += 1,
		"late": func() -> void: queued_write(cache, 30, 300),
		"failed": func() -> void: queued_write(cache, 0, 10),
		"within": func() -> void:
			asks[0] += 1
			var task: int = queued_write(cache, 31, 0)
			Workers.wait(task),
		"two": func() -> void:
			queued_write(cache, 0, 10)
			queued_write(cache, 0, 10),
		"invalid": func() -> bool: return false,
		"running": func() -> void: pass}
	for name: String in cases:
		ProjectSettings.set_setting(PipelineCacheSeal.CHUNK_SETTING, 64.0 if name in ["running", "skipped"] else PipelineCacheSeal.NEVER_MB)
		whole_cache(cache, 8)
		if name == "longer":
			var grown := FileAccess.get_file_as_bytes(cache)
			grown.append(0)
			bytes_to(cache, grown)
		elif name == "damaged":
			bytes_to(cache, "x".repeat(64).to_utf8_buffer())
		asks[0] = 0
		var seal := PipelineCacheSeal.new()
		seal.trigger = cases[name]
		seal.in_flight_ms = 0
		seal.settle_ms = 0
		seal.quiet_ms = 600000 if name in ["nothing", "late", "failed", "within"] else 1500
		seal.proves = true
		seal.begin(cache)
		if name == "skipped":
			queued_write(cache, 32, 200)
		var frames: int = 0
		while not seal.tick() and frames < 3:
			await process_frame
			frames += 1
		var at_once: bool = seal.sealed()
		while not seal.tick() and frames < 2000:
			await process_frame
			frames += 1
		var size: int = PipelineCacheSeal.VULKAN_HEADER_BYTES
		match name:
			"skipped":
				check(not at_once and asks[0] == 2 and seal.bytes == size + 33, "an ask skipped by a running save is made again, and its own save confirms")
			"longer":
				check(seal.sealed() and seal.bytes == size + 9, "a file longer than its header says is a written one")
			"damaged":
				check(seal.sealed() and seal.bytes == -1, "a damaged header confirms nothing")
			"nothing":
				check(at_once and seal.bytes == size + 8 and asks[0] == 1, "an ask that queued no save ends at once: cache hits only")
			"late":
				check(seal.sealed() and seal.bytes == size + 30, "a queued save is waited for until it is done, however late it writes")
			"failed":
				check(seal.sealed() and seal.bytes == -1, "a queued save that wrote nothing confirms nothing")
			"within":
				check(seal.sealed() and seal.bytes == size + 31 and asks[0] == 1, "a save written before the ask returns is asked for once")
			"two", "invalid", "running":
				check(not at_once, "%s: the task numbers say nothing, so the file is waited on" % name)
	finish_writes()
	var long_one := PackedByteArray(FileAccess.get_file_as_bytes(cache))
	long_one.append(0)
	bytes_to(cache, long_one)
	check(PipelineCacheSeal.written(cache) and PipelineCacheSeal.cut_off(cache), "a file longer than its header says was written, and is not whole")
	bytes_to(cache, long_one.slice(0, long_one.size() - 3))
	check(not PipelineCacheSeal.written(cache), "a shorter one was not")
	ProjectSettings.set_setting(PipelineCacheSeal.CHUNK_SETTING, chunk)

func whole_cache(path: String, bytes: int) -> void:
	var data := PackedByteArray()
	data.resize(PipelineCacheSeal.VULKAN_HEADER_BYTES + bytes)
	data.encode_u32(0, PipelineCacheSeal.VULKAN_MAGIC)
	data.encode_u32(4, bytes)
	bytes_to(path, data)

func cut_short(make: Callable, stamp: String, files: Array[int]) -> void:
	var quiet: ShaderWarmup = make.call()
	quiet.begin(true)
	await verdict(quiet)
	check(quiet.warm_start and not quiet.keeps_compiled() and ShaderWarmup.read_stamps(stamp).has("test|device"),
		"a quit in a warm tail that compiled nothing waits for nothing and keeps the stamp")
	quiet.queue_free()
	var busy: ShaderWarmup = make.call()
	busy.begin(true)
	await verdict(busy)
	files[0] += 1
	check(busy.warm_start and busy.keeps_compiled() and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"a quit in a warm tail that compiled saves the pipelines and takes the untrue stamp away")
	busy.queue_free()
	await process_frame

func bytes_to(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

func note_of_saves(folder: String) -> void:
	var cache: String = folder + "/one.cache"
	var whole: PackedByteArray = []
	whole.resize(PipelineCacheSeal.VULKAN_HEADER_BYTES + 4)
	whole.encode_u32(0, PipelineCacheSeal.VULKAN_MAGIC)
	whole.encode_u32(4, 4)
	check(not PipelineCacheSeal.cut_off(cache), "a pipeline cache that is not there is not cut short")
	bytes_to(cache, whole)
	check(not PipelineCacheSeal.cut_off(cache) and ShaderWarmup.pipeline_cache_state(cache) == "present", "a whole one is present")
	bytes_to(cache, whole.slice(0, whole.size() - 2))
	check(PipelineCacheSeal.cut_off(cache) and ShaderWarmup.pipeline_cache_state(cache) == "missing",
		"one cut short by a kill, which the engine throws away, counts as missing")
	var count := func() -> int: return 7
	var kept := WarmNote.new()
	kept.path = folder + "/one_note.json"
	whole_cache(cache, 16)
	kept.add(PackedStringArray(["a"]), {}, cache, count)
	whole_cache(cache, 17)
	kept.add(PackedStringArray(["b"]), {}, cache, count)
	check(kept.sealed.is_empty(), "one save after a batch may have begun before it and proves nothing")
	whole_cache(cache, 18)
	kept.add(PackedStringArray(["c"]), {}, cache, count)
	var noted: Dictionary = WarmNote.read(kept.path)
	check(TypedRead.strings(noted, "sealed") == PackedStringArray(["a"]) and TypedRead.strings(noted, "waiting") == PackedStringArray(["b", "c"])
		and TypedRead.int_of(noted, "pipeline_cache_bytes") == 66 and TypedRead.int_of(noted, "shader_cache_files") == 7,
		"the second save proves its pipelines are in the file: %s" % [noted])
	kept.seal({}, 70, count)
	noted = WarmNote.read(kept.path)
	check(TypedRead.strings(noted, "sealed") == PackedStringArray(["a", "b", "c"]) and TypedRead.strings(noted, "waiting").is_empty(),
		"a proven save at the quit takes them all")
	kept.drop()
	check(not FileAccess.file_exists(kept.path) and kept.sealed.is_empty(), "a note dropped is gone")
	DirAccess.remove_absolute(cache)

func closed_after_batch(make: Callable, note: String) -> int:
	var cut: ShaderWarmup = make.call()
	cut.begin(true)
	await verdict(cut)
	var frames: int = 0
	while WarmNote.read(note).is_empty() and cut.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	var noted: Dictionary = WarmNote.read(note)
	check(cut.holding_load() and TypedRead.strings(noted, "sealed").is_empty() and TypedRead.strings(noted, "waiting").size() >= ShaderWarmup.BATCH_LEAST,
		"a batch that went through is noted before the pass is over, not yet as saved: %s" % [noted])
	frames = 0
	while cut.keeps_compiled() and frames < 4000:
		await process_frame
		frames += 1
	var sealed_ids: PackedStringArray = TypedRead.strings(WarmNote.read(note), "sealed")
	check(sealed_ids.size() >= ShaderWarmup.BATCH_LEAST and TypedRead.strings(WarmNote.read(note), "waiting").is_empty(),
		"closing the game saves the pipelines and notes them as saved (%d)" % sealed_ids.size())
	cut.queue_free()
	await process_frame
	return sealed_ids.size()

func noted_starts(make: Callable, stamp: String, text: Array[String], wanted: int) -> void:
	var note: String = WarmNote.path_of(stamp)
	ShaderWarmup.remove_stamp(stamp, "test|device")
	text[0] = "t3"
	await closed_after_batch(make, note)
	text[0] = "t4"
	var changed: ShaderWarmup = make.call()
	changed.begin(true)
	await verdict(changed)
	check(not changed.resumed and changed.holding_load() and not FileAccess.file_exists(note), "a changed shader text discards the note")
	changed.queue_free()
	await process_frame
	bytes_to(note, "{\"sealed\": [\"".to_utf8_buffer())
	var broken: ShaderWarmup = make.call()
	broken.begin(true)
	await verdict(broken)
	check(not broken.resumed and broken.holding_load() and int(broken.progress()["left"]) == wanted, "a broken note is ignored: every kind is held for")
	broken.queue_free()
	await process_frame
	DirAccess.remove_absolute(note)
	var saved: int = await closed_after_batch(make, note)
	var again: ShaderWarmup = make.call()
	again.begin(true)
	await verdict(again)
	check(again.resumed and not again.warm_start and again.holding_load() and again.holds_play(), "the next start goes on from the note and still holds the world")
	check(bool(again.progress()["cold"]), "with kinds still to compile it says so")
	var frames: int = 0
	while again.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	check(again.shown + again.skipped == wanted - saved and int(again.progress()["left"]) == saved,
		"it holds for the rest only: %d of %d, %d left for after the view" % [again.shown + again.skipped, wanted, saved])
	await run_through(again)
	check(again.tail_done and again.tail_kinds == saved and int(again.progress()["left"]) == 0, "the noted ones are drawn after the view")
	check(not again.seal.running() and not ShaderWarmup.read_stamps(stamp).has("test|device"), "and nothing is saved in play")
	frames = 0
	while again.keeps_compiled() and frames < 4000:
		await process_frame
		frames += 1
	check(ShaderWarmup.read_stamps(stamp).has("test|device") and not FileAccess.file_exists(note), "the quit's save writes the stamp, which takes the note's place")
	var every: PackedStringArray = []
	for kind: Dictionary in again.kinds:
		every.append(ShaderWarmup.kind_id(kind))
	again.queue_free()
	await process_frame
	ShaderWarmup.remove_stamp(stamp, "test|device")
	await closed_after_batch(make, note)
	var full: Dictionary = WarmNote.read(note)
	full["sealed"] = every
	bytes_to(note, JSON.stringify(full).to_utf8_buffer())
	again = make.call()
	again.begin(true)
	await verdict(again)
	check(again.resumed and again.summary().contains("%d kinds not held for" % wanted) and not bool(again.progress()["cold"]), "a note that seals every kind: nothing is said to compile")
	await run_through(again)
	check(not again.cold and again.summary().contains("from the caches"), "and the line says from the caches: %s" % again.summary())
	again.queue_free()
	await process_frame

func batch_timed_out(make: Callable, stamp: String) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var skew: Array[int] = [0]
	var clock := PlantedClock.new()
	var stuck: ShaderWarmup = make.call()
	stuck.threads = clock
	stuck.clock_ms = func() -> int: return Time.get_ticks_msec() + skew[0]
	stuck.begin(true)
	var frames: int = 0
	while stuck.shown == 0 and frames < 2000:
		await process_frame
		frames += 1
	clock.stuck = true
	var misnamed: PackedStringArray = []
	var together: int = 0
	while stuck.holding_load() and frames < 6000:
		skew[0] += 1000
		await process_frame
		frames += 1
		var told: Dictionary = stuck.progress()
		if stuck.stage == ShaderWarmup.Stage.MARK and int(told["waited"]) > 1:
			var words: String = StartupMonitor.waiting_words(told.merged({"still_ms": 0, "holding": false, "piece_ms": 90000}, true))
			together = maxi(together, int(told["waited"]))
			if words != "%d shaders compiling, 90 s so far; the game opens when they are done" % int(told["waited"]):
				misnamed.append(words)
	check(together > 1 and misnamed.is_empty(), "a batch waited for is told by its number, not by its last shader: %s" % ", ".join(misnamed))
	check(stuck.shown > 0 and stuck.capped and not FileAccess.file_exists(WarmNote.path_of(stamp)), "a batch whose wait was given up is not noted")
	stuck.queue_free()
	await process_frame

func cold_start(make: Callable, stamp: String, list: String, clock: RoundClock, rounds: bool = false) -> ShaderWarmup:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	IoQueue.settle(WarmNote.path_of(stamp))
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var cold: ShaderWarmup = make.call()
	if not list.is_empty():
		cold.shipped_path = list
	cold.hold = ShaderWarmup.Hold.BLIND
	cold.threads = clock
	cold.cold_rounds = rounds
	cold.begin(true)
	return cold

func proofs_in(waits: PackedStringArray, heavy: String) -> String:
	var opening: String = ShaderWarmup.STAGE_NAMES[ShaderWarmup.Stage.OPEN]
	var binding: String = ShaderWarmup.STAGE_NAMES[ShaderWarmup.Stage.ATTACH]
	var seen: Dictionary[String, bool] = {}
	var last: int = -1
	for index: int in range(waits.size()):
		if waits[index].contains(" next=%s " % ShaderWarmup.STAGE_NAMES[ShaderWarmup.Stage.REVEAL]):
			last = index
	for index: int in range(waits.size()):
		var line: String = waits[index]
		var before: String = "between"
		if line.contains(" next=%s " % opening):
			before = "open"
		elif line.contains(" next=%s " % binding):
			before = "bind"
		elif not heavy.is_empty() and line.get_slice(" kinds=", 1).contains(heavy):
			before = "heavy"
		elif index == last:
			before = "last"
		seen["%s %s" % [before, line.get_slice(" proof=", 1).get_slice(" ", 0)]] = true
	var said: Array[String] = seen.keys()
	said.sort()
	return ", ".join(said)

func proofs_of(make: Callable, stamp: String, list: String, rounds: bool) -> String:
	var journal := ShaderLines.new()
	OS.add_logger(journal)
	var cold: ShaderWarmup = cold_start(make, stamp, list, RoundClock.new(), rounds)
	var frames: int = 0
	while cold.holding_load() and frames < 6000:
		await process_frame
		frames += 1
	cold.view_opening(root)
	cold.view_built(true)
	while cold.holding_view() and frames < 8000:
		await process_frame
		frames += 1
	check(cold.set_done and not cold.holding_view() and not cold.capped, "the cold start opens its view")
	cold.queue_free()
	root.disable_3d = false
	await process_frame
	OS.remove_logger(journal)
	return proofs_in(journal.of("wait_end"), "" if list.is_empty() else HEAVY)

func heavy_list(folder: String) -> String:
	return folder + "/heavy.json"

func cold_proofs(make: Callable, stamp: String, list: String, folder: String) -> void:
	var file := FileAccess.open(heavy_list(folder), FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string(list).trim_suffix("}") + ", \"needs\": {\"%s\": {\"heavy\": true}}}" % HEAVY)
	file.close()
	var off: String = await proofs_of(make, stamp, heavy_list(folder), false)
	check_eq(off, "between still, bind still, heavy still, open still",
		"without two rounds every cold wait checks for quiet")
	var heavy: String = await proofs_of(make, stamp, heavy_list(folder), true)
	check_eq(heavy, "between two_rounds, bind still, heavy still, open still",
		"two rounds pace light batches only")
	var light: String = await proofs_of(make, stamp, "", true)
	check_eq(light, "between two_rounds, bind still, last still, open still",
		"the last batch waits for quiet")

func frames_until(cold: ShaderWarmup, done: Callable) -> bool:
	var frames: int = 0
	while not done.call() and cold.holding_load() and frames < 4000:
		await process_frame
		frames += 1
	return done.call()

func first_batch_bound(cold: ShaderWarmup) -> bool:
	return await frames_until(cold, func() -> bool: return batches(cold) > 0)

func batches(cold: ShaderWarmup) -> int:
	return int(cold.pace["set"]["batches"])

func held_still(cold: ShaderWarmup, clock: RoundClock) -> bool:
	return cold.stage == ShaderWarmup.Stage.MARK and clock.refused > 0

func cold_rounds_held(make: Callable, stamp: String) -> void:
	var clock := RoundClock.new()
	var cold: ShaderWarmup = cold_start(make, stamp, "", clock)
	cold.cold_rounds = true
	check(await first_batch_bound(cold), "a cold start binds its first batch")
	clock.broke = false
	for frame: int in range(120):
		await process_frame
	check(cold.holding_load() and cold.shown == 0 and batches(cold) == 1 and not cold.capped,
		"while a worker never breaks off no batch is shown and no other is bound")
	clock.broke = true
	check(await frames_until(cold, func() -> bool: return cold.shown > 0), "once it does the batches go on")
	cold.queue_free()
	await process_frame

func at_still_wait(make: Callable, stamp: String, list: String, clock: RoundClock) -> ShaderWarmup:
	var cold: ShaderWarmup = cold_start(make, stamp, list, clock)
	cold.cold_rounds = true
	await first_batch_bound(cold)
	clock.still = false
	await frames_until(cold, held_still.bind(cold, clock))
	for frame: int in range(120):
		await process_frame
	check(held_still(cold, clock) and cold.shown > 0, "batches go on by rounds up to a wait for still workers: %d shown" % cold.shown)
	check(cold.holding_load() and not cold.capped and not cold.seal.running() and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"which holds the load, the save and the stamp until they are")
	return cold

func cold_rounds_last(make: Callable, stamp: String) -> void:
	var clock := RoundClock.new()
	var cold: ShaderWarmup = await at_still_wait(make, stamp, "", clock)
	var bound: int = batches(cold)
	clock.still = true
	await frames_until(cold, func() -> bool: return cold.set_done)
	check(cold.set_done and not cold.capped and batches(cold) == bound, "with light kinds only that wait is the last batch's: %d of %d" % [bound, batches(cold)])
	cold.queue_free()
	await process_frame

func cold_rounds_noted(make: Callable, stamp: String, folder: String) -> void:
	var note: String = WarmNote.path_of(stamp)
	var cut: ShaderWarmup = await at_still_wait(make, stamp, heavy_list(folder), RoundClock.new())
	IoQueue.settle(note)
	check(batches(cut) > 2 and WarmNote.read(note).is_empty(), "no kind shown after rounds only is noted, %d batches in" % batches(cut))
	var frames: int = 0
	while cut.keeps_compiled() and frames < 4000:
		await process_frame
		frames += 1
	IoQueue.settle(note)
	check(TypedRead.strings(WarmNote.read(note), "sealed").is_empty(), "nor when the start is cut short there and its pipelines are saved")
	cut.queue_free()
	await process_frame
	var clock := RoundClock.new()
	var whole: ShaderWarmup = await at_still_wait(make, stamp, heavy_list(folder), clock)
	var shown_before: int = whole.shown
	clock.still = true
	check(await frames_until(whole, func() -> bool: return not WarmNote.read(note).is_empty()), "the still wait notes what the rounds left")
	check_eq(TypedRead.strings(WarmNote.read(note), "waiting").size(), shown_before, "every kind shown before it")
	whole.queue_free()
	await process_frame

func cold_rounds_given_up(make: Callable, stamp: String, folder: String) -> void:
	var clock := RoundClock.new()
	var skew: Array[int] = [0]
	var hung: ShaderWarmup = await at_still_wait(make, stamp, heavy_list(folder), clock)
	hung.clock_ms = func() -> int: return Time.get_ticks_msec() + skew[0]
	clock.hung = true
	await frames_until(hung, func() -> bool:
		skew[0] += 1000
		return hung.capped)
	check(hung.capped and not hung.holding_load(), "a wait for still workers that hangs is given up")
	clock.hung = false
	clock.still = true
	hung.view_opening(root)
	hung.view_built(true)
	check(hung.holding_view(), "the first view is held after it")
	var frames: int = 0
	while hung.holding_view() and frames < 2000:
		await process_frame
		frames += 1
	IoQueue.settle(WarmNote.path_of(stamp))
	check(not hung.holding_view() and WarmNote.read(WarmNote.path_of(stamp)).is_empty(),
		"and the still wait before the world opens notes nothing the rounds left before the hang")
	hung.queue_free()
	root.disable_3d = false
	await process_frame

func cold_tail_still(make: Callable, stamp: String) -> void:
	var journal := ShaderLines.new()
	OS.add_logger(journal)
	var pressed: ShaderWarmup = cold_start(make, stamp, "", RoundClock.new())
	pressed.cold_rounds = true
	await first_batch_bound(pressed)
	var before: int = journal.of("wait_end").size()
	pressed.let_in()
	pressed.view_opening(root)
	check(not pressed.holding_load() and not pressed.holding_view(), "LET ME IN opens the world on a cold start")
	var frames: int = 0
	while not pressed.done() and frames < 6000:
		await process_frame
		frames += 1
	OS.remove_logger(journal)
	check(pressed.tail_done and not pressed.capped, "its kinds are compiled in the tail")
	check_eq(proofs_in(journal.of("wait_end").slice(before), ""), "between still, bind still, last still",
		"and with the world open no wait is of rounds, the cold trial on")
	pressed.queue_free()
	root.disable_3d = false
	await process_frame

func number_in(line: String, field: String) -> int:
	return line.get_slice(" %s=" % field, 1).get_slice(" ", 0).to_int()

func worker_time(make: Callable, stamp: String) -> void:
	for readable: bool in [true, false]:
		var journal := ShaderLines.new()
		OS.add_logger(journal)
		var clock := RoundClock.new()
		clock.ran_a_frame = 30000 if readable else -1
		var timed: ShaderWarmup = cold_start(make, stamp, "", clock)
		timed.cold_rounds = true
		timed.clock_ms = func() -> int: return Engine.get_process_frames() * 10
		await frames_until(timed, func() -> bool: return timed.set_done)
		OS.remove_logger(journal)
		var waits: PackedStringArray = journal.of("wait_end")
		var wrong: PackedStringArray = []
		for line: String in waits:
			var span: int = number_in(line, "marker_ms") + number_in(line, "quiet_ms")
			if span <= 0 or number_in(line, "worker_cpu_ms") != (span * 3 if readable else -1):
				wrong.append(line)
		check(timed.set_done and not waits.is_empty() and wrong.is_empty(),
			"%s: %s" % ["three workers' time over the whole wait is three times its length" if readable else "a worker's time that cannot be read is -1", "; ".join(wrong)])
		timed.queue_free()
		await process_frame

func heavy_held(make: Callable, stamp: String, folder: String) -> void:
	var journal := ShaderLines.new()
	OS.add_logger(journal)
	var clock := RoundClock.new()
	var compiled: Dictionary[String, bool] = {}
	var cold: ShaderWarmup = cold_start(make, stamp, heavy_list(folder), clock)
	cold.cold_rounds = true
	cold.materials_compiled = func(ids: PackedStringArray) -> void:
		for id: String in ids:
			compiled[id] = true
	var heavy_bound := func() -> bool:
		return Array(journal.of("bind")).any(func(line: String) -> bool: return line.contains(" kind=" + HEAVY))
	check(await frames_until(cold, heavy_bound), "a heavy kind is bound")
	clock.still = false
	for frame: int in range(120):
		await process_frame
	check(held_still(cold, clock) and not compiled.is_empty() and not compiled.has(HEAVY),
		"a heavy kind counts as compiled only once the workers are still, though every one broke off")
	clock.still = true
	check(await frames_until(cold, func() -> bool: return compiled.has(HEAVY)), "and does then")
	OS.remove_logger(journal)
	cold.queue_free()
	await process_frame
	DirAccess.remove_absolute(heavy_list(folder))

func frames_with(count: Array[int], frames: int) -> void:
	for frame: int in range(frames):
		if RenderingServer.render_loop_enabled:
			count[0] += 1
		await process_frame

func undrawn(make: Callable, count: Array[int]) -> ShaderWarmup:
	var pass_of: ShaderWarmup = make.call()
	pass_of.hold = ShaderWarmup.Hold.BLIND
	pass_of.draws = func() -> bool: return RenderingServer.render_loop_enabled
	pass_of.draw_count = func() -> int: return count[0]
	pass_of.begin(true)
	var frames: int = 0
	while pass_of.shown == 0 and frames < 2000:
		await frames_with(count, 1)
		frames += 1
	return pass_of

func pass_undrawn(make: Callable, stamp: String, wanted: int) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var loop_before: bool = RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	var count: Array[int] = [1]
	var asked: Array[int] = [0]
	var covered: ShaderWarmup = await undrawn(make, count)
	covered.draw_hidden = func() -> bool:
		asked[0] += 1
		return false
	RenderingServer.render_loop_enabled = false
	await frames_with(count, 2)
	var shown_before: int = covered.shown
	await await_until(func() -> bool: return asked[0] > 0, 20.0, "a hidden frame asked for")
	await frames_with(count, 60)
	check(shown_before > 0 and shown_before < wanted - 1 and covered.shown == shown_before
		and covered.shown + covered.skipped + int(covered.progress()["left"]) == wanted,
		"with nothing drawn in the middle of the pass no kind is ticked off: %d of %d shown, %d left" % [covered.shown, wanted, int(covered.progress()["left"])])
	check(asked[0] > 0 and covered.holding_load() and not covered.capped and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"the pass asks for a hidden frame, holds on, gives up on nothing and writes no stamp")
	RenderingServer.render_loop_enabled = true
	var frames: int = 0
	while covered.holding_load() and frames < 2000:
		await frames_with(count, 1)
		frames += 1
	check(covered.shown + covered.skipped == wanted and int(covered.progress()["left"]) == 0, "drawn again, every kind is shown: %d" % covered.shown)
	check(ShaderWarmup.read_stamps(stamp).has("test|device"), "the stamp is written before the world is shown")
	covered.view_opening(root)
	covered.view_built(true)
	while covered.progress()["active"] and frames < 6000:
		await frames_with(count, 1)
		frames += 1
	await sealed(covered)
	check(not covered.capped and ShaderWarmup.read_stamps(stamp).has("test|device"), "and it stays")
	covered.queue_free()
	root.disable_3d = false
	RenderingServer.render_loop_enabled = loop_before
	await process_frame

func pass_hidden(make: Callable, stamp: String, wanted: int) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var loop_before: bool = RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	var count: Array[int] = [1]
	var covered: ShaderWarmup = await undrawn(make, count)
	covered.draw_hidden = func() -> bool: return true
	RenderingServer.render_loop_enabled = false
	var frames: int = 0
	while covered.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	check(covered.shown + covered.skipped == wanted and int(covered.progress()["left"]) == 0 and not covered.capped,
		"with hidden frames the pass goes on to its end behind a window that is not drawn: %d of %d" % [covered.shown, wanted])
	covered.view_opening(root)
	covered.view_built(true)
	await await_until(func() -> bool: return covered.stage == ShaderWarmup.Stage.OPEN, 20.0, "the view ready to open")
	for frame: int in range(30):
		await process_frame
	check(covered.holding_view() and root.disable_3d and not covered.capped, "the world does not open while nobody can see it")
	RenderingServer.render_loop_enabled = true
	frames = 0
	while covered.holding_view() and frames < 600:
		await frames_with(count, 1)
		frames += 1
	check(not covered.holding_view() and not root.disable_3d and frames < 10, "it opens at once when the window is back (%d frames)" % frames)
	covered.queue_free()
	root.disable_3d = false
	RenderingServer.render_loop_enabled = loop_before
	await process_frame

func view_changed(make: Callable, stamp: String) -> void:
	ShaderWarmup.remove_stamp(stamp, "test|device")
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	var small_atlas: bool = root.positional_shadow_atlas_16_bits
	var changing: ShaderWarmup = make.call()
	changing.begin(true)
	root.positional_shadow_atlas_16_bits = not small_atlas
	await run_through(changing)
	root.positional_shadow_atlas_16_bits = small_atlas
	check(changing.done() and not ShaderWarmup.read_stamps(stamp).has("test|device"),
		"view settings changed during a pass: it writes no stamp that calls the next start warm")
	changing.queue_free()
	var next: ShaderWarmup = make.call()
	next.begin(true)
	await verdict(next)
	check(not next.warm_start and next.holding_load(), "so the next start is cold")
	await run_through(next)
	check(ShaderWarmup.read_stamps(stamp).has("test|device"), "and its own stamp is written")
	next.queue_free()
	var edges: Viewport.ScreenSpaceAA = root.screen_space_aa
	var debanding: bool = root.use_debanding
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if edges != Viewport.SCREEN_SPACE_AA_FXAA else Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_debanding = not debanding
	var last: ShaderWarmup = make.call()
	last.begin(true)
	await verdict(last)
	check(last.warm_start and not last.holding_load(),
		"and the start after that is warm again, though the anti-aliasing was changed in between")
	await run_through(last)
	last.queue_free()
	root.screen_space_aa = edges
	root.use_debanding = debanding

func fade_steps(stage: Node, shown_frames: Dictionary[Node, int], faded: float) -> Array[String]:
	var wrong: Array[String] = []
	if stage == null:
		return wrong
	for found: Node in stage.find_children("*", "GeometryInstance3D", true, false):
		var piece := found as GeometryInstance3D
		if not piece.has_meta(&"warm_kind"):
			continue
		var frame: int = shown_frames.get(piece, 0)
		if piece.visible:
			frame += 1
			shown_frames[piece] = frame
		var kind: Dictionary = piece.get_meta(&"warm_kind")
		if not is_equal_approx(piece.transparency, faded if frame <= 1 else 0.0):
			wrong.append("%s at shown frame %d: %.2f" % [ShaderWarmup.kind_id(kind), frame, piece.transparency])
	return wrong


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
		check(ResourceLoader.exists("%s/%s.gdshader" % [FOLDER, shader]), "the set's shader %s is a shipped file" % shader)
		for format: int in formats.slice(0, 3):
			lines.append(JSON.stringify({"m": "%s/%s.gdshader" % [FOLDER, shader], "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	for format: int in formats:
		lines.append(JSON.stringify({"m": plain, "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": (format & Mesh.ARRAY_FORMAT_BONES) != 0}))
	lines.append(JSON.stringify({"m": "node:Label3D|1|0|1|0|0|0|0|3", "f": 0, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	lines.append(JSON.stringify({"m": "res://no/such.gdshader", "f": formats[0], "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string("{\"kinds\": [%s]}" % ",".join(lines))
	file.close()
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = list
	saves_quickly(warmup, folder)
	root.add_child(warmup)
	check(not warmup.holding_load() and not warmup.progress()["active"], "before it begins nothing is held")
	var journal := GameLog.made(folder)
	OS.add_logger(journal)
	var land_path := FOLDER + "/land.gdshader"
	ShaderWarmup.report_shader("apply_bind", "kind=" + land_path, land_path)
	warmup.begin(true)
	# The shipped, their twins (the see-through plain ones, the palette's faded), less the one that cannot be made.
	var wanted: int = lines.size() + formats.size() + 3
	check(warmup.total == wanted and warmup.holding_load() and warmup.progress()["active"] and int(warmup.progress()["left"]) == wanted,
		"the set is the shipped kinds and the twins made of them (%d of %d), and the load is held" % [warmup.total, wanted])
	var most_in_frame: int = 0
	var frames: int = 0
	var seen: int = 0
	var faded: float = WarmMaterials.FADED if RenderPath.method() == "forward_plus" else 0.0
	var shown_frames: Dictionary[Node, int] = {}
	var fade_wrong: Array[String] = []
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		most_in_frame = maxi(most_in_frame, warmup.shown - seen)
		seen = warmup.shown
		fade_wrong.append_array(fade_steps(warmup.get_node_or_null("WarmStage"), shown_frames, faded))
	var twice: int = shown_frames.values().filter(func(count: int) -> bool: return count >= 2).size()
	check(fade_wrong.is_empty() and twice > 0,
		"every piece is faded from its binding through its first shown frame and opaque from its second (%d seen twice): %s" % [twice, fade_wrong])
	OS.remove_logger(journal)
	IoQueue.settle(journal.path)
	var log_text := FileAccess.get_file_as_string(journal.path)
	var first_bind := -1
	var first_show := -1
	var missing_skipped := false
	var missing_shown := false
	var lines_logged := log_text.split("\n")
	for index: int in lines_logged.size():
		var entry := lines_logged[index]
		if entry.contains("kind=%s/terrain_floor.gdshader#%d#" % [FOLDER, formats[0]]):
			if entry.contains("SHADER phase=bind "):
				first_bind = index
			if entry.contains("SHADER phase=show "):
				first_show = index
		if entry.contains("kind=res://no/such.gdshader#"):
			missing_skipped = missing_skipped or entry.contains("SHADER phase=skipped ")
			missing_shown = missing_shown or entry.contains("SHADER phase=show ")
	check(log_text.contains("SHADER phase=start ") and log_text.contains("renderer=") and log_text.contains("choices=")
		and log_text.contains("texture_mb=") and log_text.contains("buffer_mb=") and log_text.contains("video_mb=")
		and log_text.contains("model_textures=") and log_text.contains("character_textures=") and log_text.contains("atlas=")
		and log_text.contains("rss_mb=") and log_text.contains("available_mb="), "The shader log records settings and memory")
	var counted: Array = TypedRead.arr(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed("res://data/render/shader_inputs.json")),
		RenderPath.method()), FOLDER + "/terrain_floor.gdshader")
	var land_inputs := "tex_declared=%d tex_used=%d" % counted if counted.size() == 2 else "no counted inputs"
	check(first_bind >= 0 and lines_logged[first_bind].contains(land_inputs),
		"The terrain bind reports texture inputs for this renderer")
	var expected := TypedRead.int_of({"forward_plus": 14, "mobile": 14, "gl_compatibility": 13}, RenderPath.method())
	check(log_text.contains("kind=%s tex_declared=%d tex_used=%d" % [land_path, expected, expected]),
		"The land's texture count follows the renderer")
	check(log_text.contains(" proof=still rounds=1 worker_cpu_ms="), "A wait's line says its proof, its rounds and the workers' time")
	check(first_bind >= 0 and first_show > first_bind and log_text.contains("SHADER phase=pass_end ")
		and missing_skipped and not missing_shown,
		"The log distinguishes shader variants requested, skipped and shown in order")
	DirAccess.remove_absolute(journal.path)
	check(warmup.set_done and frames < 2000, "the set that holds the load ends (%d frames)" % frames)
	check(warmup.shown == wanted - 1 and warmup.skipped == 1 and int(warmup.progress()["left"]) == 0,
		"the load is let go with every kind shown, the twins too: %d shown, %d left, the one that cannot be made counted (%d)" % [
		warmup.shown, int(warmup.progress()["left"]), warmup.skipped])
	check(most_in_frame <= ShaderWarmup.STEP_MOST and frames >= 6,
		"spread over frames: at most %d kinds in one (%d)" % [ShaderWarmup.STEP_MOST, most_in_frame])
	# A warning only on a big drop (the user, 2026-10-21): the frame's own script over twice SCRIPT_MS.
	if warmup.worst_script_usec / 1000.0 > 2.0 * SCRIPT_MS:
		print("WARNING: a warm-up frame's own script took %.1f ms, over twice %.0f ms" % [warmup.worst_script_usec / 1000.0, SCRIPT_MS])
	check(warmup.progress()["active"] and not warmup.holding_load(), "it stays up for the view, holding the load no longer")
	warmup.cold = false
	warmup.view_opening(root)
	check(warmup.holding_view() and root.disable_3d, "a start not proven warm by its stamp holds its first view, whatever the set's time said")
	warmup.view_built(true)
	frames = 0
	var tail_seen: bool = false
	while warmup.progress()["active"] and frames < 2000:
		await process_frame
		frames += 1
		tail_seen = tail_seen or warmup.tail
	check(not tail_seen and not warmup.tail_done and warmup.tail_kinds == 0, "a cold start has nothing left for after the view")
	check(not warmup.progress()["active"] and warmup.stage == ShaderWarmup.Stage.OFF and warmup.get_node_or_null("WarmView") == null
		and warmup.get_node_or_null("WarmStage") == null and warmup.summary().contains("the set paced:")
		and int(warmup.pace["set"]["batches"]) > 0,
		"and the pass is over, its view gone: %s" % warmup.summary())
	# Cold or warm (ShaderWarmup.cold_by()): no stamp for this device is cold; with one, the shader cache's growth
	# decides, and an unreadable cache says nothing. The time a pipeline took is no verdict (FIX.821).
	check(ShaderWarmup.cold_by(false, 100, 100) and ShaderWarmup.cold_by(true, 100, 101) and not ShaderWarmup.cold_by(true, 100, 100)
		and not ShaderWarmup.cold_by(true, -1, -1) and ShaderWarmup.cold_by(false, -1, -1),
		"a set is cold with no stamp or where the shader cache grew, warm otherwise")
	await warm_stamp(list, folder, wanted)
	await clock_through()
	await clock_accounts()
	warmup.queue_free()
	await modes(list)

## A warm-up over the made-up set at `list`, in the tree, not begun.
func made(list: String) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = list
	saves_quickly(warmup, list.get_base_dir())
	root.add_child(warmup)
	return warmup

func saves_quickly(warmup: ShaderWarmup, folder: String) -> void:
	var cache: String = folder + "/pipelines.made.cache"
	warmup.pipeline_cache_file = cache
	warmup.seal.trigger = func() -> void: queued_write(cache, 16, 0)
	warmup.seal.in_flight_ms = 0
	warmup.seal.settle_ms = 0
	warmup.seal.drain_ms = 0

## Runs a pass begun until it holds the load no longer: the frames it took.
func through(warmup: ShaderWarmup) -> int:
	var frames: int = 0
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
	return frames

## The modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"), each over the made-up set.
func modes(list: String) -> void:
	var cold: ShaderWarmup = made(list)
	var none: ShaderWarmup = made(list)
	none.hold = ShaderWarmup.Hold.NONE
	var held: ShaderWarmup = made(list)
	var early: ShaderWarmup = made(list)
	early.free_early = true
	for warmup: ShaderWarmup in [cold, none, held, early]:
		warmup.begin(true)
	for warmup: ShaderWarmup in [cold, none, held, early]:
		await through(warmup)
	var frames: int = 0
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
	frames = 0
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
	var after: int = 0
	while hidden.stage != ShaderWarmup.Stage.OFF and after < 2000:
		await process_frame
		after += 1
	check(hidden.stage == ShaderWarmup.Stage.OFF and hidden.summary().contains("let in over 8 steps") and hidden.summary().contains("hold=hidden"),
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
	var faded: float = WarmMaterials.FADED if RenderPath.method() == "forward_plus" else 0.0
	var plain_frames: Dictionary[Node, int] = {}
	var plain_wrong: Array[String] = []
	frames = 0
	while plain.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		views += int(plain.get_node_or_null("WarmView") != null)
		plain_wrong.append_array(fade_steps(plain.get_node_or_null("WarmStage"), plain_frames, faded))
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
	var plain_twice: int = plain_frames.values().filter(func(count: int) -> bool: return count >= 2).size()
	check(plain_wrong.is_empty() and plain_twice > 0,
		"a plain kind is faded on its first shown frame and opaque on its second before it hides (%d seen twice): %s" % [plain_twice, plain_wrong])
	plain.cold = true
	plain.view_opening(root)
	check(not plain.holding_view() and not root.disable_3d and other.cull_mask == 0xFFFFF & ~8, "and the view after it is not held")
	for index: int in range(8):
		await process_frame
	check(plain.stage == ShaderWarmup.Stage.OFF and plain.summary().contains("pass=plain"), "the plain pass is over: %s" % plain.summary())
	plain.chunk_mb = 128.0
	plain.raise_chunk()
	check(float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)) == PipelineCacheSeal.NEVER_MB,
		"once the world has been shown the start's chunk is not raised again: it stays out of reach")
	PipelineCacheSeal.set_chunk(float(project_chunk))
	var flagged: ShaderWarmup = made(list)
	flagged.chunk_mb = 128.0
	flagged.raise_chunk()
	var raised: float = float(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING))
	flagged.restore_chunk()
	flagged.release_chunk()
	check(is_equal_approx(raised, 128.0) and ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING) == project_chunk,
		"--pipeline-cache-chunk: the chunk is the flag's for the start and the project's own (%s) is put back on leaving" % str(project_chunk))
	flagged.queue_free()
	plain.queue_free()
	camera.queue_free()
	other.queue_free()
	await process_frame

func record() -> void:
	var folder: String = "user://shader_warmup_smoke-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = folder + "/shipped.json"
	warmup.walk_path = folder + "/walk.json"
	warmup.read_kinds()
	var known: Dictionary = warmup.kinds[0]
	check(not warmup.note(known) and warmup.unheld == 0, "a kind the shipped list has is not counted")
	var made_up: Dictionary = {"m": "res://made/up.gdshader", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	check(warmup.note(made_up) and not warmup.note(made_up) and warmup.unheld == 1, "a kind it lacks is counted once")
	check(not warmup.note({"m": ShaderWarmup.CODE + "12345", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
		and warmup.unheld == 1, "a shader made in code is not counted")
	warmup.save_walk()
	check(warmup.met.is_empty() and not FileAccess.file_exists(warmup.walk_path), "and nothing is written")
	var walk := ShaderWarmup.new()
	walk.record_all = true
	walk.shipped_path = ""
	walk.walk_path = warmup.walk_path
	walk.read_kinds()
	walk.note(made_up)
	walk.note({"m": ShaderWarmup.CODE + "12345", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
	walk.save_walk()
	IoQueue.flush_shared()
	check(walk.unheld == 0 and ShaderWarmup.read_file(walk.walk_path).size() == 2, "a --warm-record run writes every kind met to the walk's file")
	warmup.free()
	walk.free()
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
	warmup.record_all = true
	warmup.walk_path = ""
	app.initial_reference = "local:117089"
	app.startup.log_path = ""
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	check(warmup.begun, "the pass begins with the load")
	var held: int = 0
	while app.loading:
		await process_frame
		held += int(app.startup.view_held)
	if app.catalogue == null:
		push_error("shader_warmup_smoke: the map did not load: " + app.contexts.ui.notice())
		failed = true
		return
	app.window.budget.log_path = ""
	check(warmup.set_done and warmup.shown > 0, "the load waited for the pass (%d frames held): %d of %d kinds shown, %d not made" % [
		held, warmup.shown, warmup.total, warmup.skipped])
	var old: Dictionary = app.lighting.warm_progress()
	check(not MapLighting.warm_wanted() and not bool(old["warmed"]) and not bool(old["active"])
		and app.lighting.get_node_or_null("WarmUp") == null, "and MapLighting's own pass did not run beside it")
	await settle_scene()
	var waited: int = 0
	while warmup.progress()["active"] and waited < 3000:
		await process_frame
		waited += 1
	check(not warmup.progress()["active"] and not root.disable_3d, "the pass is over and the view shown: %s" % warmup.summary())
	var unknown_before: int = warmup.met.size()
	var asked_before: int = CompileWait.pipelines_asked()
	var draw_before: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	await visit(space_holding(app.catalogue.layout, BREE_ROOM), 10, 24)
	await visit(space_holding(app.catalogue.layout, MORIA_ROOM), 10, 24)
	await settle_scene()
	var unknown: Array[Dictionary] = warmup.met.slice(unknown_before)
	for kind: Dictionary in warmup.met:
		print("  a kind the shipped list lacks: %s" % ShaderWarmup.kind_id(kind).left(160))
	if warmup.met.size() > UNKNOWN_MOST:
		print("WARNING: the start and the walks into Bree and Moria's gate meet %d kinds the shipped list lacks, more than %d (%d of them in the walks): run tools/warm_kinds.sh --walk" % [
			warmup.met.size(), UNKNOWN_MOST, unknown.size()])
	var asked: int = CompileWait.pipelines_asked() - asked_before
	var at_draw: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - draw_before
	check(at_draw == 0 and asked <= ASKED_MOST, "after the pass the walks ask for no pipeline at a draw (%d) and for at most %d in all (%d)" % [
		at_draw, ASKED_MOST, asked])

func settle_scene() -> void:
	var quiet: int = 0
	var frames: int = 0
	while frames < 3000 and quiet < 30:
		await process_frame
		frames += 1
		var busy: bool = not app.window.settled() or app.window.surround.building or app.window.horizon.building \
			or app.world_terrain.progress().y > 0
		quiet = 0 if busy else quiet + 1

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
				for target: String in catalogue.room_table.leads(app.body_view.body_room, direction):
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
			for target: String in catalogue.room_table.leads(here, direction):
				if came.has(target) or MapPresentation.is_deathtrap(catalogue, target) or layout.frame_of(target) != MapLayout.WORLD \
						or layout.space_of(target) == space:
					continue
				var back: bool = false
				for way: String in DIRECTIONS:
					back = back or here in catalogue.room_table.leads(target, way)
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
