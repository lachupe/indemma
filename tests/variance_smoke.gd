# tier: map
extends "res://tests/test_support.gd"

# Variance in what repeats: the stones of a bank, a hedgerow, the road, the roofs.
#
#   ./run.sh --headless --script tests/variance_smoke.gd -- --map=/path/to/arda.xml
#
# Everything that varies is seeded from the place, so the same room must build identically twice;
# the two rooms sharing a boundary must build the same band across it; a bank draws on several rocks;
# a thicket must wander off the straight edge, rise and fall,
# run into both rooms, leave no gap and reach no further than a way up or down stands clear of it,
# both rooms building it at the same places; the road must be drawn by the full-resolution track rather than one coarse octave of
# noise; and roofs must differ from one building to the next while staying clear of the walls
# under them. Headless: nothing is drawn.

const MapSource = preload("res://tests/map_source.gd")

## Hollin Road, with a rocky bank along its south side, as in the user's screenshot; a tunnel in
## Goblin-town; Bree; the Hedge-trail east of Bree, closed by a hedge on its north side, on level ground.
const BANK_ROOM: String = "12641"
const CAVE_ROOM: String = "9215"
const TOWN_AREA: String = "Bree"
const HEDGE_ROOM: String = "5055"
const HEDGE_SIDE: int = 1
## Rooms whose every closed hedge side must be one hedgerow without a gap: the Hedge-trail's, a field of Hobbiton's,
## the scrub of 118801, a wood's (105945), a marsh's, where the hedge stands on the land (11088), and foothills (104653),
## none of them on a slope FIX.20 leaves bare.
## How much a level thicket's outline from above must wander (outline_wander()): its reach from the edge into either
## room, along the edge, by more than OUTLINE_SPREAD (standard deviation) and over a range of more than OUTLINE_RANGE.
## Before 2026-09-30's second pass the Hedge-trail's measured 0.27 and 0.34 into its rooms, ranges 1.0 and 1.2.
const OUTLINE_SPREAD: float = 0.4
const OUTLINE_RANGE: float = 1.6
const HEDGE_ROOMS: Array[String] = ["5055", "5056", "5071", "2422", "118801", "105945", "11088", "104653"]

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var notes: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var path: String = MapSource.require()
	if path.is_empty():
		end_test(1)
		return
	catalogue = MapCatalogue.new()
	check(catalogue.load_map(path), "The map loads")
	overlay = MapOverlay.new()
	check(OverlayMerge.load_files(overlay, MapSource.layers(), catalogue, false), "The shipped layers load: " + overlay.error)
	check_same_twice()
	check_bank()
	check_hedge()
	check_road()
	check_rocks()
	await check_roofs()
	for line: String in notes:
		print(line)
	print("Variance smoke: " + ("FAILED" if failed else "ok"))
	if not failed:
		print("PASS: stable variance, varied banks, hedgerows, full-resolution roads, varied roofs clear of the walls")
	end_test(1 if failed else 0)

func build(id: String, at: Vector3 = Vector3.ZERO) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.position = at
	view.build_map_room(catalogue, overlay, id)
	return view

## Every mesh in a room, with its transform and material, in the order the room holds them. A
## mesh or material made for the room alone, such as its floor, is described by what it is
## rather than by which instance it is.
func signature(view: MapRoomView) -> Array[String]:
	var lines: Array[String] = []
	for child: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		lines.append("%s|%s|%s" % [describe_mesh(mesh_view.mesh), mesh_view.transform, describe_material(mesh_view.material_override)])
	# A side's band is drawn in batches (MapRoomView.build_band()), whose placements they keep.
	for child: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := child as MultiMeshInstance3D
		if batch.has_meta("band"):
			lines.append("%s|%s|%s" % [describe_mesh(batch.multimesh.mesh), str(BatchPoses.of(batch)), describe_material(batch.material_override)])
	return lines

func describe_mesh(mesh: Mesh) -> String:
	if mesh == null:
		return "-"
	return mesh.resource_path if not mesh.resource_path.is_empty() else "%s:%s" % [mesh.get_class(), mesh.get_aabb()]

func describe_material(material: Material) -> String:
	var shaded := material as ShaderMaterial
	if shaded != null:
		var words: Array[String] = [str(shaded.shader.resource_path)]
		for name: String in ["tint", "saturation", "lift", "detail_kind", "ground_color", "map_origin", "road_widths", "road_styles"]:
			words.append(str(shaded.get_shader_parameter(name)))
		return ",".join(words)
	var plain := material as StandardMaterial3D
	return str(plain.albedo_color) if plain != null else "-"

func check_same_twice() -> void:
	for id: String in [BANK_ROOM, CAVE_ROOM, HEDGE_ROOM]:
		var first: MapRoomView = build(id)
		var second: MapRoomView = build(id)
		var a: Array[String] = signature(first)
		var b: Array[String] = signature(second)
		check(a.size() > 0 and a == b, "Room %s builds identically twice (%d and %d meshes)" % [id, a.size(), b.size()])
		first.free()
		second.free()
	notes.append("same twice: rooms %s, %s and %s build the same meshes, transforms and materials" % [BANK_ROOM, CAVE_ROOM,
		HEDGE_ROOM])

