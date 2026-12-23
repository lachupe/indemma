# tier: fast
extends "res://tests/test_support.gd"

# A reading's stored place that names the walls is read as along the walls (FIX.1449): "on the walls", "walls",
# "on each wall", "high on every wall". A place naming a compass wall ("the north and south walls", "the east wall")
# is read as it was. The last case goes through map_props.gd's reading of the stored place: a set of four torches
# told "on each wall" stands four pieces, arranged along the walls, in a walled room.

var failed: bool = false

const WALLED: Dictionary = {"west": "stone", "north": "stone", "east": "stone", "south": "stone"}
const COUNT: int = 4

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	for said: String in ["on the walls", "walls", "around the walls", "hung on all the walls", "fastened to the stone walls", "on each wall", "high on every wall"]:
		check_eq(PropArrangement.place_of(said, true)["kind"], "walls", "A stored place naming the walls answers walls: %s" % said)
	for said: String in ["on the west wall", "in a niche in the wall", "wall", "in the centre", "near the corners", "on the north and south walls", "along the south and west walls and the corner", "each wall of the east side"]:
		var kind: String = str(PropArrangement.place_of(said)["kind"])
		check_eq(PropArrangement.place_of(said, true)["kind"], kind, "A stored place naming no walls, or a compass wall, answers as it did: %s" % said)
	check_eq(PropArrangement.place_of("in the centre", true)["kind"], "centre", "A stored place in the centre stays the centre")
	check_eq(PropArrangement.place_of("on the walls")["kind"], "", "A room's own words that only name the walls are no place by themselves")
	check_eq(PropArrangement.place_of("on each wall")["kind"], "", "and so are its own words 'each wall'")
	check_eq(PropArrangement.place_of("lining the walls", true)["kind"], "walls", "A place the rule already read stays walls")
	check_set_through_props("on each wall", "walls")
	check_set_through_props("on every wall", "walls")
	check_set_through_props("on the north and south walls", "")
	end_test(1 if failed else 0)

func check_set_through_props(where: String, arranged: String) -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	map.index_room({"room_id": "1", "server_id": "1001", "name": "Room 1", "map_position_enu": [3, 0, 0],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	overlay.set_room_entry("1", {"add": [{"prop": "torch", "origin": "reading", "evidence": "Room furnishings",
		"n": COUNT, "where": where}], "boundaries": WALLED})
	bake_made_up(map, overlay)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var pieces: int = 0
	var ways: Dictionary = {}
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "torch":
				pieces += 1
				ways[str(child.get_meta("arranged", ""))] = true
	if not arranged.is_empty():
		check_eq(pieces, COUNT, "A set of %d torches told \"%s\" stands %d pieces" % [COUNT, where, COUNT])
		check_eq(ways.keys(), [arranged], "A set told \"%s\" is arranged along the walls" % where)
	else:
		check(not ways.has("walls"), "A set told \"%s\" is not read as along the walls: %s" % [where, ways.keys()])
	view.free()
