# tier: fast
extends "res://tests/test_support.gd"

# The relax solver (docs/current/map-layout.md, "Groups, macros and the relax solver"), headless.
#
# On made-up problems, the solver alone (RelaxSolver): a line of four rooms in a box of three cells gives four rooms
# of 0.75 touching in order; a 3 by 3 block with one exit missing keeps every way across touching and the block
# whole; three rooms at cells 0, 1 and 3 with a way from the second to the third, in a box of three cells, end
# touching at about 0.75; a pinned room stays where it stood; the same problem solved twice gives the same answer.
#
# On a made-up map with a house drawn as a miniature, whose footprint is smaller than the cells it claims: rooms relaxed
# into a box round it stand, laid out again, inside the box, off the footprint and touching no room of the others; a
# rectangle beside the footprint, in a cell it claims, is not refused for it, one over it is (R5b P3), and the solver
# fixes the footprint's rectangle, not its cells.
#
#   ./run.sh --headless --script tests/relax_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)
	else:
		print("ok: " + message.get_slice(":", 0))

func cell(x: float, y: float) -> Rect2:
	return Rect2(x - 0.5, y - 0.5, 1.0, 1.0)

## A box of whole cells, X0 to X1 and Y0 to Y1 inclusive, as mrelax takes it.
func cells_box(x0: int, y0: int, x1: int, y1: int) -> Rect2:
	return Rect2(x0 - 0.5, y0 - 0.5, x1 - x0 + 1, y1 - y0 + 1)

func solver(rects: Array[Rect2], box: Rect2, pinned: Array = []) -> RelaxSolver:
	var solve := RelaxSolver.new()
	for index: int in range(rects.size()):
		solve.rooms.append({"id": str(index + 1), "rect": rects[index], "pinned": index in pinned, "band": 0.0})
	solve.box = box
	return solve

func touching(result: Dictionary, a: String, b: String, side: int) -> bool:
	return RectIndex.stands_across(result["rects"][a], result["rects"][b], side)

func overlaps_none(result: Dictionary) -> bool:
	var rects: Array = (result["rects"] as Dictionary).values()
	for i: int in range(rects.size()):
		for j: int in range(i + 1, rects.size()):
			if RectIndex.rects_overlap(rects[i], rects[j]):
				return false
	return true

func inside(result: Dictionary, box: Rect2) -> bool:
	for id: Variant in result["rects"]:
		if not box.grow(0.0005).encloses(result["rects"][id]):
			return false
	return true

func run() -> void:
	line_of_four()
	block_of_nine()
	gap_closed()
	pinned_stays()
	same_twice()
	beside_a_footprint()
	end_test(1 if failed else 0)

## Four rooms west to east, each way both ways, in a box three cells wide: 0.75 each, touching, in order.
func line_of_four() -> void:
	var solve := solver([cell(0, 0), cell(1, 0), cell(2, 0), cell(3, 0)], cells_box(0, 0, 2, 0))
	for index: int in range(3):
		solve.exits.append([index, index + 1, 2, RelaxSolver.EXIT_WEIGHT])
	var result: Dictionary = solve.solve()
	var sizes: Array = []
	var ordered: bool = true
	for index: int in range(4):
		var rect: Rect2 = result["rects"][str(index + 1)]
		sizes.append(rect.size)
		if index > 0 and rect.get_center().x <= (result["rects"][str(index)] as Rect2).get_center().x:
			ordered = false
	var all_075: bool = sizes.all(func(size: Vector2) -> bool: return size.is_equal_approx(Vector2(0.75, 0.75)))
	check(all_075, "A line of four in three cells: every room 0.75 by 0.75: %s" % [sizes])
	check(ordered and touching(result, "1", "2", 2) and touching(result, "2", "3", 2) and touching(result, "3", "4", 2) and (result["not_touching"] as Array).is_empty(),
		"A line of four in three cells: touching in order: %s" % [result["rects"]])
	check(overlaps_none(result) and inside(result, solve.box), "A line of four in three cells: no overlap, inside the box: %s" % [result["rects"]])

