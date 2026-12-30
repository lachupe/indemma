class_name BridgeAbutment
extends RefCounted



const DEPTH: float = 1.4
const UNDER_DECK: float = LandCodecs.DECK_THICKNESS + 0.05
const FOOT: float = 0.6
const LEAST_DROP: float = 1.0
const STEP: float = 0.4
const JAMB: float = 0.35
const INTO_FACE: float = 0.1
const NODE_NAME: String = "Abutments"

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var id: String = view.id
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	if model != null:
		if model.has_meta(BridgeModel.PROFILE) and not model.has_node(NODE_NAME):
			var space := layout.frame_of(id)
			var body := FrameLandFile.of(catalogue).body_at(space, layout.rect_of(id).get_center())
			if not body.is_empty():
				support_span(model, SpaceRead.floor_in_frame(layout, id, space) - float(body["level"]))
		return
	var river: String = MapLayout.river_under(layout, id)
	if river.is_empty() or not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(layout.cell_of(id))):
		return
	var deck: float = layout.ground.room_floor(id)
	var drop: float = deck - layout.ground.room_floor(river)
	if drop < LEAST_DROP:
		return
	var look: String = ""
	var holder: Node = view.get_node_or_null("Props/bridge")
	if holder != null:
		look = str(holder.get_meta("appearance", ""))
	var natural: bool = is_natural(look)
	var stone: Material = stone_of(look, LandRock.at(catalogue, view))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	if natural:
		tool.set_smooth_group(-1)
	for side: int in range(4):
		var bank: String = bank_across(catalogue, id, side)
		if bank.is_empty():
			continue
		var tops: PackedFloat32Array = bank_edge(catalogue, id, side, bank)
		if natural:
			add_leg(tool, side, tops, -drop - FOOT)
		else:
			add_wall(tool, side, tops, -drop - FOOT)
		any = true
	if not any:
		return
	var node := MeshInstance3D.new()
	node.name = NODE_NAME
	node.mesh = GpuReadback.made(tool)
	node.material_override = stone
	RoomGroundFrame.ground_node(view).add_child(node)

