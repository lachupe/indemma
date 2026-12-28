extends RefCounted

const ROAD_NODE := "BridgeModel"
const HALF := ObjectBridges.DECK_LENGTH * 0.5
const APRON := 1.25
const RISE := 2.85
const WIDTH := 3.0
const SPRING := 6.0
const INTERVALS := BridgeModel.INTERVALS

static func build(deck: Node3D, drop: float) -> void:
	var road := SurfaceTool.new()
	var stone := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var feet := SurfaceTool.new()
	for tool: SurfaceTool in [road, stone, trim, feet]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := PackedFloat32Array()
	for i: int in INTERVALS + 1:
		var t := float(i) / INTERVALS
		profile.append(RISE * DrawnGround.deck_profile(t))
	for i: int in range(-1, INTERVALS + 1):
		var a := -HALF - APRON if i < 0 else HALF * (2.0 * i / INTERVALS - 1.0)
		var b := HALF + APRON if i == INTERVALS else HALF * (2.0 * (i + 1) / INTERVALS - 1.0)
		var y := Vector2(profile[maxi(i, 0)], profile[mini(i + 1, INTERVALS)]) - Vector2.ONE * 0.012
		var over_water := a >= -SPRING and b <= SPRING
		var deep := Vector2.ONE * -drop
		if over_water:
			deep = Vector2(soffit(a), soffit(b))
			for sign_z: float in [-1.0, 1.0]:
				var depth := 0.61 if absf(a+b) < 0.6 else 0.44
				block(trim, a+0.009, b-0.009, deep-Vector2.ONE*0.04, deep+Vector2.ONE*depth, sign_z*WIDTH, 0.14)
			block(stone, a, b, deep, y - Vector2.ONE * 0.2, 0.0, WIDTH)
			block(road, a, b, y - Vector2.ONE * 0.22, y, 0.0, WIDTH + 0.06)
		else:
			block(feet, a, b, deep, y, 0.0, WIDTH + 0.06)
		for side: float in [-1.0, 1.0]:
			var z := side * (WIDTH - 0.2)
			block(stone if over_water else feet, a, b, y-Vector2.ONE*0.04, y+Vector2.ONE*0.82, z, 0.21)
			block(trim, a+0.005, b-0.005, y+Vector2.ONE*0.81, y+Vector2.ONE*0.96, z, 0.28)
			if absf(a) == SPRING or absf(a) == HALF:
				var top := Vector2.ONE * (y.x+1.18)
				block(feet, a-0.37, a+0.37, Vector2.ONE * -drop, top, side*3.04, 0.45)
				block(trim, a-0.44, a+0.44, top, top+Vector2.ONE*0.16, side*3.04, 0.52)
	deck.set_meta(BridgeModel.PROFILE, profile)
	deck.set_meta(ObjectBridges.WIDTH_META, 2.0 * (WIDTH-0.45))
	add(deck, ROAD_NODE, road, StreetDressing.edge_material("", false, Palette.HOUSE_WALL))
	add(deck, BridgeAbutment.NODE_NAME, feet, HouseScans.material_for("rubble", "82786a"))
	add(deck, "Vault", stone, HouseScans.material_for("stone", "988f7e", Palette.HOUSE_WALL))
	add(deck, "Coping", trim, HouseScans.material_for("stone", "d7d0bc", Palette.HOUSE_WALL))

static func soffit(x: float) -> float:
	return 1.62 - 4.1 * (1.0 - sqrt(maxf(0.0, 1.0 - (x / SPRING) ** 2)))

