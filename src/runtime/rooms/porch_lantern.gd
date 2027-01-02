class_name PorchLantern
extends RefCounted

const FILE: String = "res://data/house_kit/porch_lanterns.json"
const SPOT: StringName = &"porch_lantern_spot"
const LABEL: String = "PorchLantern"
const GLASS_AT := Vector3(0.0, 0.26, 0.265)
const GLASS_SIZE := Vector3(0.38, 0.26, 0.324)
const DARK_IRON := Color(0.34, 0.33, 0.32)

static func known() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(FILE))

static func model() -> String:
	return TypedRead.text(known(), "model")

static func mark(icon: PortalIcon, space_id: String) -> void:
	var row := TypedRead.dict(TypedRead.dict(known(), "spaces"), space_id)
	if row.is_empty():
		return
	var at := TypedRead.arr(row, "at")
	var out := RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(row, "side")))
	var turned := Basis(Vector3.UP, atan2(out.x, out.z)).scaled(Vector3.ONE * TypedRead.num(known(), "scale", 1.0))
	icon.set_meta(SPOT, Transform3D(turned, Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2]))))

static func light(icon: PortalIcon, doorway: Vector3) -> MeshInstance3D:
	if not icon.has_meta(SPOT):
		return light_only(icon, doorway)
	var pose: Transform3D = icon.get_meta(SPOT)
	var glow := light_only(icon, pose * GLASS_AT)
	KitLoad.late_for(glow, model(), func(held: MeshInstance3D, real: Resource) -> void: fit(held, icon, real as PackedScene, pose))
	return glow

static func light_only(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var glow := PropLights.attach_porch(parent, at)
	glow.mesh = ArrayMesh.new()
	return glow

static func fit(glow: MeshInstance3D, icon: PortalIcon, scene: PackedScene, pose: Transform3D) -> void:
	if scene == null or KitLoad.is_stand_in(scene):
		return
	var mesh := ModelMeshes.of("porch_lantern", func() -> Mesh: return NatureMeshes.geometry_of_scene(scene))
	if mesh == null:
		return
	var metal := mesh.surface_get_material(0)
	if metal is StandardMaterial3D:
		metal = MaterialLibrary.darkened(metal as StandardMaterial3D, DARK_IRON)
	var fitting := icon.add_piece(mesh, pose, metal, LABEL)
	DrawReach.camera_end(fitting, PropLights.LIGHT_REACH)
	glow.mesh = MaterialLibrary.shapes().box(GLASS_SIZE)
	icon.remove_child(glow)
	fitting.add_child(glow)
	glow.transform = Transform3D(Basis.IDENTITY, GLASS_AT)
	fitting.visible = not PropLights.porch_is_out(glow)
	glow.set_meta(PropLights.PORCH_FITTING, fitting)
