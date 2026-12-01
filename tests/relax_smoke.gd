# tier: map
extends "res://tests/test_support.gd"

# The relax solver (docs/current/map-layout.md, "Groups, macros and the relax solver"), headless.
#
# On made-up problems, the solver alone (RelaxSolver): a line of four rooms in a box of three cells gives four rooms
# of 0.75 touching in order; a 3 by 3 block with one exit missing keeps every way across touching and the block
# whole; three rooms at cells 0, 1 and 3 with a way from the second to the third, in a box of three cells, end
# touching at about 0.75; a pinned room stays where it stood; the same problem solved twice gives the same answer.
#
# With --map (the real map, adra.xml): Hobbiton south of the Water with the shipped layers only, on a copy of the
# overlay (never the real file). Since 2026-10-02 Hobbiton ships as the user laid it out in the editor: seven small
# hand miniatures (HOBBITON_ROOMS) with the Small Street nested in the first. Each is `sselect`ed and `sdraw group`ed, the
# nested street left a miniature, then their rooms are `mselect`ed and `mrelax`ed into the box they are drawn in (the
# union of their rectangles before the plan), planned as the tool plans a script: the plan runs (the solver's
# rectangles pass place_rects(): no overlap, no cell a footprint claims, sizes in bounds), every line says origin relax
# and its box, every room written stands inside the box and is MIN_SIDE of a cell or more either way. The design's
# other bar, no way across between two of its rooms jumping in the map report, is held (MAX_JUMPS, 0).
# Laid out again, a footprint refuses a rectangle by its own rectangle, not the whole cells it claims (R5b P3): the
# part of a claimed cell beside a nested footprint is not refused for it, a rectangle over it is. Skipped without a
# map.
#
#   ./run.sh --headless --script tests/relax_smoke.gd
#   ./run.sh --headless --script tests/relax_smoke.gd -- --map=$(tools/store_paths.py map)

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
	await hobbiton()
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

## The hand miniatures Hobbiton ships as (data/overlays/spaces.json, the user's layout, 2026-10-02), the one holding
## the nested Small Street first: `sdraw group` refuses a nested space before its parent.
## A room of each (space_holding()): the Square, White Square, the Mill Yard, the Green Dragon, Bywater, the Road to the Hill, the East Road.
const HOBBITON_ROOMS: Array[String] = ["mume:4824327", "mume:11173232", "mume:2137388", "mume:3511474", "mume:14646427", "mume:11988921", "mume:9940631"]
## The relaxed rooms' smallest side, in cells, and the jumps left between two of them (see the header). The design's
## 0.6 does not fit here: the seven miniatures put 21 rooms in a box of four cells by two, 0.38 of a cell each (the
## smallest relaxed side was 0.4 on 2026-10-02). The design's 0 jumps is met.
const MIN_SIDE: float = 0.35
const MAX_JUMPS: int = 0

