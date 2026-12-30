extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GROUND: Shader = preload("res://tools/house_lab/ring_ground.gdshader")
const EYE: float = 1.7
const SPAN: int = 130
const STEP: float = 2.0

var stage := Node3D.new()
var standing: Array[Node3D] = []
var triangles: int = 0
var views: Array[String] = []

const ROOMS: Array = [
	["120888", "862377", 150.0], ["104747", "15259163", 150.0], ["10232", "352456", 150.0], ["18593", "5992956", 150.0], ["15924", "11348862", 150.0],
	["14099", "10703140", 150.0], ["15953", "196301", 150.0], ["15970", "10396004", 150.0], ["116735", "10840053", 180.0], ["116722", "8345481", 150.0],
]
const APART: float = 40.0
const ASPECT: float = 1.6
const SUN_TURN: float = 150.0
const GROWN_TREE: float = 6.0
const WHOLE_FOV: float = 52.0
const WHOLE_LIFT: float = 1.8
const WHOLE_NEAR: float = 8.0
const WHOLE_FAR: float = 12.0
const PLAY_FOV: float = 40.0
const PLAY_PITCH: float = 0.8
const PLAY_SHARE: float = 1.0 / 3.0
const IN_PICTURE: float = 0.92


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if not HeadlessWorld.require_drawing("plain_view"):
		quit(2)
		return
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	DirAccess.make_dir_recursive_absolute(out)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	root.add_child(stage)
	var lighting := MapLighting.new()
	stage.add_child(lighting)
	lay_land()
	stand_pieces()
	var camera := Camera3D.new()
	camera.far = 900.0
	stage.add_child(camera)
	camera.current = true
	lighting.frame(20.0, 25.0, true)
	for lamp: String in HeadlessWorld.values("lamp"):
		var said: PackedFloat64Array = lamp.split_floats(",")
		var fire := OmniLight3D.new()
		fire.position = Vector3(said[0], said[1], said[2])
		fire.light_color = Color(1.0, 0.62, 0.3)
		fire.light_energy = said[3]
		fire.omni_range = said[4]
		stage.add_child(fire)
	for _frame: int in 30:
		await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED
	for view: String in views:
		var said: PackedFloat64Array = view.get_slice(":", 1).split_floats(",")
		var turned: float = said[5] if said.size() > 5 else 0.0
		lighting.sun.rotation_degrees = Vector3(-38.0, turned, 0.0)
		camera.fov = said[7] if said.size() > 7 else WHOLE_FOV
		camera.position = Vector3(said[0], EYE + (said[6] if said.size() > 6 else 0.0), said[1])
		camera.look_at(Vector3(said[2], said[3], said[4]), Vector3.UP)
		lighting.sun.directional_shadow_max_distance = 130.0
		for _frame: int in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture: String = "%s/%s.png" % [out, view.get_slice(":", 0)]
		root.get_texture().get_image().save_png(picture)
		var seen: int = primitives()
		for node: Node3D in standing:
			node.visible = false
		for _frame: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var bare: int = primitives()
		for node: Node3D in standing:
			node.visible = true
		print("wrote %s; CHECK view %s house triangles drawn %d (frame %d, ground %d)" % [picture, view.get_slice(":", 0), seen - bare, seen, bare])
	print("CHECK plain_view done, %d triangles, texture memory %d MB" % [triangles, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20])
	quit(0)


func primitives() -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)


