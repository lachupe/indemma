# tier: map
extends "res://tests/test_support.gd"

# The rectangle index of step R1 (docs/current/map-layout.md, "Rooms as rectangles"): over today's cells and
# whole-cell sizes every question the index answers gives what the cell lookups it replaced gave.
#
# - The index holds each room in exactly the cells its rectangle overlaps (cells_under()), and rect_of()
#   is its cell grown by its size;
# - beside() is the cell across that side for a room of one cell and the cells along it for a sized one,
#   in the same order; across() the exit's target where it is beside; adjacent() in one frame the same;
# - near() the rings of cells round the room, in the same order; pick_room() the room of the cell under
#   the point, the preferred one first; taken_by() and is_free() the rooms of the cell, and cell_free()
#   what it was;
#
# on the made-up maps of local_spaces_maps.gd and layout_order_smoke (spaces, hand sizes, a moved room),
# and with --map on 2,000 rooms of the real map laid out as the game lays it out, whose layout time it
# prints. A sized room's "cell" in these comparisons is the south-west cell of its rectangle, the one it
# grew from before R2; near() is compared only for rooms centred on a cell's middle. Since R3 a miniature's
# rooms are rectangles of the frame round it (MapLayout.realise()), not cells of a frame of their own: the
# comparison with the cell lookups leaves out those rooms and the rooms within three cells of one, and the
# index holds every room in the cells its rectangle overlaps, a miniature's too. On the real map the same holds for
# the rooms that stand off whole cells -- an instance's that a layer stands between cells or cuts smaller than one
# (data/overlays/pandora.json: Goblin-town's kennels and pens, half a cell apart in Pandora) as much as the world's
# that a hand squashed into a half of its cell (squashed_rooms(): the Bruinen pocket c1751321c, the arrow census
# b782bda34) -- and the rooms within four cells of one: for those the cell lookups and the rectangles are two
# questions, and the rectangles are the game's (squashed_agree() holds them).
#
# Step R2a, floats in the world frame (floats()): a room of 1 by 2 beside two rooms of 1 by 1; four rooms of
# 0.75 in three cells in a row, each beside the next and none overlapping; a room of 0.5 in a road's cell
# beside the road drawn at 0.5; a loft over a hall at +4.6 allowed where a room on the hall's level is not;
# sizes outside [0.25, 6] refused; a schema-2 file's sized rooms converted to centres and written back as
# schema 3, the rectangles unchanged.
#
#   ./run.sh --headless --script tests/rectangles_smoke.gd [-- --map=/path/to/arda.xml]

