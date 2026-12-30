# tier: fast
extends "res://tests/test_support.gd"

# DoorState (src/runtime/features/door_state.gd): whether the doors of the room the body stands in are open or shut, as MUME
# says, read from fake packages put on the link (MumeLink.receive() for a frame as MMapper sends it, feed() for
# its payload), with DoorState's own state after each and what the room panel writes (InfoBar.exits_text(), filled by
# MapExplorer.update_room_details(), which asks DoorState.is_open()). The review of 2026-10-01 found no test for the
# class (archive: reviews/2026-10-01-tests-and-process.md (git tag docs-archive-2026-10-21), section 3); doors_smoke drives it for the leaves it swings
# (their angles, the swing away, the opened sides, a hatch built later) and is left as it is.
#
# 1. The readers alone (static): direction_of(), exit_open(), exit_states().
# 2. DoorState on a made-up explorer (StubApp: a link, a window that builds nothing, a catalogue of one room, and a
#    count of how often the panel is asked to write itself), so that its state is checked with no world behind it:
#    nothing before a Room.Info; an arrival (an open way, a shut door, a locked one, a secret one found open, a named
#    one, an entry that is no exit); MUME's id as JSON's float and as a String; the same room restated; Room.UpdateExits
#    opening, shutting, taking away (`false`) and adding a way; the gap of a second between a door's swings (a change
#    inside it waits, two that cancel swing nothing, one that stands swings late); a room left with a swing waiting,
#    and entered again; a Room.Info with no id; MMapper.Session.State; payloads that are not what they should be;
#    the panel asked to write itself only while it shows the body's room or the room just left.
# 3. DoorState in the explorer (scenes/world.tscn, no map: a made-up hall with a plain way north, a named door east,
#    a locked one south, a named secret one west, an unnamed secret one up and an unnamed door down): the panel's
#    three lines with no session, after an arrival, a door unlocked and opened, a secret found and shut again, a door
#    shut while it waits out its gap; the panel showing another room than the body's; the room left; the session gone;
#    a way MUME lists where the map has a wall (DoorState.openings, MapRoomView.listed_openings).
# (Part 4, two named rooms of adra.xml, was removed: it pinned the map's rooms; parts 2 and 3 hold the same rules on made-up rooms.)
#
#   ./run.sh --headless --script tests/door_state_smoke.gd                            (parts 1 to 3)

const DoorState = preload("res://src/runtime/features/door_state.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")

## A little over DoorState.SWING_GAP_MS: how far the test moves its own clock (DoorState.clock) on to pass a gap. The
## gaps were waited out by the engine's clock, and the checks failed under load (landings blocked, 2026-10-01).
const GAP_MS: int = 1150
## The test's clock, in milliseconds.
var fake_ms: int = 100000

var failed: bool = false
var app: Node3D

## What DoorState reads of the explorer through Contexts, and no more: the link it listens to, the window whose new rooms it dresses,
## the catalogue and the room the panel shows, and the call that writes the panel.
class CountedDoors extends DoorState:
	var lookups: int = 0

	func leaves_of(direction: String) -> Array[Array]:
		lookups += 1
		return super.leaves_of(direction)

