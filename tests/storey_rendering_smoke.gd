# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, name: String, terrain: String, description: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": [description]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "t-N1"}, "The Road", "ROAD")
	var defs: Dictionary = {
		"N1": [[0, 0, 0], "CITY", {"west": "1", "east": "N2", "south": "R1"}, "A stone lane under the open sky."],
		"N2": [[1, 0, 0], "CITY", {"west": "N1", "east": "T0", "south": "H"}, "A stone lane under the open sky."],
		"H": [[1, 1, 0], "INDOORS", {"north": "N2", "south": "S2"}, "Inside a roofed stable built over the river."],
		"S2": [[1, 2, 0], "CITY", {"north": "H", "west": "S1"}, "A stone lane under the open sky."],
		"S1": [[0, 2, 0], "CITY", {"east": "S2"}, "A stone lane under the open sky."],
		"R1": [[0, 1, -1], "WATER", {"north": "N1", "east": "R2"}, "The river flows under the open sky between stone banks."],
		"R2": [[1, 1, -1], "WATER", {"west": "R1"}, "The river flows under the open sky beneath the house above."],
		"T0": [[2, 0, 0], "INDOORS", {"west": "N2", "up": "T1"}, "Under a guard tower."],
		"T1": [[2, 0, 1], "INDOORS", {"down": "T0"}, "The upper room of the guard tower."],
	}
	var positions: Dictionary = {}
	var rooms: Array[String] = []
	for key: String in defs:
		var row: Array = defs[key]
		var at: Array = row[0]
		var ways: Dictionary = {}
		for direction: String in row[2]:
			var to: String = str(row[2][direction])
			ways[direction] = to if to == "1" else "t-" + to
		add_room(map, "t-" + key, Vector3i(10 + int(at[0]), int(at[1]), int(at[2])), ways, "town %s" % key, str(row[1]), str(row[3]))
		positions["t-" + key] = {"local": {"space": "town", "at": at, "origin": "hand"}}
		rooms.append("t-" + key)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": rooms, "front": "1 east", "origin": "hand",
		"display": "instance", "name": "town"}}), null, positions)
	return map

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for _frame: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

func read_cut_y(mesh: GeometryInstance3D) -> float:
	var value: Variant = mesh.get_instance_shader_parameter(&"cut_y")
	if value is float or value is int:
		var out: float = value
		return out
	return WallFade.STOREY_UNCUT

