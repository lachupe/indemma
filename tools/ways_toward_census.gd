# ticket: FIX.292
extends "res://tools/lib/tool_base.gd"

# A census of the ways up and down between rooms side by side (FIX.292; the user, 2026-10-25, at 5706 Forest under the Ridge:
# "I think up exits should always try to lead to the room they are connected to"): on the real map and the shipped layers,
#
#   ./run.sh --headless --script tools/ways_toward_census.gd -- --map=/path/to/adra.xml
#
# for every way up or down whose far room stands beside its room in one frame (GroundWays.applies(), not stacked):
#   - over the ground (placed_by "ground"): one piece from this room's edge to the far room's (GroundWays), toward it;
#   - otherwise a stairwell in the room: "away" where it runs away from the far room (its foot to its head against the line
#     from the room's middle to the far room's), "short" where its head ends farther than SHORT cells from the far room's
#     rectangle;
# and the stone flights on natural land (rule 2): a slope cut as stone steps (RoomWays.worked()) where both rooms are natural
# land (FOREST, HILLS, MOUNTAINS, FIELD, BRUSH) and not a road. Prints the counts and the first rooms of each.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SHORT: float = 0.6
const NATURAL: Array[String] = ["FOREST", "HILLS", "MOUNTAINS", "FIELD", "BRUSH"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(real_map_path(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var cat: MapCatalogue = app.catalogue
	var lay: MapLayout = cat.layout
	var counts: Dictionary = {"beside": 0, "ground": 0, "room": 0, "away": 0, "short": 0, "hand": 0, "stone_natural": 0}
	var samples: Dictionary = {"away": [], "short": [], "stone_natural": []}
	for id: String in cat.rooms:
		if not lay.rooms.has(id):
			continue
		var ways: Array[String] = []
		for d: String in ["up", "down"]:
			if MapPresentation.visible_exit(cat.exits_of(id).get(d, {})):
				ways.append(d)
		if ways.is_empty():
			continue
		var places: Dictionary = RoomLayout.resolve(cat, app.overlay, id, ways)
		for d: String in ways:
			var far: String = RoomWays.far_end(cat, id, d)
			var anchor: Dictionary = places.get("exit:" + d, {})
			if far.is_empty() or anchor.is_empty() or not lay.rooms.has(far):
				continue
			var natural: bool = cat.field(id, "terrain", "") in NATURAL and cat.field(far, "terrain", "") in NATURAL
			if natural and str(anchor.get("way", "")) == "slope" and str(anchor.get("way_material", "")) == "stone":
				counts["stone_natural"] += 1
				if (samples["stone_natural"] as Array).size() < 12:
					samples["stone_natural"].append("%s %s->%s" % [id, d, far])
			if not GroundWays.applies(lay, id, far) or RoomLayout.stacked(lay, id, far, d):
				continue
			counts["beside"] += 1
			if str(anchor.get("placed_by", "")) == "ground" or anchor.has("ground_way"):
				counts["ground"] += 1
				continue
			if RoomWays.arrow_only(anchor):
				continue
			counts["room"] += 1
			if str(anchor.get("placed_by", "")) == "hand":
				counts["hand"] += 1
			var size: Vector2 = RoomWays.size_of(anchor)
			var foot: Vector3 = RoomWays.in_room(d, anchor, RoomWays.mouth(anchor))
			var head: Vector3 = RoomWays.in_room(d, anchor, Vector3(0.0, 0.0, size.y * 0.5))
			var run_dir := Vector2(head.x - foot.x, -(head.z - foot.z))
			var toward: Vector2 = (lay.rect_of(far).get_center() - lay.rect_of(id).get_center())
			var label: String = "%s %s->%s by %s" % [id, d, far, anchor.get("placed_by", "")]
			if run_dir.dot(toward) <= 0.0:
				counts["away"] += 1
				if (samples["away"] as Array).size() < 12:
					samples["away"].append(label)
			# The head in the frame's cells, against the far room's rectangle.
			var centre: Vector2 = lay.rect_of(id).get_center()
			var head_cells := centre + Vector2(head.x, -head.z) / Grid.SIZE
			var target: Rect2 = lay.rect_of(far)
			var nearest := Vector2(clampf(head_cells.x, target.position.x, target.end.x), clampf(head_cells.y, target.position.y, target.end.y))
			if nearest.distance_to(head_cells) > SHORT:
				counts["short"] += 1
				if (samples["short"] as Array).size() < 12:
					samples["short"].append(label + " %.2f" % nearest.distance_to(head_cells))
	print("CENSUS %s" % counts)
	for key: String in samples:
		print("CENSUS %s: %s" % [key, samples[key]])
	end_test(0)