class StubApp extends Node:
	var link := OfflineLink.new()
	var window := MapWindow.new()
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	var current: String = ""
	var written: int = 0

	func update_room_details() -> void:
		written += 1

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_readers()
	await check_state()
	check_sources()
	await check_panel()
	print("Door state smoke: %s, %d checks" % ["FAILED" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

# --- 1. The readers -------------------------------------------------------------------------------------------

func check_readers() -> void:
	var short: Array = []
	for key: String in ["n", "e", "s", "w", "u", "d"]:
		short.append(DoorState.direction_of(key))
	check(short == ["north", "east", "south", "west", "up", "down"], "MUME's n, e, s, w, u, d are the map's directions: %s" % [short])
	check(DoorState.direction_of("N") == "north" and DoorState.direction_of("North") == "north" and DoorState.direction_of("down") == "down"
		and DoorState.direction_of("UP") == "up", "in capitals and written out too")
	check(DoorState.direction_of("").is_empty() and DoorState.direction_of("x").is_empty() and DoorState.direction_of("northeast").is_empty()
		and DoorState.direction_of("ne").is_empty() and DoorState.direction_of("north ").is_empty(), "and anything else is no direction")
	check(DoorState.exit_open({}) and DoorState.exit_open({"id": 7}) and DoorState.exit_open({"flags": []}) and DoorState.exit_open({"flags": ["door"]})
		and DoorState.exit_open({"name": "gate", "flags": ["door", "hidden"]}), "A way with no flags, or with a door not said to be closed, is open")
	check(not DoorState.exit_open({"flags": ["closed"]}) and not DoorState.exit_open({"flags": ["door", "closed", "locked"]}),
		"A way flagged closed is shut, locked or not")
	check(DoorState.exit_open({"flags": ["locked"]}) and DoorState.exit_open({"flags": "closed"}) and DoorState.exit_open({"flags": ["CLOSED"]}),
		"Only the word closed in a list of flags shuts it: locked alone, a flag that is not a list and CLOSED in capitals read as open")
	var states: Dictionary[String, bool] = DoorState.exit_states({"n": {"id": 2}, "e": {"flags": ["closed"]}, "up": {"flags": []},
		"x": {"id": 9}, "s": false, "w": "wall", "d": null})
	check(states == {"north": true, "east": false, "up": true}, "exit_states() keeps the ways that are entries, by the map's direction: %s" % [states])
	check(DoorState.exit_states(null).is_empty() and DoorState.exit_states([]).is_empty() and DoorState.exit_states("n").is_empty()
		and DoorState.exit_states({}).is_empty(), "and nothing of what is not a dictionary of ways")
	check(DoorState.SWING_GAP_MS == 1000 and DoorState.OPPOSITE["up"] == "down" and DoorState.OPPOSITE.size() == 6 and DoorState.DIRECTIONS.size() == 6,
		"A door swings at most once a second; six directions, each with its opposite")

# --- 1b. Every source of a door's open state reaches the one state a drawer asks (is_open(), `changed`) -------

func check_sources() -> void:
	var stub := StubApp.new()
	stub.add_child(stub.window)
	stub.add_child(stub.link)
	stub.catalogue = MapCatalogue.new()
	stub.catalogue.room_table.add(room_record("1", {"room_id": "1", "server_id": "100", "name": "Hall", "exits": {}}))
	bake_made_up(stub.catalogue)
	stub.current = "1"
	var doors: DoorState = DoorState.new()
	var contexts := Contexts.new()
	contexts.session.link = stub.link
	contexts.map.bind_ports(func() -> MapCatalogue: return stub.catalogue, func() -> MapOverlay: return stub.overlay,
		func() -> MapWindow: return stub.window)
	contexts.map.host_current = func() -> String: return stub.current
	contexts.ui.host_update_room_details = stub.update_room_details
	doors.bind_contexts(contexts)
	doors.clock = func() -> int: return fake_ms
	root.add_child(stub)
	stub.add_child(doors)
	var link: OfflineLink = stub.link
	var told: Array[int] = [0]
	doors.changed.connect(func() -> void: told[0] += 1)
	var turned: Array[int] = [0]
	doors.lock_turned.connect(func(_direction: String) -> void: turned[0] += 1)
	var shut: Dictionary = {"id": 103, "name": "gate", "flags": ["door", "closed"]}
	var ajar: Dictionary = {"id": 103, "name": "gate", "flags": ["door"]}
	var sources: Dictionary = {
		"Room.Info": [["Room.Info", {"id": 100, "exits": {"e": ajar}}], ["Room.Info", {"id": 100, "exits": {"e": shut}}]],
		"Room.UpdateExits": [["Room.UpdateExits", {"e": ajar}], ["Room.UpdateExits", {"e": shut}]],
		"MMapper.Room.Door": [["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "open", "since": 5, "by": "other side"}]}],
			["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "closed", "since": 6}]}]]}
	link.feed([["Room.Info", {"id": 100, "exits": {"e": shut}}]])
	check(not doors.is_open("100", "east"), "the sources: the door starts shut")
	for source: String in sources:
		var before: int = told[0]
		link.feed([sources[source][0]])
		check(doors.is_open("100", "east") and told[0] > before, "%s says the door is open: the one state is open and its followers are told" % source)
		before = told[0]
		link.feed([sources[source][1]])
		check(not doors.is_open("100", "east") and told[0] > before, "%s says it is shut: the one state is shut and its followers are told" % source)
	for state: String in ["locked", "iced", "blocked", "molten"]:
		link.feed([["Room.UpdateExits", {"e": ajar}], ["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": state}]}]])
		check(not doors.is_open("100", "east"), "MUME printed the door %s: shut" % state)
	check(turned[0] == 0, "a door found locked, with no one named as turning it, sounds no lock: %d" % turned[0])
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "closed", "since": 8}]}]])
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "locked", "since": 9, "by": "Stolb"}]}]])
	check(turned[0] == 1, "a door somebody locked sounds one lock: %d" % turned[0])
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "locked", "since": 9, "by": "Stolb"}]}]])
	check(turned[0] == 1, "and not again when the package is restated: %d" % turned[0])
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "closed", "since": 10}]}]])
	check(turned[0] == 2, "a door unlocked sounds one lock: %d" % turned[0])
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "broken"}]}]])
	check(doors.is_open("100", "east"), "a door broken in is a way with nothing to shut")
	link.feed([["MMapper.Room.Door", {"room": 100, "doors": [{"dir": "e", "state": "unknown"}]}]])
	check(doors.is_open("100", "east"), "a state the lines do not say leaves the door as it stood")
	link.feed([["Room.UpdateExits", {"e": shut}], ["MMapper.Room.Door", {"room": 200, "doors": [{"dir": "e", "state": "open"}]}]])
	check(not doors.is_open("100", "east") and not doors.is_open("200", "east"), "what MUME printed of another room opens no door of this one")
	link.feed([["Room.Info", {"id": 200, "exits": {"e": shut}}]])
	check(doors.is_open("200", "east"), "the package that came ahead of its room's Room.Info stands on arrival: seen open in the exits line")
	link.feed([["MMapper.Room.Door", {"room": 200, "doors": [{"state": "open", "name": "hatch"}]}]])
	check(doors.is_open("200", "east") and not doors.is_open("200", "up"), "a door the package gives no side opens no way")
	stub.free()