func meta_bool(node: Node, key: StringName) -> bool:
	var value: Variant = node.get_meta(key, false)
	if value is bool:
		var out: bool = value
		return out
	return false

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check_eq(BakedFixture.layout(map, overlay), "", "made-up multi-storey town layout is baked")
	app.window.configure(map, overlay, "t-N1")

	await go("t-T1")
	var window: MapWindow = app.window
	var upper: MapRoomView = window.views.get("t-T1")
	var lower: MapRoomView = window.views.get("t-T0")
	check(upper != null and lower != null, "standing on upper tower room draws both upper and lower storeys")
	var tall_palette := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(4.0, 9.0, 4.0)
	tall_palette.mesh = box_mesh
	tall_palette.position = Vector3(0.0, 4.5, 0.0)
	tall_palette.material_override = Palette.shade(null, Color.WHITE, 1.0)
	lower.add_child(tall_palette)

	var tall_plain := MeshInstance3D.new()
	tall_plain.mesh = box_mesh
	tall_plain.position = Vector3(2.0, 4.5, 0.0)
	tall_plain.material_override = StandardMaterial3D.new()
	lower.add_child(tall_plain)

	window.wall_fade.forget_covers()
	for _frame: int in range(4):
		await process_frame
	var expected_cut: float = upper.global_position.y - WallFade.STOREY_CUT_MARGIN
	check(window.wall_fade.cut_rooms.has("t-T0") and is_equal_approx(window.wall_fade.cut_rooms["t-T0"], expected_cut),
		"lower room t-T0 receives storey cut %.2f below upper floor" % expected_cut)
	check(is_equal_approx(read_cut_y(tall_palette), expected_cut),
		"lower storey palette model is clipped at upper floor %.2f (got %.2f)" % [expected_cut, read_cut_y(tall_palette)])
	check(not tall_plain.visible, "lower storey non-palette mesh protruding into upper room is hidden")

	var lower_kit_tile := Node3D.new()
	var lower_kit_holder := Node3D.new()
	lower_kit_holder.set_meta("rooms", PackedStringArray(["t-T0"]))
	var lower_kit_mesh := MultiMeshInstance3D.new()
	lower_kit_mesh.material_override = Palette.shade(null, Color.WHITE, 1.0)
	lower_kit_mesh.set_meta("opaque_material", lower_kit_mesh.material_override)
	lower_kit_holder.add_child(lower_kit_mesh)
	lower_kit_tile.add_child(lower_kit_holder)
	root.add_child(lower_kit_tile)
	SideKitDraw.fade({0: lower_kit_tile}, null, Vector3.ZERO, true, {}, map.layout, {}, window.wall_fade.cut_rooms)
	check(is_equal_approx(read_cut_y(lower_kit_mesh), expected_cut),
		"lower storey kit wall receives cut_y %.2f" % expected_cut)
	SideKitDraw.fade({0: lower_kit_tile}, null, Vector3.ZERO, true, {}, map.layout, {}, {})
	check(read_cut_y(lower_kit_mesh) > 1.0e5, "lower storey kit wall cut_y clears when upper storey is gone")
	lower_kit_tile.queue_free()

	await go("t-T0")
	var lower_back: MapRoomView = window.views.get("t-T0")
	check(not window.wall_fade.cut_rooms.has("t-T0"), "going down to t-T0 clears its storey cut")
	if lower_back != null and is_instance_valid(tall_palette) and lower_back.is_ancestor_of(tall_palette):
		check(read_cut_y(tall_palette) > 1.0e5, "going down restores lower storey palette model cut_y")
		check(tall_plain.visible, "going down restores lower storey non-palette mesh visibility")

	await go("t-R2")
	check(window.wall_fade.over_rooms.has("t-H"), "standing in river t-R2 below house t-H marks t-H in over_rooms")
	var house_view: MapRoomView = window.views.get("t-H")
	check(house_view != null and meta_bool(house_view, &"deck_faded"), "house t-H view above figure is deck_faded")
	var house_key: String = window.buildings.key_of("t-H")
	var house_roof: MapRoof = window.roofing.roofs.get(house_key)
	check(house_roof != null and not house_roof.visible, "roof of house t-H above figure is taken off")

	var upper_kit_tile := Node3D.new()
	var upper_kit_holder := Node3D.new()
	upper_kit_holder.set_meta("rooms", PackedStringArray(["t-H"]))
	var upper_kit_mesh := MultiMeshInstance3D.new()
	var opaque_mat: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0)
	upper_kit_mesh.material_override = opaque_mat
	upper_kit_mesh.set_meta("opaque_material", opaque_mat)
	upper_kit_holder.add_child(upper_kit_mesh)
	upper_kit_tile.add_child(upper_kit_holder)
	root.add_child(upper_kit_tile)
	SideKitDraw.fade({0: upper_kit_tile}, null, Vector3.ZERO, true, {}, map.layout, window.wall_fade.over_rooms, {})
	check(meta_bool(upper_kit_holder, &"over_deck"), "kit wall of house t-H above figure is marked over_deck")
	check(upper_kit_mesh.material_override != opaque_mat and upper_kit_mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"kit wall of house t-H above figure is faded with shadows off")
	SideKitDraw.fade({0: upper_kit_tile}, null, Vector3.ZERO, true, {}, map.layout, {}, {})
	check(not meta_bool(upper_kit_holder, &"over_deck") and upper_kit_mesh.material_override == opaque_mat,
		"kit wall of house t-H restores opaque material when no longer over figure")
	upper_kit_tile.queue_free()

	await go("t-R1")
	check(not window.wall_fade.over_rooms.has("t-H"), "moving beside house t-H clears it from over_rooms")
	house_roof = window.roofing.roofs.get(house_key)
	check(house_roof != null and house_roof.visible, "roof of house t-H returns when figure moves beside it")

	print("Storey rendering smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
