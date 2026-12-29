# tier: fast
extends "res://tests/test_support.gd"

class CountingLayout:
	extends "res://src/shared/map/map_layout.gd"

	var asked: int = 0
	var decked: String = ""

	func _init(map: MapCatalogue) -> void:
		super(map)

	func ground_record(id: String) -> Dictionary:
		var record: Dictionary = super(id)
		if id != decked:
			return record
		var with_deck: Dictionary = record.duplicate()
		with_deck["dk"] = "3"
		return with_deck

	func taken_by(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> Array[String]:
		asked += 1
		return super(rect, frame, storey, except, lift)

var failed: bool = false
var window: MapWindow
var camera: Camera3D
var layout: CountingLayout

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func walls() -> void:
	window.wall_fade.update_walls(camera, Vector3.ZERO)

func asks_of(count: int) -> int:
	layout.asked = 0
	for k: int in range(count):
		walls()
	return layout.asked

func cut(id: String) -> bool:
	var view: MapRoomView = window.views.get(id)
	return view != null and window.wall_fade.cut_rooms.has(id) and bool(view.get_meta("storey_cut", false))

func settled_is_still(after: String) -> void:
	walls()
	walls()
	var asked: int = asks_of(5)
	check(asked == 0, "%s: a settled scene asks the layout nothing (%d asks in 5 frames)" % [after, asked])

func run() -> void:
	var map := MapCatalogue.new()
	layout = CountingLayout.new(map)
	map.layout = layout
	var overlay := MapOverlay.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(0, 0, 1))
	bake_made_up(map, overlay)
	check(map.layout == layout, "The counting layout is the map's")
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	camera = Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0.0, 40.0, 30.0)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	if window.views.has("3"):
		window.retire(window.views["3"])
		window.erase_view("3")
	await settle(60)
	var serial: int = window.views_serial
	layout.asked = 0
	for k: int in range(30):
		await process_frame
		walls()
	check(window.views_serial == serial, "A settled window that runs counts no change to its rooms (%d, then %d)" % [serial, window.views_serial])
	window.set_process(false)
	walls()
	check(window.views.has("1") and not cut("1"), "With nothing above, the lower room is whole")
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 30.0, 1.0)
	wall.mesh = box
	wall.material_override = Palette.shade(null, Color(0.4, 0.4, 0.4), 0.0)
	window.views["1"].add_child(wall)

	var upper: MapRoomView = window.make_view("3", window.active_frame)
	upper.visible = true
	window.show_view("3", upper)
	walls()
	check(cut("1"), "A room drawn above cuts the one below (%s)" % window.wall_fade.cut_rooms)
	settled_is_still("With a room above")

	upper.visible = false
	walls()
	check(not cut("1"), "The room above hidden, the one below is whole again")
	upper.visible = true
	walls()
	check(cut("1"), "Shown again, it cuts again")

	layout.asked = 0
	window.set_rung(window.views["1"], RoomRung.PROPS if window.views["1"].rung != RoomRung.PROPS else RoomRung.SHELL)
	walls()
	check(layout.asked > 0 and cut("1"), "A room built at another rung is cut again")
	settled_is_still("After another rung")

	var low: MapRoomView = window.views["1"]
	var cut_y: float = window.wall_fade.cut_rooms["1"]
	check(WallFade.is_cut_applied(wall, cut_y), "The room's wall is cut at the floor above (%.2f)" % cut_y)
	layout.asked = 0
	window.wall_fade.fade_again()
	walls()
	check(layout.asked == 0 and WallFade.is_cut_applied(wall, cut_y), "The walls faded again, a cut that stands is left alone (%d asks)" % layout.asked)
	var late := side_piece(low, low)
	low.fade_with_side(0, late)
	cut_after_a_late_piece(low, wall, late, cut_y, "beside a wall")
	var holder := Node3D.new()
	low.add_child(holder)
	var hatch := WayObject.new()
	hatch.row = {"faces": {"a": {"dir": "up"}}}
	holder.add_child(hatch)
	var lid := Node3D.new()
	hatch.add_child(lid)
	var board := side_piece(low, lid)
	hatch.fade_with_side(lid)
	cut_after_a_late_piece(low, wall, board, cut_y, "in a way up")
	holder.free()
	replaced_props(low, cut_y)

	layout.decked = "2"
	walls()
	check(window.wall_fade.over_rooms.is_empty(), "No deck over the body's room")
	window.current = "2"
	walls()
	check(window.wall_fade.over_rooms.has("3") and bool(upper.get_meta("deck_faded", false)), "The body under a deck, the deck is seen through")
	upper.set_meta("deck_faded", false)
	WallFade.fade_all(upper, false)
	walls()
	check(bool(upper.get_meta("deck_faded", false)), "A deck made solid again is seen through again")
	window.current = "1"
	walls()
	check(window.wall_fade.over_rooms.is_empty() and not bool(upper.get_meta("deck_faded", false)), "The body out from under it, the deck is solid")
	settled_is_still("After the body moved")

	layout.asked = 0
	layout.version += 1
	walls()
	check(layout.asked > 0, "Another layout version works the cuts out again")
	settled_is_still("After another layout version")

	layout.asked = 0
	layout.places.version += 1
	walls()
	check(layout.asked > 0, "Rooms placed again work the cuts out again")
	settled_is_still("After the rooms were placed again")

	window.erase_view("3")
	window.retire(upper)
	walls()
	check(not cut("1") and not bool(window.views["1"].get_meta("storey_cut", false)), "The room above gone, the one below is whole")
	settled_is_still("With nothing above")
	frame_put_away(wall)
	print("Wall idle smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func side_piece(room: MapRoomView, parent: Node3D) -> MeshInstance3D:
	var piece := room.box(parent, Vector3.ZERO, Vector3(1.0, 30.0, 1.0), Palette.shade(null, Color(0.3, 0.5, 0.3), 0.0))
	piece.global_position = room.global_position + room.normals[0] * Grid.SIZE * 0.5
	return piece

func cut_after_a_late_piece(low: MapRoomView, wall: MeshInstance3D, late: MeshInstance3D, cut_y: float, said: String) -> void:
	PieceSurfaces.clear_storey_cut(wall)
	check(low.fade_pass < 0, "A late piece %s is told to its room" % said)
	layout.asked = 0
	walls()
	check(low.fade_pass >= 0 and layout.asked > 0, "A room that got a late piece %s has its cut worked out again" % said)
	check(cut("1") and WallFade.is_cut_applied(wall, cut_y) and WallFade.is_cut_applied(late, cut_y), "and is cut again with the piece %s" % said)
	settled_is_still("After a late piece %s" % said)

func fade_first_side(room: MapRoomView) -> void:
	var out: Vector3 = room.global_basis.orthonormalized() * room.normals[0]
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.position = room.global_position + out * 20.0 + Vector3.UP * 2.0
	eye.look_at(room.global_position + Vector3.UP)
	room.transparent_walls = true
	room.update_wall_visibility(eye, room.global_position)
	eye.free()

func hedge_let_go(room: MapRoomView, hedge: MeshInstance3D, wall: MeshInstance3D, said: String) -> void:
	for piece: MeshInstance3D in [hedge, wall]:
		check(not piece.has_meta(PieceSurfaces.SIDE) and piece.material_override == Chamber.opaque_of(piece), "%s, a faded side asks for nothing" % said)
	check(not room.any_wall_faded(), "%s, no side of the room is marked faded" % said)

func frame_put_away(wall: MeshInstance3D) -> void:
	var beside: MapRoomView = window.views.get("2")
	check(beside != null and not beside.wall_groups.is_empty(), "The room beside is drawn with its sides")
	if beside == null or beside.wall_groups.is_empty():
		return
	var hedge := side_piece(beside, window)
	var side_wall := side_piece(beside, beside.wall_groups[0])
	beside.fade_with_side(0, hedge)
	fade_first_side(beside)
	check(hedge.has_meta(PieceSurfaces.SIDE) and side_wall.has_meta(PieceSurfaces.SIDE), "A side in the way fades with the hedge on it")
	beside.fade_with_side(0, side_piece(beside, window))
	window.resting_pool.put_to_rest(beside)
	hedge_let_go(beside, hedge, side_wall, "Put to rest just after a late piece")
	beside.visible = true
	var own: Material = wall.material_override
	var below: MapRoomView = window.views["1"]
	var upper: MapRoomView = window.make_view("3", window.active_frame)
	upper.visible = true
	window.show_view("3", upper)
	walls()
	check(cut("1") and wall.material_override != own, "A room above again cuts the one below")
	fade_first_side(beside)
	check(hedge.has_meta(PieceSurfaces.SIDE) and side_wall.has_meta(PieceSurfaces.SIDE), "Looked at again, the side fades again")
	window.hide_frame()
	hedge_let_go(beside, hedge, side_wall, "The frame put away")
	check(not bool(below.get_meta("storey_cut", false)) and wall.material_override == own, "The frame put away, its cut rooms are whole")

func replaced_props(low: MapRoomView, cut_y: float) -> void:
	var props := low.get_node_or_null("Props") as Node3D
	var made: bool = props == null
	if made:
		props = Node3D.new()
		props.name = "Props"
		low.add_child(props)
	var holder := Node3D.new()
	props.add_child(holder)
	var stand_in: MeshInstance3D = prop_piece(holder, low, 1.0)
	window.wall_fade.props_replaced(low)
	walls()
	check(not holder in WindowRoofs.shells_of(low) and not stand_in.has_meta(PieceSurfaces.SHELL), "A small stand-in is no shell round the room")
	stand_in.free()
	var tall: MeshInstance3D = prop_piece(holder, low, 60.0)
	window.wall_fade.props_replaced(low)
	walls()
	check(holder in WindowRoofs.shells_of(low) and tall.has_meta(PieceSurfaces.SHELL), "Its tall model is opened round the body without another step")
	check(WallFade.is_cut_applied(tall, cut_y), "and is cut at the floor above, as the room is")
	tall.free()
	var again: MeshInstance3D = prop_piece(holder, low, 50.0)
	window.wall_fade.props_replaced(low)
	walls()
	var box: AABB = holder.get_meta("shell_box")
	check(again.has_meta(PieceSurfaces.SHELL) and is_equal_approx(box.size.y, (again.global_transform * again.get_aabb()).size.y),
		"An opened shell that is replaced stays open, its box the new model's")
	again.free()
	prop_piece(holder, low, 1.0)
	window.wall_fade.props_replaced(low)
	walls()
	check(not holder in window.roofing.hidden_shells, "A shell replaced by a small model is one no longer")
	holder.free()
	mountain_arrives(props, low)
	low.remove_meta(WindowRoofs.SHELLS)
	if made:
		props.free()
	settled_is_still("After the props were replaced")

func mountain_arrives(props: Node3D, low: MapRoomView) -> void:
	var holder := Node3D.new()
	props.add_child(holder)
	var children: Array[int] = [prop_piece(holder, low, 1.0).get_instance_id()]
	window.wall_fade.props_replaced(low)
	walls()
	check(not holder in WindowRoofs.shells_of(low), "A mountain's stand-in is no shell")
	check(MapProps.redress(low, holder.get_instance_id(), children, PropNames.kind_row("statue"), "bm_barazinbar", {"position": Vector3.ZERO, "yaw": 0.0}, 1.0),
		"The mountain is dressed when its model arrives")
	window.wall_fade.props_replaced(low)
	walls()
	var meshes: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	check(holder in WindowRoofs.shells_of(low) and not meshes.is_empty() and meshes.all(func(mesh: Node) -> bool: return mesh.has_meta(PieceSurfaces.SHELL)),
		"and is opened round the body without another step")
	for child: Node in holder.get_children():
		child.free()
	window.wall_fade.props_replaced(low)
	walls()
	holder.free()

func prop_piece(holder: Node3D, low: MapRoomView, height: float) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(12.0, height, 12.0)
	piece.mesh = shape
	piece.material_override = Palette.shade(null, Color(0.4, 0.4, 0.4), 0.0)
	holder.add_child(piece)
	piece.global_position = low.global_position + Vector3.UP * height * 0.4
	return piece
