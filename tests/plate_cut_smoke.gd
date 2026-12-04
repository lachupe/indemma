# tier: fast
extends "res://tests/test_support.gd"

# Where the land gives way to a room's plate (GroundHeight.plate_rect(), FIX.893): the room's rectangle as it is drawn, never the
# cells that rectangle touches. The Prancing Pony's door room (117079) stands in the inn's own frame off its cell (layout_hand.json
# `local` at 243.1 in cell 244): cut by whole cells, the east strip of cell 244 had neither land nor plate.
#
#   ./run.sh --headless --script tests/plate_cut_smoke.gd
#
# A made-up layout on a land that owns every cell:
#   - a built floor (INDOORS) moved off its cell's middle: its plate rectangle is its rectangle (centre 243.1), so a point of its
#     cell east of the rectangle is under no plate (the land's);
#   - a built floor of whole cells: its cell;
#   - an open room the land draws (FIELD), a room on storey 1, a room of a frame drawn apart: no plate on the land;
#   - plate_rects() holds exactly the plated rooms, with their plate_rect().

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "shifted", Vector3i(244, -109, 0), "INDOORS")
	LayoutOrder.add_room(map, "whole", Vector3i(246, -109, 0), "INDOORS")
	LayoutOrder.add_room(map, "open", Vector3i(245, -109, 0), "FIELD")
	LayoutOrder.add_room(map, "upstairs", Vector3i(246, -109, 1), "INDOORS")
	var layout: MapLayout = map.layout
	layout.rects.centres["shifted"] = Vector2(243.1, -109.0)
	# A land that owns every cell of a small box round the rooms.
	var surface := WorldSurfaceScript.new()
	surface.west = 240
	surface.north = -105
	surface.east = 250
	surface.south = -113
	surface.width = 11
	surface.height = 9
	surface.owned = PackedByteArray()
	surface.owned.resize(surface.width * surface.height)
	surface.owned.fill(1)
	surface.owned_cells = surface.owned.size()
	var ground := GroundHeight.new(layout)
	ground.surface = surface
	ground.source = GroundHeight.Source.FINE
	layout.ground = ground
	check(ground.owns_any() and ground.owns(Vector2i(244, -109)), "the made-up land owns the cells")

	var shifted: Rect2 = ground.plate_rect("shifted")
	check(shifted.has_area() and shifted.get_center().is_equal_approx(Vector2(243.1, -109.0)),
		"a built floor moved off its cell lays its plate at its rectangle: %s" % shifted)
	check(shifted.is_equal_approx(layout.rect_of("shifted")), "the plate rectangle is the room's drawn rectangle (rect_of())")
	check(not shifted.has_point(Vector2(244.2, -109.0)),
		"the east strip of its cell is under no plate of it (the land's, not cut): %s" % shifted)
	var whole: Rect2 = ground.plate_rect("whole")
	check(whole.is_equal_approx(Rect2(245.5, -109.5, 1.0, 1.0)), "a built floor of one whole cell lays its plate over its cell: %s" % whole)
	check(not ground.plate_rect("open").has_area(), "an open room the land draws lays no plate")
	check(not ground.plate_rect("upstairs").has_area(), "a room off the world's storey 0 lays no plate on the land")
	check(not ground.plate_rect("nobody").has_area(), "an unknown room lays no plate")

	var all: Dictionary[String, Rect2] = ground.plate_rects()
	check(all.size() == 2 and all.has("shifted") and all.has("whole"), "plate_rects() holds the plated rooms alone: %s" % all.keys())
	for id: String in all:
		check(all[id].is_equal_approx(ground.plate_rect(id)), "plate_rects()[%s] is plate_rect()" % id)
	print("plate_cut_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)
