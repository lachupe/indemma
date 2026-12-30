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

const APART: float = 40.0
const CAIRN_CELL: float = 7.0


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
	camera.fov = 52.0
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
	var read: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/layout_hand.json")))
	var rooms: Dictionary = TypedRead.dict_of(read.get("rooms"))
	var order: int = 0
	for key: String in rooms:
		for said: Variant in TypedRead.arr(TypedRead.dict_of(rooms[key]), "hand"):
			var item: Dictionary = TypedRead.dict_of(said)
			var prop: String = str(item.get("prop", ""))
			if not prop.begins_with("laid_mound:"):
				continue
			var at: Array = TypedRead.arr(item, "at")
			var middle: Vector3 = spot(order)
			order += 1
			var place := Vector3(float(at[0]), 0.0, -float(at[1]))
			var style: String = prop.trim_prefix("laid_mound:")
			stand_node(MoundModel.stand(style), middle + place, Compass.yaw_of(TypedRead.num(item, "facing")))
			look_at_place(style, middle, middle + place)
	var cairn: Vector3 = spot(order)
	stand_parts(PropPrefabs.merged_by_look(MoundModel.tall_cairn(CAIRN_CELL, CAIRN_CELL)), cairn, 0.0)
	look_at_place("tall-cairn", cairn + Vector3(0.0, 0.0, -9.0), cairn)


func spot(order: int) -> Vector3:
	return Vector3((order % 4 - 1.5) * APART, 0.0, (floori(order / 4.0) - 0.5) * APART)


func look_at_place(label: String, from: Vector3, target: Vector3) -> void:
	var away: Vector3 = (from - target).normalized()
	var near: Vector3 = target + away * 8.0
	var back: Vector3 = target - away * 8.0
	views.append("%s-middle:%f,%f,%f,1.0,%f,150,0" % [label, from.x, from.z, target.x, target.z])
	views.append("%s-near:%f,%f,%f,0.9,%f,150,1" % [label, near.x, near.z, target.x, target.z])
	views.append("%s-behind:%f,%f,%f,0.9,%f,330,2" % [label, back.x, back.z, target.x, target.z])
	views.append("%s-play:%f,%f,%f,0.5,%f,150,15" % [label, target.x, target.z + 16.0, target.x, target.z])


func stand_node(node: Node3D, at: Vector3, yaw: float) -> void:
	node.position = at
	node.rotation.y = yaw
	stage.add_child(node)
	standing.append(node)


func stand_parts(parts: Array[Array], at: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	for part: Array in parts:
		var node := MeshInstance3D.new()
		var shape: Mesh = part[0]
		var placed: Transform3D = part[1]
		var material: Material = part[2]
		node.mesh = shape
		node.transform = placed
		node.material_override = material
		holder.add_child(node)
	stand_node(holder, at, yaw)
