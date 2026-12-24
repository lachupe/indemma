class_name BridgeHalf
extends RefCounted

const NODE: String = "BridgeModelArm"
const KERB: float = 0.12
const WALL_INNER: float = 0.08
const COPING_INNER: float = 0.01
const COPING_OUTER: float = 0.49
const WALL_OUTER: float = 0.57
const CORNER: float = 0.06
const ABOVE_ROAD: float = 0.08
const COPING_FOOT: float = 0.33
const WALL_FOOT: float = 0.4

static func arms_at_crown(openings: Array, width: float, profile: PackedFloat32Array) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if profile.is_empty():
		return found
	for arm: Rect2 in DeckSpans.deck_rects(0, openings, width).slice(1):
		if DrawnGround.arm_at_crown(profile, arm, ObjectBridges.DECK_LENGTH):
			found.append(arm)
	return found

static func mouth(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	return BridgeModel.mouth_volume(Vector3(arm.position.x, arm.end.x, signf(arm.get_center().y)), arm.size.x * 0.5 - KERB, profile)

static func make(mesh: Mesh, seated: Transform3D, arm: Rect2, profile: PackedFloat32Array) -> MeshInstance3D:
	var half: float = arm.size.x * 0.5
	var side: float = signf(arm.get_center().y)
	var along := Basis(Vector3.UP, -side * PI / 2.0) * Basis.from_scale(Vector3(arm.size.y / (ObjectBridges.DECK_LENGTH * 0.5), 1.0, 1.0))
	var drawn := MeshInstance3D.new()
	drawn.name = NODE
	drawn.transform = Transform3D(along, Vector3(arm.get_center().x, 0.0, side * half)) * seated
	var carved: Mesh = MeshCarve.carve(mesh, drawn.transform, hidden(arm, DrawnGround.road_lift(profile, 0.5) - BridgeModel.SINK), knots(arm, profile))
	var lift: Callable = func(x: float, z: float) -> float:
		return DrawnGround.arm_lift(profile, arm, Vector2(x, z), ObjectBridges.DECK_LENGTH) - DrawnGround.half_lift(profile, arm, z)
	var bent: ArrayMesh = BridgeArch.bent_mesh(carved, drawn.transform, lift, BridgeArch.steep_of(lift))
	drawn.mesh = bent if bent != null else carved
	return drawn

static func hidden(arm: Rect2, crown: float) -> Array[Array]:
	var half: float = arm.size.x * 0.5
	var middle: float = arm.get_center().x
	var inward: Vector3 = Vector3.FORWARD * signf(arm.get_center().y)
	var volumes: Array[Array] = [
		[Plane(inward, KERB - half)],
		[Plane(inward, -half - WALL_OUTER), Plane(Vector3.DOWN, COPING_FOOT - crown)],
		[Plane(inward, CORNER - half), Plane(Vector3.UP, crown + ABOVE_ROAD)],
	]
	for across: Vector3 in [Vector3.RIGHT, Vector3.LEFT] as Array[Vector3]:
		var from: float = across.x * middle + half
		volumes.append([Plane(across, from + WALL_INNER), Plane(inward, -half - COPING_OUTER), Plane(Vector3.UP, crown - WALL_FOOT)])
		volumes.append([Plane(across, from + COPING_INNER), Plane(inward, -half - COPING_OUTER), Plane(Vector3.UP, crown + COPING_FOOT)])
	return volumes

static func knots(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	var found: Array[Plane] = []
	var gap: float = ObjectBridges.DECK_LENGTH / (profile.size() - 1)
	for k: int in range(ceili((arm.position.x - WALL_OUTER) / gap), floori((arm.end.x + WALL_OUTER) / gap) + 1):
		found.append(Plane(Vector3.RIGHT, k * gap))
	return found
