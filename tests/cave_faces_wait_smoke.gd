# tier: fast
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

const LIMIT_MSEC: int = 60000

var opened: BakedMapLoad.Loaded
var file: TileStore
var hung: Dictionary[String, int] = {}
var failed: bool = false
var slowest_ask: int = 0

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		return
	opened = open_baked_map(map_path)
	if not opened.error.is_empty():
		end_test(1)
		return
	file = TileStore.of(opened.catalogue)
	for id: String in opened.catalogue.room_table.ids():
		var lines: int = opened.overlay.resolve(opened.catalogue, id).get("hand", []).filter(func(line: Dictionary) -> bool: return line.get("anchor", "") == "wall").size()
		if lines > 0 and CaveRoomField.in_shell(file, id) != null:
			hung[id] = lines
	check(not hung.is_empty(), "the baked map has cave rooms with hung pieces")
	if hung.is_empty():
		end_test(1)
		return
	var first: String = hung.keys()[0]
	await check_arrives(first)
	await check_release(first)
	check_times()
	end_test(1 if failed else 0)

func open_window(id: String) -> MapWindow:
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(opened.catalogue, opened.overlay, id)
	return window

func settle_in_frames(window: MapWindow) -> void:
	var limit: int = Time.get_ticks_msec() + LIMIT_MSEC
	while not window.settled() and Time.get_ticks_msec() < limit:
		await process_frame
	check(window.settled(), "the window settles in frames")

func hung_drawn(view: Node) -> int:
	var count: int = 1 if view.has_meta("exact") and str(view.get_meta("anchor", "")) == "wall" else 0
	for child: Node in view.get_children():
		count += hung_drawn(child)
	return count

func check_arrives(first: String) -> void:
	file.forget_faces()
	var before: int = file.faces_made_on_main
	var window: MapWindow = open_window(first)
	await settle_in_frames(window)
	check(file.faces_made_on_main == before, "the main thread made no drawn faces in play: %d tiles" % (file.faces_made_on_main - before))
	var met: int = 0
	for id: String in window.views:
		if not hung.has(id):
			continue
		met += 1
		var view: MapRoomView = window.views[id]
		check(view.rung == RoomRung.PROPS, "%s, which waited for the walls, has its props" % id)
		check(hung_drawn(view) == hung[id], "%s draws all %d hung pieces, not %d" % [id, hung[id], hung_drawn(view)])
	check(met > 0, "the window holds a room with hung pieces")
	window.queue_free()
	await process_frame

func check_release(first: String) -> void:
	file.forget_faces()
	var window: MapWindow = open_window(first)
	var waiting: MapRoomView = null
	var limit: int = Time.get_ticks_msec() + LIMIT_MSEC
	while waiting == null and Time.get_ticks_msec() < limit:
		window.ladder.step(Time.get_ticks_usec() + 500)
		for id: String in window.views:
			if window.ladder.props_await_faces(window.views[id]):
				waiting = window.views[id]
				break
	check(waiting != null, "a room waits for the walls' triangles")
	if waiting == null:
		window.queue_free()
		return
	check(hung_drawn(waiting) == 0, "no piece is drawn in a room that waits")
	window.retire(waiting)
	window.erase_view(waiting.id)
	await settle_in_frames(window)
	limit = Time.get_ticks_msec() + LIMIT_MSEC
	while not window.ladder.idle() and Time.get_ticks_msec() < limit:
		await process_frame
	check(window.ladder.idle(), "the released room leaves no job and no queued props")
	check(window.ladder.rooms_awaiting_faces() == 0, "no room is waited for once the released one is gone")
	window.queue_free()
	await process_frame

func build_time(id: String, waited: bool) -> int:
	file.forget_faces()
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(opened.catalogue, opened.overlay, id)
	if waited:
		var from: int = Time.get_ticks_usec()
		var make: Callable = CaveDrawnRock.wanted(view, opened.catalogue, opened.overlay)
		slowest_ask = maxi(slowest_ask, Time.get_ticks_usec() - from)
		check(make.is_valid(), "%s waits for its walls" % id)
		if make.is_valid():
			var task: int = WorkerThreadPool.add_task(make)
			WorkerThreadPool.wait_for_task_completion(task)
	var made: int = file.faces_made_on_main
	var started: int = Time.get_ticks_usec()
	MapProps.build(view, opened.catalogue, opened.overlay)
	var built: int = Time.get_ticks_usec() - started
	if waited:
		check(file.faces_made_on_main == made, "%s: the props stage made no faces after the wait" % id)
	else:
		check(file.faces_made_on_main > made, "%s: built outside the window it unpacks at once" % id)
		check(hung_drawn(view) == hung[id], "%s: built outside the window its pieces are hung at once" % id)
	view.free()
	return built

func check_times() -> void:
	for id: String in hung:
		build_time(id, true)
	var cold: int = 0
	var waited: int = 0
	var cold_room: String = ""
	var waited_room: String = ""
	for id: String in hung:
		var one: int = build_time(id, false)
		if one > cold:
			cold = one
			cold_room = id
		var other: int = build_time(id, true)
		if other > waited:
			waited = other
			waited_room = id
	print("  longest main-thread props stage over %d hung rooms: %d us unpacking inside it (room %s), %d us waited for (room %s), asking for the walls at most %d us" % [hung.size(), cold, cold_room, waited, waited_room, slowest_ask])
