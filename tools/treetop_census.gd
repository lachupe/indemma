# ticket: MAPEDIT.63
extends SceneTree

# Every room the tree-top rule (RoomPositions.place_treetops(), review point E9, MAPEDIT.63 item 8) moves over its base, with
# the shipped layers: its id, name, the cell it came from, the cell over its base and the base. Headless, read only, one line a
# room on stdout; the count last.
#
#   ./run.sh --headless --no-header --script tools/treetop_census.gd -- --map=$(tools/store_paths.py map)

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, OverlayMerge.stack(MapOverlay.SPACES), options)
	if not result.error.is_empty():
		printerr(result.error)
		quit(2)
		return
	LayoutPipeline.commit(result)
	var layout: MapLayout = result.layout
	var ids: Array = layout.places.moved.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	var count: int = 0
	for key: Variant in ids:
		var why: Dictionary = layout.places.moved[key]
		if str(why.get("rule", "")) != "over its way down, up its tree":
			continue
		var room: String = str(key)
		var anchor: String = str(why.get("anchor", ""))
		print("%s\t%s\t%s -> %s\tover %s %s" % [room, str(result.catalogue.rooms[room].get("name", "")), why.get("from"), layout.cell_of(room),
			anchor, str(result.catalogue.rooms[anchor].get("name", "")) if result.catalogue.rooms.has(anchor) else ""])
		count += 1
	print("tree tops moved: %d" % count)
	quit(0)
