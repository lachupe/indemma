# tier: fast
extends "res://tests/test_support.gd"

const SideFillFixture = preload("res://tests/side_fill_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	var map: MapCatalogue = SideFillFixture.map_of_folder()
	if not FileAccess.file_exists(path) or not pieces.read(path) or not SideFillFixture.chunks_here(map):
		print("instance_walls_on_arrival_smoke: no side_pieces.bin and side_chunks.bin, left out")
		end_test(0)
		return
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	draw.follow_trees()
	draw.follow_fill(Vector2.ZERO, 0)
	var by_frame: Dictionary[int, Array] = {}
	for tile: Vector4i in draw.fill().waiting_tiles():
		if str(pieces.frames[tile.x]).begins_with("space:"):
			if not by_frame.has(tile.x):
				by_frame[tile.x] = []
			by_frame[tile.x].append(tile)
	var spaces: Array = by_frame.keys()
	spaces.sort()
	check(spaces.size() >= 2, "the bake draws the sides of instances (%d)" % spaces.size())
	if spaces.size() < 2:
		draw.free()
		end_test(1)
		return
	var cold: int = spaces[spaces.size() / 2]
	var arrived: int = spaces[spaces.size() - 1] if spaces[spaces.size() - 1] != cold else spaces[0]
	draw.fill().reset()
	enter(draw, cold, by_frame[cold], true)
	enter(draw, arrived, by_frame[arrived], false)
	draw.fill().reset()
	draw.free()
	print("instance_walls_on_arrival_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func centre(tiles: Array) -> Vector2:
	var sum := Vector2.ZERO
	for tile: Vector4i in tiles:
		sum += SideDraw.centre_of(tile)
	return sum / float(tiles.size())

func storeys(tiles: Array) -> Array[int]:
	var out: Array[int] = []
	for tile: Vector4i in tiles:
		if not out.has(tile.y):
			out.append(tile.y)
	out.sort()
	return out

func enter(draw: SideDraw, frame: int, tiles: Array, from_start: bool) -> void:
	var near: Vector2 = centre(tiles)
	var label: String = "%s (%d tiles, %s)" % [draw.pieces.frames[frame], tiles.size(), "the fill starting there" if from_start else "arriving while it fills"]
	var aimed_at_wave: int = draw.fill().waves
	var guard: int = 0
	draw.follow_fill(near, frame)
	while not all_posed(draw, tiles) and draw.fill().filling() and guard < 100000:
		guard += 1
		draw.fill().step(draw, true)
		draw.take_filled()
	check(all_posed(draw, tiles), "every side tile of %s is filled" % label)
	var took: int = draw.fill().waves - aimed_at_wave
	var most: int = waves_for(tiles.size()) + (0 if from_start else 1)
	check(took <= most, "%s is filled in its own first waves, %s (%d waves, at most %d)" % [label,
		"before the rest of the map" if from_start else "after the wave under way", took, most])
	check(not draw.fill().ready(), "an instance's walls do not wait for the whole map's fill: %s (waves %d)" % [label, draw.fill().waves])
	draw.follow_frame(frame, storeys(tiles))
	draw.draw_near(near)
	var drawn: int = 0
	var shown: int = 0
	for tile: Vector4i in tiles:
		if draw.built.has(tile) or not draw.within_reach(tile) or not draw.has_pieces(tile):
			drawn += 1
		if draw.built.has(tile) and draw.built[tile].visible:
			shown += 1
	check(drawn == tiles.size() and shown > 0, "the walls of %s are drawn on arrival (%d of %d, %d shown)" % [label, drawn, tiles.size(), shown])

func all_posed(draw: SideDraw, tiles: Array) -> bool:
	for tile: Vector4i in tiles:
		if not draw.fill().posed.has(tile):
			return false
	return true

func waves_for(tiles: int) -> int:
	var waves: int = 0
	var size: int = SideFill.FIRST_WAVE
	var left: int = tiles
	while left > 0:
		left -= size
		size = mini(size * 2, SideFill.WAVE_MOST)
		waves += 1
	return waves
