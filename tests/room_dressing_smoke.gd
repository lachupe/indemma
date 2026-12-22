# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ROOMS: Dictionary = {"1": "FIELD", "2": "FOREST", "3": "FOREST", "4": "HILLS", "5": "BRUSH", "6": "FOREST"}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var field: DrawnBatch.Field = DrawnBatch.field(self)
	var map := MapCatalogue.new()
	var x: int = 0
	for id: String in ROOMS:
		LayoutOrder.add_room(map, id, Vector3i(x, 0, 0), ROOMS[id])
		x += 2
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the fixture has baked edges and ways")
	var before: int = field.living
	for id: String in ROOMS:
		walk_in(map, overlay, id).free()
	check_eq(field.living, before, "a freed room leaves nothing in the renderer")
	var held: Array[MapRoomView] = []
	var drawn: int = 0
	for id: String in ROOMS:
		var view: MapRoomView = walk_in(map, overlay, id)
		held.append(view)
		drawn += drawn_without_nodes(map, overlay, view)
	check(drawn > 0, "the rooms have dressing in the renderer: %d parts" % drawn)
	var once: int = field.handed
	for view: MapRoomView in held:
		view.visible = false
		root.remove_child(view)
		root.add_child(view)
		view.visible = true
	check_eq(field.handed, once, "a room hidden, put away and shown again uploads nothing")
	var holder := Node3D.new()
	hidden_with_its_holder(held[1], holder)
	await process_frame
	moved_with_its_holder(held[1], holder)
	a_prop_clears_the_drawn_rows(held[1])
	for view: MapRoomView in held:
		view.free()
	check_eq(field.living, before, "nothing is left when the rooms are gone")
	end_test(1 if failed else 0)

func walk_in(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	return view

func drawn_without_nodes(map: MapCatalogue, overlay: MapOverlay, view: MapRoomView) -> int:
	var drawn: int = 0
	for batch: DrawnBatch in view.dressing.batches:
		drawn += int(batch.in_renderer())
		check(view.get_node_or_null(NodePath(batch.label)) == null, "%s %s: no node draws it" % [view.id, batch.label])
		check(batch.mesh != null and is_same(batch.mesh, mesh_again(map, overlay, view.id, batch.label)), "%s %s: the room built again makes no mesh" % [view.id, batch.label])
	return drawn

func mesh_again(map: MapCatalogue, overlay: MapOverlay, id: String, label: String) -> Mesh:
	var view: MapRoomView = walk_in(map, overlay, id)
	var batch: DrawnBatch = view.dressing.named(label)
	var mesh: Mesh = batch.mesh if batch != null else null
	view.free()
	return mesh

func hidden_with_its_holder(view: MapRoomView, holder: Node3D) -> void:
	root.add_child(holder)
	root.remove_child(view)
	holder.visible = false
	holder.add_child(view)
	for batch: DrawnBatch in view.dressing.batches:
		check(not batch.visible, "%s: put under something hidden, it is hidden" % batch.label)
	holder.visible = true
	holder.position = Vector3(40.0, 2.0, -8.0)

func moved_with_its_holder(view: MapRoomView, holder: Node3D) -> void:
	for batch: DrawnBatch in view.dressing.batches:
		check(batch.visible, "%s: shown with what holds the room" % batch.label)
		check_eq(batch.placed, view.global_transform, "%s: moved with what holds the room" % batch.label)
	holder.visible = false
	for batch: DrawnBatch in view.dressing.batches:
		check(not batch.visible, "%s: hidden with what holds the room" % batch.label)
	holder.remove_child(view)
	root.add_child(view)
	holder.free()

func a_prop_clears_the_drawn_rows(view: MapRoomView) -> void:
	PropSlots.clear_scatter(view, [Vector3(0.0, 0.0, 40.0)])
	var left: int = 0
	for batch: DrawnBatch in view.dressing.batches:
		for pose: Transform3D in batch.poses():
			left += int(pose.basis.get_scale().x > 0.001)
	check_eq(left, 0, "what a prop clears is gone from the drawn rows")
