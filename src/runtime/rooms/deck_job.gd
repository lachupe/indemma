class_name DeckJob
extends PlanJob
const LapSpy_deck_job = preload("res://tools/lap_spy.gd")

const KEPT: StringName = &"bridge_carved_decks"
const CARVES: StringName = &"bridge_deck_carves"

var mesh: Mesh = null
var surfaces: Array[Array] = []
var placed := Transform3D.IDENTITY
var profile := PackedFloat32Array()
var width: float = 0.0
var halves: Array[Rect2] = []
var others: Array = []
var mouths: Array[Array] = []
var key: Array = []
var made: Array[Mesh] = []
var carved := Vector2i.ZERO

static func of(source: Mesh, walk: Dictionary, grown: float, yaw: float, arch: bool, openings: Array) -> DeckJob:
	LapSpy_deck_job.lap("deck_job:20")
	var job := DeckJob.new()
	LapSpy_deck_job.lap("deck_job:21")
	job.mesh = source
	LapSpy_deck_job.lap("deck_job:22")
	job.take_seat(walk, grown, yaw, arch)
	LapSpy_deck_job.lap("deck_job:23")
	job.cut_for(openings)
	LapSpy_deck_job.lap("deck_job:24")
	job.key = [PackedVector3Array(openings), job.width, job.placed, job.profile]
	LapSpy_deck_job.lap("deck_job:25")
	return job

