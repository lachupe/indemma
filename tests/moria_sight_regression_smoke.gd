# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")


var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)

	check_wall_fade_lifecycle(holder)
	check_side_draw_grade_and_hidden(holder)
	check_stair_registration_and_floor_of(holder)
	check_cave_shell_cells_and_storeys()

	holder.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func make_moria_catalogue() -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	var frame := &"space:moria"
	LayoutOrder.add_room(catalogue, "37521", Vector3i(120, -207, 6), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "37813", Vector3i(120, -207, 7), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "37770", Vector3i(120, -207, 8), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "111034", Vector3i(121, -207, 8), "INDOORS", {})
	for id: String in ["37521", "37813", "37770", "111034"]:
		catalogue.layout.frames.frame_of[id] = frame
	catalogue.layout.rects.centres["111034"] = Vector2(121.375, -207.0)
	catalogue.layout.rects.sizes["111034"] = Vector2(0.75, 1.0)
	catalogue.layout.grounds["37770"] = {"mf": true, "f": 2.3}
	catalogue.layout.grounds["111034"] = {"f": 2.3}
	return catalogue

func check_wall_fade_lifecycle(holder: Node3D) -> void:
	var window := MapWindow.new()
	holder.add_child(window)
	window.catalogue = make_moria_catalogue()
	window.active_frame = &"space:moria"
	window.origin = Vector3i(26, -35, 0)
	window.current = "37521"
	window.sight_rooms = ["37770", "111034"]
	window.transparent_walls = true
	window.details_shown = true
	window.visible = true

	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.fov = 40.0

	var foot_eye := Vector3(1538.59, 48.99, 2751.86)
	var foot_focus := Vector3(1518.49, 28.30, 2751.86)
	var east_eye := Vector3(1523.10, 48.99, 2752.00)
	var east_focus := Vector3(1503.00, 28.30, 2752.00)
	var west_eye := Vector3(1468.90, 48.99, 2752.00)
	var west_focus := Vector3(1489.00, 28.30, 2752.00)

	camera.global_position = foot_eye
	camera.look_at(foot_focus)
	window.wall_fade.update_foreground_sight(camera, foot_focus)
	check(window.wall_fade.is_hidden_by_sight("111034"), "pending 111034 enters hidden_sight_rooms at stair foot")
	check(not window.wall_fade.is_hidden_by_sight("37770"), "model_floor 37770 is never hidden by sight")
	check(window.wall_fade._hidden_sight.is_empty(), "pending 111034 claims no _hidden_sight view ownership yet")

	var v111034 := MapRoomView.new()
	v111034.id = "111034"
	v111034.transform = window.placement("111034")
	v111034.visible = true
	window.add_child(v111034)
	window.views["111034"] = v111034
	window.wall_fade.update_foreground_sight(camera, foot_focus)
	check(not v111034.visible, "arrived 111034 view is hidden at stair foot")
	check(window.wall_fade._hidden_sight.has(v111034.get_instance_id()), "arrived 111034 ownership recorded")

	camera.global_position = west_eye
	camera.look_at(west_focus)
	window.wall_fade.update_foreground_sight(camera, west_focus)
	check(not window.wall_fade.is_hidden_by_sight("111034"), "111034 unhidden when camera reverses to west")
	check(v111034.visible, "111034 view restores to visible=true on west")
	check(window.wall_fade._hidden_sight.is_empty(), "_hidden_sight cleared on restore")

	camera.global_position = east_eye
	camera.look_at(east_focus)
	window.wall_fade.update_foreground_sight(camera, east_focus)
	check(is_equal_approx(v111034.global_position.y, 39.1), "the east road includes its half-storey rise")
	check(is_equal_approx(v111034.global_position.x, 1526.0), "the east road spans 1520 to 1532")
	check(not window.wall_fade.is_hidden_by_sight("111034"), "the east sightline clears the road above the arch")
	var nearer_eye := east_eye + Vector3.RIGHT * 2.0
	var nearer_focus := east_focus + Vector3.RIGHT * 2.0
	camera.global_position = nearer_eye
	camera.look_at(nearer_focus)
	window.wall_fade.update_foreground_sight(camera, nearer_focus)
	check(window.wall_fade.is_hidden_by_sight("111034"), "two metres closer, the upper road crosses the sightline")
	camera.global_position = west_eye
	camera.look_at(west_focus)
	window.wall_fade.update_foreground_sight(camera, west_focus)
	check(v111034.visible, "east road returns on turning west")

	window.set_details_shown(false)
	check(not v111034.visible, "details off hides view")
	camera.global_position = foot_eye
	camera.look_at(foot_focus)
	window.wall_fade.update_foreground_sight(camera, foot_focus)
	check(window.wall_fade._hidden_sight.has(v111034.get_instance_id()), "ownership claimed even when details are off")
	window.set_details_shown(true)
	check(not v111034.visible, "details on keeps actively sight-hidden 111034 invisible")
	camera.global_position = west_eye
	camera.look_at(west_focus)
	window.wall_fade.update_foreground_sight(camera, west_focus)
	check(v111034.visible, "camera reversal after details-on restores 111034 to visible=true")

	camera.global_position = foot_eye
	camera.look_at(foot_focus)
	window.wall_fade.update_foreground_sight(camera, foot_focus)
	check(not v111034.visible, "111034 hidden before retire")
	window.wall_fade.release(v111034)
	window.views.erase("111034")
	window.remove_child(v111034)
	camera.global_position = west_eye
	camera.look_at(west_focus)
	window.wall_fade.update_foreground_sight(camera, west_focus)
	check(not v111034.visible, "retired view is never flipped back to visible=true")
	v111034.queue_free()

	var v37521 := MapRoomView.new()
	v37521.id = "37521"
	v37521.transform = window.placement("37521")
	v37521.visible = true
	window.add_child(v37521)
	window.views["37521"] = v37521
	window.current = "111034"
	window.sight_rooms = ["37521"]
	camera.global_position = Vector3(1532.0, 56.0, 2752.0)
	camera.look_at(Vector3(1512.0, 39.0, 2752.0))
	window.wall_fade.update_foreground_sight(camera, Vector3(1512.0, 39.0, 2752.0))
	check(not window.wall_fade.is_hidden_by_sight("37521"), "upper view 111034 keeps lower bridge 37521 visible")
	check(v37521.visible, "lower bridge view stays visible")

