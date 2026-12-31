extends RefCounted
const LapSpy_high_bridge = preload("res://tools/lap_spy.gd")

const ROAD_NODE := "BridgeModel"
const HALF := ObjectBridges.DECK_LENGTH * 0.5
const APRON := 1.25
const RISE := 2.85
const WIDTH := 3.0
const SPRING := 6.0
const INTERVALS := BridgeModel.INTERVALS

static func build(deck: Node3D, drop: float) -> void:
	LapSpy_high_bridge.lap("high_bridge:12")
	var road := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:13")
	var stone := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:14")
	var trim := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:15")
	var feet := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:16")
	for tool: SurfaceTool in [road, stone, trim, feet]:
		LapSpy_high_bridge.lap("high_bridge:17")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_high_bridge.lap("high_bridge:18")
	var profile := PackedFloat32Array()
	LapSpy_high_bridge.lap("high_bridge:19")
	for i: int in INTERVALS + 1:
		LapSpy_high_bridge.lap("high_bridge:20")
		var t := float(i) / INTERVALS
		LapSpy_high_bridge.lap("high_bridge:21")
		profile.append(RISE * DrawnGround.deck_profile(t))
	LapSpy_high_bridge.lap("high_bridge:22")
	for i: int in range(-1, INTERVALS + 1):
		LapSpy_high_bridge.lap("high_bridge:23")
		var a := -HALF - APRON if i < 0 else HALF * (2.0 * i / INTERVALS - 1.0)
		LapSpy_high_bridge.lap("high_bridge:24")
		var b := HALF + APRON if i == INTERVALS else HALF * (2.0 * (i + 1) / INTERVALS - 1.0)
		LapSpy_high_bridge.lap("high_bridge:25")
		var y := Vector2(profile[maxi(i, 0)], profile[mini(i + 1, INTERVALS)]) - Vector2.ONE * 0.012
		LapSpy_high_bridge.lap("high_bridge:26")
		var over_water := a >= -SPRING and b <= SPRING
		LapSpy_high_bridge.lap("high_bridge:27")
		var deep := Vector2.ONE * -drop
		LapSpy_high_bridge.lap("high_bridge:28")
		if over_water:
			LapSpy_high_bridge.lap("high_bridge:29")
			deep = Vector2(soffit(a), soffit(b))
			LapSpy_high_bridge.lap("high_bridge:30")
			for sign_z: float in [-1.0, 1.0]:
				LapSpy_high_bridge.lap("high_bridge:31")
				var depth := 0.61 if absf(a+b) < 0.6 else 0.44
				LapSpy_high_bridge.lap("high_bridge:32")
				block(trim, a+0.009, b-0.009, deep-Vector2.ONE*0.04, deep+Vector2.ONE*depth, sign_z*WIDTH, 0.14)
			LapSpy_high_bridge.lap("high_bridge:33")
			block(stone, a, b, deep, y - Vector2.ONE * 0.2, 0.0, WIDTH)
			LapSpy_high_bridge.lap("high_bridge:34")
			block(road, a, b, y - Vector2.ONE * 0.22, y, 0.0, WIDTH + 0.06)
		else:
			LapSpy_high_bridge.lap("high_bridge:36")
			block(feet, a, b, deep, y, 0.0, WIDTH + 0.06)
		LapSpy_high_bridge.lap("high_bridge:37")
		for side: float in [-1.0, 1.0]:
			LapSpy_high_bridge.lap("high_bridge:38")
			var z := side * (WIDTH - 0.2)
			LapSpy_high_bridge.lap("high_bridge:39")
			block(stone if over_water else feet, a, b, y-Vector2.ONE*0.04, y+Vector2.ONE*0.82, z, 0.21)
			LapSpy_high_bridge.lap("high_bridge:40")
			block(trim, a+0.005, b-0.005, y+Vector2.ONE*0.81, y+Vector2.ONE*0.96, z, 0.28)
			LapSpy_high_bridge.lap("high_bridge:41")
			if absf(a) == SPRING or absf(a) == HALF:
				LapSpy_high_bridge.lap("high_bridge:42")
				var top := Vector2.ONE * (y.x+1.18)
				LapSpy_high_bridge.lap("high_bridge:43")
				block(feet, a-0.37, a+0.37, Vector2.ONE * -drop, top, side*3.04, 0.45)
				LapSpy_high_bridge.lap("high_bridge:44")
				block(trim, a-0.44, a+0.44, top, top+Vector2.ONE*0.16, side*3.04, 0.52)
	LapSpy_high_bridge.lap("high_bridge:45")
	deck.set_meta(BridgeModel.PROFILE, profile)
	LapSpy_high_bridge.lap("high_bridge:46")
	deck.set_meta(ObjectBridges.WIDTH_META, 2.0 * (WIDTH-0.45))
	LapSpy_high_bridge.lap("high_bridge:47")
	add(deck, ROAD_NODE, road, StreetDressing.edge_material("", false, Palette.HOUSE_WALL))
	LapSpy_high_bridge.lap("high_bridge:48")
	add(deck, BridgeAbutment.NODE_NAME, feet, HouseScans.material_for("rubble", "82786a"))
	LapSpy_high_bridge.lap("high_bridge:49")
	add(deck, "Vault", stone, HouseScans.material_for("stone", "988f7e", Palette.HOUSE_WALL))
	LapSpy_high_bridge.lap("high_bridge:50")
	add(deck, "Coping", trim, HouseScans.material_for("stone", "d7d0bc", Palette.HOUSE_WALL))

