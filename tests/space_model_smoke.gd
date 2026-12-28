# tier: fast
extends "res://tests/test_support.gd"

# A space's outside drawn as a model file (the space field `model`, PortalIcon.build_model()), as the
# lighthouses of the Grey Havens are drawn with the elven lighthouse (the user, 2026-10-05: "place the tower
# where the lighttowers are in harlond and farlond"). Synthetic: no map.
#
#   - OverlaySchema: a res:// path to an imported .glb is a valid `model`; a path to no file, one without
#     res://, a file that is not a .glb and a number are not, each refused with an error that names `model`
#     and the value, and a layer saying one is refused by OverlayIO;
#   - MapLayout: a hand space with a `model` carries it in its record (MapLayout.space()), one without has none;
#   - PortalIcon: the record with the model draws the model's meshes and nothing of the tower's own shape,
#     scaled alike on every axis to fit its footprint (16 by 16) across and deep, centred on it, its lowest
#     point on the ground, its door (+Z in the file) turned to -Z, the anchor; what it reports it occupies
#     (extent) is that; with the model "built" (OverlaySchema.MODEL_BUILT), or a model that does not load, the tower's
#     own shape stands (without one, EntranceModels may choose a Meshy tower: tests/entrance_models_smoke.gd).
#
#   ./run.sh --headless --script tests/space_model_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MODEL: String = "res://assets/town/meshy-elven/Elven_Lighthouse.glb"
const TREE: String = "res://assets/props/meshy-tree-platform/Tree_Platform_Eriador.glb"
const HOUSE: String = "res://assets/props/meshy-houses/Small_Cabin.glb"

var failed: bool = false
var scratch: Array[String] = []

func check_one_layer(icon: PortalIcon, what: String) -> void:
	check(not icon.pieces.is_empty(), "%s is drawn" % what)
	icon.set_faded(true)
	for piece: MeshInstance3D in icon.pieces:
		var seen: Material = piece.material_override
		if piece.mesh.has_meta(Palette.CANOPY_CUTOUT):
			var veil := seen as ShaderMaterial
			var solid := piece.get_meta("opaque_material") as ShaderMaterial
			check(veil != null and veil.shader == Palette.LEAF_CARDS_SHADER and veil.next_pass == null, "Faded foliage keeps its two-sided mask without a solid depth rectangle")
			if veil != null and solid != null:
				check(veil != solid and is_equal_approx(float(veil.get_shader_parameter("veil")), 1.0 - PortalIcon.FADE_OPACITY), "Only the veiled copy thins the foliage")
				check(veil.get_shader_parameter("alpha_cut") == solid.get_shader_parameter("alpha_cut"), "The leaf mask stays intact")
			continue
		var depth := seen.next_pass as BaseMaterial3D
		check(depth != null and depth.depth_draw_mode == BaseMaterial3D.DEPTH_DRAW_ALWAYS and is_zero_approx(depth.albedo_color.a)
			and depth.render_priority < seen.render_priority, "seen through, the %s of %s lays its depth unseen before its colour, so one layer shows" % [piece.name, what])
		check(depth != null and depth.render_priority > SeeThroughOrder.FIGURE_COLOUR, "a veiled figure is drawn before the depth of %s, never lost behind it" % what)
		check(seen.render_priority < SeeThroughOrder.WORD_OUTLINE, "names are drawn over %s" % what)
		var plain := seen as BaseMaterial3D
		if plain != null and depth != null:
			check(plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and plain.cull_mode == depth.cull_mode, "%s blends and still casts its shadow, its depth of the same faces" % what)
	icon.set_faded(false)
	for piece: MeshInstance3D in icon.pieces:
		check(piece.material_override == piece.get_meta("opaque_material"), "%s is solid again after" % what)


