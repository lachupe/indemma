# tier: fast
extends "res://tests/test_support.gd"

# A way the map lists that the game does not have (MAPEDIT.888: an UNMAPPED exit a broken mapping left, the user, 2026-11-16:
# "there is NO exit down here"): a room's overlay `no_exits` {direction: evidence} takes that way out of the room
# (LayoutPipeline.drop_no_exits() of no_exits_of()), and only that way.
#
#   ./run.sh --headless --script tests/no_exits_smoke.gd

func run() -> void:
	check(OverlaySchema.valid_value("no_exits", {"down": "broken mapping"}) and LayoutPipeline.valid_no_exits({"down": "x"}), "a direction and why is a valid no_exits")
	for odd: Variant in [{}, {"downward": "x"}, {"down": 3}, ["down"], "down", null]:
		check(not OverlaySchema.valid_value("no_exits", odd), "not a valid no_exits: %s" % [odd])
	var catalogue := MapCatalogue.new()
	catalogue.rooms = {"1": {"exits": {"down": {"flags": ["EXIT"], "to": []}, "east": {"flags": ["EXIT"], "to": ["2"]}}},
		"2": {"exits": {"west": {"flags": ["EXIT"], "to": ["1"]}}}}
	LayoutPipeline.drop_no_exits(catalogue, {"1": ["down"], "9": ["up"]})
	check(not (catalogue.rooms["1"]["exits"] as Dictionary).has("down"), "the listed way is taken out")
	check((catalogue.rooms["1"]["exits"] as Dictionary).has("east"), "the room's other ways stay")
	check((catalogue.rooms["2"]["exits"] as Dictionary).has("west"), "another room's ways stay")
	# The parsed rooms are shared (sibling(), the read-only parse of a test run, shared_parse()): dropping copies, never
	# changes them in place (FIX.590: "Dictionary is in read-only state" on every map load of a test run).
	var parsed := MapCatalogue.new()
	parsed.rooms = {"1": {"exits": {"down": {"flags": ["EXIT"], "to": []}, "east": {"flags": ["EXIT"], "to": ["2"]}}}}
	parsed.layout = MapLayout.new(parsed)
	var parsed_room: Dictionary = parsed.rooms["1"]
	for room: Dictionary in parsed.rooms.values():
		(room["exits"] as Dictionary).make_read_only()
		room.make_read_only()
	parsed.rooms.make_read_only()
	var other: MapCatalogue = parsed.sibling()
	LayoutPipeline.drop_no_exits(other, {"1": ["down"]})
	check(not (other.rooms["1"]["exits"] as Dictionary).has("down"), "the way is taken out of a catalogue over read-only rooms")
	check((other.layout.rooms["1"]["exits"] as Dictionary).has("east") and not (other.layout.rooms["1"]["exits"] as Dictionary).has("down"),
		"its layout reads the rooms without the way")
	check((parsed_room["exits"] as Dictionary).has("down") and (parsed.rooms["1"]["exits"] as Dictionary).has("down"),
		"the shared rooms keep the way: the next load reads the map as parsed")
	var kept_table: Dictionary = other.rooms
	LayoutPipeline.drop_no_exits(other, {"1": ["down"], "9": ["up"]})
	check(is_same(other.rooms, kept_table), "nothing left to drop keeps the rooms table")
	end_test(0)
