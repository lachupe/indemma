# tier: fast
extends "res://tests/test_support.gd"

# The sides on the distance dial (FEAT.296, SideDial, DistanceDial.LINE). Rules, not map state; they hold for any numbers in
# data/render/distance_dial.json:
# - Near is today: at t = 0 every point of a LINE piece is where it was (so the closed-side height rule holds at the near value).
# - Height only: at any t a LINE piece keeps its length and depth (DistanceDial.spread_at() is 1), its foot does not move, and no
#   point of it goes up; at t = 1 what stood over the land under it stands size_far as high over it.
# - Never cut: at any t a LINE piece keeps more than nothing of its height over the land (a closing piece is still drawn).
# - Lower and thinner: a hedge's, thicket's or rock line's piece (LINE_THIN) thins across its side by its size, and keeps every
#   point's place along the side at any t (the line has no gap); what is built (a wall's stones, a fence) only gets lower.
# - The gate: an opening's parts are fixed, and a course's piece at an opening part keeps its full height at every t, coming down
#   with the distance from it (never lower nearer the gate).
# - Stacked stays stacked: a wall's course stone resting on its base stone over the same land still rests on it at any t.
# - Off means off: an opening's own parts (frame, lintel, ford, mouth), a town wall, a palisade, banks, trees, kit modules, a piece
#   with no land under it and every piece with the dial off carry no class.
# - SideDraw.posed_here() gives a tile's pieces their class by these rules (a made-up land under the file's densest tile).
# The shader against the CPU twin (dial_vertex(), lowered_at(), spread_at()): tests/distance_dial_twin_smoke.gd (a renderer).
#
#   ./run.sh --headless --script tests/side_dial_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## The points of a unit box standing on y 0 (a stand-in's own units).
func box_points() -> Array[float]:
	return [0.0, 0.25, 0.5, 0.75, 1.0]

## The world height of point `y` (own units) of a piece at `pose` carrying `custom` at dial value `t`.
func drawn_y(dial: Dictionary, t: float, pose: Transform3D, custom: Color, y: float) -> float:
	return pose.origin.y + pose.basis.y.length() * DistanceDial.lowered_at(dial, t, custom, y)