const SpaceFixture = preload("res://tests/space_fixture.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var failures: int = 0
var compared: Dictionary[String, int] = {}
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		failures += 1
		# Enough to see what differs; one failure per kind is as good as a thousand.
		if failures <= 20:
			push_error(message)

func run() -> void:
	made_up_spaces()
	made_up_sizes()
	floats()
	converted()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			real_map(argument.trim_prefix("--map="))
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("Rectangles smoke: compared %s" % compared)
	print("Rectangles smoke: " + ("FAILED (%d)" % failures if failed else "ok"))
	end_test(1 if failed else 0)

# --- Today's answers, as the cell lookups gave them before R1 --------------------------------------

## The cell a sized room grew from before R2: the south-west cell of its rectangle. cell_of() for one of one.
static func sw_cell(layout: MapLayout, id: String) -> Vector3i:
	return RectIndex.centre_cell(layout.rect_of(id).position + Vector2(0.5, 0.5), layout.storey_of(id))

static func old_beside(layout: MapLayout, id: String, side: int) -> Array:
	var frame: StringName = layout.frame_of(id)
	if layout.size_of(id) == Vector2i.ONE:
		return layout.rooms_at(frame, sw_cell(layout, id) + Grid.OFFSETS[side])
	var found: Array = []
	for cell: Vector3i in layout.edge_cells(id, side):
		for room: Variant in layout.rooms_at(frame, cell):
			if str(room) != id and not found.has(room):
				found.append(room)
	return found

## The rooms one storey up or down across a side, by cells: what stair_across() finds with the rectangles (MAPEDIT.16,
## da78cf46b), in a space's frame only, rooms of a miniature drawn in the frame round it left out.
static func old_stair(layout: MapLayout, id: String, side: int) -> Array:
	var frame: StringName = layout.frame_of(id)
	var found: Array = []
	if frame == MapLayout.WORLD or layout.realised(id):
		return found
	var cells: Array[Vector3i] = []
	if layout.size_of(id) == Vector2i.ONE:
		cells.append(sw_cell(layout, id) + Grid.OFFSETS[side])
	else:
		cells.assign(layout.edge_cells(id, side))
	for cell: Vector3i in cells:
		for dz: int in [-1, 1]:
			for room: Variant in layout.rooms_at(frame, cell + Vector3i(0, 0, dz)):
				if str(room) != id and not layout.realised(str(room)) and not found.has(room):
					found.append(room)
	return found

static func old_near(layout: MapLayout, id: String, radius: int, limit: int) -> Array[String]:
	var result: Array[String] = [id]
	var frame: StringName = layout.frame_of(id)
	var middle: Vector3i = layout.cell_of(id)
	for ring: int in range(radius + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				for candidate: String in layout.rooms_at(frame, middle + Vector3i(x, y, 0)):
					if not result.has(candidate) and result.size() < limit and not layout.deathtrap(candidate):
						result.append(candidate)
	return result

static func old_pick(layout: MapLayout, frame: StringName, cell: Vector3i, prefer: String) -> String:
	var candidates: Array = layout.rooms_at(frame, cell)
	if prefer in candidates:
		return prefer
	return str(candidates[0]) if not candidates.is_empty() else ""

static func old_covered(layout: MapLayout, id: String) -> Array[Vector3i]:
	var own: Vector3i = sw_cell(layout, id)
	var size: Vector2i = layout.size_of(id)
	var cells: Array[Vector3i] = []
	for dy: int in range(size.y):
		for dx: int in range(size.x):
			cells.append(own + Vector3i(dx, dy, 0))
	return cells

static func old_cell_free(layout: MapLayout, frame: StringName, cell: Vector3i) -> bool:
	if not layout.rooms_at(frame, cell).is_empty():
		return false
	if layout.doors.side_cell_taken(frame, cell):
		return false
	return not layout.claimed.cells.has(frame) or not (layout.claimed.cells[frame] as Dictionary).has(cell)

func count(what: String) -> void:
	compared[what] = compared.get(what, 0) + 1

# --- The comparison ------------------------------------------------------------------------------

## Every room of every frame is in the index in exactly the cells its rectangle overlaps.
func index_matches(layout: MapLayout, rooms: Array, label: String) -> void:
	var frames: Dictionary[StringName, bool] = {MapLayout.WORLD: true}
	for id: Variant in rooms:
		frames[layout.frame_of(str(id))] = true
	var registered: Dictionary[String, Array] = {}
	for frame: StringName in frames:
		var index: Dictionary = layout.index_of(frame)
		for cell: Vector3i in index:
			for room: String in index[cell]:
				check(layout.frame_of(room) == frame, "%s: room %s is in the index of %s but in frame %s" % [label, room, frame, layout.frame_of(room)])
				if not registered.has(room):
					registered[room] = []
				registered[room].append(cell)
	for id: Variant in rooms:
		var room: String = str(id)
		var want: Array[Vector3i] = layout.cells_under(room)
		var have: Array = registered.get(room, [])
		want.sort()
		have.sort()
		check(have == want, "%s: room %s is in the index at %s, its rectangle %s over %s" % [label, room, have, layout.rect_of(room), want])
		count("index")

## Whether a room of a miniature, a rectangle of the frame round it (MapLayout.realise(), R3), stands within
## `reach` cells of a room: the cell lookups' answers there are not the index's.
static func near_realised(layout: MapLayout, id: String, reach: int) -> bool:
	var index: Dictionary = layout.index_of(layout.frame_of(id))
	var cell: Vector3i = sw_cell(layout, id)
	var size: Vector2i = layout.size_of(id)
	for y: int in range(-reach, size.y + reach):
		for x: int in range(-reach, size.x + reach):
			for room: Variant in index.get(cell + Vector3i(x, y, 0), []):
				if layout.realised(str(room)):
					return true
	return false

## Whether a room's rectangle is not whole cells: a room a hand or a layer put between cells or cut smaller than
## one (data/overlays/pandora.json: Goblin-town's kennels and pens, half a cell apart in Pandora; the arrow
## census's squashes, squashed_rooms()).
static func off_cells(layout: MapLayout, id: String) -> bool:
	var rect: Rect2 = layout.rect_of(id)
	for value: float in [rect.position.x + 0.5, rect.position.y + 0.5, rect.size.x, rect.size.y]:
		if not is_equal_approx(value, roundf(value)):
			return true
	return false

## Whether a room, or a room within `reach` cells of it, stands off whole cells (off_cells()): the cell lookups'
## answers there are not the index's, as round a miniature's rooms.
static func near_off_cells(layout: MapLayout, id: String, reach: int) -> bool:
	if off_cells(layout, id):
		return true
	var index: Dictionary = layout.index_of(layout.frame_of(id))
	var cell: Vector3i = sw_cell(layout, id)
	var size: Vector2i = layout.size_of(id)
	for y: int in range(-reach, size.y + reach):
		for x: int in range(-reach, size.x + reach):
			for room: Variant in index.get(cell + Vector3i(x, y, 0), []):
				if off_cells(layout, str(room)):
					return true
	return false

# --- The rooms a hand placed off whole cells ------------------------------------------------------------------
#
# The rooms a hand squashed into a part of their cell hold the cell lookups and the rectangles apart: a room in
# the west half of a cell is not beside the room a whole cell east of it, though they share no cell, and a point
# in the half picks it, not the room its cell begins with. The rectangles are what the game draws, walks and
# picks by (docs/current/map-layout.md, "Rooms as rectangles"), so they are held here against the geometry itself, room by room,
# with the hand entries that placed them named: the cell lookups are not asked.

## The rooms of the world that stand off whole cells (off_cells()), those no miniature holds (realise()): the
## hand's squashes. The two rooms of the Bruinen pocket, squeezed into halves of their cell so that the bend
## (7517) can stand one cell west -- c1751321c, 2026-10-09, the user's 2026-10-08 "at the river, there two river
## rooms need to be compressed and squashed" -- and the arrow census's, each squeezed into a half (a third, in one
## street) of the cell it shares with the room beside it -- b782bda34, 2026-10-11, the user's 2026-10-10 "Ship
## the fix, skip the doubtful for now" and "this is very much desired movement". Every one of them says in its
## entry what it took away and how to undo it (data/overlays/spaces.json, origin hand, evidence arrow:<id>);
## no layout or rule code moved (FIX.152).
func squashed_rooms(layout: MapLayout) -> Array[String]:
	var found: Array[String] = []
	for id: String in layout.rooms.keys():
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or near_realised(layout, id, 4):
			continue
		if off_cells(layout, id):
			found.append(id)
	found.sort()
	return found

## Every room of a frame whose rectangle holds a point inside one cell, in the index's order: the point's own cell
## and the eight round it, since a rectangle that holds a point inside a cell overlaps that cell (rect_cells()),
## so nothing that holds it stands outside them.
static func rooms_holding(layout: MapLayout, point: Vector2, frame: StringName, storey: int) -> Array[String]:
	var found: Array[String] = []
	var middle: Vector3i = RectIndex.cell_at(point, storey)
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			for room: String in layout.rooms_at(frame, middle + Vector3i(x, y, 0)):
				if not found.has(room) and layout.rect_in(room, frame).grow(MapLayout.RECT_EPSILON).has_point(point):
					found.append(room)
	return found

## The square `radius` cells about a point, and the points of one cell: what near() and pick_room() are asked
## about a room a hand placed off whole cells.
static func square_about(centre: Vector2, radius: int) -> Rect2:
	return Rect2(centre - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)

static func cell_points(cell: Vector3i) -> Array[Vector2]:
	return [Vector2(cell.x, cell.y), Vector2(cell.x - 0.3, cell.y), Vector2(cell.x + 0.3, cell.y),
		Vector2(cell.x, cell.y - 0.3), Vector2(cell.x, cell.y + 0.3)]

## What the rectangle index answers about a room a hand placed off whole cells, and the cells round it: a point
## picks the room whose rectangle holds it (pick_room()), and near() names the rooms whose rectangle reaches the
## square about its centre, all of them and no other. The two are what agrees() leaves the cell lookups to answer
## for every room on whole cells.
func squashed_agree(layout: MapLayout, rooms: Array[String], label: String) -> void:
	var lines: PackedStringArray = []
	for id: String in rooms:
		var sharing: Array[String] = []
		for cell: Vector3i in layout.cells_under(id):
			for room: String in layout.rooms_at(MapLayout.WORLD, cell):
				if room != id and not sharing.has(room):
					sharing.append(room)
		lines.append("%s %s of %s%s" % [id, layout.rect_of(id), layout.cell_of(id),
			"" if sharing.is_empty() else " with %s" % ", ".join(sharing)])
	print("Rectangles smoke: %d rooms of the world stand off whole cells, held by squashed_agree(): %s" % [rooms.size(), "; ".join(lines)])
	for id: String in rooms:
		var frame: StringName = layout.frame_of(id)
		var storey: int = layout.storey_of(id)
		# A point in one of its cells, or in the eight round them, picks the room whose rectangle holds it.
		var cells: Array[Vector3i] = layout.cells_under(id)
		var around: Array[Vector3i] = []
		for cell: Vector3i in cells:
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var near: Vector3i = cell + Vector3i(dx, dy, 0)
					if near not in cells and near not in around:
						around.append(near)
		cells.append_array(around)
		for cell: Vector3i in cells:
			for point: Vector2 in cell_points(cell):
				var holding: Array[String] = rooms_holding(layout, point, frame, storey)
				var picked: String = RectIndex.pick_room(layout, point, frame, storey)
				check(picked.is_empty() or holding.has(picked),
					"%s: pick_room(%s) gives %s, whose rectangle %s does not hold it (%s do)" % [label, point, picked,
						layout.rect_of(picked) if not picked.is_empty() else Rect2(), holding])
				if holding.size() == 1:
					check(picked == holding[0], "%s: pick_room(%s) gives %s, the one room whose rectangle holds it is %s" % [label, point, picked, holding[0]])
				elif holding.is_empty():
					check(picked.is_empty(), "%s: pick_room(%s) gives %s, where no rectangle holds it" % [label, point, picked])
				count("pick, off cells")
		# Every room whose rectangle reaches the square is named, and no other.
		for radius: int in [1, 3]:
			var box: Rect2 = square_about(layout.centre_of(id), radius)
			var want: Array[String] = [id]
			for cell: Vector3i in RectIndex.rect_cells(box.grow(1.0), storey):
				for room: String in layout.index_of(frame).get(cell, MapLayout.NOBODY):
					if room != id and not layout.deathtrap(room) and layout.rect_of(room).intersects(box) and not want.has(room):
						want.append(room)
			want.sort()
			var now: Array[String] = RectIndex.near(layout, id, radius, 400)
			now.sort()
			check(now == want, "%s: near(%s, %d) %s against the rectangles %s" % [label, id, radius, now, want])
			count("near, off cells")

## The two rooms of one cell the hand squeezed apart, held as the rectangles have them: each is beside the other
## where its half touches the other's, and a room a whole cell beyond the squashed one is not beside it. What the
## cell lookups answer for these is what agrees() leaves out (b782bda34, the arrow census; c1751321c, the Bruinen
## pocket), so the pairs are named here instead.
func squashed_pairs(layout: MapLayout, label: String) -> void:
	var against: Array[Array] = [
		["13903", "east", ["13800"], "in the west half of 13800's cell, two halves west of 13801"],
		["13801", "west", ["13800"], "a whole cell east of the cell 13903 stands in the west half of"],
		["13800", "west", ["13903"], "the east half of the cell 13903 stands in the west half of"],
		["13800", "east", ["13801"], "touching 13800's east side"],
		["16085", "east", ["16173"], "the east half of its own cell (375, -112, 0)"],
		["16173", "west", ["16085"], "the west half of that cell"],
		["16172", "west", ["16173"], "a whole cell east of the cell 16173 stands in the east half of"],
		["6961", "north", ["6964"], "the north half of its own cell (384, -81, 0)"],
		["6964", "south", ["6961"], "the south half of that cell"],
		["7515", "east", ["7516"], "the west half of its own cell (398, -62, 0), the Bruinen pocket (c1751321c)"],
		["7516", "west", ["7515"], "the east half of that cell"],
		["7625", "east", ["7626"], "the first third of its own cells (406, 407, -58, 0)"],
		["7626", "west", ["7625"], "the middle third of them"],
		["7626", "east", ["7627"], "the last third of them"],
		["7627", "west", ["7626"], "the first third of them"],
		["10140", "north", ["10348"], "the south half of its own cell (500, -28, 0)"],
		["10348", "south", ["10140"], "the north half of that cell"],
		["112269", "west", ["112270"], "the east half of its own cell (576, -77, 0)"],
		["112270", "east", ["112269"], "the west half of that cell"],
		["106029", "west", ["106078"], "the east half of its own cell (535, -83, 0)"],
		["106078", "east", ["106029"], "the west half of that cell"],
		["16000", "north", ["78758"], "the south half of its own cell (376, -105, 0)"],
		["78758", "south", ["16000"], "the north half of that cell"],
	]
	for row: Array in against:
		var id: String = str(row[0])
		var side: int = Grid.SIDES.find(str(row[1]))
		check(layout.beside(id, side) == (row[2] as Array),
			"%s: beside(%s, %s) is %s, not %s: %s stands %s" % [label, id, row[1], layout.beside(id, side), row[2], id, row[3]])
		count("beside, off cells")

## Every question the index answers against the cell lookups, for one room.
func agrees(layout: MapLayout, id: String, label: String, sampler: RandomNumberGenerator) -> void:
	if layout.realised(id) or near_realised(layout, id, 4):
		count("skipped by a miniature")
		return
	# A room that stands off whole cells -- of an instance a layer put between cells or cut smaller than one
	# (data/overlays/pandora.json) as much as of the world a hand squashed into a half of its cell
	# (squashed_rooms()) -- and the rooms round it, on the real map only: the made-up maps' float rooms are
	# compared by floats(). The rectangles are held for the world's by squashed_agree() and squashed_pairs().
	if label == "real" and near_off_cells(layout, id, 4):
		count("skipped by a room off whole cells")
		return
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = sw_cell(layout, id)
	var size: Vector2i = layout.size_of(id)
	check(layout.rect_of(id) == Rect2(cell.x - 0.5, cell.y - 0.5, size.x, size.y) and layout.storey_of(id) == cell.z,
		"%s: rect_of(%s) %s against its cell %s and size %s" % [label, id, layout.rect_of(id), cell, size])
	check(RoomPositions.covered_cells(layout, id) == old_covered(layout, id), "%s: covered_cells(%s) %s against %s" % [
		label, id, RoomPositions.covered_cells(layout, id), old_covered(layout, id)])
	count("rect_of")
	for side: int in range(4):
		var now: Array = layout.beside(id, side)
		var then: Array = old_beside(layout, id, side)
		check(now == then, "%s: beside(%s, %s) %s against %s" % [label, id, Grid.SIDES[side], now, then])
		count("beside")
		# Across: the exit's target where it stands beside, as the exit lines and the walls read it.
		var expected: String = ""
		for target: String in layout.targets(id, Grid.SIDES[side]):
			if target in then:
				expected = target
				break
		check(RectIndex.across(layout, id, side) == expected, "%s: across(%s, %s) %s against %s" % [label, id, Grid.SIDES[side], RectIndex.across(layout, id, side), expected])
		count("across")
		for other: Variant in now:
			var shared: Vector2 = RectIndex.overlap(layout, id, str(other), side)
			check(shared.y - shared.x >= 1.0 - 0.0001 and RectIndex.touching(layout, id, str(other)) and not RectIndex.overlaps(layout, id, str(other)),
				"%s: %s beside %s shares %s of its side" % [label, other, id, shared])
			count("overlap")
		for target: String in layout.targets(id, Grid.SIDES[side]):
			if layout.frame_of(target) == frame:
				# Beside it, or a storey up or down across the side in a space's frame: a stair along the side (MAPEDIT.16).
				var walked: bool = target in then or target in old_stair(layout, id, side)
				check(RectIndex.adjacent(layout, id, target, side) == walked, "%s: adjacent(%s, %s, %s) %s" % [label, id, target, side, RectIndex.adjacent(layout, id, target, side)])
				count("adjacent")
	for radius: int in [1, 3]:
		# Round the rectangle's centre since R2: the old rings for a room centred on a cell's middle.
		if not layout.centre_of(id).is_equal_approx(Vector2(layout.cell_of(id).x, layout.cell_of(id).y)):
			break
		var now: Array[String] = RectIndex.near(layout, id, radius, 60)
		var then: Array[String] = old_near(layout, id, radius, 60)
		check(now == then, "%s: near(%s, %d) %s against %s" % [label, id, radius, now, then])
		count("near")
	# The cells round the room and its own: a point anywhere in each picks what the cell gave, the preferred
	# room first; the rooms taking the cell are its list; free where it was.
	for dy: int in range(-1, size.y + 1):
		for dx: int in range(-1, size.x + 1):
			var at: Vector3i = cell + Vector3i(dx, dy, 0)
			var point := Vector2(at.x + sampler.randf_range(-0.49, 0.49), at.y + sampler.randf_range(-0.49, 0.49))
			for prefer: String in ["", id]:
				var now: String = RectIndex.pick_room(layout, point, frame, at.z, prefer)
				var then: String = old_pick(layout, frame, at, prefer)
				check(now == then, "%s: pick_room(%s) in %s preferring '%s' gives '%s' against '%s'" % [label, point, frame, prefer, now, then])
				count("pick")
			var taken: Array[String] = layout.taken_by(RectIndex.cell_rect(at), frame, at.z)
			var there: Array[String] = []
			there.assign(layout.rooms_at(frame, at))
			check(taken == there, "%s: taken_by(%s) %s against %s" % [label, at, taken, there])
			check(layout.is_free(RectIndex.cell_rect(at), frame, at.z) == there.is_empty(), "%s: is_free(%s)" % [label, at])
			check(layout.cell_free(frame, at) == old_cell_free(layout, frame, at), "%s: cell_free(%s, %s)" % [label, frame, at])
			count("free")

func all_agree(layout: MapLayout, rooms: Array, label: String) -> void:
	var sampler := RandomNumberGenerator.new()
	sampler.seed = 20260929
	index_matches(layout, layout.rooms.keys(), label)
	for id: Variant in rooms:
		agrees(layout, str(id), label, sampler)

# --- The made-up maps ------------------------------------------------------------------------------

## local_spaces_maps.gd's made-up map with its spaces: a house, a cottage, a tower by the rule, a closet
## nested in it, a hamlet, a hut with a loft and a cellar, a cave and the rooms no exit reaches.
func made_up_spaces() -> void:
	var xml_path: String = "user://rectangles-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://rectangles-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(LocalSpaces.made_up_map())
	file.close()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(LocalSpaces.made_up_spaces())) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_xml(xml_path), map.error)
	# With no spaces: the catalogue's own cells.
	all_agree(map.layout, map.rooms.keys(), "made-up, no spaces")
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The made-up overlay loads: " + overlay.error)
	map.layout.apply_spaces(overlay.spaces())
	check(map.layout.space_of("30") != MapLayout.WORLD and map.layout.realised("30"), "The house is a space of its own, drawn in the world")
	all_agree(map.layout, map.rooms.keys(), "made-up, spaces")

