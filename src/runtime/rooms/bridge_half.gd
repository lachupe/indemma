class_name BridgeHalf
extends RefCounted

const NODE: String = "BridgeModelArm"
const KERB: float = 0.23
const WALL_OUTER: float = 0.57
const COPING_FOOT: float = 0.33
const LIP: float = 0.1

static func arms_at_crown(openings: Array, width: float, profile: PackedFloat32Array) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if profile.is_empty():
		return found
	for arm: Rect2 in DeckSpans.deck_rects(0, openings, width).slice(1):
		if DrawnGround.arm_at_crown(profile, arm, ObjectBridges.DECK_LENGTH):
			found.append(arm)
	return found

static func mouth(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	var side: float = signf(arm.get_center().y)
	var volume: Array[Plane] = BridgeModel.mouth_volume(Vector3(arm.position.x, arm.end.x, side), arm.size.x * 0.5 - KERB, profile)
	for q: int in [0, 1]:
		var flank: Plane = mitre(arm, volume[q].normal.x)
		volume[q] = Plane(-flank.normal, -flank.d)
	return volume

static func mitre(arm: Rect2, across: float) -> Plane:
	return Plane(Vector3(across, 0.0, -signf(arm.get_center().y)).normalized(), Vector3(arm.get_center().x, 0.0, 0.0))

static func make(mesh: Mesh, seated: Transform3D, arm: Rect2, profile: PackedFloat32Array) -> MeshInstance3D:
	var half: float = arm.size.x * 0.5
	var side: float = signf(arm.get_center().y)
	var along := Basis(Vector3.UP, -side * PI / 2.0) * Basis.from_scale(Vector3(arm.size.y / (ObjectBridges.DECK_LENGTH * 0.5), 1.0, 1.0))
	var drawn := MeshInstance3D.new()
	drawn.name = NODE
	drawn.transform = Transform3D(along, Vector3(arm.get_center().x, 0.0, side * half)) * seated
	var carved: Mesh = MeshCarve.carve(mesh, drawn.transform, hidden(arm, DrawnGround.road_lift(profile, 0.5) - BridgeModel.SINK), knots(arm, profile), LIP)
	var crown: float = DrawnGround.road_lift(profile, 0.5)
	var lift: Callable = func(x: float, z: float) -> float:
		var rise: float = DrawnGround.arm_lift(profile, arm, Vector2(x, z), ObjectBridges.DECK_LENGTH) - DrawnGround.half_lift(profile, arm, z)
		var beside: float = absf(x - arm.get_center().x)
		if beside > half:
			rise += (crown - DrawnGround.half_lift(profile, arm, side * beside)) * DrawnGround.arm_share(arm, z)
		return rise
	var bent: ArrayMesh = BridgeArch.bent_mesh(carved, drawn.transform, lift, BridgeArch.steep_of(lift))
	drawn.mesh = bent if bent != null else carved
	return drawn

static func hidden(arm: Rect2, crown: float) -> Array[Array]:
	var half: float = arm.size.x * 0.5
	var inward: Vector3 = Vector3.FORWARD * signf(arm.get_center().y)
	var volumes: Array[Array] = [
		[Plane(inward, KERB - half)],
		[Plane(inward, -half - WALL_OUTER), Plane(Vector3.DOWN, COPING_FOOT - crown)],
	]
	for across: float in [1.0, -1.0] as Array[float]:
		volumes.append([mitre(arm, across), Plane(Vector3.UP, crown - COPING_FOOT)])
	return volumes

static func knots(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	var found: Array[Plane] = []
	var gap: float = ObjectBridges.DECK_LENGTH / (profile.size() - 1)
	for k: int in range(ceili((arm.position.x - WALL_OUTER) / gap), floori((arm.end.x + WALL_OUTER) / gap) + 1):
		found.append(Plane(Vector3.RIGHT, k * gap))
	return found