## The pieces of one side's band (MapRoomView.build_band()), in the room's frame, ordered along the edge: {"mesh", "at",
## "role", "piece", "material"}.
func band(view: MapRoomView, side: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in view.wall_groups[side].get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not batch.has_meta("band"):
			continue
		var into: Transform3D = view.global_transform.affine_inverse() * batch.global_transform
		for placement: Transform3D in BatchPoses.of(batch):
			found.append({"mesh": batch.multimesh.mesh, "at": into * placement, "role": str(batch.get_meta("role")),
				"piece": str(batch.get_meta("kit_piece")), "material": batch.material_override})
	var along: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["at"] as Transform3D).origin.dot(along) < (b["at"] as Transform3D).origin.dot(along))
	return found

## Where a band's pieces stand on the map, as words to compare: the piece and where it stands, from `view` placed where
## it is.
func band_places(view: MapRoomView, side: int) -> Array[String]:
	var found: Array[String] = []
	for piece: Dictionary in band(view, side):
		var at: Vector3 = view.global_transform * (piece["at"] as Transform3D).origin
		found.append("%s %.2f %.2f" % [piece["piece"], snappedf(at.x, 0.01), snappedf(at.z, 0.01)])
	found.sort()
	return found

## A rocky bank on the river (MapRoomView.band_rocks()): a band of many pieces of several rocks in more than one shade,
## its top broken, broken stones about it, reaching no further than BAND_LINE_MOST from the edge (Y.2b); the room across (the river)
## builds the same band on the land.
func check_bank() -> void:
	var here: MapRoomView = build(BANK_ROOM)
	var side: int = 3
	check(here.boundary_styles[side] == "rock", "Room %s has a rocky bank on its south side" % BANK_ROOM)
	# Where the bake draws the side (SideDraw: its course of rocks, FEAT.67 P2.2; since S2 also a side carrying a gate's join, as this
	# one), the room builds no band there: the variety of the bake's course is the bake's (tests/test_side_pieces.py).
	if SidePieces.drawn_in(catalogue, BANK_ROOM, side):
		check(band(here, side).is_empty(), "Room %s builds no band where the bake draws its bank" % BANK_ROOM)
		notes.append("bank: %s south is drawn by the bake; the room's band variety is not asked there" % BANK_ROOM)
		return
	var pieces: Array[Dictionary] = band(here, side)
	check(pieces.size() >= 10, "The bank is a band of rocks: %d pieces" % pieces.size())
	var kinds: Dictionary[Mesh, bool] = {}
	var shades: Dictionary[Material, bool] = {}
	var tops: Array[float] = []
	var rubble: int = 0
	var reach: float = 0.0
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var edge: float = (here.normals[side] * Grid.SIZE * 0.5).dot(across_axis)
	for piece: Dictionary in pieces:
		var box: AABB = (piece["at"] as Transform3D) * (piece["mesh"] as Mesh).get_aabb()
		if piece["role"] in ["boulder", "big", "rubble"]:
			kinds[piece["mesh"]] = true
			shades[piece["material"]] = true
			tops.append(box.end.y)
		rubble += 1 if piece["role"] == "rubble" else 0
		reach = maxf(reach, maxf(box.end.dot(across_axis) - edge, edge - box.position.dot(across_axis)))
	tops.sort()
	check(kinds.size() >= 3, "The bank draws on several rocks: %d" % kinds.size())
	check(shades.size() >= 2, "in more than one shade: %d" % shades.size())
	check(not tops.is_empty() and tops.back() - tops.front() > 0.6, "and its top line is broken: %s" % str(tops))
	check(rubble > 0, "Broken stones lie about it: %d" % rubble)
	check(reach <= maxf(BandGrowth.STEEP_REACH, RoomBands.BAND_LINE_MOST) + 0.05, "reaching no further than the band's reach: %.2f" % reach)
	var beyond: String = ""
	for other: String in catalogue.cells.get(catalogue.coordinate(BANK_ROOM) + Grid.OFFSETS[side], []):
		beyond = other
	check(not beyond.is_empty(), "Room %s has a neighbour to the south" % BANK_ROOM)
	if not beyond.is_empty():
		var there: MapRoomView = build(beyond, Vector3(0.0, 0.0, Grid.SIZE))
		var mine: Array[String] = band_places(here, side)
		var theirs: Array[String] = band_places(there, (side + 2) % 4)
		check(mine == theirs, "Room %s builds the same bank along the shared edge (%d and %d pieces)" % [beyond, mine.size(), theirs.size()])
		there.free()
	notes.append("bank: %d pieces of %d rocks in %d shades, tops %.2f to %.2f, %d broken stones, reach %.2f" % [
		pieces.size(), kinds.size(), shades.size(), tops.front() if not tops.is_empty() else 0.0,
		tops.back() if not tops.is_empty() else 0.0, rubble, reach])
	here.free()