## A 3 by 3 block, every neighbour joined both ways but for one pair: every way across still touches, the block
## stands as it did.
func block_of_nine() -> void:
	var rects: Array[Rect2] = []
	for y: int in range(3):
		for x: int in range(3):
			rects.append(cell(x, y))
	var solve := solver(rects, cells_box(0, 0, 2, 2))
	var skipped: Array = [4, 5]
	for y: int in range(3):
		for x: int in range(3):
			var index: int = y * 3 + x
			if x < 2 and [index, index + 1] != skipped:
				solve.exits.append([index, index + 1, 2, RelaxSolver.EXIT_WEIGHT])
			if y < 2:
				solve.exits.append([index, index + 3, 1, RelaxSolver.EXIT_WEIGHT])
	var result: Dictionary = solve.solve()
	var broken: Array = []
	for exit: Array in solve.exits:
		if not touching(result, str(int(exit[0]) + 1), str(int(exit[1]) + 1), int(exit[2])):
			broken.append(exit)
	check(solve.exits.size() == 11 and broken.is_empty() and (result["not_touching"] as Array).is_empty(),
		"A 3 by 3 block with one exit missing: its 11 ways across touch: %s" % [broken])
	var moved: Array = []
	for index: int in range(9):
		if not (result["rects"][str(index + 1)] as Rect2).is_equal_approx(rects[index]):
			moved.append(index + 1)
	check(moved.is_empty() and overlaps_none(result), "A 3 by 3 block with one exit missing: the block stands as it did: %s" % [moved])

## Rooms at cells 0, 1 and 3, the first two joined both ways and a way east from the second to the third, in a box
## three cells wide: the three touch in a row at about 0.75.
func gap_closed() -> void:
	var solve := solver([cell(0, 0), cell(1, 0), cell(3, 0)], cells_box(0, 0, 2, 0))
	solve.exits.append([0, 1, 2, RelaxSolver.EXIT_WEIGHT])
	solve.exits.append([1, 2, 2, RelaxSolver.ONE_WAY_WEIGHT])
	var result: Dictionary = solve.solve()
	var sizes: Array = []
	for id: String in ["1", "2", "3"]:
		sizes.append((result["rects"][id] as Rect2).size)
	var near_075: bool = sizes.all(func(size: Vector2) -> bool: return absf(size.x - 0.75) <= 0.1 and absf(size.y - 0.75) <= 0.1)
	check(touching(result, "1", "2", 2) and touching(result, "2", "3", 2) and (result["not_touching"] as Array).is_empty(),
		"Cells 0, 1 and 3 with a way 1 to 3 east: the three touch: %s" % [result["rects"]])
	check(near_075 and overlaps_none(result) and inside(result, solve.box), "Cells 0, 1 and 3: about 0.75 each, no overlap, inside the box: %s" % [sizes])

## A pinned room stays where it stood, the others fit round it.
func pinned_stays() -> void:
	var solve := solver([cell(0, 0), cell(1, 0), cell(2, 0), cell(3, 0)], cells_box(0, 0, 2, 0), [0])
	for index: int in range(3):
		solve.exits.append([index, index + 1, 2, RelaxSolver.EXIT_WEIGHT])
	var result: Dictionary = solve.solve()
	check((result["rects"]["1"] as Rect2).is_equal_approx(cell(0, 0)), "A pinned room stays where it stood: %s" % [result["rects"]["1"]])
	check(overlaps_none(result) and inside(result, solve.box.merge(cell(0, 0))), "Round a pinned room: no overlap: %s" % [result["rects"]])

## The same problem twice: the same rectangles, the same report.
func same_twice() -> void:
	var outcomes: Array = []
	for run_index: int in range(2):
		var solve := solver([cell(0, 0), cell(1, 0), cell(3, 0), cell(1, 1), cell(3, 2), cell(0, 2)], cells_box(0, 0, 2, 1))
		solve.exits.append([0, 1, 2, RelaxSolver.EXIT_WEIGHT])
		solve.exits.append([1, 2, 2, RelaxSolver.ONE_WAY_WEIGHT])
		solve.exits.append([1, 3, 1, RelaxSolver.EXIT_WEIGHT])
		solve.exits.append([3, 4, 2, RelaxSolver.EXIT_WEIGHT])
		solve.exits.append([5, 3, 2, RelaxSolver.EXIT_WEIGHT])
		outcomes.append(solve.solve())
	check(outcomes[0] == outcomes[1], "The same input twice gives the same output: %s / %s" % [outcomes[0], outcomes[1]])

func add_room(map: MapCatalogue, id: String, at: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(5000 + int(id)), "name": "Room " + id,
		"map_position_enu": [at.x, at.y, at.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]})

