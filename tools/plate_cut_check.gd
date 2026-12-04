extends SceneTree

# The drawn check of FIX.893 (facts.json `land.plate_cut`): no point of the world beside a room that lays its own plate on the land is
# left with nothing drawn -- neither the land (not cut there) nor a plate (GroundHeight.plate_rect()). The Prancing Pony's door room
# (117079, in the inn's own frame at 243.1 in cell 244) left the east strip of its cell to the backdrop: the land was cut by whole
# cells, the plate drawn over its rectangle.
#
# For every room with a plate (GroundHeight.plate_rects()), every cell its rectangle overlaps that the land owns (GroundHeight.owns()),
# SAMPLES x SAMPLES points: a point the land is cut at (cut_at()) and that no plate rectangle of a room of that cell holds is a hole.
# Prints each hole (room, cell, how many points) and a total; exit 1 on any hole, 0 on none, 2 when it cannot run.
#
#   ./run.sh --headless --script tools/plate_cut_check.gd -- --map=<the map xml>
#
# Not in the gate's tiers while red (FIX.893): today the land's cut (WorldTerrain.show_owned(), its `world_owned` texture) is by whole
# cells, which cut_at() repeats; once the land's cut owner takes its holes from layout.ground.plate_rects(), cut_at() calls that owner
# and the check is green by construction for every `local` room.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const LandSignatures = preload("res://tools/land_signatures.gd")

## Points along each side of a cell sampled.
const SAMPLES: int = 4

func _initialize() -> void: call_deferred("run")

## Whether the land is cut at a point of the world (cells, x east, y north): the land's rule as world_terrain.gd show_owned() has it
## today -- a whole cell the land owns is cut where any room of the world's storey 0 in it is one the land does not draw.
## The wiring of FIX.893 replaces this with the land-cut owner's own answer (the union of plate_rects()).
static func cut_at(layout: MapLayout, point: Vector2) -> bool:
	var cell := Vector3i(roundi(point.x), roundi(point.y), 0)
	for id: String in layout.rooms_at(MapLayout.WORLD, cell):
		if layout.storey_of(id) == 0 and not layout.ground.land_draws(id):
			return true
	return false

## The holes of one cell: points cut and under no plate. `plates` is plate_rects().
static func holes_in(layout: MapLayout, cell: Vector3i, plates: Dictionary[String, Rect2]) -> int:
	var holes: int = 0
	var here: Array = layout.rooms_at(MapLayout.WORLD, cell)
	for j: int in range(SAMPLES):
		for i: int in range(SAMPLES):
			var point := Vector2(cell.x - 0.5 + (i + 0.5) / SAMPLES, cell.y - 0.5 + (j + 0.5) / SAMPLES)
			if not cut_at(layout, point):
				continue
			var covered: bool = false
			for id: Variant in here:
				var rect: Rect2 = plates.get(str(id), Rect2())
				if rect.has_area() and rect.grow(MapLayout.RECT_EPSILON).has_point(point):
					covered = true
					break
			if not covered:
				holes += 1
	return holes

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var world: Dictionary = LandSignatures.load_world(map_path, HeadlessWorld.layers())
	if world.has("error"):
		printerr("plate_cut_check: the map did not load: %s" % world["error"])
		quit(2)
		return
	var layout: MapLayout = (world["catalogue"] as MapCatalogue).layout
	if layout.ground == null or not layout.ground.owns_any():
		printerr("plate_cut_check: no solved land loaded (%s)" % world.get("land", ""))
		quit(2)
		return
	var plates: Dictionary[String, Rect2] = layout.ground.plate_rects()
	var seen: Dictionary = {}
	var cells: int = 0
	var holed: Array[String] = []
	var points: int = 0
	for id: String in plates:
		for cell: Vector3i in RectIndex.rect_cells(plates[id], 0):
			if seen.has(cell) or not layout.ground.owns(Vector2i(cell.x, cell.y)):
				continue
			seen[cell] = true
			cells += 1
			var holes: int = holes_in(layout, cell, plates)
			if holes > 0:
				points += holes
				holed.append("%s cell %d,%d: %d of %d points" % [id, cell.x, cell.y, holes, SAMPLES * SAMPLES])
	for line: String in holed:
		print("plate_cut_check: HOLE %s" % line)
	print("plate_cut_check: %d plated rooms, %d cells of the land under them, %d with a hole (%d points)" % [plates.size(), cells,
		holed.size(), points])
	quit(1 if not holed.is_empty() else 0)
