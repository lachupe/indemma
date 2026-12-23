# tier: fast
extends "res://tests/test_support.gd"

const SIDE: int = 9
const HOUSES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(3, 1), Vector2i(5, 1), Vector2i(7, 1), Vector2i(1, 4), Vector2i(3, 4),
	Vector2i(5, 4), Vector2i(7, 4), Vector2i(3, 7), Vector2i(5, 7)]
const AWAY := Vector2i(200, 0)
const FRAMES_MOST: int = 600

var failed: bool = false
var in_work: Dictionary[int, WeakRef] = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var catalogue := village()
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up village's layout is baked")
	one_lid_a_turn(catalogue, overlay)
	leave_and_return(catalogue, overlay)
	house_in_steps(catalogue, overlay)
	frame_put_away(catalogue, overlay)
	works_ended()
	await over_the_frames(catalogue, overlay)
	end_test(1 if failed else 0)

func at(cell: Vector2i) -> String:
	return str(100 + cell.x * 20 + cell.y)

func village() -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	var ways: Dictionary[String, Vector2i] = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}
	for x: int in SIDE:
		for y: int in SIDE:
			var cell := Vector2i(x, y)
			var housed: bool = HOUSES.has(cell)
			var exits: Dictionary = {}
			for direction: String in ways:
				var next: Vector2i = cell + ways[direction]
				if next.x < 0 or next.y < 0 or next.x >= SIDE or next.y >= SIDE or (housed or HOUSES.has(next)) and direction != ("south" if housed else "north"):
					continue
				exits[direction] = {"flags": ["EXIT"], "outgoing": [at(next)], "door_name": "", "door_flags": [], "fields": {}}
			catalogue.index_room({"room_id": at(cell), "server_id": "", "name": "House" if housed else "Street", "attributes": {}, "map_position_enu": [x, y, 0],
				"fields": {"terrain": ["INDOORS" if housed else "CITY"], "description": ["Plain walls and a floor."],
					"sundeath": ["NO_SUNDEATH" if housed else "SUNDEATH"]}, "exits": exits})
	catalogue.index_room({"room_id": at(AWAY), "server_id": "", "name": "Far Street", "attributes": {}, "map_position_enu": [AWAY.x, AWAY.y, 0],
		"fields": {"terrain": ["CITY"], "description": ["A street far off."], "sundeath": ["SUNDEATH"]}, "exits": {}})
	return catalogue

func window_at(catalogue: MapCatalogue, overlay: MapOverlay, cell: Vector2i, reach: int = SIDE) -> MapWindow:
	var window := MapWindow.new()
	root.add_child(window)
	window.radius = reach
	window.configure(catalogue, overlay, at(cell))
	return window

func village_keys(window: MapWindow) -> Dictionary[String, bool]:
	var keys: Dictionary[String, bool] = window.roofing.keys_of(window.views)
	keys.merge(window.roofing.keys_of(window.far_rooms))
	return keys

func waiting_keys(window: MapWindow) -> Array[String]:
	var keys: Array[String] = []
	for job: WindowRoofs.LidJob in window.roofing.waiting_lids():
		if not window.roofing.roofs.has(job.key):
			keys.append(job.key)
	return keys

func one_lid_a_turn(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_at(catalogue, overlay, HOUSES[0])
	window.set_process(false)
	window.refresh(at(HOUSES[0]))
	var own: String = window.buildings.key_of(at(HOUSES[0]))
	window.ladder.settle()
	var built: Array[String] = []
	built.assign(window.views.keys())
	window.update_boundaries_near(built)
	window.follow_far()
	check(window.roofing.roofs.keys() == [own], "once the rooms are built only the house the body stands in is up: %s" % [window.roofing.roofs.keys()])
	var turns: int = 0
	var ring: float = -1.0
	while window.roofing.lids_waiting() and turns < HOUSES.size() * 4:
		var next: WindowRoofs.LidJob = window.roofing.waiting_lids()[0]
		check(next.ring >= ring, "the nearest house is built first: %s at %.1f after %.1f" % [next.key, next.ring, ring])
		ring = next.ring
		for id: String in window.shown_near():
			var key: String = window.buildings.key_of(id)
			check(key.is_empty() or window.roofing.roofs.has(key) or not window.roofing.roofs_dirty.has(key), "%s keeps its far shape until its house stands" % id)
		var before: int = window.roofing.roofs.size()
		check(window.roofing.sync_dirty_roofs(0) == 1 and window.roofing.roofs.size() <= before + 1, "a turn with no time left builds one lid")
		turns += 1
	check(not window.roofing.lids_waiting() and window.roofing.roofs.size() == HOUSES.size() and village_keys(window).size() == HOUSES.size(), "all %d houses stand after %d turns: %d" % [
		HOUSES.size(), turns, window.roofing.roofs.size()])
	check(window.shown_near().size() == window.views.size(), "every room built near is shown once its house stands")
	root.remove_child(window)
	window.free()

func turns_until_drawn(window: MapWindow, key: String, old: MapRoof) -> int:
	var turns: int = 0
	while window.roofing.roofs_dirty.has(key) and turns < FRAMES_MOST:
		var others: int = window.roofing.roofs.size()
		window.roofing.sync_dirty_roofs(0)
		if window.roofing.roofs_dirty.has(key):
			check(window.roofing.draft != null and window.roofing.drafted.key == key and window.roofing.roofs.size() == others, "only the house being made is in work")
			check(window.roofing.roofs.get(key) == old, "the old house stands until the new one is made")
		turns += 1
		OS.delay_msec(1)
	return turns

func note_work(window: MapWindow) -> void:
	var house: HouseDraft = window.roofing.draft
	if house != null and house.task >= 0:
		in_work[house.task] = weakref(house)

func works_ended() -> void:
	check_eq(in_work.size(), 2, "two houses were given up while a worker laid them out")
	for task: int in in_work:
		var ended: bool = in_work[task].get_ref() == null
		check(ended, "with its window gone a house given up in work is let go of by the workers too")
		if not ended:
			Workers.wait(task)

func house_in_steps(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_at(catalogue, overlay, Vector2i(0, 0))
	window.set_process(false)
	window.ladder.settle()
	window.follow_far()
	var key: String = window.roofing.waiting_lids()[0].key
	var file: String = DirAccess.get_files_at(HouseKitCrown.PLOT_FOLDER)[0]
	var crowns: Dictionary = BuildingIndex.resolved(catalogue, "crowns")
	var anchor: String = str(window.buildings.building(key)["anchor"])
	crowns[anchor] = TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + file))
	check(turns_until_drawn(window, key, null) > 1, "a planned house takes more than one turn")
	var first: MapRoof = window.roofing.roofs.get(key)
	check(first != null and first.labels.has("HouseKitCrown") and window.roofing.draft == null, "then it stands as planned")
	print("a planned house stands up in %.1f ms, its lid, footing and far shape with it" % (window.roofing.longest_lid_usec / 1000.0))
	if first != null:
		window.roofing.renew_roof(first)
		turns_until_drawn(window, key, first)
		check(window.roofing.roofs.get(key) != null and window.roofing.roofs.get(key) != first, "a house made again takes the old one's place")
		window.roofing.renew_roof(window.roofing.roofs[key])
		window.roofing.sync_dirty_roofs(0)
		note_work(window)
		window.settle_now()
		check(window.roofing.draft == null and not window.roofing.lids_waiting() and window.roofing.roofs.has(key), "settling leaves no house in work")
	crowns.erase(anchor)
	root.remove_child(window)
	window.free()

