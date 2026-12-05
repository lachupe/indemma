extends SceneTree

# The ledges' courses for the bake's notch (look9, the ledge notch of ways5 r4, 5b61aa129: "the shelf stands on the slope as a rib; a
# real notch needs the bake to cut the land under each ledge lane"): every way over the ground drawn as a ledge -- a way up or down
# between two rooms (RoomLayout.placed_ways(), GroundWays) and a steep path's climb (PathClimbs) -- with its course
# (GroundLedges.ledge_course(): world units, x east, y up, z south; the foot, the lanes zigzagging up the face, the top), as the client
# plans it on the land of data/world. tools/world_bake.py --ledges FILE hands them to surface_bake.notch_ledges(). Headless; writes
# only --out.
#
#   ./run.sh --headless --script bake/steps/ledge_input.gd -- --map=MAP.xml --out=FILE
#
# The map is laid out by BakeLoad.load() with the ledges planned on the land (never the shipped ones read back), on the land of
# BakeFolder (the trial bake MUME_WORLD_FINE names, release.sh's stage 1).

func _initialize() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("ledge_input: --map= and --out= are needed")
		quit(2)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, true)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	quit(0 if write(laid.catalogue, laid.overlay, map_path, out) else 1)

## The courses of the map laid out with the ledges planned (layout.plan_ledges) written to `out`; false, said, where it cannot be.
## bake/steps/bake_ways.gd --ledges=FILE calls it on its own load (one Godot run per layout, bake reshaping round 2 D).
static func write(catalogue: MapCatalogue, overlay: MapOverlay, map_path: String, out: String) -> bool:
	var ledges: Array = courses(catalogue, overlay)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("ledge_input: cannot write %s" % out)
		return false
	file.store_string(JSON.stringify({"schema": 1, "tool": "bake/steps/ledge_input.gd", "map": map_path, "ledges": ledges}, "", false))
	file.close()
	print("ledge_input: %d ledges written to %s" % [ledges.size(), out])
	return true

## Every ledge's [{"rooms": [a, b], "course": [[x, y, z], ...]}], each pair once, in the rooms' order.
static func courses(catalogue: MapCatalogue, overlay: MapOverlay) -> Array:
	var layout: MapLayout = catalogue.layout
	var cache: Dictionary = {}
	var seen: Dictionary = {}
	var found: Array = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for id: Variant in ids:
		var room: String = str(id)
		var ways: Dictionary = RoomLayout.placed_ways(catalogue, overlay, room, [], cache)
		for direction: String in ["up", "down"]:
			var anchor: Dictionary = ways.get(direction, {})
			var planned: Dictionary = anchor.get("ground_way", {})
			if str(planned.get("piece", "")) == "ledge":
				add(found, seen, [room, RoomWays.far_end(catalogue, room, direction)], planned.get("course", PackedVector3Array()))
		for piece: Dictionary in PathClimbPieces.pieces(catalogue, overlay, room):
			var way: Dictionary = piece["way"]
			if str(way.get("piece", "")) == "ledge":
				var record: PathRecord = piece["record"] as PathRecord
				add(found, seen, [record.from, record.to] if record != null else [room, ""], way.get("course", PackedVector3Array()))
	return found

static func add(found: Array, seen: Dictionary, rooms: Array, course: PackedVector3Array) -> void:
	if course.size() < 4:
		return
	var pair: Array = rooms.duplicate()
	pair.sort()
	var key: String = "|".join(PackedStringArray(pair)) + "|%d" % course.size()
	if seen.has(key):
		return
	seen[key] = true
	var points: Array = []
	for p: Vector3 in course:
		points.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)])
	# "whole": the planner's own verdict on the course (GroundLedges.ledge_whole(), the one place the stretch rule lives); the bake keeps
	# the whole ones and leaves the others to ladders, and holds no steepness of its own.
	found.append({"rooms": rooms, "course": points, "whole": GroundLedges.ledge_whole(course)})
