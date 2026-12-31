# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const _Study = preload("res://tools/placement_walk/study.gd")
const _Guide = preload("res://tools/placement_walk/guide.gd")
const _StudyWalker = preload("res://tools/placement_walk/study_walker.gd")
const _Stage = preload("res://tools/placement_walk/stage.gd")

const FOOT: float = 0.45
const STRAY: float = 0.1
const QUICK: float = 40.0
const SLOW: float = 6.0

var app: MapExplorer
var guide: _Guide
var study := _Study.new()

func _initialize() -> void:
	run.call_deferred()

func room(at: Vector3) -> Dictionary:
	return {"name": "Drawn", "z": at.z, "stand": [at.x, at.y, at.z], "floor": [[at.x - 8.0, at.x + 8.0, at.y - 8.0, at.y + 8.0]], "edges": []}

func level(from: Vector3, to: Vector3) -> Array:
	return [[[from.x, from.y, from.z], [to.x, to.y, to.z]]]

func made() -> Dictionary:
	var at: Dictionary[String, Vector3] = {"1": Vector3(0, 0, 0), "3": Vector3(0, 16, 0), "5": Vector3(16, 0, 0), "6": Vector3(-40, 0, 0), "70": Vector3(-40, -200, 6)}
	var rooms: Dictionary = {}
	for id: String in at:
		rooms[id] = room(at[id])
	var first: Array = [[-40, 0, 0], [-40, -6, 0], [-40, -16, 3], [-40, -22, 3]]
	var second: Array = [[-40, -178, 3], [-40, -184, 3], [-40, -194, 6], [-40, -200, 6]]
	var strips: Array = []
	for leg: Array in [first, second]:
		strips.append(leg.map(func(point: Array) -> Array: return point + [2.0]))
	var back: Array = [second.duplicate(), first.duplicate()]
	for leg: Array in back:
		leg.reverse()
	return {
		"format": _Study.FORMAT, "placement": {"name": "made", "sha256": "0123456789abcdef", "rooms": rooms.size()}, "paths": [], "origin": [0, 0, 0], "counts": {},
		"rooms": rooms,
		"routes": [{"ends": ["6", "70"], "kind": "proposed", "title": "Folded stair", "source": "made", "broken": "", "holds": [], "strips": strips}],
		"links": [
			["1", "north", "3", "level", -1, "", level(at["1"], at["3"])], ["3", "south", "1", "level", -1, "", level(at["3"], at["1"])],
			["1", "east", "5", "level", -1, "", level(at["1"], at["5"])], ["5", "west", "1", "level", -1, "", level(at["5"], at["1"])],
			["1", "west", "6", "incomplete", -1, "24 m apart", []], ["6", "east", "1", "incomplete", -1, "24 m apart", []],
			["6", "up", "70", "proposed", 0, "", [first, second]], ["70", "down", "6", "proposed", 0, "", back],
			["1", "up", "69", "outside", -1, "", []], ["3", "north", "9", "outside", -1, "", []],
			["5", "east", "7", "outside", -1, "", []], ["5", "south", "8", "outside", -1, "", []],
		],
		"shut": [
			{"room": "1", "other": "3", "edges": [[1, 8, -8, 8]], "lid": []}, {"room": "3", "other": "1", "edges": [[1, 8, -8, 8]], "lid": []},
			{"room": "1", "other": "5", "edges": [[0, 8, -8, 8]], "lid": []}, {"room": "5", "other": "1", "edges": [[0, 8, -8, 8]], "lid": []},
		],
	}

func world_text() -> String:
	var text: String = SmallWorld.rooms_text()
	for change: Array in [
		["exit east\n  to 5\n", "exit east\n  doorname hedge\n  to 5\n  exitflag DOOR\n  doorflag HIDDEN\n"],
		["exit west\n  to 1\n", "exit west\n  doorname hedge\n  to 1\n  exitflag DOOR\n"],
	]:
		check_eq(text.count(str(change[0])), 1, "the small world has this exit once: " + str(change[0]))
		text = text.replace(str(change[0]), str(change[1]))
	return text