## A made-up street with rooms a hand sized over two and three cells, one of them in a space, a room a
## hand moved, two rooms sharing a cell, and a deathtrap.
func made_up_sizes() -> void:
	var map := MapCatalogue.new()
	for x: int in range(8):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 7: exits["east"] = str(x + 2)
		exits["north"] = str(10 + x + 1)
		LayoutOrder.add_room(map, str(x + 1), Vector3i(x, 0, 0), "ROAD", exits)
	for x: int in range(8):
		LayoutOrder.add_room(map, str(10 + x + 1), Vector3i(x, 1, 0), "INDOORS", {"south": str(x + 1), "east": "60"} if x == 7 else {"south": str(x + 1)})
	LayoutOrder.add_room(map, "30", Vector3i(2, 2, 0), "INDOORS", {"south": "13", "east": "31"})
	LayoutOrder.add_room(map, "31", Vector3i(3, 2, 0), "INDOORS", {"west": "30"})
	LayoutOrder.add_room(map, "32", Vector3i(3, 2, 0), "INDOORS", {"south": "14"})
	LayoutOrder.add_room(map, "40", Vector3i(4, -1, 0), "FIELD", {"north": "5"}, {"loadflag": "DEATHTRAP"})
	LayoutOrder.add_room(map, "50", Vector3i(20, 20, 0), "FIELD", {"south": "6"})
	LayoutOrder.add_room(map, "60", Vector3i(40, 40, 0), "INDOORS", {"west": "18", "east": "61"})
	LayoutOrder.add_room(map, "61", Vector3i(42, 40, 0), "INDOORS", {"west": "60"})
	# The sizes as a schema-2 file's are read now (MapOverlay.convert_v2()): growing east and north from the cell.
	var positions: Dictionary = {
		"11": {"size": {"cells": [1, 3], "grow": "ne"}},
		"8": {"size": {"cells": [2, 1], "grow": "ne"}},
		"50": {"at": [6, -1, 0]},
		"30": {"size": {"cells": [1, 2], "grow": "ne"}},
		"60": {"size": {"cells": [2, 2], "in": "local", "grow": "ne"}, "local": {"space": "cottage:sized"}},
	}
	var file: Dictionary = SpaceFixture.file({"cottage:sized": {"rooms": ["60", "61"], "front": "18 east", "origin": "hand"}})
	var overlay_path: String = "user://rectangles-sizes-%d.json" % OS.get_process_id()
	scratch.append(overlay_path)
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(file)) == OK, "The sized overlay is written")
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The sized overlay loads: " + overlay.error)
	var layout: MapLayout = map.layout
	layout.apply_spaces(overlay.spaces(), null, positions)
	check(layout.size_of("11") == Vector2i(1, 3) and layout.size_of("8") == Vector2i(2, 1), "Rooms 11 and 8 are sized")
	check(layout.cell_of("50") == Vector3i(6, -1, 0), "Room 50 is moved by hand: %s" % layout.cell_of("50"))
	check(RectIndex.authored_rect(layout, "60").size == Vector2(2, 2) and layout.space_of("60") == &"cottage:sized",
		"Room 60 is sized in its space: %s in %s %s" % [RectIndex.authored_rect(layout, "60"), layout.space_of("60"), layout.warnings])
	check(layout.beside("60", 2) == ["61"] and layout.beside("61", 0) == ["60"], "60 of four cells in its space and 61 are beside each other")
	all_agree(layout, map.rooms.keys(), "made-up, sizes")
	# Rooms of two and three cells beside rooms of one: the index says so on both sides and where they meet.
	check("8" in layout.beside("7", 2) and "7" in layout.beside("8", 0), "8 of two cells and 7 are beside each other")
	check(layout.beside("11", 2) == ["12"] and "11" in layout.beside("12", 0) and layout.beside("13", 1) == ["30"],
		"11 of three cells has 12 across its east side: %s" % [layout.beside("11", 2)])
	check(RectIndex.overlap(layout, "11", "12", 2) == Vector2(0.5, 1.5), "and shares with it the stretch of its side from 0.5 to 1.5: %s" % RectIndex.overlap(layout, "11", "12", 2))
	check(RectIndex.across(layout, "1", 1) == "11" and RectIndex.across(layout, "1", 2) == "2" and RectIndex.across(layout, "50", 3) == "",
		"across(): the room the exit leads to where it is beside, else nothing")
	check(RectIndex.near_point(layout, Vector2(3.0, 0.0), 0.5, MapLayout.WORLD, 0) == ["4"]
		and RectIndex.near_point(layout, Vector2(3.0, 0.0), 1.0, MapLayout.WORLD, 0) == ["4", "40", "3", "5", "13", "14", "15"],
		"near_point() by the hash, ring by ring: %s" % [RectIndex.near_point(layout, Vector2(3.0, 0.0), 1.0, MapLayout.WORLD, 0)])
	check(layout.taken_by(Rect2(1.6, -0.4, 1.0, 0.8), MapLayout.WORLD, 0) == ["3", "4"], "A rectangle over parts of two cells is taken by their rooms: %s"
		% [layout.taken_by(Rect2(1.6, -0.4, 1.0, 0.8), MapLayout.WORLD, 0)])
	check(layout.is_free(Rect2(8.5, -0.4, 1.0, 0.8), MapLayout.WORLD, 0) and not layout.is_free(Rect2(8.4, -0.4, 1.0, 0.8), MapLayout.WORLD, 0),
		"and one touching the end of the street's last room is free, one reaching into it not")
	check(RectIndex.pick_room(layout, Vector2(8.3, 0.2), MapLayout.WORLD, 0) == "8", "A point in the second cell of 8 picks it")
	check(RectIndex.overlaps(layout, "31", "32") and not RectIndex.touching(layout, "31", "32"), "Two rooms in one cell overlap and are not beside each other")

