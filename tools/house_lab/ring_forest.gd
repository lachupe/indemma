extends RefCounted


const CANOPY: Shader = preload("res://tools/house_lab/ring_canopy.gdshader")
const PICTURES: Shader = preload("res://tools/house_lab/ring_tree_pictures.gdshader")
const RIVER: Shader = preload("res://tools/house_lab/ring_river.gdshader")
const ROW: int = 12
const SECTORS: int = 16
const LAWN_CELL: float = 14.0
const PICTURE_SIZE := Vector2(23.0, 30.6)

class Standing:
	var at: Vector3
	var turn: float
	var size: float
	var tone: float


var triangles: int = 0
var hazed: Array[ShaderMaterial] = []


func lay(said: Dictionary, stage: Node3D, wear: Callable) -> void:
	if said.is_empty():
		return
	for group: Variant in TypedRead.arr(said, "groups"):
		stand(TypedRead.dict_of(group), stage, wear, 20.0, false)
	for group: Variant in TypedRead.arr(said, "lawn"):
		stand(TypedRead.dict_of(group), stage, wear, 100.0, true)
	stand_pictures(said, stage)
	lay_sheet(TypedRead.dict(said, "sheet"), stage)
	lay_river(TypedRead.arr(said, "river"), stage)


func haze(tone: Color) -> void:
	for material: ShaderMaterial in hazed:
		material.set_shader_parameter("haze", tone)


func sector_of(at: Vector3) -> Vector2i:
	return Vector2i(posmod(floori(atan2(at.x, at.z) / TAU * SECTORS), SECTORS), floori(Vector2(at.x, at.z).length() / 420.0))


func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / LAWN_CELL), floori(at.z / LAWN_CELL))


func rows_of(text: String, by_cell: bool, high: float) -> Dictionary[Vector2i, Array]:
	var raw: PackedByteArray = Marshalls.base64_to_raw(text)
	var held: Dictionary[Vector2i, Array] = {}
	for i: int in floori(raw.size() / float(ROW)):
		var from: int = i * ROW
		var one := Standing.new()
		one.at = Vector3(raw.decode_s16(from) / 20.0, raw.decode_s16(from + 2) / high, raw.decode_s16(from + 4) / 20.0)
		one.turn = raw.decode_s16(from + 6) / 1000.0
		one.size = raw.decode_s16(from + 8) / 1000.0
		one.tone = raw.decode_s16(from + 10) / 1000.0
		var key: Vector2i = cell_of(one.at) if by_cell else sector_of(one.at)
		if not held.has(key):
			held[key] = []
		held[key].append(one)
	return held


func stand(group: Dictionary, stage: Node3D, wear: Callable, high: float, by_cell: bool) -> void:
	var file := TypedRead.text(group, "file")
	var mesh: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + file, "res://assets/%s.glb" % file)
	if mesh == null:
		push_error("ring_forest: no mesh %s" % file)
		return
	var material: Material = wear.call(mesh, TypedRead.text(group, "wear"))
	var held: Dictionary[Vector2i, Array] = rows_of(TypedRead.text(group, "rows"), by_cell, high)
	var count: int = 0
	for key: Vector2i in held:
		var middle := Vector3.ZERO
		for one: Standing in held[key]:
			middle += one.at / held[key].size()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = held[key].size()
		for i: int in held[key].size():
			var one: Standing = held[key][i]
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, one.turn).scaled(Vector3.ONE * one.size), one.at - middle))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		node.position = middle
		if group.has("until"):
			node.visibility_range_end = TypedRead.num(group, "until")
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(node)
		count += held[key].size()
	var each: int = floori(mesh.get_faces().size() / 3.0)
	triangles += each * count
	print("CHECK stand %s %s x%d in %d groups, %d triangles each" % [file.get_file(), TypedRead.text(group, "wear"), count, held.size(), each])


func stand_pictures(said: Dictionary, stage: Node3D) -> void:
	var picture: String = "res://assets/" + TypedRead.text(said, "picture")
	var material: ShaderMaterial = MaterialLibrary.shaded_with(PICTURES, {"colours": load(picture + ".png") as Texture2D, "facings": load(picture + "-normal.png") as Texture2D, "span": PICTURE_SIZE})
	hazed.append(material)
	var card := QuadMesh.new()
	var count: int = 0
	var held: Dictionary[Vector2i, Array] = rows_of(TypedRead.text(said, "pictures"), false, 20.0)
	for key: Vector2i in held:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = card
		many.instance_count = held[key].size()
		var first: Standing = held[key][0]
		var box := AABB(first.at, Vector3.ZERO)
		for i: int in held[key].size():
			var one: Standing = held[key][i]
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, one.at))
			many.set_instance_custom_data(i, Color(one.turn, one.size, one.tone, 0.0))
			box = box.expand(one.at)
		many.custom_aabb = box.grow(34.0)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(node)
		count += held[key].size()
	triangles += 2 * count
	print("CHECK tree pictures x%d in %d groups, 2 triangles each" % [count, held.size()])


func lay_sheet(said: Dictionary, stage: Node3D) -> void:
	var steps: int = TypedRead.int_val(said["steps"])
	var rings: Array = TypedRead.arr(said, "rings")
	var level: PackedByteArray = Marshalls.base64_to_raw(TypedRead.text(said, "level"))
	var leafy: PackedByteArray = Marshalls.base64_to_raw(TypedRead.text(said, "leafy"))
	var material: ShaderMaterial = MaterialLibrary.shaded_with(CANOPY, {})
	hazed.append(material)
	var each: int = floori(steps / float(SECTORS))
	var spent: int = 0
	for sector: int in SECTORS:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring: int in rings.size():
			var reach: float = TypedRead.num_of(rings[ring])
			for step: int in each + 1:
				var index: int = 2 * (ring * (steps + 1) + sector * each + step)
				var way: float = TAU * (sector * each + step) / steps
				tool.set_color(Color(leafy.decode_s16(index) / 1000.0, 0.0, 0.0))
				tool.add_vertex(Vector3(sin(way) * reach, level.decode_s16(index) / 20.0, cos(way) * reach))
				if ring > 0 and step > 0:
					var at: int = ring * (each + 1) + step
					for corner: int in [at - each - 2, at - each - 1, at, at - each - 2, at, at - 1]:
						tool.add_index(corner)
		tool.generate_normals()
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(node)
		spent += floori(node.mesh.get_faces().size() / 3.0)
	triangles += spent
	print("CHECK canopy %d triangles in %d sectors to %d m" % [spent, SECTORS, roundi(TypedRead.num_of(rings[-1]))])


func lay_river(rows: Array, stage: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in rows.size():
		var row: Array = rows[i]
		var high: float = TypedRead.num_of(row[2])
		for spot: Vector2 in [Vector2(TypedRead.num_of(row[0]), TypedRead.num_of(row[1])), Vector2(TypedRead.num_of(row[3]), TypedRead.num_of(row[4]))]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(spot.x, high, spot.y))
		if i > 0:
			for corner: int in [i * 2 - 2, i * 2, i * 2 - 1, i * 2, i * 2 + 1, i * 2 - 1]:
				tool.add_index(corner)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = MaterialLibrary.shaded_with(RIVER, {})
	hazed.append(node.material_override as ShaderMaterial)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)
	triangles += 2 * (rows.size() - 1)
