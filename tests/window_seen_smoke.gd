# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "Room 1", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FOREST"]}, "exits": {}})
	return map

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, MapOverlay.new(), "1")
	var seen := WindowSeen.new()
	check(seen.differs(window), "a new WindowSeen differs from the window")
	seen.take(window)
	check(not seen.differs(window), "after take() the window is the same")
	check(seen.catalogue == window.catalogue and seen.overlay == window.overlay, "take() keeps the map and overlay")

	var overlay: MapOverlay = window.overlay
	window.overlay = MapOverlay.new()
	check(seen.differs(window), "another overlay differs")
	seen.take(window)
	check(not seen.differs(window), "taken again, the same")
	window.overlay = overlay
	check(seen.differs(window), "the first overlay back differs")
	seen.take(window)

	var origin: Vector3i = window.origin
	window.origin = origin + Vector3i(1, 0, 0)
	check(seen.differs(window), "another origin differs")
	seen.take(window)
	check(seen.origin == window.origin, "take() keeps the origin")
	window.origin = origin
	seen.take(window)

	var frame: StringName = window.active_frame
	window.active_frame = &"elsewhere"
	check(seen.differs(window), "another frame differs")
	seen.take(window)
	window.active_frame = frame
	check(seen.differs(window), "the frame back differs")
	seen.take(window)

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var on: bool = policy.enabled
	policy.enabled = not on
	check(seen.differs(window), "discovery turned %s differs" % ("off" if on else "on"))
	seen.take(window)
	check(not seen.differs(window), "taken with discovery changed, the same")
	policy.enabled = on
	seen.take(window)

	var revision: int = policy.map_revision
	policy.map_revision = revision + 1
	check(seen.differs(window), "something discovered differs")
	seen.take(window)
	check(not seen.differs(window), "taken after it, the same")

	var version: int = window.catalogue.layout.version
	window.catalogue.layout.version = version + 1
	check(seen.differs(window), "another layout version differs")
	seen.take(window)
	check(seen.version == version + 1 and not seen.differs(window), "take() keeps the layout version")

	seen.take(window)
	check(not seen.moved(window) and not seen.due(window), "taken, no counter moved and nothing is due")
	window.budget.begin_frame(FrameBudget.Mode.REST)
	window.views_changed()
	check(seen.moved(window) and seen.due(window) and seen.views_moved and not seen.rooms_moved,
		"a room shown or taken away is due, and says it was the views")
	check(not seen.moved(window), "asked once, the counters are noted")
	window.refresh("1")
	check(seen.due(window) and seen.rooms_moved, "a step is due, and says it was the rooms")
	window.refresh("1")
	window.budget.begin_frame(FrameBudget.Mode.STEP)
	check(seen.moved(window) and not seen.due(window), "in a step frame what moved waits")
	var refused: int = 1
	while not seen.due(window) and refused <= WindowSeen.WAIT_MOST:
		refused += 1
	check(refused == WindowSeen.WAIT_MOST, "and is served after %d frames refused whatever the frame: %d" % [WindowSeen.WAIT_MOST, refused])
	window.refresh("1")
	var stood: Vector3i = window.origin
	window.origin = stood + Vector3i(1, 0, 0)
	check(seen.due(window), "in another place nothing waits, in a step frame too")
	window.origin = stood
	window.budget.begin_frame(FrameBudget.Mode.REST)
	seen.take(window)
	seen.forget()
	check(seen.moved(window) and seen.differs(window), "forgotten, it differs again")

	window.free()
	print("window_seen_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