func check_platform_oak() -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING)
	var stair := {WayMouth.INTO_TREE: true, WayMouth.TREE_MODEL: "tree_platform_eriador", WayMouth.TREE_PLATFORM: 7.06}
	for kit: String in ["full", "light"]:
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit)
		var count := 2 if kit == "full" else 1
		var shell := PortalIcon.new()
		root.add_child(shell)
		check(shell.place_model(TREE, 16.0, 16.0, INF, 0.0, false, "Shell"), "The oak stands above the road")
		check(shell.pieces.size() == count, "The %s exterior uses the selected crown" % kit)
		var rim := PortalIcon.new()
		root.add_child(rim)
		check(rim.build_tree_model_rim(stair, {}), "The landing has the platform oak")
		check(rim.pieces.size() == count, "The %s rim uses the selected crown" % kit)
		var room := RoomTrees.model_mesh("tree_platform_eriador", 7.06)
		check(room != null and room.get_surface_count() == count, "The %s tree room has the right surfaces" % kit)
		for icon: PortalIcon in [shell, rim]:
			check_one_layer(icon, kit + " oak")
			if count == 2 and icon.pieces.size() == 2:
				var wood: Mesh = icon.pieces[0].mesh
				var crown: Mesh = icon.pieces[1].mesh
				check(crown.has_meta(Palette.CANOPY_CUTOUT) and not wood.has_meta(Palette.CANOPY_CUTOUT), "Only leaves use the cutout")
				check(FarLevels.own_levels(wood, 0).size() == 2 and FarLevels.own_levels(crown, 0).size() == 2, "Both surfaces keep two coarser levels")
			icon.free()
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)

func check_trees_and_houses() -> void:
	for path: String in [TREE, HOUSE]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		check(icon.place_model(path, 16.0, 16.0, INF, 0.0, false, "Model"), "%s draws" % path)
		check_one_layer(icon, path.get_file())
		icon.free()
	for kind: String in ["tree", "hut", "door"]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		if kind == "tree":
			icon.build_tree_rim(Vector2(4.0, 4.0), {})
		elif kind == "hut":
			icon.build_smial(16.0, 16.0, {})
		else:
			icon.build_door(16.0, 16.0, {})
		check_one_layer(icon, "the built " + kind)
		icon.free()


func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": ["EXIT"], "door_flags": [], "door_name": "",
		"outgoing": [a]})

func run() -> void:
	schema_checks()
	layout_checks()
	icon_checks()
	check_trees_and_houses()
	check_platform_oak()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	end_test(1 if failed else 0)

func schema_checks() -> void:
	check(OverlaySchema.space_error({"model": MODEL, "icon": "tower"}).is_empty(), "the lighthouse's .glb is a valid model")
	check(OverlaySchema.space_error({"model": OverlaySchema.MODEL_BUILT}).is_empty(), "\"built\" is a valid model (the icon's own shape)")
	for bad: Variant in ["res://assets/town/meshy-elven/No_Such_Tower.glb", "assets/town/meshy-elven/Elven_Lighthouse.glb",
			"res://assets/town/meshy-elven/Elven_Lighthouse_Image_0.jpg", 5, ""]:
		var reason: String = OverlaySchema.space_error({"model": bad})
		check(reason.contains("'model'") and (str(bad).is_empty() or reason.contains(str(bad))),"%s is refused as a model: %s" % [bad, reason])
	var file: String = "user://space-model-%d.json" % OS.get_process_id()
	scratch.append(file)
	var refused: Dictionary = SpaceFixture.file({"tower:test": {"model": "res://nowhere/Tower.glb"}})
	AtomicFile.write_text(file, JSON.stringify(refused))
	var overlay := MapOverlay.new()
	check(not OverlayMerge.load_files(overlay, [file], MapCatalogue.new()) and overlay.error.contains("'model'"),
		"a layer with a model that is no .glb is refused: %s" % overlay.error)

