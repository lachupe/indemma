# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const HOUSE: String = "11532"
const BESIDE: String = "11533"
const ALONE: String = "37575"

class HiddenKnowledge extends RecordingKnowledge:
	var id: String
	var direction: String

	func way_unknown(map: MapCatalogue, room: String, way: String) -> bool:
		var answer: bool = super.way_unknown(map, room, way)
		if room != id or way != direction:
			return answer
		note([RecordingKnowledge.UNKNOWN, true, way, room, ""])
		return true

	func way_hidden(map: MapCatalogue, room: String, way: String) -> bool:
		var answer: bool = super.way_hidden(map, room, way)
		if room != id or way != direction:
			return answer
		note([RecordingKnowledge.HIDDEN, true, way, room, ""])
		return true

var failed: bool = false
var app: MapExplorer
var unlearnt: Array[PackedStringArray] = []

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

func unfound(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	return DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, direction) \
		and (ways == null or not ways.described(id, direction))

func count(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var described: int = 0
	var hidden: Dictionary = {"up": 0, "down": 0}
	var drawn: Dictionary = {"up": PackedStringArray(), "down": PackedStringArray()}
	var kept: Dictionary = {"up": PackedStringArray(), "down": PackedStringArray()}
	var shut_above: PackedStringArray = []
	var one_way: PackedStringArray = []
	var openly: PackedStringArray = []
	for id: String in catalogue.room_table.ids():
		for direction: String in ["up", "down"]:
			if not BakedRooms.visible(catalogue, id, direction) or not KnownWays.secret_of(catalogue, id, direction):
				continue
			if ways != null and ways.described(id, direction):
				described += 1
				if not KnownExits.drawn(catalogue, id, direction):
					openly.append(id)
				continue
			if not unfound(catalogue, id, direction):
				continue
			hidden[direction] += 1
			if KnownExits.drawn(catalogue, id, direction):
				drawn[direction].append(id)
			var vertical: Array[String] = []
			var anchors: Dictionary = DressingSite.anchors_of(catalogue, overlay, id, vertical)
			if direction in vertical or anchors.has("exit:" + direction):
				kept[direction].append(id)
			var back: String = BakedRooms.opposite(direction)
			for far: String in catalogue.room_table.leads(id, direction):
				if not id in catalogue.room_table.leads(far, back):
					one_way.append("%s %s" % [id, direction])
				elif catalogue.room_table.leads(far, back).size() != 1 or catalogue.room_table.leads(id, direction).size() != 1:
					unlearnt.append(PackedStringArray([id, direction, far]))
				elif unfound(catalogue, far, back):
					shut_above.append("%s %s" % [id, direction])
	print("Hidden ways not found: %d up, %d down; described openly: %d" % [hidden["up"], hidden["down"], described])
	print("  hidden at both ends: %d; no way back into it from the far end: %d %s; one of several ways in one direction: %d %s" % [
		shut_above.size(), one_way.size(), one_way.slice(0, 40), unlearnt.size(), unlearnt])
	check(hidden["up"] > 0 and hidden["down"] > 0, "There are hidden ways both up and down to count")
	for direction: String in ["up", "down"]:
		check(drawn[direction].is_empty(), "No room draws a hidden way %s not found: %d of %d do, %s" % [direction, drawn[direction].size(), hidden[direction], drawn[direction].slice(0, 8)])
		check(kept[direction].is_empty(), "No room keeps its dressing off a hidden way %s not found: %d of %d do, %s" % [direction, kept[direction].size(), hidden[direction], kept[direction].slice(0, 8)])
	check(openly.is_empty(), "A way its room's words describe stays drawn: %d are not, %s" % [openly.size(), openly.slice(0, 8)])

	var spaces: PackedStringArray = []
	for space: StringName in catalogue.layout.doors.front_ways:
		var front: Dictionary = catalogue.layout.front_way(space)
		var way: String = LocalSpaceRoot.vertical_of(front)
		if not way.is_empty() and unfound(catalogue, str(front.get("room", "")), way):
			spaces.append("%s %s %s" % [space, front.get("room", ""), way])
	print("  spaces whose way in is a hidden way up or down: %d %s" % [spaces.size(), spaces])

func refuses(row: Dictionary, knowledge: WayKnowledge, catalogue: MapCatalogue) -> bool:
	return row.get("asks", []).any(func(ask: Array) -> bool:
		return not RecordingKnowledge.same(knowledge, catalogue, ask[0], ask[1], ask[2], ask[3], ask[4]))

func rows(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	for pair: Array in [[HOUSE, "up"], ["774", "down"]]:
		var id: String = pair[0]
		var direction: String = pair[1]
		var shown: Dictionary = RoomEmit.entry(catalogue, overlay, id, RecordingKnowledge.new(), {}, {})
		var hiding := HiddenKnowledge.new()
		hiding.id = id
		hiding.direction = direction
		var other: Dictionary = RoomEmit.entry(catalogue, overlay, id, hiding, {}, {})
		check(not shown.is_empty() and not other.is_empty(), "%s: the room has a built row" % id)
		check(not refuses(shown, WayKnowledge.new(), catalogue) and refuses(shown, policy, catalogue),
			"%s %s: the row baked with every way shown serves only a player who sees that way" % [id, direction])
		check(refuses(other, WayKnowledge.new(), catalogue) and not refuses(other, policy, catalogue),
			"%s %s: a row baked with the way hidden serves only a player who has not found it" % [id, direction])

func told(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var picked: String = ""
	var row: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		if BakedRooms.visible(catalogue, id, "down") and policy.way_unknown(catalogue, id, "down") and ways.described(id, "down"):
			row = RoomEmit.entry(catalogue, overlay, id, RecordingKnowledge.new(), {}, {})
			if not row.is_empty():
				picked = id
				break
	check(not picked.is_empty(), "There is a built room with a hidden way down its words describe")
	if picked.is_empty():
		return
	check(not policy.way_hidden(catalogue, picked, "down"), "%s: a way down its words describe is not hidden" % picked)
	var asks: Array = row.get("asks", []).filter(func(ask: Array) -> bool: return ask[2] == "down" and ask[3] == picked)
	check(asks.any(func(ask: Array) -> bool: return ask[0] == RecordingKnowledge.HIDDEN), "%s: its row records the question whether the way is hidden" % picked)
	check(not refuses({"asks": asks}, policy, catalogue), "%s: the game accepts what its row asked of the way down" % picked)
	var knowledge: ProfileKnowledge = app.discovery.ports.session.knowledge()
	var undescribed: Array = [RecordingKnowledge.HIDDEN, false, "down", "774", ""]
	check(refuses({"asks": [undescribed]}, policy, catalogue), "774: a row with the undescribed way shown is refused before it is found")
	policy.enabled = false
	check(not refuses({"asks": [undescribed]}, policy, catalogue), "774: with discovery off the row with the way shown is accepted")
	policy.enabled = true
	app.discovery.learn_discovery_secret("774", "down", "searched")
	check(not refuses({"asks": [undescribed]}, policy, catalogue), "774: the same row is accepted once the way is found")
	knowledge.data["exits"] = {}
	policy.configure(catalogue, knowledge.data, true)
	plain_and_both(catalogue, overlay)

func plain_and_both(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var plain: String = ""
	var both: String = ""
	for id: String in catalogue.room_table.ids():
		if plain.is_empty() and BakedRooms.visible(catalogue, id, "down") and not KnownWays.secret_of(catalogue, id, "down"):
			plain = id
		if both.is_empty() and ["up", "down"].all(func(way: String) -> bool: return BakedRooms.visible(catalogue, id, way) and policy.way_hidden(catalogue, id, way)) \
				and not RoomEmit.entry(catalogue, overlay, id, RecordingKnowledge.new(), {}, {}).is_empty():
			both = id
		if not plain.is_empty() and not both.is_empty():
			break
	check(not plain.is_empty() and not both.is_empty(), "There are a plain way down and a built room with hidden ways up and down")
	if plain.is_empty() or both.is_empty():
		return
	check(not refuses({"asks": [[RecordingKnowledge.HIDDEN, false, "down", plain, ""]]}, policy, catalogue), "%s: the game accepts a row with its plain way down" % plain)
	var row: Dictionary = RoomEmit.entry(catalogue, overlay, both, RecordingKnowledge.new(), {}, {})
	for way: String in ["up", "down"]:
		check(row["asks"].has([RecordingKnowledge.HIDDEN, false, way, both, ""]), "%s: its row keeps the question of the way %s" % [both, way])
	check(refuses(row, policy, catalogue), "%s: its row with both ways shown is refused while they are unfound" % both)
	var recorder := RecordingKnowledge.new()
	recorder.way_hidden(catalogue, both, "up")
	recorder.way_hidden(catalogue, both, "down")
	recorder.sees_room(catalogue, both)
	check_eq(recorder.take().size(), 3, "%s: both ways and the room itself stay three questions" % both)

func stands(id: String, direction: String, when: String, shown: bool) -> void:
	var view: MapRoomView = app.window.views.get(id)
	if view == null:
		check(false, "%s, %s: the room is built" % [id, when])
		return
	var plan: Dictionary = Ceiling.plan_for(view, app.catalogue, app.overlay)
	var found: Array = [view.anchors.has("exit:" + direction), view.vertical_exits.has(direction),
		view.stair_frames.has(direction), app.walker.doors_of(id).has(direction),
		app.walker.stairwell_box(id, direction).has_volume(), view.find_child(RoomExits.WAY_ARROW + direction, true, false) != null]
	print("  %s %s, %s: anchor, listed, frame, walk, well, arrow %s; ceiling cut %s" % [id, direction, when, found, (plan["room_hole"] as Rect2).has_area()])
	if shown:
		check(found[0] and found[1] and found[2] and found[3], "%s, %s: the way %s is drawn and walked" % [id, when, direction])
	else:
		check(not true in found, "%s, %s: nothing of a way %s: %s" % [id, when, direction, found])
		if direction == "up":
			check(not (plan["room_hole"] as Rect2).has_area(), "%s, %s: the ceiling is whole" % [id, when])

func came_through(catalogue: MapCatalogue) -> void:
	var knowledge: ProfileKnowledge = app.discovery.ports.session.knowledge()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	for crossing: PackedStringArray in unlearnt:
		var id: String = crossing[0]
		var direction: String = crossing[1]
		var far: String = crossing[2]
		knowledge.data["exits"] = {}
		policy.configure(catalogue, knowledge.data, true)
		check(unfound(catalogue, id, direction), "%s %s: hidden before the way is walked" % [id, direction])
		app.discovery.learn_discovery_secret(far, BakedRooms.opposite(direction), "traversed", id)
		check(not unfound(catalogue, id, direction), "%s %s: found by coming through from %s" % [id, direction, far])
		policy.visit(far)
		policy.visit(id)
		await go(id)
		stands(id, direction, "come through", true)
	knowledge.data["exits"] = {}
	policy.configure(catalogue, knowledge.data, true)
	var unsure: PackedStringArray = []
	for from: String in catalogue.room_table.ids():
		for direction: String in catalogue.room_table.exits(from):
			for id: String in catalogue.room_table.leads(from, direction):
				if DiscoveryController.ways_into(catalogue, from, id, direction) != [direction]:
					unsure.append("%s %s" % [from, direction])
	check(unsure.is_empty(), "the way walked is the way taken: %d others, first %s" % [unsure.size(), unsure.slice(0, 6)])

func walk(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var far: String = catalogue.room_table.leads(HOUSE, "up")[0]
	check(unfound(catalogue, HOUSE, "up") and not unfound(catalogue, far, "down"), "%s: the way up is hidden, and open from %s" % [HOUSE, far])
	policy.visit(far)
	policy.visit(HOUSE)
	policy.visit(BESIDE)
	await go(far)
	stands(far, "down", "seen from the far end", true)
	await go(BESIDE)
	stands(HOUSE, "up", "seen from beside", false)
	app.discovery.learn_discovery_secret(far, "down", "traversed", HOUSE)
	await settle_scene()
	check(not unfound(catalogue, HOUSE, "up"), "%s: coming down, the way is found" % HOUSE)
	stands(HOUSE, "up", "found, seen from beside", true)


	check(unfound(catalogue, ALONE, "up"), "%s: its way up is hidden and not found" % ALONE)
	policy.visit(ALONE)
	await go(ALONE)
	stands(ALONE, "up", "standing, not found", false)
	app.discovery.learn_discovery_secret(ALONE, "up", "searched")
	await settle_scene()
	stands(ALONE, "up", "found where the player stands", true)
	var view: MapRoomView = app.window.views.get(ALONE)
	print("  %s, found: ceiling cut %s" % [ALONE, (Ceiling.plan_for(view, catalogue, app.overlay)["room_hole"] as Rect2).has_area()])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var fog: bool = policy.enabled
	policy.enabled = true
	count(catalogue, app.overlay)
	rows(catalogue, app.overlay)
	told(catalogue, app.overlay)
	await came_through(catalogue)
	await walk(catalogue)
	policy.enabled = fog
	print("Ways up and down smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