## A thicket (MapRoomView.band_thicket()): its body wanders off the straight edge, rises and falls, of several kinds and
## shades, runs into both rooms and no further than BAND_LINE_MOST either way (BAND_REACH from its wandering line), leaves no gap along the edge, and the room
## across builds the same pieces at the same places, so the window may show either copy. Then every closed hedge side
## of HEDGE_ROOMS on level ground: masses only (NatureKit.HEDGE_MASSES) but for its trees and tufts, and what they cover
## as drawn leaves no line of bare ground through them from above nor an open foot at eye level.
func check_hedge() -> void:
	var here: MapRoomView = build(HEDGE_ROOM)
	var side: int = HEDGE_SIDE
	check(here.boundary_styles[side] == "hedge" and not here.open_sides[side], "Room %s has a closed hedge on its north side" % HEDGE_ROOM)
	# Where the bake draws the side (SideDraw, FEAT.67 P2.2, as check_bank()), the room builds no band there: the thicket's
	# variety is the bake's (tests/test_side_pieces.py).
	if SidePieces.drawn_in(catalogue, HEDGE_ROOM, side):
		check(band(here, side).is_empty(), "Room %s builds no band where the bake draws its hedge" % HEDGE_ROOM)
		notes.append("thicket: %s north is drawn by the bake; the room's band variety is not asked there" % HEDGE_ROOM)
		here.free()
		return
	var pieces: Array[Dictionary] = band(here, side)
	check(pieces.size() >= 12, "The thicket is a band of masses: %d" % pieces.size())
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var edge: float = (here.normals[side] * Grid.SIZE * 0.5).dot(across_axis)
	var inward: float = -here.normals[side].dot(across_axis)
	var offsets: Array[float] = []
	var tops: Array[float] = []
	var spans: Array[Vector2] = []
	var reach: float = 0.0
	var depths := Vector2.ZERO
	var kinds: Dictionary[Mesh, bool] = {}
	var shades: Dictionary[Material, bool] = {}
	for piece: Dictionary in pieces:
		var box: AABB = (piece["at"] as Transform3D) * (piece["mesh"] as Mesh).get_aabb()
		if piece["role"] == "body":
			offsets.append((piece["at"] as Transform3D).origin.dot(across_axis) - edge)
			tops.append(box.end.y)
		if piece["role"] in ["body", "fringe"]:
			spans.append(Vector2(box.position.dot(axis), box.end.dot(axis)))
			kinds[piece["mesh"]] = true
			shades[piece["material"]] = true
		reach = maxf(reach, maxf(box.end.dot(across_axis) - edge, edge - box.position.dot(across_axis)))
		var ends: Array[float] = [(box.position.dot(across_axis) - edge) * inward, (box.end.dot(across_axis) - edge) * inward]
		depths = Vector2(maxf(depths.x, ends.max()), maxf(depths.y, -ends.min()))
	offsets.sort()
	tops.sort()
	if offsets.is_empty():
		here.free()
		check(false, "The thicket has a body")
		return
	check(offsets.back() - offsets.front() > 1.0, "It wanders off the straight edge: %.2f to %.2f across it" % [offsets.front(), offsets.back()])
	check(tops.back() - tops.front() > 0.6, "and rises and falls: tops %.2f to %.2f" % [tops.front(), tops.back()])
	check(tops.back() > 2.6, "and stands tall in places: %.2f" % tops.back())
	check(kinds.size() >= 3 and shades.size() >= 2, "of several kinds (%d) in several shades (%d)" % [kinds.size(), shades.size()])
	# Its line wanders off the edge (RoomBands.band_line(), TODO Y.2b), BAND_REACH either way of it, within BAND_LINE_MOST.
	check(reach <= RoomBands.BAND_LINE_MOST + 0.05, "reaching no further than %.1f from the edge either way: %.2f" % [RoomBands.BAND_LINE_MOST, reach])
	check(depths.x > 1.5 and depths.y > 1.5, "into both rooms: %.2f into this one, %.2f into the one across" % [depths.x, depths.y])
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var covered: float = -Grid.SIZE * 0.5 + 0.5
	var hole: float = 0.0
	for span: Vector2 in spans:
		hole = maxf(hole, span.x - covered)
		covered = maxf(covered, span.y)
	hole = maxf(hole, Grid.SIZE * 0.5 - 0.5 - covered)
	check(hole <= 0.0, "with no gap along the edge: the widest %.2f" % hole)
	var beyond: String = ""
	for other: String in catalogue.cells.get(catalogue.coordinate(HEDGE_ROOM) + Grid.OFFSETS[side], []):
		beyond = other
	check(not beyond.is_empty(), "Room %s has a neighbour to the north" % HEDGE_ROOM)
	if not beyond.is_empty():
		var there: MapRoomView = build(beyond, here.normals[side] * Grid.SIZE)
		var mine: Array[String] = band_places(here, side)
		var theirs: Array[String] = band_places(there, (side + 2) % 4)
		check(mine == theirs, "Room %s builds the same thicket at the same places (%d and %d pieces)" % [beyond, mine.size(), theirs.size()])
		there.free()
	notes.append("hedge: %d pieces of %d kinds in %d shades, its body %.2f to %.2f across the edge, tops %.2f to %.2f, %.2f into this room and %.2f across, reach %.2f" % [
		pieces.size(), kinds.size(), shades.size(), offsets.front(), offsets.back(), tops.front(), tops.back(), depths.x, depths.y, reach])
	# Its outline from above wanders (the user: "less straight line and more natural"): how far the growth reaches from the
	# edge either way, a column 0.1 along it at a time, varies along the edge.
	var plan_here: PackedByteArray = hedge_cover(here, side, pieces)["plan"]
	var wander: Vector4 = outline_wander(plan_here)
	check(wander.x > OUTLINE_SPREAD and wander.y > OUTLINE_SPREAD,
		"Its outline from above wanders: the reach into either room varies by %.2f and %.2f (standard deviation), over %.2f" % [
		wander.x, wander.y, OUTLINE_SPREAD])
	check(wander.z > OUTLINE_RANGE and wander.w > OUTLINE_RANGE,
		"and runs from near the edge to well beyond it: ranges %.2f and %.2f, over %.2f" % [wander.z, wander.w, OUTLINE_RANGE])
	notes.append("hedge outline: reach from the edge varies by %.2f and %.2f (standard deviation), ranges %.2f and %.2f" % [
		wander.x, wander.y, wander.z, wander.w])
	here.free()
	var masses: Dictionary[Mesh, bool] = {}
	for piece: String in NatureKit.HEDGE_MASSES:
		masses[NatureMeshes.hedge_mesh(piece)] = true
	var sides: int = 0
	var open: float = 0.0
	for id: String in HEDGE_ROOMS:
		var view: MapRoomView = build(id)
		for s: int in range(view.boundary_styles.size()):
			if view.boundary_styles[s] != "hedge" or view.open_sides[s]:
				continue
			var growth: Array[Dictionary] = band(view, s)
			if growth.is_empty():
				continue
			var alone: int = 0
			var hillside: bool = false
			for piece: Dictionary in growth:
				hillside = hillside or piece["role"] in ["tree", "boulder", "undergrowth"]
				if not piece["role"] in ["hedge_tree", "tree", "tuft", "undergrowth", "boulder", "outlier_tree"]:
					alone += 0 if masses.has(piece["mesh"]) else 1
			check(alone == 0, "Room %s's hedge side %d is all masses, no leafy bush standing alone: %d alone" % [id, s, alone])
			if hillside:
				continue
			sides += 1
			# What the pieces cover, as drawn: from above no path of bare ground 0.3 wide crosses the band; at eye level it is
			# closed from the ground to 0.35 all along.
			var cover: Dictionary = hedge_cover(view, s, growth)
			# Where the band turns a corner into the next side it runs only to the middle of its curve (band_ends): the next
			# side's band goes on from there.
			var ends: Vector2 = view.band_ends[s]
			var columns := Vector2i(maxi(9, floori((ends.x + 8.5) / 0.1) + 15) if ends.x > -INF else 9,
				mini(161, floori((ends.y + 8.5) / 0.1) - 15) if ends.y < INF else 161)
			var through: bool = crossed(cover["plan"], columns)
			check(not through, "Room %s's hedge side %d has no line of bare ground through it from above" % [id, s])
			var foot: float = open_foot(cover["rise"], columns)
			check(foot < 0.1, "Room %s's hedge side %d has none at its foot at eye level: open for %.2f" % [id, s, foot])
			open = maxf(open, foot)
		view.free()
	# A side the bake placed pieces on is drawn by SideDraw and has no old hedge band (FEAT.67 P1.6): it is not judged here, so the
	# sample shrinks as the bake takes sides over; it must only not be empty.
	check(sides >= 1, "The sampled rooms have closed hedge sides on level ground to check: %d" % sides)
	notes.append("thickets: %d closed hedge sides on level ground in %d rooms, open at the foot %.2f" % [sides, HEDGE_ROOMS.size(), open])

