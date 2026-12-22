extends RefCounted

const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const HALF := ObjectBridges.DECK_LENGTH * 0.5
const EDGE := 2.65
const APRON := 0.24

# Work in the same stretched room coordinates as the way windows. In a long
# room a side exit can be a whole half-cell away from the deck centre.
static func landings(catalogue: MapCatalogue, id: String, yaw: float) -> Array:
	var result := []
	var local := Basis(Vector3.UP, -snappedf(yaw, PI * 0.5))
	for side: String in Grid.SIDES:
		var face := HouseDoor.entry_face(catalogue, id, side)
		if face.is_empty() or TypedRead.flag(face, "secret"):
			continue
		var point := local * WayObject.window_transform(face).origin
		if absf(point.z) > absf(point.x):
			result.append(Vector2(point.x, point.z))
	return result

static func build(deck: Node3D, drop: float, exits: Array) -> void:
	var planks := SurfaceTool.new()
	var worn := SurfaceTool.new()
	var piles := SurfaceTool.new()
	var treads := SurfaceTool.new()
	var worn_treads := SurfaceTool.new()
	for tool: SurfaceTool in [planks, worn, piles, treads, worn_treads]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 2.0 * (HALF + APRON)
	var step := length / 76.0
	var boards: Array[AABB] = []
	for i: int in 76:
		var size := Vector3(step, 0.19, EDGE * 2.0 + 0.11 * sin(11.3 * i))
		boards.append(AABB(Vector3(step * (i + 0.5) - length * 0.5, -0.105, 0) - size * 0.5, size))
	boards = HouseKitCrown.lapped(boards, Vector3.UP)
	for i: int in boards.size():
		box(worn if i % 7 in [1, 4] else planks, boards[i].get_center(), boards[i].size)
	for z: float in [-2.24, 0.0, 2.24]:
		box(piles, Vector3(0, -0.35, z), Vector3(length, 0.33, 0.3))
		for i: int in range(-3, 4):
			pile(piles, 2.5 * i, z, drop)
	for point: Vector2 in exits:
		var reach := absf(point.y) + APRON - EDGE
		var side := signf(point.y)
		var count := ceili(reach / 0.28)
		var arm: Array[AABB] = []
		for i: int in count:
			var size := Vector3(2.4, 0.19, reach / count)
			arm.append(AABB(Vector3(point.x, -0.11, side * (EDGE + reach * (i + 0.5) / count)) - size * 0.5, size))
		arm = HouseKitCrown.lapped(arm, Vector3.UP)
		for i: int in arm.size():
			box(worn_treads if i % 4 == 2 else treads, arm[i].get_center(), arm[i].size)
		for x: float in [point.x - 0.94, point.x + 0.94]:
			box(piles, Vector3(x, -0.36, side * (EDGE + reach * 0.5)), Vector3(0.18, 0.33, reach + 0.7))
			for z: float in [EDGE + 0.3, EDGE + reach - 0.45]:
				pile(piles, x, side * z, drop)
	deck.set_meta(ObjectBridges.WIDTH_META, 2.0 * (EDGE - 0.14))
	HighBridge.add(deck, "BridgeModel", planks, HouseKitCrown.material_for("plank", "95846f", Palette.HOUSE_WALL))
	HighBridge.add(deck, "Weathered", worn, HouseKitCrown.material_for("plank", "7b6c5a", Palette.HOUSE_WALL))
	HighBridge.add(deck, "Piles", piles, HouseKitCrown.material_for("timber", "6b5a48", Palette.HOUSE_WALL))
	if not exits.is_empty():
		HighBridge.add(deck, "Treads", treads, HouseKitCrown.material_for("oak", "ab9a84", Palette.HOUSE_WALL))
		HighBridge.add(deck, "WornTreads", worn_treads, HouseKitCrown.material_for("oak", "8f7e68", Palette.HOUSE_WALL))

static func pile(tool: SurfaceTool, x: float, z: float, drop: float) -> void:
	box(tool, Vector3(x, -(drop + 0.47) * 0.5, z), Vector3(0.21, drop - 0.47, 0.33))

static func box(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	HouseKitCrown._append_box(tool, size, Transform3D(Basis.IDENTITY, at))
