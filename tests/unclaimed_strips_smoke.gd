# tier: fast
extends "res://tests/test_support.gd"
## FIX.66b: a street beside a short room has frame ground at the unused strip,
## while its perimeter, indoor walls, authored sides and doorways remain closed.

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const MapReportTool = preload("res://tools/map_report.gd")

var failed: bool = false

class ArrivalEdges extends BakedEdges:
	var arrival := EdgeWay.new()

	func loaded() -> bool:
		return true

	func record_at(_id: String, _side: int) -> EdgeWay:
		return arrival

class ArrivalWall extends SidePieces:
	func _init() -> void:
		loaded = true
		edge_index = {"1:east|": 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([0])
		_layouts = [[0, []]]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for side: int in range(4):
		partial_cell(side)
	protected_boundaries()
	geometry_exclusions()
	print("Unclaimed strips smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func fixture(side: int, indoors: bool = false) -> MapCatalogue:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	LayoutOrder.add_room(map, "1", Vector3i.ZERO, "INDOORS" if indoors else "CITY", {}, {"area": "Test town"}, "Test Street")
	LayoutOrder.add_room(map, "2", Grid.OFFSETS[side], "INDOORS", {}, {"area": "Test town"})
	var at: Vector2 = Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	at += Vector2(0.0, 0.25) if side % 2 == 0 else Vector2(0.25, 0.0)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {"2": {"at": [at.x, at.y, 0],
		"size": {"cells": [1, 0.5] if side % 2 == 0 else [0.5, 1]}}})
	return map

func build(map: MapCatalogue, overlay: MapOverlay, side: int) -> MapRoomView:
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	return view

func partial_cell(side: int) -> void:
	var map: MapCatalogue = fixture(side)
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var gaps: Array[Vector2] = SideGaps.runs(map.layout, "1", side)
	check(str(MapPresentation.boundary(map, BakedFixture.baking(overlay), "1", side, [], false)["kind"]) != "none",
		"Original no-neighbour decision produces the unwanted wall")
	check(gaps.size() == 1 and gaps[0].is_equal_approx(Vector2(-0.5, 0.0)), "Exact unused half-cell on " + Grid.SIDES[side])
	check(SideGaps.runs(map.layout, "1", (side + 2) % 4).is_empty(), "Empty perimeter cell is not a strip")
	var view: MapRoomView = build(map, overlay, side)
	var pieces: Array = view.long_sides[side]
	check(pieces.size() == 2, "Short neighbour splits the side into two pieces")
	if pieces.size() == 2:
		check(str(pieces[0][3]["kind"]) == "none", "Unused strip draws as frame ground")
		check((pieces[0][1] as Node3D).find_children("*", "MeshInstance3D", true, false).is_empty(), "No standalone wall mesh in the strip")
		check(str(pieces[1][3]["kind"]) == "stone", "Shared side keeps the neighbour's wall")
	check(view.boundary_styles[(side + 2) % 4] != "none", "Town perimeter remains closed")
	var report: Dictionary = MapMeasures.measure(map, map.layout, BakedFixture.baking(overlay))
	check(int(report["totals"]["unclaimed_strips"]) == 1, "Report counts one interval")
	check(int(report["by_area"]["Test town"]["unclaimed_strips"]) == 1, "Report counts the interval in its area")
	check((report["unclaimed_strips"] as Array).size() == 1 and report["unclaimed_strips"][0]["side"] == Grid.SIDES[side], "Report names the source room's side")
	check("Unclaimed town strips (1)" in MapReportTool.as_text(report), "Text report includes the diagnostic")
	check((MapMeasures.measure(map, map.layout, BakedFixture.baking(overlay), ["Elsewhere"])["unclaimed_strips"] as Array).is_empty(), "Area filter excludes unrelated strips")
	LayoutSpaces.apply_spaces(map.layout, {})
	check(SideGaps.runs(map.layout, "1", side).is_empty(), "Full neighbouring cell clears the finding")
	view.free()

func geometry_exclusions() -> void:
	var map: MapCatalogue = fixture(2)
	map.layout.claimed.cells[MapLayout.WORLD] = {Vector3i(1, 0, 0): &"house"}
	check(SideGaps.runs(map.layout, "1", 2).is_empty(), "A claimed footprint is not unclaimed ground")
	map.layout.claimed.cells.clear()
	map.layout.lifted.lifts["2"] = Grid.LEVEL_HEIGHT
	check(SideGaps.runs(map.layout, "1", 2).is_empty(), "A room on another lift cannot make a ground-level cell occupied")
	map.layout.lifted.lifts.clear()
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).visited["1"] = true
	check(SideGaps.runs(map.layout, "1", 2, map.drawn).is_empty(), "Hidden neighbour does not alter the visible boundary")
	var hidden_view: MapRoomView = build(map, LayoutOrder.empty_overlay(), 2)
	check(hidden_view.boundary_styles[2] != "none", "Discovery hides the unused strip's connection to an unentered room")
	hidden_view.free()
	DiscoveryPolicy.of(map).visited["2"] = true
	check(not SideGaps.runs(map.layout, "1", 2, map.drawn).is_empty(), "Entered neighbour enables the frame-ground treatment")
	DiscoveryPolicy.of(map).enabled = false
	# The short room leaves the whole side empty when it stands back from the street.
	# This follows the whole-side rendering path rather than build_segments().
	LayoutSpaces.apply_spaces(map.layout, {}, null, {"2": {"at": [1.25, 0.25, 0],
		"size": {"cells": [0.5, 0.5]}}})
	check(SideGaps.runs(map.layout, "1", 2) == [Vector2(-0.5, 0.5)], "A room set back inside the adjacent cell leaves the full interval unused")
	var view: MapRoomView = build(map, LayoutOrder.empty_overlay(), 2)
	check(view.long_sides[2].is_empty() and view.boundary_styles[2] == "none", "Whole side opens onto the frame's ground too")
	view.free()