## What one side's pieces (band()) cover as drawn, their triangles rasterized in cells 0.1 long along the edge, from 8.5
## before its middle to 8.5 after: in plan 0.1 across it, PLAN_HALF either way of the edge ("plan"); in elevation 0.05 high, from
## the ground under each point to 0.35 over it ("rise").
## How far either way of the edge hedge_cover()'s plan reaches, and its rows of 0.1: 5, since a band's line wanders off
## the edge (RoomBands.band_line(), TODO Y.2b) and its growth reaches up to BAND_LINE_MOST from it; it was 3.
const PLAN_HALF: float = 5.0
const PLAN_ROWS: int = 100

func hedge_cover(view: MapRoomView, side: int, pieces: Array[Dictionary]) -> Dictionary:
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var edge: float = (view.normals[side] * Grid.SIZE * 0.5).dot(across_axis)
	var plan := PackedByteArray()
	plan.resize(170 * PLAN_ROWS)
	var rise := PackedByteArray()
	rise.resize(170 * 7)
	for piece: Dictionary in pieces:
		var mesh: Mesh = piece["mesh"]
		var local: Transform3D = piece["at"]
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if order.is_empty():
				for i: int in range(vertices.size()):
					order.append(i)
			var placed := PackedVector3Array()
			placed.resize(vertices.size())
			for i: int in range(vertices.size()):
				var p: Vector3 = local * vertices[i]
				placed[i] = Vector3(p.dot(axis) + 8.5, p.dot(across_axis) - edge + PLAN_HALF, p.y - RoomGroundFrame.ground_here(view, p))
			for t: int in range(0, order.size() - 2, 3):
				var a: Vector3 = placed[order[t]]
				var b: Vector3 = placed[order[t + 1]]
				var c: Vector3 = placed[order[t + 2]]
				fill_cells(plan, 170, PLAN_ROWS, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y), Vector2(0.1, 0.1))
				if minf(a.z, minf(b.z, c.z)) < 0.35:
					fill_cells(rise, 170, 7, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(0.1, 0.05))
	return {"plan": plan, "rise": rise}

