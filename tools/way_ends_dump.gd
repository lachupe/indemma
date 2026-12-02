extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# Every end of every way up or down of the map, as the game stands it (FIX.795's gate: "a diff of every way end's spot (at, facing,
# size, footprint, opening) before and after, from the same inputs"). Lays the map out as the bake's Godot steps do (BakeLoad, the
# shipped layers, the story on) on the land of BakeFolder (data/world, or the trial bake MUME_WORLD_FINE names) and writes, per end
# "<room>:<up|down>", what RoomLayout.resolve() hands the room's builders: the way's kind, its spot, facing, size, its footprint
# (RoomLayout.stairwell_rect()), a way down's opening (RoomLayout.hole_rect()), the rule that placed it, whether this end draws the
# pair's piece, its reach, and a way over the ground's piece and drawer. Headless; writes only --out. tools/way_ends_diff.py compares two.
#
#   ./run.sh --headless --script tools/way_ends_dump.gd -- --map=MAP.xml --out=FILE.json [--room=ID ...] [--game] [--rules]
#
# --game: the map laid out as the game loads it (the explorer) instead of the bake's load; --rules: the rules stand the ways (the bake's
# mode), not the records.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("way_ends_dump: --map= and --out= are needed")
		quit(2)
		return
	var rules: bool = HeadlessWorld.flag("rules")
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	if HeadlessWorld.flag("game"):
		# As the game loads the map (the explorer's load), not the bake's: the two layouts must agree for the records to hold.
		WayRecords.use_rules(rules)
		var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
		app.auto_load = false
		app.persist_settings = false
		root.add_child(app)
		current_scene = app
		app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
		while app.loading:
			await process_frame
		catalogue = app.catalogue
		overlay = app.overlay
	else:
		var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, "", rules)
		if not laid.error.is_empty():
			push_error(laid.error)
			quit(1)
			return
		catalogue = laid.catalogue
		overlay = laid.overlay
	var only: Array[String] = []
	only.assign(HeadlessWorld.values("room"))
	var ends: Dictionary = dump(catalogue, overlay, only)
	if AtomicFile.write_text(out, JSON.stringify({"schema": 1, "tool": "tools/way_ends_dump.gd", "ends": ends}, "", true)) != OK:
		push_error("way_ends_dump: cannot write %s" % out)
		quit(1)
		return
	print("way_ends_dump: %d ends -> %s" % [ends.size(), out])
	quit(0)

## {"<room>:<direction>": row} for every visible way up or down of every room (or of `only`), as the room's view resolves it.
static func dump(catalogue: MapCatalogue, overlay: MapOverlay, only: Array[String]) -> Dictionary:
	var cache: Dictionary = {}
	var result: Dictionary = {}
	var ids: Array = catalogue.rooms.keys() if only.is_empty() else only
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		if not catalogue.rooms.has(id):
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		var vertical: Array[String] = []
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(exits.get(direction, {})):
				vertical.append(direction)
		if vertical.is_empty():
			continue
		var places: Dictionary = RoomLayout.resolve(catalogue, overlay, id, vertical, cache)
		for direction: String in vertical:
			var anchor: Dictionary = places.get("exit:" + direction, {})
			if not anchor.is_empty():
				result["%s:%s" % [id, direction]] = row(direction, anchor)
	return result

static func rect(r: Rect2) -> Array:
	return [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.end.x, 0.01), snappedf(r.end.y, 0.01)]

static func row(direction: String, anchor: Dictionary) -> Dictionary:
	var at: Array = anchor.get("at", [0.0, 0.0])
	var size: Vector2 = RoomWays.size_of(anchor)
	var out: Dictionary = {
		"way": str(anchor.get("way", "")),
		"at": [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)],
		"facing": snappedf(fposmod(float(anchor.get("facing", 0.0)), 360.0), 0.1),
		"size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"footprint": rect(RoomLayout.stairwell_rect(direction, anchor)),
		"placed_by": str(anchor.get("placed_by", "")),
		"facing_way": str(anchor.get("facing_way", "")),
		"drawn_here": bool(anchor.get("drawn_here", true)),
		"reach": snappedf(float(anchor.get("reach", -1.0)), 0.01),
	}
	if at.size() > 2:
		out["h"] = snappedf(float(at[2]), 0.01)
	if direction == "down" and anchor.has("way"):
		out["opening"] = rect(RoomLayout.hole_rect(anchor))
	var ground: Variant = anchor.get("ground_way")
	if ground is Dictionary:
		out["ground"] = {"piece": str((ground as Dictionary).get("piece", "")), "builder": str((ground as Dictionary).get("builder", ""))}
	for flag: String in ["off_deck", "beside_deck", "beneath", "well", "stepped", "by_hand"]:
		if anchor.has(flag):
			out[flag] = anchor[flag]
	return out
