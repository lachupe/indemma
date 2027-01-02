# tier: capture xvfb --rendering-method forward_plus --rendering-driver vulkan
extends "res://tests/test_support.gd"

const SIDE: int = 128
const PRESSES: Array[Vector3] = [Vector3.ONE, Vector3(1.0, 1.0, 0.25), Vector3(0.4, 1.0, 1.0), Vector3(1.0, 2.0, 0.5)]
const TURNS: Array[float] = [0.3, -0.3]
const ALIKE: float = 0.02

func _initialize() -> void: call_deferred("run")

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the light on a piece needs a rendering device (%s)" % DisplayServer.get_name())
		return
	for look: ShaderMaterial in [RockSkin.shared(Color(0.5, 0.5, 0.5)), Palette.shade(null, Color(0.5, 0.5, 0.5))]:
		for press: Vector3 in PRESSES:
			for turn: float in TURNS:
				var pose := Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(press), Vector3.ZERO)
				var alone: float = await light_on(alone_at(pose), look)
				var instanced: float = await light_on(instanced_at(pose), look)
				check(alone > ALIKE * 2.0, "the lamp reaches the piece pressed by %s, turned %.1f: %.3f" % [press, turn, alone])
				check(absf(alone - instanced) <= ALIKE, "a piece pressed by %s, turned %.1f, is lit as one of many (%.3f) as it is alone (%.3f)"
					% [press, turn, instanced, alone])
	end_test(0)

func slab() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3(1.0, 0.0, 1.0).normalized())
	for at: Vector3 in [Vector3(-1.0, 1.0, 1.0), Vector3(1.0, 1.0, -1.0), Vector3(1.0, -1.0, -1.0),
			Vector3(-1.0, 1.0, 1.0), Vector3(1.0, -1.0, -1.0), Vector3(-1.0, -1.0, 1.0)]:
		tool.add_vertex(at)
	return tool.commit()

func alone_at(pose: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = slab()
	node.transform = pose
	return node

func instanced_at(pose: Transform3D) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true
	node.multimesh.mesh = slab()
	node.multimesh.instance_count = 1
	node.multimesh.set_instance_transform(0, pose)
	node.multimesh.set_instance_color(0, Color.WHITE)
	return node

func light_on(piece: GeometryInstance3D, look: ShaderMaterial) -> float:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIDE, SIDE)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(0.0, -25.0, 0.0)
	viewport.add_child(lamp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.5
	camera.position = Vector3(0.0, 0.0, 10.0)
	viewport.add_child(camera)
	piece.material_override = look
	viewport.add_child(piece)
	root.add_child(viewport)
	await settle(4)
	var image: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	return image.get_pixel(0, 0).get_luminance()
