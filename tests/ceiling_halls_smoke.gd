# tier: fast
extends "res://tests/test_support.gd"

# One ceiling over an open space (RoomCeiling.join_open_rooms(), FIX.691; the user in Gabil Felak, 2026-11-28: "Some rooms had higher, some
# rooms had lower ceiling. In the same cavern"), no map. Two rooms of a read hall whose ceiling is out of sight, and round them:
#   - a room open onto the hall, saying no height, of the same walls: one ceiling with it, under its dark;
#   - a shop (the map's SHOP flag) open onto it, and a room behind a door: their own ceilings;
#   - a room of other walls (masonry) open onto it, and one saying its own height: their own;
#   - a room open onto the joined room only: not reached (one step);
#   - a hall with a rise: a room open onto it takes the rise;
#   - a room a cave shell roofs (FIX.1701) is not joined to a hall of kit ceilings, nor a kit room to a hall the shell roofs; a ceiling
#     towards a shell's room is not run through: it is closed down to the height of the walls.
#
#   ./run.sh --headless --script tests/ceiling_halls_smoke.gd

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func room(id: String, name: String, position: Array, exits: Dictionary, doors: Array = [], mobflags: Array = []) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": ["CITY"], "description": ["A place."], "sundeath": ["NO_SUNDEATH"], "mobflag": mobflags}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT", "DOOR"] if direction in doors else ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room(room("1", "Great Cavern", [0, 0, 0], {"east": "2", "north": "4", "south": "5"}, ["south"]))
	map.index_room(room("2", "Great Cavern", [1, 0, 0], {"west": "1", "east": "3", "north": "6", "south": "7"}))
	map.index_room(room("3", "The Pool", [2, 0, 0], {"west": "2", "east": "8"}))
	map.index_room(room("4", "A Shop", [0, 1, 0], {"south": "1"}, [], ["SHOP"]))
	map.index_room(room("5", "Store Room", [0, -1, 0], {"north": "1"}, ["north"]))
	map.index_room(room("6", "Carved Hall", [1, 1, 0], {"south": "2"}))
	map.index_room(room("7", "High Niche", [1, -1, 0], {"north": "2"}))
	map.index_room(room("8", "Beyond the Pool", [3, 0, 0], {"west": "3"}))
	var overlay := MapOverlay.new()
	for id: String in ["1", "2"]:
		overlay.set_room_entry(id, {"ceiling_hall": "h1", "ceiling_unseen": true, "masonry": "natural"})
	for id: String in ["3", "4", "5", "8"]:
		overlay.set_room_entry(id, {"masonry": "natural"})
	overlay.set_room_entry("6", {"masonry": "dressed_stone"})
	overlay.set_room_entry("7", {"masonry": "natural", "ceiling_rise": 2.0})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked under overlay")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	check(RoomCeiling.hall_of(map, overlay, "1").get("id", "") == RoomCeiling.hall_of(map, overlay, "2").get("id", "x"), "rooms 1 and 2 are one read hall")
	var hall: String = str(RoomCeiling.hall_of(map, overlay, "1").get("id", ""))
	check(str(RoomCeiling.hall_of(map, overlay, "3").get("id", "")) == hall and bool(RoomCeiling.hall_of(map, overlay, "3").get("unseen", false)),
		"the pool open onto the hall is one ceiling with it, under its dark: %s" % [RoomCeiling.hall_of(map, overlay, "3")])
	check(bool(RoomCeiling.outline_of(map, overlay, "3").get("unseen", false)), "the pool's ceiling is out of sight, as the hall's")
	for id: String in ["4", "5", "6", "7", "8"]:
		check(RoomCeiling.hall_of(map, overlay, id).is_empty(), "room %s %s keeps its own ceiling" % [id, map.room_table.name_of(id)])
	var risen := MapOverlay.new()
	for id: String in ["1", "2"]:
		risen.set_room_entry(id, {"ceiling_hall": "h2", "ceiling_rise": 6.0, "masonry": "natural"})
	risen.set_room_entry("3", {"masonry": "natural"})
	var plain := MapOverlay.new()
	plain.set_room_entry("3", {"masonry": "natural"})
	check_eq(BakedFixture.layout(map, plain), "", "the made-up map's layout is baked under plain")
	check_eq(BakedFixture.ways(map, plain), "", "the made-up map's edges are baked")
	check_eq(BakedFixture.layout(map, risen), "", "the made-up map's layout is baked under risen")
	check_eq(BakedFixture.ways(map, risen), "", "the made-up map's edges are baked")
	check(float(RoomCeiling.hall_of(map, risen, "3").get("rise", 0.0)) == 6.0, "the room open onto a risen hall is in it")
	var read_box: Rect2 = map.layout.rect_of("1").merge(map.layout.rect_of("2"))
	check((RoomCeiling.hall_of(map, risen, "3")["box"] as Rect2).is_equal_approx(read_box),
		"a room joined to a hall does not widen it: %s against its read rooms' %s" % [RoomCeiling.hall_of(map, risen, "3")["box"], read_box])
	var joined_room: Dictionary = RoomCeiling.outline_of(map, risen, "3")
	var alone: Dictionary = RoomCeiling.outline_of(map, plain, "3")
	check(float(joined_room["lift"]) + float(joined_room["rise"]) > float(alone["lift"]) + float(alone["rise"]),
		"it rises with its hall: %.2f over %.2f alone" % [float(joined_room["lift"]) + float(joined_room["rise"]), float(alone["lift"]) + float(alone["rise"])])
	var dark_high := MapOverlay.new()
	dark_high.set_room_entry("8", {"masonry": "natural", "ceiling_unseen": true, "ceiling_rise": 20.0})
	check_eq(BakedFixture.layout(map, dark_high), "", "the made-up map's layout is baked under dark_high")
	check_eq(BakedFixture.ways(map, dark_high), "", "the made-up map's edges are baked")
	var high: Dictionary = RoomCeiling.outline_of(map, dark_high, "8")
	check(bool(high.get("unseen", false)), "a dark said with a rise is still the dark: %s" % [high])
	check(float(high["lift"]) <= RoomCeiling.LIFT_MOST_UNDER + 0.01, "on the world's land it is capped as under rock: lift %.2f" % float(high["lift"]))
	for shelled: PackedStringArray in [["3"], ["1", "2"]]:
		var shells := TileStore.new()
		for id: String in shelled:
			shells.owned[id] = true
		map.set_meta(&"cave_shells", shells)
		var mixed: MapOverlay = MapOverlay.new()
		for id: String in ["1", "2"]:
			mixed.set_room_entry(id, {"ceiling_hall": "h3", "ceiling_rise": 6.0, "masonry": "natural"})
		mixed.set_room_entry("3", {"masonry": "natural"})
		check_eq(BakedFixture.layout(map, mixed), "", "the made-up map's layout is baked under mixed")
		check_eq(BakedFixture.ways(map, mixed), "", "the made-up map's edges are baked")
		check(RoomCeiling.hall_of(map, mixed, "3").is_empty(), "room 3 is not one ceiling with a hall another drawer roofs (the shell has %s)" % [shelled])
		var kit_room: String = "2" if shelled[0] == "3" else "3"
		var side: int = 2 if kit_room == "2" else 0
		var view := MapRoomView.new()
		view.id = kit_room
		view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
		var plan: Dictionary = RoomCeiling.plan_for(view, map, mixed)
		view.free()
		check(not bool(plan["through"][posmod(side + int(plan["turn"]), 4)]), "room %s's ceiling does not run through into the shell's room: %s" % [kit_room, plan["through"]])
		if float(plan["tops"][side]) > RoomCeiling.standard_edge() + RoomCeiling.SEAM_LEAST:
			check(is_equal_approx(float(plan["skirts"][side]), snappedf(RoomCeiling.standard_edge() - 0.05, 0.05)),
				"and is closed down to the walls' height there: %s" % [plan["skirts"]])
	map.remove_meta(&"cave_shells")
	if failed:
		end_test(1)
		return
	print("PASS: rooms open onto a hall share its ceiling; a shop, a door, other walls or their own height keep theirs")
	end_test(0)