## Hobbiton relaxed into the box it is drawn in (see the header).
func hobbiton() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		print("Hobbiton relaxed: skipped, no --map")
		return
	var tool: Object = load("res://tools/geo_tool.gd").new()
	var stack: Dictionary = tool.call("stack_for", PackedStringArray(["--shipped"]))
	var trouble: String = tool.call("load_world", map_path, stack["layers"], stack["edited"])
	check(trouble.is_empty(), "The real map loads with the shipped layers: %s" % trouble)
	if not trouble.is_empty():
		return
	var ops: GeometryOps = tool.get("ops")
	var layout: MapLayout = ops.layout
	var members: Array[String] = []
	var lines: Array[String] = []
	var shipped: Array[String] = []
	var hobbiton: Array[String] = []
	for room: String in HOBBITON_ROOMS:
		hobbiton.append(str(space_holding(layout, room)))
	for id: String in hobbiton:
		if str(layout.space(StringName(id)).get("display", "")) == "miniature":
			shipped.append(id)
		members.append_array(SpaceNesting.members_of(layout, StringName(id)))
		lines.append_array(["sselect " + id, "sdraw group"])
	check(shipped.size() == hobbiton.size() and members.size() >= 20,
		"Hobbiton ships as the user's %d hand miniatures (%d of them laid out so), %d rooms" % [
			hobbiton.size(), shipped.size(), members.size()])
	if members.is_empty():
		return
	# The box: the rectangle Hobbiton's rooms are drawn in now, the corners given as mrelax takes them.
	var bounds: Rect2 = layout.rect_of(members[0])
	var keys: PackedStringArray = []
	for room: String in members:
		bounds = bounds.merge(layout.rect_of(room))
		keys.append("map:" + room)
	var corners: PackedStringArray = []
	for value: float in [bounds.position.x + 0.5, bounds.position.y + 0.5, bounds.end.x - 0.5, bounds.end.y - 0.5]:
		corners.append(str(snappedf(value, 0.001)))
	lines.append_array(["mselect " + " ".join(keys), "mrelax " + " ".join(corners)])
	# On a copy: plan() lays its own copy over this one, and nothing here saves a file.
	var trial: GeometryOps = ops.copy_on(ops.overlay.snapshot())
	var started: int = Time.get_ticks_msec()
	var planned: Dictionary = trial.plan(lines, GeometryOps.Selection.new())
	var took: int = Time.get_ticks_msec() - started
	for step: Dictionary in planned["steps"]:
		var result: GeometryOps.OpResult = step["result"]
		print("  %s\n    %s%s" % [step["line"], result.message.get_slice("\n", 0), ("\n    " + str(step["warning"]).replace("\n", "\n    ")) if not str(step["warning"]).is_empty() else ""])
	check(bool(planned["ok"]), "Hobbiton normalised and relaxed into its box %s (%d rooms): the plan runs" % [bounds, members.size()])
	if not bool(planned["ok"]):
		return
	var relax_step: GeometryOps.OpResult = (planned["steps"] as Array).back()["result"]
	var evidence: Array = []
	for key: Variant in relax_step.diff["rooms"]:
		var position: Dictionary = relax_step.diff["rooms"][key]["after"].get("position", {})
		if position.get("origin") != "relax" or not str(position.get("evidence", "")).begins_with("relax box "):
			evidence.append(key)
	check(evidence.is_empty() and not (relax_step.diff["rooms"] as Dictionary).is_empty(),
		"Every line mrelax writes says origin relax and its box as evidence: %s" % [evidence])
	var report: Dictionary = planned["after"].get("report", {})
	var inside: Array = []
	for jump: Dictionary in report.get("jumps", []):
		if str(jump["rooms"][0]) in members and str(jump["rooms"][1]) in members:
			inside.append("%s %s (%s)" % [jump["keys"], jump["names"], jump["kind"]])
	check(report.has("jumps"), "The map after it is measured: %s" % [report.keys()])
	trial.write(planned["diff"])
	var fresh: MapLayout = trial.fresh_layout()
	var small: Array = []
	var outside: Array = []
	var least := Vector2(INF, INF)
	var moved: int = 0
	for room: String in members:
		var dims: Vector2 = fresh.dims_of(room)
		least = least.min(dims)
		if (relax_step.diff["rooms"] as Dictionary).has(room):
			moved += 1
			if dims.x < MIN_SIDE - 0.0001 or dims.y < MIN_SIDE - 0.0001:
				small.append("%s %s" % [room, dims])
			if not bounds.grow(0.001).encloses(fresh.rect_of(room)) or fresh.frame_of(room) != MapLayout.WORLD:
				outside.append("%s %s" % [room, fresh.rect_of(room)])
	check(outside.is_empty() and moved > 0, "Every room mrelax writes stands inside its box, in the world, laid out again: %s" % [outside])
	check(small.is_empty(), "Every room relaxed is %s of a cell or more either way (smallest %s): %s" % [MIN_SIDE, least, small])
	# The design's other bar (docs/current/map-layout.md, "Groups, macros and the relax solver"): no jump between two of its rooms.
	print("Hobbiton relaxed, the design's bar: %s jumps between two of its rooms (bar 0): %s" % [inside.size(), inside])
	check(inside.size() <= MAX_JUMPS, "Hobbiton relaxed leaves at most %d jumps between two of its rooms: %s" % [MAX_JUMPS, inside])
	footprint_by_rectangle(trial, fresh, bounds)
	print("Hobbiton relaxed: %d rooms, %d written by mrelax, jumps in the whole report %s, plan %d ms" % [members.size(), moved,
		(report.get("totals", {}) as Dictionary).get("jumps", "?"), took])

