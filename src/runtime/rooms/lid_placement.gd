class_name LidPlacement
extends RefCounted
const LapSpy_lid_placement = preload("res://tools/lap_spy.gd")

const UNSTRETCHED: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)

static func of_house(catalogue: MapCatalogue, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	LapSpy_lid_placement.lap("lid_placement:7")
	var anchor := TypedRead.text(cluster, "anchor")
	LapSpy_lid_placement.lap("lid_placement:8")
	var tower := TypedRead.dict(BuildingIndex.tower_bodies(), anchor)
	LapSpy_lid_placement.lap("lid_placement:9")
	if BuildingIndex.resolved(catalogue, "crowns").has(anchor) or not TypedRead.arr(tower, "placements").is_empty():
		LapSpy_lid_placement.lap("lid_placement:10")
		return planned_transform(catalogue.layout, cluster, active, from)
	LapSpy_lid_placement.lap("lid_placement:11")
	return lid_transform(catalogue.layout, cluster, active, from)

static func planned_transform(layout: MapLayout, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	LapSpy_lid_placement.lap("lid_placement:14")
	var anchor := TypedRead.text(cluster, "anchor")
	LapSpy_lid_placement.lap("lid_placement:15")
	var rooms := TypedRead.arr(cluster, "rooms")
	LapSpy_lid_placement.lap("lid_placement:16")
	var cell: Vector3i = TypedRead.arr(cluster, "cells")[maxi(rooms.find(anchor), 0)]
	LapSpy_lid_placement.lap("lid_placement:17")
	var moved := layout.centre_of(anchor) - Vector2(cell.x, cell.y)
	LapSpy_lid_placement.lap("lid_placement:18")
	var placed := Transform3D(Basis.IDENTITY, RectIndex.cell_origin(layout, anchor, cell, active, from) + Vector3(moved.x, 0.0, -moved.y) * Grid.SIZE)
	LapSpy_lid_placement.lap("lid_placement:19")
	if layout.frame_of(anchor) != active:
		LapSpy_lid_placement.lap("lid_placement:20")
		return placed
	LapSpy_lid_placement.lap("lid_placement:21")
	return Placement.building_base(layout, rooms, placed, walls_floor(layout, cluster))

static func lid_transform(layout: MapLayout, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	LapSpy_lid_placement.lap("lid_placement:24")
	var anchor: String = str(cluster["anchor"])
	LapSpy_lid_placement.lap("lid_placement:25")
	var cells: Array = cluster["cells"]
	LapSpy_lid_placement.lap("lid_placement:26")
	var at: int = maxi((cluster["rooms"] as Array).find(anchor), 0)
	LapSpy_lid_placement.lap("lid_placement:27")
	var anchor_cell: Vector3i = cells[at]
	LapSpy_lid_placement.lap("lid_placement:28")
	var placed := Transform3D(Basis.IDENTITY, RectIndex.cell_origin(layout, anchor, anchor_cell, active, from))
	LapSpy_lid_placement.lap("lid_placement:29")
	if layout.frame_of(anchor) != active:
		LapSpy_lid_placement.lap("lid_placement:30")
		return placed
	LapSpy_lid_placement.lap("lid_placement:31")
	placed = Placement.building_base(layout, cluster["rooms"], placed, walls_floor(layout, cluster))
	LapSpy_lid_placement.lap("lid_placement:32")
	if not MapRoof.named_model_of(cluster).is_empty():
		LapSpy_lid_placement.lap("lid_placement:33")
		if layout.realised(anchor):
			LapSpy_lid_placement.lap("lid_placement:34")
			var source := RectIndex.authored_rect(layout, anchor)
			LapSpy_lid_placement.lap("lid_placement:35")
			var target := layout.rect_of(anchor)
			LapSpy_lid_placement.lap("lid_placement:36")
			for member: Variant in cluster["rooms"]:
				LapSpy_lid_placement.lap("lid_placement:37")
				source = source.merge(RectIndex.authored_rect(layout, str(member)))
				LapSpy_lid_placement.lap("lid_placement:38")
				target = target.merge(layout.rect_of(str(member)))
			LapSpy_lid_placement.lap("lid_placement:39")
			var ratios := target.size / source.size
			LapSpy_lid_placement.lap("lid_placement:40")
			var uniform := minf(ratios.x, ratios.y)
			LapSpy_lid_placement.lap("lid_placement:41")
			var pivot := Vector2(anchor_cell.x, anchor_cell.y)
			LapSpy_lid_placement.lap("lid_placement:42")
			var delta := target.get_center() - pivot - (source.get_center() - pivot) * uniform
			LapSpy_lid_placement.lap("lid_placement:43")
			placed.origin += Vector3(delta.x, 0.0, -delta.y) * Grid.SIZE
			LapSpy_lid_placement.lap("lid_placement:44")
			placed.basis = Basis.from_scale(Vector3.ONE * uniform)
		LapSpy_lid_placement.lap("lid_placement:45")
		return placed
	LapSpy_lid_placement.lap("lid_placement:46")
	var tall: float = 0.0
	LapSpy_lid_placement.lap("lid_placement:47")
	for room: Variant in cluster["rooms"]:
		LapSpy_lid_placement.lap("lid_placement:48")
		tall = maxf(tall, layout.scale_of(str(room)))
	LapSpy_lid_placement.lap("lid_placement:49")
	if tall > 0.0 and tall < 1.0:
		LapSpy_lid_placement.lap("lid_placement:50")
		placed.basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
	LapSpy_lid_placement.lap("lid_placement:51")
	var over := drawn_over(layout, cluster["rooms"], cells, anchor_cell)
	LapSpy_lid_placement.lap("lid_placement:52")
	if over == UNSTRETCHED:
		LapSpy_lid_placement.lap("lid_placement:53")
		return placed
	LapSpy_lid_placement.lap("lid_placement:54")
	placed.origin += Vector3(over.position.x * Grid.SIZE, 0.0, -over.position.y * Grid.SIZE)
	LapSpy_lid_placement.lap("lid_placement:55")
	placed.basis = Basis.from_scale(Vector3(over.size.x, placed.basis.get_scale().y, over.size.y))
	LapSpy_lid_placement.lap("lid_placement:56")
	return placed

static func drawn_over(layout: MapLayout, rooms: Array, cells: Array, anchor_cell: Vector3i) -> Rect2:
	LapSpy_lid_placement.lap("lid_placement:59")
	var boxed := Rect2()
	LapSpy_lid_placement.lap("lid_placement:60")
	var drawn := Rect2()
	LapSpy_lid_placement.lap("lid_placement:61")
	for i: int in range(cells.size()):
		LapSpy_lid_placement.lap("lid_placement:62")
		var cell: Vector3i = cells[i]
		LapSpy_lid_placement.lap("lid_placement:63")
		var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
		LapSpy_lid_placement.lap("lid_placement:64")
		var room: Rect2 = layout.rect_of(str(rooms[i]))
		LapSpy_lid_placement.lap("lid_placement:65")
		boxed = square if i == 0 else boxed.merge(square)
		LapSpy_lid_placement.lap("lid_placement:66")
		drawn = room if i == 0 else drawn.merge(room)
	LapSpy_lid_placement.lap("lid_placement:67")
	if not drawn.has_area() or (absf(drawn.position.x - boxed.position.x) < MapLayout.RECT_EPSILON
			and absf(drawn.position.y - boxed.position.y) < MapLayout.RECT_EPSILON
			and absf(drawn.end.x - boxed.end.x) < MapLayout.RECT_EPSILON and absf(drawn.end.y - boxed.end.y) < MapLayout.RECT_EPSILON):
		LapSpy_lid_placement.lap("lid_placement:70")
		return UNSTRETCHED
	LapSpy_lid_placement.lap("lid_placement:71")
	var stretch := Vector2(drawn.size.x / boxed.size.x, drawn.size.y / boxed.size.y)
	LapSpy_lid_placement.lap("lid_placement:72")
	var middle := Vector2(anchor_cell.x, anchor_cell.y)
	LapSpy_lid_placement.lap("lid_placement:73")
	return Rect2(drawn.position + (middle - boxed.position) * stretch - middle, stretch)

## The highest floor a building's rooms on their ground (base_rooms()) on the world's ground storey stand on (GroundHeight.room_floor(): where each room is built, and its
## walls with it); NAN without the land or off that storey. Not the highest ground over their rectangle: the land rising at one corner of
## A Shack 108324 put its lid 0.53 over the floor its walls stand on, floating 1.13 over them (FIX.399; the walls only lift a lid).
static func walls_floor(layout: MapLayout, cluster: Dictionary) -> float:
	LapSpy_lid_placement.lap("lid_placement:79")
	if layout.ground == null or not layout.ground.has_land():
		LapSpy_lid_placement.lap("lid_placement:80")
		return NAN
	LapSpy_lid_placement.lap("lid_placement:81")
	var anchor: String = str(cluster["anchor"])
	LapSpy_lid_placement.lap("lid_placement:82")
	if layout.frame_of(anchor) != MapLayout.WORLD or layout.storey_of(anchor) != 0:
		LapSpy_lid_placement.lap("lid_placement:83")
		return NAN
	LapSpy_lid_placement.lap("lid_placement:84")
	var highest: float = -INF
	LapSpy_lid_placement.lap("lid_placement:85")
	for room: String in base_rooms(layout, cluster["rooms"]):
		LapSpy_lid_placement.lap("lid_placement:86")
		highest = maxf(highest, layout.ground.room_floor(room))
	LapSpy_lid_placement.lap("lid_placement:87")
	return highest if highest > -INF else NAN

## The rooms of a building its base stands on (walls_floor()): those on their ground (MapLayout.on_its_ground()), never a loft lifted
## over it or a cellar dug under it, which stand off the base, their walls lifting the lid (MapRoof.fit()); all of them where none is
## (FIX.703 review: a miniature's model house with a loft, 96169 +2.3, took the loft's floor for its base).
static func base_rooms(layout: MapLayout, rooms: Array) -> Array[String]:
	LapSpy_lid_placement.lap("lid_placement:93")
	var on: Array[String] = []
	LapSpy_lid_placement.lap("lid_placement:94")
	var every: Array[String] = []
	LapSpy_lid_placement.lap("lid_placement:95")
	for room: Variant in rooms:
		LapSpy_lid_placement.lap("lid_placement:96")
		every.append(str(room))
		LapSpy_lid_placement.lap("lid_placement:97")
		if layout.on_its_ground(str(room)):
			LapSpy_lid_placement.lap("lid_placement:98")
			on.append(str(room))
	LapSpy_lid_placement.lap("lid_placement:99")
	return on if not on.is_empty() else every
