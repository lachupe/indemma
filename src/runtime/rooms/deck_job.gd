class_name DeckJob
extends PlanJob

const KEPT: StringName = &"bridge_carved_decks"
const CARVES: StringName = &"bridge_deck_carves"

var mesh: Mesh = null
var surfaces: Array[Array] = []
var placed := Transform3D.IDENTITY
var profile := PackedFloat32Array()
var width: float = 0.0
var halves: Array[Rect2] = []
var others: Array = []
var elbow := Vector2i.ZERO
var mouths: Array[Array] = []
var key: Array = []
var made: Array[Mesh] = []
var carved := Vector2i.ZERO

static func of(source: Mesh, walk: Dictionary, grown: float, yaw: float, arch: bool, openings: Array, turning := Vector2i.ZERO) -> DeckJob:
	var job := DeckJob.new()
	job.mesh = source
	job.take_seat(walk, grown, yaw, arch)
	job.cut_for(openings)
	if turning != Vector2i.ZERO and job.halves.size() == 1 and job.others.is_empty():
		job.turn_at(turning)
	job.key = [PackedVector3Array(openings), job.elbow, job.width, job.placed, job.profile]
	return job

static func plan(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if view.plans == null or view.miniature or overlay == null or not view.bridge:
		return
	var stable: String = OverlayKeys.stable_key(catalogue, view.id)
	if PropLooks.bridge_model(stable).is_empty():
		return
	var name: String = DeckArms.deck_of(catalogue, overlay, view.id)
	if PropNames.kind_of(name) != DeckArms.DECK:
		return
	var slot: Dictionary = PropSlots.span_slot(view, Grid.SIDES.find(PropNames.side_of(name)))
	if slot.has("turn") or TypedRead.arr(slot, "openings").is_empty():
		return
	var piece: String = BridgeModel.piece_of(PropLooks.bridge_look(catalogue, view.id, stable, DeckArms.DECK, PropNames.appearance_of(name), slot))
	if piece.is_empty() or piece in BridgeModel.BUILT or piece in BridgeModel.CORNER_PIECES:
		return
	var source: Mesh = NatureMeshes.mesh(piece)
	var walk: Dictionary = BridgeCatalogue.walk_of(piece)
	if source == null or walk.is_empty():
		return
	var fit: Dictionary = TypedRead.dict_of(slot.get(BridgeModel.FIT_SLOT, {}))
	var job := DeckJob.of(source, walk, float(fit.get(BridgeCatalogue.FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(BridgeCatalogue.FIT_YAW, 0.0))),
		bool(fit.get(BridgeModel.FIT_ARCH, false)), TypedRead.arr(fit, "openings"), DeckElbow.told(fit))
	if job.mouths.is_empty() or not job.kept().is_empty():
		return
	RoomPlans.plan(view, job)

func take_seat(walk: Dictionary, grown: float, yaw: float, arch: bool) -> void:
	var box: AABB = mesh.get_aabb()
	var along_z: bool = BridgeModel.along_z(box)
	var across: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	var size: Vector3 = Vector3.ONE * grown
	var seat: float = (box.position.y + TypedRead.num(walk, "top")) * grown
	if arch and grown == 1.0 and yaw == 0.0:
		profile = BridgeModel.road_profile(mesh)
		profile = profile.duplicate()
	if not profile.is_empty():
		var factor: float = ObjectBridges.DECK_LENGTH / (BridgeModel.ROAD_SHARE * maxf(box.size.x, box.size.z))
		size = Vector3(1, 1, factor) if along_z else Vector3(factor, 1, 1)
		seat = (profile[0] + profile[-1]) * 0.5
		for i: int in range(profile.size()):
			profile[i] -= seat
	var turned := Basis.from_euler(Vector3(0.0, (PI / 2 if along_z else 0.0) + yaw, 0.0)) * Basis.from_scale(size)
	var road: Vector3 = turned * (box.get_center() + across * TypedRead.num(walk, "across"))
	placed = Transform3D(turned, Vector3(-road.x, -seat - BridgeModel.SINK, -road.z))
	width = TypedRead.num(walk, "width") * grown

func cut_for(openings: Array) -> void:
	halves = BridgeHalf.arms_at_crown(openings, width, profile)
	others = openings.filter(func(row: Vector3) -> bool: return BridgeHalf.arms_at_crown([row], width, profile).is_empty())
	for row: Vector3 in others:
		for mouth: Vector3 in DeckSpans.edge_openings([row], width):
			mouths.append(BridgeModel.mouth_volume(mouth, width * 0.5 - 0.05, profile if DeckSpans.is_arm(row) else PackedFloat32Array()))
	for arm: Rect2 in halves:
		mouths.append(BridgeHalf.mouth(arm, profile))

func turn_at(turning: Vector2i) -> void:
	elbow = turning
	halves = []
	mouths = [DeckElbow.beyond(elbow)]

func kept() -> Array[Mesh]:
	var none: Array[Mesh] = []
	return (mesh.get_meta(KEPT, {}) as Dictionary).get(key, none)

func shapes() -> Array[Mesh]:
	if mouths.is_empty():
		return [mesh]
	if kept().is_empty():
		compute(false)
		note_carve()
		keep()
	return kept()

func keep() -> void:
	var decks: Dictionary = mesh.get_meta(KEPT, {})
	decks[key] = made
	mesh.set_meta(KEPT, decks)

func laned() -> bool:
	return false

func apart() -> bool:
	return true

func answered() -> bool:
	return mouths.is_empty() or not kept().is_empty()

func prepare(_kit: Dictionary) -> void:
	if surfaces.is_empty():
		surfaces = MeshCarve.surfaces(mesh)

func compute(frozen: bool) -> void:
	if not frozen and surfaces.is_empty():
		prepare({})
	var started: int = Time.get_ticks_usec()
	if elbow != Vector2i.ZERO:
		made = DeckElbow.shapes(surfaces, placed, elbow, profile)
		carved = Vector2i(int(Threads.main()), Time.get_ticks_usec() - started)
		return
	var cut: ArrayMesh = MeshCarve.carve_surfaces(surfaces, placed, mouths, [], 0.0 if halves.is_empty() else BridgeHalf.LIP)
	var found: Array[Mesh] = [cut if cut != null else mesh]
	for arm: Rect2 in halves:
		found.append(BridgeHalf.shape(surfaces, BridgeHalf.placed(arm, placed), arm, profile))
	made = found
	carved = Vector2i(int(Threads.main()), Time.get_ticks_usec() - started)

func note_carve() -> void:
	var carves: Array = mesh.get_meta(CARVES, [])
	carves.append(carved)
	mesh.set_meta(CARVES, carves)

func usable() -> bool:
	return not made.is_empty()

func lay(_view: MapRoomView, _shift: int) -> int:
	note_carve()
	if kept().is_empty():
		keep()
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	var again := DeckJob.new()
	again.mesh = mesh
	again.surfaces = surfaces
	again.placed = placed
	again.profile = profile
	again.width = width
	again.halves = halves
	again.others = others
	again.elbow = elbow
	again.mouths = mouths
	again.key = key
	return again

static func warm() -> float:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-8, 1, -8), Vector3(8, 1, -8), Vector3(8, 1, 8), Vector3(-8, 1, 8)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var job := DeckJob.new()
	job.surfaces = [[arrays, Mesh.PRIMITIVE_TRIANGLES, null, "warm"]]
	job.width = 2.0
	for k: int in range(BridgeModel.INTERVALS + 1):
		job.profile.append(1.5 * DrawnGround.deck_profile(float(k) / BridgeModel.INTERVALS))
	job.cut_for([Vector3(-1.0, 1.0, ObjectBridges.DECK_LENGTH / 2.0)])
	job.compute(true)
	return float(job.made.size())
