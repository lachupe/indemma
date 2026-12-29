# tier: capture
extends "res://tests/test_support.gd"

const EYE := Vector3(0.0, 2.6, 20.0)
const FOCUS := Vector3(0.0, 2.0, 0.0)
const ASIDE := Vector3(-8.0, 2.0, 0.0)
const PAPER := Color(1.0, 0.0, 1.0)
const SEEN_AT_LEAST: int = 40
const HELD_ON_THE_LINE: float = 0.75
const FAR_EYE := Vector3(0.0, 2.6, 40.0)
const BETWEEN: float = 4.8
const HIGH_EYE := Vector3(0.0, 14.0, 16.0)
const LEANS_AWAY := Vector3(0.0, 0.84, -0.54)
const LEANS_TO := Vector3(0.0, 0.54, 0.84)
const HUNG: Dictionary = {"place": "wall", "pieces": [{"procedural": "torch"}]}
const KINDS: Array[String] = ["torch", "lamp", "wall_lantern", "shackles", "vine", "cage", "hanging_roots", "cobweb", "cocoon"]
const STANDING: Dictionary = {"place": "edge", "pieces": [{"procedural": "lamp"}]}

var POSES: Dictionary[String, Basis] = {
	"turned": Basis(Vector3.UP, 2.1),
	"stretched": Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(1.6, 0.8, 1.2)),
	"mirrored": Basis(Vector3.UP, -1.2) * Basis.from_scale(Vector3(-1.0, 1.0, 1.0)),
}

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
	shell.regime = ViewRegime.THIRD
	shell.clear_to(FOCUS)
	await settle(40)
	var drawn: Image = viewport.get_texture().get_image()
	check(seen(drawn, camera, cut) == 0, "a torch whose hold the rock is cut at is not drawn (%d pixels)" % seen(drawn, camera, cut))
	check(seen(drawn, camera, beside) >= SEEN_AT_LEAST, "a torch beside the cut is drawn (%d pixels)" % seen(drawn, camera, beside))
	check(seen(drawn, camera, standing) >= SEEN_AT_LEAST, "a lamp post standing on the floor stays (%d pixels)" % seen(drawn, camera, standing))
	shell.regime = ViewRegime.MAP
	shell.clear_to(FOCUS)
	await settle(10)
	drawn = viewport.get_texture().get_image()
	check(seen(drawn, camera, cut) == 0, "on the map a torch whose hold the cave top is cut at is not drawn (%d pixels)" % seen(drawn, camera, cut))
	shell.clear_to(ASIDE)
	await settle(10)
	drawn = viewport.get_texture().get_image()
	check(seen(drawn, camera, cut) >= SEEN_AT_LEAST, "with the cut moved away the torch is drawn again (%d pixels)" % seen(drawn, camera, cut))
	await ceiling_stays(room, shell, viewport, camera)
	for other: Node3D in [cut, beside, standing]:
		other.visible = false
	await near_wall_goes(shell, viewport, camera)
	await panel_by_regime(shell, viewport, camera)
	shell.regime = ViewRegime.THIRD
	for kind: String in KINDS:
		await goes_whole(room, shell, viewport, camera, kind, "as first drawn")
	for kind: String in KINDS:
		await arrived(kind)
	for kind: String in KINDS:
		await goes_whole(room, shell, viewport, camera, kind, "with its model in")
		for pose: String in POSES:
			await goes_whole(room, shell, viewport, camera, kind, pose, POSES[pose])
	await coated_specks_go(room, shell, viewport, camera)
	var once: WeakRef = twin_of_a_freed_prop(room)
	check(once.get_ref() == null, "a freed prop's own material leaves no twin behind")
	viewport.queue_free()
	end_test(1 if failed else 0)

func goes_whole(room: MapRoomView, shell: CaveShellDraw, viewport: SubViewport, camera: Camera3D, kind: String, when: String,
		pose: Basis = Basis.IDENTITY) -> void:
	var holder := Node3D.new()
	holder.set_meta("hung", true)
	holder.basis = pose
	room.add_child(holder)
	MapProps.dress(holder, PropNames.kind_row(kind), "", {"position": Vector3.ZERO, "yaw": 0.0}, room, false)
	var extent: AABB = holder.get_meta("extent")
	var top: Vector3 = extent.get_center()
	top.y = extent.end.y
	holder.position = camera.position.lerp(FOCUS, HELD_ON_THE_LINE) - holder.basis * top
	shell.clear_to(ASIDE)
	await settle(10)
	var there: int = painted(viewport.get_texture().get_image())
	shell.clear_to(FOCUS)
	await settle(10)
	var left: int = painted(viewport.get_texture().get_image())
	check(there > 0 and left == 0, "a hung %s %s goes whole with the rock (%d pixels beside the cut, %d in it)" % [kind, when, there, left])
	holder.free()

