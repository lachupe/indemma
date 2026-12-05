# tier: fast
extends "res://tests/test_support.gd"

# Floors and the land between them, hole-free by construction (docs/current/map-layout.md, "Rooms as rectangles"): "any gaps
# make it look broken and silly" (the user, 2026-09-29). The land (world_terrain.gdshader) gives way where the room
# mask marks a texel; a room's floor is drawn over its rectangle and a skirt past it (MapTerrain.FLOOR_SKIRT). Every
# point must be under a floor or the land: overlap, never gap.
#
# - a made-up surface and rooms not of whole cells, a row of three rooms 0.75 wide from a cell's edge and a room of one
#   cell a quarter off the grid each way: marked by WorldTerrain.mark_rect(), a texel is marked only where the rooms
#   cover the whole of it; sampled every 1/32 of a cell in and round the rooms, no point where the land gives way has
#   no floor over it (the land taken to give way over the whole of a marked texel, which it does except within its
#   wandering line of an unmarked one, so the check is the stricter);
# - the rule the mask had, a texel marked where a rectangle holds its middle, counted on the same rooms for contrast;
# - rooms of whole cells mark what they did;
# - TODO 1.17, on made-up rooms standing on made-up land: rooms sharing a side, of any sizes (a row of three rooms
#   0.75 wide, a room of one cell with a room 0.5 by 0.5 on the northern half of its east side), work out one height
#   for every point of the side (MapElevation.controls_by_point()); the room of one cell gives way to the land on the
#   southern half of its east side only, and the small room on the side its road leaves by with nobody across
#   (MapRoomView.land_spans_of()); two rooms of different grounds sharing a cell blend by each other's rectangles
#   (GroundEdges.ground_rects()).
# - FIX.19, a made-up river: a room of water with rooms of water across its west and north sides and the land past its
#   north-west corner gives that corner a stretch of no length (MapRoomView.land_spans_of()), as a field does, so its bank
#   runs round the corner; a room of water across both of its sides at a corner with a room past it too gives none.
#
#   ./run.sh --headless --script tests/floors_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var row: Array[Rect2] = [Rect2(2.5, 1.5, 0.75, 1.0), Rect2(3.25, 1.5, 0.75, 1.0), Rect2(4.0, 1.5, 0.75, 1.0)]
	covered("A row of three rooms 0.75 wide", row)
	covered("A room of one cell a quarter off the grid", [Rect2(6.75, 2.25, 1.0, 1.0)] as Array[Rect2])
	covered("A room of 0.25 beside a room of 0.75", [Rect2(8.5, 1.5, 0.75, 0.75), Rect2(9.25, 1.75, 0.25, 0.25)] as Array[Rect2])
	whole_cells()
	small_rooms_on_land()
	river_corner()
	print("Floors smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## A made-up surface of 14 by 7 cells, x from 0 to 13 and y from 0 to 6 (north), with a WorldTerrain on it.
static func made_surface() -> Node3D:
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.west = 0
	surface.north = 6
	surface.width = 14
	surface.height = 7
	surface.texels = 2
	var terrain := WorldTerrain.new()
	terrain.surface = surface
	return terrain

## Whether the texel of the mask at `point` (cells of the world) is marked.
static func marked_at(terrain: Node3D, bytes: PackedByteArray, point: Vector2) -> bool:
	var t: int = WorldTerrain.MASK_TEXELS
	var i: int = floori((point.x - terrain.surface.west + 0.5) * t)
	var j: int = floori((terrain.surface.north + 0.5 - point.y) * t)
	if i < 0 or j < 0 or i >= terrain.surface.width * t or j >= terrain.surface.height * t:
		return false
	return bytes[j * terrain.surface.width * t + i] > 0

func covered(label: String, rooms: Array[Rect2]) -> void:
	var terrain: Variant = made_surface()
	var t: int = WorldTerrain.MASK_TEXELS
	var stride: int = terrain.surface.width * t
	var bytes := PackedByteArray()
	bytes.resize(stride * terrain.surface.height * t)
	var old := PackedByteArray()
	old.resize(bytes.size())
	for rect: Rect2 in rooms:
		terrain.mark_rect(bytes, rect)
		# The rule before: a texel whose middle a rectangle holds.
		var texels: Rect2i = terrain.texels_of(rect, t)
		for j: int in range(texels.position.y, texels.end.y):
			for i: int in range(texels.position.x, texels.end.x):
				old[j * stride + i] = 255
	var skirt: float = MapTerrain.FLOOR_SKIRT / Grid.SIZE
	var box: Rect2 = rooms[0]
	for rect: Rect2 in rooms:
		box = box.merge(rect)
	box = box.grow(0.75)
	var holes: int = 0
	var old_holes: int = 0
	var marked: int = 0
	var samples: int = 0
	var first: String = ""
	var steps := Vector2i(ceili(box.size.x * 32.0), ceili(box.size.y * 32.0))
	for b: int in range(steps.y):
		for a: int in range(steps.x):
			var point: Vector2 = box.position + Vector2(a + 0.5, b + 0.5) / 32.0
			samples += 1
			var floor_there: bool = false
			for rect: Rect2 in rooms:
				floor_there = floor_there or rect.grow(skirt).has_point(point)
			if marked_at(terrain, bytes, point):
				marked += 1
				if not floor_there:
					holes += 1
					if first.is_empty():
						first = "%s" % point
			if marked_at(terrain, old, point) and not floor_there:
				old_holes += 1
	check(holes == 0, "%s: every point is under a floor or the land; %d of %d points have neither, the first at %s" % [
		label, holes, samples, first])
	check(marked > 0, "%s: the land gives way somewhere under the rooms: %d points" % [label, marked])
	print("Floors smoke: %s: %d points sampled, %d where the land gives way, %d holes (%d with a texel marked by its middle)" % [
		label, samples, marked, holes, old_holes])
	terrain.free()

## Rectangles of whole cells, and on half cells, mark exactly the texels whose middles they hold, as before.
func whole_cells() -> void:
	var terrain: Variant = made_surface()
	var t: int = WorldTerrain.MASK_TEXELS
	var stride: int = terrain.surface.width * t
	for rect: Rect2 in [Rect2(0.5, 0.5, 1.0, 1.0), Rect2(2.5, 0.5, 2.0, 3.0), Rect2(6.5, 2.5, 1.5, 0.5)]:
		var bytes := PackedByteArray()
		bytes.resize(stride * terrain.surface.height * t)
		var old := PackedByteArray()
		old.resize(bytes.size())
		terrain.mark_rect(bytes, rect)
		var texels: Rect2i = terrain.texels_of(rect, t)
		for j: int in range(texels.position.y, texels.end.y):
			for i: int in range(texels.position.x, texels.end.x):
				old[j * stride + i] = 255
		check(bytes == old, "A rectangle on whole or half cells %s marks what it marked before" % rect)
	terrain.free()

## Made-up rooms on made-up land (TODO 1.17): a row of three rooms 0.75 wide from a cell's edge (the last a wood), and
## the user's case, a room of one cell with a road east into a room 0.5 by 0.5 on the northern half of its east side,
## whose road leaves south with nobody across.
func small_rooms_on_land() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "20", Vector3i(0, 0, 0), "FIELD", {"east": "21"})
	LayoutOrder.add_room(map, "21", Vector3i(1, 0, 0), "FIELD", {"west": "20", "east": "22"})
	LayoutOrder.add_room(map, "22", Vector3i(2, 0, 0), "FOREST", {"west": "21"})
	LayoutOrder.add_room(map, "1", Vector3i(0, 4, 0), "ROAD", {"east": "2", "west": "5"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 4, 0), "ROAD", {"west": "1", "south": "9"})
	LayoutOrder.add_room(map, "3", Vector3i(0, 5, 0), "FIELD", {})
	LayoutOrder.add_room(map, "5", Vector3i(-1, 4, 0), "ROAD", {"east": "1"})
	LayoutOrder.add_room(map, "9", Vector3i(1, 2, 0), "ROAD", {"north": "2"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {
		"20": {"at": [-0.125, 0, 0], "size": {"cells": [0.75, 1]}},
		"21": {"at": [0.625, 0, 0], "size": {"cells": [0.75, 1]}},
		"22": {"at": [1.375, 0, 0], "size": {"cells": [0.75, 1]}},
		"2": {"at": [0.75, 4.25, 0], "size": {"cells": [0.5, 0.5]}},
	})
	# Land that differs from cell to cell, well above the sea.
	LayoutLand.set_land(layout, func(x: int, y: int) -> float: return 3.0 + 0.3 * x + 0.17 * y + (0.2 if (x + y) % 2 == 0 else 0.0))
	check(layout.has_land() and not is_equal_approx(layout.ground.room_floor("20"), layout.ground.room_floor("21")),
		"The row's first two rooms stand in different cells at different heights: %.3f, %.3f" % [layout.ground.room_floor("20"), layout.ground.room_floor("21")])
	# CUT (step 2b): "rooms sharing a side stand their ground at one height all along it", sampled with the floor plus the
	# relief (the solver's controls_by_point() joined the rooms' controls into one height per point of a shared side). The
	# world is the grid's now: a room not of a whole cell (these are 0.75 wide) has no relief (MapElevation.controls() is
	# empty on storey 0) and stands flat at the land of its middle (floor_of()), so two such rooms on sloping land differ
	# along their side by the slope. Whole cells have the grid itself (TerrainFacts.grid_floor()), one function for both.
	# The land along a side: the room of one cell on the southern half of its east side only, the small room on the
	# side its road leaves by south with nobody across.
	var views: Dictionary = {}
	for id: String in ["1", "2", "21", "22"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var whole: ShaderMaterial = floor_material(views["1"])
	var small: ShaderMaterial = floor_material(views["2"])
	check(whole != null and small != null, "Both rooms of the user's case lay a floor")
	if whole != null and small != null:
		var spans: Array = whole.get_shader_parameter("land_spans")
		var sides: Vector4 = whole.get_shader_parameter("land_sides")
		check(sides.z > 0.5 and spans.size() == 4 and is_equal_approx((spans[2] as Vector4).x, 0.0) and (spans[2] as Vector4).y > 8.0
			and (spans[2] as Vector4).z >= (spans[2] as Vector4).w,
			"The room of one cell gives way to the land on the southern half of its east side only (and round its north-east corner, the land past it on the diagonal): %s %s" % [sides, spans])
		var small_sides: Vector4 = small.get_shader_parameter("land_sides")
		var roads: Vector4 = small.get_shader_parameter("road_widths")
		check(roads.w > 0.0 and small_sides.w > 0.5,
			"The small room's road leaves south with nobody across, and that side gives way to the land: roads %s, sides %s" % [roads, small_sides])
		print("Floors smoke: the room of one cell's land sides %s, east %s; the small room's %s" % [sides, spans[2] if spans.size() == 4 else null, small_sides])
	# Two rooms of different grounds sharing a cell blend by each other's rectangles.
	var field: ShaderMaterial = floor_material(views["21"])
	var wood: ShaderMaterial = floor_material(views["22"])
	check(field != null and wood != null and int(field.get_shader_parameter("rect_count")) >= 2 and int(wood.get_shader_parameter("rect_count")) >= 2
		and bool(field.get_shader_parameter("cell_blend")) and bool(wood.get_shader_parameter("cell_blend")),
		"A field and a wood 0.75 wide sharing a cell blend by rectangles, each with the other among them")
	if field != null and wood != null and (views["22"] as Node).has_meta("ground_rects"):
		# The wood's rectangle as the field has it, moved to the wood's middle, is the wood's own.
		var theirs: Vector4 = rect_holding(field, ((views["22"] as Node).get_meta("ground_rects")["grounds"] as PackedColorArray)[0])
		var shift: float = (layout.rect_of("22").get_center().x - layout.rect_of("21").get_center().x) * Grid.SIZE
		var own: Vector4 = (wood.get_shader_parameter("ground_rects") as PackedVector4Array)[0]
		check(theirs.is_equal_approx(own + Vector4(shift, 0.0, shift, 0.0)),
			"The field and the wood see the wood's rectangle at one place: %s, %s moved by %.1f" % [theirs, own, shift])
	for view: Node in views.values():
		view.free()

## FIX.19: a river turning a corner, the land only on the diagonal. Room 41 is water with water across its west (40) and
## north (42) sides; nobody stands north-west of it, where the land is. Room 45 has water across its west (44) and north
## (46) sides and a room of water (47) past its north-west corner as well.
func river_corner() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "40", Vector3i(4, 1, 0), "WATER", {"east": "41"})
	LayoutOrder.add_room(map, "41", Vector3i(5, 1, 0), "WATER", {"west": "40", "north": "42"})
	LayoutOrder.add_room(map, "42", Vector3i(5, 2, 0), "WATER", {"south": "41"})
	LayoutOrder.add_room(map, "44", Vector3i(9, 1, 0), "WATER", {"east": "45"})
	LayoutOrder.add_room(map, "45", Vector3i(10, 1, 0), "WATER", {"west": "44", "north": "46"})
	LayoutOrder.add_room(map, "46", Vector3i(10, 2, 0), "WATER", {"south": "45", "west": "47"})
	LayoutOrder.add_room(map, "47", Vector3i(9, 2, 0), "WATER", {"east": "46"})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	LayoutLand.set_land(layout, func(x: int, y: int) -> float: return 3.0 + 0.2 * x + 0.1 * y)
	var views: Dictionary = {}
	for id: String in ["41", "45"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var turning: ShaderMaterial = floor_material(views["41"])
	var closed: ShaderMaterial = floor_material(views["45"])
	check(turning != null and closed != null, "Both rooms of the made-up river lay a floor")
	if turning != null and closed != null:
		var spans: Array = views["41"].land_spans_of(map, GroundEdges.TYPES["WATER"])
		# The north-west corner is the west side's north end, z = -8.
		var west: Array = spans[0]
		check(west.size() == 1 and is_equal_approx((west[0] as Vector2).x, -8.0) and is_equal_approx((west[0] as Vector2).y, -8.0)
			and (spans[1] as Array).is_empty() and (spans[2] as Array).size() > 0,
			"A river's corner with rooms of water across both sides and the land past it gives way round it: %s" % [spans])
		var sides: Vector4 = turning.get_shader_parameter("land_sides")
		check(sides.x > 0.5 and bool(turning.get_shader_parameter("land_spanned")),
			"The river's floor is told of the corner: land sides %s" % sides)
		var shut: Array = views["45"].land_spans_of(map, GroundEdges.TYPES["WATER"])
		check((shut[0] as Array).is_empty() and (shut[1] as Array).is_empty(),
			"A river's corner with a room past it as well keeps it: %s" % [shut])
		print("Floors smoke: the river's corner, spans %s; with a room past the corner %s" % [spans, shut])
	for view: Node in views.values():
		view.free()

## How high the ground stands at `point` (cells of the frame) in room `id`: its floor and its relief there.
static func ground_at(map: MapCatalogue, id: String, point: Vector2) -> float:
	var layout: MapLayout = map.layout
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var local := Vector2((point.x - centre.x) / rect.size.x * Grid.SIZE, -(point.y - centre.y) / rect.size.y * Grid.SIZE)
	return layout.ground.room_floor(id) + GroundHeight.room_relief_at(TerrainFacts.relief_of(map, id), local)

## The floor's material of a built room.
static func floor_material(view: MapRoomView) -> ShaderMaterial:
	for child: Node in RoomGroundFrame.ground_node(view).get_children():
		if str(child.name).begins_with("TerrainSurface") and child is MeshInstance3D:
			return (child as MeshInstance3D).material_override as ShaderMaterial
	return null

## The rectangle a floor blends by whose ground is `ground`, or zero.
static func rect_holding(material: ShaderMaterial, ground: Color) -> Vector4:
	var grounds: PackedColorArray = material.get_shader_parameter("rect_grounds")
	var rects: PackedVector4Array = material.get_shader_parameter("ground_rects")
	for k: int in range(1, int(material.get_shader_parameter("rect_count"))):
		if grounds[k].is_equal_approx(ground):
			return rects[k]
	return Vector4.ZERO
