# tier: fast
extends "res://tests/test_support.gd"

# The water sheet of a room and its picture (MapTerrain.build_floor_water, WaterShaders.fit_sheet, FloorPicture.attach): the sheet
# waits hidden for the room's picture and is shown when it settles, at once, late, or with no row (full water to the edge); a
# picture that never settles keeps it hidden; the sheet reads the shore from the same texture as the floor; the sea bottom's
# sheet needs no picture; the cover goes to a sheet and never to a sea bottom's floor.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	settles_at_once()
	settles_late()
	settles_without_a_row()
	never_settles()
	shares_the_floor_texture()
	sea_bottom_has_no_picture()
	maps_inputs()
	refits_with_the_floor_kind()
	cover_reaches_sheets_only()
	print("water_sheet_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func sheet_with(picture: FloorPicture) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var material := ShaderMaterial.new()
	sheet.material_override = material
	sheet.visible = false
	picture.attach(material, WaterShaders.fit_sheet.bind(sheet))
	return sheet

func textures() -> FloorTextures:
	var made := FloorTextures.new()
	made.flags = FloorSlots.WHERE_FLAG
	made.where = ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))
	return made

func param(sheet: MeshInstance3D, name: StringName) -> Variant:
	return (sheet.material_override as ShaderMaterial).get_shader_parameter(name)

func settles_at_once() -> void:
	var picture := FloorPicture.new()
	var made: FloorTextures = textures()
	picture.settle(made, null)
	var sheet: MeshInstance3D = sheet_with(picture)
	check(sheet.visible, "a picture settled before the sheet is made shows it at once")
	check_eq(param(sheet, &"has_where"), true, "and the sheet reads the shore")
	sheet.free()

func settles_late() -> void:
	var picture := FloorPicture.new()
	var sheet: MeshInstance3D = sheet_with(picture)
	check(not sheet.visible and picture.wanted(), "a sheet waiting for its picture is hidden")
	check_eq(param(sheet, &"has_where"), null, "and has no shore yet")
	picture.settle(textures(), null)
	check(sheet.visible, "the sheet is shown when the picture settles")
	check_eq(param(sheet, &"has_where"), true, "with the shore")
	check(not picture.wanted(), "and the picture holds no one waiting")
	sheet.free()

func settles_without_a_row() -> void:
	var picture := FloorPicture.new()
	var sheet: MeshInstance3D = sheet_with(picture)
	picture.settle(null, null)
	check(sheet.visible, "a room with no row (edited by hand) shows its water")
	check_eq(param(sheet, &"has_where"), false, "to the edge")
	sheet.free()

func never_settles() -> void:
	var picture := FloorPicture.new()
	var sheet: MeshInstance3D = sheet_with(picture)
	check(not sheet.visible and not picture.settled, "a picture that has not settled keeps the sheet hidden")
	sheet.free()

func shares_the_floor_texture() -> void:
	var picture := FloorPicture.new()
	var floor := ShaderMaterial.new()
	picture.attach(floor)
	var sheet: MeshInstance3D = sheet_with(picture)
	var made: FloorTextures = textures()
	picture.settle(made, null)
	check(floor.get_shader_parameter(&"floor_where") == param(sheet, &"floor_where"), "floor and sheet read the same texture")
	check_eq(floor.get_shader_parameter(&"where_uv"), param(sheet, &"where_uv"), "by the same mapping")
	sheet.free()

func sea_bottom_has_no_picture() -> void:
	var inputs: Dictionary = WaterShaders.sheet_inputs({"caustics": 1.0, "flow_north": Vector4.ZERO}, FloorSlots.UNDERWATER, 0)
	check(not inputs.has(&"room_look") and inputs.has(&"caustics"), "a sea bottom's sheet keeps the plain look with its caustics")
	check(not FloorNumbers.needs_picture({"key": GroundProducer.WATER, "hidden": false, "terrain_type": FloorSlots.UNDERWATER}), "a sea bottom asks for no picture")

func maps_inputs() -> void:
	var colour := Color(0.3, 0.4, 0.5)
	var river: Dictionary = WaterShaders.sheet_inputs({&"ground_color": colour, &"marsh": 0.0}, 4, 0)
	check_eq(river[&"tint"], Vector3(0.3, 0.4, 0.5), "the tint is the ground colour as it is, the sheet works in sRGB")
	check(river[&"room_look"] == true, "water gets the room look")
	check_eq(river[&"rapids"], 0.0, "a river is not rapids")
	check_eq(WaterShaders.sheet_inputs({&"ground_color": colour}, 6, 0)[&"rapids"], 1.0, "rapids are rapids")
	check_eq(WaterShaders.sheet_inputs({&"marsh": 2.0}, 5, 0)[&"peat"], 1.0, "peat is a share")
	check(not WaterShaders.sheet_inputs({&"ground_color": colour}, 0, 0).has(&"room_look"), "dry ground has no room look")

func refits_with_the_floor_kind() -> void:
	var river: Dictionary = WaterShaders.sheet_inputs({}, 4, 0)
	var sandy: Dictionary = WaterShaders.sheet_inputs({}, 4, FloorSlots.BED_CLEAR_KIND)
	var stream: Dictionary = WaterShaders.sheet_inputs({}, 4, FloorSlots.BED_STREAM_KIND)
	check_eq(river[&"shallow_share"], 0.55, "a river over silt shows its bed by half")
	check_eq(sandy[&"shallow_share"], 0.35, "over sand by a third")
	check_eq(stream[&"shallow_share"], 0.18, "over stream gravel by less")
	check_eq(FloorSlots.bed_material(4, 0), "river_bed", "the river's silt bed")
	check_eq(FloorSlots.bed_material(4, FloorSlots.BED_CLEAR_KIND), "sand", "a sand bed")
	check_eq(FloorSlots.bed_material(6, FloorSlots.BED_STREAM_KIND), "wet_gravel", "a gravel bed under rapids")
	check_eq(FloorSlots.bed_material(5, FloorSlots.BED_CLEAR_KIND), "marsh", "a marsh has no other bed")
	check_eq(FloorSlots.bed_material(7, 0), "bottom_pebbles", "the sea bottom's pebbles")

func cover_reaches_sheets_only() -> void:
	var bottom := MapRoomView.new()
	bottom.floor_inputs = {"terrain_type": FloorSlots.UNDERWATER}
	check(GroundCover.floor_material(bottom) == null, "a sea bottom's floor takes no cover")
	check(GroundCover.sheet_material(bottom) == null, "and has no sheet to take it")
	bottom.free()