static func plan(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_deck_job.lap("deck_job:28")
	if view.plans == null or view.miniature or overlay == null or not view.bridge:
		LapSpy_deck_job.lap("deck_job:29")
		return
	LapSpy_deck_job.lap("deck_job:30")
	var stable: String = OverlayKeys.stable_key(catalogue, view.id)
	LapSpy_deck_job.lap("deck_job:31")
	if PropLooks.bridge_model(stable).is_empty():
		LapSpy_deck_job.lap("deck_job:32")
		return
	LapSpy_deck_job.lap("deck_job:33")
	var name: String = DeckArms.deck_of(catalogue, overlay, view.id)
	LapSpy_deck_job.lap("deck_job:34")
	if PropNames.kind_of(name) != DeckArms.DECK:
		LapSpy_deck_job.lap("deck_job:35")
		return
	LapSpy_deck_job.lap("deck_job:36")
	var slot: Dictionary = PropSlots.span_slot(view, Grid.SIDES.find(PropNames.side_of(name)))
	LapSpy_deck_job.lap("deck_job:37")
	if slot.has("turn") or TypedRead.arr(slot, "openings").is_empty():
		LapSpy_deck_job.lap("deck_job:38")
		return
	LapSpy_deck_job.lap("deck_job:39")
	var piece: String = BridgeModel.piece_of(PropLooks.bridge_look(catalogue, view.id, stable, DeckArms.DECK, PropNames.appearance_of(name), slot))
	LapSpy_deck_job.lap("deck_job:40")
	if piece.is_empty() or piece in BridgeModel.BUILT or piece in BridgeModel.CORNER_PIECES:
		LapSpy_deck_job.lap("deck_job:41")
		return
	LapSpy_deck_job.lap("deck_job:42")
	var source: Mesh = NatureMeshes.mesh(piece)
	LapSpy_deck_job.lap("deck_job:43")
	var walk: Dictionary = BridgeModel.walk_of(piece)
	LapSpy_deck_job.lap("deck_job:44")
	if source == null or walk.is_empty():
		LapSpy_deck_job.lap("deck_job:45")
		return
	LapSpy_deck_job.lap("deck_job:46")
	var fit: Dictionary = TypedRead.dict_of(slot.get(BridgeModel.FIT_SLOT, {}))
	LapSpy_deck_job.lap("deck_job:47")
	var job := DeckJob.of(source, walk, float(fit.get(BridgeModel.FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(BridgeModel.FIT_YAW, 0.0))),
		bool(fit.get(BridgeModel.FIT_ARCH, false)), TypedRead.arr(fit, "openings"))
	LapSpy_deck_job.lap("deck_job:49")
	if job.mouths.is_empty() or not job.kept().is_empty():
		LapSpy_deck_job.lap("deck_job:50")
		return
	LapSpy_deck_job.lap("deck_job:51")
	RoomPlans.plan(view, job)

func take_seat(walk: Dictionary, grown: float, yaw: float, arch: bool) -> void:
	LapSpy_deck_job.lap("deck_job:54")
	var box: AABB = mesh.get_aabb()
	LapSpy_deck_job.lap("deck_job:55")
	var along_z: bool = BridgeModel.along_z(box)
	LapSpy_deck_job.lap("deck_job:56")
	var across: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	LapSpy_deck_job.lap("deck_job:57")
	var size: Vector3 = Vector3.ONE * grown
	LapSpy_deck_job.lap("deck_job:58")
	var seat: float = (box.position.y + TypedRead.num(walk, "top")) * grown
	LapSpy_deck_job.lap("deck_job:59")
	if arch and grown == 1.0 and yaw == 0.0:
		LapSpy_deck_job.lap("deck_job:60")
		profile = BridgeModel.road_profile(mesh)
		LapSpy_deck_job.lap("deck_job:61")
		profile = profile.duplicate()
	LapSpy_deck_job.lap("deck_job:62")
	if not profile.is_empty():
		LapSpy_deck_job.lap("deck_job:63")
		var factor: float = ObjectBridges.DECK_LENGTH / (BridgeModel.ROAD_SHARE * maxf(box.size.x, box.size.z))
		LapSpy_deck_job.lap("deck_job:64")
		size = Vector3(1, 1, factor) if along_z else Vector3(factor, 1, 1)
		LapSpy_deck_job.lap("deck_job:65")
		seat = (profile[0] + profile[-1]) * 0.5
		LapSpy_deck_job.lap("deck_job:66")
		for i: int in range(profile.size()):
			LapSpy_deck_job.lap("deck_job:67")
			profile[i] -= seat
	LapSpy_deck_job.lap("deck_job:68")
	var turned := Basis.from_euler(Vector3(0.0, (PI / 2 if along_z else 0.0) + yaw, 0.0)) * Basis.from_scale(size)
	LapSpy_deck_job.lap("deck_job:69")
	var road: Vector3 = turned * (box.get_center() + across * TypedRead.num(walk, "across"))
	LapSpy_deck_job.lap("deck_job:70")
	placed = Transform3D(turned, Vector3(-road.x, -seat - BridgeModel.SINK, -road.z))
	LapSpy_deck_job.lap("deck_job:71")
	width = TypedRead.num(walk, "width") * grown

func cut_for(openings: Array) -> void:
	LapSpy_deck_job.lap("deck_job:74")
	halves = BridgeHalf.arms_at_crown(openings, width, profile)
	LapSpy_deck_job.lap("deck_job:75")
	others = openings.filter(func(row: Vector3) -> bool: return BridgeHalf.arms_at_crown([row], width, profile).is_empty())
	LapSpy_deck_job.lap("deck_job:76")
	for row: Vector3 in others:
		LapSpy_deck_job.lap("deck_job:77")
		for mouth: Vector3 in DeckSpans.edge_openings([row], width):
			LapSpy_deck_job.lap("deck_job:78")
			mouths.append(BridgeModel.mouth_volume(mouth, width * 0.5 - 0.05, profile if DeckSpans.is_arm(row) else PackedFloat32Array()))
	LapSpy_deck_job.lap("deck_job:79")
	for arm: Rect2 in halves:
		LapSpy_deck_job.lap("deck_job:80")
		mouths.append(BridgeHalf.mouth(arm, profile))

func kept() -> Array[Mesh]:
	LapSpy_deck_job.lap("deck_job:83")
	var none: Array[Mesh] = []
	LapSpy_deck_job.lap("deck_job:84")
	return (mesh.get_meta(KEPT, {}) as Dictionary).get(key, none)

func shapes() -> Array[Mesh]:
	LapSpy_deck_job.lap("deck_job:87")
	if mouths.is_empty():
		LapSpy_deck_job.lap("deck_job:88")
		return [mesh]
	LapSpy_deck_job.lap("deck_job:89")
	if kept().is_empty():
		LapSpy_deck_job.lap("deck_job:90")
		compute(false)
		LapSpy_deck_job.lap("deck_job:91")
		note_carve()
		LapSpy_deck_job.lap("deck_job:92")
		keep()
	LapSpy_deck_job.lap("deck_job:93")
	return kept()

func keep() -> void:
	LapSpy_deck_job.lap("deck_job:96")
	var decks: Dictionary = mesh.get_meta(KEPT, {})
	LapSpy_deck_job.lap("deck_job:97")
	decks[key] = made
	LapSpy_deck_job.lap("deck_job:98")
	mesh.set_meta(KEPT, decks)

func laned() -> bool:
	LapSpy_deck_job.lap("deck_job:101")
	return false

func apart() -> bool:
	LapSpy_deck_job.lap("deck_job:104")
	return true

func answered() -> bool:
	LapSpy_deck_job.lap("deck_job:107")
	return mouths.is_empty() or not kept().is_empty()

func prepare(_kit: Dictionary) -> void:
	LapSpy_deck_job.lap("deck_job:110")
	if surfaces.is_empty():
		LapSpy_deck_job.lap("deck_job:111")
		surfaces = MeshCarve.surfaces(mesh)

func compute(frozen: bool) -> void:
	LapSpy_deck_job.lap("deck_job:114")
	if not frozen and surfaces.is_empty():
		LapSpy_deck_job.lap("deck_job:115")
		prepare({})
	LapSpy_deck_job.lap("deck_job:116")
	var started: int = Time.get_ticks_usec()
	LapSpy_deck_job.lap("deck_job:117")
	var cut: ArrayMesh = MeshCarve.carve_surfaces(surfaces, placed, mouths, [], 0.0 if halves.is_empty() else BridgeHalf.LIP)
	LapSpy_deck_job.lap("deck_job:118")
	var found: Array[Mesh] = [cut if cut != null else mesh]
	LapSpy_deck_job.lap("deck_job:119")
	for arm: Rect2 in halves:
		LapSpy_deck_job.lap("deck_job:120")
		found.append(BridgeHalf.shape(surfaces, BridgeHalf.placed(arm, placed), arm, profile))
	LapSpy_deck_job.lap("deck_job:121")
	made = found
	LapSpy_deck_job.lap("deck_job:122")
	carved = Vector2i(int(Threads.main()), Time.get_ticks_usec() - started)

func note_carve() -> void:
	LapSpy_deck_job.lap("deck_job:125")
	var carves: Array = mesh.get_meta(CARVES, [])
	LapSpy_deck_job.lap("deck_job:126")
	carves.append(carved)
	LapSpy_deck_job.lap("deck_job:127")
	mesh.set_meta(CARVES, carves)

func usable() -> bool:
	LapSpy_deck_job.lap("deck_job:130")
	return not made.is_empty()

func lay(_view: MapRoomView, _shift: int) -> int:
	LapSpy_deck_job.lap("deck_job:133")
	note_carve()
	LapSpy_deck_job.lap("deck_job:134")
	if kept().is_empty():
		LapSpy_deck_job.lap("deck_job:135")
		keep()
	LapSpy_deck_job.lap("deck_job:136")
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_deck_job.lap("deck_job:139")
	var again := DeckJob.new()
	LapSpy_deck_job.lap("deck_job:140")
	again.mesh = mesh
	LapSpy_deck_job.lap("deck_job:141")
	again.surfaces = surfaces
	LapSpy_deck_job.lap("deck_job:142")
	again.placed = placed
	LapSpy_deck_job.lap("deck_job:143")
	again.profile = profile
	LapSpy_deck_job.lap("deck_job:144")
	again.width = width
	LapSpy_deck_job.lap("deck_job:145")
	again.halves = halves
	LapSpy_deck_job.lap("deck_job:146")
	again.others = others
	LapSpy_deck_job.lap("deck_job:147")
	again.mouths = mouths
	LapSpy_deck_job.lap("deck_job:148")
	again.key = key
	LapSpy_deck_job.lap("deck_job:149")
	return again

static func warm() -> float:
	LapSpy_deck_job.lap("deck_job:152")
	var arrays: Array = []
	LapSpy_deck_job.lap("deck_job:153")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_deck_job.lap("deck_job:154")
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-8, 1, -8), Vector3(8, 1, -8), Vector3(8, 1, 8), Vector3(-8, 1, 8)])
	LapSpy_deck_job.lap("deck_job:155")
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	LapSpy_deck_job.lap("deck_job:156")
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	LapSpy_deck_job.lap("deck_job:157")
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	LapSpy_deck_job.lap("deck_job:158")
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	LapSpy_deck_job.lap("deck_job:159")
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	LapSpy_deck_job.lap("deck_job:160")
	var job := DeckJob.new()
	LapSpy_deck_job.lap("deck_job:161")
	job.surfaces = [[arrays, Mesh.PRIMITIVE_TRIANGLES, null, "warm"]]
	LapSpy_deck_job.lap("deck_job:162")
	job.width = 2.0
	LapSpy_deck_job.lap("deck_job:163")
	for k: int in range(BridgeModel.INTERVALS + 1):
		LapSpy_deck_job.lap("deck_job:164")
		job.profile.append(1.5 * DrawnGround.deck_profile(float(k) / BridgeModel.INTERVALS))
	LapSpy_deck_job.lap("deck_job:165")
	job.cut_for([Vector3(-1.0, 1.0, ObjectBridges.DECK_LENGTH / 2.0)])
	LapSpy_deck_job.lap("deck_job:166")
	job.compute(true)
	LapSpy_deck_job.lap("deck_job:167")
	return float(job.made.size())
