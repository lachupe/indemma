extends RefCounted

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
	add(deck, "BridgeModel", road, StreetDressing.edge_material("", false, Palette.HOUSE_WALL))
	add(deck, BridgeAbutment.NODE_NAME, feet, HouseKitCrown.material_for("rubble", "82786a"))
	add(deck, "Vault", stone, HouseKitCrown.material_for("stone", "988f7e", Palette.HOUSE_WALL))
	add(deck, "Coping", trim, HouseKitCrown.material_for("stone", "d7d0bc", Palette.HOUSE_WALL))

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
