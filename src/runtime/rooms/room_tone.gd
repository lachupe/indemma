class_name RoomTone
extends RefCounted
const LapSpy_room_tone = preload("res://tools/lap_spy.gd")

const TOWN_GROUND: String = "TownGround"

var id: String = ""
var region: String = ""
var tint := Color.WHITE
var saturation: float = Palette.SATURATION

static func of_view(view: MapRoomView) -> RoomTone:
	LapSpy_room_tone.lap("room_tone:12")
	var tone := RoomTone.new()
	LapSpy_room_tone.lap("room_tone:13")
	tone.id = view.id
	LapSpy_room_tone.lap("room_tone:14")
	tone.region = view.region
	LapSpy_room_tone.lap("room_tone:15")
	tone.tint = view.kit_tint
	LapSpy_room_tone.lap("room_tone:16")
	tone.saturation = view.kit_saturation
	LapSpy_room_tone.lap("room_tone:17")
	return tone

static func of_appearance(id: String, appearance: Array) -> RoomTone:
	LapSpy_room_tone.lap("room_tone:20")
	var tone := RoomTone.new()
	LapSpy_room_tone.lap("room_tone:21")
	tone.id = id
	LapSpy_room_tone.lap("room_tone:22")
	tone.region = appearance[DressingStore.Look.REGION]
	LapSpy_room_tone.lap("room_tone:23")
	tone.tint = appearance[DressingStore.Look.TINT]
	LapSpy_room_tone.lap("room_tone:24")
	tone.saturation = appearance[DressingStore.Look.SATURATION]
	LapSpy_room_tone.lap("room_tone:25")
	return tone

static func kit_surface(mesh: Mesh, surface: int, kit_tint: Color, kit_saturation: float, region: String = "", room_id: String = "") -> ShaderMaterial:
	LapSpy_room_tone.lap("room_tone:28")
	var scanned: ShaderMaterial = HouseScans.piece_material(mesh)
	LapSpy_room_tone.lap("room_tone:29")
	if scanned != null:
		LapSpy_room_tone.lap("room_tone:30")
		return scanned
	LapSpy_room_tone.lap("room_tone:31")
	var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
	LapSpy_room_tone.lap("room_tone:32")
	if not WallKits.stone_of(CaveKit.kit_of(mesh)).is_empty():
		LapSpy_room_tone.lap("room_tone:33")
		return MapRoomView.in_stone(mesh, surface, WallKits.tint_of(CaveKit.kit_of(mesh)) if own else kit_tint, 1.0 if own else kit_saturation)
	LapSpy_room_tone.lap("room_tone:34")
	if own:
		LapSpy_room_tone.lap("room_tone:35")
		return WallSurfaces.dressed(Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, WallKits.tint_of(CaveKit.kit_of(mesh)), 1.0))
	LapSpy_room_tone.lap("room_tone:36")
	var source := mesh.surface_get_material(surface) as StandardMaterial3D
	LapSpy_room_tone.lap("room_tone:37")
	if source != null and source.resource_name == TOWN_GROUND:
		LapSpy_room_tone.lap("room_tone:38")
		var ground: ShaderMaterial = Palette.shade(source, Color.WHITE, 1.0)
		LapSpy_room_tone.lap("room_tone:39")
		if ground.shader == Palette.CUTOUT_SHADER:
			LapSpy_room_tone.lap("room_tone:40")
			ground.set_shader_parameter(&"backlight", Color.BLACK)
		LapSpy_room_tone.lap("room_tone:41")
		return ground
	LapSpy_room_tone.lap("room_tone:42")
	return Palette.shade(source, PlantColours.lean(source, kit_tint, RegionTint.of(region, room_id)), kit_saturation)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_tone.lap("room_tone:45")
	var drawn: Array[Dictionary] = []
	LapSpy_room_tone.lap("room_tone:46")
	for kit: String in WallKits.kits():
		LapSpy_room_tone.lap("room_tone:47")
		if WallKits.stone_of(kit).is_empty():
			LapSpy_room_tone.lap("room_tone:48")
			continue
		LapSpy_room_tone.lap("room_tone:49")
		for piece: String in TypedRead.dict(WallKits.row(kit), "files"):
			LapSpy_room_tone.lap("room_tone:50")
			var mesh: Mesh = CaveKit.mesh(piece, WallKits.base(kit), kit)
			LapSpy_room_tone.lap("room_tone:51")
			if mesh == null:
				LapSpy_room_tone.lap("room_tone:52")
				continue
			LapSpy_room_tone.lap("room_tone:53")
			var cut := MeshInstance3D.new()
			LapSpy_room_tone.lap("room_tone:54")
			cut.mesh = mesh
			LapSpy_room_tone.lap("room_tone:55")
			for surface: int in range(mesh.get_surface_count()):
				LapSpy_room_tone.lap("room_tone:56")
				cut.set_surface_override_material(surface, kit_surface(mesh, surface, Color.WHITE, 1.0))
			LapSpy_room_tone.lap("room_tone:57")
			drawn.append({"piece": cut})
	LapSpy_room_tone.lap("room_tone:58")
	return drawn

func surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	LapSpy_room_tone.lap("room_tone:61")
	return kit_surface(mesh, surface, tint, saturation, region, id)

func material(mesh: Mesh) -> ShaderMaterial:
	LapSpy_room_tone.lap("room_tone:64")
	return surface_material(mesh, 0)
