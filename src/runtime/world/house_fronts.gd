class_name HouseFronts
extends RefCounted

const HOLDER := "HouseFronts"
const WAYS: StringName = &"house_front_ways"

static func follow(window: MapWindow, roof: MapRoof) -> void:
	var catalogue := window.catalogue
	var holder := roof.get_node_or_null(HOLDER) as Node3D
	if holder == null and not catalogue.discovering():
		return
	for room: String in roof.rooms:
		var front := front_of(holder, room)
		if window.views.has(room) or not BuildingIndex.outside_stands(catalogue, room):
			let_go(front)
			continue
		if catalogue.drawn(room):
			continue
		var ways := ways_shown(catalogue, room)
		if front != null and front.get_meta(WAYS) == ways:
			continue
		let_go(front)
		if ways.is_empty():
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = HOLDER
			roof.add_child(holder)
		stand(window, holder, room, ways)

static func front_of(holder: Node3D, room: String) -> MapRoomView:
	if holder == null:
		return null
	for child: Node in holder.get_children():
		var front := child as MapRoomView
		if front != null and front.id == room and not front.is_queued_for_deletion():
			return front
	return null

static func let_go(front: MapRoomView) -> void:
	if front != null:
		front.get_parent().remove_child(front)
		front.queue_free()

static func ways_shown(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var ways := PackedStringArray()
	var house := TypedRead.text(BuildingIndex.resolved(catalogue, "owners"), room)
	var plan := TypedRead.dict(BuildingIndex.resolved(catalogue, "crowns"), house)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var key := str(pair[0])
		var face := str(pair[1])
		var row := TypedRead.dict(WayRecords.sides(catalogue), key)
		var side := Grid.SIDES.find(TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), face), "dir"))
		if side < 0 or BuildingIndex.room_beyond(plan, room, side) or catalogue.side_concealed(row) or not WayObject.seats(row).has(face):
			continue
		ways.append(key + " " + face)
	return ways

static func stand(window: MapWindow, holder: Node3D, room: String, ways: PackedStringArray) -> void:
	var front := MapRoomView.new()
	front.set_meta(WAYS, ways)
	holder.add_child(front)
	var layout := window.catalogue.layout
	front.miniature = layout.realised(room)
	front.global_transform = window.global_transform * RectIndex.room_transform(layout, room, layout.frame_of(room), window.origin)
	front.build_front(window.catalogue, window.overlay, room, window.buildings, ways)
	KitLoad.when_in(ModelMeshes.under(front, false), HouseFronts.stand_again.bind(window.get_instance_id(), front.get_instance_id()))

static func stand_again(window_id: int, front_id: int) -> void:
	var window := instance_from_id(window_id) as MapWindow
	var front := instance_from_id(front_id) as MapRoomView
	if window == null or front == null or not front.is_inside_tree() or front.is_queued_for_deletion():
		return
	var holder := front.get_parent() as Node3D
	var ways: PackedStringArray = front.get_meta(WAYS)
	let_go(front)
	stand(window, holder, front.id, ways)

static func follow_fade(window: MapWindow, roofs: Array) -> void:
	if not window.catalogue.discovering():
		return
	for roof: MapRoof in roofs:
		var holder := roof.get_node_or_null(HOLDER) as Node3D
		if holder != null:
			holder.visible = not roof.faded
