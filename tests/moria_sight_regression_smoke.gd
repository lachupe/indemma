# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)

	check_heights_and_fixture(holder)
	check_fade_walls_deck_overlap_and_hysteresis(holder)
	check_rooms_overhead(holder)
	check_model_floor_alone(holder)
	check_view_arriving_later(holder)
	check_shells_not_read_yet(holder)
	check_physical_height(holder)
	check_frame_switch_clears_and_restores(holder)
	check_details_and_retire_lifecycle(holder)
	check_false_positive_and_cave_controls(holder)
	check_side_draw_public_grade_and_hidden(holder)
	check_stair_registration_and_floor_of(holder)
	check_cave_shell_cells_and_storeys()

	holder.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func make_synthetic_catalogue(cave_ids: Array[String] = ["syn_cave"]) -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	var frame := &"space:syn_sight"
	LayoutOrder.add_room(catalogue, "syn_low", Vector3i(10, -10, 0), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_mid", Vector3i(10, -10, 1), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_deck", Vector3i(10, -10, 2), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_cave", Vector3i(11, -10, 2), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_bridge", Vector3i(11, -11, 2), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_span", Vector3i(10, -10, 3), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_near", Vector3i(9, -10, 1), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_mound", Vector3i(9, -10, 0), "INDOORS", {})
	LayoutOrder.add_room(catalogue, "syn_other", Vector3i(20, -20, 0), "INDOORS", {})
	for id: String in ["syn_low", "syn_mid", "syn_deck", "syn_cave", "syn_bridge", "syn_span", "syn_near", "syn_mound"]:
		catalogue.layout.frames.frame_of[id] = frame
	catalogue.layout.frames.frame_of["syn_other"] = &"space:syn_other"
	catalogue.layout.grounds["syn_low"] = {"f": 0.0}
	catalogue.layout.grounds["syn_deck"] = {"mf": true, "f": 2.0}
	catalogue.layout.grounds["syn_cave"] = {"f": 2.0}
	catalogue.layout.grounds["syn_bridge"] = {"f": 2.0}
	var store := TileStore.new()
	for cid: String in cave_ids:
		store.owned[cid] = true
	catalogue.set_meta(TileStore.SHELL_META, store)
	var facts := WorldRows.new()
	check(facts.fill({"defaults": {"room": {"indoor": true, "trunk_outside": {}}}, "tables": {BakedRooms.TABLE: {"defaults": "room"}}}), "the made-up rooms have baked facts")
	BakedRooms.install(catalogue, facts)
	return catalogue

func make_window(holder: Node3D, catalogue: MapCatalogue) -> MapWindow:
	var window := MapWindow.new()
	holder.add_child(window)
	window.catalogue = catalogue
	window.active_frame = &"space:syn_sight"
	window.origin = Vector3i(0, 0, 0)
	window.current = "syn_low"
	window.sight_rooms = ["syn_deck", "syn_cave"]
	window.transparent_walls = true
	window.details_shown = true
	window.visible = true
	return window

func add_view(window: MapWindow, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.transform = window.placement(id)
	view.visible = true
	window.add_child(view)
	window.views[id] = view
	return view

func box_of(window: MapWindow, id: String) -> AABB:
	var pos: Vector3 = window.placement(id).origin
	var rect: Rect2 = window.catalogue.layout.rect_of(id)
	var size := Vector3(rect.size.x * Grid.SIZE, Grid.LEVEL_HEIGHT, rect.size.y * Grid.SIZE)
	return AABB(pos - Vector3(size.x * 0.5, 0.0, size.z * 0.5), size)

func aim(camera: Camera3D, focus: Vector3, middle: Vector3) -> void:
	camera.global_position = middle + (middle - focus).normalized() * 12.0
	camera.look_at(focus, Vector3.FORWARD)

func check_heights_and_fixture(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue()
	var window := make_window(holder, catalogue)
	var layout: MapLayout = catalogue.layout
	for id: String in ["syn_low", "syn_deck", "syn_cave", "syn_bridge"]:
		var stands: float = layout.storey_of(id) * Grid.LEVEL_HEIGHT + TypedRead.num(layout.ground_record(id), "f")
		check(is_equal_approx(layout.ground.stand_height(id), stands), "%s: stand_height is storeys times the storey height plus the floor, in metres" % id)
		check(is_equal_approx(WallFade.room_stand_height(layout, id), stands), "%s: the sight rule reads that height" % id)
		check(is_equal_approx(window.placement(id).origin.y, stands), "%s: its view is drawn at that height" % id)
	check(layout.model_floor("syn_deck") and not layout.model_floor("syn_cave"), "only the deck is a model floor")
	check(TileStore.of(catalogue).owns("syn_cave") and not TileStore.of(catalogue).owns("syn_bridge"), "the cave shell owns the cave room alone")
	window.free()

func check_rooms_overhead(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave", "syn_span"])
	var window := make_window(holder, catalogue)
	window.sight_rooms = ["syn_deck", "syn_cave", "syn_span"]
	var v_low := add_view(window, "syn_low")
	var v_deck := add_view(window, "syn_deck")
	var v_span := add_view(window, "syn_span")
	var camera := Camera3D.new()
	holder.add_child(camera)
	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	aim(camera, focus, box_of(window, "syn_span").get_center())

	var store: TileStore = TileStore.of(catalogue)
	var unscoped: Array[String] = WallFade.foreground_upper_sight(catalogue.layout, window.views, window.current, window.sight_rooms, camera, focus, {}, window, {}, store)
	check(unscoped == ["syn_span"], "control: the cave room overhead is in the sightline and would be hidden by the ray alone")
	var without_store: Array[String] = WallFade.foreground_upper_sight(catalogue.layout, window.views, window.current, window.sight_rooms, camera, focus, {}, window)
	check(without_store.is_empty(), "with no cave shell nothing is hidden")

	window.fade_walls(camera, focus)
	for view: MapRoomView in [v_deck, v_span] as Array[MapRoomView]:
		check(view.visible and not window.wall_fade.is_hidden_by_sight(view.id), "%s, right overhead, stays drawn" % view.id)
		check(bool(view.get_meta("deck_faded", false)), "%s takes the deck fade instead" % view.id)
	camera.free()
	window.free()

func check_model_floor_alone(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	catalogue.layout.grounds["syn_cave"] = {"mf": true, "f": 2.0}
	var window := make_window(holder, catalogue)
	window.sight_rooms = ["syn_cave"]
	var v_low := add_view(window, "syn_low")
	var v_cave := add_view(window, "syn_cave")
	var camera := Camera3D.new()
	holder.add_child(camera)
	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	aim(camera, focus, box_of(window, "syn_cave").get_center())
	window.fade_walls(camera, focus)
	check(TileStore.of(catalogue).owns("syn_cave") and not window.wall_fade.over_rooms.has("syn_cave"), "control: the model floor is the cave shell's and not overhead")
	check(not window.wall_fade.is_hidden_by_sight("syn_cave") and v_cave.visible, "a model floor in the sightline stays drawn")
	catalogue.layout.grounds["syn_cave"] = {"f": 2.0}
	window.fade_walls(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave") and not v_cave.visible, "control: the same room without the model floor is hidden")
	camera.free()
	window.free()

func check_view_arriving_later(holder: Node3D) -> void:
	var window := make_window(holder, make_synthetic_catalogue(["syn_cave"]))
	var v_low := add_view(window, "syn_low")
	var camera := Camera3D.new()
	holder.add_child(camera)
	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	aim(camera, focus, box_of(window, "syn_cave").get_center())
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.view_of("syn_cave") == null and window.wall_fade.is_hidden_by_sight("syn_cave"), "a cave room without a view yet is hidden by its placement")
	var v_cave := add_view(window, "syn_cave")
	check(v_cave.visible, "control: the view arrives drawn")
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave") and not v_cave.visible, "the view that arrived is hidden at the next look")
	camera.global_position = focus + Vector3(-18.0, 14.0, 0.0)
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.hidden_sight_rooms().is_empty() and v_cave.visible, "the view that arrived is drawn again once out of the sightline")
	camera.free()
	window.free()

func check_shells_not_read_yet(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	var window := make_window(holder, catalogue)
	var v_low := add_view(window, "syn_low")
	var v_cave := add_view(window, "syn_cave")
	var camera := Camera3D.new()
	holder.add_child(camera)
	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	aim(camera, focus, box_of(window, "syn_cave").get_center())
	var store: TileStore = TileStore.kept_on(catalogue)
	catalogue.remove_meta(TileStore.SHELL_META)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.hidden_sight_rooms().is_empty() and v_cave.visible, "with no cave shells read yet nothing is hidden")
	check(not catalogue.has_meta(TileStore.SHELL_META), "the look reads no cave shells from disk")
	catalogue.set_meta(TileStore.SHELL_META, store)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave") and not v_cave.visible, "once the cave shells are read the room is hidden")
	camera.free()
	window.free()

func hidden_at(holder: Node3D, id: String, rise: float) -> bool:
	var catalogue := make_synthetic_catalogue([id])
	var layout: MapLayout = catalogue.layout
	layout.grounds[id] = {"f": rise - layout.storey_of(id) * Grid.LEVEL_HEIGHT}
	var window := make_window(holder, catalogue)
	window.sight_rooms = [id]
	var v_low := add_view(window, "syn_low")
	var view := add_view(window, id)
	var camera := Camera3D.new()
	holder.add_child(camera)
	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	var box: AABB = box_of(window, id)
	aim(camera, focus, box.get_center())
	check(is_equal_approx(view.global_position.y - v_low.global_position.y, rise), "%s stands %.2f above the player" % [id, rise])
	check(WallFade.foreground_upper_box(box, camera, focus), "control: %s at %.2f is in the sightline" % [id, rise])
	window.wall_fade.update_foreground_sight(camera, focus)
	var hidden: bool = window.wall_fade.is_hidden_by_sight(id)
	check(view.visible != hidden, "%s at %.2f: the view is drawn unless it is hidden" % [id, rise])
	camera.free()
	window.free()
	return hidden

func check_physical_height(holder: Node3D) -> void:
	var half: float = Grid.LEVEL_HEIGHT * 0.5
	check(not hidden_at(holder, "syn_near", 0.6), "a cave room one storey number up but 0.6 m higher stays drawn")
	check(not hidden_at(holder, "syn_near", half - 0.1), "just under half a storey higher it stays drawn")
	check(hidden_at(holder, "syn_near", half + 0.1), "just over half a storey higher it is hidden")
	check(hidden_at(holder, "syn_mound", Grid.LEVEL_HEIGHT), "a cave room of the same storey number, a storey higher, is hidden")

func check_fade_walls_deck_overlap_and_hysteresis(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	var window := make_window(holder, catalogue)
	var v_low := add_view(window, "syn_low")
	var v_deck := add_view(window, "syn_deck")
	var v_cave := add_view(window, "syn_cave")
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.fov = 40.0

	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	var cave_box: AABB = box_of(window, "syn_cave")
	var cave_mid: Vector3 = cave_box.get_center()
	var hit_eye: Vector3 = cave_mid + (cave_mid - focus).normalized() * 12.0
	var miss_eye: Vector3 = focus + Vector3(-18.0, 14.0, 0.0)

	camera.global_position = hit_eye
	camera.look_at(focus)
	window.fade_walls(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave"), "fade_walls hides upper cave room crossing sightline")
	check(not v_cave.visible, "hidden cave room view becomes invisible")
	check(not window.wall_fade.is_hidden_by_sight("syn_deck"), "overhead model_floor deck never enters hidden_sight_rooms")
	check(v_deck.visible, "overhead deck stays drawn for deck fade rather than whole-view hide")
	check(window.shown_sight_rooms() == ["syn_deck"], "shown_sight_rooms excludes hidden cave room and keeps deck")
	check(window.hidden_sight_list() == ["syn_cave"], "hidden_sight_list reports hidden cave room")

	var edge_eye: Vector3 = Vector3(cave_box.position.x - SightCone.Upper.ENTER_MARGIN - 0.25, cave_mid.y + 8.0, cave_mid.z)
	var edge_focus: Vector3 = Vector3(cave_box.position.x - SightCone.Upper.ENTER_MARGIN - 0.25, focus.y, cave_mid.z)
	camera.global_position = edge_eye
	camera.look_at(edge_focus, Vector3.FORWARD)
	window.fade_walls(camera, edge_focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave"), "hysteresis keeps cave room hidden between enter and exit margin")

	camera.global_position = miss_eye
	camera.look_at(focus)
	window.fade_walls(camera, focus)
	check(not window.wall_fade.is_hidden_by_sight("syn_cave"), "reversing camera beyond exit margin unhides cave room")
	check(v_cave.visible, "cave room view restores visible on camera reversal")
	check(window.hidden_sight_rooms().is_empty(), "hidden_sight_rooms empties on restore")

	camera.global_position = edge_eye
	camera.look_at(edge_focus, Vector3.FORWARD)
	window.fade_walls(camera, edge_focus)
	check(not window.wall_fade.is_hidden_by_sight("syn_cave") and v_cave.visible, "between the margins a drawn cave room is not hidden")
	camera.free()
	window.free()

func check_frame_switch_clears_and_restores(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	var window := make_window(holder, catalogue)
	var v_low := add_view(window, "syn_low")
	var v_cave := add_view(window, "syn_cave")
	var camera := Camera3D.new()
	holder.add_child(camera)

	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	var cave_mid: Vector3 = box_of(window, "syn_cave").get_center()
	camera.global_position = cave_mid + (cave_mid - focus).normalized() * 12.0
	camera.look_at(focus)
	window.fade_walls(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave") and not v_cave.visible, "cave hidden before frame switch")

	var frame: StringName = window.active_frame
	var storey: int = window.drawn_storey
	var stamped: Dictionary = window.stamp()
	window.cache.put(frame, storey, window.hide_frame(), stamped)
	check(window.hidden_sight_rooms().is_empty(), "putting the frame away forgets the hidden rooms")
	check(window.views.is_empty() and not v_low.visible and not v_cave.visible, "the frame put away draws none of its rooms")

	window.active_frame = &"space:syn_other"
	window.current = "syn_other"
	window.sight_rooms = []
	window.fade_walls(camera, focus)
	check(window.hidden_sight_rooms().is_empty() and not v_cave.visible, "another frame neither hides nor shows the room put away")

	window.active_frame = frame
	window.current = "syn_low"
	window.sight_rooms = ["syn_deck", "syn_cave"]
	var wanted: Dictionary[String, bool] = {"syn_low": true, "syn_cave": true}
	check(window.show_frame(window.cache.take(frame, storey), wanted), "the frame is taken up again")
	check(window.view_of("syn_cave") == v_cave and v_cave.visible, "it comes back with its cave room drawn")
	check(window.hidden_sight_rooms().is_empty(), "it comes back with no room hidden")
	window.fade_walls(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave") and not v_cave.visible, "the sightline hides the cave room again")
	camera.free()
	window.free()

func check_details_and_retire_lifecycle(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	var window := make_window(holder, catalogue)
	var v_low := add_view(window, "syn_low")
	var v_cave := add_view(window, "syn_cave")
	var camera := Camera3D.new()
	holder.add_child(camera)

	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	var cave_mid: Vector3 = box_of(window, "syn_cave").get_center()
	var hit_eye: Vector3 = cave_mid + (cave_mid - focus).normalized() * 12.0
	var miss_eye: Vector3 = focus + Vector3(-18.0, 14.0, 0.0)

	window.set_details_shown(false)
	check(not v_cave.visible, "details off hides view")
	camera.global_position = hit_eye
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_cave"), "sight hide tracks room while details are off")
	window.set_details_shown(true)
	check(not v_cave.visible, "details on keeps sight-hidden room invisible")

	camera.global_position = miss_eye
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(v_cave.visible, "camera reversal restores view after details on")

	camera.global_position = hit_eye
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(not v_cave.visible, "view hidden before retire")
	window.wall_fade.release(v_cave)
	window.views.erase("syn_cave")
	window.remove_child(v_cave)
	camera.global_position = miss_eye
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(not v_cave.visible, "retired view is never flipped back to visible=true")
	v_cave.free()
	camera.free()
	window.free()

func check_false_positive_and_cave_controls(holder: Node3D) -> void:
	var catalogue := make_synthetic_catalogue(["syn_cave"])
	var window := make_window(holder, catalogue)
	var v_low := add_view(window, "syn_low")
	var v_cave := add_view(window, "syn_cave")
	var v_bridge := add_view(window, "syn_bridge")
	var camera := Camera3D.new()
	holder.add_child(camera)

	var focus: Vector3 = v_low.global_position + Vector3(0.0, 0.7, 0.0)
	var cave_mid: Vector3 = box_of(window, "syn_cave").get_center()
	var hit_eye: Vector3 = cave_mid + (cave_mid - focus).normalized() * 12.0

	window.transparent_walls = false
	camera.global_position = hit_eye
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(not window.wall_fade.is_hidden_by_sight("syn_cave") and v_cave.visible, "transparent_walls=false never hides rooms")
	window.transparent_walls = true

	window.current = "syn_cave"
	window.sight_rooms = ["syn_low"]
	var upper_focus: Vector3 = v_cave.global_position + Vector3(0.0, 0.7, 0.0)
	camera.global_position = upper_focus + Vector3(14.0, 14.0, 0.0)
	camera.look_at(upper_focus)
	window.wall_fade.update_foreground_sight(camera, upper_focus)
	check(not window.wall_fade.is_hidden_by_sight("syn_low") and v_low.visible, "upper room never hides lower room")

	window.current = "syn_low"
	window.sight_rooms = ["syn_bridge"]
	var bridge_mid: Vector3 = box_of(window, "syn_bridge").get_center()
	camera.global_position = bridge_mid + (bridge_mid - focus).normalized() * 12.0
	camera.look_at(focus)
	window.wall_fade.update_foreground_sight(camera, focus)
	check(WallFade.foreground_upper_box(box_of(window, "syn_bridge"), camera, focus), "control: the bridge is in the sightline")
	check(not window.wall_fade.is_hidden_by_sight("syn_bridge"), "a bridge the cave shell does not own is never hidden")
	check(v_bridge.visible, "the bridge stays drawn")
	TileStore.of(catalogue).owned["syn_bridge"] = true
	window.wall_fade.update_foreground_sight(camera, focus)
	check(window.wall_fade.is_hidden_by_sight("syn_bridge") and not v_bridge.visible, "control: owned by the cave shell, the same room is hidden")
	camera.free()
	window.free()

func check_side_draw_public_grade_and_hidden(holder: Node3D) -> void:
	var sd := SideDraw.new()
	holder.add_child(sd)
	var sp := SidePieces.new()
	sp.room_a = PackedStringArray(["syn_cave", "syn_cave", ""])
	sp.room_b = PackedStringArray(["syn_undrawn", "syn_deck", "syn_cave"])
	var tile := Vector4i(1, 2, 0, 0)
	for room: String in ["syn_cave", "syn_deck"]:
		sp.add_room_tile(room, tile)
	sd.pieces = sp
	sd.follow_frame(1, [0], ["syn_cave", "syn_deck"])
	sd.follow_hidden_sight({"syn_cave": true})

	check(not sd.grade_edge(tile, 0), "grade_edge masks wall between hidden syn_cave and undrawn room")
	check(sd.grade_edge(tile, 1), "grade_edge keeps shared wall visible between hidden syn_cave and visible syn_deck")
	check(sd.hidden_by_sight(2), "hidden_by_sight masks edge with empty room_a and hidden room_b")
	check(not sd.hidden_by_sight(1), "hidden_by_sight keeps edge shared with visible syn_deck")

	sd.follow_hidden_sight({})
	check(sd.grade_edge(tile, 0), "clearing hidden sight restores grade_edge visibility")
	check(not sd.hidden_by_sight(2), "clearing hidden sight unmasks edge")
	sd.free()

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

	GemStand.register_stair_meshes(root_node, ["syn_mid"])
	check(stair.is_in_group(PieceSurfaces.STAIR_MODELS), "nested stair mesh registered in STAIR_MODELS")
	check(stair.has_meta(&"floor_of"), "stair mesh carries floor_of metadata")

	var focus := Vector3(0.0, 1.0, 0.0)
	WallFade.see_past_stairs(camera, focus, true, "syn_mid")
	check(stair.material_override == mat, "supporting stair under current room stays solid")

	WallFade.see_past_stairs(camera, focus, true, "syn_low")
	check(stair.material_override != mat, "blocking stair fades when current room is below")

	WallFade.see_past_stairs(camera, focus, false, "syn_low")
	check(stair.material_override == mat, "stair restores solid when transparent_walls=false")
	root_node.free()
	camera.free()

func check_cave_shell_cells_and_storeys() -> void:
	var cat := make_synthetic_catalogue(["syn_cave"])
	var window := MapWindow.new()
	var wf: WallFade = window.wall_fade
	wf.hidden_sight_rooms = {"syn_cave": true}
	var single: Array[int] = wf.shown_sight_storeys(cat.layout, ["syn_cave"], [2])
	check(single.is_empty(), "single-link storey 2 dropped when syn_cave hidden")
	var sibling: Array[int] = wf.shown_sight_storeys(cat.layout, ["syn_deck", "syn_cave"], [2])
	check(sibling == [2], "sibling-link storey 2 kept when syn_deck remains visible")
	var cells: Dictionary[Vector3i, bool] = CaveShellCells.cells_of(["syn_low", "syn_cave"], cat, null, [0], ["syn_deck"], ["syn_cave"])
	var c_cave: Array[Vector3i] = cat.layout.cells_under("syn_cave")
	var c_low: Array[Vector3i] = cat.layout.cells_under("syn_low")
	check(not c_cave.is_empty() and cells.has(c_cave[0]) and not cells[c_cave[0]], "CaveShellCells hides syn_cave cells")
	check(not c_low.is_empty() and cells.has(c_low[0]) and cells[c_low[0]], "CaveShellCells keeps lower syn_low cells")
	window.free()