## Marks the cells of `grid` (`columns` by `rows`, each `cell` large) whose middles lie in the triangle a b c.
func fill_cells(grid: PackedByteArray, columns: int, rows: int, a: Vector2, b: Vector2, c: Vector2, cell: Vector2) -> void:
	var area: float = (b - a).cross(c - a)
	if absf(area) < 1e-9:
		return
	var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	for y: int in range(maxi(floori(low.y / cell.y), 0), mini(floori(high.y / cell.y), rows - 1) + 1):
		for x: int in range(maxi(floori(low.x / cell.x), 0), mini(floori(high.x / cell.x), columns - 1) + 1):
			var p := Vector2((x + 0.5) * cell.x, (y + 0.5) * cell.y)
			var u: float = (b - p).cross(c - p) / area
			var v: float = (c - p).cross(a - p) / area
			if u >= -0.02 and v >= -0.02 and 1.0 - u - v >= -0.02:
				grid[y * columns + x] = 1

## Whether a path of bare ground at least 0.3 wide crosses a hedgerow's plan cover (hedge_cover()) from one side of it to
## the other, anywhere along the side short of 0.4 from its ends, where the sides meeting at a corner take over.
func crossed(plan: PackedByteArray, columns := Vector2i(9, 161)) -> bool:
	var free := PackedByteArray()
	free.resize(170 * PLAN_ROWS)
	for y: int in range(PLAN_ROWS):
		for x: int in range(columns.x, columns.y):
			var clear: bool = true
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var xx: int = x + dx
					if xx < columns.x or xx >= columns.y or plan[clampi(y + dy, 0, PLAN_ROWS - 1) * 170 + xx] != 0:
						clear = false
			free[y * 170 + x] = 1 if clear else 0
	var seen := PackedByteArray()
	seen.resize(170 * PLAN_ROWS)
	var queue: Array[int] = []
	for x: int in range(columns.x, columns.y):
		if free[x] != 0:
			seen[x] = 1
			queue.append(x)
	while not queue.is_empty():
		var at: int = queue.pop_back()
		if at / 170 == PLAN_ROWS - 1:
			return true
		for step: int in [1, -1, 170, -170]:
			var next: int = at + step
			if next < 0 or next >= 170 * PLAN_ROWS or (absi(step) == 1 and next / 170 != at / 170):
				continue
			if free[next] != 0 and seen[next] == 0:
				seen[next] = 1
				queue.append(next)
	return false

## How long the widest stretch is, short of 0.4 from the side's ends, where a hedgerow's elevation cover (hedge_cover())
## leaves the ground open to 0.35 over it: seen through at eye level.
## How much a thicket's outline from above wanders (hedge_cover()'s "plan"): along the edge, 0.1 at a time over its
## middle 15, the farthest growth from the edge into each room; (standard deviation into this room, into the room across,
## range into this room, range across).
func outline_wander(plan: PackedByteArray) -> Vector4:
	var reach: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for x: int in range(10, 160):
		var far := Vector2.ZERO
		for y: int in range(PLAN_ROWS):
			if plan[y * 170 + x] != 0:
				var across: float = (y + 0.5) * 0.1 - PLAN_HALF
				far = Vector2(maxf(far.x, across), maxf(far.y, -across))
		reach[0].append(far.x)
		reach[1].append(far.y)
	var result: Array[float] = []
	var ranges: Array[float] = []
	for values: PackedFloat32Array in reach:
		var mean: float = 0.0
		for v: float in values:
			mean += v
		mean /= values.size()
		var spread: float = 0.0
		var low: float = INF
		var high: float = -INF
		for v: float in values:
			spread += (v - mean) * (v - mean)
			low = minf(low, v)
			high = maxf(high, v)
		result.append(sqrt(spread / values.size()))
		ranges.append(high - low)
	# Into this room first: the plan runs across_axis-ward, which is into this room on a north side (HEDGE_SIDE).
	return Vector4(result[0], result[1], ranges[0], ranges[1])