## A street room with a tower of two storeys north of it, and a house of one room east of the tower: the tower
## is a hand space drawn as the model, the house one without.
func layout_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "ROAD", "A Jetty")
	add_room(map, "2", Vector3i(1, 0, 0), "ROAD", "A Quay")
	both(map, "1", "east", "2")
	add_room(map, "40", Vector3i(0, 1, 0), "INDOORS", "Lighthouse")
	add_room(map, "41", Vector3i(0, 1, 1), "INDOORS", "Top of Lighthouse")
	both(map, "1", "north", "40")
	both(map, "40", "up", "41")
	add_room(map, "50", Vector3i(1, 1, 0), "INDOORS", "A Shed")
	both(map, "2", "north", "50")
	var file: String = "user://space-model-layout-%d.json" % OS.get_process_id()
	scratch.append(file)
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file({
		"tower:test": {"rooms": ["40", "41"], "front": "1 north", "display": "instance", "icon": "tower", "origin": "hand", "model": MODEL,
			"portals": {"1 north": {"at": [0, 1], "size": [1, 1]}}},
		"house:test": {"rooms": ["50"], "front": "2 north", "display": "instance", "icon": "house", "origin": "hand",
			"portals": {"2 north": {"at": [1, 1], "size": [1, 1]}}}})))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "the layer with the model loads: %s" % overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
	var tower: Dictionary = map.layout.space(&"tower:test")
	var house: Dictionary = map.layout.space(&"house:test")
	check(str(tower.get("model", "")) == MODEL and str(tower.get("display", "")) == "portal",
		"the tower's record carries its model: %s, %s" % [tower.get("model"), tower.get("display")])
	check(not house.is_empty() and not house.has("model"), "the house's record has none: %s" % [house.keys()])

func icon_checks() -> void:
	var record: Dictionary = {"id": &"tower:test", "icon": "tower", "icon_by": "hand", "model": MODEL,
		"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 16.0), Vector2(16.0, 16.0), 180.0),
		"box": {"low": Vector3i(0, 0, 0), "high": Vector3i(0, 0, 1)}}
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build(record, {})
	var names: Array = icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
	check(not icon.pieces.is_empty() and names.all(func(label: String) -> bool: return label == "Model"),
		"the model's meshes stand, nothing of the tower's own shape: %s" % [names])
	check(str(icon.get_meta("model", "")) == MODEL, "and it says which model it is")
	var box: AABB = icon.extent
	var largest: float = maxf(box.size.x, box.size.z)
	check(box.size.x <= 16.001 and box.size.z <= 16.001 and is_equal_approx(snappedf(largest, 0.001), 16.0),
		"it fits its footprint across and deep, the deeper way whole: %s" % box)
	var ratio: float = box.size.y / largest
	check(absf(ratio - 1.001 / 0.534) < 0.05, "scaled alike on every axis, as tall to its depth as the file: %.2f" % ratio)
	check(box.size.y > 25.0 and box.size.y < 32.0, "a lighthouse's height on a cell's footprint: %.1f" % box.size.y)
	check(absf(box.position.y) < 0.001, "its lowest point on the ground: %.3f" % box.position.y)
	var centre: Vector3 = box.get_center()
	check(absf(centre.x) < 0.001 and absf(centre.z) < 0.001, "centred on the footprint: %s" % centre)
	# Turned half round: a point at the file's front (+Z) is towards -Z, the anchor, in the model's frame.
	var piece: MeshInstance3D = icon.pieces[0]
	check((piece.transform.basis * Vector3.BACK).z < 0.0, "the file's front, its door, faces -Z: %s" % (piece.transform.basis * Vector3.BACK))
	var blocked: bool = icon.blocks(Vector3(-20.0, 10.0, 0.0), Vector3(20.0, 10.0, 0.0))
	var clear: bool = icon.blocks(Vector3(-20.0, box.end.y + 2.0, 0.0), Vector3(20.0, box.end.y + 2.0, 0.0))
	check(blocked and not clear, "a look through its middle is in its way, one over its top is not: %s %s" % [blocked, clear])
	check_one_layer(icon, "the lighthouse")
	icon.free()

	var plain := PortalIcon.new()
	root.add_child(plain)
	var without: Dictionary = record.duplicate(true)
	without["model"] = OverlaySchema.MODEL_BUILT
	plain.build(without, {})
	var plain_names: Array = plain.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
	check(not plain.pieces.is_empty() and not "Model" in plain_names and not "Entrance" in plain_names
		and not plain.has_meta("model"), "with the model \"built\" the tower's own shape stands: %s" % [plain_names])
	plain.free()

	var missing := PortalIcon.new()
	root.add_child(missing)
	var lost: Dictionary = record.duplicate(true)
	lost["model"] = "res://assets/town/meshy-elven/No_Such_Tower.glb"
	missing.build(lost, {})
	var missing_names: Array = missing.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
	check(not missing.pieces.is_empty() and not "Model" in missing_names,
		"a model that does not load leaves the tower's own shape: %s" % [missing_names])
	missing.free()
