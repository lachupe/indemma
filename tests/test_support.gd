extends SceneTree

const ScriptKeeper = preload("res://src/runtime/core/script_keeper.gd")


const LIVE_OVERLAY: String = OverlaySchema.GAME_OVERLAY
const LOWER_LEVEL_SHARE: float = 0.1

var checks_run: int = 0
var deadline_seconds: float = _default_deadline()
var _script_errors: ScriptErrors = _watch_script_errors()
var fail_on_signal_errors: bool = false
var _support_failures: PackedStringArray = []
var _skipped: bool = false
var _deadline_passed: bool = false
var _ended_by_script_error: bool = false
var _live_overlay_found: bool = false
var _started_msec: int = Time.get_ticks_msec()
const RUNNER_META: StringName = &"indemma_shared_runner"
var _no_ping: bool = _keep_ping_off()

func _keep_ping_off() -> bool:
	OS.set_environment("INDEMMA_NO_PING", "1")
	return true

const WORLD_HEADER: String = "# world: readonly"
const WORLD_HOLDER: String = "res://tests/readonly_world.gd"
var world_readonly: bool = _declare_world()

func _declare_world() -> bool:
	var own: Script = get_script()
	var head: PackedStringArray = FileAccess.get_file_as_string(own.resource_path).split("\n", true, 2) if own != null else PackedStringArray()
	var readonly: bool = head.size() > 1 and head[1].strip_edges() == WORLD_HEADER
	OS.set_environment("INDEMMA_SHARE_WORLD", "1" if readonly else "0")
	if not readonly:
		_world_call(&"release")
	return readonly

static func _world_call(method: StringName) -> Variant:
	if not ResourceLoader.has_cached(WORLD_HOLDER):
		return null
	return (load(WORLD_HOLDER) as Script).call(method)

class ScriptErrors extends Logger:
	var count: int = 0
	var signal_errors: int = 0
	var unbaked_reads: int = 0
	var built_catalogue_reads: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1
		elif rationale.begins_with(MapBake.UNBAKED_READ) or code.begins_with(MapBake.UNBAKED_READ):
			unbaked_reads += 1
		elif rationale.begins_with(MapRoomView.BUILT_CATALOGUE_READ) or code.begins_with(MapRoomView.BUILT_CATALOGUE_READ):
			built_catalogue_reads += 1
		elif code.begins_with("Error calling from signal") or rationale.begins_with("Error calling from signal"):
			signal_errors += 1
		for text: String in [rationale, code]:
			if text.begins_with("FAIL: "):
				print("FAILED CHECK: " + text.substr(6))
				break

var _unbaked_refused: bool = _refuse_unbaked_reads()
var _unbaked_forgiven: int = 0
var _built_catalogue_forgiven: int = 0

func _refuse_unbaked_reads() -> bool:
	OS.set_environment(MapBake.UNBAKED_ENV, BakedFixture.unbaked_folder())
	return true

const UNBAKED_RATCHET: String = "res://tests/unbaked_reads_ratchet.json"

func _unbaked_reasons() -> PackedStringArray:
	var own: Script = get_script()
	var name: String = own.resource_path.get_file().get_basename() if own != null else ""
	var ratchet: Variant = JSON.parse_string(FileAccess.get_file_as_string(UNBAKED_RATCHET))
	var listed: bool = ratchet is Dictionary and name in ((ratchet as Dictionary).get("tests", []) as Array)
	var unread: int = _script_errors.unbaked_reads - _unbaked_forgiven
	if unread > 0 and not listed:
		return PackedStringArray(["%d map(s) read that never went through the bake (%s)" % [unread, MapBake.UNBAKED_READ]])
	if unread == 0 and listed and not _skipped and checks_run > 0:
		return PackedStringArray(["%s reads no map without its bake now: take it off %s" % [name, UNBAKED_RATCHET]])
	return PackedStringArray()

func unbaked_reads_of(body: Callable) -> int:
	var before: int = _script_errors.unbaked_reads
	body.call()
	var read: int = _script_errors.unbaked_reads - before
	_unbaked_forgiven += read
	return read

func built_catalogue_reads_of(body: Callable) -> int:
	var before: int = _script_errors.built_catalogue_reads
	body.call()
	var read: int = _script_errors.built_catalogue_reads - before
	_built_catalogue_forgiven += read
	return read

func _watch_script_errors() -> ScriptErrors:
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	return errors

static func _default_deadline() -> float:
	var given: String = OS.get_environment("INDEMMA_TIMEOUT")
	var limit: float = given.to_float() if given.is_valid_float() else 900.0
	if limit <= 0.0:
		return 0.0
	return maxf(limit - 30.0, limit * 0.9)

