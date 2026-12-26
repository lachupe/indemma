# tier: capture
extends "res://tests/test_support.gd"

const EYE := Vector3(0.0, 2.6, 20.0)
const FOCUS := Vector3(0.0, 2.0, 0.0)
const PAPER := Color(1.0, 0.0, 1.0)
const SEEN_AT_LEAST: int = 40
const HUNG: Dictionary = {"place": "wall", "pieces": [{"procedural": "torch"}]}
const STANDING: Dictionary = {"place": "edge", "pieces": [{"procedural": "lamp"}]}

var failed: bool = false

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the cut is made by shaders, which draw only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = PAPER
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.look_at_from_position(EYE, FOCUS)
	camera.fov = 40.0
	camera.current = true
	var shell := CaveShellDraw.new()
	viewport.add_child(shell)
	shell.material_of("#808080")
	var room := MapRoomView.new()
	room.set_meta(CaveRoomField.SHELL, true)
	viewport.add_child(room)
	var cut: Node3D = prop(room, HUNG, Vector3(0.0, 0.0, 5.0))
	var beside: Node3D = prop(room, HUNG, Vector3(6.0, 0.0, 5.0))
	var standing: Node3D = prop(room, STANDING, Vector3(-1.6, 0.0, 5.0))
	shell._regime = ViewRegime.THIRD
	shell.clear_to(FOCUS)
	await settle(40)
	var drawn: Image = viewport.get_texture().get_image()
	var radius: float = CaveShellDraw.third_cut(EYE.distance_to(FOCUS))
	var iron := cut.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var twin := iron.material_override as ShaderMaterial
	check(twin != null and twin.get_shader_parameter("cut_radius") is float and is_equal_approx(twin.get_shader_parameter("cut_radius"), radius),
		"clear_to reaches the material of a prop held by the rock")
	check(twin != null and twin.get_shader_parameter("cut_focus") is Vector3 and twin.get_shader_parameter("cut_focus") == FOCUS, "clear_to hands the held prop the look-at point")
	check(seen(drawn, camera, cut) == 0, "a torch whose hold the rock is cut at is not drawn (%d pixels)" % seen(drawn, camera, cut))
	check(seen(drawn, camera, beside) >= SEEN_AT_LEAST, "a torch beside the cut is drawn (%d pixels)" % seen(drawn, camera, beside))
	check(seen(drawn, camera, standing) >= SEEN_AT_LEAST, "a lamp post standing on the floor stays (%d pixels)" % seen(drawn, camera, standing))
	shell._regime = ViewRegime.MAP
	shell.clear_to(FOCUS)
	await settle(10)
	drawn = viewport.get_texture().get_image()
	check(seen(drawn, camera, cut) >= SEEN_AT_LEAST, "with no cut the torch is drawn again (%d pixels)" % seen(drawn, camera, cut))
	viewport.queue_free()
	end_test(1 if failed else 0)

func prop(room: MapRoomView, spec: Dictionary, at: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	room.add_child(holder)
	MapProps.dress(holder, spec, "", {"position": at, "yaw": 0.0}, room, false)
	return holder

func seen(image: Image, camera: Camera3D, holder: Node3D) -> int:
	var extent: AABB = holder.get_meta("extent")
	var box := Rect2(camera.unproject_position(holder.to_global(extent.get_endpoint(0))), Vector2.ZERO)
	for end: int in range(1, 8):
		box = box.expand(camera.unproject_position(holder.to_global(extent.get_endpoint(end))))
	var found: int = 0
	for x: int in range(maxi(0, int(box.position.x)), mini(image.get_width(), int(box.end.x) + 1)):
		for y: int in range(maxi(0, int(box.position.y)), mini(image.get_height(), int(box.end.y) + 1)):
			var pixel: Color = image.get_pixel(x, y)
			if absf(pixel.r - PAPER.r) + absf(pixel.g - PAPER.g) + absf(pixel.b - PAPER.b) > 0.3:
				found += 1
	return found
