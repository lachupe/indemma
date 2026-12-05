class_name OpsRelax
extends RefCounted

# mrelax: the problem RelaxSolver solves gathered from the selected rooms and the frame round them, its options read
# from the line, and its outcome written through place_rects(), moved out of GeometryOps (docs/current/architecture.md,
# "Split files"; docs/current/map-layout.md, "Groups, macros and the relax solver"). GeometryOps holds the state;
# everything here is a static function given the ops, keeping nothing between calls. Callers call them here directly:
# GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## The flags of a way across the relax solver leaves out: a way that leads somewhere at random, or by a special
## command, or down a fall, is not one the two rooms are drawn touching for (MapMeasures.SPECIAL_FLAGS).
const RELAX_SKIPPED_FLAGS: Array[String] = ["RANDOM", "SPECIAL", "FALL"]

## The words mrelax takes after the box.
const RELAX_WORDS: Array[String] = ["scale", "order", "iterations", "pin"]

## The most iterations mrelax lets a solve run.
const RELAX_ITERATIONS_MOST: int = 5000

## mrelax's words after the box: {"scale": S or 0 for the median, "order": W, "iterations": N, "pins": [map ids]},
## or {"refused": why, "code", "ids"}.
static func relax_options(ops: GeometryOps, words: PackedStringArray, allow_bare_ids: bool) -> Dictionary:
	var pins: Array[String] = []
	var options: Dictionary = {"scale": 0.0, "order": 1.0, "iterations": 200, "pins": pins}
	var pin_words: PackedStringArray = []
	var at: int = 0
	while at < words.size():
		var word: String = words[at].to_lower()
		if word == "pin":
			at += 1
			while at < words.size() and not words[at].to_lower() in RELAX_WORDS:
				pin_words.append(words[at])
				at += 1
			continue
		if not word in RELAX_WORDS or at + 1 >= words.size():
			return {"refused": "mrelax takes scale S, order W, iterations N and pin ID ... after the box; %s is none of them, or has no value." % words[at], "code": &"bad_args"}
		var value: String = words[at + 1].to_lower()
		match word:
			"scale":
				if value == "auto":
					options["scale"] = 0.0
				elif not value.is_valid_float() or float(value) < MapLayout.ROOM_SIZE_MIN or float(value) > 1.0:
					return {"refused": "scale takes the size the rooms are drawn near, from %s to 1 cell, or auto." % MapLayout.ROOM_SIZE_MIN, "code": &"invalid_value"}
				else:
					options["scale"] = snappedf(float(value), 0.001)
			"order":
				if not value.is_valid_float() or float(value) < 0.0:
					return {"refused": "order takes how hard the rooms' order on the map is kept, 0 or more (1 by default).", "code": &"invalid_value"}
				options["order"] = float(value)
			"iterations":
				if not value.is_valid_int() or int(value) < 1 or int(value) > RELAX_ITERATIONS_MOST:
					return {"refused": "iterations takes a whole number from 1 to %d (200 by default)." % RELAX_ITERATIONS_MOST, "code": &"invalid_value"}
				options["iterations"] = int(value)
		at += 2
	var named: Dictionary = ops.rooms_named(pin_words, allow_bare_ids)
	if not (named["bare"] as Array).is_empty():
		return {"refused": GeometryOps.bare_text(named["bare"]), "code": &"bad_args", "ids": named["bare"]}
	if not (named["missing"] as Array).is_empty():
		return {"refused": "no room %s in this map." % ", ".join(PackedStringArray(named["missing"])), "code": &"no_such_room", "ids": named["missing"]}
	pins.assign(named["rooms"])
	return options