## A raised arch may now end above a deep channel. Extend only its feet
## into the river, leaving the full centre span and water sheet intact.
static func support_span(model: Node3D, drop: float) -> void:
	var arch := model.get_node("BridgeModel") as MeshInstance3D
	var box := arch.transform * arch.mesh.get_aabb()
	if box.position.y <= -drop or model.has_node(NODE_NAME):
		return
	var piers := MultiMesh.new()
	piers.transform_format = MultiMesh.TRANSFORM_3D
	var foot := BoxMesh.new()
	foot.size = Vector3(DEPTH, box.position.y + drop + FOOT + 0.1, box.size.z * 0.95)
	piers.mesh = foot
	piers.instance_count = 2
	for i: int in 2:
		var x := (1.0 if i else -1.0) * (ObjectBridges.DECK_LENGTH - DEPTH) * 0.5
		piers.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, foot.size.y * 0.5 - drop - FOOT, 0)))
	var node: MultiMeshInstance3D = DrawReach.batch(piers, 1.0)
	node.name = NODE_NAME
	node.material_override = Palette.shade(null, colour_for("stone"), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	model.add_child(node)

static func carry_out(icon: PortalIcon, catalogue: MapCatalogue, room: String, opening: Vector2, back: float) -> void:
	var deck_room: String = BridgeFace.deck_room_over(catalogue, room) if catalogue.room_table.has(room) else ""
	var look: String = ""
	var rock: Color = Color.TRANSPARENT
	if not deck_room.is_empty():
		look = PropLooks.bridge_look(catalogue, deck_room, OverlayKeys.stable_key(catalogue, deck_room), "bridge", "", {})
		if catalogue.land_inputs != null:
			rock = catalogue.land_inputs.rock_at(catalogue.layout.cell_of(deck_room))
	var half: float = opening.x * 0.5 * (1.0 + OpeningDark.WANDER * 0.5) + JAMB
	var high: float = opening.y * (1.0 + OpeningDark.WANDER * 0.5) + JAMB
	var low: float = -FOOT - LEAST_DROP
	var far: float = back + INTO_FACE
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	quad(tool, Vector3(-half, low, 0.0), Vector3(half, low, 0.0), Vector3(half, high, 0.0), Vector3(-half, high, 0.0), Vector3.FORWARD)
	quad(tool, Vector3(-half, high, 0.0), Vector3(half, high, 0.0), Vector3(half, high, far), Vector3(-half, high, far), Vector3.UP)
	for end: float in [-1.0, 1.0]:
		quad(tool, Vector3(end * half, low, 0.0), Vector3(end * half, low, far), Vector3(end * half, high, far),
			Vector3(end * half, high, 0.0), Vector3(end, 0.0, 0.0))
	var node := MeshInstance3D.new()
	node.name = NODE_NAME
	node.mesh = GpuReadback.made(tool)
	node.material_override = stone_of(look, rock)
	icon.add_child(node)

static func is_natural(look: String) -> bool:
	return look.begins_with("natural") or look.contains("log") or look.contains("trunk")

static func stone_of(look: String, rock: Color) -> Material:
	if is_natural(look):
		return LandRock.skin_of(rock)
	return Palette.shade(null, colour_for(look), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)

static func colour_for(look: String) -> Color:
	if look.contains("marble"):
		return Color(0.66, 0.64, 0.6)
	if look.contains("stone"):
		return Color(0.43, 0.43, 0.4)
	return Color(0.36, 0.34, 0.3)

static func bank_across(catalogue: MapCatalogue, id: String, side: int) -> String:
	var layout: MapLayout = catalogue.layout
	for other: Variant in layout.beside(id, side):
		var bank: String = str(other)
		if bank == MapLayout.river_under(layout, id) or not ElevationRead.whole_cells(layout, bank) or BakedRooms.water_terrain(catalogue, bank) in Vocab.terrain("water") \
				or not ElevationRead.joined_across(catalogue, id, side, bank):
			continue
		if bank in layout.ground.abutting(id, side):
			return bank
	return ""

static func bank_edge(catalogue: MapCatalogue, id: String, side: int, bank: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var indoor: bool = BakedRooms.indoor(catalogue, bank)
	var relief: PackedFloat32Array = catalogue.layout.ground.relief(bank)
	var edge: PackedFloat32Array = PackedFloat32Array() if indoor else catalogue.layout.ground.edge(bank)
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var lift: float = layout.ground.room_floor(bank) - layout.ground.room_floor(id)
	var tops := PackedFloat32Array()
	var count: int = int(round(2.0 * reach() / STEP))
	for k: int in range(count + 1):
		var along: float = -reach() + 2.0 * reach() * k / count
		var local: Vector2 = -normal * Grid.SIZE * 0.5 + tangent * along
		tops.append(minf(lift + GroundHeight.room_drawn_at(relief, edge, local), -UNDER_DECK))
	return tops

static func outward(side: int) -> Vector2:
	return Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)

static func add_wall(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var edge: float = Grid.SIZE * 0.5
	var at := func(across: float, along: float, height: float) -> Vector3:
		var flat: Vector2 = normal * across + tangent * along
		return Vector3(flat.x, height, flat.y)
	var inward := Vector3(-normal.x, 0.0, -normal.y)
	var count: int = tops.size() - 1
	for k: int in range(count):
		var a: float = -reach() + 2.0 * reach() * k / count
		var b: float = -reach() + 2.0 * reach() * (k + 1) / count
		var top_a: float = maxf(tops[k], bottom)
		var top_b: float = maxf(tops[k + 1], bottom)
		quad(tool, at.call(edge - DEPTH, a, bottom), at.call(edge - DEPTH, b, bottom), at.call(edge - DEPTH, b, top_b),
			at.call(edge - DEPTH, a, top_a), inward)
		if tops[k] >= -UNDER_DECK - 0.001 and tops[k + 1] >= -UNDER_DECK - 0.001:
			continue
		quad(tool, at.call(edge - DEPTH, a, top_a), at.call(edge - DEPTH, b, top_b), at.call(edge, b, top_b), at.call(edge, a, top_a),
			Vector3.UP)
	for end: int in [0, count]:
		var along: float = -reach() + 2.0 * reach() * end / count
		var top: float = maxf(tops[end], bottom)
		var facing: Vector2 = tangent * (-1.0 if end == 0 else 1.0)
		quad(tool, at.call(edge - DEPTH, along, bottom), at.call(edge, along, bottom), at.call(edge, along, top),
			at.call(edge - DEPTH, along, top), Vector3(facing.x, 0.0, facing.y))

const LEG_ROWS: int = 9
const LEG_FOOT: float = 1.7
const LEG_TOP: float = 2.9
const LEG_WANDER: float = 1.6

static func add_leg(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var edge: float = Grid.SIZE * 0.5
	var count: int = tops.size() - 1
	var grid: Array[PackedVector3Array] = []
	for k: int in range(count + 1):
		var along: float = -reach() + 2.0 * reach() * k / count
		var ends: float = smoothstep(reach(), reach() - 2.2, absf(along))
		var top: float = maxf(tops[k] + 0.9 * (ObjectBridges.rock_noise(along * 0.6 + side * 19.0, 3.3) - 0.6), bottom + 0.5)
		var column := PackedVector3Array()
		for r: int in range(LEG_ROWS + 1):
			var u: float = float(r) / LEG_ROWS
			var height: float = lerpf(bottom, top, u)
			var lean: float = 0.2 + (LEG_TOP - 0.2) * u * u
			var fallen: float = (LEG_FOOT - 0.2) * pow(1.0 - u, 3.0)
			var wander: float = LEG_WANDER * ((ObjectBridges.rock_noise(along * 0.3 + side * 37.0, height * 0.35) - 0.5) * 1.6
				+ (ObjectBridges.rock_noise(along * 0.9 + side * 53.0, height * 0.9) - 0.5) * 0.8)
			var inward: float = maxf((lean + fallen + wander * (0.4 + 0.6 * (1.0 - u))) * ends, 0.0)
			var flat: Vector2 = normal * (edge - inward) + tangent * along
			column.append(Vector3(flat.x, height, flat.y))
		grid.append(column)
	var into := Vector3(-normal.x, 0.0, -normal.y)
	for k: int in range(count):
		for r: int in range(LEG_ROWS):
			rough_triangle(tool, grid[k][r], grid[k + 1][r], grid[k + 1][r + 1], into)
			rough_triangle(tool, grid[k][r], grid[k + 1][r + 1], grid[k][r + 1], into)
		var back_a := Vector3(normal.x * edge + tangent.x * (-reach() + 2.0 * reach() * k / count), grid[k][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-reach() + 2.0 * reach() * k / count))
		var back_b := Vector3(normal.x * edge + tangent.x * (-reach() + 2.0 * reach() * (k + 1) / count), grid[k + 1][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-reach() + 2.0 * reach() * (k + 1) / count))
		rough_triangle(tool, grid[k][LEG_ROWS], grid[k + 1][LEG_ROWS], back_b, Vector3.UP)
		rough_triangle(tool, grid[k][LEG_ROWS], back_b, back_a, Vector3.UP)

static func rough_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var cross: Vector3 = (b - a).cross(c - a)
	if cross.length_squared() < 1e-8:
		return
	if cross.dot(facing) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
		cross = -cross
	var face: Vector3 = -cross.normalized()
	for corner: Vector3 in [a, b, c]:
		tool.set_normal(face)
		tool.add_vertex(corner)

static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	if (b - a).cross(c - a).dot(facing) > 0.0:
		corners = [a, d, c, b]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(facing)
		tool.add_vertex(corners[index])

static func reach() -> float:
	return WayShape.deck_width() / 2.0 - 0.3
