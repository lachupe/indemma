# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const TOWN_LONG: int = 20

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func set_word(word: String) -> void:
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY], null if word.is_empty() else word)

func ring_of(window: MapWindow, id: String) -> float:
	var apart: Vector2 = (window.catalogue.layout.centre_of(id) - window.catalogue.layout.centre_of(window.current)).abs()
	return maxf(apart.x, apart.y)

func farthest(window: MapWindow, rooms: Array) -> float:
	var most: float = 0.0
	for id: String in rooms:
		most = maxf(most, ring_of(window, id))
	return most

func in_order(window: MapWindow) -> bool:
	var last: float = 0.0
	for id: String in window.pending:
		var ring: float = ring_of(window, id)
		if ring < last:
			return false
		last = ring
	return true

func beside_lead(window: MapWindow) -> bool:
	var past: bool = false
	for id: String in window.pending:
		var beside: bool = ring_of(window, id) <= MapWindow.BESIDE_CELLS
		if beside and past:
			return false
		past = past or not beside
	return true

func run() -> void:
	var widest: int = 0
	var narrowest: int = 1 << 20
	for word: String in GraphicsSettings.PROP_CHOICES:
		widest = maxi(widest, DrawReach.window_cells(word))
		narrowest = mini(narrowest, DrawReach.window_cells(word))
	var laptop: String = GraphicsSettings.PRESETS["laptop"]["props"]
	var full: String = GraphicsSettings.PRESETS["full"]["props"]
	var least: String = GraphicsSettings.PRESETS["minimum"]["props"]
	check(DrawReach.window_cells(laptop) < DrawReach.window_cells(full) and DrawReach.window_cells(least) <= DrawReach.window_cells(laptop)
		and narrowest >= 1, "the laptop preset's window is smaller than Full's, Minimum's no larger: %d < %d" % [
			DrawReach.window_cells(laptop), DrawReach.window_cells(full)])
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var span: int = widest + 2
	var middle: String = ""
	var count: int = 0
	for y: int in range(-span, span + 1):
		for x: int in range(-span, span + 1):
			count += 1
			add_room(map, str(count), Vector3i(x, y, 0))
			if x == 0 and y == 0:
				middle = str(count)
	bake_made_up(map, overlay)
	set_word(full)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, middle)
	check(window.radius == DrawReach.window_cells(full) and window.limit >= (window.radius * 2 + 1) * (window.radius * 2 + 1),
		"the window's reach is the preset's row: %d cells, %d rooms at most" % [window.radius, window.limit])
	check(not window.pending.is_empty() and window.pending[0] == middle, "the body's own room leads the queue, before any other (ADRs 0313, 0317)")
	check(not window.pending.is_empty() and in_order(window) and beside_lead(window),
		"the fill is nearest first from the body: %d rooms waiting" % window.pending.size())
	var wide: int = window.desired.size()
	check(farthest(window, window.desired) > float(DrawReach.window_cells(laptop)) + 0.5, "Full builds past the laptop's reach")
	set_word(laptop)
	await process_frame
	await process_frame
	check(window.radius == DrawReach.window_cells(laptop) and window.desired.size() < wide
		and farthest(window, window.desired) <= float(window.radius) + 0.5,
		"the row changed while running: the window holds %d rooms (%d before), none past %d cells" % [window.desired.size(), wide, window.radius])
	check(farthest(window, window.views.keys()) <= float(window.radius) + 0.5, "no room past the new reach stays built")
	window.pending.reverse()
	window.beside_first()
	check(beside_lead(window), "the rooms beside the body never wait behind a room farther off, whatever the order was")
	window.nearest_first()
	check(in_order(window), "and nearest first puts any order back by rings")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	check(window.views.size() == window.desired.size(), "the smaller window fills whole: %d rooms" % window.views.size())
	window.radius = 2
	window.refresh(window.current)
	check(window.radius == 2 and farthest(window, window.desired) <= 2.5, "a reach set by hand (a test, a probe) wins over the row")
	window.radius = DrawReach.window_cells(full)
	window.refresh(window.current)
	var far: Array[String] = []
	for id: String in window.pending.slice(window.pending.size() - 5):
		far.append(id)
	var before: Array[String] = window.pending.duplicate()
	window.reach_preload.hint_moves(far)
	window.reach_preload.into_first()
	check(far.size() == 5 and window.pending.slice(0, 4) == far.slice(0, 4) and window.pending.size() == before.size()
		and window.pending.duplicate().filter(func(id: String) -> bool: return id in before).size() == before.size(),
		"the line's next four pending rooms come first, in the line's order, and no room is lost or added: %s" % [window.pending.slice(0, 6)])
	window.refresh(window.current)
	check(window.pending.is_empty() or not window.pending.has(window.current) or window.pending[0] == window.current,
		"after a refresh the body's own room is still first if it is pending")
	window.queue_free()
	await process_frame
	check_town()
	set_word("")
	await process_frame
	print("Window reach smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_town() -> void:
	var rooms: Dictionary = {"1": {"cell": Vector3i(0, 0, 0), "exits": {"north": "100"}}}
	var members: Array[String] = []
	var positions: Dictionary = {}
	for x: int in range(TOWN_LONG):
		var id: String = str(100 + x)
		var exits: Dictionary = {}
		if x > 0:
			exits["west"] = str(99 + x)
		if x < TOWN_LONG - 1:
			exits["east"] = str(101 + x)
		if x == 0:
			exits["south"] = "1"
		rooms[id] = {"cell": Vector3i(50 + x, 50, 0), "exits": exits}
		members.append(id)
		positions[id] = {"local": {"space": "town", "at": [x, 0, 0], "origin": "hand"}}
	var map: MapCatalogue = made_up_catalogue(rooms)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": members, "front": "1 north", "origin": "hand",
		"display": "instance", "name": "A town of its own"}}), null, positions)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	check(map.layout.frame_of("100") == &"town", "the made-up town is a space of its own")
	for word: String in GraphicsSettings.PROP_CHOICES:
		set_word(word)
		var window := MapWindow.new()
		root.add_child(window)
		window.configure(map, overlay, "100")
		if DrawReach.whole_storey(word):
			check(window.desired.size() == TOWN_LONG, "%s: in a town of its own the window holds its whole storey: %d of %d rooms" % [
				word, window.desired.size(), TOWN_LONG])
		else:
			check(window.desired.size() < TOWN_LONG and farthest(window, window.desired) <= float(window.radius) + 0.5,
				"%s: in a town of its own the window holds no room past its %d cells, as on open land: %d rooms" % [
					word, window.radius, window.desired.size()])
		window.queue_free()