## mrelax: the rooms of `group` laid out again inside `box` (a Rect2 in cells of their frame) by the relax solver
## (RelaxSolver), as one step through place_rects(): every way across between two of them, or to a room of the frame
## round the box, drawn touching where the solver can, each room near where it stands now (rect_now(): the picture
## is the current one, not MMapper's cells) and near the size `scale` (0: the median side of the picture fitted into
## the box), `order` how hard their order on the map is kept, `pins` the rooms that stay. The rooms are solved per
## storey, its storey bands together (two rooms of different bands, RectIndex.same_band(), may share area only where
## they do now: a loft over its hall); the rooms of the frame's storey round them in the box and a cell beyond it, a
## space's footprint and a side way's model stand fixed. A room a space is entered
## from whose footprint stands in the frame is pinned, and the step says so, since the footprint is measured from it.
## Written with `origin: relax` and `evidence: "relax box X0 Y0 X1 Y1 scale S"`; what the solver reports -- the ways
## across still not touching, the rooms squeezed below half a cell -- is the step's warning. Refused, writing nothing,
## above RelaxSolver.MOST_ROOMS rooms, for rooms of two frames or in an open space (one_frame()), for a room of a
## miniature (normalise it first: its lines are written in its own frame, the box is in the frame it is drawn in), and
## where place_rects() refuses the outcome.
static func relax_rooms(ops: GeometryOps, group: Array[String], box: Rect2, pins: Array[String], scale: float, order: float, iterations: int, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if group.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_ROOMS, [], sel)
	if group.size() > RelaxSolver.MOST_ROOMS:
		return GeometryOps.refused(&"invalid_value", "mrelax lays out at most %d rooms at a time, and %d are selected: it is not a map-wide tool." % [RelaxSolver.MOST_ROOMS, group.size()], [], sel)
	var not_one: GeometryOps.OpResult = OpsMacros.one_frame(ops, group, sel)
	if not_one != null:
		return not_one
	for room: String in group:
		if ops.layout.realised(room):
			var space: StringName = ops.layout.space_of(room)
			return GeometryOps.refused(&"not_in_frame", "%s is a room of %s, a miniature whose rooms' lines are written in its own frame; normalise it first (sselect %s, sdraw group; geo relax --space=%s does both)." % [
				ops.label_of([room]), ops.space_name(space), space, space], [room], sel)
	for room: String in pins:
		if not room in group:
			return GeometryOps.refused(&"invalid_value", "%s is pinned but not among the rooms relaxed; the rooms round them stay where they are anyway." % ops.label_of([room]), [room], sel)
	var frame: StringName = ops.layout.space_of(group[0])
	var sorted: Array[String] = group.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var members: Dictionary[String, bool] = {}
	for room: String in sorted:
		members[room] = true
	# Held: the pins, and every room a footprint in the frame is measured from.
	var held: Dictionary[String, bool] = {}
	for room: String in pins:
		held[room] = true
	var anchors: Array[String] = []
	for room: String in sorted:
		if held.has(room):
			continue
		for id: StringName in SpaceNesting.fronts_from(ops.layout, room):
			if not OpsOccupancy.footprint_cells_now(ops, id).is_empty():
				held[room] = true
				anchors.append(room)
				break
	# One solve per storey, every storey band of it together: rooms a scarp raises more than half a storey above their
	# neighbours stand beside them, and solved apart they drifted apart (Grey Havens, 1 jump between its rooms before and
	# 18 after). Two rooms of different bands may share area only where they do now, a loft over its hall (RelaxSolver).
	var bands: Array[Array] = []
	var lifts: Array[float] = []
	for room: String in sorted:
		var storey: int = ops.cell_now(room).z
		var found: bool = false
		for band: Array in bands:
			if int(band[0]) == storey:
				(band[2] as Array).append(room)
				found = true
				break
		if not found:
			var first: Array[String] = [room]
			bands.append([storey, 0.0, first])
		var lift: float = ops.layout.ground.raise_of(room)
		if not lifts.any(func(other: float) -> bool: return RectIndex.same_band(other, lift)):
			lifts.append(lift)
	var wanted: Dictionary = {}
	var kept_as_they_stood: int = 0
	var stuck: Array[String] = []
	var not_touching: Array = []
	var before: int = 0
	var squeezed: Array[String] = []
	var overlapping: Array = []
	var ran: int = 0
	var scale_used: float = 0.0
	var reached: Array[float] = []
	var by_cells: int = 0
	for band: Array in bands:
		var band_held: Dictionary[String, bool] = held.duplicate()
		var band_stuck: Array[String] = []
		var solver: RelaxSolver = relax_problem(ops, band[2], int(band[0]), frame, box, band_held, members, scale, order, iterations, band_stuck)
		before += relax_untouched(solver)
		var result: Dictionary = solver.solve()
		# The footprints by their rectangles free the rooms standing in a cell one claims but beside it (R5b P3); the
		# iterations cannot always rearrange a dense layout better for it (Hobbiton: 5 ways apart where holding them
		# left 3). So the band is also solved with those rooms held, as before P3, and the better kept by the solver's
		# measure -- fewer overlaps, then fewer ways apart, then fewer rooms squeezed; a tie keeps the rectangles'.
		var whole_held: Dictionary[String, bool] = held.duplicate()
		var whole_stuck: Array[String] = []
		var whole: RelaxSolver = relax_problem(ops, band[2], int(band[0]), frame, box, whole_held, members, scale, order, iterations, whole_stuck, true)
		if whole_stuck.size() > band_stuck.size():
			var other: Dictionary = whole.solve()
			if relax_score(other) < relax_score(result):
				result = other
				band_held = whole_held
				band_stuck = whole_stuck
				by_cells += 1
		held.merge(band_held, true)
		stuck.append_array(band_stuck)
		ran = maxi(ran, int(result["iterations"]))
		scale_used = maxf(scale_used, float(result["scale"]))
		reached.append(float(result["reached"]))
		not_touching.append_array(result["not_touching"])
		overlapping.append_array(result["overlapping"])
		for room: Variant in result["squeezed"]:
			squeezed.append(str(room))
		if str(result.get("kept", "")) == "picture":
			kept_as_they_stood += (band[2] as Array).size()
		# Only the rooms that move or change size: a line rewritten where it stands is churn.
		for room: String in band[2]:
			var rect: Rect2 = result["rects"][room]
			if not held.has(room) and ((rect.position - ops.rect_now(room).position).length() > 0.0005 or (rect.size - ops.rect_now(room).size).length() > 0.0005):
				wanted[room] = [rect, int(band[0])]
	var scale_word: String = str(OverlayIO.whole_or_float(snappedf(scale_used, 0.001)))
	var lines: PackedStringArray = []
	lines.append("relax: %d rooms on %d storey%s, %d band%s, %d held (%d pinned, %d anchors of footprints, %d over a claimed cell or another room), scale %s, reached %s, %d iterations; ways across not touching %d before, %d after; %d squeezed below 0.5%s" % [
		group.size(), bands.size(), "" if bands.size() == 1 else "s", lifts.size(), "" if lifts.size() == 1 else "s", held.size(), pins.size(), anchors.size(), stuck.size(), scale_word,
		str(OverlayIO.whole_or_float(snappedf(RelaxSolver.median(reached), 0.001))), ran, before, not_touching.size(), squeezed.size(),
		(": " + ops.label_of(squeezed)) if not squeezed.is_empty() else ""])
	if by_cells > 0:
		lines.append("kept the solve with the rooms over a cell a footprint claims held%s: it leaves fewer ways apart than with them free" % ("" if bands.size() == 1 else " on %d storeys" % by_cells))
	lines.append("%d rooms move or change size%s" % [wanted.size(), ("; %d stand best as they stood (no layout the solver found leaves fewer ways apart)" % kept_as_they_stood) if kept_as_they_stood > 0 else ""])
	if not anchors.is_empty():
		lines.append("pinned, since a footprint is measured from them: %s" % ops.label_of(anchors))
	if not stuck.is_empty():
		lines.append("held where they stand, over a cell a space claims or another room, where they may not be written: %s" % ops.label_of(stuck))
	for item: Array in not_touching:
		lines.append("not touching: %s %s of %s, %s cells apart" % [relax_name(ops, item[1]), MapLayout.HORIZONTAL[int(item[2])], relax_name(ops, item[0]), str(item[3])])
	for item: Array in overlapping:
		lines.append("still overlapping: %s and %s" % [relax_name(ops, item[0]), relax_name(ops, item[1])])
	ops.warning = "\n".join(lines)
	if wanted.is_empty():
		return GeometryOps.said("Nothing to change: %s stand best where they are, or are held." % ops.label_of(group), sel)
	var words: PackedStringArray = []
	for value: float in [box.position.x + 0.5, box.position.y + 0.5, box.end.x - 0.5, box.end.y - 0.5]:
		words.append(str(OverlayIO.whole_or_float(snappedf(value, 0.001))))
	# The scale as typed, or auto: the evidence is the command that reproduces the lines; the scale reached is the warning's.
	var evidence: String = "relax box %s scale %s" % [" ".join(words), str(OverlayIO.whole_or_float(scale)) if scale > 0.0 else "auto"]
	return OpsRooms.place_rects(ops, wanted, "Relax %s into the box %s" % [ops.label_of(group), " ".join(words)], sel, evidence, {}, "relax")