static func soffit(x: float) -> float:
	LapSpy_high_bridge.lap("high_bridge:53")
	return 1.62 - 4.1 * (1.0 - sqrt(maxf(0.0, 1.0 - (x / SPRING) ** 2)))

static func add(deck: Node3D, label: String, tool: SurfaceTool, material: Material) -> void:
	LapSpy_high_bridge.lap("high_bridge:56")
	var part := MeshInstance3D.new()
	LapSpy_high_bridge.lap("high_bridge:57")
	part.name = label
	LapSpy_high_bridge.lap("high_bridge:58")
	part.mesh = GpuReadback.made(tool)
	LapSpy_high_bridge.lap("high_bridge:59")
	part.material_override = material
	LapSpy_high_bridge.lap("high_bridge:60")
	deck.add_child(part)

static func block(tool: SurfaceTool, a: float, b: float, low: Vector2, high: Vector2, z: float, width: float) -> void:
	LapSpy_high_bridge.lap("high_bridge:63")
	var left := Vector3(a, low.x, z-width)
	LapSpy_high_bridge.lap("high_bridge:64")
	var right := Vector3(b, low.y, z-width)
	LapSpy_high_bridge.lap("high_bridge:65")
	var end := Vector3(b, high.y, z-width)
	LapSpy_high_bridge.lap("high_bridge:66")
	var start := Vector3(a, high.x, z-width)
	LapSpy_high_bridge.lap("high_bridge:67")
	var across := Vector3.BACK * width * 2.0
	LapSpy_high_bridge.lap("high_bridge:68")
	BridgeAbutment.quad(tool, left, right, end, start, Vector3.FORWARD)
	LapSpy_high_bridge.lap("high_bridge:69")
	BridgeAbutment.quad(tool, left+across, right+across, end+across, start+across, Vector3.BACK)
	LapSpy_high_bridge.lap("high_bridge:70")
	BridgeAbutment.quad(tool, left, start, start+across, left+across, Vector3.LEFT)
	LapSpy_high_bridge.lap("high_bridge:71")
	BridgeAbutment.quad(tool, right, end, end+across, right+across, Vector3.RIGHT)
	LapSpy_high_bridge.lap("high_bridge:72")
	BridgeAbutment.quad(tool, start, end, end+across, start+across, Vector3(high.x-high.y, b-a, 0).normalized())
	LapSpy_high_bridge.lap("high_bridge:73")
	BridgeAbutment.quad(tool, left, right, right+across, left+across, Vector3(low.y-low.x, a-b, 0).normalized())

const OPEN_RISE := 1.15
const OPEN_HALF_WIDTH := 2.4
const OPEN_WALK_EDGE := OPEN_HALF_WIDTH - 0.07
const OPEN_SPRING := HALF - 1.0

