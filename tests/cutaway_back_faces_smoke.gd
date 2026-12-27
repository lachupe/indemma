# tier: capture
extends "res://tests/test_support.gd"

const EYE := Vector3(0.0, 0.0, 5.0)
const APART: float = 1.2
const HALF: float = 0.8
const STONE := Color(0.6, 0.55, 0.48)
const LIT_AT_LEAST: float = 0.15
const SAME_WITHIN: float = 0.05

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	built_faces_point_as_their_normals()
	if DisplayServer.get_name() == "headless":
		print("cutaway_back_faces_smoke: the lighting is NOT checked without a renderer (%s)" % DisplayServer.get_name())
	else:
		await back_face_is_lit_as_it_is_seen()
	end_test(1 if failed else 0)

func back_face_is_lit_as_it_is_seen() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.look_at_from_position(EYE, Vector3.ZERO)
	camera.current = true
	viewport.add_child(DirectionalLight3D.new())
	var material: ShaderMaterial = Palette.both(Palette.shade(null, STONE, 1.0, 0.0, Palette.DETAIL_NONE))
	var toward := face(Vector3(-APART, 0.0, 0.0), Vector3.BACK)
	var away := face(Vector3(APART, 0.0, 0.0), Vector3.FORWARD)
	for wall: MeshInstance3D in [toward, away]:
		wall.material_override = material
		viewport.add_child(wall)
	await settle(30)
	var drawn: Image = viewport.get_texture().get_image()
	var front: float = drawn.get_pixelv(Vector2i(camera.unproject_position(Vector3(-APART, 0.0, 0.0)))).get_luminance()
	var back: float = drawn.get_pixelv(Vector2i(camera.unproject_position(Vector3(APART, 0.0, 0.0)))).get_luminance()
	check(front > LIT_AT_LEAST, "a face turned to the eye and the light is lit (%.3f)" % front)
	check(absf(front - back) < SAME_WITHIN, "the back of a wall seen with the light behind the eye is lit as a face turned there (%.3f against %.3f)" % [back, front])
	viewport.queue_free()

func face(middle: Vector3, front_to: Vector3) -> MeshInstance3D:
	var across: Vector3 = front_to.cross(Vector3.UP) * HALF
	var up: Vector3 = Vector3.UP * HALF
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	MapRoof.facing_quad(surface, middle - across - up, middle + across - up, middle + across + up, middle - across + up, front_to)
	var made := MeshInstance3D.new()
	made.mesh = surface.commit()
	return made

func built_faces_point_as_their_normals() -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for out: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var side: Vector3 = out.cross(Vector3.UP if absf(out.y) < 0.5 else Vector3.RIGHT)
		var other: Vector3 = out.cross(side)
		MapRoof.facing_quad(sheet, out - side - other, out + side - other, out + side + other, out - side + other, out)
	agree(sheet.commit(), "faces built toward a side")
	var drum := SurfaceTool.new()
	drum.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	MapRoof.add_dome(drum, cap, Vector3.ZERO, 3.0, 0.0, 2.0)
	agree(drum.commit(), "a dome's drum")
	agree(cap.commit(), "a dome's cap")
	for ridge_x: bool in [false, true]:
		var roof := MapRoof.new()
		roof.anchor_id = "cutaway-back-faces-smoke"
		roof.covering = "slate"
		root.add_child(roof)
		var cells: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)]
		var present: Dictionary[Vector3i, bool] = {}
		var eaves: Dictionary[Vector3i, Array] = {}
		for cell: Vector3i in cells:
			present[cell] = true
			eaves[cell] = [true, true, true, true]
		roof.build_plain_roof(cells, present, eaves, cells[0], ridge_x, {"roof": Color.GRAY, "gable": Color.GRAY})
		for piece: MeshInstance3D in roof.pieces:
			agree(piece.mesh, "a plain roof's %s" % piece.name)
		roof.free()
	var rim := PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2), Vector2(-2, -2)])
	var slope := func(at: Vector2) -> float: return at.x * 2.0
	agree(ModelFooting.house_skirt(rim, 0.0, slope, 0.25), "a house's foundation")

func agree(mesh: Mesh, what: String) -> void:
	var total: int = 0
	var wrong: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if index.is_empty():
			index = PackedInt32Array(range(points.size()))
		for i: int in range(0, index.size(), 3):
			var front: Vector3 = (points[index[i + 2]] - points[index[i]]).cross(points[index[i + 1]] - points[index[i]])
			if front.length_squared() < 0.000001:
				continue
			total += 1
			if front.dot(normals[index[i]]) <= 0.0:
				wrong += 1
	check(total > 0 and wrong == 0, "%s: all %d triangles turn their front to their normal's side (%d do not)" % [what, total, wrong])