# --- R2a: floats in the world frame --------------------------------------------------------------

## A made-up map for the float rectangles, in schema 3 (`at` the centre), laid out.
func floats() -> void:
	var map := MapCatalogue.new()
	# A room of 1 by 2 (1) and two rooms of 1 by 1 east of it (2, 3).
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {"east": "2"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {"west": "1", "north": "3"})
	LayoutOrder.add_room(map, "3", Vector3i(1, 1, 0), "INDOORS", {"west": "1", "south": "2"})
	# Four rooms of 0.75 in the three cells from 10 to 12, from four cells of MMapper's (10 to 13).
	for k: int in range(4):
		var exits: Dictionary = {}
		if k > 0: exits["west"] = str(20 + k - 1)
		if k < 3: exits["east"] = str(20 + k + 1)
		LayoutOrder.add_room(map, str(20 + k), Vector3i(10 + k, 0, 0), "INDOORS", exits)
	# A road (30) and a room of 0.5 (31) put in its cell, the road drawn at 0.5 beside it.
	LayoutOrder.add_room(map, "30", Vector3i(20, 0, 0), "ROAD", {"east": "31"})
	LayoutOrder.add_room(map, "31", Vector3i(21, 0, 0), "INDOORS", {"west": "30"})
	# A hall (40), a loft over it (41, drawn by MMapper a cell north) and a room (42) put on the hall's level.
	LayoutOrder.add_room(map, "40", Vector3i(30, 0, 0), "INDOORS", {"up": "41"})
	LayoutOrder.add_room(map, "41", Vector3i(30, 1, 0), "INDOORS", {"down": "40"}, {}, "A loft")
	LayoutOrder.add_room(map, "42", Vector3i(32, 0, 0), "INDOORS")
	var positions: Dictionary = {
		"1": {"at": [0, 0.5, 0], "size": {"cells": [1, 2]}},
		"20": {"at": [9.875, 0, 0], "size": {"cells": [0.75, 0.75]}},
		"21": {"at": [10.625, 0, 0], "size": {"cells": [0.75, 0.75]}},
		"22": {"at": [11.375, 0, 0], "size": {"cells": [0.75, 0.75]}},
		"23": {"at": [12.125, 0, 0], "size": {"cells": [0.75, 0.75]}},
		"30": {"at": [19.75, 0, 0], "size": {"cells": [0.5, 1]}},
		"31": {"at": [20.25, -0.25, 0], "size": {"cells": [0.5, 0.5]}, "scale": 0.5},
		"41": {"at": [30, 0, 0]},
	}
	var layout: MapLayout = map.layout
	layout.apply_spaces({}, null, positions)
	LayoutLand.apply_elevation(layout, {"heights": {"41": Grid.LEVEL_HEIGHT}})
	check(layout.rect_of("1") == Rect2(-0.5, -0.5, 1, 2) and layout.cell_of("1") == Vector3i(0, 0, 0) and layout.centre_of("1") == Vector2(0, 0.5),
		"A room of 1 by 2 centred at (0, 0.5) covers its cell and the one north: %s %s" % [layout.rect_of("1"), layout.cell_of("1")])
	check(layout.beside("1", 2) == ["2", "3"] and layout.beside("2", 0) == ["1"] and layout.beside("3", 0) == ["1"],
		"it has 2 and 3 across its east side, and each has it across its west: %s %s %s" % [layout.beside("1", 2), layout.beside("2", 0), layout.beside("3", 0)])
	check(RectIndex.overlap(layout, "1", "2", 2) == Vector2(-0.5, 0.5) and RectIndex.overlap(layout, "1", "3", 2) == Vector2(0.5, 1.5)
		and RectIndex.across(layout, "1", 2) == "2" and RectIndex.adjacent(layout, "3", "1", 0) and not RectIndex.overlaps(layout, "1", "3"),
		"sharing half its side with each: %s %s" % [RectIndex.overlap(layout, "1", "2", 2), RectIndex.overlap(layout, "1", "3", 2)])
	check(layout.cells_under("1") == [Vector3i(0, 0, 0), Vector3i(0, 1, 0)] and "1" in layout.rooms_at(MapLayout.WORLD, Vector3i(0, 1, 0)),
		"and the index has it in both cells: %s" % [layout.cells_under("1")])
	# Four of 0.75 in three cells.
	var chain: Array[String] = ["20", "21", "22", "23"]
	for k: int in range(4):
		var room: String = chain[k]
		check(layout.dims_of(room) == Vector2(0.75, 0.75) and is_equal_approx(layout.scale_of(room), 0.75), "%s is 0.75 across, drawn at 0.75" % room)
		check(layout.taken_by(layout.rect_of(room), MapLayout.WORLD, 0, [room]).is_empty(), "%s overlaps nobody: %s" % [room, layout.taken_by(layout.rect_of(room), MapLayout.WORLD, 0, [room])])
		if k < 3:
			check(layout.beside(room, 2) == [chain[k + 1]] and layout.beside(chain[k + 1], 0) == [room] and RectIndex.across(layout, room, 2) == chain[k + 1],
				"%s and %s are beside each other: %s" % [room, chain[k + 1], layout.beside(room, 2)])
	check(layout.rect_of("20").position.x == 9.5 and layout.rect_of("23").end.x == 12.5 and layout.cell_of("22") == Vector3i(11, 0, 0),
		"the four fill the three cells 10 to 12: %s %s" % [layout.rect_of("20"), layout.rect_of("23")])
	check(layout.rooms_at(MapLayout.WORLD, Vector3i(10, 0, 0)) == ["20", "21"] and layout.rooms_at(MapLayout.WORLD, Vector3i(11, 0, 0)) == ["21", "22"]
		and layout.rooms_at(MapLayout.WORLD, Vector3i(12, 0, 0)) == ["22", "23"] and layout.rooms_at(MapLayout.WORLD, Vector3i(13, 0, 0)).is_empty(),
		"two share each of the three cells in the index: %s %s" % [layout.rooms_at(MapLayout.WORLD, Vector3i(10, 0, 0)), layout.rooms_at(MapLayout.WORLD, Vector3i(11, 0, 0))])
	check(layout.warnings.filter(func(line: String) -> bool: return "in one cell" in line and "Room 2" in line).is_empty(),
		"and no warning of rooms in one cell for rooms side by side: %s" % [layout.warnings])
	check(RectIndex.pick_room(layout, Vector2(10.3, 0.2), MapLayout.WORLD, 0) == "21" and RectIndex.pick_room(layout, Vector2(10.2, 0.2), MapLayout.WORLD, 0) == "20",
		"a point picks the room of 0.75 it falls in")
	# The room of 0.5 in the road's cell.
	check(layout.cell_of("31") == Vector3i(20, 0, 0) and layout.rooms_at(MapLayout.WORLD, Vector3i(20, 0, 0)) == ["30", "31"],
		"the room of 0.5 stands in the road's cell: %s" % [layout.rooms_at(MapLayout.WORLD, Vector3i(20, 0, 0))])
	check(layout.beside("30", 2) == ["31"] and layout.beside("31", 0) == ["30"] and RectIndex.overlap(layout, "30", "31", 2) == Vector2(-0.5, 0.0)
		and not RectIndex.overlaps(layout, "30", "31"), "beside the road, sharing half a cell of its side: %s %s" % [layout.beside("30", 2), RectIndex.overlap(layout, "30", "31", 2)])
	check(RectIndex.pick_room(layout, Vector2(20.3, -0.2), MapLayout.WORLD, 0) == "31" and RectIndex.pick_room(layout, Vector2(19.7, 0.3), MapLayout.WORLD, 0) == "30"
		and RectIndex.pick_room(layout, Vector2(20.3, 0.3), MapLayout.WORLD, 0) == "", "a point picks the road, the room, or the bare quarter of the cell")
	check(is_equal_approx(layout.scale_of("31"), 0.5) and is_equal_approx(layout.scale_of("30"), sqrt(0.5)) and is_equal_approx(layout.scale_of("1"), 1.0),
		"scale_of(): the hand's scale, else the square root of the area up to 1 (0.5 by 1 is 0.707, not 0.5)")
	var small: Vector3 = RectIndex.room_transform(layout, "31", MapLayout.WORLD).origin
	check(small.is_equal_approx(Vector3(20.25 * Grid.SIZE, 0.0, 0.25 * Grid.SIZE)) and RectIndex.size_basis(layout, "31").get_scale().is_equal_approx(Vector3(0.5, 1, 0.5)),
		"and it is drawn at its centre, half a room across: %s" % small)
	# The loft over the hall.
	check(layout.rect_of("41") == layout.rect_of("40") and not RectIndex.overlaps(layout, "40", "41"),
		"a loft at +4.6 over the hall does not overlap it")
	check(layout.taken_by(layout.rect_of("41"), MapLayout.WORLD, 0, ["41"], layout.ground.raise_of("41")).is_empty()
		and layout.is_free(layout.rect_of("41"), MapLayout.WORLD, 0, ["41"], Grid.LEVEL_HEIGHT),
		"the loft's rectangle is free on its band: %s" % [layout.taken_by(layout.rect_of("41"), MapLayout.WORLD, 0, ["41"], layout.ground.raise_of("41"))])
	check(layout.taken_by(layout.rect_of("40"), MapLayout.WORLD, 0, ["42"], 0.0) == ["40"] and not layout.is_free(Rect2(29.9, -0.4, 0.5, 0.5), MapLayout.WORLD, 0, [], 0.0),
		"on the hall's level it is taken: a room there is refused")
	check(OverlaySchema.valid_size({"cells": [0.25, 6]}) and not OverlaySchema.valid_size({"cells": [0.2, 1]}) and not OverlaySchema.valid_size({"cells": [1, 6.5]})
		and RectIndex.valid_dims(Vector2(0.25, 6)) and not RectIndex.valid_dims(Vector2(0.1, 1)),
		"sizes from 0.25 to 6 cells are valid, others refused")
	check(OverlaySchema.patch_error({"scale": 0.5}).is_empty() and not OverlaySchema.patch_error({"scale": 1.5}).is_empty() and not OverlaySchema.patch_error({"scale": 0}).is_empty(),
		"a room's scale is over 0 and up to 1")

