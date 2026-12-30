# tier: map timeout=600
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const SolidArrivals = preload("res://bake/wall_facts/solid_arrivals.gd")
const REAL_MAP: String = "res://data/map"
const EVERY: int = 4
const SEED: int = 207

var overlay: MapOverlay = null

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	made_up_map()
	upright_ways()
	solid_arrivals()
	refused_files()
	real_map()
	end_test(0)

static func flat(walls: RoomWalls) -> String:
	return var_to_str([walls.sides, walls.floor, walls.own, walls.toward, walls.deck_ways])

func corridor(unfound: bool = false) -> MapCatalogue:
	var map := MapCatalogue.new()
	var ways: Dictionary = {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2", "east": "4"}, "4": {"west": "3"}}
	for id: String in ways:
		LayoutOrder.add_room(map, id, Vector3i(id.to_int(), 0, 0), "CAVERN", ways[id])
	for hidden: Array in [["2", "east"], ["3", "west"]]:
		map.room_table.change_exit(hidden[0], hidden[1], {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab"})
	bake_made_up(map, overlay)
	if unfound:
		map.begin_with(UnfoundWays.new())
	return map

func facts_of(map: MapCatalogue) -> WallFacts:
	var facts := WallFacts.new()
	facts.make(map, overlay, PackedStringArray())
	return facts

func written(facts: WallFacts, name: String) -> WallFacts:
	var path: String = test_path(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(facts.bytes())
	file.close()
	var back: WallFacts = WallFacts.read(path)
	DirAccess.remove_absolute(path)
	return back

func fitting(map: MapCatalogue, facts: WallFacts) -> Array[String]:
	var found: Array[String] = []
	for id: String in facts.columns.ids():
		if facts.fits(map, id):
			found.append(id)
	return found

func made_up_map() -> void:
	overlay = LayoutOrder.empty_overlay()
	var made: WallFacts = facts_of(corridor(true))
	check_eq(made.left_out.size(), 0, "every room of the corridor is written")
	var map: MapCatalogue = corridor()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var facts: WallFacts = written(made, "wall-facts.bin")
	check_eq(facts.error, "", "the file reads back")
	check_eq(facts.bytes(), made.bytes(), "and writes the same bytes again")
	check_eq(facts.hold_on(map), "", "it is of this map")
	check(WallFacts.held_on(map) == facts, "the map holds it")
	policy.configure(map, {}, true)
	for id: String in map.room_table.ids():
		policy.visit(id)
	check_eq(fitting(map, facts), ["1", "2", "3", "4"] as Array[String], "with every room entered and no secret found, every room fits")
	for id: String in map.room_table.ids():
		check_eq(flat(facts.columns.walls(id)), flat(ShellFacts.of(map, overlay, id)), "%s: the baked walls are the game's own" % id)
	for hidden: Array in [["2", 2], ["3", 0]]:
		var told: String = var_to_str(facts.columns.walls(str(hidden[0])).sides[hidden[1]])
		check(not told.contains("slab") and not told.contains("\"opening\": true") and not told.contains("\"door\": true"),
			"%s: the baked wall names no secret door" % hidden[0])
	check(["2", "east"] in facts.asked_ways("2") and facts.asked_ways("1").is_empty(), "a room by a secret says which, another says none")
	policy.learn("2", "east")
	check(facts.walls(map, "2") == null and facts.walls(map, "1") != null, "a room that no longer fits gets no baked walls")
	check_eq(fitting(map, facts), ["1", "4"] as Array[String], "the secret found, the rooms on both its sides are worked out by the game, the others are not")
	policy.configure(map, {}, false)
	check_eq(fitting(map, facts), ["1", "4"] as Array[String], "Discovery off knows every secret, so the rooms by one are worked out by the game")
	var other: MapCatalogue = made_up_catalogue({"1": {"exits": {}}})
	check(not facts.hold_on(other).is_empty(), "the facts of another map are refused")

func upright_ways() -> void:
	var unfound := UnfoundWays.new()
	unfound.vertical_way_hidden(corridor(), "1", "up")
	check(not unfound.beyond.is_empty(), "a wall that asks about a way up or down stops the step: the file cannot say it")

func arrival_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var ways: Dictionary = {"1": {"east": "2"}, "2": {"west": "1"}, "3": {"east": "2"}}
	for id: String in ways:
		LayoutOrder.add_room(map, id, Vector3i(id.to_int() * 3, 0, 0), "CAVERN", ways[id])
	bake_made_up(map, LayoutOrder.empty_overlay())
	return map

func solid_arrivals() -> void:
	var map: MapCatalogue = arrival_map()
	var arriving: Array[String] = []
	var others: Array[String] = []
	for id: String in map.room_table.ids():
		for side: int in 4:
			(arriving if ArrivalWalls.arrives(map, id, side) else others).append(ArrivalWalls.key_of(id, side))
	check(not arriving.is_empty() and not others.is_empty(), "a made-up room has a side where a one-way way arrives, and sides where none does")
	var key: String = arriving[0]
	check_eq(SolidArrivals.keys(map, pieces_header(key)), PackedStringArray([key]), "a closed kit wall where a way only arrives is solid")
	check_eq(SolidArrivals.keys(map, pieces_header(others[0])), PackedStringArray(), "not on a side where none arrives")
	check_eq(SolidArrivals.keys(map, pieces_header(key, {"entrances": {key: []}})), PackedStringArray(), "not where an entrance stands")
	check_eq(SolidArrivals.keys(map, pieces_header(key, {}, SidePiecesFile.KIT)), PackedStringArray(), "not where the side is not closed")
	check_eq(SolidArrivals.keys(map, pieces_header(key, {}, SidePiecesFile.CLOSED | SidePiecesFile.KIT, [])), PackedStringArray(), "not where the wall has no layout")
	check_eq(SolidArrivals.keys(map, pieces_header(key, {}, SidePiecesFile.CLOSED | SidePiecesFile.KIT, [0, []], -1)), PackedStringArray(), "not where the side has no wall")

func pieces_header(key: String, more: Dictionary = {}, flags: int = SidePiecesFile.CLOSED | SidePiecesFile.KIT, layout: Array = [0, []], wall: int = 0) -> Dictionary:
	return {"edges": [key], "side_index": {"flags": [flags], "walls": [wall], "layouts": [layout]}}.merged(more)

func refused_files() -> void:
	var made: WallFacts = facts_of(corridor(true))
	var nowhere: String = test_path("no-wall-facts.bin")
	var gone: String = WallFacts.read(nowhere).error
	check(gone.contains(nowhere) and gone.contains("run the bake"), "a missing file is refused by name: %s" % gone)
	var older: Dictionary = made.to_value()
	older["version"] = WallFacts.VERSION - 1
	check(WallFacts.new().take(older).contains("version"), "an older file is refused by its version")
	for part: String in ["columns", "rooms", "ways", "cells", "arrivals"]:
		var torn: Dictionary = made.to_value()
		torn.erase(part)
		check(not WallFacts.new().take(torn).is_empty(), "a file without its %s is refused" % part)
	var beyond: Dictionary = made.to_value().duplicate(true)
	var sides: PackedInt32Array = beyond["columns"]["side_at"]
	sides[0] = 1 << 20
	beyond["columns"]["side_at"] = sides
	check(WallFacts.new().take(beyond).contains("damaged"), "a side that points past the records is refused")

func compared(map: MapCatalogue, facts: WallFacts, when: String, every: int, whole: bool = false) -> void:
	var ids: Array[String] = facts.columns.ids()
	var fit: int = 0
	var asked: int = 0
	var off: Array[String] = []
	for at: int in range(0, ids.size(), every):
		if not map.placed(ids[at]):
			continue
		asked += 1
		if not facts.fits(map, ids[at]):
			continue
		fit += 1
		if flat(facts.columns.walls(ids[at])) != flat(ShellFacts.of(map, overlay, ids[at])):
			off.append(ids[at])
	print("Wall facts smoke: %s: %d of %d rooms fit, %d differ" % [when, fit, asked, off.size()])
	check(off.is_empty(), "%s: the baked walls that fit are the game's own: %d differ %s" % [when, off.size(), off.slice(0, 6)])
	check(fit > 0 and (fit == asked or not whole), "%s: the baked walls serve %d of %d rooms" % [when, fit, asked])

func real_map() -> void:
	var every: int = EVERY
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--every="):
			every = maxi(1, argument.trim_prefix("--every=").to_int())
	var laid: BakedMapLoad.Loaded = open_baked_map(REAL_MAP)
	if not laid.error.is_empty():
		return
	overlay = laid.overlay
	var map: MapCatalogue = laid.catalogue
	var facts: WallFacts = WallFacts.held_on(map)
	check(facts != null, "the game holds the baked walls once the map is open")
	print("Wall facts smoke: read in %.0f ms" % loaded_ms(laid))
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var ids: Array[String] = facts.columns.ids()
	policy.configure(map, {}, true)
	for id: String in ids:
		policy.visited[id] = true
	compared(map, facts, "nothing found, every room entered", every, true)
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	policy.configure(map, {}, true)
	for id: String in ids:
		if random.randf() < 0.9:
			policy.visited[id] = true
	for id: String in ids:
		for way: Array in facts.asked_ways(id):
			if random.randf() < 0.3:
				policy.learn(str(way[0]), str(way[1]))
	compared(map, facts, "some rooms entered, some secrets found", every)
	policy.configure(map, {}, false)
	compared(map, facts, "Discovery off", every)
	listed_opening(map, facts)

static func loaded_ms(laid: BakedMapLoad.Loaded) -> float:
	return float(laid.timings["wall_facts_ms"])

func listed_opening(map: MapCatalogue, facts: WallFacts) -> void:
	var fill := RoomFill.new()
	var at: int = facts.columns.ids().find_custom(func(room: String) -> bool:
		return map.drawn(room) and facts.fits(map, room) and facts.columns.walls(room).sides[1][ShellFacts.SEGMENTED] == false \
			and not bool(facts.columns.walls(room).sides[1][ShellFacts.OPENING]))
	check(at >= 0, "a room of the map has a closed north side")
	var id: String = facts.columns.ids()[at]
	check_eq(flat(fill.shell_facts(map, overlay, id)), flat(facts.columns.walls(id)), "%s: the game takes the baked walls" % id)
	check_eq(fill.closures_baked, 1, "and works nothing out")
	MapRoomView.listed_openings[id + ":1"] = true
	var opened: RoomWalls = fill.shell_facts(map, overlay, id)
	MapRoomView.listed_openings.erase(id + ":1")
	check(bool(opened.sides[1][ShellFacts.OPENING]), "%s: a listed opening opens the side whatever the file says" % id)
	check(not bool(fill.shell_facts(map, overlay, id).sides[1][ShellFacts.OPENING]), "%s: and it closes again with the listing gone" % id)
