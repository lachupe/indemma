extends "res://tests/test_support.gd"

class Watching extends DiscoveryPolicy:
	var columns := WallColumns.new()
	var current: String = ""
	var asked: Dictionary[String, bool] = {}

	func _init(map: MapCatalogue) -> void:
		super(map)

	func drawn(id: String) -> bool:
		if not current.is_empty() and id != current and not asked.has(id):
			asked[id] = true
			columns.note_view(current, id)
		return super(id)

	func building_drawn(map: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
		var shown: bool = super(map, frame, cell)
		if not current.is_empty():
			columns.footprints.append([current, frame, cell, shown])
		return shown

var map: MapCatalogue
var overlay: MapOverlay
var buildings := BuildingIndex.new()
var ids: Array[String] = []
var path: String = ""

func run() -> void:
	path = OS.get_environment(WallColumns.TRIAL_ENV)
	if path.is_empty():
		check(false, "supply a scratch output path in " + WallColumns.TRIAL_ENV)
		end_test(1)
		return
	var loaded := open_baked_map(real_map_path())
	if not loaded.error.is_empty():
		end_test(1)
		return
	map = loaded.catalogue
	overlay = loaded.overlay
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	ids = map.room_table.ids()
	if not generate():
		check(false, "write wall trial " + path)
		end_test(1)
		return
	var policy := DiscoveryPolicy.new(map)
	map.discovery = policy
	policy.configure(map, {}, true)
	for id: String in ids:
		policy.seen[id] = true
	var hidden := prepared()
	if hidden == null:
		end_test(1)
		return
	check_eq(hidden.closures_made, 0, "the undiscovered world needs no live rows")
	check_all(hidden, "unfound")
	check_discovery(hidden, policy)
	check_partial(policy)
	policy.configure(map, {}, false)
	var revealed := prepared()
	if revealed == null:
		end_test(1)
		return
	check_all(revealed, "unrestricted")
	end_test(0)

func generate() -> bool:
	var began: int = Time.get_ticks_msec()
	var policy := Watching.new(map)
	map.discovery = policy
	policy.configure(map, {}, true)
	for id: String in ids:
		policy.seen[id] = true
	policy.columns.lay_out(ids)
	var made: int = 0
	for id: String in ids:
		if not map.drawn(id):
			continue
		policy.current = id
		policy.asked.clear()
		policy.columns.keep(id, ShellFacts.of(map, overlay, id, buildings))
		policy.current = ""
		made += 1
	var at: int = Time.get_ticks_msec()
	if made == 0 or not policy.columns.write_file(path, WallColumns.source(map)):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	print("WALL_WRITE rooms=%d make_ms=%d write_ms=%d bytes=%d views=%d footprints=%d" % [made, at - began, Time.get_ticks_msec() - at, file.get_length(),
		policy.columns.views.size(), policy.columns.footprints.size()])
	return true

func prepared() -> RoomFill:
	var fill := RoomFill.new()
	fill.prepare_walls = true
	fill._overlay = overlay
	fill._buildings = weakref(buildings)
	fill._to_close.assign(ids)
	fill.trial_path = path
	var done: bool = fill.close_some(map, -1, true)
	if not done or not fill.trial_loaded:
		check(false, "the trial loaded and prepared changed rows")
		return null
	print("WALL_PREPARED facts_ms=%d batches=%d repaired=%d" % [Time.get_ticks_msec() - fill.facts_from_ms, fill.facts_batches, fill.closures_made])
	return fill

func check_all(fill: RoomFill, mode: String) -> void:
	var checked: int = 0
	var different: int = 0
	var categories: Dictionary[String, int] = {}
	var examples: Dictionary[String, String] = {}
	var before: int = fill.closures_used
	for id: String in ids:
		if not map.drawn(id):
			continue
		var expected := ShellFacts.of(map, overlay, id, buildings)
		var got := fill.shell_facts(map, overlay, id, buildings)
		var mismatches: Array[String] = []
		if got.floor != expected.floor:
			mismatches.append("floor")
		if got.own != expected.own:
			mismatches.append("own")
		if got.toward != expected.toward:
			mismatches.append("toward")
		if got.deck_ways != expected.deck_ways:
			mismatches.append("deck_ways")
		for side: int in WallColumns.SIDES:
			if got.sides[side] == expected.sides[side]:
				continue
			mismatches.append("sides")
			for key: String in expected.sides[side]:
				if got.sides[side].get(key) != expected.sides[side][key]:
					mismatches.append("side." + key)
			if got.sides[side].size() != expected.sides[side].size():
				mismatches.append("side.fields")
		if not mismatches.is_empty():
			different += 1
			for key: String in mismatches:
				categories[key] = categories.get(key, 0) + 1
				if not examples.has(key):
					examples[key] = id
		checked += 1
	print("WALL_PARITY mode=%s rooms=%d different=%d categories=%s examples=%s" % [mode, checked, different, categories, examples])
	check(checked > 0 and different == 0, mode + " wall facts match the live rules")
	check_eq(fill.closures_used - before, checked, mode + " prepared every drawn room")

func check_discovery(fill: RoomFill, policy: DiscoveryPolicy) -> void:
	var secrets := BakedEdges.of(map).secret_sides()
	for key: String in secrets:
		var id := key.get_slice(":", 0)
		if not map.drawn(id):
			continue
		var side: int = secrets[key]
		var rooms: Array[String] = [id]
		rooms.append_array(DiscoveryNeighbours.beside(map, [id]))
		var keys: Array[String] = [id + ":" + str(side)]
		for other: String in map.layout.beside(id, side):
			keys.append(other + ":" + str((side + 2) % 4))
		for opening: String in keys:
			MapRoomView.listed_openings[opening] = true
		check_changed(fill, rooms, "listed")
		for opening: String in keys:
			MapRoomView.listed_openings.erase(opening)
		check_changed(fill, rooms, "unlisted")
		check(policy.learn(id, key.get_slice(":", 1)), "the concealed way is learned")
		check_changed(fill, rooms, "learned")
		var remembered := prepared()
		if remembered != null:
			check_changed(remembered, rooms, "remembered")
		return
	check(false, "no drawn secret face to test")

func check_partial(policy: DiscoveryPolicy) -> void:
	policy.configure(map, {}, true)
	for id: String in ids:
		if not map.drawn(id) and map.placed(id) and id.to_int() % 97 == 0:
			policy.visit(id)
	var partial := prepared()
	if partial == null:
		return
	check_all(partial, "partial")
	for id: String in policy.visited.keys():
		for other: String in map.layout.beside(id, 0):
			if not map.drawn(other) and map.placed(other):
				policy.visit(other)
				check_changed(partial, [id, other], "visited")
				return

func check_changed(fill: RoomFill, rooms: Array[String], mode: String) -> void:
	for id: String in rooms:
		if not map.drawn(id):
			continue
		var expected := ShellFacts.of(map, overlay, id, buildings, ShellFacts.listed_of(id))
		var got := fill.shell_facts(map, overlay, id, buildings)
		check(got.sides == expected.sides and got.floor == expected.floor and got.own == expected.own and got.toward == expected.toward and got.deck_ways == expected.deck_ways, mode + " room " + id)
