# tier: fast
extends "res://tests/test_support.gd"

var window: MapWindow
var camera: Camera3D
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func add_room(id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func run() -> void:
	map = MapCatalogue.new()
	map.layout = MapLayout.new(map)
	var overlay := MapOverlay.new()
	add_room("1", Vector3i(0, 0, 0))
	add_room("2", Vector3i(1, 0, 0))
	add_room("3", Vector3i(0, 0, 1))
	bake_made_up(map, overlay)
	BakedFixture.room_rows(map, {"1": {"indoor": true}, "3": {"indoor": true}})
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.set_process(false)
	camera = Camera3D.new()
	root.add_child(camera)
	camera.current = true
	which_rooms()
	await storeys()
	outdoor_kit_wall()
	shared_piece(false)
	shared_piece(true)
	through_fade_walls()
	tower_shell()
	print("Own building smoke: done")
	end_test()

func stand_in(id: String) -> Dictionary[String, float]:
	window.current = id
	return window.roofing.own_building()

func lid(rooms: Array[String], keeps: bool) -> MapRoof:
	var roof := MapRoof.new()
	root.add_child(roof)
	roof.rooms = rooms
	roof.keeps_inside = keeps
	window.roofing.roofs["made"] = roof
	window.roofing.lids_changed()
	return roof

func unroof(roof: MapRoof) -> void:
	window.roofing.roofs.erase("made")
	window.roofing.lids_changed()
	roof.free()

func which_rooms() -> void:
	check(stand_in("2").is_empty(), "Outdoors there is no own building")
	check_eq(stand_in("1").keys(), ["1"], "An indoor room without a lid is its own building")
	var smial: MapRoof = lid(["1"], true)
	check(stand_in("1").is_empty(), "A lid that keeps its walls drawn gives no own building")
	unroof(smial)
	window.regime = ViewRegime.EYES
	check(stand_in("1").is_empty(), "In first person there is no own building")
	window.regime = ViewRegime.MAP

func draw_from(id: String) -> void:
	window.set_process(true)
	window.refresh(id)
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.set_process(false)

func storeys() -> void:
	await draw_from("3")
	check(window.view_of("1") != null and window.view_of("3") != null, "From upstairs both storeys are drawn")
	var roof: MapRoof = lid(["1", "3"], false)
	var below: float = window.view_of("1").global_position.y
	var above: float = window.view_of("3").global_position.y
	check(above > below, "Room 3 stands over room 1")
	var upstairs: Dictionary[String, float] = stand_in("3")
	check_eq([upstairs.get("1"), upstairs.get("3")], [above, above], "Upstairs, the edge of every wall of the building is over the upper floor")
	var downstairs: Dictionary[String, float] = stand_in("1")
	check_eq([downstairs.get("1"), downstairs.get("3")], [below, above], "Downstairs, no edge is below its own room's floor")
	unroof(roof)
	await draw_from("1")

func outdoor_kit_wall() -> void:
	var tile := Node3D.new()
	var holder := Node3D.new()
	holder.set_meta("rooms", PackedStringArray(["1", "2"]))
	holder.set_meta("plane_center", Vector3(-4.0, 0.0, 0.0))
	holder.set_meta("plane_span", [Vector3(-4.0, 0.0, -4.0), Vector3(-4.0, 0.0, 4.0)])
	holder.set_meta("plane_normal", Vector3.LEFT)
	var stone: ShaderMaterial = Palette.shade(null, Color(0.4, 0.4, 0.4), 1.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.material_override = stone
	mesh.set_meta("opaque_material", stone)
	mesh.position = Vector3(-4.0, 0.5, 0.0)
	holder.add_child(mesh)
	tile.add_child(holder)
	root.add_child(tile)
	look_west_of(Vector3.ZERO)
	var focus := Vector3(0.0, SightCone.FOCUS_OVER, 0.0)
	SideKitDraw.fade({0: tile}, camera, focus, true, {}, map.layout, {}, {}, {}, stand_in("2"))
	check(wears_lens(mesh.material_override) and not mesh.has_meta(PieceSurfaces.LOW_WALL),
		"From the street, a house's kit wall wears the lens and is not cut")
	tile.free()

func look_west_of(at: Vector3) -> void:
	camera.position = at + Vector3(-20.0, 8.0, 0.0)
	camera.look_at(at + Vector3.UP)

func shared_piece(second_first: bool) -> void:
	var stone: ShaderMaterial = Palette.shade(null, Color(0.5, 0.4, 0.3), 1.0)
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.material_override = stone
	root.add_child(piece)
	var rooms: Array[MapRoomView] = []
	for own: bool in [true, false]:
		var view := MapRoomView.new()
		root.add_child(view)
		var group := Node3D.new()
		group.set_meta("plane_center", Vector3(-4.0, 0.0, 0.0))
		view.add_child(group)
		view.wall_groups.append(group)
		view.normals = [Vector3.LEFT]
		view.own_floor = 0.0 if own else Palette.STOREY_UNCUT
		view.fade_with_side(0, piece)
		rooms.append(view)
	look_west_of(Vector3.ZERO)
	var focus := Vector3(0.0, SightCone.FOCUS_OVER, 0.0)
	var order: Array[MapRoomView] = rooms.duplicate()
	if second_first:
		order.reverse()
	for view: MapRoomView in order:
		view.update_wall_visibility(camera, focus)
	var said: String = "the other room first" if second_first else "its own room first"
	check(cut_solid(piece), "A piece shared by two rooms is cut for the own one, %s" % said)
	rooms[1].let_followers_go()
	check(cut_solid(piece), "The other room letting it go leaves the cut, %s" % said)
	rooms[1].wall_groups[0].remove_meta("faded")
	rooms[1].update_wall_visibility(camera, focus)
	rooms[0].let_followers_go()
	check(wears_lens(piece.material_override) and not piece.has_meta(PieceSurfaces.LOW_WALL),
		"The own room letting it go leaves the other room's lens, %s" % said)
	rooms[1].let_followers_go()
	check(piece.material_override == stone, "Both gone, the piece is put back, %s" % said)
	for view: MapRoomView in rooms:
		view.free()
	piece.free()

func cut_solid(piece: GeometryInstance3D) -> bool:
	var worn := piece.material_override as ShaderMaterial
	return worn != null and worn.shader == Palette.CUT_SHADER and worn.get_shader_parameter(Palette.CUT_TOP) == true and not wears_lens(worn)

func through_fade_walls() -> void:
	window.current = "1"
	var view: MapRoomView = window.view_of("1")
	var group := Node3D.new()
	group.set_meta("plane_center", Vector3(-4.0, 0.0, 0.0))
	view.add_child(group)
	view.wall_groups.assign([group])
	view.normals = [Vector3.LEFT]
	var stone: ShaderMaterial = Palette.shade(null, Color(0.3, 0.4, 0.5), 1.0)
	var wall: MeshInstance3D = view.box(group, Vector3(-4.0, 0.0, 0.0), Vector3(1.0, 9.0, 1.0), stone)
	look_west_of(view.global_position)
	var focus: Vector3 = view.global_position + Vector3.UP * SightCone.FOCUS_OVER
	fade(focus)
	check(cut_solid(wall), "With see-through on, the own building's near wall is cut")
	window.transparent_walls = false
	fade(focus)
	check(window.wall_fade.own_rooms.is_empty() and wall.material_override == stone, "With see-through off, the fade pass finishes and puts it back")
	window.regime = ViewRegime.EYES
	fade(focus)
	check(wall.material_override == stone, "In first person nothing is cut")
	window.regime = ViewRegime.MAP
	window.transparent_walls = true
	fade(focus)
	check(cut_solid(wall), "Back on the map with see-through on, it is cut again")

func fade(focus: Vector3) -> void:
	window.wall_fade.fade_again()
	window.wall_fade.fade_walls(camera, focus)

func tower_shell() -> void:
	window.current = "1"
	var view: MapRoomView = window.view_of("1")
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		props = Node3D.new()
		props.name = "Props"
		view.add_child(props)
	var holder := Node3D.new()
	props.add_child(holder)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10.0, 12.0, 10.0)
	mesh.mesh = box
	mesh.position = Vector3(0.0, 5.0, 0.0)
	mesh.material_override = Palette.shade(null, Color(0.4, 0.4, 0.4), 1.0)
	holder.add_child(mesh)
	view.remove_meta(WindowRoofs.SHELLS)
	var eye: Vector3 = view.global_position + Vector3(0.0, 14.0, 14.0)
	window.roofing.update_shells(eye, true)
	check(mesh.has_meta(PieceSurfaces.SHELL), "The tower round the body opens")
	window.roofing.update_shells(eye, false)
	check(not mesh.has_meta(PieceSurfaces.SHELL), "With see-through off or in first person the tower stays shut")
	holder.free()
	view.remove_meta(WindowRoofs.SHELLS)
