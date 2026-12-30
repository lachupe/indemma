class_name RoomTone
extends RefCounted

const TOWN_GROUND: String = "TownGround"

var id: String = ""
var region: String = ""
var tint := Color.WHITE
var saturation: float = Palette.SATURATION

static func of_view(view: MapRoomView) -> RoomTone:
	var tone := RoomTone.new()
	tone.id = view.id
	tone.region = view.region
	tone.tint = view.kit_tint
	tone.saturation = view.kit_saturation
	return tone

static func of_appearance(id: String, appearance: Array) -> RoomTone:
	var tone := RoomTone.new()
	tone.id = id
	tone.region = appearance[DressingStore.Look.REGION]
	tone.tint = appearance[DressingStore.Look.TINT]
	tone.saturation = appearance[DressingStore.Look.SATURATION]
	return tone

static func kit_surface(mesh: Mesh, surface: int, kit_tint: Color, kit_saturation: float, region: String = "", room_id: String = "") -> ShaderMaterial:
	var scanned: ShaderMaterial = HouseScans.piece_material(mesh)
	if scanned != null:
		return scanned
	var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
	if not WallKits.stone_of(CaveKit.kit_of(mesh)).is_empty():
		return MapRoomView.in_stone(mesh, surface, WallKits.tint_of(CaveKit.kit_of(mesh)) if own else kit_tint, 1.0 if own else kit_saturation)
	if own:
		return WallSurfaces.dressed(Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, WallKits.tint_of(CaveKit.kit_of(mesh)), 1.0))
	var source := mesh.surface_get_material(surface) as StandardMaterial3D
	if source != null and source.resource_name == TOWN_GROUND:
		var ground: ShaderMaterial = Palette.shade(source, Color.WHITE, 1.0)
		if ground.shader == Palette.CUTOUT_SHADER:
			ground.set_shader_parameter(&"backlight", Color.BLACK)
		return ground
	return Palette.shade(source, PlantColours.lean(source, kit_tint, RegionTint.of(region, room_id)), kit_saturation)

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for kit: String in WallKits.kits():
		if WallKits.stone_of(kit).is_empty():
			continue
		for piece: String in TypedRead.dict(WallKits.row(kit), "files"):
			var mesh: Mesh = CaveKit.mesh(piece, WallKits.base(kit), kit)
			if mesh == null:
				continue
			var cut := MeshInstance3D.new()
			cut.mesh = mesh
			for surface: int in range(mesh.get_surface_count()):
				cut.set_surface_override_material(surface, kit_surface(mesh, surface, Color.WHITE, 1.0))
			drawn.append({"piece": cut})
	return drawn

func surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	return kit_surface(mesh, surface, tint, saturation, region, id)

func material(mesh: Mesh) -> ShaderMaterial:
	return surface_material(mesh, 0)