func _initialize() -> void:
	OS.set_environment("INDEMMA_SHARE_PARSE", "1")
	if has_method("run"):
		call_deferred("run")

func _process(_delta: float) -> bool:
	if deadline_seconds > 0.0 and not _deadline_passed and Time.get_ticks_msec() - _started_msec > deadline_seconds * 1000.0:
		_deadline_passed = true
		_support_failures.append("the watchdog's deadline of %d s passed" % int(deadline_seconds))
		printerr("test_support: FAILED: the test was still running after %d s (deadline_seconds); it is stopped"
			% int(deadline_seconds))
		end_test(1)
	if _script_errors.count > 0 and not _ended_by_script_error:
		_ended_by_script_error = true
		printerr("test_support: FAILED: a SCRIPT ERROR (above) ended the test")
		end_test(1)
	_refuse_live_overlay()
	return false

func _live_overlay_held() -> String:
	if root == null:
		return ""
	var live: String = ProjectSettings.globalize_path(LIVE_OVERLAY).simplify_path()
	for node: Node in root.get_children():
		var held: Variant = node.get("overlay")
		if not held is Object or not is_instance_valid(held) or not str((held as Object).get("compiled")).is_empty():
			continue
		var sources: Variant = (held as Object).get("sources")
		if not sources is Array:
			continue
		for source: Variant in sources:
			var path: String = str(source)
			if path.is_relative_path():
				path = "res://" + path.trim_prefix("./")
			if ProjectSettings.globalize_path(path).simplify_path() == live:
				return str(source)
	return ""

func _refuse_live_overlay() -> void:
	if _live_overlay_found:
		return
	var found: String = _live_overlay_held()
	if found.is_empty():
		return
	_live_overlay_found = true
	_support_failures.append("the test loaded the user's live overlay (%s)" % found)
	printerr("test_support: FAILED: the test loaded the user's live overlay (%s). A test reads the shipped layers (MapSource.OVERLAY, MapSource.layers()) or a fixture over them (MapSource.fixture())." % found)

func await_until(condition: Callable, seconds: float, what: String = "a wait") -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			_support_failures.append("%s did not end within %s s" % [what, seconds])
			printerr("test_support: FAILED: %s did not end within %s s" % [what, seconds])
			end_test(1)
			return false
		await process_frame
	return true

func await_frames_until(condition: Callable, seconds: float = 120.0) -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			return false
		await process_frame
	return true

const WINDOW_STALL_FRAMES: int = 120
const WINDOW_CAP_SECONDS: float = 480.0

static func window_work_stamp(window: MapWindow) -> Array[int]:
	var space_lids: int = 0
	for space_root: LocalSpaceRoot in window.local_spaces.space_roots.values():
		space_lids += space_root.lids_waiting.size()
	return [
		window.created_count,
		window.views_serial,
		window.revision,
		window.pending.size(),
		window.ladder.shells_waiting(),
		window.ladder.props_waiting(),
		window.ladder.props_replaced,
		window.resting_pool.waking.size(),
		window.local_spaces.spaces_waiting.size(),
		window.local_spaces.spaces_built,
		window.local_spaces.spaces_ahead_built,
		window.local_spaces.space_roots.size(),
		window.roofing.roofs_dirty.size(),
		window.roofing.ceilings_pending.size(),
		window.roofing.roofs.size(),
		space_lids,
		window.retiring.size(),
		window.sides.built.size(),
		1 if window.sides.building() else 0,
		window.plans.pending(),
		KitLoad.pending(),
		KitLoad.in_flight(),
	]

static func window_busy_async(window: MapWindow) -> bool:
	return window.plans.pending() > 0 or window.roofing.draft != null \
		or window.surround.building or window.surround.preparing() \
		or window.horizon.building or window.horizon.making_any() \
		or window.sides.building() or KitLoad.reading()

static func window_unsettled_summary(window: MapWindow) -> String:
	return "pending=%d shells=%d props=%d waking=%d spaces=%d lids_missing=%s lids_waiting=%s ceilings=%d retiring=%d sides_building=%s surround=%s horizon=%s plans=%d kit_pending=%d kit_flight=%d" % [
		window.pending.size(), window.ladder.shells_waiting(), window.ladder.props_waiting(),
		window.resting_pool.waking.size(), window.local_spaces.spaces_waiting.size(),
		str(window.roofing.lids_missing()), str(window.roofing.lids_waiting()),
		window.roofing.ceilings_pending.size(), window.retiring.size(),
		str(window.sides.building()), str(window.surround.building),
		str(window.horizon.building or window.horizon.making_any()),
		window.plans.pending(), KitLoad.pending(), KitLoad.in_flight(),
	]

