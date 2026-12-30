extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const _Study = preload("res://tools/placement_walk/study.gd")
const _Guide = preload("res://tools/placement_walk/guide.gd")

const REFUSED: int = 2
const FAILED: int = 1
const FOOT: float = 0.5
const STRAY: float = 0.1
const REST_FRAMES: int = 45
const VIEW_MOST: float = 240.0
const BEND: float = 30.0
const BENDS_MOST: int = 4
const BENDS_APART: float = 4.0

var app: MapExplorer
var guide: _Guide
var offline: OfflineLink
var study := _Study.new()
var out: String = ""
var steps: Array[Dictionary] = []
var failures: PackedStringArray = []
var folds: int = 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not OS.has_feature("editor"):
		_refuse("a development tool, not part of a released game")
		return
	study.read(HeadlessWorld.argument("stage"))
	if not study.error.is_empty():
		_refuse(study.error)
		return
	var start: String = HeadlessWorld.argument("start")
	if not study.has(start):
		_refuse("--start=%s is no room of the study" % start)
		return
	var secrets: String = HeadlessWorld.argument("secrets", "off")
	var view: String = HeadlessWorld.argument("view", CameraController.HIGH_VIEW)
	if not secrets in ["off", "found", "unfound"] or not StringName(view) in [CameraController.HIGH_VIEW, CameraController.THIRD_PERSON]:
		_refuse("--secrets takes off, found or unfound; --view takes high or third")
		return
	app = HeadlessWorld.open_world(self, "placement_walk")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	offline = _Guide.take_offline(app)
	guide = _Guide.new(app, study)
	guide.walker.folded.connect(func(_offset: Vector3) -> void: folds += 1)
	guide.walker.pace = clampf(HeadlessWorld.argument("pace", "6").to_float(), 1.0, 60.0)
	root.add_child(app)
	app.readers.use_clock(offline.clock)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(REFUSED)
		return
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		_refuse("the client did not load the map")
		return
	root.add_child(guide)
	var why: String = guide.begin()
	if not why.is_empty():
		_refuse(why)
		return
	out = HeadlessWorld.argument("out", "user://placement_walk")
	DirAccess.make_dir_recursive_absolute(out)
	var console := CaptureConsole.new(app, self, out)
	for line: String in ["#hour 12.5", "#weather clear"] + (["#discovery " + secrets] if secrets != "off" else []):
		var reply: Dictionary = await console.run(line)
		if not TypedRead.flag(reply, "ok"):
			_refuse("%s: %s" % [line, TypedRead.text(reply, "error")])
			return
	print("Placement walk: ", app.navigator.goto_command(start))
	if app.body_view.body_room != start:
		_refuse("the client did not go to room %s" % start)
		return
	app.camera_controller.set_view_mode(StringName(view), true)
	var walk: PackedStringArray = HeadlessWorld.list("walk")
	if walk.is_empty():
		print("Placement walk: ready, study %s. Move with the usual keys, #goto ROOM jumps." % study.sha.left(12))
		return
	if _drawn():
		var hidden: String = await HeadlessWorld.await_drawn_view(self, app, VIEW_MOST)
		if not hidden.is_empty():
			_refuse("the client does not show its view: " + hidden)
			return
	await _arrive("00-arrival-" + start)
	await _follow(walk, HeadlessWorld.flag("return"))
	_finish()

func _refuse(why: String) -> void:
	push_error("Placement walk: refused: " + why)
	quit(REFUSED)

func _follow(walk: PackedStringArray, back: bool) -> void:
	var passed: PackedStringArray = [app.body_view.body_room]
	for way: String in walk:
		if not way.begins_with("@"):
			if not await _step(way):
				return
			passed.append(app.body_view.body_room)
			continue
		if back and not await _go_back(passed):
			return
		var room: String = way.trim_prefix("@")
		app.navigator.goto_command(room)
		if app.body_view.body_room != room:
			failures.append("the client did not go to room %s" % room)
			return
		await _arrive("%02d-arrival-%s" % [steps.size(), room])
		passed = [room]
	if back:
		await _go_back(passed)

func _go_back(passed: PackedStringArray) -> bool:
	for k: int in range(passed.size() - 2, -1, -1):
		var way: String = _way_to(app.body_view.body_room, passed[k])
		if way.is_empty():
			failures.append("no exit of %s leads back to %s: the map's way is one way" % [app.body_view.body_room, passed[k]])
			return false
		if not await _step(way):
			return false
	return true

func _way_to(from: String, to: String) -> String:
	for direction: String in app.catalogue.room_table.exits(from):
		if app.navigator.step_target(from, direction) == to:
			return direction
	return ""