func open_foot(rise: PackedByteArray, columns := Vector2i(9, 161)) -> float:
	var run: int = 0
	var widest: int = 0
	for x: int in range(columns.x, columns.y):
		var closed: bool = false
		for y: int in range(7):
			closed = closed or rise[y * 170 + x] != 0
		run = 0 if closed else run + 1
		widest = maxi(widest, run)
	return widest * 0.1

func check_road() -> void:
	var code: String = with_includes(MapTerrain.GROUND_SHADER.code)
	check(not code.contains("noise(p * 11.0)") and not code.contains("surface *= 1.0 - rut * 0.20"),
		"not by the single coarse octave it used to be")
	var view: MapRoomView = build(BANK_ROOM)
	var floor_view := view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	check(floor_view != null, "The road room has a floor")
	if floor_view != null:
		var material := floor_view.material_override as ShaderMaterial
		check(material != null and material.shader in [RoomAttach.KEYED_SHADERS[GroundProducer.WATER], RoomAttach.KEYED_SHADERS[GroundProducer.LAND]],
			"drawn with the terrain shader")
		var widths: Vector4 = material.get_shader_parameter("road_widths")
		check(widths.x > 0.0 and widths.z > 0.0, "with the road running west and east: %s" % widths)
		check(view.ground_facts.cell(Vector3i.MAX) == catalogue.coordinate(BANK_ROOM), "and the room knows its cell")
	# The detail term reaches rock and stone, and nothing else.
	var stones: Array[Dictionary] = band(view, 3).filter(func(piece: Dictionary) -> bool: return piece["role"] == "rubble")
	if not stones.is_empty():
		var rock := stones[0]["material"] as ShaderMaterial
		check(int(rock.get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK, "A bank's stone takes the rock grain")
		check(int(Palette.faded(rock).get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK, "and keeps it when it fades")
	var leaf: Mesh = NatureMeshes.mesh("tree_broadleaf")
	if leaf != null:
		var tree: ShaderMaterial = Palette.shade(leaf.surface_get_material(0) as StandardMaterial3D, Color.WHITE)
		check(int(tree.get_shader_parameter("detail_kind")) == Palette.DETAIL_NONE, "A tree takes none")
	notes.append("road: the track, the cobbles and the integer hash are in the terrain shader; the road room's floor runs west to east")
	view.free()

## TODO 4.3: every rock the packs have, where it fits, none of it near white, and no stretch of country one colour of
## stone. "use everything available, esp. where it fits. I think I didn't like full all-white rocks everywhere."
const ROCK_TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "RAPIDS", "SHALLOW", "FOREST", "BRUSH", "FIELD"]
const ROCK_SAMPLE: int = 10
## The most a rock's albedo may be, as the palette draws it in ordinary country before the room's tone: the rock's own
## dirt is 0.40. The kit's grey stone_ rocks, which came out nearly white, were the kit's pale blue muted, about 0.63.
const ROCK_ALBEDO_MAX: float = 0.5

func check_rocks() -> void:
	# Every committed rock piece loads, and each pool has pieces from more than one pack.
	var pieces: Dictionary[String, bool] = {}
	for pool: String in NatureKit.ROCK_POOLS:
		var present: Array[String] = NatureKit.pool(pool)
		check(present.size() >= 4, "The %s pool has several rocks: %s" % [pool, present])
		for piece: String in NatureKit.ROCK_POOLS[pool]:
			pieces[piece] = true
	for piece: String in NatureKit.BANK_ROCKS + NatureKit.FOOT_STONES:
		pieces[piece] = true
	var loaded: int = 0
	var packs: Dictionary[String, bool] = {}
	var brightest: String = ""
	var brightest_albedo: float = 0.0
	var stone_albedo: float = -1.0
	for piece: String in pieces:
		var entry: Dictionary = NatureKit.PIECES.get(piece, {})
		check(not entry.is_empty(), "Rock %s is a piece" % piece)
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if str(entry.get("pack", "")) == "emaceart" and not TownKit.available():
			continue
		check(mesh != null, "Rock %s loads" % piece)
		if mesh == null:
			continue
		loaded += 1
		packs[str(entry.get("pack", ""))] = true
		var albedo: float = rock_albedo(mesh)
		check(albedo < ROCK_ALBEDO_MAX, "Rock %s is not near white: albedo %.2f" % [piece, albedo])
		if albedo > brightest_albedo:
			brightest_albedo = albedo
			brightest = piece
		if piece == "grey_boulder":
			stone_albedo = albedo
	check(loaded >= 45, "Every rock of the packs is used: %d" % loaded)
	check(packs.size() >= 5, "from every pack: %s" % [packs.keys()])
	check(stone_albedo > 0.0 and stone_albedo < 0.47, "The kit's grey stone_ rock is grey: albedo %.2f" % stone_albedo)
	# Rooms of each kind of country draw several kinds of rock between them, and each its own two tones.
	var kinds: Dictionary[String, bool] = {}
	var tone_pairs: Dictionary[String, bool] = {}
	var by_terrain: Dictionary[String, Dictionary] = {}
	var rooms: Array[String] = []
	var counts: Dictionary[String, int] = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var kind: String = catalogue.layout.terrain_of(id)
		if kind in ROCK_TERRAINS and int(counts.get(kind, 0)) < ROCK_SAMPLE and catalogue.layout.frame_of(id) == MapLayout.WORLD:
			counts[kind] = int(counts.get(kind, 0)) + 1
			rooms.append(id)
	var uniform: int = 0
	var toned_rooms: int = 0
	for id: String in rooms:
		var view: MapRoomView = build(id)
		var terrain: String = catalogue.layout.terrain_of(id)
		if not by_terrain.has(terrain):
			by_terrain[terrain] = {}
		var room_tones: Array = []
		for node: Node in view.find_children("Terrain_*", "MultiMeshInstance3D", true, false):
			var kind: String = str(node.name).trim_prefix("Terrain_")
			if not NatureKit.is_rock(kind) or not node.has_meta("tones"):
				continue
			kinds[kind] = true
			by_terrain[terrain][kind] = true
			room_tones = node.get_meta("tones")
		if not room_tones.is_empty():
			toned_rooms += 1
			tone_pairs[str(room_tones)] = true
			if room_tones[0] == room_tones[1]:
				uniform += 1
		view.free()
	check(kinds.size() >= 20, "Rooms of %d kinds of country strew %d kinds of rock between them" % [by_terrain.size(), kinds.size()])
	for terrain: String in ["MOUNTAINS", "HILLS", "RAPIDS"]:
		check((by_terrain.get(terrain, {}) as Dictionary).size() >= 3, "%s rooms draw several rocks: %s" % [terrain, by_terrain.get(terrain, {}).keys()])
	check(toned_rooms >= 20 and tone_pairs.size() >= 5, "Rock is drawn in several tones from room to room: %d pairs in %d rooms" % [
		tone_pairs.size(), toned_rooms])
	check(uniform * 5 <= toned_rooms, "and most rooms mix two of them: %d of %d in one" % [uniform, toned_rooms])
	# A bank takes a tone of its edge, and not the same one along every edge.
	var bank_tones: Dictionary[String, bool] = {}
	var here: MapRoomView = build(BANK_ROOM)
	for side: int in range(4):
		for step: int in range(9):
			bank_tones[str(RoomBorders.bank_tone(here, side, here.edge_key(side) + ":rock", step))] = true
	here.free()
	check(bank_tones.size() >= 2, "A room's banks are drawn in more than one tone: %d" % bank_tones.size())
	notes.append("rocks: %d pieces from %d packs, the palest %s at albedo %.2f, the grey stone_ at %.2f; %d kinds in %d rooms, %d tone pairs" % [
		loaded, packs.size(), brightest, brightest_albedo, stone_albedo, kinds.size(), rooms.size(), tone_pairs.size()])

## What colour a rock is drawn, as luminance, in ordinary country: its rock material through the palette (the tint,
## which carries a flat material's tone), times the mean of its colour map under its own UVs for a textured one.
func rock_albedo(mesh: Mesh) -> float:
	var surface: int = 0
	for s: int in range(mesh.get_surface_count()):
		var candidate := mesh.surface_get_material(s) as StandardMaterial3D
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			surface = s
			break
	var material: ShaderMaterial = Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Palette.COUNTRY,
		Palette.SATURATION)
	var tint: Color = material.get_shader_parameter("tint")
	var light: float = tint.r * 0.2126 + tint.g * 0.7152 + tint.b * 0.0722
	if not bool(material.get_shader_parameter("use_texture")):
		return light
	var texture: Texture2D = material.get_shader_parameter("source_texture")
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	var uvs: PackedVector2Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV]
	var total: float = 0.0
	for uv: Vector2 in uvs:
		var texel: Color = image.get_pixel(clampi(int(fposmod(uv.x, 1.0) * image.get_width()), 0, image.get_width() - 1),
			clampi(int(fposmod(uv.y, 1.0) * image.get_height()), 0, image.get_height() - 1))
		total += texel.r * 0.2126 + texel.g * 0.7152 + texel.b * 0.0722
	return light * total / maxf(float(uvs.size()), 1.0)