func await_window(window: MapWindow, ready: Callable = Callable(), cap_seconds: float = WINDOW_CAP_SECONDS) -> bool:
	var done: Callable = ready if ready.is_valid() else window.drawn_whole
	var started: int = Time.get_ticks_msec()
	var cap_ms: int = int(cap_seconds * 1000.0)
	var last_stamp: Array[int] = []
	var stalled: int = 0
	while not done.call():
		if not is_instance_valid(window):
			check(false, "The window stayed valid while waiting")
			return false
		if Time.get_ticks_msec() - started >= cap_ms:
			check(false, "The window settled before %.0f s (%s)" % [cap_seconds, window_unsettled_summary(window)])
			return false
		var stamp: Array[int] = window_work_stamp(window)
		if stamp != last_stamp or window_busy_async(window):
			last_stamp = stamp
			stalled = 0
		else:
			stalled += 1
			if stalled >= WINDOW_STALL_FRAMES:
				check(false, "The window made progress (stalled %d frames: %s)" % [stalled, window_unsettled_summary(window)])
				return false
		await process_frame
	return true

func settle_window(window: MapWindow, ready: Callable = Callable(), cap_seconds: float = WINDOW_CAP_SECONDS) -> bool:
	var done: Callable = ready if ready.is_valid() else window.drawn_whole
	if not done.call():
		window.settle_now()
		await process_frame
	return await await_window(window, done, cap_seconds)

static func detached_link() -> OfflineLink:
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	return link

static func space_holding(layout: MapLayout, room: String) -> StringName:
	var id: String = room
	if not layout.room_table.has(id):
		id = MapLayout.resolve_key(layout, room)
		if id.is_empty() and layout._catalogue_ref != null and layout._catalogue_ref.get_ref() != null:
			id = (layout._catalogue_ref.get_ref() as MapCatalogue).room_of_key(room)
	return layout.space_of(id) if layout.room_table.has(id) else &""

static func floor_mesh_of_view(view: MapRoomView, map: MapCatalogue, overlay: MapOverlay) -> ArrayMesh:
	var surface := view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	if surface != null and surface.mesh is ArrayMesh:
		return surface.mesh as ArrayMesh
	var held: ArrayMesh = DrawnGround.floor_mesh_of(view)
	if held != null:
		return held
	var sink: RoomSink = RoomFloor.of(map, overlay, view.id, DiscoveryPolicy.of(map)).produce()
	var batches: Array[Dictionary] = sink.of_part(RoomSink.GROUND)
	return RoomFill.make_floor(batches[0]) if not batches.is_empty() else null

## Whether the release holds the model of an imported piece (data/release/*.txt, FIX.964).
func model_released(piece: String) -> bool:
	var file: String = str(TypedRead.dict(ImportedPieces.rows(), piece).get("path", "")).trim_prefix("res://assets/")
	var list: String = "res://data/release/%s.txt" % file.get_slice("/", 0)
	return not FileAccess.file_exists(list) or file.trim_prefix(file.get_slice("/", 0) + "/") in FileAccess.get_file_as_string(list).split("\n")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		if "failed" in self:
			set(&"failed", true)
		else:
			_support_failures.append("a check failed: " + message)
		push_error("FAIL: " + message)

func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (got %s, expected %s)" % [message, var_to_str(actual), var_to_str(expected)])

static func after_the_hold(occupants: RoomOccupants, msec: int = RoomOccupantsLine.HOLD_MSEC + 1000) -> void:
	var was: Callable = occupants.line.clock
	occupants.line.clock = func() -> int: return int(was.call()) + msec
	if occupants.line.refresh(occupants):
		occupants.relayout(true)

func turn_to_mark(rig: OrbitRig, target: Vector3) -> bool:
	rig.follow_enabled = true
	await settle(30)
	var away: Vector3 = target - rig.focus
	rig.yaw = atan2(-away.x, -away.z)
	for step: int in range(600):
		var stood: Transform3D = rig.camera.global_transform
		await settle(1)
		var error: Vector2 = rig.camera.unproject_position(target) - root.get_visible_rect().get_center()
		if not rig.camera.is_position_behind(target) and error.length() < 4.0:
			if stood.is_equal_approx(rig.camera.global_transform):
				return true
			continue
		rig.turn_by(error.limit_length(200.0) * 0.1)
	return false

func settle(frames: int = 3) -> void:
	for i: int in range(frames):
		await process_frame