func coated_specks_go(room: MapRoomView, shell: CaveShellDraw, viewport: SubViewport, camera: Camera3D) -> void:
	var holder := Node3D.new()
	holder.set_meta("hung", true)
	holder.set_meta("extent", AABB(Vector3(7.5, -0.5, -0.5), Vector3.ONE))
	holder.basis = Basis(Vector3.UP, PI * 0.5)
	var specks := CPUParticles3D.new()
	specks.amount = 1
	specks.local_coords = false
	specks.gravity = Vector3.ZERO
	specks.preprocess = 0.5
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	specks.mesh = box
	var unseen := StandardMaterial3D.new()
	unseen.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	unseen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	unseen.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	specks.material_override = unseen
	holder.add_child(specks)
	holder.position = camera.position.lerp(FOCUS, HELD_ON_THE_LINE) - holder.basis * Vector3(8.0, 0.5, 0.0)
	room.add_child(holder)
	RockHeld.hold(holder, room)
	specks.material_overlay = RockHeld.overlay(specks, IceCoat.material(1.0))
	shell.clear_to(ASIDE)
	await settle(30)
	var there: int = painted(viewport.get_texture().get_image())
	shell.clear_to(FOCUS)
	await settle(10)
	var left: int = painted(viewport.get_texture().get_image())
	check(there > 0 and left == 0, "the ice on a hung fire's specks goes with the rock (%d pixels beside the cut, %d in it)" % [there, left])
	holder.free()

func ceiling_stays(room: MapRoomView, shell: CaveShellDraw, viewport: SubViewport, camera: Camera3D) -> void:
	camera.look_at_from_position(FAR_EYE, FOCUS)
	var walled: Node3D = prop(room, HUNG, Vector3(-BETWEEN, 0.0, 10.0))
	var overhead: Node3D = prop(room, HUNG, Vector3(BETWEEN, 0.0, 10.0))
	overhead.set_meta("anchor", "ceiling")
	RockHeld.hold(overhead, room)
	shell.regime = ViewRegime.THIRD
	shell.clear_to(FOCUS)
	await settle(10)
	var drawn: Image = viewport.get_texture().get_image()
	check(seen(drawn, camera, walled) == 0, "a wall torch inside the walls' wider cut goes (%d pixels)" % seen(drawn, camera, walled))
	check(seen(drawn, camera, overhead) >= SEEN_AT_LEAST, "a ceiling torch the cave top's cut does not reach stays with its ceiling (%d pixels)" % seen(drawn, camera, overhead))
	walled.free()
	overhead.free()
	camera.look_at_from_position(EYE, FOCUS)

func near_wall_goes(shell: CaveShellDraw, viewport: SubViewport, camera: Camera3D) -> void:
	camera.look_at_from_position(HIGH_EYE, FOCUS)
	shell.regime = ViewRegime.MAP
	var near: Vector3 = HIGH_EYE.lerp(FOCUS, HELD_ON_THE_LINE)
	var beyond: Vector3 = FOCUS + (FOCUS - HIGH_EYE).normalized() * 3.0
	for wall: Array in [[near, LEANS_AWAY, false, "a near wall's face leaning into view between the eye and the figure is not drawn"],
			[near, LEANS_TO, true, "a face turned to the eye there is drawn"], [beyond, LEANS_TO, true, "a wall beyond the figure is drawn"]]:
		var face: MeshInstance3D = wall_face(wall[0], wall[1], shell.material_of("808080"))
		viewport.add_child(face)
		shell.clear_to(FOCUS)
		await settle(10)
		var at := Vector2i(camera.unproject_position(wall[0]))
		var colour: Color = viewport.get_texture().get_image().get_pixelv(at)
		var drawn: bool = absf(colour.r - PAPER.r) + absf(colour.g - PAPER.g) + absf(colour.b - PAPER.b) > 0.1
		check(drawn == bool(wall[2]), "on the map %s (%s at %s)" % [wall[3], colour, at])
		face.free()
	var late: MeshInstance3D = wall_face(near, LEANS_TO, shell.top_of("808080"))
	viewport.add_child(late)
	shell.clear_to(FOCUS)
	await settle(10)
	var spot := Vector2i(camera.unproject_position(near))
	var through: Color = viewport.get_texture().get_image().get_pixelv(spot)
	check(not marked(through), "on the map a cave top first made after the cut moved is cut like any other (%s at %s)" % [through, spot])
	late.free()
	camera.look_at_from_position(EYE, FOCUS)