func check_side_draw_grade_and_hidden(holder: Node3D) -> void:
	var sd := SideDraw.new()
	holder.add_child(sd)
	var sp := SidePieces.new()
	sp.room_a = PackedStringArray(["111034", "111034", ""])
	sp.room_b = PackedStringArray(["99999", "37770", "111034"])
	sd.pieces = sp
	var tile := Vector4i(1, 8, 0, 0)
	sd._grade_tiles[tile] = true
	sd._grade_doors = ["111034", "37770"]
	sd._hidden_sight = {"111034": true}

	check(not sd.grade_edge(tile, 0), "grade_edge masks wall between hidden 111034 and undrawn 99999")
	check(sd.grade_edge(tile, 1), "grade_edge keeps shared wall visible between hidden 111034 and visible 37770")
	check(sd.hidden_by_sight(2), "hidden_by_sight masks edge with empty room_a and hidden room_b")
	check(not sd.hidden_by_sight(1), "hidden_by_sight keeps edge shared with visible 37770")

func check_stair_registration_and_floor_of(holder: Node3D) -> void:
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.global_position = Vector3(0.0, 4.0, 10.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))

	var root_node := Node3D.new()
	holder.add_child(root_node)
	var stair := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.0, 3.0, 1.0)
	stair.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.4, 0.3)
	stair.material_override = mat
	stair.position = Vector3(0.0, 2.5, 5.0)
	root_node.add_child(stair)

	GemStand.register_stair_meshes(root_node, ["37813"])
	check(stair.is_in_group(PieceSurfaces.STAIR_MODELS), "nested stair mesh registered in STAIR_MODELS")
	check(stair.has_meta(&"floor_of"), "stair mesh carries floor_of metadata")

	var focus := Vector3(0.0, 1.0, 0.0)
	WallFade.see_past_stairs(camera, focus, true, "37813")
	check(stair.material_override == mat, "supporting stair under current room 37813 stays solid")

	WallFade.see_past_stairs(camera, focus, true, "37521")
	check(stair.material_override != mat, "blocking stair fades when current room is 37521")

	WallFade.see_past_stairs(camera, focus, false, "37521")
	check(stair.material_override == mat, "stair restores solid when transparent_walls=false")

func check_cave_shell_cells_and_storeys() -> void:
	var cat := make_moria_catalogue()
	var window := MapWindow.new()
	var wf: WallFade = window.wall_fade
	wf.hidden_sight_rooms = {"111034": true}
	var single: Array[int] = wf.shown_sight_storeys(cat.layout, ["111034"], [8])
	check(single.is_empty(), "single-link storey 8 dropped when 111034 hidden")
	var sibling: Array[int] = wf.shown_sight_storeys(cat.layout, ["37770", "111034"], [8])
	check(sibling == [8], "sibling-link storey 8 kept when 37770 remains visible")
	var cells: Dictionary[Vector3i, bool] = CaveShellCells.cells_of(["37521", "111034"], cat, null, [6], ["37770"], ["111034"])
	var c_111034: Array[Vector3i] = cat.layout.cells_under("111034")
	var c_37521: Array[Vector3i] = cat.layout.cells_under("37521")
	check(not c_111034.is_empty() and cells.has(c_111034[0]) and not cells[c_111034[0]], "CaveShellCells hides 111034 cells")
	check(not c_37521.is_empty() and cells.has(c_37521[0]) and cells[c_37521[0]], "CaveShellCells keeps lower 37521 cells")
	window.free()