func click_quick(quick: QuickButtons, label: String) -> void:
	await settle(4)
	quick.watch_places()
	var at: int = quick.labels().find(label)
	if at >= 0 and quick.click_rests(quick.standing()[at]):
		quick.advance(QuickButtons.TAKEOVER_REST + 0.01)
		at = quick.labels().find(label)
	if at >= 0 and at < quick.buttons.size():
		if quick.buttons[at].visible:
			quick.buttons[at].pressed.emit()
		else:
			quick.press_entry(quick.standing()[at])

func settle_reads_at_once(reads: QuietRead) -> void:
	var at: Array[float] = [0.0]
	reads.clock = func() -> float:
		if reads.out.is_empty():
			at[0] += QuietRead.SETTLE_SECONDS
		return at[0]

const _MAP_SOURCE = preload("res://tests/map_source.gd")

func real_map_path() -> String:
	var path: String = _MAP_SOURCE.require()
	if path.is_empty():
		check(false, "A map is needed: -- --map=/path/to/arda.xml")
		end_test(1)
	return path

func load_real_map() -> MapCatalogue:
	var path: String = real_map_path()
	if path.is_empty():
		return null
	var map := MapCatalogue.new()
	if not map.load_map(path):
		check(false, "The map reads: " + map.error)
		end_test(1)
		return null
	return map

func bake_made_up(map: MapCatalogue, overlay: MapOverlay = null) -> void:
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")

func open_baked_map(map_path: String) -> BakedMapLoad.Loaded:
	var laid: BakedMapLoad.Loaded = load(WORLD_HOLDER).laid(map_path) if world_readonly else _own_baked_map(map_path)
	check(laid.error.is_empty(), "the baked map is opened as the game opens it %s" % laid.error)
	return laid

func _own_baked_map(map_path: String) -> BakedMapLoad.Loaded:
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	var laid: BakedMapLoad.Loaded = BakedMapLoad.open_map(map_path, opts)
	if laid.error.is_empty():
		BakedMapLoad.commit(laid.overlay)
	return laid

static func room_record(id: String, given: Dictionary) -> Dictionary:
	return given.merged({"room_id": id, "map_position_enu": [0, 0, 0]})


func open_baked_parts(map_path: String) -> Dictionary:
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	return {"catalogue": laid.catalogue, "overlay": laid.overlay} if laid.error.is_empty() else {"error": laid.error}

func made_up_catalogue(rooms: Dictionary) -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in rooms:
		var given: Dictionary = rooms[id]
		var cell: Vector3i = given.get("cell", Vector3i.ZERO)
		map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": str(given.get("name", "Room " + id)),
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [str(given.get("terrain", "FIELD"))]}, "exits": {}})
	for id: String in rooms:
		var exits: Dictionary = (rooms[id] as Dictionary).get("exits", {})
		for direction: String in exits:
			map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [str(exits[direction])]})
	return map

static func position_at(map: MapCatalogue, id: String, name: String = "test") -> Dictionary:
	var server: String = map.room_table.server_of(id) if map != null and map.room_table.has(id) else ""
	if server.is_empty() and map != null and map.room_table.has(id):
		server = str(STAND_IN_SERVER_ID + int(id))
		map.room_table.set_server(id, server)
	return {"serverId": int(server), "name": name} if not server.is_empty() else {"name": name}

const STAND_IN_SERVER_ID: int = 4200000000

static func machine_load() -> float:
	var file := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if file == null:
		return -1.0
	var minute: String = file.get_line().get_slice(" ", 0)
	file.close()
	return minute.to_float() if minute.is_valid_float() else -1.0

const IDLE_LOAD: float = 5.0
static func idle_load() -> float:
	var given: String = OS.get_environment("INDEMMA_IDLE_LOAD")
	return given.to_float() if given.is_valid_float() else IDLE_LOAD

static func machine_busy() -> String:
	var why: PackedStringArray = []
	var load: float = machine_load()
	if load > idle_load():
		why.append("load %.1f, over %.1f" % [load, idle_load()])
	var others: int = 0
	var own: String = str(OS.get_process_id())
	for pid: String in DirAccess.get_directories_at("/proc"):
		if pid == own or not pid.is_valid_int():
			continue
		var file := FileAccess.open("/proc/%s/comm" % pid, FileAccess.READ)
		if file != null:
			var name: String = file.get_line().to_lower()
			others += int(name.begins_with("godot") and not name.begins_with("godot_slot"))
			file.close()
	if others > 0:
		why.append("%d other Godot process%s" % [others, "" if others == 1 else "es"])
	return ", ".join(why)