# --- 2. The state, on a made-up explorer ---------------------------------------------------------------------

## The frame MMapper would send: the package's name, a blank and its JSON.
static func frame(package: String, payload: Variant) -> String:
	return package + " " + JSON.stringify(payload)

func check_state() -> void:
	var stub := StubApp.new()
	stub.add_child(stub.window)
	stub.add_child(stub.link)
	stub.catalogue = MapCatalogue.new()
	stub.catalogue.room_table.add(room_record("1", {"room_id": "1", "server_id": "100", "name": "Hall", "exits": {}}))
	stub.catalogue.room_table.add(room_record("2", {"room_id": "2", "server_id": "200", "name": "Yard", "map_position_enu": [0, 6, 0], "exits": {}}))
	var cells: Dictionary = {"north": Vector3i(0, 1, 0), "east": Vector3i(1, 0, 0), "south": Vector3i(0, -1, 0),
		"west": Vector3i(-1, 0, 0), "up": Vector3i(0, 0, 1)}
	var next: int = 3
	for direction: String in cells:
		add_room(stub.catalogue, str(next), cells[direction])
		join(stub.catalogue, "1", direction, str(next))
		next += 1
	bake_made_up(stub.catalogue)
	stub.current = "1"
	var doors := CountedDoors.new()
	var contexts := Contexts.new()
	contexts.session.link = stub.link
	contexts.map.bind_ports(func() -> MapCatalogue: return stub.catalogue, func() -> MapOverlay: return stub.overlay,
		func() -> MapWindow: return stub.window)
	contexts.map.host_current = func() -> String: return stub.current
	contexts.ui.host_update_room_details = stub.update_room_details
	doors.bind_contexts(contexts)
	doors.clock = func() -> int: return fake_ms
	root.add_child(stub)
	stub.add_child(doors)
	var link: OfflineLink = stub.link
	var swung_seen: Array[int] = [0]
	doors.swung.connect(func(_direction: String, _opened: bool) -> void: swung_seen[0] += 1)
	check(doors.name == "DoorState" and doors.room.is_empty() and doors.open.is_empty() and doors.swings == 0,
		"DoorState starts knowing no room and no door")
	check(not doors.is_open("100", "east") and not doors.is_open("", "east") and not doors.is_open("", ""), "and every door is shut until it is seen open")
	link.feed([["Room.UpdateExits", {"e": {"id": 103, "name": "gate"}}]])
	check(doors.room.is_empty() and doors.open.is_empty() and doors.listed.is_empty() and stub.written == 0, "A Room.UpdateExits before any Room.Info is dropped")
	link.receive(frame("Room.Info", {"id": 100, "name": "Hall", "exits": {
		"n": {"id": 101},
		"e": {"id": 103, "name": "gate", "flags": ["door", "closed"]},
		"s": {"id": 104, "name": "vault", "flags": ["door", "closed", "locked"]},
		"w": {"id": 105, "name": "panel", "flags": ["door", "hidden"]},
		"u": {"id": 106, "name": "trapdoor", "flags": ["door"]},
		"d": false,
		"x": {"id": 999}}}))
	check(doors.lookups == 3, "arrival resolves each of three open directions once")
	print("Open directions 3, leaf lookups on arrival %d" % doors.lookups)
	check(doors.room == "100", "A Room.Info names the body's room, MUME's id read as a whole number: \"%s\"" % doors.room)
	check(doors.open == {"north": true, "east": false, "south": false, "west": true, "up": true},
		"An open way, a shut door, a locked one, a secret found open and a named one open: %s" % [doors.open])
	check(doors.shown == doors.open and doors.swings == 0 and doors.waiting.is_empty() and doors.swung_at.is_empty(),
		"On arrival the doors are put where MUME says at once, with no swing: %s, %d swings" % [doors.shown, doors.swings])
	check(swung_seen[0] == 0, "and the swung signal is not emitted on arrival: %d" % swung_seen[0])
	check(doors.listed == {"north": true, "east": true, "south": true, "west": true, "up": true},
		"The ways MUME lists, shut ones too; `false` and a key that is no direction are not among them: %s" % [doors.listed])
	check(doors.is_open("100", "north") and doors.is_open("100", "west") and doors.is_open("100", "up")
		and not doors.is_open("100", "east") and not doors.is_open("100", "south") and not doors.is_open("100", "down"),
		"is_open() says so, and a way MUME did not speak of is shut")
	check(not doors.is_open("200", "north") and not doors.is_open("", "north") and not doors.is_open("100", "n"),
		"Nothing is known of any other room, and the direction is the map's word, not MUME's letter")
	check(stub.written == 1, "The panel, showing the body's room, is written once: %d" % stub.written)
	check(doors.openings.is_empty(), "No side is opened where the map has the way MUME lists")
	link.feed([["Room.Info", {"id": 100, "exits": {
		"n": {"id": 101},
		"e": {"id": 103, "name": "gate", "flags": ["door"]},
		"s": {"id": 104, "name": "vault", "flags": ["door", "closed", "locked"]},
		"w": {"id": 105, "name": "panel", "flags": ["door", "hidden"]},
		"u": {"id": 106, "name": "trapdoor", "flags": ["door"]}}}]])
	check(doors.room == "100" and doors.open["east"] and doors.shown["east"] and doors.swings == 1 and doors.swung_at.has("east"),
		"The room restated with the gate open swings it, once: %d" % doors.swings)
	check(not doors.open["south"] and doors.open["north"] and doors.swung_at.size() == 1 and stub.written == 2,
		"and leaves the rest; the panel is written again, once: %d" % stub.written)
	link.feed([["Room.Info", {"id": 100.0, "exits": {
		"n": {"id": 101},
		"e": {"id": 103, "name": "gate", "flags": ["door"]},
		"s": {"id": 104, "name": "vault", "flags": ["door", "closed", "locked"]},
		"w": {"id": 105, "name": "panel", "flags": ["door", "hidden"]},
		"u": {"id": 106, "name": "trapdoor", "flags": ["door"]}}}]])
	check(doors.swings == 1 and stub.written == 2, "The same said again changes nothing")
	check(swung_seen[0] == 1, "the swung signal came once for the one real swing and not for the restatement: %d" % swung_seen[0])
	link.feed([["Room.UpdateExits", {"e": {"id": 103, "name": "gate", "flags": ["door", "closed"]}}]])
	check(not doors.open["east"] and not doors.is_open("100", "east") and doors.shown["east"] and doors.waiting == {"east": true} and doors.swings == 1,
		"A Room.UpdateExits shutting the gate at once after its swing: shut as MUME says, the leaf waiting out its second")
	check(stub.written == 3, "and the panel is written at once: %d" % stub.written)
	link.feed([["Room.UpdateExits", {"e": {"id": 103, "name": "gate", "flags": ["door"]}}]])
	check(doors.open["east"] and doors.waiting == {"east": true} and doors.swings == 1 and stub.written == 4, "Opened again inside the gap: still one swing waiting")
	fake_ms += GAP_MS
	doors.advance()
	check(doors.waiting.is_empty() and doors.swings == 1 and doors.shown["east"],
		"When the gap has passed the door stands where MUME left it, open, and did not swing: %d swings" % doors.swings)
	link.feed([["Room.UpdateExits", {"e": {"id": 103, "name": "gate", "flags": ["door", "closed"]}}]])
	check(doors.swings == 2 and not doors.shown["east"] and doors.waiting.is_empty(), "A change after the gap swings at once: %d" % doors.swings)
	link.feed([["Room.UpdateExits", {"e": {"id": 103, "name": "gate", "flags": ["door"]}}]])
	check(doors.swings == 2 and doors.open["east"] and not doors.shown["east"] and doors.waiting.has("east"), "A change inside the gap waits")
	fake_ms += GAP_MS
	doors.advance()
	check(doors.swings == 3 and doors.shown["east"] and doors.waiting.is_empty(), "and swings when the gap has passed: %d" % doors.swings)
	check(swung_seen[0] == doors.swings, "the swung signal came once for each swing drawn: %d of %d" % [swung_seen[0], doors.swings])
	var before: int = doors.swings
	link.feed([["Room.UpdateExits", {"w": false}]])
	check(not doors.open["west"] and not doors.listed.has("west") and not doors.shown["west"] and doors.swings == before + 1,
		"A way Room.UpdateExits takes away (a secret door shut again) is a door shut, swung, and no longer listed: %s" % [doors.listed])
	link.feed([["Room.UpdateExits", {"d": {"id": 107, "name": "hatch", "flags": ["door", "closed"]}}]])
	check(doors.listed.has("down") and doors.open.has("down") and not doors.open["down"] and doors.swings == before + 1,
		"A way it adds shut is listed and shut, with no swing")
	link.feed([["Room.UpdateExits", {"d": {"id": 107, "name": "hatch", "flags": ["door"]}}]])
	check(doors.is_open("100", "down") and doors.swings == before + 2, "and opened, it swings")
	var written: int = stub.written
	link.feed([["Room.UpdateExits", {"n": {"id": 101}, "x": {"id": 5}, "": false}]])
	link.feed([["Room.UpdateExits", null]])
	link.feed([["Room.UpdateExits", "east"]])
	link.feed([["Room.UpdateExits", [{"e": false}]]])
	check(doors.swings == before + 2 and stub.written == written and doors.open["north"] and doors.open["east"],
		"A way restated as it was, a key that is no direction and a payload that is no dictionary change nothing")
	link.feed([["Char.Vitals", {"hp": 1}]])
	link.feed([["Room.Chars.Set", []]])
	check(doors.room == "100" and doors.swings == before + 2, "Other packages are not DoorState's")
	link.feed([["Room.Info", {"id": 100, "exits": {"n": {"id": 101}, "e": {"id": 103, "name": "gate", "flags": ["door"]},
		"s": {"id": 104, "name": "vault", "flags": ["door", "closed", "locked"]}, "d": {"id": 107, "name": "hatch", "flags": ["door"]}}}]])
	check(not doors.open["up"] and not doors.listed.has("up") and doors.listed.size() == 4 and doors.swings == before + 3,
		"The room restated without its way up: the trapdoor is shut and no longer listed: %s" % [doors.listed])
	link.feed([["Room.UpdateExits", {"d": {"id": 107, "name": "hatch", "flags": ["door", "closed"]}}]])
	check(doors.waiting.has("down"), "A swing waits (the hatch shut inside its gap)")
	before = doors.swings
	written = stub.written
	link.feed([["Room.Info", {"id": "200", "name": "Yard", "exits": {"w": {"id": 100, "name": "gate", "flags": ["door"]}}}]])
	check(doors.room == "200" and doors.open == {"west": true} and doors.shown == {"west": true} and doors.listed == {"west": true},
		"Another room is an arrival: only its own doors are known (an id given as a String is taken as it stands): %s" % [doors.open])
	check(doors.waiting.is_empty() and doors.swung_at.is_empty() and doors.swings == before, "with nothing waiting and no swing")
	check(not doors.is_open("100", "east") and not doors.is_open("100", "north") and doors.is_open("200", "west"), "Nothing is kept of the room left")
	check(stub.written == written + 1, "The panel, still showing the room left, is written once more, shut: %d" % (stub.written - written))
	link.feed([["Room.Info", {"id": 100, "exits": {"d": {"id": 107, "name": "hatch", "flags": ["door"]}}}]])
	fake_ms += GAP_MS
	doors.advance()
	check(doors.room == "100" and doors.swings == before and doors.shown == {"down": true} and doors.open == {"down": true},
		"Back in the room before the gap has passed, the swing left waiting is not drawn: %d swings, %s" % [doors.swings - before, doors.shown])
	stub.current = "2"
	written = stub.written
	link.feed([["Room.UpdateExits", {"d": {"id": 107, "name": "hatch", "flags": ["door", "closed"]}}]])
	check(stub.written == written and not doors.is_open("100", "down"), "While the panel shows another room a door of the body's does not write it")
	stub.current = "nowhere"
	link.feed([["Room.UpdateExits", {"d": {"id": 107, "name": "hatch", "flags": ["door"]}}]])
	check(stub.written == written and doors.is_open("100", "down"), "nor while it shows a room the map does not have")
	stub.current = "1"
	link.feed([["Room.Info", {"name": "Darkness", "exits": {"n": {"id": 1}}}]])
	check(doors.room.is_empty() and doors.open.is_empty() and doors.shown.is_empty() and doors.listed.is_empty() and not doors.is_open("", "north"),
		"A Room.Info with no id leaves no room known, and its ways are not kept")
	link.feed([["Room.Info", {"id": 100, "exits": {"n": {"id": 101}}}]])
	link.feed([["Room.Info", {"id": null, "exits": {"n": {"id": 1}}}]])
	check(doors.room.is_empty(), "nor does one whose id is null")
	link.feed([["Room.Info", {"id": 100, "exits": {"n": {"id": 101}}}]])
	var dropped_before: int = link.decoder.dropped()
	link.feed([["Room.Info", "not a dictionary"]])
	check(doors.room == "100" and doors.listed.has("north") and link.decoder.dropped() == dropped_before + 1,
		"one that is no dictionary is dropped at the edge and changes nothing")
	link.feed([["Room.Info", {"id": 102}]])
	check(doors.room == "102" and doors.open.is_empty() and doors.listed.is_empty(), "A Room.Info with no exits is a room with no way known")
	link.feed([["Room.Info", {"id": 100}]])
	check(doors.room == "100" and doors.open.is_empty() and doors.listed.is_empty(), "and so is the room before, come back to with none")
	before = doors.swings
	link.feed([["Room.Info", {"id": 100, "exits": {"e": {"id": 103, "name": "gate", "flags": ["door"]}}}]])
	check(doors.is_open("100", "east") and doors.swings == before + 1, "whose gate, said open after, swings")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected"}]])
	check(doors.room == "100" and doors.is_open("100", "east"), "MMapper.Session.State with MUME connected keeps the doors")
	link.feed([["MMapper.Session.State", "nonsense"]])
	check(doors.room == "100", "and one that is no dictionary is left alone")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected"}]])
	check(doors.room.is_empty() and doors.open.is_empty() and doors.shown.is_empty() and doors.listed.is_empty() and not doors.is_open("100", "east"),
		"MUME gone under MMapper: every door is forgotten")
	link.feed([["Room.Info", {"id": 100, "exits": {"e": {"id": 103, "name": "gate", "flags": ["door"]}}}]])
	link.feed([["MMapper.Session.State", {"role": "observing"}]])
	check(doors.room.is_empty(), "and so with a state that names no upstream")
	link.feed([["Room.Info", {"id": 100, "exits": {"e": {"id": 103, "name": "gate", "flags": ["door"]}}}]])
	doors.forget()
	doors.forget()
	check(doors.room.is_empty() and doors.open.is_empty() and doors.waiting.is_empty(), "forget(), the explorer's hook for a link gone, twice over")
	link.feed([["Room.Info", {"id": 200, "exits": {"n": {"id": 101}}}]])
	check(doors.openings == {"2:1": true}, "A way MUME lists and the baked room lacks opens that side: %s" % [doors.openings])
	var edges: Variant = stub.catalogue.get_meta(BakedEdges.HELD)
	stub.catalogue.set_meta(BakedEdges.HELD, BakedEdges.new())
	link.feed([["Room.Info", {"id": 200, "exits": {"n": {"id": 101}, "e": {"id": 102}}}]])
	check(doors.openings.is_empty(), "No side is opened on a map with no baked edge table: %s" % [doors.openings])
	stub.catalogue.set_meta(BakedEdges.HELD, edges)
	add_room(stub.catalogue, "8", Vector3i(0, 12, 0))
	link.feed([["Room.Info", {"id": 508, "exits": {"n": {"id": 101}}}]])
	check(doors.room == "508" and doors.openings.is_empty(), "No side is opened in a room added after the bake: %s" % [doors.openings])
	link.feed([["Room.Info", {"id": 999, "exits": {"n": {"id": 101}}}]])
	check(doors.room == "999" and doors.openings.is_empty(), "No side is opened where the room is not on the map: %s" % [doors.openings])
	await freed_before_dressed(stub.window)
	stub.queue_free()
	await process_frame