## A schema-2 file's sized rooms, read, converted to centres, written back as schema 3 and read again.
func converted() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {"east": "2"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {"west": "1"})
	LayoutOrder.add_room(map, "3", Vector3i(5, 5, 0), "INDOORS")
	LayoutOrder.add_room(map, "4", Vector3i(9, 9, 0), "INDOORS")
	var path: String = "user://rectangles-schema2-%d.json" % OS.get_process_id()
	var again: String = "user://rectangles-schema3-%d.json" % OS.get_process_id()
	scratch.append_array([path, again])
	# 1 moved to 10, 0 and grown 2 by 3 east and north; 3 grown 3 by 1 where it stands; 4 moved, not sized.
	AtomicFile.write_text(path, OverlayIO.layout({"schema": 2, "world": "mume", "rooms": {
		"1": {"position": {"at": [10, 0, 0], "was": [0, 0, 0]}, "size": {"cells": [2, 3]}},
		"3": {"size": {"cells": [3, 1]}},
		"4": {"position": {"at": [12, 12, 0], "was": [9, 9, 0]}}}, "spaces": {}}))
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, [path], map), "The schema-2 file loads: " + overlay.error)
	var entry: Dictionary = overlay.room_entry("1")
	check(OverlayIO.same(entry["position"]["at"], [10.5, 1, 0]) and OverlayIO.same(overlay.room_entry("4")["position"]["at"], [12, 12, 0])
		and str(overlay.room_entry("3")["size"].get("grow", "")) == "ne",
		"its sized room's at is the centre, the unsized one's as it was, the size alone grows from the cell: %s %s" % [entry, overlay.room_entry("3")])
	var layout: MapLayout = map.layout
	layout.apply_spaces(overlay.spaces(), null, overlay.room_positions())
	check(layout.rect_of("1") == Rect2(9.5, -0.5, 2, 3) and layout.cell_of("1") == Vector3i(10, 1, 0) and layout.rect_of("3") == Rect2(4.5, 4.5, 3, 1)
		and layout.cell_of("3") == Vector3i(6, 5, 0) and layout.rect_of("4") == Rect2(11.5, 11.5, 1, 1),
		"the rectangles are where schema 2 drew them: %s %s %s %s" % [layout.rect_of("1"), layout.cell_of("1"), layout.rect_of("3"), layout.rect_of("4")])
	check(layout.places.stale.is_empty(), "and nothing is stale: %s" % [layout.places.stale])
	check(OverlayIO.save_file(overlay, again) == OK, "It is written back")
	var written: Variant = JSON.parse_string(FileAccess.get_file_as_string(again))
	var centres: Array = []
	for key: Variant in (written as Dictionary).get("rooms", {}):
		var line: Dictionary = written["rooms"][key]
		if line.get("position") is Dictionary and line.has("size"):
			centres.append(line["position"]["at"])
	check(written is Dictionary and int(written["schema"]) == OverlaySchema.SCHEMA and centres.size() == 1 and OverlayIO.same(centres[0], [10.5, 1, 0]),
		"as the current schema, the centre written: %s" % [written])
	var reread := MapOverlay.new()
	check(OverlayIO.load_files(reread, [again], map), "The schema-3 file loads: " + reread.error)
	var second := MapCatalogue.new()
	for id: String in ["1", "2", "3", "4"]:
		second.index_room(map.rooms[id].duplicate(true))
	second.layout.apply_spaces(reread.spaces(), null, reread.room_positions())
	check(second.layout.rect_of("1") == layout.rect_of("1") and second.layout.rect_of("3") == layout.rect_of("3") and second.layout.rect_of("4") == layout.rect_of("4"),
		"and read again it gives the same rectangles: %s %s" % [second.layout.rect_of("1"), second.layout.rect_of("3")])