func run() -> void:
	study.take(made())
	check(study.error.is_empty(), "the made-up stage reads: " + study.error)
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link: OfflineLink = _Guide.take_offline(app)
	guide = _Guide.new(app, study)
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app, await SmallWorld.made(world_text())):
		return
	root.add_child(guide)
	refusal_checks()
	link.driving = true
	link.attached = true
	check(not guide.begin().is_empty(), "a client with a session is refused")
	link.driving = false
	link.attached = false
	check_eq(guide.begin(), "", "the stage opens on the map it was made for")
	arrive("5")
	await settle()
	check(app.actor.global_position.is_equal_approx(stop("5")), "a jump stands on the room's stop")
	check(not app.window.visible and guide.stage.visible, "the study is drawn and today's rooms are not")
	await caption_checks()
	face_checks()
	measure_checks()
	await walk_checks()
	await turn_checks()
	await fold_checks()
	await leave_checks()
	await secret_checks()
	check(app.navigator.free_travel() and link.frames.is_empty() and link.opened == 0, "every step was taken offline, nothing was sent")
	end_test()

func refusal_checks() -> void:
	for change: Callable in [
		func(data: Dictionary) -> void: TypedRead.arr(data, "links").pop_back(),
		func(data: Dictionary) -> void: TypedRead.arr(data, "links").append(["5", "north", "3", "level", -1, "", []]),
	] as Array[Callable]:
		var data: Dictionary = made()
		change.call(data)
		var other := _Study.new()
		other.take(data)
		check(not other.mismatch(app.catalogue).is_empty(), "a stage with other exits than the map's is refused")
	var old: Dictionary = made()
	old["format"] = _Study.FORMAT + 1
	var newer := _Study.new()
	newer.take(old)
	check(not newer.error.is_empty(), "a stage of another format is refused")

func arrive(id: String) -> void:
	app.navigator.goto_command(id)

func stop(id: String) -> Vector3:
	return guide.walker.base + study.rooms[id].stand

func go(way: String, to: String) -> void:
	app.navigator.move_key(way, false)
	check_eq(app.body_view.body_room, to, "the key %s goes where the map's exit goes" % way)

func caption_checks() -> void:
	await settle(10)
	var caption: Rect2 = guide.caption_rect()
	check(caption.has_area() and root.get_visible_rect().encloses(caption), "the caption is whole on the screen: %s" % caption)
	check(not caption.intersects(app.hud.info.words_rect()), "the caption %s leaves the room's words readable" % caption)
	for part: Control in [app.hud.frame, app.hud.top_strip, app.hud.minimap] as Array[Control]:
		check(not part.is_visible_in_tree() or not caption.intersects(part.get_global_rect()), "the caption %s leaves %s readable" % [caption, part])

func face_checks() -> void:
	var sheet := _Stage.Sheet.new()
	var ring: PackedVector3Array = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]
	sheet.quad(ring[0], ring[1], ring[2], ring[3], Color.WHITE)
	sheet.quad(ring[3], ring[2], ring[1], ring[0], Color.WHITE)
	for k: int in range(0, sheet.points.size(), 3):
		var face: Vector3 = (sheet.points[k + 2] - sheet.points[k]).cross(sheet.points[k + 1] - sheet.points[k])
		check(face.dot(sheet.normals[k]) > 0.0 and sheet.normals[k].y > 0.0, "a floor faces up whichever way round it was given")

func measure_checks() -> void:
	var bent: PackedVector3Array = [Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 0, 0), Vector3(10, 0, 10)]
	var due: Vector3 = _StudyWalker.along(bent, 15.0)
	check(due.is_equal_approx(Vector3(10, 0, 5)), "fifteen metres along a bent way lie behind its bend: %v" % due)
	check(due.distance_to(Vector3(10, 0, 8)) > STRAY and due.distance_to(Vector3(7.5, 0, 2.5)) > STRAY, "a skip ahead and a cut corner are both off it")
	check(_StudyWalker.along(bent, 99.0).is_equal_approx(Vector3(10, 0, 10)), "and it ends at its end")

func off_lines(point: Vector3, links: Array[_Study.Link]) -> float:
	var least: float = INF
	for link: _Study.Link in links:
		for leg: PackedVector3Array in link.legs:
			for k: int in leg.size() - 1:
				least = minf(least, Geometry3D.get_closest_point_to_segment(point, leg[k], leg[k + 1]).distance_to(point))
	return least

func path_checks(what: String, legs: Array[PackedVector3Array], links: Array[_Study.Link]) -> void:
	var astray: PackedStringArray = []
	for n: int in legs.size():
		for k: int in legs[n].size() - 1:
			var from: Vector3 = legs[n][k] - guide.walker.base
			var to: Vector3 = legs[n][k + 1] - guide.walker.base
			var beside: bool = n == 0 and k == 0 and off_lines(from, links) > STRAY
			if beside and to.distance_to(links[0].legs[0][0]) < STRAY:
				continue
			for point: Vector3 in [from, from.lerp(to, 0.5), to]:
				if off_lines(point, links) > STRAY:
					astray.append("leg %d from %v to %v: %v is %.2f m off, %.2f allowed" % [n, from, to, point, off_lines(point, links), STRAY])
	check(astray.is_empty(), "%s: the way taken is the way drawn %s" % [what, "; ".join(astray.slice(0, 3))])