static func add(deck: Node3D, label: String, tool: SurfaceTool, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = GpuReadback.made(tool)
	part.material_override = material
	deck.add_child(part)

static func block(tool: SurfaceTool, a: float, b: float, low: Vector2, high: Vector2, z: float, width: float) -> void:
	var left := Vector3(a, low.x, z-width)
	var right := Vector3(b, low.y, z-width)
	var end := Vector3(b, high.y, z-width)
	var start := Vector3(a, high.x, z-width)
	var across := Vector3.BACK * width * 2.0
	BridgeAbutment.quad(tool, left, right, end, start, Vector3.FORWARD)
	BridgeAbutment.quad(tool, left+across, right+across, end+across, start+across, Vector3.BACK)
	BridgeAbutment.quad(tool, left, start, start+across, left+across, Vector3.LEFT)
	BridgeAbutment.quad(tool, right, end, end+across, right+across, Vector3.RIGHT)
	BridgeAbutment.quad(tool, start, end, end+across, start+across, Vector3(high.x-high.y, b-a, 0).normalized())
	BridgeAbutment.quad(tool, left, right, right+across, left+across, Vector3(low.y-low.x, a-b, 0).normalized())

const OPEN_RISE := 1.15
const OPEN_HALF_WIDTH := 2.4
const OPEN_WALK_EDGE := OPEN_HALF_WIDTH - 0.07
const OPEN_SPRING := HALF - 1.0

static func build_open_marble(deck: Node3D, drop: float) -> void:
	var road := SurfaceTool.new()
	var stone := SurfaceTool.new()
	var bevel := SurfaceTool.new()
	var feet := SurfaceTool.new()
	for tool: SurfaceTool in [road, stone, bevel, feet]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := PackedFloat32Array()
	for i: int in INTERVALS + 1:
		profile.append(OPEN_RISE * DrawnGround.deck_profile(float(i) / INTERVALS))
	for i: int in INTERVALS:
		var a := HALF * (2.0 * i / INTERVALS - 1.0)
		var b := HALF * (2.0 * (i + 1) / INTERVALS - 1.0)
		var y := Vector2(profile[i], profile[i + 1])
		if a < -OPEN_SPRING or b > OPEN_SPRING:
			block(feet, a, b, Vector2.ONE * -drop, y, 0.0, OPEN_HALF_WIDTH)
			continue
		var left := marble_section(a, y.x)
		var right := marble_section(b, y.y)
		for edge: int in left.size():
			var next := (edge + 1) % left.size()
			var normal := (left[next] - left[edge]).cross(right[edge] - left[edge]).normalized()
			var tool := road if edge == 0 else stone if edge in [4, 6, 8] else bevel
			BridgeAbutment.quad(tool, left[edge], right[edge], right[next], left[next], normal)
	for side: float in [-1.0, 1.0]:
		var end := side * (HALF + 0.3)
		block(feet, minf(end, side * HALF), maxf(end, side * HALF), Vector2.ONE * -drop, Vector2.ZERO, 0.0, OPEN_HALF_WIDTH)
	deck.set_meta(BridgeModel.PROFILE, profile)
	deck.set_meta(ObjectBridges.WIDTH_META, 2.0 * OPEN_WALK_EDGE)
	add(deck, ROAD_NODE, road, HouseScans.shared_for("pale_ashlar", "f0ede6", Palette.HOUSE_WALL))
	add(deck, BridgeAbutment.NODE_NAME, feet, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	add(deck, "Vault", stone, HouseScans.shared_for("pale_ashlar", "e5dfd1", Palette.HOUSE_WALL))
	add(deck, "Bevel", bevel, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))

static func marble_section(x: float, y: float) -> PackedVector3Array:
	var u := x / OPEN_SPRING
	var bottom := OPEN_RISE - 0.60 - 3.25 * (1.0 - sqrt(1.0 - u * u))
	var lip := OPEN_HALF_WIDTH
	var edge := OPEN_WALK_EDGE
	var base := edge - 0.08
	return PackedVector3Array([
		Vector3(x, y, -edge), Vector3(x, y, edge),
		Vector3(x, y - 0.05, lip), Vector3(x, y - 0.14, lip), Vector3(x, y - 0.18, edge),
		Vector3(x, bottom + 0.08, edge), Vector3(x, bottom, base),
		Vector3(x, bottom, -base), Vector3(x, bottom + 0.08, -edge),
		Vector3(x, y - 0.18, -edge), Vector3(x, y - 0.14, -lip), Vector3(x, y - 0.05, -lip)
	])
