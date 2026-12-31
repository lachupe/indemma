class_name BridgeAbutment
extends RefCounted
const LapSpy_bridge_abutment = preload("res://tools/lap_spy.gd")



const DEPTH: float = 1.4
const UNDER_DECK: float = LandCodecs.DECK_THICKNESS + 0.05
const FOOT: float = 0.6
const LEAST_DROP: float = 1.0
const STEP: float = 0.4
const NODE_NAME: String = "Abutments"

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:14")
	var layout: MapLayout = catalogue.layout
	LapSpy_bridge_abutment.lap("bridge_abutment:15")
	var id: String = view.id
	LapSpy_bridge_abutment.lap("bridge_abutment:16")
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	LapSpy_bridge_abutment.lap("bridge_abutment:17")
	if model != null:
		LapSpy_bridge_abutment.lap("bridge_abutment:18")
		if model.has_meta(BridgeModel.PROFILE) and not model.has_node(NODE_NAME):
			LapSpy_bridge_abutment.lap("bridge_abutment:19")
			var space := layout.frame_of(id)
			LapSpy_bridge_abutment.lap("bridge_abutment:20")
			var body := FrameLandFile.of(catalogue).body_at(space, layout.rect_of(id).get_center())
			LapSpy_bridge_abutment.lap("bridge_abutment:21")
			if not body.is_empty():
				LapSpy_bridge_abutment.lap("bridge_abutment:22")
				support_span(model, SpaceRead.floor_in_frame(layout, id, space) - float(body["level"]))
		LapSpy_bridge_abutment.lap("bridge_abutment:23")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:24")
	var river: String = MapLayout.river_under(layout, id)
	LapSpy_bridge_abutment.lap("bridge_abutment:25")
	if river.is_empty() or not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(layout.cell_of(id))):
		LapSpy_bridge_abutment.lap("bridge_abutment:26")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:27")
	var deck: float = layout.ground.room_floor(id)
	LapSpy_bridge_abutment.lap("bridge_abutment:28")
	var drop: float = deck - layout.ground.room_floor(river)
	LapSpy_bridge_abutment.lap("bridge_abutment:29")
	if drop < LEAST_DROP:
		LapSpy_bridge_abutment.lap("bridge_abutment:30")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:31")
	var look: String = ""
	LapSpy_bridge_abutment.lap("bridge_abutment:32")
	var holder: Node = view.get_node_or_null("Props/bridge")
	LapSpy_bridge_abutment.lap("bridge_abutment:33")
	if holder != null:
		LapSpy_bridge_abutment.lap("bridge_abutment:34")
		look = str(holder.get_meta("appearance", ""))
	LapSpy_bridge_abutment.lap("bridge_abutment:35")
	var natural: bool = look.begins_with("natural") or look.contains("log") or look.contains("trunk")
	LapSpy_bridge_abutment.lap("bridge_abutment:36")
	var stone: Material = LandRock.skin_of(LandRock.at(catalogue, view)) if natural \
		else Palette.shade(null, colour_for(look), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	LapSpy_bridge_abutment.lap("bridge_abutment:38")
	var tool := SurfaceTool.new()
	LapSpy_bridge_abutment.lap("bridge_abutment:39")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_bridge_abutment.lap("bridge_abutment:40")
	var any: bool = false
	LapSpy_bridge_abutment.lap("bridge_abutment:41")
	if natural:
		LapSpy_bridge_abutment.lap("bridge_abutment:42")
		tool.set_smooth_group(-1)
	LapSpy_bridge_abutment.lap("bridge_abutment:43")
	for side: int in range(4):
		LapSpy_bridge_abutment.lap("bridge_abutment:44")
		var bank: String = bank_across(catalogue, id, side)
		LapSpy_bridge_abutment.lap("bridge_abutment:45")
		if bank.is_empty():
			LapSpy_bridge_abutment.lap("bridge_abutment:46")
			continue
		LapSpy_bridge_abutment.lap("bridge_abutment:47")
		var tops: PackedFloat32Array = bank_edge(catalogue, id, side, bank)
		LapSpy_bridge_abutment.lap("bridge_abutment:48")
		if natural:
			LapSpy_bridge_abutment.lap("bridge_abutment:49")
			add_leg(tool, side, tops, -drop - FOOT)
		else:
			LapSpy_bridge_abutment.lap("bridge_abutment:51")
			add_wall(tool, side, tops, -drop - FOOT)
		LapSpy_bridge_abutment.lap("bridge_abutment:52")
		any = true
	LapSpy_bridge_abutment.lap("bridge_abutment:53")
	if not any:
		LapSpy_bridge_abutment.lap("bridge_abutment:54")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:55")
	var node := MeshInstance3D.new()
	LapSpy_bridge_abutment.lap("bridge_abutment:56")
	node.name = NODE_NAME
	LapSpy_bridge_abutment.lap("bridge_abutment:57")
	node.mesh = GpuReadback.made(tool)
	LapSpy_bridge_abutment.lap("bridge_abutment:58")
	node.material_override = stone
	LapSpy_bridge_abutment.lap("bridge_abutment:59")
	RoomGroundFrame.ground_node(view).add_child(node)

## A raised arch may now end above a deep channel. Extend only its feet
## into the river, leaving the full centre span and water sheet intact.
static func support_span(model: Node3D, drop: float) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:64")
	var arch := model.get_node("BridgeModel") as MeshInstance3D
	LapSpy_bridge_abutment.lap("bridge_abutment:65")
	var box := arch.transform * arch.mesh.get_aabb()
	LapSpy_bridge_abutment.lap("bridge_abutment:66")
	if box.position.y <= -drop or model.has_node(NODE_NAME):
		LapSpy_bridge_abutment.lap("bridge_abutment:67")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:68")
	var piers := MultiMesh.new()
	LapSpy_bridge_abutment.lap("bridge_abutment:69")
	piers.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_bridge_abutment.lap("bridge_abutment:70")
	var foot := BoxMesh.new()
	LapSpy_bridge_abutment.lap("bridge_abutment:71")
	foot.size = Vector3(DEPTH, box.position.y + drop + FOOT + 0.1, box.size.z * 0.95)
	LapSpy_bridge_abutment.lap("bridge_abutment:72")
	piers.mesh = foot
	LapSpy_bridge_abutment.lap("bridge_abutment:73")
	piers.instance_count = 2
	LapSpy_bridge_abutment.lap("bridge_abutment:74")
	for i: int in 2:
		LapSpy_bridge_abutment.lap("bridge_abutment:75")
		var x := (1.0 if i else -1.0) * (ObjectBridges.DECK_LENGTH - DEPTH) * 0.5
		LapSpy_bridge_abutment.lap("bridge_abutment:76")
		piers.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, foot.size.y * 0.5 - drop - FOOT, 0)))
	LapSpy_bridge_abutment.lap("bridge_abutment:77")
	var node: MultiMeshInstance3D = DrawReach.batch(piers, 1.0)
	LapSpy_bridge_abutment.lap("bridge_abutment:78")
	node.name = NODE_NAME
	LapSpy_bridge_abutment.lap("bridge_abutment:79")
	node.material_override = Palette.shade(null, colour_for("stone"), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	LapSpy_bridge_abutment.lap("bridge_abutment:80")
	model.add_child(node)

static func colour_for(look: String) -> Color:
	LapSpy_bridge_abutment.lap("bridge_abutment:83")
	if look.contains("marble"):
		LapSpy_bridge_abutment.lap("bridge_abutment:84")
		return Color(0.66, 0.64, 0.6)
	LapSpy_bridge_abutment.lap("bridge_abutment:85")
	if look.contains("stone"):
		LapSpy_bridge_abutment.lap("bridge_abutment:86")
		return Color(0.43, 0.43, 0.4)
	LapSpy_bridge_abutment.lap("bridge_abutment:87")
	return Color(0.36, 0.34, 0.3)

static func bank_across(catalogue: MapCatalogue, id: String, side: int) -> String:
	LapSpy_bridge_abutment.lap("bridge_abutment:90")
	var layout: MapLayout = catalogue.layout
	LapSpy_bridge_abutment.lap("bridge_abutment:91")
	for other: Variant in layout.beside(id, side):
		LapSpy_bridge_abutment.lap("bridge_abutment:92")
		var bank: String = str(other)
		LapSpy_bridge_abutment.lap("bridge_abutment:93")
		if bank == MapLayout.river_under(layout, id) or not ElevationRead.whole_cells(layout, bank) or BakedRooms.water_terrain(catalogue, bank) in Vocab.terrain("water") \
				or not ElevationRead.joined_across(catalogue, id, side, bank):
			LapSpy_bridge_abutment.lap("bridge_abutment:95")
			continue
		LapSpy_bridge_abutment.lap("bridge_abutment:96")
		if bank in layout.ground.abutting(id, side):
			LapSpy_bridge_abutment.lap("bridge_abutment:97")
			return bank
	LapSpy_bridge_abutment.lap("bridge_abutment:98")
	return ""

static func bank_edge(catalogue: MapCatalogue, id: String, side: int, bank: String) -> PackedFloat32Array:
	LapSpy_bridge_abutment.lap("bridge_abutment:101")
	var layout: MapLayout = catalogue.layout
	LapSpy_bridge_abutment.lap("bridge_abutment:102")
	var indoor: bool = BakedRooms.indoor(catalogue, bank)
	LapSpy_bridge_abutment.lap("bridge_abutment:103")
	var relief: PackedFloat32Array = catalogue.layout.ground.relief(bank)
	LapSpy_bridge_abutment.lap("bridge_abutment:104")
	var edge: PackedFloat32Array = PackedFloat32Array() if indoor else catalogue.layout.ground.edge(bank)
	LapSpy_bridge_abutment.lap("bridge_abutment:105")
	var normal: Vector2 = outward(side)
	LapSpy_bridge_abutment.lap("bridge_abutment:106")
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	LapSpy_bridge_abutment.lap("bridge_abutment:107")
	var lift: float = layout.ground.room_floor(bank) - layout.ground.room_floor(id)
	LapSpy_bridge_abutment.lap("bridge_abutment:108")
	var tops := PackedFloat32Array()
	LapSpy_bridge_abutment.lap("bridge_abutment:109")
	var count: int = int(round(2.0 * reach() / STEP))
	LapSpy_bridge_abutment.lap("bridge_abutment:110")
	for k: int in range(count + 1):
		LapSpy_bridge_abutment.lap("bridge_abutment:111")
		var along: float = -reach() + 2.0 * reach() * k / count
		LapSpy_bridge_abutment.lap("bridge_abutment:112")
		var local: Vector2 = -normal * Grid.SIZE * 0.5 + tangent * along
		LapSpy_bridge_abutment.lap("bridge_abutment:113")
		tops.append(minf(lift + GroundHeight.room_drawn_at(relief, edge, local), -UNDER_DECK))
	LapSpy_bridge_abutment.lap("bridge_abutment:114")
	return tops

static func outward(side: int) -> Vector2:
	LapSpy_bridge_abutment.lap("bridge_abutment:117")
	return Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)