var timings_skipped: int = 0
var timings_slow: int = 0
func timing_check(condition: bool, message: String) -> void:
	var why: String = machine_busy()
	if not why.is_empty():
		timings_skipped += 1
		print("  SKIPPED: machine busy (%s): %s" % [why, message])
		return
	if condition:
		print("  timing ok: " + message)
	else:
		timings_slow += 1
		print("  WARNING: slow: " + message)

func mem(stage: String) -> void:
	ProcessMemory.ledger("test." + stage)

func end_test(code: int = 0) -> void:
	mem("end")
	if Engine.has_meta(RUNNER_META):
		(Engine.get_meta(RUNNER_META) as Object).call(&"test_finished", code)
	else:
		quit(code)

func fast_rooms_off() -> void:
	if _fast_rooms_before == null:
		_fast_rooms_before = OS.get_environment("INDEMMA_FAST_ROOMS")
	OS.set_environment("INDEMMA_FAST_ROOMS", "0")

var _fast_rooms_before: Variant = null

func skip(reason: String) -> void:
	_skipped = true
	print("test_support: SKIPPED " + reason)
	end_test(0)

static func fixture_layer(path: String) -> InputProfile:
	var layer := InputProfile.new()
	layer.name = "include:" + path.get_file().get_basename()
	layer.read_text(FileAccess.get_file_as_string("res://tests/fixtures/".path_join(path)), path.get_file())
	return layer

func test_path(name: String) -> String:
	var extension: String = name.get_extension()
	var path: String = "user://%s-%d%s" % [name.get_basename() if not extension.is_empty() else name, OS.get_process_id(),
		"." + extension if not extension.is_empty() else ""]
	if path not in _test_paths:
		_test_paths.append(path)
	return path

var _test_paths: PackedStringArray = []

static func block_writes(path: String, shut: bool) -> void:
	var staged: Callable = AtomicFile.staging_path.bind(path)
	for staging: String in [staged.call(), IoQueue.run(staged).wait_to_finish()]:
		if shut:
			DirAccess.make_dir_recursive_absolute(staging.path_join("in the way"))
		else:
			_remove_path(staging)

static func _remove_path(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		for name: String in DirAccess.get_directories_at(path):
			_remove_path(path.path_join(name))
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _finalize() -> void:
	OS.remove_logger(_script_errors)
	MaterialLibrary.clear()
	if not Engine.has_meta(RUNNER_META):
		ScriptKeeper.hold_loaded()
	if _fast_rooms_before != null:
		if str(_fast_rooms_before).is_empty():
			OS.unset_environment("INDEMMA_FAST_ROOMS")
		else:
			OS.set_environment("INDEMMA_FAST_ROOMS", str(_fast_rooms_before))
	for path: String in _test_paths:
		_remove_path(path)
	var reasons: PackedStringArray = []
	if get("failed"):
		reasons.append("failed is set")
	if get("failures"):
		reasons.append("failures: %s" % str(get("failures")))
	if _script_errors.count > 0:
		reasons.append("%d SCRIPT ERROR(s)" % _script_errors.count)
	if fail_on_signal_errors and _script_errors.signal_errors > 0:
		reasons.append("%d error(s) calling from a signal" % _script_errors.signal_errors)
	reasons.append_array(_unbaked_reasons())
	var built_reads: int = _script_errors.built_catalogue_reads - _built_catalogue_forgiven
	if built_reads > 0:
		reasons.append("%d built view catalogue read(s) (%s)" % [built_reads, MapRoomView.BUILT_CATALOGUE_READ])
	reasons.append_array(_support_failures)
	if world_readonly:
		var answer: Variant = _world_call(&"held_change")
		if answer is String and not str(answer).is_empty():
			reasons.append(str(answer))
	if not Engine.has_meta(RUNNER_META):
		_world_call(&"release")
	if checks_run == 0 and not _skipped:
		reasons.append("no check ran")
	if not reasons.is_empty():
		printerr("test_support: FAIL, exit 1 (%s; %d checks ran)" % [", ".join(reasons), checks_run])
		end_test(1)
	elif not _skipped:
		print("test_support: ok, %d checks ran" % checks_run)

static func first_level_box(mesh: Mesh) -> AABB:
	var box := AABB()
	var started: bool = false
	for surface: int in range(mesh.get_surface_count()):
		for point: Vector3 in NatureMeshes.full_points(GpuReadback.arrays(mesh, surface)):
			box = box.expand(point) if started else AABB(point, Vector3.ZERO)
			started = true
	return box

func snap(label: String) -> void:
	var folder: String = OS.get_environment("SNAP_DIR")
	if folder.is_empty():
		return
	for frame: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
	print("SNAP " + label)