func panel_by_regime(shell: CaveShellDraw, viewport: SubViewport, camera: Camera3D) -> void:
	var step: Dictionary = {"blind_low": Vector2(MapRoomView.SHELL_MOUTH, MapRoomView.SHELL_ROCK_TOP)}
	var panel: MeshInstance3D = RoomFaces.blind_rock(Vector3.FORWARD, Vector3.ZERO, Vector3(0.0, 1.0 + MapRoomView.SHELL_MOUTH, 6.0), 0.0, Color.WHITE,
		RoomFaces.BLIND_BACK, 1.0, Color.TRANSPARENT, 0.0, RoomFaces.blind_low(step))
	viewport.add_child(panel)
	for row: Array in [[ViewRegime.MAP, false], [ViewRegime.THIRD, true], [ViewRegime.EYES, true]]:
		shell.regime = row[0]
		shell.clear_to(ASIDE)
		await settle(10)
		var drawn: Image = viewport.get_texture().get_image()
		var under := Vector2i(camera.unproject_position(Vector3(0.0, 1.0, 0.0)))
		var over := Vector2i(camera.unproject_position(Vector3(0.0, 4.5, 0.0)))
		check(marked(drawn.get_pixelv(under)), "a cave's dark panel is drawn under the low rock (%s)" % row[0])
		check(marked(drawn.get_pixelv(over)) == bool(row[1]), "a cave's dark panel %s over the low rock (%s)" % ["is drawn" if row[1] else "is not drawn", row[0]])
	panel.free()

func wall_face(centre: Vector3, normal: Vector3, material: Material) -> MeshInstance3D:
	var up: Vector3 = normal.cross(Vector3.RIGHT)
	var corners: Array[Vector3] = [centre - Vector3.RIGHT - up, centre - Vector3.RIGHT + up, centre + Vector3.RIGHT + up, centre + Vector3.RIGHT - up]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for index: int in [0, 1, 2, 0, 2, 3]:
		points.append(corners[index])
		normals.append(normal.normalized())
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var face := MeshInstance3D.new()
	face.mesh = mesh
	face.material_override = material
	return face

func arrived(kind: String) -> void:
	for piece: Dictionary in TypedRead.arr_of(PropNames.kind_row(kind).get("pieces", [])):
		if not piece.has("model"):
			continue
		var turns: int = 0
		while KitLoad.is_stand_in(NatureMeshes.installed(str(piece["model"]))) and turns < 600:
			turns += 1
			await settle(1)
		check(not KitLoad.is_stand_in(NatureMeshes.installed(str(piece["model"]))), "the model of a %s loads" % kind)

func prop(room: MapRoomView, spec: Dictionary, at: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	room.add_child(holder)
	MapProps.dress(holder, spec, "", {"position": at, "yaw": 0.0}, room, false)
	return holder

func twin_of_a_freed_prop(room: MapRoomView) -> WeakRef:
	var holder := Node3D.new()
	holder.set_meta("hung", true)
	holder.set_meta("extent", AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE))
	var shape := MeshInstance3D.new()
	shape.mesh = BoxMesh.new()
	shape.material_override = StandardMaterial3D.new()
	holder.add_child(shape)
	room.add_child(holder)
	RockHeld.hold(holder, room)
	var made: WeakRef = weakref(shape.material_override)
	holder.free()
	return made

func seen(image: Image, camera: Camera3D, holder: Node3D) -> int:
	var extent: AABB = holder.get_meta("extent")
	var box := Rect2(camera.unproject_position(holder.to_global(extent.get_endpoint(0))), Vector2.ZERO)
	for end: int in range(1, 8):
		box = box.expand(camera.unproject_position(holder.to_global(extent.get_endpoint(end))))
	var found: int = 0
	for x: int in range(maxi(0, int(box.position.x)), mini(image.get_width(), int(box.end.x) + 1)):
		for y: int in range(maxi(0, int(box.position.y)), mini(image.get_height(), int(box.end.y) + 1)):
			if marked(image.get_pixel(x, y)):
				found += 1
	return found

func painted(image: Image) -> int:
	var found: int = 0
	for x: int in range(image.get_width()):
		for y: int in range(image.get_height()):
			if marked(image.get_pixel(x, y)):
				found += 1
	return found

func marked(pixel: Color) -> bool:
	return absf(pixel.r - PAPER.r) + absf(pixel.g - PAPER.g) + absf(pixel.b - PAPER.b) > 0.3