## A room's label, or a fixed rectangle's name as relax_problem() gave it, for the relax report.
static func relax_name(ops: GeometryOps, value: Variant) -> String:
	var word: String = str(value)
	return ops.label_of([word]) if ops.catalogue.rooms.has(word) else word

## How good a relax solve is by the solver's own measure, lower better: overlaps, ways across apart, rooms squeezed.
static func relax_score(result: Dictionary) -> Vector3i:
	return Vector3i((result["overlapping"] as Array).size(), (result["not_touching"] as Array).size(), (result["squeezed"] as Array).size())

## One storey band of mrelax (relax_rooms()): the problem gathered for RelaxSolver -- the band's rooms where they
## stand now, the rooms of the frame's same storey band round the box and a cell beyond it, the footprints' rectangles
## there (footprints_over(), or the whole cells they claim with `whole_cells`) and the cells a side way's model takes
## as fixed rectangles, the ways across between the rooms and to those fixed rooms,
## both ways weighing EXIT_WEIGHT, one way ONE_WAY_WEIGHT, RELAX_SKIPPED_FLAGS left out: the solver, not run yet. A
## room of the band already over one of the fixed rectangles is held where it stands, added to `held` and `stuck`.
static func relax_problem(ops: GeometryOps, rooms: Array, storey: int, frame: StringName, box: Rect2, held: Dictionary, members: Dictionary, scale: float, order: float, iterations: int, stuck: Array = [], whole_cells: bool = false) -> RelaxSolver:
	var solver := RelaxSolver.new()
	solver.box = box
	solver.scale = scale
	solver.keep_order = order
	solver.iterations = iterations
	var index_of: Dictionary[String, int] = {}
	for room: String in rooms:
		index_of[room] = solver.rooms.size()
		solver.rooms.append({"id": room, "rect": ops.rect_now(room), "pinned": held.has(room), "band": ops.layout.ground.raise_of(room)})
	var reach: Rect2 = box.grow(1.0)
	var outside: Array[String] = []
	for other: String in OpsOccupancy.rooms_over(ops, frame, reach, storey):
		if not members.has(other):
			outside.append(other)
	outside.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var fixed_at: Dictionary[String, int] = {}
	for other: String in outside:
		fixed_at[other] = solver.rooms.size() + solver.fixed.size()
		solver.fixed.append(ops.rect_now(other))
		solver.fixed_ids.append(other)
		solver.fixed_bands.append(ops.layout.ground.raise_of(other))
	# A footprint by its rectangle within the reach (R5b P3), not the whole cells it claims, unless `whole_cells` (as
	# before P3, relax_rooms()'s second solve); a side way's model by its cell.
	if whole_cells:
		for cell: Vector3i in RectIndex.rect_cells(reach, storey):
			if not OpsOccupancy.claim_now(ops, frame, cell).is_empty():
				solver.fixed.append(RectIndex.cell_rect(cell))
				solver.fixed_ids.append("the cell %d, %d a space takes" % [cell.x, cell.y])
				solver.fixed_bands.append(NAN)
	for item: Array in [] if whole_cells else OpsOccupancy.footprints_over(ops, frame, reach, storey):
		var shared: Rect2 = (item[1] as Rect2).intersection(reach)
		solver.fixed.append(shared)
		solver.fixed_ids.append("the footprint of %s" % ops.space_name(item[0]))
		solver.fixed_bands.append(NAN)
	for cell: Vector3i in RectIndex.rect_cells(reach, storey):
		if not OpsOccupancy.side_door_at(ops, frame, cell).is_empty():
			solver.fixed.append(RectIndex.cell_rect(cell))
			solver.fixed_ids.append("the cell %d, %d a way's model takes" % [cell.x, cell.y])
			solver.fixed_bands.append(NAN)
	# A room already over a footprint or a side way's model, or over a room round the set, is held where it stands:
	# place_rects() would refuse to write it there, and moving it out only pushes the rest about.
	for index: int in range(solver.rooms.size()):
		if held.has(rooms[index]):
			continue
		for k: int in range(solver.fixed.size()):
			var band: float = float(solver.fixed_bands[k])
			# A room of another band over it (a loft over a hall round the set) may stay there.
			if RectIndex.rects_overlap(solver.rooms[index]["rect"], solver.fixed[k]) \
					and (is_nan(band) or RectIndex.same_band(band, float(solver.rooms[index]["band"]))):
				solver.rooms[index]["pinned"] = true
				held[rooms[index]] = true
				stuck.append(rooms[index])
				break
	# So are two rooms of the set that already share area on one band (two rooms on one cell): neither may be written
	# there, and moving one off breaks its ways across.
	for i: int in range(solver.rooms.size()):
		for j: int in range(i + 1, solver.rooms.size()):
			if RectIndex.rects_overlap(solver.rooms[i]["rect"], solver.rooms[j]["rect"]) \
					and RectIndex.same_band(float(solver.rooms[i]["band"]), float(solver.rooms[j]["band"])):
				for index: int in [i, j]:
					if not held.has(rooms[index]):
						solver.rooms[index]["pinned"] = true
						held[rooms[index]] = true
						stuck.append(rooms[index])
	for room: String in rooms:
		for side: int in range(4):
			var direction: String = MapLayout.HORIZONTAL[side]
			if relax_skipped(ops, room, direction):
				continue
			var back_way: String = MapLayout.HORIZONTAL[(side + 2) % 4]
			for target: String in ExitRule.of_room(ops.catalogue.rooms, room, direction):
				if target == room:
					continue
				var both_ways: bool = room in ExitRule.of_room(ops.catalogue.rooms, target, back_way) and not relax_skipped(ops, target, back_way)
				var weight: float = RelaxSolver.EXIT_WEIGHT if both_ways else RelaxSolver.ONE_WAY_WEIGHT
				if index_of.has(target):
					# A way both ways once, from the room of the lower id.
					if both_ways and int(target) < int(room):
						continue
					solver.exits.append([index_of[room], index_of[target], side, weight])
				elif fixed_at.has(target) and relax_reachable(box, ops.rect_now(target), side):
					solver.exits.append([index_of[room], fixed_at[target], side, weight])
	# A way one way from a fixed room into the band, seen from the band's room.
	for other: String in outside:
		for side: int in range(4):
			var direction: String = MapLayout.HORIZONTAL[side]
			if relax_skipped(ops, other, direction):
				continue
			var back_way: String = MapLayout.HORIZONTAL[(side + 2) % 4]
			for target: String in ExitRule.of_room(ops.catalogue.rooms, other, direction):
				if index_of.has(target) and not (other in ExitRule.of_room(ops.catalogue.rooms, target, back_way) and not relax_skipped(ops, target, back_way)) \
						and relax_reachable(box, ops.rect_now(other), (side + 2) % 4):
					solver.exits.append([index_of[target], fixed_at[other], (side + 2) % 4, RelaxSolver.ONE_WAY_WEIGHT])
	return solver

