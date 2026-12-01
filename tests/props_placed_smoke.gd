# tier: map
extends "res://tests/test_support.gd"

# The rule behind tools/props_placed_dump.gd: its rows cover every item of a room's props list, one row each, and an item
# the game laid fewer times than asked says why (MapProps.build() gives each item it leaves out a reason). Rooms with props
# of a sample are built alone as the dump builds them.
#
#   ./run.sh --headless --script tests/props_placed_smoke.gd -- --map=$(tools/store_paths.py map)

const RoomSignatures = preload("res://tools/room_signatures.gd")
const PropsPlacedDump = preload("res://tools/props_placed_dump.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const ROOMS: int = 40

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.layers())
	if loaded.has("error"):
		check(false, "The map loads: %s" % loaded["error"])
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var tried: int = 0
	var rows_seen: int = 0
	for id: String in RoomSignatures.sample(catalogue):
		if tried >= ROOMS:
			break
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		if not catalogue.drawn(id) or items.is_empty():
			continue
		tried += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		var rows: Array[Dictionary] = PropsPlacedDump.rows_of(view, items)
		var by_id: Dictionary = {}
		for row: Dictionary in rows:
			by_id[row["id"]] = int(by_id.get(row["id"], 0)) + 1
		for item: Dictionary in items:
			if str(item["origin"]) == "seeded":
				continue
			check(int(by_id.get(str(item["id"]), 0)) == 1, "Room %s: item %s has exactly one row" % [id, item["id"]])
		for row: Dictionary in rows:
			rows_seen += 1
			var short: bool = int(row["placed"]) < int(row["asked"])
			check(short == not str(row["why_not"]).is_empty(), "Room %s item %s: why_not is said exactly when fewer were laid than asked" % [id, row["id"]])
			check(not str(row["why_not"]).begins_with("not laid, and build()"), "Room %s item %s: an item left out has a reason from MapProps.build()" % [id, row["id"]])
		view.free()
	check(tried > 0 and rows_seen > 0, "The sample has rooms with props")
	print("PASS: props_placed rows cover every item" if not failed else "FAIL: props_placed")
	end_test(1 if failed else 0)