func run() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var far: float = DistanceDial.size_far(dial, DistanceDial.LINE)
	check(far > 0.0 and far <= 1.0, "a LINE piece gets lower, never cut and never taller (size_far %.2f)" % far)
	# A wall's base stone, its foot sunk 0.1 into land at 2.0, 0.6 tall; a course stone resting on it, 0.5 tall.
	var land: float = 2.0
	var base := Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(0.7, 0.6, 0.56)), Vector3(4.0, land - 0.1, -3.0))
	var course := Transform3D(Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3(0.5, 0.5, 0.4)), Vector3(4.1, land - 0.1 + 0.58, -3.0))
	var base_custom: Color = SideDial.custom_of(dial, "block", "core", base, land)
	var course_custom: Color = SideDial.custom_of(dial, "block", "core", course, land)
	check(base_custom.g == DistanceDial.LINE and course_custom.g == DistanceDial.LINE and DistanceDial.upright(base_custom),
		"a field wall's stones are on the dial as LINE")
	for t: float in [0.0, 0.2, 0.5, 0.8, 1.0]:
		check(DistanceDial.spread_at(dial, t, base_custom) == 1.0, "a LINE piece keeps its length and depth at t %.1f" % t)
		for y: float in box_points():
			var was: float = drawn_y(dial, 0.0, base, Color(), y)
			var now: float = drawn_y(dial, t, base, base_custom, y)
			if t == 0.0:
				check(is_equal_approx(now, was), "at t 0 a LINE piece is as it was (y %.2f)" % y)
			check(now <= was + 0.00001, "no point of a LINE piece goes up (t %.1f, y %.2f)" % [t, y])
			if was <= land:
				check(is_equal_approx(now, was), "what is under the land stays: the foot does not move (t %.1f, y %.2f)" % [t, y])
		var top: float = drawn_y(dial, t, base, base_custom, 1.0)
		check(top > land, "a LINE piece keeps some of its height over the land at t %.1f (never cut)" % t)
		var wanted: float = land + (base.origin.y + base.basis.y.length() - land) * DistanceDial.size_at(dial, t, base_custom)
		check(absf(top - wanted) < 0.0001, "its height over the land is size_at() of what it was at t %.1f" % t)
		check(absf(drawn_y(dial, t, course, course_custom, 0.0) - drawn_y(dial, t, base, base_custom, 1.0) - (course.origin.y - base.origin.y
			- base.basis.y.length()) * DistanceDial.size_at(dial, t, base_custom)) < 0.0001, "a course stone still rests on its base stone at t %.1f" % t)
	check(absf(drawn_y(dial, 1.0, base, base_custom, 1.0) - land - far * (base.origin.y + base.basis.y.length() - land)) < 0.0001,
		"at t 1 a LINE piece stands size_far as high over the land")
	# Lower and thinner: a hedge piece turned any way, its side running along `along`.
	for yaw: float in [0.0, 0.7, 2.1, 4.0]:
		for along: Vector3 in [Vector3.RIGHT, Vector3(1.0, 0.0, 1.0).normalized()]:
			var across := Vector3(-along.z, 0.0, along.x)
			var hedge := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.8, 1.5, 1.8)), Vector3(1.0, land - 0.1, 2.0))
			var custom: Color = SideDial.custom_of(dial, "thicket", "core", hedge, land, across)
			check(custom.g == DistanceDial.LINE_THIN and DistanceDial.upright(custom), "a hedge piece is LINE_THIN")
			for t: float in [0.0, 0.5, 1.0]:
				for corner: Vector2 in [Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.35, -0.35)]:
					var was: Vector3 = hedge.basis * Vector3(corner.x, 0.0, corner.y)
					var moved: Vector2 = DistanceDial.thinned_at(dial, t, custom, corner)
					var now: Vector3 = hedge.basis * Vector3(moved.x, 0.0, moved.y)
					check(absf(now.dot(along) - was.dot(along)) < 0.0001, "a hedge keeps its length along its side (t %.1f)" % t)
					var wanted: float = was.dot(across) * DistanceDial.size_at(dial, t, custom)
					check(absf(now.dot(across) - wanted) < 0.0001, "a hedge thins across its side by its size (t %.1f)" % t)
	check(SideDial.custom_of(dial, "thicket", "core", base, land).g == DistanceDial.LINE, "a hedge piece whose side is not known only gets lower")
	check(SideDial.class_of("block", "core") == DistanceDial.LINE and SideDial.class_of("fence", "core") == DistanceDial.LINE,
		"what is built only gets lower")
	# The gate: full height at the opening's part, coming down with the distance from it, never lower nearer it.
	var last: float = INF
	for away: float in [0.0, 0.5, 1.0, 2.0, 3.0, SideDial.GATE_REACH, SideDial.GATE_REACH * 2.0, INF]:
		var custom: Color = SideDial.custom_of(dial, "block", "enclosure", base, land, Vector3.ZERO, away)
		var top: float = drawn_y(dial, 1.0, base, custom, 1.0)
		if away == 0.0:
			check(is_equal_approx(top, drawn_y(dial, 0.0, base, Color(), 1.0)), "a wall at its gate meets the gate at full height at t 1")
		check(top <= last + 0.00001, "a wall is never lower nearer its gate (%.1f)" % away)
		last = top
	check(is_equal_approx(SideDial.custom_of(dial, "block", "core", base, land, Vector3.ZERO, SideDial.GATE_REACH).b, far),
		"from GATE_REACH on a wall is on the dial as any other")
	# Off means off.
	for role: String in ["frame", "lintel", "ford", "mouth", "kit_wall", "kit_door"]:
		check(SideDial.custom_of(dial, "block", role, base, land).g == DistanceDial.OFF, "an opening's or a kit's part (%s) is off the dial" % role)
	for mesh_name: String in ["wall", "post", "mound", "tree", "lip_crag", "lintel", "crown", "limb", "kit:cavekit/template-wall"]:
		check(SideDial.custom_of(dial, mesh_name, "core", base, land).g == DistanceDial.OFF, "a %s is off the dial" % mesh_name)
	check(SideDial.custom_of(dial, "block", "core", base, NAN).g == DistanceDial.OFF, "a piece with no land under it is off the dial")
	check(SideDial.custom_of(DistanceDial.with("on", false), "block", "core", base, land).g == DistanceDial.OFF, "the dial off: no class")
	check_tile()
	print("Side dial: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## SideDraw.posed_here() over a made-up land under the file's densest tile of the world's land: each piece's class by SideDial.
func check_tile() -> void:
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	if not FileAccess.file_exists(path) or not pieces.read(path):
		print("Side dial: no side_pieces.bin, the tile check is left out")
		return
	var best := Vector2i.ZERO
	var most: int = -1
	for tile: Vector2i in pieces.tiles:
		if pieces.tiles[tile].y > most:
			most = pieces.tiles[tile].y
			best = tile
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "100", Vector3i(0, 0, 0), "FIELD", {})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	LayoutLand.set_land(map.layout, func(_x: int, _y: int) -> float: return -500.0)
	var draw := SideDraw.new()
	draw.pieces = pieces
	draw.catalogue = map
	pieces._lit.fill(1)
	var layers: Dictionary = draw.posed_here(SideDraw.key_of(best))["layers"]
	var lined: int = 0
	var far: float = minf(DistanceDial.size_far(DistanceDial.numbers(), DistanceDial.LINE),
		DistanceDial.size_far(DistanceDial.numbers(), DistanceDial.LINE_THIN))
	var by_class: Dictionary = {}
	for key: String in layers:
		var layer: Dictionary = layers[key]
		var drawn: String = key.trim_suffix(SideDraw.CLOSING)
		var mesh_name: String = SideDraw.base_of(key)
		if not bool(layer["dialled"]):
			continue
		var stride: int = 12 + (0 if bool(layer["own"]) else 4) + 4
		for part: Vector2i in layer["parts"]:
			var rows: PackedFloat32Array = layer["parts"][part][0]
			for k: int in range(int(layer["parts"][part][1])):
				var at: int = k * stride + stride - 4
				var custom := Color(rows[at], rows[at + 1], rows[at + 2], rows[at + 3])
				if DistanceDial.upright(custom):
					lined += 1
					var named: String = "%s %s" % [drawn, DistanceDial.NAMES[int(custom.g)]]
					by_class[named] = int(by_class.get(named, 0)) + 1
					check(SideDial.lines(mesh_name, "core"), "only a line's mesh is on the dial (%s)" % mesh_name)
					check(custom.b >= far - 0.0001 and custom.b <= 1.0, "a side's piece's far size is between its class's and 1 (%s)" % mesh_name)
					check(is_finite(custom.a), "a piece on the dial carries its height over the land (%s %.2f)" % [mesh_name, custom.a])
				else:
					check(custom.g == DistanceDial.OFF, "a side's piece is LINE or off (%s)" % mesh_name)
	print("Side dial: the densest tile's pieces on the dial %s" % by_class)
	for name: String in by_class:
		var drawn: String = name.get_slice(" ", 0)
		if SideDraw.modelled(SideDraw.base_of(drawn)):
			var shape: Mesh = draw.mesh_of(drawn)
			check(shape != null and DialRanks.palette_drawn(shape, null), "a side's model on the dial draws the dial (%s)" % drawn)
	check(lined > 0 or not map.layout.ground.has_land(), "the densest tile has pieces on the dial (%d)" % lined)
	draw.free()