static func build_open_marble(deck: Node3D, drop: float) -> void:
	LapSpy_high_bridge.lap("high_bridge:81")
	var road := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:82")
	var stone := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:83")
	var bevel := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:84")
	var feet := SurfaceTool.new()
	LapSpy_high_bridge.lap("high_bridge:85")
	for tool: SurfaceTool in [road, stone, bevel, feet]:
		LapSpy_high_bridge.lap("high_bridge:86")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_high_bridge.lap("high_bridge:87")
	var profile := PackedFloat32Array()
	LapSpy_high_bridge.lap("high_bridge:88")
	for i: int in INTERVALS + 1:
		LapSpy_high_bridge.lap("high_bridge:89")
		profile.append(OPEN_RISE * DrawnGround.deck_profile(float(i) / INTERVALS))
	LapSpy_high_bridge.lap("high_bridge:90")
	for i: int in INTERVALS:
		LapSpy_high_bridge.lap("high_bridge:91")
		var a := HALF * (2.0 * i / INTERVALS - 1.0)
		LapSpy_high_bridge.lap("high_bridge:92")
		var b := HALF * (2.0 * (i + 1) / INTERVALS - 1.0)
		LapSpy_high_bridge.lap("high_bridge:93")
		var y := Vector2(profile[i], profile[i + 1])
		LapSpy_high_bridge.lap("high_bridge:94")
		if a < -OPEN_SPRING or b > OPEN_SPRING:
			LapSpy_high_bridge.lap("high_bridge:95")
			block(feet, a, b, Vector2.ONE * -drop, y, 0.0, OPEN_HALF_WIDTH)
			LapSpy_high_bridge.lap("high_bridge:96")
			continue
		LapSpy_high_bridge.lap("high_bridge:97")
		var left := marble_section(a, y.x)
		LapSpy_high_bridge.lap("high_bridge:98")
		var right := marble_section(b, y.y)
		LapSpy_high_bridge.lap("high_bridge:99")
		for edge: int in left.size():
			LapSpy_high_bridge.lap("high_bridge:100")
			var next := (edge + 1) % left.size()
			LapSpy_high_bridge.lap("high_bridge:101")
			var normal := (left[next] - left[edge]).cross(right[edge] - left[edge]).normalized()
			LapSpy_high_bridge.lap("high_bridge:102")
			var tool := road if edge == 0 else stone if edge in [4, 6, 8] else bevel
			LapSpy_high_bridge.lap("high_bridge:103")
			BridgeAbutment.quad(tool, left[edge], right[edge], right[next], left[next], normal)
	LapSpy_high_bridge.lap("high_bridge:104")
	for side: float in [-1.0, 1.0]:
		LapSpy_high_bridge.lap("high_bridge:105")
		var end := side * (HALF + 0.3)
		LapSpy_high_bridge.lap("high_bridge:106")
		block(feet, minf(end, side * HALF), maxf(end, side * HALF), Vector2.ONE * -drop, Vector2.ZERO, 0.0, OPEN_HALF_WIDTH)
	LapSpy_high_bridge.lap("high_bridge:107")
	deck.set_meta(BridgeModel.PROFILE, profile)
	LapSpy_high_bridge.lap("high_bridge:108")
	deck.set_meta(ObjectBridges.WIDTH_META, 2.0 * OPEN_WALK_EDGE)
	LapSpy_high_bridge.lap("high_bridge:109")
	add(deck, ROAD_NODE, road, HouseScans.shared_for("pale_ashlar", "f0ede6", Palette.HOUSE_WALL))
	LapSpy_high_bridge.lap("high_bridge:110")
	add(deck, BridgeAbutment.NODE_NAME, feet, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	LapSpy_high_bridge.lap("high_bridge:111")
	add(deck, "Vault", stone, HouseScans.shared_for("pale_ashlar", "e5dfd1", Palette.HOUSE_WALL))
	LapSpy_high_bridge.lap("high_bridge:112")
	add(deck, "Bevel", bevel, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))

static func marble_section(x: float, y: float) -> PackedVector3Array:
	LapSpy_high_bridge.lap("high_bridge:115")
	var u := x / OPEN_SPRING
	LapSpy_high_bridge.lap("high_bridge:116")
	var bottom := OPEN_RISE - 0.60 - 3.25 * (1.0 - sqrt(1.0 - u * u))
	LapSpy_high_bridge.lap("high_bridge:117")
	var lip := OPEN_HALF_WIDTH
	LapSpy_high_bridge.lap("high_bridge:118")
	var edge := OPEN_WALK_EDGE
	LapSpy_high_bridge.lap("high_bridge:119")
	var base := edge - 0.08
	LapSpy_high_bridge.lap("high_bridge:120")
	return PackedVector3Array([
		Vector3(x, y, -edge), Vector3(x, y, edge),
		Vector3(x, y - 0.05, lip), Vector3(x, y - 0.14, lip), Vector3(x, y - 0.18, edge),
		Vector3(x, bottom + 0.08, edge), Vector3(x, bottom, base),
		Vector3(x, bottom, -base), Vector3(x, bottom + 0.08, -edge),
		Vector3(x, y - 0.18, -edge), Vector3(x, y - 0.14, -lip), Vector3(x, y - 0.05, -lip)
	])
