class_name DeckLanding
extends RefCounted

const NODE: String = "DeckLanding"
const FIT: String = "landings"
const ENDS: StringName = &"deck_landings"
const DEPTH: float = 2.7
const DEPTH_ROUGH: float = 0.35
const CUT: float = 1.7
const LAP: float = 0.03
const TUCK: float = 0.15
const SHOULDER: float = 0.85
const TREAD: int = 9
const FACE: int = 12
const GAP: float = 0.32
const LEDGE_LEVEL: float = 0.1
const ROUGH: float = 0.3

static func lands(view: MapRoomView, side: int) -> bool:
	return view.sky == BakedRooms.UNDERGROUND and view.deck_front.is_empty() and side < view.open_sides.size() \
		and not view.open_sides[side] and not view.doors.has(Grid.SIDES[side])

static func ends(view: MapRoomView, yaw: float) -> Array[int]:
	var found: Array[int] = []
	for end: int in [-1, 1] as Array[int]:
		var out: Vector3 = Basis(Vector3.UP, yaw) * Vector3(end, 0.0, 0.0)
		for side: int in range(4):
			if out.dot(view.normals[side]) > 0.9 and lands(view, side):
				found.append(end)
	return found

static func cut_off(end: int) -> Array[Plane]:
	return [Plane(Vector3.RIGHT * end, ObjectBridges.DECK_LENGTH * 0.5 - CUT)]

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if not view.bridge:
		return
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	var deck: Node3D = model if model != null else BridgeArch.deck_of(view)
	if deck == null or deck.has_node(NODE):
		return
	var found: Array[int] = []
	if model != null:
		found.assign(TypedRead.arr_of(model.get_meta(ENDS, [])))
	elif (deck as RoomObjectView).turn == 0:
		found = ends(view, BridgeArch.within(deck, view).basis.get_euler().y)
	if found.is_empty():
		return
	var profile := PackedFloat32Array()
	if deck.has_meta(BridgeModel.PROFILE):
		profile = deck.get_meta(BridgeModel.PROFILE)
	var width: float = TypedRead.num_of(deck.get_meta(ObjectBridges.WIDTH_META, WayShape.deck_width()))
	var deep: bool = (view.indoor and RoomFloor.bridge_bed(catalogue, view.id) == RoomFloor.Bed.DRY and no_bed_named(catalogue, view.id)) or BridgeCatalogue.over_chasm(catalogue, view.id)
	var drop: float = RoomFloor.CHASM_DROP if deep else RoomFloor.DRY_BRIDGE_DROP + BridgeAbutment.FOOT
	var rock := MeshInstance3D.new()
	rock.name = NODE
	rock.mesh = shape(found, width * 0.5, profile, SHOULDER if model != null else 0.0, drop, view.cell())
	rock.material_override = ChasmWell.cave_rock(view, catalogue)
	DrawReach.none(rock)
	deck.add_child(rock)

static func no_bed_named(catalogue: MapCatalogue, room: String) -> bool:
	return str(BridgeCatalogue.room(OverlayKeys.stable_key(catalogue, room)).get("below", "")).is_empty()

static func shape(found: Array[int], half: float, profile: PackedFloat32Array, shoulder: float, drop: float, cell: Vector3i) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise: FastNoiseLite = ChasmWell.relief_noise()
	var steps: int = roundi(Grid.SIZE / GAP)
	for end: int in found:
		var normal: Vector3 = Vector3.RIGHT * end
		var columns: Array[PackedVector3Array] = []
		for step: int in range(steps + 1):
			columns.append(column(end, step * Grid.SIZE / steps - Grid.SIZE * 0.5, half, profile, shoulder, drop, cell, noise))
		var bends: Array[PackedVector3Array] = []
		for step: int in range(steps + 1):
			bends.append(ChasmWell.bend(columns[maxi(step - 1, 0)], columns[step], columns[mini(step + 1, steps)], normal))
		var behind := PackedVector3Array([normal, normal])
		for step: int in range(steps):
			ChasmWell.strip(tool, columns[step], columns[step + 1], bends[step], bends[step + 1])
			ChasmWell.strip(tool, back(columns[step]), back(columns[step + 1]), behind, behind)
		for step: int in [0, steps] as Array[int]:
			var facing := PackedVector3Array()
			facing.resize(columns[step].size())
			facing.fill(Vector3.FORWARD if step == 0 else Vector3.BACK)
			ChasmWell.strip(tool, ChasmWell.at_line(columns[step], normal), columns[step], facing, facing)
	return GpuReadback.made(tool)

static func back(points: PackedVector3Array) -> PackedVector3Array:
	return PackedVector3Array([points[0], Vector3(points[0].x, points[-1].y, points[0].z)])

static func column(end: int, z: float, half: float, profile: PackedFloat32Array, shoulder: float, drop: float, cell: Vector3i, noise: FastNoiseLite) -> PackedVector3Array:
	var line: float = ObjectBridges.DECK_LENGTH * 0.5
	var on_map := Vector3(cell.x, 0.0, -cell.y) * Grid.SIZE
	var front: float = DEPTH + DEPTH_ROUGH * clampf(2.0 * noise.get_noise_3dv(on_map + Vector3(end * line, 0.0, z)), -1.0, 1.0)
	var points := PackedVector3Array()
	for row: int in range(TREAD + 1):
		var into: float = front * row / TREAD
		var at := Vector3(end * (line - into), 0.0, z)
		at.y = top(at, into, front, half, profile, shoulder, noise.get_noise_3dv(on_map + at * 2.0))
		points.append(at)
	var lip: float = points[-1].y
	for row: int in range(1, FACE + 1):
		var share: float = pow(float(row) / FACE, 1.4)
		var at := Vector3(end * (line - front), lerpf(lip, -drop, share), z)
		var out: float = ChasmWell.RELIEF * noise.get_noise_3dv(on_map + at * 1.5) * smoothstep(0.0, 0.2, share)
		at.x -= end * out
		points.append(at)
	return points

static func top(at: Vector3, into: float, front: float, half: float, profile: PackedFloat32Array, shoulder: float, rough: float) -> float:
	var beside: float = absf(at.z)
	var road: float = 0.0
	if not profile.is_empty():
		road = DrawnGround.road_lift(profile, at.x / ObjectBridges.DECK_LENGTH + 0.5) - BridgeModel.SINK
	road += lerpf(LAP, -TUCK, smoothstep(CUT, front, into))
	var wild: float = smoothstep(half + 0.4, half + 2.4, beside)
	var knee: float = smoothstep(half - 0.1, half + 0.15, beside) * (1.0 - smoothstep(half + 0.7, half + 1.8, beside))
	return lerpf(road, LEDGE_LEVEL + ROUGH * rough, wild) + knee * (shoulder + ROUGH * rough) * (1.0 - smoothstep(CUT + 0.2, front, into)) * signf(shoulder)