## How many of a relax problem's ways across do not touch where the rooms stand now (RectIndex.stands_across()).
static func relax_untouched(solver: RelaxSolver) -> int:
	var count: int = 0
	for exit: Array in solver.exits:
		var b: int = int(exit[1])
		var theirs: Rect2 = solver.rooms[b]["rect"] if b < solver.rooms.size() else solver.fixed[b - solver.rooms.size()]
		if not RectIndex.stands_across(solver.rooms[int(exit[0])]["rect"], theirs, int(exit[2])):
			count += 1
	return count

## Whether a room of the frame round the box standing on `other` could be met across `side` by a room inside `box`:
## its near edge on the box's edge or inside it, and enough of it alongside the box for the renderer's least overlap
## (RectIndex.stands_across()). A way to a room that cannot is left out: it would only drag a room against the box.
static func relax_reachable(box: Rect2, other: Rect2, side: int) -> bool:
	var reach: float = MapLayout.BESIDE_GAP
	match side:
		0:
			if other.end.x < box.position.x - reach:
				return false
		1:
			if other.position.y > box.end.y + reach:
				return false
		2:
			if other.position.x > box.end.x + reach:
				return false
		_:
			if other.end.y < box.position.y - reach:
				return false
	var across: int = 1 if side % 2 == 0 else 0
	var shared: float = minf(other.end[across], box.end[across]) - maxf(other.position[across], box.position[across])
	return shared >= minf(MapLayout.BESIDE_OVERLAP, other.size[across] * 0.5) - 0.0001

## Whether a room's way across `direction` is one the relax solver leaves out (RELAX_SKIPPED_FLAGS), or none.
static func relax_skipped(ops: GeometryOps, room: String, direction: String) -> bool:
	var entry: Variant = (ops.catalogue.rooms[room]["exits"] as Dictionary).get(direction)
	if not entry is Dictionary:
		return true
	for flag: String in RELAX_SKIPPED_FLAGS:
		if flag in ((entry as Dictionary).get("flags", []) as Array):
			return true
	return false