## R5b P3: a nested footprint in Hobbiton's box, laid out again, refuses a rectangle by its own rectangle: the part of a
## cell it claims beside it is not refused for it (rect_blocker()), a rectangle over it is, and relax_problem() fixes its
## rectangle, not its cells.
func footprint_by_rectangle(trial: GeometryOps, fresh: MapLayout, bounds: Rect2) -> void:
	var laid := GeometryOps.new(trial.catalogue, trial.overlay, fresh, trial.land)
	var chosen: Dictionary = {}
	var beside := Rect2()
	for entry: Dictionary in SpaceNesting.claim_rects(fresh, MapLayout.WORLD):
		var rect: Rect2 = entry["rect"]
		if not bounds.grow(0.001).encloses(rect):
			continue
		for cell: Vector3i in RectIndex.rect_cells(rect, int(entry["level"])):
			var square: Rect2 = RectIndex.cell_rect(cell)
			if rect.position.x > square.position.x + 0.01:
				beside = Rect2(square.position, Vector2(rect.position.x - square.position.x, 1.0))
			elif rect.end.x < square.end.x - 0.01:
				beside = Rect2(Vector2(rect.end.x, square.position.y), Vector2(square.end.x - rect.end.x, 1.0))
			elif rect.position.y > square.position.y + 0.01:
				beside = Rect2(square.position, Vector2(1.0, rect.position.y - square.position.y))
			elif rect.end.y < square.end.y - 0.01:
				beside = Rect2(Vector2(square.position.x, rect.end.y), Vector2(1.0, square.end.y - rect.end.y))
			if beside.has_area() and SpaceNesting.footprints(fresh, MapLayout.WORLD).has(cell):
				chosen = entry
				break
			beside = Rect2()
		if not chosen.is_empty():
			break
	check(not chosen.is_empty(), "Hobbiton's box holds a nested footprint smaller than the cells it claims: %s" % [SpaceNesting.claim_rects(fresh, MapLayout.WORLD).size()])
	if chosen.is_empty():
		return
	var storey: int = int(chosen["level"])
	var id: String = str(chosen["space"])
	var moving: Dictionary = {}
	for room: String in OpsOccupancy.rooms_over(laid, MapLayout.WORLD, beside.grow(0.5), storey):
		moving[room] = true
	var free: Dictionary = OpsOccupancy.rect_blocker(laid, MapLayout.WORLD, beside, storey, moving, 0.0)
	check(not id in (free.get("ids", []) as Array), "Beside %s's footprint %s, in a cell it claims, %s is not refused for it: %s" % [id, chosen["rect"], beside, free])
	var over: Rect2 = (chosen["rect"] as Rect2).grow(-0.05)
	var taken: Dictionary = OpsOccupancy.rect_blocker(laid, MapLayout.WORLD, over, storey, moving, 0.0)
	check(taken.get("code") == &"footprint_taken" and id in (taken.get("ids", []) as Array), "Over %s's footprint, %s is refused for it: %s" % [id, over, taken])
	var solver: RelaxSolver = OpsRelax.relax_problem(laid, [], storey, MapLayout.WORLD, bounds, {}, {}, 0.0, 1.0, 1)
	var fixed_cells: Array = solver.fixed.filter(func(rect: Rect2) -> bool: return rect.is_equal_approx(RectIndex.cell_rect(RectIndex.cell_at(rect.get_center(), storey))))
	var has_it: bool = solver.fixed.any(func(rect: Rect2) -> bool: return rect.is_equal_approx(chosen["rect"]))
	check(has_it, "relax_problem() fixes the footprint's rectangle, not its cells: %s (whole cells among them %s)" % [solver.fixed, fixed_cells.size()])
