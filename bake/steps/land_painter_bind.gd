extends RefCounted


static func paint(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_paint", texture)
		each.set_shader_parameter("paint_on", texture != null)
		each.set_shader_parameter("paint_ways_on", texture != null)


static func land_inputs(materials: Array[ShaderMaterial], land: Texture2DArray) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_land", land)


static func field(materials: Array[ShaderMaterial], texture: Texture2DArray, unit: float, corner: Vector2) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("ground_field", texture)
		each.set_shader_parameter("field_first", Vector2i.ZERO)
		each.set_shader_parameter("field_held", 1)
		each.set_shader_parameter("field_pictures", texture.get_layers())
		each.set_shader_parameter("field_unit", unit)
		each.set_shader_parameter("field_corner", corner + Vector2.ONE * unit * 0.5)


static func classes(materials: Array[ShaderMaterial], texture: Texture2D) -> void:
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_classes", texture)


static func near(materials: Array[ShaderMaterial], heights: Texture2DArray, rect: Vector4) -> void:
	var pitch: float = rect.z * Grid.SIZE / heights.get_width()
	for each: ShaderMaterial in materials:
		each.set_shader_parameter("world_near", heights)
		each.set_shader_parameter("near_rect", rect)
		each.set_shader_parameter("near_cuts_on", true)
		each.set_shader_parameter("spacing", pitch)


static func water_levels(texture: Texture2D, rect: Vector4) -> void:
	RenderingServer.global_shader_parameter_set("water_level_near", texture)
	RenderingServer.global_shader_parameter_set("water_level_rect", rect)


static func quad(units: Vector2, texel: float) -> PlaneMesh:
	var made := PlaneMesh.new()
	made.size = units
	made.subdivide_width = LandBind.pass_segments(units.x, texel) - 1
	made.subdivide_depth = LandBind.pass_segments(units.y, texel) - 1
	return made


static func aim(target: SubViewport, mesh: PlaneMesh, middle: Vector2, pixels: Vector2i) -> void:
	LandBind.pass_aim(target, mesh, middle, pixels)
	var shown: MeshInstance3D = target.get_child(1)
	shown.custom_aabb = AABB(Vector3(-mesh.size.x, -1000.0, -mesh.size.y), Vector3(mesh.size.x * 2.0, 2000.0, mesh.size.y * 2.0))