func follow(what: String, links: Array[_Study.Link], folds: int = 0) -> void:
	check(app.actor.moving(), what + ": the way is walked")
	var legs: Array[PackedVector3Array] = guide.walker.path()
	check_eq(legs.size(), folds + 1, what + ": the way has its folds")
	path_checks(what, legs, links)
	check(guide.walker.due(app.actor).distance_to(app.actor.global_position) < STRAY, what + ": the walk begins where the figure stands")
	var crossed: Array[Vector3] = []
	var note: Callable = func(offset: Vector3) -> void: crossed.append(offset)
	guide.walker.folded.connect(note)
	var worst: float = 0.0
	var strays: PackedStringArray = []
	var frame: int = 0
	var until: int = Time.get_ticks_msec() + 30000
	while app.actor.moving() and Time.get_ticks_msec() < until:
		await process_frame
		frame += 1
		var at: Vector3 = app.actor.global_position
		var due: Vector3 = guide.walker.due(app.actor)
		if at.distance_to(due) > STRAY:
			strays.append("frame %d of %.3f s, %d folds passed, %.3f s into the leg at %.1f m/s: at %v, due at %v, %.2f m apart, %.2f allowed" % [
				frame, root.get_process_delta_time(), crossed.size(), app.actor.motion.get_total_elapsed_time() if app.actor.motion != null else -1.0,
				guide.walker.pace, at - guide.walker.base, due - guide.walker.base, at.distance_to(due), STRAY])
		var least: float = INF
		for link: _Study.Link in links:
			least = minf(least, study.floor_gap(link, at - guide.walker.base))
		worst = maxf(worst, least)
	guide.walker.folded.disconnect(note)
	check(strays.is_empty(), "%s: the figure is where its walk has brought it, %d of %d frames not: %s" % [what, strays.size(), frame, "; ".join(strays.slice(0, 3))])
	check_eq(crossed.size(), folds, what + ": the walk jumps at its folds only")
	for k: int in mini(crossed.size(), legs.size() - 1):
		var offset: Vector3 = legs[k + 1][0] - legs[k][-1]
		check(crossed[k].distance_to(offset) < STRAY and offset.length() > Grid.SIZE, "%s: fold %d jumps %v, drawn %v" % [what, k, crossed[k], offset])
	check(worst <= FOOT, "%s: the feet stay on a floor, worst %.2f m" % [what, worst])
	check(app.actor.global_position.distance_to(stop(app.body_view.body_room)) < 0.05, what + ": the walk ends on the room's stop")

func walk_checks() -> void:
	guide.walker.pace = QUICK
	go("west", "1")
	await follow("west", [study.link_of("5", "1", "west")])
	go("west", "6")
	check(not app.actor.moving(), "a way without a floor is a jump, not a walk")
	await settle()
	check(app.actor.global_position.distance_to(stop("6")) < 0.05, "and it ends on the room's stop")
	go("east", "1")
	await settle()

func turn_checks() -> void:
	guide.walker.pace = SLOW
	go("east", "5")
	await await_until(func() -> bool: return app.actor.global_position.distance_to(stop("1")) > 3.0, 10.0, "three metres east")
	go("west", "1")
	await follow("turned back", [study.link_of("5", "1", "west")])
	guide.walker.pace = QUICK
	go("east", "5")
	await follow("east again", [study.link_of("1", "5", "east")])
	go("west", "1")
	go("north", "3")
	await follow("two steps at once", [study.link_of("5", "1", "west"), study.link_of("1", "3", "north")])
	go("south", "1")
	await follow("back south", [study.link_of("3", "1", "south")])

func fold_checks() -> void:
	go("west", "6")
	await settle()
	go("up", "70")
	await follow("up the folded stair", [study.link_of("6", "70", "up")], 1)
	go("down", "6")
	await follow("down the folded stair", [study.link_of("70", "6", "down")], 1)
	check(app.rig.focus.distance_to(app.actor.global_position) < Grid.SIZE, "the camera came through the fold")
	go("east", "1")
	await settle()

