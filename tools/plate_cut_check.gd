extends SceneTree

# The drawn check of FIX.893 (facts.json `land.plate_cut`): no point beside a room that lays its own plate is left with nothing drawn --
# neither the ground round it (not cut there) nor a plate (GroundHeight.plate_rect()). The Prancing Pony's door room (117079, drawn in
# Bree's frame over [243.23, 243.9]) left the rest of its footprint's cell 244 to the backdrop: the frame's surround cut the footprint's
# cell whole, the plate was drawn over its rectangle.
#
# Two parts, SAMPLES x SAMPLES points a cell; a point cut and under no plate is a hole:
#   world   every cell the world's land owns (GroundHeight.owns()) under a plated room (plate_rects()); the cut is cut_at(), today's
#           whole-cell rule of WorldTerrain.show_owned() (`world_owned`), until the land's cut reads plate_rects() (Caves, round 6).
#   frames  every footprint cell of a frame with a land (FrameLandFile) that rooms of the footprint stand in (a miniature's rooms realised
#           in the frame, a `local` room among them): the cut is the surround's own InstanceSurround.footprint_cut().
# Prints each hole and a total a part; exit 1 on any hole, 0 on none, 2 when it cannot run.
#
#   ./run.sh --headless --script tools/plate_cut_check.gd -- --map=<the map xml> [--world-only | --frames-only] [--rooms=117079,117613]
#
# --whole-cells counts the frames' holes by the rule before FIX.893 (each footprint cell cut whole).
# --rooms prints what the check sees of those rooms (frame, rectangle, plate, cells, footprints, the frame land's kinds along it).
# Not in the gate's tiers while its world part is red (the Coordinator): `--frames-only` is FIX.893's own check; `--world-only` is the
# world land's, green once Caves' change makes cut_at() read the land's cut by plate_rects().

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
	# --rooms=ID,ID: what the check sees of those rooms (their plate, the cells under it, whether the land owns and cuts each).
	for id: String in HeadlessWorld.argument("rooms", "").split(",", false):
		if not layout.rooms.has(id):
			continue
		var line: String = "plate_cut_check: ROOM %s frame %s (frame land %s) storey %d rect %s land_draws %s plate %s:" % [id, layout.frame_of(id), FrameLandFile.has(layout.frame_of(id)),
			layout.storey_of(id), layout.rect_of(id), layout.ground.land_draws(id), plates.get(id, Rect2())]
		for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id), 0):
			line += " %d,%d owned %s cut %s holes %d;" % [cell.x, cell.y, layout.ground.owns(Vector2i(cell.x, cell.y)),
				cut_at(layout, Vector2(cell.x, cell.y)), holes_in(layout, cell, plates)]
		# The footprints of spaces standing in the room's frame that claim its cells (InstanceSurround cuts those cells whole).
		var frame: StringName = layout.frame_of(id)
		var claims: Dictionary = SpaceNesting.footprints(layout, frame)
		for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id), layout.storey_of(id)):
			if claims.has(cell):
				var record: Dictionary = layout.space(StringName(str(claims[cell])))
				line += " footprint %s at %d,%d (display %s, inside %s);" % [claims[cell], cell.x, cell.y, record.get("display", ""),
					record.get("inside", "")]
		# The frame land's kind (0 open, 1 room, 2 rock, 3 water, 4 shell) along the room's middle row, from its west edge to a cell past its east.
		if FrameLandFile.has(frame):
			var file: FrameLandFile = FrameLandFile.shared()
			var rect: Rect2 = layout.rect_of(id)
			line += " frame land kinds:"
			var x: float = rect.position.x - 0.25
			while x < rect.end.x + 1.0:
				var index: int = file.index_of(frame, Vector2(x, rect.get_center().y) + Vector2(0.5, 0.5))
				line += " %.2f=%d" % [x, file.plane_at_index(frame, 1, index) if index >= 0 else -1]
				x += 0.125
		print(line)
	var failed: bool = false
	if not HeadlessWorld.flag("frames-only"):
		failed = world_holes(layout, plates) or failed
	if not HeadlessWorld.flag("world-only"):
		failed = frame_holes(layout) or failed
	quit(1 if failed else 0)

## The world's land: every cell the land owns under a plated room (plate_rects()), its points cut by cut_at() and under no plate.
static func world_holes(layout: MapLayout, plates: Dictionary[String, Rect2]) -> bool:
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
		print("plate_cut_check: HOLE world %s" % line)
	print("plate_cut_check: world: %d plated rooms, %d cells of the land under them, %d with a hole (%d points)" % [plates.size(), cells,
		holed.size(), points])
	return not holed.is_empty()

## The frames with a land (FrameLandFile): every cell a footprint of a space standing in the frame claims, on its storey. The surround
## cuts it by InstanceSurround.footprint_cut() (the game's own function); a point of such a cut that no plate of a room of that storey
## (GroundHeight.plate_rect()) holds is a hole: the surround gives way there and nothing is drawn.
static func frame_holes(layout: MapLayout) -> bool:
	var frames: int = 0
	var cells: int = 0
	var apart: int = 0
	var holed: Array[String] = []
	var points: int = 0
	for frame: StringName in SpaceNesting.space_ids(layout):
		if not FrameLandFile.has(frame):
			continue
		frames += 1
		var claims: Dictionary = SpaceNesting.footprints(layout, frame)
		for cell: Vector3i in claims:
			# The game's own cut of the cell, and every plate of a room standing in it (layout.rooms_at(): rooms of the frame and
			# rooms realised there).
			var standing: Array[Rect2] = InstanceSurround.standing_plates(layout, frame, cell, StringName(str(claims[cell])))
			if standing.is_empty():
				# No room of the footprint stands in the cell: the footprint's own ground or model is what is drawn there (LocalSpaceRoot),
				# which this check does not see; counted, not judged.
				apart += 1
				continue
			var cuts: Array[Rect2] = InstanceSurround.footprint_cut(cell, standing)
			if HeadlessWorld.flag("whole-cells"):
				cuts = [RectIndex.cell_rect(cell)] as Array[Rect2]   # the rule before FIX.893, for a before/after count
			var plates_here: Array[Rect2] = []
			for id: String in layout.rooms_at(frame, cell):
				var plate: Rect2 = layout.ground.plate_rect(id)
				if plate.has_area():
					plates_here.append(plate)
			cells += 1
			var holes: int = 0
			for j: int in range(SAMPLES):
				for i: int in range(SAMPLES):
					var point := Vector2(cell.x - 0.5 + (i + 0.5) / SAMPLES, cell.y - 0.5 + (j + 0.5) / SAMPLES)
					if not cuts.any(func(cut: Rect2) -> bool: return cut.has_point(point)):
						continue
					if not plates_here.any(func(plate: Rect2) -> bool: return plate.grow(MapLayout.RECT_EPSILON).has_point(point)):
						holes += 1
			if holes > 0:
				points += holes
				holed.append("%s footprint %s cell %d,%d,%d: %d of %d points (rooms %s)" % [frame, claims[cell], cell.x, cell.y, cell.z, holes,
					SAMPLES * SAMPLES, ",".join(layout.rooms_at(frame, cell))])
	for line: String in holed:
		print("plate_cut_check: HOLE frame %s" % line)
	print(("plate_cut_check: frames: %d frames with a land, %d footprint cells with rooms of the footprint standing in them, %d with a hole "
		+ "(%d points); %d footprint cells with none (the footprint's own ground or model, not judged)") % [frames, cells, holed.size(), points, apart])
	return not holed.is_empty()