static func add_wall(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:120")
	var normal: Vector2 = outward(side)
	LapSpy_bridge_abutment.lap("bridge_abutment:121")
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	LapSpy_bridge_abutment.lap("bridge_abutment:122")
	var edge: float = Grid.SIZE * 0.5
	LapSpy_bridge_abutment.lap("bridge_abutment:123")
	var at := func(across: float, along: float, height: float) -> Vector3:
		LapSpy_bridge_abutment.lap("bridge_abutment:124")
		var flat: Vector2 = normal * across + tangent * along
		LapSpy_bridge_abutment.lap("bridge_abutment:125")
		return Vector3(flat.x, height, flat.y)
	LapSpy_bridge_abutment.lap("bridge_abutment:126")
	var inward := Vector3(-normal.x, 0.0, -normal.y)
	LapSpy_bridge_abutment.lap("bridge_abutment:127")
	var count: int = tops.size() - 1
	LapSpy_bridge_abutment.lap("bridge_abutment:128")
	for k: int in range(count):
		LapSpy_bridge_abutment.lap("bridge_abutment:129")
		var a: float = -reach() + 2.0 * reach() * k / count
		LapSpy_bridge_abutment.lap("bridge_abutment:130")
		var b: float = -reach() + 2.0 * reach() * (k + 1) / count
		LapSpy_bridge_abutment.lap("bridge_abutment:131")
		var top_a: float = maxf(tops[k], bottom)
		LapSpy_bridge_abutment.lap("bridge_abutment:132")
		var top_b: float = maxf(tops[k + 1], bottom)
		LapSpy_bridge_abutment.lap("bridge_abutment:133")
		quad(tool, at.call(edge - DEPTH, a, bottom), at.call(edge - DEPTH, b, bottom), at.call(edge - DEPTH, b, top_b),
			at.call(edge - DEPTH, a, top_a), inward)
		LapSpy_bridge_abutment.lap("bridge_abutment:135")
		if tops[k] >= -UNDER_DECK - 0.001 and tops[k + 1] >= -UNDER_DECK - 0.001:
			LapSpy_bridge_abutment.lap("bridge_abutment:136")
			continue
		LapSpy_bridge_abutment.lap("bridge_abutment:137")
		quad(tool, at.call(edge - DEPTH, a, top_a), at.call(edge - DEPTH, b, top_b), at.call(edge, b, top_b), at.call(edge, a, top_a),
			Vector3.UP)
	LapSpy_bridge_abutment.lap("bridge_abutment:139")
	for end: int in [0, count]:
		LapSpy_bridge_abutment.lap("bridge_abutment:140")
		var along: float = -reach() + 2.0 * reach() * end / count
		LapSpy_bridge_abutment.lap("bridge_abutment:141")
		var top: float = maxf(tops[end], bottom)
		LapSpy_bridge_abutment.lap("bridge_abutment:142")
		var facing: Vector2 = tangent * (-1.0 if end == 0 else 1.0)
		LapSpy_bridge_abutment.lap("bridge_abutment:143")
		quad(tool, at.call(edge - DEPTH, along, bottom), at.call(edge, along, bottom), at.call(edge, along, top),
			at.call(edge - DEPTH, along, top), Vector3(facing.x, 0.0, facing.y))

const LEG_ROWS: int = 9
const LEG_FOOT: float = 1.7
const LEG_TOP: float = 2.9
const LEG_WANDER: float = 1.6

static func add_leg(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:152")
	var normal: Vector2 = outward(side)
	LapSpy_bridge_abutment.lap("bridge_abutment:153")
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	LapSpy_bridge_abutment.lap("bridge_abutment:154")
	var edge: float = Grid.SIZE * 0.5
	LapSpy_bridge_abutment.lap("bridge_abutment:155")
	var count: int = tops.size() - 1
	LapSpy_bridge_abutment.lap("bridge_abutment:156")
	var grid: Array[PackedVector3Array] = []
	LapSpy_bridge_abutment.lap("bridge_abutment:157")
	for k: int in range(count + 1):
		LapSpy_bridge_abutment.lap("bridge_abutment:158")
		var along: float = -reach() + 2.0 * reach() * k / count
		LapSpy_bridge_abutment.lap("bridge_abutment:159")
		var ends: float = smoothstep(reach(), reach() - 2.2, absf(along))
		LapSpy_bridge_abutment.lap("bridge_abutment:160")
		var top: float = maxf(tops[k] + 0.9 * (ObjectBridges.rock_noise(along * 0.6 + side * 19.0, 3.3) - 0.6), bottom + 0.5)
		LapSpy_bridge_abutment.lap("bridge_abutment:161")
		var column := PackedVector3Array()
		LapSpy_bridge_abutment.lap("bridge_abutment:162")
		for r: int in range(LEG_ROWS + 1):
			LapSpy_bridge_abutment.lap("bridge_abutment:163")
			var u: float = float(r) / LEG_ROWS
			LapSpy_bridge_abutment.lap("bridge_abutment:164")
			var height: float = lerpf(bottom, top, u)
			LapSpy_bridge_abutment.lap("bridge_abutment:165")
			var lean: float = 0.2 + (LEG_TOP - 0.2) * u * u
			LapSpy_bridge_abutment.lap("bridge_abutment:166")
			var fallen: float = (LEG_FOOT - 0.2) * pow(1.0 - u, 3.0)
			LapSpy_bridge_abutment.lap("bridge_abutment:167")
			var wander: float = LEG_WANDER * ((ObjectBridges.rock_noise(along * 0.3 + side * 37.0, height * 0.35) - 0.5) * 1.6
				+ (ObjectBridges.rock_noise(along * 0.9 + side * 53.0, height * 0.9) - 0.5) * 0.8)
			LapSpy_bridge_abutment.lap("bridge_abutment:169")
			var inward: float = maxf((lean + fallen + wander * (0.4 + 0.6 * (1.0 - u))) * ends, 0.0)
			LapSpy_bridge_abutment.lap("bridge_abutment:170")
			var flat: Vector2 = normal * (edge - inward) + tangent * along
			LapSpy_bridge_abutment.lap("bridge_abutment:171")
			column.append(Vector3(flat.x, height, flat.y))
		LapSpy_bridge_abutment.lap("bridge_abutment:172")
		grid.append(column)
	LapSpy_bridge_abutment.lap("bridge_abutment:173")
	var into := Vector3(-normal.x, 0.0, -normal.y)
	LapSpy_bridge_abutment.lap("bridge_abutment:174")
	for k: int in range(count):
		LapSpy_bridge_abutment.lap("bridge_abutment:175")
		for r: int in range(LEG_ROWS):
			LapSpy_bridge_abutment.lap("bridge_abutment:176")
			rough_triangle(tool, grid[k][r], grid[k + 1][r], grid[k + 1][r + 1], into)
			LapSpy_bridge_abutment.lap("bridge_abutment:177")
			rough_triangle(tool, grid[k][r], grid[k + 1][r + 1], grid[k][r + 1], into)
		LapSpy_bridge_abutment.lap("bridge_abutment:178")
		var back_a := Vector3(normal.x * edge + tangent.x * (-reach() + 2.0 * reach() * k / count), grid[k][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-reach() + 2.0 * reach() * k / count))
		LapSpy_bridge_abutment.lap("bridge_abutment:180")
		var back_b := Vector3(normal.x * edge + tangent.x * (-reach() + 2.0 * reach() * (k + 1) / count), grid[k + 1][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-reach() + 2.0 * reach() * (k + 1) / count))
		LapSpy_bridge_abutment.lap("bridge_abutment:182")
		rough_triangle(tool, grid[k][LEG_ROWS], grid[k + 1][LEG_ROWS], back_b, Vector3.UP)
		LapSpy_bridge_abutment.lap("bridge_abutment:183")
		rough_triangle(tool, grid[k][LEG_ROWS], back_b, back_a, Vector3.UP)

static func rough_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:186")
	var cross: Vector3 = (b - a).cross(c - a)
	LapSpy_bridge_abutment.lap("bridge_abutment:187")
	if cross.length_squared() < 1e-8:
		LapSpy_bridge_abutment.lap("bridge_abutment:188")
		return
	LapSpy_bridge_abutment.lap("bridge_abutment:189")
	if cross.dot(facing) > 0.0:
		LapSpy_bridge_abutment.lap("bridge_abutment:190")
		var swap: Vector3 = b
		LapSpy_bridge_abutment.lap("bridge_abutment:191")
		b = c
		LapSpy_bridge_abutment.lap("bridge_abutment:192")
		c = swap
		LapSpy_bridge_abutment.lap("bridge_abutment:193")
		cross = -cross
	LapSpy_bridge_abutment.lap("bridge_abutment:194")
	var face: Vector3 = -cross.normalized()
	LapSpy_bridge_abutment.lap("bridge_abutment:195")
	for corner: Vector3 in [a, b, c]:
		LapSpy_bridge_abutment.lap("bridge_abutment:196")
		tool.set_normal(face)
		LapSpy_bridge_abutment.lap("bridge_abutment:197")
		tool.add_vertex(corner)

static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	LapSpy_bridge_abutment.lap("bridge_abutment:200")
	var corners: Array[Vector3] = [a, b, c, d]
	LapSpy_bridge_abutment.lap("bridge_abutment:201")
	if (b - a).cross(c - a).dot(facing) > 0.0:
		LapSpy_bridge_abutment.lap("bridge_abutment:202")
		corners = [a, d, c, b]
	LapSpy_bridge_abutment.lap("bridge_abutment:203")
	for index: int in [0, 1, 2, 0, 2, 3]:
		LapSpy_bridge_abutment.lap("bridge_abutment:204")
		tool.set_normal(facing)
		LapSpy_bridge_abutment.lap("bridge_abutment:205")
		tool.add_vertex(corners[index])

static func reach() -> float:
	LapSpy_bridge_abutment.lap("bridge_abutment:208")
	return WayShape.deck_width() / 2.0 - 0.3