func lay_land() -> void:
	var wide: int = SPAN + 1
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	for j: int in wide:
		for i: int in wide:
			var at: int = j * wide + i
			points.append(Vector3((i - SPAN / 2.0) * STEP, 0.0, (j - SPAN / 2.0) * STEP))
			if i > 0 and j > 0:
				order.append_array([at - wide - 1, at - wide, at, at - wide - 1, at, at - 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: int in points.size():
		tool.set_color(Color(0.0, 0.0, 0.0))
		tool.add_vertex(points[at])
	for at: int in order:
		tool.add_index(at)
	tool.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	var maps: Dictionary = {}
	for parameter: String in LandTable.GROUND_MAPS:
		maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
	ground.material_override = MaterialLibrary.shaded_with(GROUND, maps)
	stage.add_child(ground)


func stand_pieces() -> void:
	var room := MapRoomView.new()
	var colours: Array = Palette.for_room({})
	room.kit_tint = colours[0]
	room.kit_saturation = float(colours[1])
	var read: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/layout_hand.json")))
	var rooms: Dictionary = TypedRead.dict_of(read.get("rooms"))
	var order: int = 0
	for row: Array in ROOMS:
		var label: String = str(row[0])
		var middle := Vector3((order % 5 - 2) * APART, 0.0, (floori(order / 5.0) - 0.5) * APART)
		order += 1
		var entry: Dictionary = TypedRead.dict_of(rooms.get(RoomKey.server(str(row[1]))))
		var ruin := AABB()
		for said: Variant in TypedRead.arr(entry, "hand"):
			var drawn: AABB = stand_item(label, middle, TypedRead.dict_of(said), room)
			if drawn.size != Vector3.ZERO and drawn.size.y < GROWN_TREE:
				ruin = drawn if ruin.size == Vector3.ZERO else ruin.merge(drawn)
		add_views(label, ruin, float(row[2]))
	room.free()


func add_views(label: String, ruin: AABB, azimuth: float) -> void:
	var target: Vector3 = ruin.get_center()
	var round_to: float = deg_to_rad(azimuth)
	var level := Vector3(sin(round_to), 0.0, cos(round_to))
	var far: float = WHOLE_NEAR
	var eye := Vector3.ZERO
	while true:
		eye = Vector3(target.x, EYE + WHOLE_LIFT, target.z) + level * far
		if far >= WHOLE_FAR or fills(ruin, eye, target, WHOLE_FOV).x <= IN_PICTURE:
			break
		far += 0.5
	views.append(view_line(label + "-whole", eye, target, WHOLE_FOV))
	var away: float = WHOLE_NEAR
	while true:
		eye = target + (level * cos(PLAY_PITCH) + Vector3.UP * sin(PLAY_PITCH)) * away
		var seen: Vector2 = fills(ruin, eye, target, PLAY_FOV)
		if away >= 40.0 or (seen.x <= IN_PICTURE and seen.y <= PLAY_SHARE):
			break
		away += 0.5
	views.append(view_line(label + "-play", eye, target, PLAY_FOV))


func view_line(name: String, eye: Vector3, target: Vector3, fov: float) -> String:
	return "%s:%f,%f,%f,%f,%f,%f,%f,%f" % [name, eye.x, eye.z, target.x, target.y, target.z, SUN_TURN, eye.y - EYE, fov]


func fills(box: AABB, eye: Vector3, target: Vector3, fov: float) -> Vector2:
	var look: Transform3D = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye).affine_inverse()
	var tall: float = tan(deg_to_rad(fov) * 0.5)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: int in 8:
		var seen: Vector3 = look * box.get_endpoint(corner)
		var at := Vector2(seen.x / (-seen.z * tall * ASPECT), seen.y / (-seen.z * tall))
		low = low.min(at)
		high = high.max(at)
	var reach: float = maxf(maxf(-low.x, high.x), maxf(-low.y, high.y))
	var size: Vector2 = (high - low) * 0.5
	return Vector2(reach, size.x * size.y)


func stand_item(label: String, middle: Vector3, item: Dictionary, room: MapRoomView) -> AABB:
	var name: String = str(TypedRead.arr(item, "pieces")[0])
	var at: Array = TypedRead.arr(item, "at")
	if at.size() < 2:
		print("CHECK piece %s %s hangs on a wall, not drawn by this view" % [label, name])
		return AABB()
	var node: MeshInstance3D = MapProps.kit_piece({"piece": name}, room)
	if node == null:
		push_error("no model for piece %s" % name)
		return AABB()
	if bool(TypedRead.dict_of(NatureKit.entry_of(name).get("gem")).get("lift", false)):
		GemStand.lift(node, room)
	var box: AABB = node.transform * node.mesh.get_aabb()
	node.position += Placement.base_on_origin(Transform3D.IDENTITY, box).origin
	var holder := Node3D.new()
	holder.position = middle + Vector3(float(at[0]), 0.02, -float(at[1]))
	holder.rotation.y = Compass.yaw_of(TypedRead.num(item, "facing"))
	holder.scale = Vector3.ONE * (TypedRead.num(item, "height") / box.size.y)
	holder.add_child(node)
	stage.add_child(holder)
	standing.append(holder)
	var drawn: AABB = holder.transform * (node.transform * node.mesh.get_aabb())
	print("CHECK piece %s %s east %.1f..%.1f north %.1f..%.1f height %.1f" % [label, name, drawn.position.x - middle.x, drawn.end.x - middle.x,
		-(drawn.end.z - middle.z), -(drawn.position.z - middle.z), drawn.size.y])
	return drawn