func _step(way: String) -> bool:
	var from: String = app.body_view.body_room
	var to: String = app.navigator.step_target(from, way)
	if to.is_empty():
		failures.append("room %s has no known exit %s" % [from, way])
		return false
	var link: _Study.Link = study.link_of(from, to, way) if study.has(from) and study.has(to) else null
	var walkable: bool = link != null and link.walkable()
	var name: String = "%02d-%s-%s-%s" % [steps.size(), from, way, to]
	folds = 0
	app.navigator.move_key(way, false)
	if app.body_view.body_room != to:
		failures.append("%s: the client stands in %s" % [name, app.body_view.body_room])
		return false
	var told: Dictionary = {"from": from, "way": way, "to": to, "kind": link.kind if link != null else "outside", "note": link.note if link != null else "",
		"walked": app.actor.moving(), "pictures": []}
	if link != null and link.route >= 0:
		told["road"] = study.routes[link.route].title
	if app.actor.moving() != walkable and study.has(to):
		failures.append("%s: %s" % [name, "a drawn way was not walked" if walkable else "walked where no floor is drawn"])
	var worst: float = 0.0
	var worst_at := Vector3.ZERO
	var strayed: float = 0.0
	var strayed_at: String = ""
	var metres: float = guide.walker.left_to_walk(app.actor)
	var most: float = metres / guide.walker.pace * 2.0 + 10.0
	var bends: PackedVector3Array = _bends(link) if walkable else PackedVector3Array()
	var seconds: float = 0.0
	while app.actor.moving() and seconds < most:
		await process_frame
		seconds += root.get_process_delta_time()
		var at: Vector3 = app.actor.global_position - guide.walker.base
		if walkable:
			var gap: float = study.floor_gap(link, at)
			if gap > worst:
				worst = gap
				worst_at = at
			var due: Vector3 = guide.walker.due(app.actor)
			var off: float = due.distance_to(app.actor.global_position)
			if off > strayed:
				strayed = off
				strayed_at = "at %v, due at %v, %.2f m apart, %.2f m allowed, %.3f s into the step" % [at, due - guide.walker.base, off, STRAY, seconds]
		if not bends.is_empty() and at.distance_to(bends[0]) < 1.0:
			bends.remove_at(0)
			await _picture("%s-bend%d" % [name, TypedRead.arr(told, "pictures").size() + 1], told)
	told["metres"] = snappedf(metres, 0.1)
	told["seconds"] = snappedf(seconds, 0.1)
	told["worst_gap_m"] = snappedf(worst, 0.001) if worst < INF else -1.0
	if walkable and worst > FOOT:
		failures.append("%s: the feet left the floor at %v" % [name, worst_at])
	told["worst_stray_m"] = snappedf(strayed, 0.001) if strayed < INF else -1.0
	told["folds"] = folds
	if walkable and strayed > STRAY:
		failures.append("%s: the figure left its way: %s" % [name, strayed_at])
	if walkable and folds != link.legs.size() - 1:
		failures.append("%s: %d folds, the way has %d" % [name, folds, link.legs.size() - 1])
	if app.actor.moving():
		failures.append("%s: still walking after %.0f s" % [name, seconds])
	if study.has(to) and app.actor.global_position.distance_to(guide.walker.player_spot(to, "")) > 0.05:
		failures.append("%s: the walk ended away from the room's stop" % name)
	await _rest()
	await _picture(name + "-end", told)
	steps.append(told)
	print("Placement walk: %s %s, %.0f m, worst gap %.2f m" % [name, told["kind"], metres, worst])
	return true

func _bends(link: _Study.Link) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for leg: PackedVector3Array in link.legs:
		for k: int in range(1, leg.size() - 1):
			var into: Vector3 = leg[k] - leg[k - 1]
			var on: Vector3 = leg[k + 1] - leg[k]
			var turned: bool = rad_to_deg(into.angle_to(on)) > BEND
			var landed: bool = is_zero_approx(into.y) != is_zero_approx(on.y)
			if (turned or landed) and found.size() < BENDS_MOST and (found.is_empty() or found[-1].distance_to(leg[k]) > BENDS_APART):
				found.append(leg[k])
	return found

func _arrive(name: String) -> void:
	await _rest()
	var told: Dictionary = {"from": "", "way": "", "to": app.body_view.body_room, "kind": "arrival", "note": "", "walked": false, "pictures": []}
	await _picture(name, told)
	steps.append(told)

func _rest() -> void:
	for _frame: int in REST_FRAMES:
		await process_frame

func _drawn() -> bool:
	return DisplayServer.get_name() != "headless"

func _picture(name: String, told: Dictionary) -> void:
	if not _drawn():
		return
	await RenderingServer.frame_post_draw
	if app.startup_watch.warmup.holding_view():
		failures.append("%s: the client hides its view, the picture is empty" % name)
	if root.get_texture().get_image().save_png(out.path_join(name + ".png")) != OK:
		failures.append("no picture " + name)
		return
	TypedRead.arr(told, "pictures").append(name + ".png")

func _finish() -> void:
	var rig: OrbitRig = app.rig
	if not offline.frames.is_empty() or offline.opened > 0:
		failures.append("the walk was not offline: %d frames sent, %d connections asked for" % [offline.frames.size(), offline.opened])
	var evidence: Dictionary = {
		"placement": {"name": study.placement, "sha256": study.sha, "rooms": study.rooms.size()},
		"paths": study.paths,
		"exits": study.counts,
		"secrets": HeadlessWorld.argument("secrets", "off"),
		"room": app.body_view.body_room,
		"camera": {"mode": app.camera_controller.mode(), "tilt": rig.pitch, "size": rig.camera.size, "yaw": rig.yaw, "follows": rig.follow_enabled},
		"drawn": _drawn(),
		"offline": {"free_travel": app.navigator.free_travel(), "sent": offline.frames.size(), "opened": offline.opened},
		"steps": steps,
		"failures": failures,
	}
	JsonFile.write(out.path_join("evidence.json"), evidence)
	for failure: String in failures:
		push_error("Placement walk: " + failure)
	print("Placement walk: done, study %s, %d rooms, now in %s, %d steps, %d failures" % [
		study.sha.left(12), study.rooms.size(), app.body_view.body_room, steps.size() - 1, failures.size()])
	quit(FAILED if not failures.is_empty() else 0)
