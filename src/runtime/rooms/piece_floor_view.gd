class_name PieceFloorView
extends RefCounted

const HUNG: String = "HungPiece"
const FILL: String = "PieceFill"
const FILL_OVER: float = 3.4
const FILL_ANGLE: float = 52.0
const FILL_ENERGY: float = 1.1
const STONE := Color(0.50, 0.48, 0.45)

static func build(view: MapRoomView, strip: PieceFloor.Strip) -> void:
	var node: MeshInstance3D = drawn(strip.piece)
	node.name = RoomAttach.GROUND_NODE
	RoomGroundFrame.ground_node(view).add_child(node)
	if view.miniature:
		return
	light(view, strip.at(strip.foot * 0.5, 0.0), 0)
	light(view, strip.at(strip.stand_to, 0.0), 1)

static func hang(view: MapRoomView, strip: PieceFloor.Strip) -> void:
	var node: MeshInstance3D = drawn(strip.piece)
	node.name = HUNG
	node.transform = strip.place
	RoomGroundFrame.ground_node(view).add_child(node)
	if not view.miniature:
		light(view, strip.top(), 0)

static func drawn(piece: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = NatureMeshes.mesh(piece)
	DrawReach.none(node)
	if node.mesh == null:
		push_error("PieceFloorView: no mesh for %s" % piece)
		return node
	for surface: int in range(node.mesh.get_surface_count()):
		node.set_surface_override_material(surface, look(node.mesh.surface_get_material(surface)))
	return node

static func look(own: Material) -> Material:
	var plain := own as BaseMaterial3D
	if plain == null:
		return MaterialLibrary.standard(STONE, 1.0, MaterialLibrary.NO_FOG | MaterialLibrary.MATTE | MaterialLibrary.VERTEX_COLOURS)
	return MaterialLibrary.piece_stone(plain)

static func light(view: MapRoomView, over: Vector3, index: int) -> void:
	var fill := SpotLight3D.new()
	fill.name = "%s%d" % [FILL, index]
	fill.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), over + Vector3.UP * FILL_OVER)
	fill.spot_range = FILL_OVER * 2.5
	fill.spot_angle = FILL_ANGLE
	fill.spot_attenuation = 0.6
	fill.spot_angle_attenuation = 1.2
	fill.light_color = MapLighting.WAY_FILL_COLOR
	fill.light_specular = 0.0
	fill.shadow_enabled = false
	fill.light_energy = 0.0
	fill.visible = false
	fill.set_meta("energy", FILL_ENERGY)
	fill.set_meta("carried", true)
	fill.add_to_group(RenderLayers.LAMP_GROUP)
	MapLighting.lamp_built()
	view.add_child(fill)