func freed_before_dressed(window: MapWindow) -> void:
	await process_frame
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	var gone := MapRoomView.new()
	window.add_child(gone)
	gone.free()
	await process_frame
	await process_frame
	OS.remove_logger(errors)
	check(errors.lines.is_empty(), "A room view freed before it is dressed logs no engine error: %s" % [errors.lines])

# --- 3. The panel, in the explorer -----------------------------------------------------------------------------

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String = "INDOORS") -> void:
	map.index_room({"room_id": id, "server_id": str(500 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func join(map: MapCatalogue, a: String, direction: String, b: String, door: bool = false, name: String = "", door_flags: Array = []) -> void:
	for pair: Array in [[a, direction, b], [b, DoorState.OPPOSITE[direction], a]]:
		map.room_table.set_exit(pair[0], pair[1], {"flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": door_flags.duplicate(),
			"door_name": name, "outgoing": [pair[2]]})

func panel() -> String:
	return app.hud.info.exits_text()

## Whether the way of `view` out of `direction` draws nothing now: the window of a way is empty when its door is open (WayObject), and holds its leaf
## when shut (the hinge face draws the leaf; the other face's window stays empty behind it, so this reads the way's drawn faces together).
func shown_empty(view: MapRoomView, direction: String) -> bool:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.shown == WayObject.LEAF and not WayFixture.swung_open(way):
			return false
	return true

## The panel's first line, the exits.
func exits_line() -> String:
	return panel().get_slice("\n", 0)

func check_panel() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(0, 1, 0))
	add_room(map, "3", Vector3i(1, 0, 0))
	add_room(map, "4", Vector3i(0, -1, 0))
	add_room(map, "5", Vector3i(-1, 0, 0))
	add_room(map, "6", Vector3i(0, 0, 1))
	add_room(map, "7", Vector3i(0, 0, -1))
	join(map, "1", "north", "2")
	join(map, "1", "east", "3", true, "gate")
	join(map, "1", "south", "4", true, "vault", ["NEED_KEY"])
	join(map, "1", "west", "5", true, "panel", ["HIDDEN"])
	join(map, "1", "up", "6", true, "", ["HIDDEN"])
	join(map, "1", "down", "7", true)
	add_room(map, "8", Vector3i(0, 6, 0))
	add_room(map, "9", Vector3i(1, 6, 0))
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	app.hud.menu.registry.set_developer(true)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	app.window.configure(map, overlay, "1")
	app.body_view.place_synced(MapMatch.CONFIRMED)
	app.navigator.confirm_room("1", true)
	for frame_index: int in range(30): await process_frame
	var doors: DoorState = app.get_node_or_null("DoorState")
	check(doors != null and doors.ctx == app.contexts, "The explorer keeps a DoorState, bound to its contexts")
	if doors == null:
		return
	var shut: String = "Exits: north, [east], [south], [west], [up], [down]\nw: panel, u: door\nFlags: hidden:w,u · needkey:s"
	check(panel() == shut, "With no session every door is written shut, in square brackets, a secret one too (HUD v1 round 4), the secret ones by name (FEAT.27), and the flags:\n%s" % panel())
	check(not app.discovery.discovery_door_open("1", "east") and not doors.is_open("501", "east"), "and none is open")
	app.link.feed([["Room.Info", {"id": 501, "name": "Room 1", "exits": {
		"n": {"id": 502},
		"e": {"id": 503, "name": "gate", "flags": ["door"]},
		"s": {"id": 504, "name": "vault", "flags": ["door", "closed", "locked"]},
		"d": {"id": 507, "flags": ["door", "closed"]}}}]])
	check(exits_line() == "Exits: north, (east), [south], [west], [up], [down]",
		"An arrival: the open gate in parentheses, the locked door, the secrets MUME does not list and the shut door in brackets: " + exits_line())
	check(panel().get_slice("\n", 1) == "w: panel, u: door" and panel().get_slice("\n", 2) == "Flags: hidden:w,u · needkey:s",
		"The doors' names and the flags are the map's, whatever MUME says")
	check(doors.room == "501" and doors.swings == 0 and app.discovery.discovery_door_open("1", "east") and not app.discovery.discovery_door_open("1", "south"),
		"The explorer's own question (discovery_door_open) reads the same state")
	var near: MapRoomView = app.window.views.get("1")
	var far: MapRoomView = app.window.views.get("3")
	var gate: Array = app.window.shown_copy("1", 2)
	check(near != null and far != null and WayObject.open_at(near, "east") and WayObject.open_at(far, "west") and not WayObject.open_at(near, "south") and not WayObject.open_at(near, "down")
		and not gate.is_empty() and shown_empty(gate[0], Grid.SIDES[gate[1]]) and not shown_empty(near, "south"),
		"and the windows stand so: the gate open from both rooms and empty, the vault shut with its leaf in it, the door down shut")
	app.link.feed([["Room.UpdateExits", {"s": {"id": 504, "name": "vault", "flags": ["door"]}}]])
	check(exits_line() == "Exits: north, (east), (south), [west], [up], [down]" and doors.swings == 1, "The vault unlocked and opened: " + exits_line())
	app.link.feed([["Room.UpdateExits", {"w": {"id": 505, "name": "panel", "flags": ["door", "hidden"]}}]])
	check(exits_line() == "Exits: north, (east), (south), (west), [up], [down]" and doors.listed.has("west"), "The secret door west found open: " + exits_line())
	app.link.feed([["Room.UpdateExits", {"w": false}]])
	check(exits_line() == "Exits: north, (east), (south), [west], [up], [down]" and not doors.listed.has("west"),
		"and gone from MUME's exits, shut again, at once though its leaf waits out its second: " + exits_line())
	check(doors.waiting.has("west") and doors.shown["west"], "(the leaf waits: %s)" % [doors.waiting])
	app.link.feed([["Room.UpdateExits", {"u": {"id": 506, "flags": ["door", "hidden"]}, "d": {"id": 507, "flags": ["door"]}}]])
	check(exits_line() == "Exits: north, (east), (south), [west], (up), (down)", "The unnamed secret door up and the door down opened in one message: " + exits_line())
	app.link.feed([["Room.Info", {"id": 501, "name": "Room 1", "exits": {
		"n": {"id": 502}, "e": {"id": 503, "name": "gate", "flags": ["door"]}, "s": {"id": 504, "name": "vault", "flags": ["door", "closed", "locked"]}}}]])
	check(exits_line() == "Exits: north, (east), [south], [west], [up], [down]", "The room restated: what it no longer lists is shut: " + exits_line())
	app.navigator.confirm_room("3", true)
	check(panel() == "Exits: [west]", "The room across the open gate, shown while the body is in the hall, writes the gate shut: only the body's room is known:\n" + panel())
	app.link.feed([["Room.UpdateExits", {"e": {"id": 503, "name": "gate", "flags": ["door", "closed"]}}]])
	check(panel() == "Exits: [west]" and not doors.is_open("501", "east"), "and a door of the body's room shutting leaves it as it is")
	app.navigator.confirm_room("1", true)
	check(exits_line() == "Exits: north, [east], [south], [west], [up], [down]", "Back on the body's room the panel has the gate shut: " + exits_line())
	app.link.feed([["Room.UpdateExits", {"e": {"id": 503, "name": "gate", "flags": ["door"]}}]])
	check(exits_line() == "Exits: north, (east), [south], [west], [up], [down]", "and open again: " + exits_line())
	app.link.feed([["Room.Info", {"id": 503, "name": "Room 3", "exits": {"w": {"id": 501, "name": "gate", "flags": ["door"]}}}]])
	check(panel() == shut, "The room left is written shut again:\n" + panel())
	check(doors.room == "503" and doors.is_open("503", "west") and not doors.is_open("501", "east"), "and DoorState knows the new room alone")
	app.navigator.confirm_room("3", true)
	check(panel() == "Exits: (west)", "The room the body is in now writes the gate open:\n" + panel())
	near = app.window.views.get("3")
	var shown_gate: Array = app.window.shown_copy("3", 0)
	check(near != null and WayObject.open_at(near, "west") and not shown_gate.is_empty() and shown_empty(shown_gate[0], Grid.SIDES[shown_gate[1]]), "and its window is empty, the door open")
	app.link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected"}]])
	check(panel() == "Exits: [west]" and doors.room.is_empty(), "MUME gone: the gate is written shut:\n" + panel())
	check(near != null and not WayObject.open_at(near, "west"), "and its door shut")
	app.link.feed([["Room.Info", {"id": 503, "name": "Room 3", "exits": {"w": {"id": 501, "name": "gate", "flags": ["door"]}}}]])
	check(panel() == "Exits: (west)", "Open again on the next Room.Info")
	app.session_controller.on_link_state("disconnected")
	check(panel() == "Exits: [west]" and doors.room.is_empty() and doors.open.is_empty(), "The link gone: shut, and forgotten:\n" + panel())
	app.body_view.place_synced(MapMatch.CONFIRMED)
	app.navigator.confirm_room("8", true)
	for frame_index: int in range(6): await process_frame
	check(panel() == "Exits: none mapped", "A hall the map gives no way out of: " + panel())
	app.link.feed([["Room.Info", {"id": 508, "name": "Room 8", "exits": {"e": {"id": 509}}}]])
	check(doors.openings == {"8:2": true, "9:0": true} and MapRoomView.listed_openings.has("8:2") and MapRoomView.listed_openings.has("9:0"),
		"A way east MUME lists and the map walls is an opening in that side of both rooms: %s" % [doors.openings])
	check(doors.is_open("508", "east") and panel() == "Exits: none mapped", "DoorState has it open; the panel writes the map's exits, and has none: " + panel())
	app.link.feed([["Room.UpdateExits", {"e": false}]])
	check(doors.openings.is_empty() and MapRoomView.listed_openings.is_empty(), "Taken away, the side is a wall again: %s" % [MapRoomView.listed_openings])
	app.link.feed([["Room.UpdateExits", {"e": {"id": 509}, "u": {"id": 999}}]])
	check(doors.openings == {"8:2": true, "9:0": true}, "Listed again with a way up the map lacks: only a side is opened: %s" % [doors.openings])
	app.link.feed([["MMapper.Session.State", {"upstream": "disconnected"}]])
	for frame_index: int in range(4): await process_frame
	check(doors.openings.is_empty() and MapRoomView.listed_openings.is_empty(), "and nothing is kept once MUME is gone")

class EngineErrors extends Logger:
	var lines: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if not rationale.begins_with("FAIL: ") and not code.begins_with("FAIL: "):
			lines.append("%s %s" % [code, rationale])
