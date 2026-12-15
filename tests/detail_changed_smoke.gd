# tier: fast
extends "res://tests/test_support.gd"

const SIDE: int = 24
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func brute(before: PackedByteArray, before_corner: Vector2i, after: PackedByteArray, after_corner: Vector2i) -> Rect2i:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for corner: Vector2i in [before_corner, after_corner]:
		for y: int in range(corner.y, corner.y + SIDE):
			for x: int in range(corner.x, corner.x + SIDE):
				if built(before, before_corner, x, y) != built(after, after_corner, x, y):
					low = low.min(Vector2i(x, y))
					high = high.max(Vector2i(x, y))
	if high.x < low.x:
		return Rect2i()
	return Rect2i(low, high - low + Vector2i.ONE)

func built(bytes: PackedByteArray, corner: Vector2i, x: int, y: int) -> bool:
	var at := Vector2i(x, y) - corner
	if bytes.is_empty() or at.x < 0 or at.y < 0 or at.x >= SIDE or at.y >= SIDE:
		return false
	return bytes[at.y * SIDE + at.x] > 127

func world_mask(random: RandomNumberGenerator, rooms: int) -> Dictionary[Vector2i, int]:
	var made: Dictionary[Vector2i, int] = {}
	for room: int in range(rooms):
		var at := Vector2i(random.randi_range(-SIDE, 2 * SIDE), random.randi_range(-SIDE, 2 * SIDE))
		var value: int = [255, 255, 255, 96, 128][random.randi_range(0, 4)]
		for dy: int in range(2):
			for dx: int in range(2):
				made[at + Vector2i(dx, dy)] = value
	return made

func cut(world: Dictionary[Vector2i, int], corner: Vector2i) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(SIDE * SIDE)
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			bytes[y * SIDE + x] = world.get(corner + Vector2i(x, y), 0)
	return bytes

func check_pending() -> void:
	var land := preload("res://src/runtime/world/world_terrain.gd").new()
	land.surface = preload("res://src/shared/map/world_surface.gd").new()
	land.surface.loaded = true
	land.materials.append(ShaderMaterial.new())
	var horizon := MapHorizon.new()
	land._horizon = horizon
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "one", Vector3i.ZERO, "FIELD", {})
	horizon._kept_catalogue = map
	horizon.hidden_ids["one"] = true
	var textures: GroundTextures = land.textures
	var budget := FrameBudget.new()
	budget.begin_frame(FrameBudget.Mode.FILLING)
	budget.spent(&"full", budget.cap())
	textures.update_detail(budget)
	check(textures.detail_bytes.is_empty(), "a full budget defers the first mask")
	textures.update_detail()
	check(textures.detail_bytes.count(255) > 0, "the current patch publishes only after completion")
	var first: PackedByteArray = textures.detail_bytes
	textures._patch = GroundTextures.Patch.new()
	textures._patch.key = "old"
	textures.advance_detail(map.layout, Vector2i.ZERO, 0)
	check(textures.detail_bytes == first, "expiry keeps the published patch")
	horizon.hidden_ids.clear()
	horizon.detail_revision += 1
	textures.update_detail()
	check(textures._patch == null and textures.detail_bytes.count(255) == 0, "a changed horizon cancels stale work")
	horizon.free()
	land.free()

func run() -> void:
	check_pending()
	var random := RandomNumberGenerator.new()
	random.seed = 1004
	var exact: bool = true
	var quiet: bool = true
	var local: bool = true
	var sliced: bool = true
	for trial: int in range(300):
		var world: Dictionary[Vector2i, int] = world_mask(random, random.randi_range(0, 40))
		var before_corner := Vector2i(random.randi_range(-SIDE, SIDE), random.randi_range(-SIDE, SIDE))
		var step := Vector2i(random.randi_range(-3, 3), random.randi_range(-3, 3)) * (1 if trial % 7 else SIDE)
		if trial % 23 == 0:
			step = Vector2i(70000, -50000)
		var after_corner: Vector2i = before_corner + step
		var before: PackedByteArray = cut(world, before_corner)
		var later: Dictionary[Vector2i, int] = world.duplicate()
		if trial % 3 == 0:
			var at: Vector2i = after_corner + Vector2i(random.randi_range(0, SIDE - 1), random.randi_range(0, SIDE - 1))
			later[at] = 0 if later.get(at, 0) > 127 else 255
		var after: PackedByteArray = cut(later, after_corner)
		var got: Rect2i = GroundTextures.detail_changed(before, before_corner, after, after_corner, SIDE)
		var accumulated := Rect2i()
		for row: int in range(0, SIDE * 2, 5):
			var changed: Rect2i = GroundTextures.detail_changed(before, before_corner, after, after_corner, SIDE, row, 5)
			if changed.has_area():
				accumulated = accumulated.merge(changed) if accumulated.has_area() else changed
		sliced = sliced and accumulated == got
		exact = exact and got == brute(before, before_corner, after, after_corner)
		quiet = quiet and GroundTextures.detail_changed(after, after_corner, after, after_corner, SIDE) == Rect2i()
		var first: Rect2i = GroundTextures.detail_changed(PackedByteArray(), Vector2i.ZERO, after, after_corner, SIDE)
		local = local and first == brute(PackedByteArray(), Vector2i.ZERO, after, after_corner)
	check(sliced, "sliced comparisons match a whole comparison, including relocations")
	check(exact, "the rectangle announced bounds exactly the texels whose built state differs between the two masks, a texel outside a mask's box not built")
	check(quiet, "a mask that did not change announces nothing")
	check(local, "the first mask announces the bounds of what it marks built")
	var texels := Rect2i(Vector2i(6, -10), Vector2i(4, 2))
	var cells: Rect2 = GroundTextures.detail_cells(texels)
	var per: float = float(GroundTextures.MASK_TEXELS)
	check(is_equal_approx(cells.position.x, 6.0 / per - 0.5) and is_equal_approx(cells.end.y, 10.0 / per + 0.5)
		and is_equal_approx(cells.size.x, 4.0 / per) and is_equal_approx(cells.size.y, 2.0 / per),
		"a rectangle of texels is the cells it covers: a cell's texels run from its west and north edges, half a cell off its middle")
	end_test(0)
