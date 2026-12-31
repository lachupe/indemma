class_name BridgeHalf
extends RefCounted
const LapSpy_bridge_half = preload("res://tools/lap_spy.gd")

const NODE: String = "BridgeModelArm"
const KERB: float = 0.23
const WALL_OUTER: float = 0.57
const COPING_FOOT: float = 0.33
const LIP: float = 0.1

static func arms_at_crown(openings: Array, width: float, profile: PackedFloat32Array) -> Array[Rect2]:
	LapSpy_bridge_half.lap("bridge_half:11")
	var found: Array[Rect2] = []
	LapSpy_bridge_half.lap("bridge_half:12")
	if profile.is_empty():
		LapSpy_bridge_half.lap("bridge_half:13")
		return found
	LapSpy_bridge_half.lap("bridge_half:14")
	for arm: Rect2 in DeckSpans.deck_rects(0, openings, width).slice(1):
		LapSpy_bridge_half.lap("bridge_half:15")
		if DrawnGround.arm_at_crown(profile, arm, ObjectBridges.DECK_LENGTH):
			LapSpy_bridge_half.lap("bridge_half:16")
			found.append(arm)
	LapSpy_bridge_half.lap("bridge_half:17")
	return found

static func mouth(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	LapSpy_bridge_half.lap("bridge_half:20")
	var side: float = signf(arm.get_center().y)
	LapSpy_bridge_half.lap("bridge_half:21")
	var volume: Array[Plane] = BridgeModel.mouth_volume(Vector3(arm.position.x, arm.end.x, side), arm.size.x * 0.5 - KERB, profile)
	LapSpy_bridge_half.lap("bridge_half:22")
	for q: int in [0, 1]:
		LapSpy_bridge_half.lap("bridge_half:23")
		var flank: Plane = mitre(arm, volume[q].normal.x)
		LapSpy_bridge_half.lap("bridge_half:24")
		volume[q] = Plane(-flank.normal, -flank.d)
	LapSpy_bridge_half.lap("bridge_half:25")
	return volume

static func mitre(arm: Rect2, across: float) -> Plane:
	LapSpy_bridge_half.lap("bridge_half:28")
	return Plane(Vector3(across, 0.0, -signf(arm.get_center().y)).normalized(), Vector3(arm.get_center().x, 0.0, 0.0))

static func placed(arm: Rect2, seated: Transform3D) -> Transform3D:
	LapSpy_bridge_half.lap("bridge_half:31")
	var side: float = signf(arm.get_center().y)
	LapSpy_bridge_half.lap("bridge_half:32")
	var along := Basis(Vector3.UP, -side * PI / 2.0) * Basis.from_scale(Vector3(arm.size.y / (ObjectBridges.DECK_LENGTH * 0.5), 1.0, 1.0))
	LapSpy_bridge_half.lap("bridge_half:33")
	return Transform3D(along, Vector3(arm.get_center().x, 0.0, side * arm.size.x * 0.5)) * seated

static func shape(surfaces: Array[Array], stood: Transform3D, arm: Rect2, profile: PackedFloat32Array) -> ArrayMesh:
	LapSpy_bridge_half.lap("bridge_half:36")
	var half: float = arm.size.x * 0.5
	LapSpy_bridge_half.lap("bridge_half:37")
	var side: float = signf(arm.get_center().y)
	LapSpy_bridge_half.lap("bridge_half:38")
	var crown: float = DrawnGround.road_lift(profile, 0.5)
	LapSpy_bridge_half.lap("bridge_half:39")
	var carved: ArrayMesh = MeshCarve.carve_surfaces(surfaces, stood, hidden(arm, crown - BridgeModel.SINK), knots(arm, profile), LIP)
	LapSpy_bridge_half.lap("bridge_half:40")
	if carved == null:
		LapSpy_bridge_half.lap("bridge_half:41")
		return null
	LapSpy_bridge_half.lap("bridge_half:42")
	var lift: Callable = func(x: float, z: float) -> float:
		LapSpy_bridge_half.lap("bridge_half:43")
		var rise: float = DrawnGround.crown_lift(profile, arm, Vector2(x, z), ObjectBridges.DECK_LENGTH) - DrawnGround.half_lift(profile, arm, z)
		LapSpy_bridge_half.lap("bridge_half:44")
		var beside: float = absf(x - arm.get_center().x)
		LapSpy_bridge_half.lap("bridge_half:45")
		if beside > half:
			LapSpy_bridge_half.lap("bridge_half:46")
			rise += (crown - DrawnGround.half_lift(profile, arm, side * beside)) * DrawnGround.arm_share(arm, z)
		LapSpy_bridge_half.lap("bridge_half:47")
		return rise
	LapSpy_bridge_half.lap("bridge_half:48")
	return BridgeArch.bent_mesh(carved, stood, lift, BridgeArch.steep_of(lift))

static func node(mesh: Mesh, stood: Transform3D) -> MeshInstance3D:
	LapSpy_bridge_half.lap("bridge_half:51")
	var drawn := MeshInstance3D.new()
	LapSpy_bridge_half.lap("bridge_half:52")
	drawn.name = NODE
	LapSpy_bridge_half.lap("bridge_half:53")
	drawn.transform = stood
	LapSpy_bridge_half.lap("bridge_half:54")
	drawn.mesh = mesh
	LapSpy_bridge_half.lap("bridge_half:55")
	return drawn

static func hidden(arm: Rect2, crown: float) -> Array[Array]:
	LapSpy_bridge_half.lap("bridge_half:58")
	var half: float = arm.size.x * 0.5
	LapSpy_bridge_half.lap("bridge_half:59")
	var inward: Vector3 = Vector3.FORWARD * signf(arm.get_center().y)
	LapSpy_bridge_half.lap("bridge_half:60")
	var volumes: Array[Array] = [
		[Plane(inward, KERB - half)],
		[Plane(inward, -half - WALL_OUTER), Plane(Vector3.DOWN, COPING_FOOT - crown)],
	]
	LapSpy_bridge_half.lap("bridge_half:64")
	for across: float in [1.0, -1.0] as Array[float]:
		LapSpy_bridge_half.lap("bridge_half:65")
		volumes.append([mitre(arm, across), Plane(Vector3.UP, crown - COPING_FOOT)])
	LapSpy_bridge_half.lap("bridge_half:66")
	return volumes

static func knots(arm: Rect2, profile: PackedFloat32Array) -> Array[Plane]:
	LapSpy_bridge_half.lap("bridge_half:69")
	var found: Array[Plane] = []
	LapSpy_bridge_half.lap("bridge_half:70")
	var gap: float = ObjectBridges.DECK_LENGTH / (profile.size() - 1)
	LapSpy_bridge_half.lap("bridge_half:71")
	for k: int in range(ceili((arm.position.x - WALL_OUTER) / gap), floori((arm.end.x + WALL_OUTER) / gap) + 1):
		LapSpy_bridge_half.lap("bridge_half:72")
		found.append(Plane(Vector3.RIGHT, k * gap))
	LapSpy_bridge_half.lap("bridge_half:73")
	return found
