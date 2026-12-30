# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var map: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	for id: String in ["9386", "9387", "9360", "5770", "5773"]:
		print("PROBE frame %s %s at %s cell %s" % [id, map.layout.frame_of(id), RectIndex.room_transform(map.layout, id, map.layout.frame_of(id)).origin, map.layout.cell_of(id)])
	for want: Array in [["9387", "north"], ["9386", "south"], ["5770", "east"], ["5773", "west"], ["9387", "west"]]:
		for found: bool in [false, true]:
			await dump(want[0], want[1], found)
	end_test(0)

func dump(id: String, direction: String, found: bool) -> void:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit(id)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.transform = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
	await process_frame
	if found:
		policy.learn(id, direction)
		await process_frame
		await process_frame
	var side: Vector3 = {"north": Vector3(0, 0, -1), "south": Vector3(0, 0, 1), "east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}[direction]
	var ways: Array = []
	for way: WayObject in WayObject.of_view(view):
		ways.append([way.direction(), way.get_path(), WayObject.hung_leaves(way).size()])
	print("PROBE == %s %s found=%s ways %s" % [id, direction, found, ways])
	var into: Transform3D = view.global_transform.affine_inverse()
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = into * mesh.global_transform * mesh.mesh.get_aabb()
		var middle: Vector3 = box.get_center()
		var reach: float = middle.dot(side)
		var along: float = absf(middle.dot(Vector3(side.z, 0, side.x)))
		if reach < 2.0 or along > 4.0 or box.size.y < 0.8:
			continue
		var paint: Array = []
		for at: int in mesh.mesh.get_surface_count():
			paint.append(described(mesh.get_active_material(at)))
		print("PROBE %s at %s size %s faces %d %s" % [view.get_path_to(mesh), middle, box.size, mesh.mesh.get_faces().size() / 3, paint.slice(0, 3)])
	view.free()

func described(material: Material) -> String:
	if material == null:
		return "none"
	var plain := material as BaseMaterial3D
	if plain != null:
		return "%s %s %s %s" % [plain.resource_name, plain.resource_path, plain.albedo_texture.resource_path if plain.albedo_texture != null else "-", plain.albedo_color.to_html(false)]
	var shaded := material as ShaderMaterial
	var held: Array = []
	for row: Dictionary in shaded.shader.get_shader_uniform_list():
		var value: Variant = shaded.get_shader_parameter(row["name"])
		if value is Texture2D:
			held.append("%s=%s" % [row["name"], (value as Texture2D).resource_path])
		elif value is Color:
			held.append("%s=%s" % [row["name"], (value as Color).to_html(false)])
	return "%s %s %s" % [shaded.resource_name, shaded.shader.resource_path, held]
