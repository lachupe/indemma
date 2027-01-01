# tier: fast
extends "res://tests/test_support.gd"

const ROCK: String = "6b5a48"
const GRAVEL: int = 10

var failed: bool = false

func run() -> void:
	every_laid_floor_has_its_material()
	a_laid_floor_is_drawn_as_a_room_s_and_opens_as_the_shell()
	a_laid_batch_goes_with_the_floor()
	end_test(1 if failed else 0)

func every_laid_floor_has_its_material() -> void:
	var held: Dictionary = TypedRead.dict(FloorSlots.table(), "materials")
	for at: int in CaveShellMeshes.LAID.size():
		var floor: String = CaveShellMeshes.LAID[at]
		var batch: int = CaveShellMeshes.batch_of("cave|floor " + floor)
		check_eq(batch, CaveShellMeshes.LAID_FROM + at, "the batch of a %s floor" % floor)
		check_eq(CaveShellMeshes.laid_of(batch), floor, "and back")
		check(CaveShellMeshes.is_floor(batch), "%s is stood on" % floor)
		if floor in FloorLook.named_floors():
			a_picture_is_laid_as_in_a_room(floor)
			continue
		check(held.has(floor), "the floor table holds %s" % floor)
		var inputs: Dictionary = FloorSlots.laid_inputs(floor)
		check_eq(FloorSlots.own_material(FloorSlots.PAVING, int(inputs.get("floor_kind", 0)), int(inputs.get("culture_floor", 0))), floor,
			"%s is the floor its numbers ask for" % floor)
	for named: String in FloorLook.named_floors():
		check(named in CaveShellMeshes.LAID, "the named floor %s can be laid" % named)
	check_eq(CaveShellMeshes.batch_of("cave|floor"), CaveShellMeshes.FLOOR, "the shell's own floor stays its own batch")
	check_eq(CaveShellMeshes.batch_of("cave|floor nothing"), -1, "a floor the game does not know is no batch")
	check_eq(CaveShellMeshes.laid_of(CaveShellMeshes.END_HIGH), "", "a batch of rock is no laid floor")
	for batch: int in CaveShellMeshes.LAID_FROM:
		check_eq(CaveShellMeshes.is_floor(batch), batch == CaveShellMeshes.FLOOR, "only the floor of the rock's batches is stood on (%d)" % batch)

func a_picture_is_laid_as_in_a_room(floor: String) -> void:
	var laid: ShaderMaterial = CaveShellDraw.laid_floor(floor)
	var scale: Vector2 = CultureFloors.picture_scale("", floor)
	check(CultureFloors.picture_of("", floor) != null, "%s has its picture" % floor)
	check_eq(laid.get_shader_parameter("culture_floor_picture"), CultureFloors.picture_of("", floor), "%s is drawn with it" % floor)
	check_eq(laid.get_shader_parameter("culture_on"), true, "%s is a picture's floor" % floor)
	check_eq(Vector2(laid.get_shader_parameter("culture_floor_tile"), laid.get_shader_parameter("culture_floor_level")), scale, "%s keeps its width and light" % floor)
	check_eq(laid.get_shader_parameter("map_origin"), Vector2.ZERO, "%s lies on the world's own grid, as a room's does" % floor)

func a_laid_floor_is_drawn_as_a_room_s_and_opens_as_the_shell() -> void:
	var draw := CaveShellDraw.new()
	root.add_child(draw)
	var batch: int = CaveShellMeshes.batch_of("cave|floor gravel")
	var laid := draw.material_for(batch, ROCK) as ShaderMaterial
	var built: ShaderMaterial = RoomAttach.ground_material(null, {"terrain_type": FloorSlots.PAVING, "floor_kind": GRAVEL,
		"ground_color": Color(Vocab.ground_colour("CITY"))})
	for name: String in ["slot_tile", "slot_more", "slot_base", "slot_tint", "slot_wet", "floor_look", "floor_slope", "floor_stain"]:
		check_eq(laid.get_shader_parameter(name), built.get_shader_parameter(name), "a laid gravel floor has a gravel room's %s" % name)
	check_eq(laid.get_shader_parameter("room_scale"), Vector2.ONE, "at the world's scale")
	check(laid.shader == CaveShellDraw.LAID_SHADER, "on the shell's own floor shader")
	check(draw.material_for(batch, "ffffff") == laid, "one material serves every place")
	check(draw.material_for(CaveShellMeshes.FLOOR, ROCK) == draw.ground_of(ROCK), "the shell's own floor keeps its rock")
	var names: Array = laid.shader.get_shader_uniform_list().map(func(each: Dictionary) -> String: return str(each["name"]))
	for name: String in ["floor_holes", "floor_hole_count", "secret_cuts", "secret_cut_count", "shell_cells_on", "shell_levels"]:
		check(name in names, "the laid floor's shader has %s" % name)
	draw.set_secret_cuts(PackedVector4Array([Vector4(0.0, 0.0, 4.0, 4.0)]), PackedFloat32Array([0.0]))
	check_eq(int(laid.get_shader_parameter("secret_cut_count")), 1, "a patch opens the laid floor under it")
	var patch := draw.material_for(batch, ROCK + CaveShellDraw.UNCUT) as ShaderMaterial
	check(patch != laid and patch.get_shader_parameter("secret_cut_count") == null, "a patch's own laid floor is not opened")
	draw.queue_free()

func a_laid_batch_goes_with_the_floor() -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	var batch: int = CaveShellMeshes.batch_of("cave|floor gravel")
	var meshes: Array = CaveShellMeshes.meshes_of([[CaveShellMeshes.FLOOR, arrays], [batch, arrays], [CaveShellMeshes.HIGH, arrays]])
	check_eq(meshes[0][1], PackedInt32Array([CaveShellMeshes.FLOOR, batch]), "the laid floor is drawn with the floor, from every view")
	check_eq(meshes[1][1], PackedInt32Array([CaveShellMeshes.HIGH]), "and not with what only shows inside")
	check(CaveShellDraw.shape_of([batch, arrays]).begins_with("laid"), "its shader is warmed ahead")
	check((CaveShellDraw.warm_piece([batch, arrays]).material_override as ShaderMaterial).shader == CaveShellDraw.LAID_SHADER, "with the laid floor's own")
