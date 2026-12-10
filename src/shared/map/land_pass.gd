class_name LandPass
extends RefCounted

const GRID_STEP: float = 0.5


static func viewport(material: ShaderMaterial) -> SubViewport:
	var made := SubViewport.new()
	made.own_world_3d = true
	made.transparent_bg = true
	made.msaa_3d = Viewport.MSAA_DISABLED
	made.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = 1.0
	camera.far = 4000.0
	camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	made.add_child(camera)
	var quad := MeshInstance3D.new()
	quad.material_override = material
	made.add_child(quad)
	return made


static func segments(units: float, texel: float) -> int:
	return maxi(2, ceili(units / maxf(GRID_STEP, texel)))


static func quad(units: float, across: int) -> PlaneMesh:
	var made := PlaneMesh.new()
	made.size = Vector2(units, units)
	made.subdivide_width = across - 1
	made.subdivide_depth = across - 1
	return made


static func aim(pass_viewport: SubViewport, mesh: PlaneMesh, middle: Vector2, pixels: Vector2i) -> void:
	var units: float = mesh.size.x
	var camera: Camera3D = pass_viewport.get_child(0)
	var shown: MeshInstance3D = pass_viewport.get_child(1)
	shown.mesh = mesh
	shown.position = Vector3(middle.x, 0.0, middle.y)
	shown.custom_aabb = AABB(Vector3(-units, -1000.0, -units), Vector3(units * 2.0, 2000.0, units * 2.0))
	camera.size = units
	camera.position = Vector3(middle.x, 2000.0, middle.y)
	if pass_viewport.size != pixels:
		pass_viewport.size = pixels
