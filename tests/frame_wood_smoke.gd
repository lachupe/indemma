# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const FrameFillerScript = preload("res://src/runtime/world/frame_filler.gd")
const BUILD_MS_MOST: float = 1500.0
const PLANTED_LEAST: float = 0.5

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var layout: MapLayout

func run() -> void:
	check_schema()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not loaded.error.is_empty():
		end_test(1)
		return
	catalogue = loaded.catalogue
	overlay = loaded.overlay
	layout = loaded.layout
	var stated: Array[StringName] = []
	var bare: StringName = &""
	for space: StringName in SpaceRead.space_ids(layout):
		if not FrameBand.stated(overlay, space).is_empty():
			stated.append(space)
		elif bare.is_empty() and layout.drawn_frame(space) == space and not SpaceRead.members_of(layout, space).is_empty():
			bare = space
	check(not stated.is_empty(), "A space states a wood round it")
	for space: StringName in stated:
		check_ring(space)
		await check_drawn(space)
	check(FrameBand.for_frame(catalogue, overlay, bare).seeds.is_empty(), "%s states none and gets none" % bare)
	check(FrameBand.for_frame(catalogue, overlay, MapLayout.WORLD).seeds.is_empty(), "The world's own forest is MapFiller's")
	print("Frame wood smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_schema() -> void:
	check(OverlaySchema.valid_space_value("wood_round", {"clear": 1, "band": 4, "evidence": "quoted"}), "a stated wood is taken")
	for wrong: Dictionary in [{"clear": 2, "band": 4, "evidence": "quoted"}, {"clear": 1, "band": 0, "evidence": "quoted"}, {"clear": 1, "band": 4}, {"clear": 0.5, "band": 2, "evidence": "quoted"}]:
		check(not OverlaySchema.valid_space_value("wood_round", wrong), "refused: %s" % [wrong])

func check_ring(space: StringName) -> void:
	var said: Dictionary = FrameBand.stated(overlay, space)
	var clear: int = TypedRead.int_of(said, "clear")
	var band: FrameBand = FrameBand.for_frame(catalogue, overlay, space)
	band.light_all()
	check(not band.cells.is_empty(), "%s: wood stands round it (%d cells)" % [space, band.cells.size()])
	var near: PackedStringArray = []
	var strip: Rect2 = FrameBand.way_in(layout, space, clear + TypedRead.int_of(said, "band"))
	for cell: Vector2i in band.cells:
		var at := Vector2(cell)
		if strip.has_point(at):
			near.append("%s on the way in" % cell)
		for id: String in SpaceRead.members_of(layout, space):
			if layout.cell_of(id).z >= 0 and layout.rect_in(id, space).grow(clear - 0.01).has_point(at):
				near.append("%s in the clear round %s" % [cell, id])
	check(near.is_empty(), "%s: the cleared strip and the way in stay open: %s" % [space, near.slice(0, 5)])

func check_drawn(space: StringName) -> void:
	var here: String = ""
	for id: String in SpaceRead.members_of(layout, space):
		if layout.cell_of(id).z == 0:
			here = id
			break
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(catalogue, overlay, here)
	await await_frames_until(func() -> bool: return window.drawn_whole())
	check(window.active_frame == space, "The window draws %s: %s" % [space, window.active_frame])
	var filler: FrameFillerScript = FrameFillerScript.new()
	filler.threaded = false
	filler.set_process(false)
	filler.attach(window)
	window.add_child(filler)
	for word: String in ["far", "normal", "near"]:
		filler.detail = word
		var begun: int = Time.get_ticks_usec()
		filler.build_all(window)
		var spent: float = (Time.get_ticks_usec() - begun) / 1000.0
		var layers: int = 0
		var full: int = 0
		for chunk: Vector2i in filler.chunks:
			for child: Node in filler.chunks[chunk].get_children():
				var layer := child as MultiMeshInstance3D
				if layer != null:
					layers += 1
					full += triangles(layer.multimesh.mesh) * layer.multimesh.instance_count
		print("COST frame_wood %s %s: %d trees and extras, %d batches, %d triangles at full detail, %.1f ms at once" % [space, word, filler.piece_count(), layers, full, spent])
		check(filler.stands_in(window) and filler.piece_count() > 0, "%s %s: trees stand" % [space, word])
		timing_check(spent < BUILD_MS_MOST, "%s %s: the wood is built in %.1f ms" % [space, word, spent])
	filler.detail = "normal"
	filler.build_all(window)
	var planted: Dictionary[Vector2i, bool] = {}
	for piece: Array in filler.drawn_pieces():
		planted[piece[2] as Vector2i] = true
	check(planted.size() >= filler.band.cells.size() * PLANTED_LEAST, "%s: the ring is dense: trees in %d of %d cells" % [space, planted.size(), filler.band.cells.size()])
	window.active_frame = MapLayout.WORLD
	check(not filler.stands_in(window), "In the world the frame's wood is not shown")
	window.active_frame = space
	window.queue_free()
	await process_frame

static func triangles(mesh: Mesh) -> int:
	var count: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		count += ((indices as PackedInt32Array).size() if indices is PackedInt32Array else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return count
