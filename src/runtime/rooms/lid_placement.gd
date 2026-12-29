class_name LidPlacement
extends RefCounted

const UNSTRETCHED: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)

static func of_house(catalogue: MapCatalogue, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	var anchor := TypedRead.text(cluster, "anchor")
	var tower := TypedRead.dict(BuildingIndex.tower_bodies(), anchor)
	if BuildingIndex.resolved(catalogue, "crowns").has(anchor) or not TypedRead.arr(tower, "placements").is_empty():
		return planned_transform(catalogue.layout, cluster, active, from)
	return lid_transform(catalogue.layout, cluster, active, from)

static func planned_transform(layout: MapLayout, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	var anchor := TypedRead.text(cluster, "anchor")
	var rooms := TypedRead.arr(cluster, "rooms")
	var cell: Vector3i = TypedRead.arr(cluster, "cells")[maxi(rooms.find(anchor), 0)]
	var moved := layout.centre_of(anchor) - Vector2(cell.x, cell.y)
	var placed := Transform3D(Basis.IDENTITY, RectIndex.cell_origin(layout, anchor, cell, active, from) + Vector3(moved.x, 0.0, -moved.y) * Grid.SIZE)
	if layout.frame_of(anchor) != active:
		return placed
	return Placement.building_base(layout, rooms, placed, walls_floor(layout, cluster))

static func lid_transform(layout: MapLayout, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	var anchor: String = str(cluster["anchor"])
	var cells: Array = cluster["cells"]
	var at: int = maxi((cluster["rooms"] as Array).find(anchor), 0)
	var anchor_cell: Vector3i = cells[at]
	var placed := Transform3D(Basis.IDENTITY, RectIndex.cell_origin(layout, anchor, anchor_cell, active, from))
	if layout.frame_of(anchor) != active:
		return placed
	placed = Placement.building_base(layout, cluster["rooms"], placed, walls_floor(layout, cluster))
	if not MapRoof.named_model_of(cluster).is_empty():
		if layout.realised(anchor):
			var source := RectIndex.authored_rect(layout, anchor)
			var target := layout.rect_of(anchor)
			for member: Variant in cluster["rooms"]:
				source = source.merge(RectIndex.authored_rect(layout, str(member)))
				target = target.merge(layout.rect_of(str(member)))
			var ratios := target.size / source.size
			var uniform := minf(ratios.x, ratios.y)
			var pivot := Vector2(anchor_cell.x, anchor_cell.y)
			var delta := target.get_center() - pivot - (source.get_center() - pivot) * uniform
			placed.origin += Vector3(delta.x, 0.0, -delta.y) * Grid.SIZE
			placed.basis = Basis.from_scale(Vector3.ONE * uniform)
		return placed
	var tall: float = 0.0
	for room: Variant in cluster["rooms"]:
		tall = maxf(tall, layout.scale_of(str(room)))
	if tall > 0.0 and tall < 1.0:
		placed.basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
	var over := drawn_over(layout, cluster["rooms"], cells, anchor_cell)
	if over == UNSTRETCHED:
		return placed
	placed.origin += Vector3(over.position.x * Grid.SIZE, 0.0, -over.position.y * Grid.SIZE)
	placed.basis = Basis.from_scale(Vector3(over.size.x, placed.basis.get_scale().y, over.size.y))
	return placed

static func drawn_over(layout: MapLayout, rooms: Array, cells: Array, anchor_cell: Vector3i) -> Rect2:
	var boxed := Rect2()
	var drawn := Rect2()
	for i: int in range(cells.size()):
		var cell: Vector3i = cells[i]
		var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
		var room: Rect2 = layout.rect_of(str(rooms[i]))
		boxed = square if i == 0 else boxed.merge(square)
		drawn = room if i == 0 else drawn.merge(room)
	if not drawn.has_area() or (absf(drawn.position.x - boxed.position.x) < MapLayout.RECT_EPSILON
			and absf(drawn.position.y - boxed.position.y) < MapLayout.RECT_EPSILON
			and absf(drawn.end.x - boxed.end.x) < MapLayout.RECT_EPSILON and absf(drawn.end.y - boxed.end.y) < MapLayout.RECT_EPSILON):
		return UNSTRETCHED
	var stretch := Vector2(drawn.size.x / boxed.size.x, drawn.size.y / boxed.size.y)
	var middle := Vector2(anchor_cell.x, anchor_cell.y)
	return Rect2(drawn.position + (middle - boxed.position) * stretch - middle, stretch)

## The highest floor a building's rooms on their ground (base_rooms()) on the world's ground storey stand on (GroundHeight.room_floor(): where each room is built, and its
## walls with it); NAN without the land or off that storey. Not the highest ground over their rectangle: the land rising at one corner of
## A Shack 108324 put its lid 0.53 over the floor its walls stand on, floating 1.13 over them (FIX.399; the walls only lift a lid).
static func walls_floor(layout: MapLayout, cluster: Dictionary) -> float:
	if layout.ground == null or not layout.ground.has_land():
		return NAN
	var anchor: String = str(cluster["anchor"])
	if layout.frame_of(anchor) != MapLayout.WORLD or layout.storey_of(anchor) != 0:
		return NAN
	var highest: float = -INF
	for room: String in base_rooms(layout, cluster["rooms"]):
		highest = maxf(highest, layout.ground.room_floor(room))
	return highest if highest > -INF else NAN

## The rooms of a building its base stands on (walls_floor()): those on their ground (MapLayout.on_its_ground()), never a loft lifted
## over it or a cellar dug under it, which stand off the base, their walls lifting the lid (MapRoof.fit()); all of them where none is
## (FIX.703 review: a miniature's model house with a loft, 96169 +2.3, took the loft's floor for its base).
static func base_rooms(layout: MapLayout, rooms: Array) -> Array[String]:
	var on: Array[String] = []
	var every: Array[String] = []
	for room: Variant in rooms:
		every.append(str(room))
		if layout.on_its_ground(str(room)):
			on.append(str(room))
	return on if not on.is_empty() else every