func beside_a_footprint() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	add_room(map, "1", Vector3i(0, 0, 0), "ROAD")
	add_room(map, "2", Vector3i(1, 0, 0), "ROAD")
	add_room(map, "3", Vector3i(2, 0, 0), "ROAD")
	add_room(map, "5", Vector3i(0, 1, 0), "FIELD")
	add_room(map, "40", Vector3i(0, 2, 0), "INDOORS")
	add_room(map, "41", Vector3i(1, 2, 0), "INDOORS")
	add_room(map, "42", Vector3i(1, 2, 0), "FIELD")
	both(map, "1", "east", "2")
	both(map, "2", "east", "3")
	both(map, "1", "north", "5")
	both(map, "5", "north", "40")
	both(map, "40", "east", "41")
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [MapOverlay.REGIONS], map), "The made-up overlay loads: %s" % overlay.error)
	var house: StringName = &"space:room-40"
	overlay.set_space_entry(house, {"display": "miniature"})
	relayout(map, overlay)
	var ops := GeometryOps.new(map, overlay, map.layout, Callable())
	var sel := EditSelection.new()
	for line: String in ["sselect %s" % house, "ssize 1.4 0.6", "sset -0.5 2"]:
		var sized: GeometryOps.OpResult = ops.run(line, sel)
		check(sized.ok, "The house's footprint is sized by hand: %s" % sized.message)
		sel = sized.selection
		ops.write(sized.diff)
	relayout(map, overlay)
	ops.laid_out_again(map.layout)
	var claims: Array = SpaceRead.claim_rects(map.layout, MapLayout.WORLD)
	var claimed: Dictionary = SpaceRead.footprints(map.layout, MapLayout.WORLD)
	check(claims.size() == 1 and (claims[0]["rect"] as Rect2).is_equal_approx(Rect2(-1.2, 1.7, 1.4, 0.6)) and claimed.size() == 2,
		"The house's footprint is smaller than the two cells it claims: %s, %s" % [claims, claimed])
	if claims.is_empty():
		return
	var footprint: Rect2 = claims[0]["rect"]
	var beside: Dictionary = OpsOccupancy.rect_blocker(ops, MapLayout.WORLD, Rect2(footprint.end.x, 1.5, 0.3, 1.0), 0, {}, 0.0)
	check(beside.is_empty(), "Beside the footprint, in a cell it claims, a rectangle is not refused: %s" % beside)
	var over: Dictionary = OpsOccupancy.rect_blocker(ops, MapLayout.WORLD, footprint.grow(-0.05), 0, {}, 0.0)
	check(over.get("code") == &"footprint_taken" and str(house) in (over.get("ids", []) as Array), "Over the footprint a rectangle is refused for it: %s" % over)
	var box: Rect2 = cells_box(0, 1, 1, 2)
	var problem: RelaxSolver = OpsRelax.relax_problem(ops, [], 0, MapLayout.WORLD, cells_box(-1, 1, 1, 2), {}, {}, 0.0, 1.0, 1)
	var fixes: Callable = func(wanted: Rect2) -> bool: return problem.fixed.any(func(rect: Rect2) -> bool: return rect.is_equal_approx(wanted))
	check(fixes.call(footprint) and not fixes.call(RectIndex.cell_rect(Vector3i(0, 2, 0))),
		"relax_problem() fixes the footprint's rectangle, not its cells: %s" % [problem.fixed])
	var group: Array[String] = ["1", "2", "3", "42"]
	sel.rooms = group
	var relaxed: GeometryOps.OpResult = ops.run("mrelax 0 1 1 2", sel)
	var lines: Dictionary = relaxed.diff.get("rooms", {})
	check(relaxed.ok and lines.size() == group.size(), "Four rooms relaxed into a box round the footprint, every one written: %s" % relaxed.message)
	for id: String in lines:
		var position: Dictionary = lines[id]["after"].get("position", {})
		check(position.get("origin") == "relax" and position.get("evidence") == "relax box 0 1 1 2 scale auto", "The line of a relaxed room says relax and its box: %s" % position)
	ops.write(relaxed.diff)
	relayout(map, overlay)
	claims = SpaceRead.claim_rects(map.layout, MapLayout.WORLD)
	check(claims.size() == 1 and (claims[0]["rect"] as Rect2).is_equal_approx(footprint), "Laid out again, the footprint stands where it stood: %s" % [claims])
	var in_claimed_cell: int = 0
	for id: String in group:
		var rect: Rect2 = map.layout.rect_of(id)
		check(map.layout.frame_of(id) == MapLayout.WORLD and box.grow(0.001).encloses(rect), "Laid out again, a relaxed room stands inside its box: %s %s" % [id, rect])
		check(not RectIndex.rects_overlap(rect, footprint), "Laid out again, a relaxed room stands off the footprint: %s %s" % [id, rect])
		for other: String in group:
			check(other == id or not RectIndex.rects_overlap(rect, map.layout.rect_of(other)), "Laid out again, two relaxed rooms do not overlap: %s %s" % [id, other])
		in_claimed_cell += int(RectIndex.rects_overlap(rect, RectIndex.cell_rect(Vector3i(0, 2, 0))))
	check(in_claimed_cell > 0, "One of them stands beside the footprint in a cell it claims")

func relayout(map: MapCatalogue, overlay: MapOverlay) -> void:
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
