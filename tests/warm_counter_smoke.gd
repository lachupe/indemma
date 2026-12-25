# tier: fast
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
const SurfaceRises = preload("res://tools/lib/surface_rises.gd")
var fixture: String = ""
const LONG_MS: float = 40.0
const SHORT_MS: float = 10.0

var failed: bool = false


class PlantedRise extends WarmPlayCount:
	func read() -> Dictionary[String, int]:
		return {"draw": 1, "surface": 0, "canvas": 0}


class StillClock extends WorkerClock:
	func readable() -> bool:
		return true

	func working() -> bool:
		return false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	fixture = test_path("warm_counter_fixture")
	var budget := FrameBudget.new()
	var shared_before: FrameBudget = FrameBudget.shared()
	if shared_before != null:
		shared_before.unshare()
	budget.share()
	the_first_view_starts_the_counter()
	a_skipped_warm_up_is_counted_too()
	each_frame_reads_the_counter()
	draw_after_the_start(budget)
	surface_inside_and_after_the_warm_up(budget)
	canvas_counted_not_red()
	surface_rises_by_cause()
	surface_rises_read_apart()
	a_quiet_kind_is_told()
	the_walk_waits_for_the_start()
	only_what_is_seen_is_reached()
	a_piece_standing_at_the_start_is_not_credited()
	still_time_restarts_with_the_mark()
	other_rises_are_told()
	budget.unshare()
	if shared_before != null:
		shared_before.share()
	canvas_list_covers_the_catalogue()
	canvas_list_on_a_tree()
	every_rise_is_catalogued()
	sticky_views()
	print("warm_counter_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func started() -> ShaderWarmup:
	var warm := ShaderWarmup.new()
	warm.play.start()
	return warm


func the_first_view_starts_the_counter() -> void:
	var warm := ShaderWarmup.new()
	check(not warm.play.running, "the counter does not run before the first view")
	warm.stage = ShaderWarmup.Stage.AWAIT_VIEW
	warm.view_opening(null)
	check(warm.play.running, "the first view shown starts the counter")
	warm.free()


func a_skipped_warm_up_is_counted_too() -> void:
	var skipped := ShaderWarmup.new()
	skipped.view_opening(null, true)
	check(skipped.play.running, "with the warm-up skipped the first view still starts the counter on a RenderingDevice")
	check_eq(skipped.count_play(rise(0, 2, 0), LONG_MS).size(), 1, "what a skipped warm-up left to play counts as compiled in play")
	skipped.free()
	var bare := ShaderWarmup.new()
	bare.view_opening(null, false)
	check(not bare.play.running, "without a RenderingDevice nothing is counted, so the tour says unmeasured")
	bare.free()
	var held := ShaderWarmup.new()
	held.begun = true
	held.stage = ShaderWarmup.Stage.KICK
	held.view_opening(null, true)
	check(not held.play.running, "a warm-up still in its pass starts the counter only when it lets the view go")
	held.free()


func each_frame_reads_the_counter() -> void:
	var warm := ShaderWarmup.new()
	warm.play = PlantedRise.new()
	warm.play.start()
	warm.process_frame_work(0.0)
	check_eq(warm.play.counts["draw"], 1, "the warm-up's frame reads the running counter and counts its rise")
	warm.free()


func rise(draw: int, surface: int, canvas: int) -> Dictionary[String, int]:
	return {"draw": draw, "surface": surface, "canvas": canvas}


func draw_after_the_start(budget: FrameBudget) -> void:
	var warm := started()
	warm.stage = ShaderWarmup.Stage.PUMP
	var lines: PackedStringArray = warm.count_play(rise(1, 0, 0), LONG_MS)
	check(lines.size() == 1 and lines[0].contains("DRAW") and lines[0].contains("freeze"),
		"a DRAW compile after the start is logged as a freeze in a long frame, even while the warm-up runs: %s" % [lines])
	warm.stage = ShaderWarmup.Stage.OFF
	lines = warm.count_play(rise(2, 0, 0), SHORT_MS)
	check(lines.size() == 1 and lines[0].contains("warn"), "a DRAW compile in a short frame is logged as a warn: %s" % [lines])
	check_eq(warm.play.counts["draw"], 3, "every DRAW compile after the start is counted")
	check_eq(warm.play.counts["draw_long"], 1, "only those of a long frame count as long")
	check_eq(budget.tallies.get(&"play_draw", -1), 3, "the DRAW count is tallied for the frame budget")
	check(warm.play.words().contains("draw=3 draw_long=1"), "the tour's words carry the DRAW counts: %s" % warm.play.words())
	warm.free()


func surface_inside_and_after_the_warm_up(budget: FrameBudget) -> void:
	var warm := started()
	warm.stage = ShaderWarmup.Stage.PUMP
	check(warm.count_play(rise(0, 4, 0), LONG_MS).is_empty() and warm.play.counts["surface"] == 0,
		"a SURFACE rise while the warm-up runs is its own, not counted")
	warm.stage = ShaderWarmup.Stage.OFF
	var lines: PackedStringArray = warm.count_play(rise(0, 4, 0), LONG_MS)
	check(lines.size() == 1 and lines[0].contains("SURFACE") and lines[0].contains("freeze"),
		"a SURFACE rise after the warm-up is logged as a freeze in a long frame: %s" % [lines])
	lines = warm.count_play(rise(0, 1, 0), SHORT_MS)
	check(lines.size() == 1 and lines[0].contains("warn"), "a SURFACE rise after the warm-up in a short frame is a warn: %s" % [lines])
	check_eq(warm.play.counts["surface_long"], 4, "only the long frame's SURFACE compiles count as long")
	check_eq(budget.tallies.get(&"play_surface", -1), 5, "the SURFACE count is tallied for the frame budget")
	warm.free()


func plain(cull: BaseMaterial3D.CullMode, shading: BaseMaterial3D.ShadingMode) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.cull_mode = cull
	material.shading_mode = shading
	return material


func boxed(material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.material_override = material
	return piece


func surface_rises_by_cause() -> void:
	var warm := started()
	var stage := Node3D.new()
	root.add_child(stage)
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_BACK, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	var rises := SurfaceRises.new()
	rises.begin(root, warm, "smoke")
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_FRONT, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	rises.before_draw()
	warm.count_play(rise(0, 2, 0), SHORT_MS)
	rises.before_draw()
	check(rises.frames["added"] == 1 and rises.frames["with_new"] == 1 and rises.frames["late"] == 0,
		"a rise in the frame a piece came complete with an unheld kind is one the guard can hold: %s" % rises.words())
	check_eq(warm.unheld, 1, "its kind is told by the owner of drawn but not held")
	var empty := MeshInstance3D.new()
	stage.add_child(empty)
	rises.before_draw()
	empty.mesh = BoxMesh.new()
	empty.material_override = plain(BaseMaterial3D.CULL_DISABLED, BaseMaterial3D.SHADING_MODE_UNSHADED)
	rises.before_draw()
	warm.count_play(rise(0, 1, 0), LONG_MS)
	rises.before_draw()
	check(rises.frames["late"] == 1 and rises.frames["without_new"] == 1,
		"a rise by a piece given its mesh after it was added is late, in a frame with no new piece: %s" % rises.words())
	check_eq(warm.unheld, 2, "the late kind is told once, the one standing before the walk never")
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_BACK, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	rises.before_draw()
	warm.count_play(rise(0, 1, 0), SHORT_MS)
	rises.before_draw()
	check(rises.frames["other"] == 1 and rises.frames["with_new"] == 2,
		"a rise beside a new piece of a known kind is not laid on that piece: %s" % rises.words())
	rises.end()
	stage.free()
	warm.free()


func surface_rises_read_apart() -> void:
	var warm := started()
	var stage := Node3D.new()
	root.add_child(stage)
	var empty := MeshInstance3D.new()
	stage.add_child(empty)
	var now: Array[int] = [1000000]
	var rises := SurfaceRises.new()
	rises.clock_usec = func() -> int: return now[0]
	rises.begin(root, warm, "smoke")
	rises.before_draw()
	now[0] = 1010000
	rises.frame_began()
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_FRONT, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	rises.before_draw()
	empty.mesh = BoxMesh.new()
	empty.material_override = plain(BaseMaterial3D.CULL_DISABLED, BaseMaterial3D.SHADING_MODE_UNSHADED)
	warm.count_play(rise(0, 2, 0), LONG_MS)
	now[0] = 1050000
	rises.frame_began()
	rises.before_draw()
	check(rises.frames["both"] == 1 and rises.frames["late"] == 0 and rises.frames["added"] == 0,
		"a rise with an added and a late kind is laid on both, not on the late one alone: %s" % rises.words())
	check(rises.line.contains("cause=both") and rises.line.contains("late_kinds=1 added_kinds=1"), "its line counts both: %s" % rises.line)
	check(rises.line.contains("after_look=0") and rises.line.contains("frame_ms=40.0") and rises.line.contains("frame=%d " % Engine.get_frames_drawn()),
		"a rise after a frame without a look can be judged by its frame's milliseconds: %s" % rises.line)
	warm.count_play(rise(0, 1, 0), LONG_MS)
	now[0] = 1110000
	rises.frame_began()
	rises.before_draw()
	check(rises.line.contains("cause=other") and rises.line.contains("after_look=1") and rises.line.contains("frame_ms=60.0"),
		"the frame that held the look says so, its length is not a compile's alone: %s" % rises.line)
	rises.before_draw()
	check(rises.line.is_empty(), "a frame with no rise and no unforeseen kind prints nothing")
	warm.count_play(rise(0, 1, 0), LONG_MS)
	rises.before_draw()
	check(rises.line.contains("after_look=0"), "a frame after one without a look can be judged again: %s" % rises.line)
	rises.end()
	stage.free()
	warm.free()


func a_quiet_kind_is_told() -> void:
	var warm := started()
	var stage := Node3D.new()
	root.add_child(stage)
	var asked: Array[int] = [0]
	var rises := SurfaceRises.new()
	rises.mesh_asked = func() -> int: return asked[0]
	rises.begin(root, warm, "smoke")
	rises.before_draw()
	warm.count_play(rise(0, 1, 0), LONG_MS)
	rises.before_draw()
	check(rises.line.contains("after_look=1"), "the walk's first frame held the first look over the tree: %s" % rises.line)
	asked[0] = 3
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_FRONT, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	rises.before_draw()
	rises.before_draw()
	check(rises.frames["quiet"] == 1 and rises.frames["added"] == 0 and rises.frames["with_new"] == 0,
		"an unforeseen kind that came without a SURFACE rise is counted as quiet, not as a rise: %s" % rises.words())
	check(rises.line.begins_with("SURFACE_QUIET") and rises.line.contains("mesh=3") and rises.line.contains("added_kinds=1"),
		"its line names it beside the pipelines asked for by the mesh: %s" % rises.line)
	check(rises.words().contains("rise_mesh=3"), "the tour's words carry the MESH rise: %s" % rises.words())
	check_eq(warm.unheld, 0, "whether a quiet kind was drawn but not held stays the warm-up's own finding")
	stage.add_child(boxed(plain(BaseMaterial3D.CULL_FRONT, BaseMaterial3D.SHADING_MODE_UNSHADED)))
	rises.before_draw()
	rises.before_draw()
	check(rises.frames["quiet"] == 1 and rises.line.is_empty(), "a second piece of the same kind is not told again")
	rises.end()
	stage.free()
	warm.free()


func the_walk_waits_for_the_start() -> void:
	var warm := ShaderWarmup.new()
	check(SurfaceRises.waiting_for(warm, false).is_empty(), "a warm-up that is skipped or never begins holds no tour")
	check(not SurfaceRises.waiting_for(warm, true).is_empty(), "a start that has not settled holds the walk")
	warm.stage = ShaderWarmup.Stage.PUMP
	check(not SurfaceRises.waiting_for(warm, false).is_empty(), "a running warm-up holds the walk")
	warm.stage = ShaderWarmup.Stage.OFF
	warm.seal.step = PipelineCacheSeal.Step.WAIT
	check(not SurfaceRises.waiting_for(warm, false).is_empty(), "the pipeline cache's save after the pass holds the walk")
	warm.seal.step = PipelineCacheSeal.Step.SEALED
	check(SurfaceRises.waiting_for(warm, false).is_empty(), "with all of it over the walk begins")
	warm.begun = true
	warm.shown = 5
	warm.total = 7
	warm.capped = true
	check(SurfaceRises.start_words(warm, 0).contains("kinds=5/7") and SurfaceRises.start_words(warm, 0).contains("capped=1"),
		"the start line shows a pass that gave up: %s" % SurfaceRises.start_words(warm, 0))
	warm.free()


func reached_by(rises: SurfaceRises, warm: ShaderWarmup, piece: GeometryInstance3D) -> int:
	for kind: Dictionary in warm.kinds_of(piece):
		rises.held[ShaderWarmup.kind_id(kind)] = true
	rises.reached.clear()
	rises.reach_standing()
	return rises.reached.size()


func only_what_is_seen_is_reached() -> void:
	var warm := started()
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	var rises := SurfaceRises.new()
	rises.begin(root, warm, "smoke")
	var piece := boxed(plain(BaseMaterial3D.CULL_BACK, BaseMaterial3D.SHADING_MODE_UNSHADED))
	stage.add_child(piece)
	piece.position = Vector3(0.0, 0.0, -5.0)
	check(reached_by(rises, warm, piece) > 0, "a piece in the camera's view with a mesh is credited")
	piece.visible = false
	check_eq(reached_by(rises, warm, piece), 0, "a hidden piece is not credited")
	piece.visible = true
	piece.position = Vector3(0.0, 0.0, 5.0)
	check_eq(reached_by(rises, warm, piece), 0, "a piece behind the camera is not credited")
	piece.position = Vector3(0.0, 0.0, -5.0)
	piece.transparency = 1.0
	check_eq(reached_by(rises, warm, piece), 0, "a fully transparent piece is not credited")
	piece.transparency = 0.0
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh = BoxMesh.new()
	batch.multimesh.instance_count = 2
	batch.multimesh.visible_instance_count = 0
	batch.material_override = plain(BaseMaterial3D.CULL_FRONT, BaseMaterial3D.SHADING_MODE_UNSHADED)
	stage.add_child(batch)
	batch.position = Vector3(0.0, 0.0, -5.0)
	piece.visible = false
	check_eq(reached_by(rises, warm, batch), 0, "a batch with no instance shown is not credited")
	batch.multimesh.visible_instance_count = -1
	check(reached_by(rises, warm, batch) > 0, "a batch with instances shown in view is credited")
	piece.visible = true
	batch.visible = false
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	check_eq(reached_by(rises, warm, piece), 0, "a piece that only casts shadows is not credited")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	camera.cull_mask = 2
	piece.layers = 1
	check_eq(reached_by(rises, warm, piece), 0, "a piece on a layer the camera does not draw is not credited")
	camera.cull_mask = 1
	piece.visibility_range_end = 2.0
	check_eq(reached_by(rises, warm, piece), 0, "a piece beyond its own visibility range is not credited")
	piece.visibility_range_end = 0.0
	check(reached_by(rises, warm, piece) > 0, "and credited again with the range lifted")
	rises.end()
	stage.free()
	warm.free()


func a_piece_standing_at_the_start_is_not_credited() -> void:
	var warm := started()
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	var piece := boxed(plain(BaseMaterial3D.CULL_BACK, BaseMaterial3D.SHADING_MODE_UNSHADED))
	stage.add_child(piece)
	piece.position = Vector3(0.0, 0.0, -5.0)
	for kind: Dictionary in warm.kinds_of(piece):
		warm.known[ShaderWarmup.kind_id(kind)] = true
	check(not warm.known.is_empty(), "the standing piece has a kind the warm-up holds")
	var rises := SurfaceRises.new()
	rises.begin(root, warm, "smoke")
	check(rises.reached.is_empty() and not rises.held.is_empty(), "a piece standing in view at the start is held and credits nothing")
	rises.reach_standing()
	check(not rises.reached.is_empty(), "it is credited when a leg looks at it later")
	rises.end()
	stage.free()
	warm.free()


func still_time_restarts_with_the_mark() -> void:
	var warm := ShaderWarmup.new()
	warm.stage = ShaderWarmup.Stage.OFF
	var rises := SurfaceRises.new()
	rises.clock = StillClock.new()
	check(not rises.hung(warm, true, 1000), "a first look starts the time still")
	check(not rises.hung(warm, true, 2000) and rises.stall.still_ms == 1000, "an unchanged start is still for as long as it stands")
	warm.shown = 3
	rises.hung(warm, true, 3000)
	check_eq(rises.stall.still_ms, 0, "a kind warmed restarts the time")
	rises.hung(warm, false, 4000)
	check_eq(rises.stall.still_ms, 0, "a start that settled restarts the time")
	var late: bool = false
	for second: int in range(5, 5 + CompileStall.MOST_MS / 1000 + 2):
		late = late or rises.hung(warm, false, second * 1000)
	check(late, "nothing at work and nothing moved is a hang by the one stall rule")
	warm.free()


func other_rises_are_told() -> void:
	var warm := started()
	var asked: Array[int] = [0]
	var special: Array[int] = [0]
	var rises := SurfaceRises.new()
	rises.mesh_asked = func() -> int: return asked[0]
	rises.special_asked = func() -> int: return special[0]
	rises.place = func() -> String: return "p_test"
	rises.begin(root, warm, "smoke")
	rises.before_draw()
	asked[0] = 2
	special[0] = 4
	warm.count_play(rise(0, 0, 3), SHORT_MS)
	rises.before_draw()
	check_eq(rises.others.get("p_test", Vector3i.ZERO), Vector3i(2, 3, 4), "mesh, canvas and specialization rises are added up by place")
	check(rises.words().contains("rise_canvas=3") and rises.words().contains("rise_specialization=4"),
		"the tour's words carry the canvas and specialization rises: %s" % rises.words())
	rises.end()
	warm.free()


func canvas_counted_not_red() -> void:
	var warm := started()
	check(warm.count_play(rise(0, 0, 2), LONG_MS).is_empty(), "a CANVAS compile is not red")
	check_eq(warm.play.counts["canvas"], 2, "a CANVAS compile is counted")
	check(warm.count_play(rise(0, 0, 0), LONG_MS).is_empty(), "no rise, no line")
	warm.free()


func every_rise_is_catalogued() -> void:
	var warm := started()
	warm.place = func() -> String: return "96690"
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.material_override = StandardMaterial3D.new()
	root.add_child(warm)
	root.add_child(piece)
	var id: String = ShaderWarmup.kind_id(warm.kinds_of(piece)[0])
	warm.count_play({"specialization": 3}, SHORT_MS)
	check(warm.play_line.begins_with("SHADER phase=play_compile ") and warm.play_line.contains(" room=96690 ")
		and warm.play_line.contains(" specialization=3 ") and warm.play_line.contains(" arrived=1 ")
		and warm.play_line.contains(id + "[new="), "a rise of any source is logged with its room and the arrived kinds: %s" % warm.play_line)
	warm.count_play(rise(0, 0, 0), SHORT_MS)
	check(warm.play_line.is_empty(), "a frame with no rise logs nothing")
	warm.stage = ShaderWarmup.Stage.KICK
	warm.count_play(rise(0, 2, 0), SHORT_MS)
	check(warm.play_line.is_empty(), "the warm-up's own compiles are not in the catalogue")
	warm.stage = ShaderWarmup.Stage.STEP
	warm.count_play({"specialization": 1}, SHORT_MS)
	check(warm.play_line.is_empty(), "a held view the player does not see yet logs no rise")
	warm.stage = ShaderWarmup.Stage.CLOSE
	warm.count_play({"specialization": 1}, SHORT_MS)
	check(warm.play_line.contains(" specialization=1 "), "a rise while the player sees the world and the warm-up only closes is logged")
	check_eq(warm.count_play(rise(0, 2, 0), SHORT_MS).size(), 1, "a SURFACE compile with the world in view is red")
	piece.free()
	warm.free()


func canvas_files(under: String) -> Array[String]:
	var found: Array[String] = []
	for path: String in ShaderCatalogue.files(under):
		var shader := load(path) as Shader
		if shader != null and shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			found.append(path)
	return found


func uncovered(first: WarmFirst, under: String) -> Array[String]:
	var drawn: Array[String] = first.shaders()
	var left: Array[String] = []
	for path: String in canvas_files(under):
		if not drawn.has(path):
			left.append(path)
	return left


func canvas_list_covers_the_catalogue() -> void:
	var first := WarmFirst.build(false)
	check(uncovered(first, ShaderCatalogue.UNDER).is_empty(),
		"every canvas_item shader under %s is drawn by the canvas warm: %s" % [ShaderCatalogue.UNDER, uncovered(first, ShaderCatalogue.UNDER)])
	for item: CanvasItem in first.items:
		var parent: Node = item.get_parent()
		check(parent == first and not parent is CanvasItem, "a canvas warm item draws in the root canvas, under the loading panel")
	first.free()


func canvas_list_on_a_tree() -> void:
	var deep: String = fixture.path_join("new_folder")
	DirAccess.make_dir_recursive_absolute(deep)
	var plant: String = deep.path_join("plant_canvas.gdshader")
	var file := FileAccess.open(plant, FileAccess.WRITE)
	file.store_string("shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0); }\n")
	file.close()
	var first := WarmFirst.build(false, fixture)
	var planted: Array[String] = [plant]
	check(first.shaders() == planted, "a canvas_item shader in a new folder is drawn by the canvas warm: %s" % [first.shaders()])
	check(Census.new().shader_files_unwarmed(fixture).is_empty(), "the census asks no owner to say how a canvas shader is warmed")
	var item: CanvasItem = first.items[0]
	first.items.clear()
	check(uncovered(first, fixture) == planted, "a canvas list that leaves a shader out is caught: %s" % [uncovered(first, fixture)])
	item.free()
	first.free()
	DirAccess.remove_absolute(plant)
	for folder: String in [deep, fixture]:
		DirAccess.remove_absolute(folder)


func sticky_views() -> void:
	var plain := WarmFirst.build(false)
	check(plain.views.is_empty(), "no sticky views off Mobile")
	plain.free()
	var mobile := WarmFirst.build(true)
	var scales: Array[float] = []
	for view: SubViewport in mobile.views:
		scales.append(view.scaling_3d_scale)
		check(view.render_target_update_mode == SubViewport.UPDATE_ONCE, "a sticky view draws once")
		check(view.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "a sticky view sets no screen-space AA")
		var camera := view.get_child(0) as Camera3D
		check(camera != null and camera.cull_mask == 0 and camera.environment != null and not camera.environment.glow_enabled,
			"a sticky view's camera sees nothing, under its own plain environment")
	scales.sort()
	var want: Array[float] = [WarmFirst.SEPARATE_SCALE, 1.0]
	check(scales == want, "on Mobile one view scales (the separate post pass) and one does not (the subpass): %s" % [scales])
	mobile.free()