func check_roofs() -> void:
	var index := MapBuildings.new()
	index.configure(catalogue, overlay)
	var keys: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		if catalogue.field(id, "area", "") != TOWN_AREA:
			continue
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		keys.append(key)
	keys.sort()
	check(keys.size() >= 10, "Bree has buildings: %d" % keys.size())
	# A parent that knows the map, as the window does, so the lids can read the area.
	var holder_script := GDScript.new()
	holder_script.source_code = "extends Node3D\nvar catalogue: MapCatalogue\n"
	holder_script.reload()
	var holder: Node3D = holder_script.new()
	holder.set("catalogue", catalogue)
	root.add_child(holder)
	var look: Dictionary = {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY}
	var coverings: Dictionary[String, int] = {}
	var rises: Dictionary[float, bool] = {}
	var chimneys: int = 0
	var lids: int = 0
	for key: String in keys:
		var roof := MapRoof.new()
		roof.map_catalogue = holder.get("catalogue")
		roof.map_overlay = holder.get("overlay")
		holder.add_child(roof)
		roof.build(index.building(key), look)
		if roof.pieces.is_empty():
			roof.free()
			continue
		lids += 1
		coverings[roof.covering] = int(coverings.get(roof.covering, 0)) + 1
		rises[roof.rise] = true
		var lid: MeshInstance3D = roof.pieces[0]
		var box: AABB = lid.transform * lid.mesh.get_aabb()
		check(roof.base >= MapRoof.eave_height() - 0.001 and absf(box.position.y - roof.base) < 0.01,
			"The lid of %s starts clear of the walls: %.2f" % [key, box.position.y])
		check(absf(box.end.y - (roof.base + roof.rise)) < 0.01, "and rises to its own ridge: %.2f" % box.end.y)
		if NatureMeshes.mesh("roof_gable") != null:
			var material := lid.material_override as ShaderMaterial
			check(int(material.get_shader_parameter("detail_kind")) == int(MapRoof.COVERINGS[roof.covering]["detail"]),
				"and is drawn with its covering's grain (%s)" % roof.covering)
			# Every lid is the kit's (TODO 4.4: "Why not use the town kit? Use it."): its roof pieces, not the plain slopes.
			var parts: Array[String] = []
			for piece: MeshInstance3D in roof.pieces:
				parts.append(str(piece.name))
			check(parts.has("Roof") and not parts.has("Slopes") and not parts.has("Gables"),
				"The lid of %s is built from the town kit's pieces: %s" % [key, parts])
		var chimney := lid.get_node_or_null("Chimney") as MeshInstance3D
		if chimney != null:
			chimneys += 1
			var stack: AABB = lid.transform * (chimney.transform * chimney.mesh.get_aabb())
			check(stack.position.y >= roof.base + 0.25, "A chimney on %s stands on the roof, clear of the walls: %.2f" % [key, stack.position.y])
			check(stack.end.y > roof.base + 0.5 and stack.end.y < roof.base + roof.rise + 1.6, "and rises through it: %.2f" % stack.end.y)
			check(roof.covering != "slate", "only on a thatched or shingled house")
		# The same building gets the same roof again.
		var again := MapRoof.new()
		again.map_catalogue = holder.get("catalogue")
		again.map_overlay = holder.get("overlay")
		holder.add_child(again)
		again.build(index.building(key), look)
		check(again.covering == roof.covering and is_equal_approx(again.rise, roof.rise)
			and again.pieces[0].material_override == lid.material_override
			and (again.pieces[0].get_node_or_null("Chimney") != null) == (chimney != null),
			"Building %s gets the same roof every time" % key)
		again.free()
		roof.free()
	check(coverings.size() >= 2, "Bree's roofs are not all one covering: %s" % coverings)
	check(rises.size() >= 3, "nor one pitch: %d ridge heights" % rises.size())
	check(chimneys >= 1, "and some houses have a chimney")
	notes.append("roofs: %d lids in Bree, coverings %s, %d ridge heights, %d chimneys" % [lids, coverings, rises.size(), chimneys])
	# The plain lid, for a checkout without the kit's roof pieces, varies by its covering as the kit's does, with its
	# grain, through the palette shader that lays snow on it, drawn from both faces.
	var plain_tints: Dictionary[String, bool] = {}
	for covering: String in MapRoof.COVERINGS:
		var plain := MapRoof.new()
		holder.add_child(plain)
		plain.anchor_id = "plain"
		plain.covering = covering
		var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
		var reach: Dictionary[Vector3i, Array] = {Vector3i.ZERO: [true, true, true, true]}
		plain.build_plain_roof([Vector3i.ZERO], present, reach, Vector3i.ZERO, true, look)
		var slopes: MeshInstance3D = plain.pieces[0] if not plain.pieces.is_empty() else null
		var shaded := slopes.material_override as ShaderMaterial if slopes != null else null
		check(shaded != null and str(slopes.name) == "Slopes", "The plain %s lid's slopes are drawn through the palette" % covering)
		if shaded != null:
			check(int(shaded.get_shader_parameter("detail_kind")) == int(MapRoof.COVERINGS[covering]["detail"]),
				"with the %s grain" % covering)
			check(shaded.shader == Palette.BOTH_SHADER, "from both faces")
			plain_tints[str(shaded.get_shader_parameter("tint"))] = true
		plain.free()
	check(plain_tints.size() == MapRoof.COVERINGS.size(), "and in each covering's colour: %d" % plain_tints.size())
	holder.queue_free()
	await process_frame

## A shader's code with the files it includes put in after it, one level deep: the ground shader's body lives in
## terrain_body.gdshaderinc since the cliff look became its own variant (c9064e29), and Shader.code keeps only the
## `#include` line.
static func with_includes(code: String) -> String:
	var whole: String = code
	var include := RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
	for found: RegExMatch in include.search_all(code):
		whole += "\n" + FileAccess.get_file_as_string(found.get_string(1))
	return whole
