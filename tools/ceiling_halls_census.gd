# ticket: FIX.691
extends SceneTree

# The rooms that are one ceiling with a hall they open onto, though no reading puts them in it (RoomCeiling.join_open_rooms(),
# FIX.691): each with its hall, its area and whether the hall's ceiling is out of sight or how high it rises. Read-only; asks the map
# and the overlay, not a bake.
#
#   ./run.sh --headless --script tools/ceiling_halls_census.gd -- --map=$(tools/store_paths.py map) [--out=FILE.json]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

func _initialize() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var rows: Array = joined(loaded["catalogue"], loaded["overlay"])
	var by_area: Dictionary = {}
	for row: Dictionary in rows:
		by_area[row["area"]] = int(by_area.get(row["area"], 0)) + 1
	print("joined rooms: %d in %d areas" % [rows.size(), by_area.size()])
	for area: String in by_area:
		print("  %4d  %s" % [int(by_area[area]), area])
	for row: Dictionary in rows:
		print("  %s %s [%s] -> %s (%s)" % [row["id"], row["name"], row["area"], row["hall"], row["ceiling"]])
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(rows, "\t"))
		file.close()
	quit(0)

## [{id, name, area, hall, ceiling}] of the rooms in a hall whose own entry names none.
static func joined(catalogue: MapCatalogue, overlay: MapOverlay) -> Array:
	var rooms: Dictionary = overlay.rooms()
	var rows: Array = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	for key: Variant in ids:
		var id: String = str(key)
		var own: Variant = rooms.get(id, {})
		if own is Dictionary and (own as Dictionary).get("ceiling_hall") is String:
			continue
		var hall: Dictionary = RoomCeiling.hall_of(catalogue, overlay, id)
		if hall.is_empty():
			continue
		rows.append({"id": id, "name": str(catalogue.rooms[id].get("name", "")), "area": catalogue.field(id, "area", ""),
			"hall": str(hall["id"]), "ceiling": "unseen" if bool(hall.get("unseen", false)) else "rise %.1f" % float(hall.get("rise", 0.0))})
	return rows