func leave_checks() -> void:
	var plain := Walker.new(app.contexts)
	plain.camera_controller = app.camera_controller
	for id: String in app.catalogue.room_table.ids():
		if study.has(id):
			continue
		check(guide.walker.player_spot(id, "").is_equal_approx(plain.player_spot(id, "")), "room %s outside the study stands where today's game has it" % id)
		for direction: String in app.catalogue.room_table.exits(id):
			for to: String in app.catalogue.room_table.leads(id, direction):
				if not study.has(to):
					check_eq(guide.walker.step_way(id, to, direction), plain.step_way(id, to, direction), "the way %s from %s is today's" % [direction, id])
	guide.walker.pace = SLOW
	go("east", "5")
	await await_until(func() -> bool: return app.actor.global_position.distance_to(stop("1")) > 3.0, 10.0, "three metres east, then away")
	arrive("6")
	check(guide.walker.walked_link(app.actor) == null, "a jump ends the walk under way")
	app.actor.stroll(app.actor.position + Vector3(0.5, 0.0, 0.0), 1.0, 0.1)
	guide.walker.pace = QUICK
	go("up", "70")
	await follow("up the stair after a jump", [study.link_of("6", "70", "up")], 1)
	go("down", "6")
	await follow("and down", [study.link_of("70", "6", "down")], 1)
	arrive("5")
	app.actor.stroll(app.actor.position + Vector3(0.0, 0.0, 3.0), 1.0, 0.1)
	go("west", "1")
	go("north", "3")
	await follow("two steps from beside the stop", [study.link_of("5", "1", "west"), study.link_of("1", "3", "north")])
	arrive("5")
	go("west", "1")
	arrive("6")
	check(not guide.walker.due(app.actor).is_finite(), "a walk cut short has no end to be at")
	arrive("5")
	guide.walker.pace = SLOW
	go("west", "1")
	check(guide.walker.walked_link(app.actor) == study.link_of("5", "1", "west"), "the walk under way is the exit taken")
	go("up", "69")
	check(guide.walker.walked_link(app.actor) == null, "leaving the study ends the walk under way")
	guide.walker.pace = QUICK
	await settle()
	check(app.window.visible and not guide.stage.visible, "outside the study today's rooms are drawn")
	go("down", "1")
	await settle()
	check(app.actor.global_position.distance_to(stop("1")) < 0.05 and guide.stage.visible, "and the way back leads into the study")

func closed(pair: String) -> bool:
	var first: int = {"1-3": 0, "1-5": 2}[pair]
	check_eq(guide.stage.closed(first), guide.stage.closed(first + 1), "both edges of the door %s say the same" % pair)
	return guide.stage.closed(first)

func told(id: String, way: String) -> bool:
	return guide.ways_of(id).contains(way + ":")

func secret_checks() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	check(not closed("1-3") and not closed("1-5") and told("1", "north") and told("1", "east"), "known secret ways are open and told")
	policy.configure(app.catalogue, {}, true)
	for id: String in study.rooms:
		policy.visit(id)
	await settle()
	check(closed("1-3") and not told("1", "north") and not told("3", "south"), "a way secret from both sides is closed and not told")
	check(closed("1-5") and not told("1", "east"), "a way secret from this side only is closed and not told here")
	app.navigator.move_key("east", false)
	check_eq(app.body_view.body_room, "1", "and its key goes nowhere")
	arrive("3")
	await settle()
	check(closed("1-3") and closed("1-5"), "a third room does not give the way away")
	arrive("5")
	await settle()
	check(not closed("1-5") and told("5", "west"), "from the side that shows it the way is open and told")
	guide.walker.pace = SLOW
	go("west", "1")
	await settle()
	check(not closed("1-5"), "it stays open round the figure walking through")
	await follow("through a door secret from behind", [study.link_of("5", "1", "west")])
	await settle()
	check(closed("1-5") and not told("1", "east"), "and is closed again from its secret side")
	stair_checks()
	policy.configure(app.catalogue, {}, false)
	await settle()
	check(not closed("1-3") and not closed("1-5"), "and all open once known")

func stair_checks() -> void:
	var secret_up: Callable = func(id: String, way: String) -> bool: return id == "6" and way == "up"
	for seen: Array in [["6", false], ["1", false], ["70", true]]:
		guide.stage.show_known(secret_up, str(seen[0]), false)
		check_eq(guide.stage.road_shown(0), seen[1], "a road secret from below, seen from room %s" % seen[0])
	guide.stage.show_known(secret_up, "6", true)
	check(guide.stage.road_shown(0), "a road stays under the figure that walks it")