# --- The real map --------------------------------------------------------------------------------

func real_map(map_path: String) -> void:
	var started: int = Time.get_ticks_msec()
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack([]))
	check(not loaded.has("error"), "The real map loads: %s" % loaded.get("error", ""))
	if loaded.has("error"):
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	print("Rectangles smoke: %s loaded and laid out in %d ms; the layout %s ms" % [map_path.get_file(), Time.get_ticks_msec() - started, layout.apply_ms])
	# The layout again, three times, with the rules kept: what laying out costs with the index.
	var totals: Array[float] = []
	for attempt: int in range(3):
		layout.apply_spaces(overlay.spaces(), loaded["rules"], overlay.room_positions())
		totals.append(float(layout.apply_ms.get("total", 0.0)))
	print("Rectangles smoke: laid out again in %s ms (total)" % [totals])
	var every: Array = catalogue.rooms.keys()
	every.sort()
	var sample: Array = []
	var sampler := RandomNumberGenerator.new()
	sampler.seed = 1729
	# Every sized room and every room of a space's frame the sample can hold, the rest at random.
	for id: String in every:
		if layout.size_of(id) != Vector2i.ONE and not layout.realised(id):
			sample.append(id)
	var spaced: int = 0
	for id: String in every:
		if layout.frame_of(id) != MapLayout.WORLD and not layout.realised(id) and spaced < 500 and not sample.has(id):
			sample.append(id)
			spaced += 1
	while sample.size() < 2000:
		var id: String = every[sampler.randi_range(0, every.size() - 1)]
		if not sample.has(id):
			sample.append(id)
	started = Time.get_ticks_msec()
	index_matches(layout, every, "real")
	var squashed: Array[String] = squashed_rooms(layout)
	squashed_agree(layout, squashed, "real")
	squashed_pairs(layout, "real")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for id: Variant in sample:
		agrees(layout, str(id), "real", rng)
	print("Rectangles smoke: %d rooms of %d compared (%d sized, %d in spaces) in %d ms" % [sample.size(), every.size(),
		sample.filter(func(id: Variant) -> bool: return layout.size_of(str(id)) != Vector2i.ONE).size(), spaced, Time.get_ticks_msec() - started])
