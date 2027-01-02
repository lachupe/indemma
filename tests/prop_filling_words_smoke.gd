# tier: fast
extends "res://tests/test_support.gd"

const WALLED: Dictionary = {"west": "stone", "north": "stone", "east": "stone", "south": "stone"}
const TABLES: String = "Many stone tables fill a large hall. Along the walls, above the tables, run carved reliefs."
const LAMPS: String = "Many lamps hang here, their light filling the room. Benches stand about."
const FOOT: float = 1.3

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	for where: String in ["filling the hall", "filling the room", "fills the room"]:
		check_eq(kinds_of(tables_in(TABLES, where, 0)), ["fill"], "Tables said to be %s stand over its floor" % where)
	check_eq(tables_in(TABLES, "filling the hall", 6).size(), 6, "A stated number of tables is the number that fills the hall")
	check_eq(kinds_of(tables_in(TABLES, "along the walls", 4)), ["walls"], "Tables said to be along the walls stand there")
	for where: String in ["fills most of the room", "in the hall"]:
		check(not kinds_of(tables_in(TABLES, where, 0)).has("fill"), "%s is no place that fills the room" % where)
	check(not kinds_of(tables_in("A sturdy table stands here.", "filling the room", 0, "sturdy table")).has("fill"), "One table does not fill a room by rows")
	check_eq(kinds_of(tables_in(LAMPS, "filling the room", 0, "benches", "bench")), ["fill"], "Benches said to fill the room stand over its floor")
	for thing: String in ["lamp", "torch", "shelf", "banner", "statue"]:
		var laid: Array[Dictionary] = tables_in("Many %ss are here, filling the room." % thing, "filling the room", 4, thing + "s", thing)
		check(not kinds_of(laid).has("fill"), "No rows of a %s are laid for what fills the room" % thing)
	end_test()

func kinds_of(tables: Array[Dictionary]) -> Array:
	var kinds: Dictionary[String, bool] = {}
	for table: Dictionary in tables:
		kinds[str(table["arranged"])] = true
	return kinds.keys()

func tables_in(text: String, where: String, count: int, evidence: String = "stone tables", thing: String = "table:stone") -> Array[Dictionary]:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	map.index_room({"room_id": "1", "server_id": "1001", "name": "Room 1", "map_position_enu": [3, 0, 0],
		"fields": {"terrain": ["INDOORS"], "description": [text]}, "exits": {}})
	var item: Dictionary = {"prop": thing, "origin": "reading", "evidence": evidence, "where": where}
	if count > 0:
		item["n"] = count
	overlay.set_room_entry("1", {"add": [item], "boundaries": WALLED})
	bake_made_up(map, overlay)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var found: Array[Dictionary] = []
	var in_way: int = 0
	if view.has_node("Props"):
		for piece: Node in view.get_node("Props").get_children():
			if str(piece.get_meta("kind", "")) == PropNames.kind_of(thing):
				found.append({"arranged": str(piece.get_meta("arranged", ""))})
				in_way += int(RoomArea.dressing_of(view).on_way((piece as Node3D).position, FOOT))
	check_eq(in_way if kinds_of(found) == ["fill"] else 0, 0, "No table of a filled room stands in a way: %s" % where)
	view.free()
	return found