func frame_put_away(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_at(catalogue, overlay, Vector2i(0, 0))
	window.set_process(false)
	window.ladder.settle()
	window.follow_far()
	var key: String = window.roofing.waiting_lids()[0].key
	var crowns: Dictionary = BuildingIndex.resolved(catalogue, "crowns")
	var anchor: String = str(window.buildings.building(key)["anchor"])
	crowns[anchor] = TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + DirAccess.get_files_at(HouseKitCrown.PLOT_FOLDER)[0]))
	window.roofing.sync_dirty_roofs(0)
	check(window.roofing.draft != null, "a planned house is in work")
	note_work(window)
	var none: Dictionary[String, bool] = {}
	window.switch_frame(&"elsewhere", 0, none)
	check(window.roofing.draft == null and window.roofing.drafted == null, "a frame put away takes no house in work with it")
	window.refresh(at(Vector2i(0, 0)))
	window.settle_now()
	check(window.roofing.roofs.has(key) and window.settled(), "back in the frame the house stands")
	crowns.erase(anchor)
	root.remove_child(window)
	window.free()

func leave_and_return(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_at(catalogue, overlay, Vector2i(0, 0), 2)
	window.set_process(false)
	window.refresh(at(Vector2i(0, 0)))
	window.settle_now()
	var key: String = window.buildings.key_of(at(HOUSES[0]))
	check(window.roofing.roofs.has(key), "the house by the start stands")
	window.refresh(at(AWAY))
	window.settle_now()
	check(not window.roofing.roofs.has(key) and not window.roofing.stands(key), "a house left behind is taken down and does not count as standing")
	window.refresh(at(Vector2i(0, 0)))
	window.update_boundaries_near(window.ladder.settle())
	check(window.views.has(at(HOUSES[0])) and window.roofing.roofs_dirty.has(key), "on returning in the same frame its room is built and the house waits")
	check(not window.shown_near().has(at(HOUSES[0])) and not window.drawn_whole(), "until it stands its far shape is kept and the window is not whole")
	window.settle_now()
	check(window.roofing.roofs.has(key) and window.shown_near().has(at(HOUSES[0])) and window.drawn_whole(), "then it stands and the window is whole")
	root.remove_child(window)
	window.free()

func over_the_frames(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var window := window_at(catalogue, overlay, Vector2i(4, 0))
	window.refresh(at(Vector2i(4, 0)))
	check(window.roofing.roofs.is_empty(), "arriving on the street builds no house in the same frame: %d" % window.roofing.roofs.size())
	var frames: int = 0
	while not window.settled() and frames < FRAMES_MOST:
		frames += 1
		await process_frame
	check(window.settled() and waiting_keys(window).is_empty() and window.roofing.roofs.size() == HOUSES.size(),
		"the village ends whole within %d frames: %d of %d houses" % [frames, window.roofing.roofs.size(), HOUSES.size()])
	print("%d houses over %d frames; the longest lid %.1f ms, building %s" % [window.roofing.roofs.size(), frames, window.roofing.longest_lid_usec / 1000.0,
		window.roofing.longest_lid])
	var inside: String = at(HOUSES[2])
	window.refresh(inside)
	check(window.roofing.roofs.has(window.buildings.key_of(inside)), "the house the body enters stands at once")
	root.remove_child(window)
	window.queue_free()