func protected_boundaries() -> void:
	var map: MapCatalogue = fixture(2, true)
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var view: MapRoomView = build(map, overlay, 2)
	check(str(view.long_sides[2][0][3]["kind"]) != "none", "Building's unused strip keeps its wall")
	view.free()
	map = fixture(2)
	overlay.set_room_entry("1", {"boundaries": {"east": "stone"}})
	view = build(map, overlay, 2)
	check(str(view.long_sides[2][0][3]["kind"]) == "stone", "Authored boundary remains closed")
	view.free()
	overlay.set_room_entry("1", {"side_kinds": {"east": {"kind": "wall"}}})
	view = build(map, overlay, 2)
	check(str(view.long_sides[2][0][3]["kind"]) != "none", "Authored side kind remains closed")
	view.free()
	var facts := ShellFacts.new()
	facts.id = "1"
	var doorway: Dictionary = {"kind": "stone", "opening": true, "door": true}
	facts.open_to_unclaimed(map, LayoutOrder.empty_overlay(), 2, {"unclaimed": true}, doorway)
	check(str(doorway["kind"]) == "stone" and doorway["door"], "Doorway remains in its wall")
	var town_edge: Dictionary = {"kind": "hedge", "opening": false, "door": false, "town_edge": true}
	facts.open_to_unclaimed(map, LayoutOrder.empty_overlay(), 2, {"unclaimed": true}, town_edge)
	check(str(town_edge["kind"]) == "hedge", "Regional town edge remains closed")
	var ways := ArrivalEdges.new()
	ways.arrival.a = "1"
	ways.arrival.b = "3"
	ways.arrival.one_way = true
	ways.arrival.exit_b = true
	var wall := ArrivalWall.new()
	ways.bake_pieces = wall
	map.set_meta(BakedEdges.HELD, ways)
	var street: Dictionary = {"kind": "stone", "opening": false, "door": false}
	facts.open_to_unclaimed(map, LayoutOrder.empty_overlay(), 2, {"unclaimed": true}, street)
	check(street["kind"] == "stone", "A one-way arrival keeps its separately built solid wall")
	wall.entrances["1:east|"] = [0, 1.7]
	facts.open_to_unclaimed(map, LayoutOrder.empty_overlay(), 2, {"unclaimed": true}, street)
	check(street["kind"] == "none", "An entrance does not count as a solid arrival wall")
