class_name CaveWebSeats
extends RefCounted
const LapSpy_cave_web_seats = preload("res://tools/lap_spy.gd")

const META: StringName = &"web_seats"
const DESK: StringName = &"web_desk"
const DRAWN: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.TOP]
const FULL: float = RoomObjectView.COBWEB_HEIGHT
const SEEN_LEAST: float = 1.0
const BRUSHED: float = PropSlots.BODY_CLEARANCE
const RUNGS: Array[Vector2] = [Vector2(FULL, 0), Vector2(FULL, 1), Vector2(SEEN_LEAST, 1), Vector2(SEEN_LEAST, 0), Vector2(PropSlots.HUNG_LEAST, 1), Vector2(PropSlots.HUNG_LEAST, 0)]
const SEEN_RUNGS: int = 4
const ACROSS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
const BEARINGS: int = 48
const QUARTER: int = BEARINGS >> 2
const ORIGINS: Array[float] = [-5.0, -2.5, 0.0, 2.5, 5.0]
const ORIGIN_DEPTH: float = 1.0
const EYE: float = 2.1
const EYE_STEP: float = 0.25
const LOW_DROP: float = 1.2
const END_GAP: float = 0.3
const MIDDLE_GAP: float = 1.2
const STAND_OFF: float = 0.05
const NEAREST: float = 0.5
const FARTHEST: float = 10.0
const IN_ROOM: float = 8.0
const FOOT_BACK: float = 0.2
const FOOT_STEP: float = 0.6
const FOOT_DEPTH: float = -0.75
const LOW_BURIED: float = -0.6
const LOW_GAP: float = 1.0
const APART: float = 3.0
const MOST: int = 8
const MOST_TRIES: int = 40
const TAKEN_MOST: float = 0.6
const SUNK: float = 0.12
const STRAND_HEIGHTS: Array[float] = [0.9, 1.3, 1.7, 1.95]
const HELD_SHARES: Array[float] = [0.25, 0.5, 0.75, 1.0]
const STRIP: float = 0.2
const PRESS_STEP: float = 0.05
const ASKED_FROM: float = 1.5
const PRESSED_SHOWS: float = BRUSHED * 0.5
const BOX: float = Grid.SIZE
const BOX_LOW: float = -2.0
const BOX_HIGH: float = 9.0
const BIN: float = 0.5
const BINS: int = 96
const BUCKET: float = Grid.SIZE
const BUCKET_MARGIN: float = 4.0
const TILES_KEPT: int = 8
const ROCK_KEPT: int = 16
const CAST_AHEAD: float = 2.5
const CAST_BEHIND: float = 3.0
const ROCK_CELL: float = 1.0
const ROCK_GROWN: float = 0.25

class Desk:
	extends RefCounted

	var lock := Mutex.new()
	var soups: Dictionary = {}
	var made: Dictionary = {}
	var running: Array[CaveWebSeats] = []

var seats: Array[Dictionary] = []
var main_usec: int = 0
var work_usec: int = 0
var group: int = -1
var unread: bool = false
var into_room := Transform3D.IDENTITY
var lift := Vector3.ZERO
var ways: int = 0
var halves: int = 0
var bundle: float = 0.0
var hung: bool = false
var rock: Dictionary = {}

var _field: CaveRoomField = null
var _store: TileStore = null
var _tiles: Array = []
var _openings: Array[PackedVector2Array] = []
var _desk: Desk = null
var _low := Vector2.ZERO
var _high := Vector2.ZERO
var _points := PackedVector3Array()
var _facing := PackedVector2Array()
var _slices: Dictionary = {}
var _bins: Dictionary = {}

static func start(view: MapRoomView, field: CaveRoomField, catalogue: MapCatalogue, id: String, names: Array, hangs: bool = false) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:90")
	var begun: int = Time.get_ticks_usec()
	LapSpy_cave_web_seats.lap("cave_web_seats:91")
	var job := CaveWebSeats.new()
	LapSpy_cave_web_seats.lap("cave_web_seats:92")
	view.set_meta(META, job)
	LapSpy_cave_web_seats.lap("cave_web_seats:93")
	var layout: MapLayout = catalogue.layout
	LapSpy_cave_web_seats.lap("cave_web_seats:94")
	var store: TileStore = TileStore.of(catalogue)
	LapSpy_cave_web_seats.lap("cave_web_seats:95")
	if field == null or layout == null or not store.frame_of.has(id):
		LapSpy_cave_web_seats.lap("cave_web_seats:96")
		return
	LapSpy_cave_web_seats.lap("cave_web_seats:97")
	job.place(layout, id)
	LapSpy_cave_web_seats.lap("cave_web_seats:98")
	job.ways = ways_of(view.shell_facts.sides)
	LapSpy_cave_web_seats.lap("cave_web_seats:99")
	job.halves = named_halves(names)
	LapSpy_cave_web_seats.lap("cave_web_seats:100")
	job.bundle = bundle_of(names)
	LapSpy_cave_web_seats.lap("cave_web_seats:101")
	job.hung = hangs
	LapSpy_cave_web_seats.lap("cave_web_seats:102")
	var desk: Desk = _desk_of(store)
	LapSpy_cave_web_seats.lap("cave_web_seats:103")
	var held: CaveWebSeats = desk.made.get(id)
	LapSpy_cave_web_seats.lap("cave_web_seats:104")
	if held != null and not held.failed() and (held.hung or not hangs) and held.into_room.is_equal_approx(job.into_room) and held.lift.is_equal_approx(job.lift) \
			and held.ways == job.ways and held.halves == job.halves and held.bundle == job.bundle:
		LapSpy_cave_web_seats.lap("cave_web_seats:106")
		view.set_meta(META, held)
		LapSpy_cave_web_seats.lap("cave_web_seats:107")
		_keep_job(desk, id, held)
		LapSpy_cave_web_seats.lap("cave_web_seats:108")
		return
	LapSpy_cave_web_seats.lap("cave_web_seats:109")
	_keep_job(desk, id, job)
	LapSpy_cave_web_seats.lap("cave_web_seats:110")
	job.launch(field, store, layout, id)
	LapSpy_cave_web_seats.lap("cave_web_seats:111")
	job.main_usec = Time.get_ticks_usec() - begun

static func named_halves(names: Array) -> int:
	LapSpy_cave_web_seats.lap("cave_web_seats:114")
	var found: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:115")
	for name: Variant in names:
		LapSpy_cave_web_seats.lap("cave_web_seats:116")
		if bool(PropNames.kind_row(PropNames.kind_of(str(name))).get("holds", false)):
			LapSpy_cave_web_seats.lap("cave_web_seats:117")
			var side: int = Grid.SIDES.find(PropNames.side_of(str(name)))
			LapSpy_cave_web_seats.lap("cave_web_seats:118")
			found |= 1 << side if side >= 0 else 0
	LapSpy_cave_web_seats.lap("cave_web_seats:119")
	return found

static func bundle_of(names: Array) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:122")
	var widest: float = 0.0
	LapSpy_cave_web_seats.lap("cave_web_seats:123")
	for name: Variant in names:
		LapSpy_cave_web_seats.lap("cave_web_seats:124")
		var row: Dictionary = PropNames.kind_row(PropNames.kind_of(str(name)))
		LapSpy_cave_web_seats.lap("cave_web_seats:125")
		if bool(row.get("holds", false)) and not bool(row.get("spans", false)):
			LapSpy_cave_web_seats.lap("cave_web_seats:126")
			widest = ObjectVariety.COCOON_HALF
	LapSpy_cave_web_seats.lap("cave_web_seats:127")
	return widest

static func ways_of(sides: Array) -> int:
	LapSpy_cave_web_seats.lap("cave_web_seats:130")
	var found: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:131")
	for side: int in sides.size():
		LapSpy_cave_web_seats.lap("cave_web_seats:132")
		var closed: Dictionary = sides[side]
		LapSpy_cave_web_seats.lap("cave_web_seats:133")
		if bool(closed[ShellFacts.OPENED if closed[ShellFacts.SEGMENTED] else ShellFacts.OPENING]):
			LapSpy_cave_web_seats.lap("cave_web_seats:134")
			found |= 1 << side
	LapSpy_cave_web_seats.lap("cave_web_seats:135")
	return found

static func of(room: Node) -> CaveWebSeats:
	LapSpy_cave_web_seats.lap("cave_web_seats:138")
	if room == null or not room.has_meta(META):
		LapSpy_cave_web_seats.lap("cave_web_seats:139")
		return null
	LapSpy_cave_web_seats.lap("cave_web_seats:140")
	var held: Object = room.get_meta(META)
	LapSpy_cave_web_seats.lap("cave_web_seats:141")
	return held as CaveWebSeats

static func ready(room: Node) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:144")
	var job: CaveWebSeats = of(room)
	LapSpy_cave_web_seats.lap("cave_web_seats:145")
	return job == null or FanOut.finished(job.group)

func failed() -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:148")
	return FanOut.finished(group) and unread

static func finish_all(catalogue: MapCatalogue) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:151")
	var store: TileStore = TileStore.kept_on(catalogue)
	LapSpy_cave_web_seats.lap("cave_web_seats:152")
	if store == null or not store.has_meta(DESK):
		LapSpy_cave_web_seats.lap("cave_web_seats:153")
		return
	LapSpy_cave_web_seats.lap("cave_web_seats:154")
	var desk := store.get_meta(DESK) as Desk
	LapSpy_cave_web_seats.lap("cave_web_seats:155")
	for job: CaveWebSeats in desk.running:
		LapSpy_cave_web_seats.lap("cave_web_seats:156")
		job.wait_done()
	LapSpy_cave_web_seats.lap("cave_web_seats:157")
	desk.running.clear()

static func why_none(room: MapRoomView, spec: Dictionary, side: int, toward: String, near: Vector3 = Vector3.INF) -> String:
	LapSpy_cave_web_seats.lap("cave_web_seats:160")
	var job: CaveWebSeats = of(room)
	LapSpy_cave_web_seats.lap("cave_web_seats:161")
	if job != null and job.unread:
		LapSpy_cave_web_seats.lap("cave_web_seats:162")
		return "the drawn rock could not be read, so no web was measured"
	LapSpy_cave_web_seats.lap("cave_web_seats:163")
	if not take(room, spec, [] as Array[Vector3], side, toward, near).is_empty():
		LapSpy_cave_web_seats.lap("cave_web_seats:164")
		return "every seat the drawn rock holds here is taken"
	LapSpy_cave_web_seats.lap("cave_web_seats:165")
	return "no drawn rock holds a web here"

static func take(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], side: int, toward: String, near: Vector3 = Vector3.INF) -> Dictionary:
	LapSpy_cave_web_seats.lap("cave_web_seats:168")
	var job: CaveWebSeats = of(room)
	LapSpy_cave_web_seats.lap("cave_web_seats:169")
	if job == null:
		LapSpy_cave_web_seats.lap("cave_web_seats:170")
		return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:171")
	job.wait_done()
	LapSpy_cave_web_seats.lap("cave_web_seats:172")
	var radius: float = minf(float(spec.get("footprint", 0.5)), TAKEN_MOST)
	LapSpy_cave_web_seats.lap("cave_web_seats:173")
	var spans: bool = bool(spec.get("spans", false))
	LapSpy_cave_web_seats.lap("cave_web_seats:174")
	var area: ActiveArea = RoomArea.dressing_of(room)
	LapSpy_cave_web_seats.lap("cave_web_seats:175")
	var wished: int = side if side >= 0 else Grid.SIDES.find(toward)
	LapSpy_cave_web_seats.lap("cave_web_seats:176")
	var named: int = wished if spans else side
	LapSpy_cave_web_seats.lap("cave_web_seats:177")
	var over_stairs: Dictionary = {}
	LapSpy_cave_web_seats.lap("cave_web_seats:178")
	var stones: Array[Vector3] = CaveFormations.footprints(room)
	LapSpy_cave_web_seats.lap("cave_web_seats:179")
	var things: Array[Vector3] = taken.filter(func(circle: Vector3) -> bool: return not circle in stones)
	LapSpy_cave_web_seats.lap("cave_web_seats:180")
	var stony: bool = things.size() < taken.size()
	LapSpy_cave_web_seats.lap("cave_web_seats:181")
	var offers: Array[Dictionary] = job.offered(wished, spans, side)
	LapSpy_cave_web_seats.lap("cave_web_seats:182")
	if near.is_finite():
		LapSpy_cave_web_seats.lap("cave_web_seats:183")
		offers = offers.filter(func(seat: Dictionary) -> bool: return not bool(seat["raised"]))
		LapSpy_cave_web_seats.lap("cave_web_seats:184")
		offers.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return _nearer(one, other, near))
	LapSpy_cave_web_seats.lap("cave_web_seats:185")
	for seat: Dictionary in offers:
		LapSpy_cave_web_seats.lap("cave_web_seats:186")
		var position: Vector3 = seat["position"]
		LapSpy_cave_web_seats.lap("cave_web_seats:187")
		var out: Vector3 = seat["out"]
		LapSpy_cave_web_seats.lap("cave_web_seats:188")
		var height: float = seat["height"]
		LapSpy_cave_web_seats.lap("cave_web_seats:189")
		var raised: bool = seat["raised"]
		LapSpy_cave_web_seats.lap("cave_web_seats:190")
		var whole: bool = not raised and is_equal_approx(height, FULL)
		LapSpy_cave_web_seats.lap("cave_web_seats:191")
		var shift: float = 0.0
		LapSpy_cave_web_seats.lap("cave_web_seats:192")
		if not spans:
			LapSpy_cave_web_seats.lap("cave_web_seats:193")
			shift = seat["behind"]
			LapSpy_cave_web_seats.lap("cave_web_seats:194")
			if shift > MIDDLE_GAP:
				LapSpy_cave_web_seats.lap("cave_web_seats:195")
				continue
			LapSpy_cave_web_seats.lap("cave_web_seats:196")
			if not raised:
				LapSpy_cave_web_seats.lap("cave_web_seats:197")
				shift = _pressed(_open_normals(room, named), position, out, ObjectVariety.COCOON_HALF, seat["hung"], shift)
				LapSpy_cave_web_seats.lap("cave_web_seats:198")
				if is_inf(shift):
					LapSpy_cave_web_seats.lap("cave_web_seats:199")
					continue
			LapSpy_cave_web_seats.lap("cave_web_seats:200")
			position -= out * shift
			LapSpy_cave_web_seats.lap("cave_web_seats:201")
			if raised:
				LapSpy_cave_web_seats.lap("cave_web_seats:202")
				position = Vector3(position.x, maxf(position.y, float(seat["sill"])), position.z)
		LapSpy_cave_web_seats.lap("cave_web_seats:203")
		if (spans and not raised and _in_a_way(_open_normals(room, named), position, out, half_of(height),
				Vector2(0.0, deep_of(height)), seat["span"], 0.0)) \
				or not area.clears_swing(position, radius) or not PropSlots.unoccupied(position, radius, things) \
				or (stony and _stone_in(CaveFormations.footprints(room, float(seat["top"]) - height), position, out, height, spans)):
			LapSpy_cave_web_seats.lap("cave_web_seats:207")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:208")
		var slot: Dictionary = {"position": position, "yaw": atan2(out.x, out.z), "side": -1, "measured": true,
			"hang_top": 0.0 if spans else EYE}
		LapSpy_cave_web_seats.lap("cave_web_seats:210")
		if not whole:
			LapSpy_cave_web_seats.lap("cave_web_seats:211")
			slot["hang_top"] = seat["top"]
			LapSpy_cave_web_seats.lap("cave_web_seats:212")
			slot["hang_clear"] = float(seat["top"]) - height
		LapSpy_cave_web_seats.lap("cave_web_seats:213")
		if not PropSlots.in_stairwell(room, position, radius):
			LapSpy_cave_web_seats.lap("cave_web_seats:214")
			return slot
		LapSpy_cave_web_seats.lap("cave_web_seats:215")
		over_stairs = slot if over_stairs.is_empty() else over_stairs
	LapSpy_cave_web_seats.lap("cave_web_seats:216")
	return over_stairs

static func _stone_in(stones: Array[Vector3], at: Vector3, out: Vector3, height: float, spans: bool) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:219")
	var half: float = half_of(height) if spans else ObjectVariety.COCOON_HALF
	LapSpy_cave_web_seats.lap("cave_web_seats:220")
	var front: float = deep_of(height) if spans else ObjectVariety.COCOON_DEEP
	LapSpy_cave_web_seats.lap("cave_web_seats:221")
	var back: float = 0.0 if spans else -ObjectVariety.COCOON_DEEP
	LapSpy_cave_web_seats.lap("cave_web_seats:222")
	for stone: Vector3 in stones:
		LapSpy_cave_web_seats.lap("cave_web_seats:223")
		var apart := Vector2(stone.x - at.x, stone.y - at.z)
		LapSpy_cave_web_seats.lap("cave_web_seats:224")
		var beside: float = maxf(absf(apart.dot(Vector2(out.z, -out.x))) - half, 0.0)
		LapSpy_cave_web_seats.lap("cave_web_seats:225")
		var ahead: float = apart.dot(Vector2(out.x, out.z))
		LapSpy_cave_web_seats.lap("cave_web_seats:226")
		if Vector2(beside, ahead - clampf(ahead, back, front)).length() < stone.z:
			LapSpy_cave_web_seats.lap("cave_web_seats:227")
			return true
	LapSpy_cave_web_seats.lap("cave_web_seats:228")
	return false

func offered(wished: int, spans: bool, side: int) -> Array[Dictionary]:
	LapSpy_cave_web_seats.lap("cave_web_seats:231")
	var tiers: Array[Array] = [[], [], [], []]
	LapSpy_cave_web_seats.lap("cave_web_seats:232")
	for seat: Dictionary in seats:
		LapSpy_cave_web_seats.lap("cave_web_seats:233")
		var other_half: bool = false
		LapSpy_cave_web_seats.lap("cave_web_seats:234")
		var rank: int = 0
		LapSpy_cave_web_seats.lap("cave_web_seats:235")
		if wished >= 0:
			LapSpy_cave_web_seats.lap("cave_web_seats:236")
			var lean: float = Vector3(seat["position"].x, 0.0, seat["position"].z).normalized().dot(DressingSite.SIDE_NORMALS[wished])
			LapSpy_cave_web_seats.lap("cave_web_seats:237")
			other_half = side >= 0 and lean <= 0.0 and not (spans and int(seat["crossed"]) == 1 << wished)
			LapSpy_cave_web_seats.lap("cave_web_seats:238")
			rank = 0 if spans and int(seat["crossed"]) == 1 << wished else (1 if lean > 0.6 else (2 if lean > 0.0 else 3))
		LapSpy_cave_web_seats.lap("cave_web_seats:239")
		var small: bool = float(seat["height"]) < SEEN_LEAST
		LapSpy_cave_web_seats.lap("cave_web_seats:240")
		tiers[(2 if other_half else 0) + int(small)].append([rank, seat])
	LapSpy_cave_web_seats.lap("cave_web_seats:241")
	var offered: Array[Dictionary] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:242")
	for tier: Array in tiers:
		LapSpy_cave_web_seats.lap("cave_web_seats:243")
		for rank: int in range(4):
			LapSpy_cave_web_seats.lap("cave_web_seats:244")
			for ranked: Array in tier:
				LapSpy_cave_web_seats.lap("cave_web_seats:245")
				if ranked[0] == rank:
					LapSpy_cave_web_seats.lap("cave_web_seats:246")
					offered.append(ranked[1])
	LapSpy_cave_web_seats.lap("cave_web_seats:247")
	return offered

static func _nearer(one: Dictionary, other: Dictionary, near: Vector3) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:250")
	var small: bool = float(one["height"]) < SEEN_LEAST
	LapSpy_cave_web_seats.lap("cave_web_seats:251")
	if small != (float(other["height"]) < SEEN_LEAST):
		LapSpy_cave_web_seats.lap("cave_web_seats:252")
		return not small
	LapSpy_cave_web_seats.lap("cave_web_seats:253")
	var aim := Vector2(near.x, near.z)
	LapSpy_cave_web_seats.lap("cave_web_seats:254")
	var first: Vector3 = one["position"]
	LapSpy_cave_web_seats.lap("cave_web_seats:255")
	var second: Vector3 = other["position"]
	LapSpy_cave_web_seats.lap("cave_web_seats:256")
	return aim.distance_squared_to(Vector2(first.x, first.z)) < aim.distance_squared_to(Vector2(second.x, second.z))

static func _open_normals(room: MapRoomView, named: int) -> Array[Vector3]:
	LapSpy_cave_web_seats.lap("cave_web_seats:259")
	var found: Array[Vector3] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:260")
	for side: int in range(mini(room.open_sides.size(), room.normals.size())):
		LapSpy_cave_web_seats.lap("cave_web_seats:261")
		if room.open_sides[side] and side != named:
			LapSpy_cave_web_seats.lap("cave_web_seats:262")
			found.append(room.normals[side])
	LapSpy_cave_web_seats.lap("cave_web_seats:263")
	return found

static func _in_a_way(normals: Array[Vector3], at: Vector3, out: Vector3, half: float, depth: Vector2,
		backs: PackedFloat32Array, shift: float) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:267")
	return normals.any(func(normal: Vector3) -> bool: return _stands_in(normal, at, out, half, depth, backs, shift))

static func _pressed(normals: Array[Vector3], at: Vector3, out: Vector3, half: float, backs: PackedFloat32Array, behind: float) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:270")
	var deepest: float = 0.0
	LapSpy_cave_web_seats.lap("cave_web_seats:271")
	for back: float in backs:
		LapSpy_cave_web_seats.lap("cave_web_seats:272")
		deepest = maxf(deepest, back)
	LapSpy_cave_web_seats.lap("cave_web_seats:273")
	for step: int in range(roundi(2.0 * ObjectVariety.COCOON_DEEP / PRESS_STEP) + 1):
		LapSpy_cave_web_seats.lap("cave_web_seats:274")
		var shift: float = behind + step * PRESS_STEP
		LapSpy_cave_web_seats.lap("cave_web_seats:275")
		if step > 0 and deepest + ObjectVariety.COCOON_DEEP - shift < PRESSED_SHOWS:
			LapSpy_cave_web_seats.lap("cave_web_seats:276")
			break
		LapSpy_cave_web_seats.lap("cave_web_seats:277")
		if not _in_a_way(normals, at - out * shift, out, half, Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP), backs, shift):
			LapSpy_cave_web_seats.lap("cave_web_seats:278")
			return shift
	LapSpy_cave_web_seats.lap("cave_web_seats:279")
	return INF

static func _stands_in(normal: Vector3, at: Vector3, out: Vector3, half: float, depth: Vector2,
		backs: PackedFloat32Array, shift: float) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:283")
	var along := Vector3(out.z, 0.0, -out.x) * half
	LapSpy_cave_web_seats.lap("cave_web_seats:284")
	for index: int in range(ACROSS.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:285")
		var from: float = maxf(depth.x, BRUSHED - backs[index] + shift)
		LapSpy_cave_web_seats.lap("cave_web_seats:286")
		if from < depth.y and PropSlots.crosses(normal, at + along * ACROSS[index] * (1.0 - STRIP), out, half * STRIP, Vector2(from, depth.y)):
			LapSpy_cave_web_seats.lap("cave_web_seats:287")
			return true
	LapSpy_cave_web_seats.lap("cave_web_seats:288")
	return false

func stands_across(normals: Array[Vector3], at: Vector3, out: Vector3, height: float, spans: bool) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:291")
	var half: float = half_of(height) if spans else ObjectVariety.COCOON_HALF
	LapSpy_cave_web_seats.lap("cave_web_seats:292")
	var depth := Vector2(0.0, deep_of(height)) if spans else Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP)
	LapSpy_cave_web_seats.lap("cave_web_seats:293")
	return _in_a_way(normals, at, out, half, depth, _gaps_at(at, out, height, half), 0.0)

func shows_at(at: Vector3, out: Vector3, height: float) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:296")
	var gaps: PackedFloat32Array = _gaps_at(at, out, height, ObjectVariety.COCOON_HALF)
	LapSpy_cave_web_seats.lap("cave_web_seats:297")
	return Array(gaps).max() + ObjectVariety.COCOON_DEEP >= PRESSED_SHOWS

static func rung_of(drawn: float) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:300")
	var found: float = INF
	LapSpy_cave_web_seats.lap("cave_web_seats:301")
	for rung: Vector2 in RUNGS:
		LapSpy_cave_web_seats.lap("cave_web_seats:302")
		if rung.x >= drawn - PRESS_STEP:
			LapSpy_cave_web_seats.lap("cave_web_seats:303")
			found = minf(found, rung.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:304")
	return drawn if is_inf(found) else found

func _gaps_at(at: Vector3, out: Vector3, height: float, half: float) -> PackedFloat32Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:307")
	var bearing: int = posmod(roundi(atan2(-out.x, -out.z) / TAU * BEARINGS), BEARINGS)
	LapSpy_cave_web_seats.lap("cave_web_seats:308")
	return _gaps(Vector2(at.x, at.z) - _way(bearing) * ASKED_FROM, bearing, at, height, half)

func _backs(seat: Dictionary, half: float) -> PackedFloat32Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:311")
	var backs: PackedFloat32Array = _gaps(seat["from"], seat["bearing"], seat["position"], seat["height"], half)
	LapSpy_cave_web_seats.lap("cave_web_seats:312")
	for index: int in range(backs.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:313")
		backs[index] = maxf(backs[index], 0.0)
	LapSpy_cave_web_seats.lap("cave_web_seats:314")
	return backs

func _gaps(from: Vector2, bearing: int, position: Vector3, height: float, half: float) -> PackedFloat32Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:317")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:318")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:319")
	var reach: float = (Vector2(position.x, position.z) - from).dot(way)
	LapSpy_cave_web_seats.lap("cave_web_seats:320")
	var gaps := PackedFloat32Array()
	LapSpy_cave_web_seats.lap("cave_web_seats:321")
	for share: float in ACROSS:
		LapSpy_cave_web_seats.lap("cave_web_seats:322")
		var gap: float = -INF
		LapSpy_cave_web_seats.lap("cave_web_seats:323")
		for down: float in HELD_SHARES:
			LapSpy_cave_web_seats.lap("cave_web_seats:324")
			var level: float = position.y + minf(EYE - height * down, PropSlots.HEAD_HEIGHT)
			LapSpy_cave_web_seats.lap("cave_web_seats:325")
			gap = maxf(gap, _cast(snappedf(level, EYE_STEP), bearing, from + along * half * share) - reach)
		LapSpy_cave_web_seats.lap("cave_web_seats:326")
		gaps.append(gap)
	LapSpy_cave_web_seats.lap("cave_web_seats:327")
	return gaps

static func half_of(height: float) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:330")
	return height * RoomObjectView.COBWEB_ASPECT / 2.0

static func deep_of(height: float) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:333")
	return MapProps.HELD_DEEP * height / FULL

static func _desk_of(store: TileStore) -> Desk:
	LapSpy_cave_web_seats.lap("cave_web_seats:336")
	if not store.has_meta(DESK):
		LapSpy_cave_web_seats.lap("cave_web_seats:337")
		store.set_meta(DESK, Desk.new())
	LapSpy_cave_web_seats.lap("cave_web_seats:338")
	return store.get_meta(DESK) as Desk

static func _keep_job(desk: Desk, id: String, job: CaveWebSeats) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:341")
	desk.made.erase(id)
	LapSpy_cave_web_seats.lap("cave_web_seats:342")
	desk.made[id] = job
	LapSpy_cave_web_seats.lap("cave_web_seats:343")
	var rocky: Array = desk.made.keys().filter(func(one: String) -> bool: return (desk.made[one] as CaveWebSeats).hung)
	LapSpy_cave_web_seats.lap("cave_web_seats:344")
	for index: int in range(rocky.size() - ROCK_KEPT):
		LapSpy_cave_web_seats.lap("cave_web_seats:345")
		desk.made.erase(rocky[index])

static func _reap(desk: Desk) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:348")
	for index: int in range(desk.running.size() - 1, -1, -1):
		LapSpy_cave_web_seats.lap("cave_web_seats:349")
		if FanOut.finished(desk.running[index].group):
			LapSpy_cave_web_seats.lap("cave_web_seats:350")
			desk.running[index].wait_done()
			LapSpy_cave_web_seats.lap("cave_web_seats:351")
			desk.running.remove_at(index)

func launch(field: CaveRoomField, store: TileStore, layout: MapLayout, id: String) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:354")
	unread = true
	LapSpy_cave_web_seats.lap("cave_web_seats:355")
	_field = field
	LapSpy_cave_web_seats.lap("cave_web_seats:356")
	_store = store
	LapSpy_cave_web_seats.lap("cave_web_seats:357")
	var desk: Desk = _desk_of(store)
	LapSpy_cave_web_seats.lap("cave_web_seats:358")
	_desk = desk
	LapSpy_cave_web_seats.lap("cave_web_seats:359")
	_reap(desk)
	LapSpy_cave_web_seats.lap("cave_web_seats:360")
	_gather(layout, id)
	LapSpy_cave_web_seats.lap("cave_web_seats:361")
	group = Workers.start_fan_out(_run, 1, "web seats")
	LapSpy_cave_web_seats.lap("cave_web_seats:362")
	if group >= 0:
		LapSpy_cave_web_seats.lap("cave_web_seats:363")
		desk.running.append(self)

func wait_done() -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:366")
	FanOut.wait(group)
	LapSpy_cave_web_seats.lap("cave_web_seats:367")
	group = -1

func place(layout: MapLayout, id: String) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:370")
	into_room = RectIndex.room_transform(layout, id, layout.frame_of(id)).affine_inverse()
	LapSpy_cave_web_seats.lap("cave_web_seats:371")
	lift = Vector3(0.0, layout.cell_of(id).z * Grid.LEVEL_HEIGHT, 0.0)

func _gather(layout: MapLayout, id: String) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:374")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_cave_web_seats.lap("cave_web_seats:375")
	var seat: Transform3D = into_room.affine_inverse()
	LapSpy_cave_web_seats.lap("cave_web_seats:376")
	_low = Vector2(INF, INF)
	LapSpy_cave_web_seats.lap("cave_web_seats:377")
	_high = Vector2(-INF, -INF)
	LapSpy_cave_web_seats.lap("cave_web_seats:378")
	for corner: Vector2 in [Vector2(-BOX, -BOX), Vector2(BOX, -BOX), Vector2(-BOX, BOX), Vector2(BOX, BOX)]:
		LapSpy_cave_web_seats.lap("cave_web_seats:379")
		var there: Vector3 = seat * Vector3(corner.x, 0.0, corner.y)
		LapSpy_cave_web_seats.lap("cave_web_seats:380")
		_low = _low.min(Vector2(there.x, there.z))
		LapSpy_cave_web_seats.lap("cave_web_seats:381")
		_high = _high.max(Vector2(there.x, there.z))
	LapSpy_cave_web_seats.lap("cave_web_seats:382")
	var frame: String = _store.frame_of[id]
	LapSpy_cave_web_seats.lap("cave_web_seats:383")
	var storeys: Dictionary = TypedRead.dict(TypedRead.dict_of(_store.frames[frame]), "storeys")
	LapSpy_cave_web_seats.lap("cave_web_seats:384")
	var tiles: Dictionary = TypedRead.dict(storeys, str(cell.z))
	LapSpy_cave_web_seats.lap("cave_web_seats:385")
	var ways: Dictionary = TypedRead.dict(TypedRead.dict_of(_store.frames[frame]), "secrets")
	LapSpy_cave_web_seats.lap("cave_web_seats:386")
	for way: String in ways:
		LapSpy_cave_web_seats.lap("cave_web_seats:387")
		var row: Dictionary = TypedRead.dict(ways, way)
		LapSpy_cave_web_seats.lap("cave_web_seats:388")
		if row.has("ways") or int(row["storey"]) != cell.z:
			LapSpy_cave_web_seats.lap("cave_web_seats:389")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:390")
		_openings.append(_opening(TypedRead.arr(row, "rect")))
	LapSpy_cave_web_seats.lap("cave_web_seats:391")
	for tx: int in range(ceili(_low.x / _store.tile) - 1, floori(_high.x / _store.tile) + 1):
		LapSpy_cave_web_seats.lap("cave_web_seats:392")
		for tz: int in range(ceili(_low.y / _store.tile) - 1, floori(_high.y / _store.tile) + 1):
			LapSpy_cave_web_seats.lap("cave_web_seats:393")
			var key: String = "%d,%d" % [tx, tz]
			LapSpy_cave_web_seats.lap("cave_web_seats:394")
			if tiles.has(key):
				LapSpy_cave_web_seats.lap("cave_web_seats:395")
				_tiles.append(["%s/%d/%s" % [frame, cell.z, key], TypedRead.arr(tiles, key)])

func _opening(rect: Array) -> PackedVector2Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:398")
	var corners := PackedVector2Array()
	LapSpy_cave_web_seats.lap("cave_web_seats:399")
	for corner: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(0, 3)]:
		LapSpy_cave_web_seats.lap("cave_web_seats:400")
		var there: Vector3 = into_room * Vector3(float(rect[corner.x]), 0.0, float(rect[corner.y]))
		LapSpy_cave_web_seats.lap("cave_web_seats:401")
		corners.append(Vector2(there.x, there.z))
	LapSpy_cave_web_seats.lap("cave_web_seats:402")
	return corners

func _in_opening(from: Vector2, way: Vector2, reach: float, hits: Array[float], half: float) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:405")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:406")
	var held := PackedVector2Array([from + way * reach - along * half])
	LapSpy_cave_web_seats.lap("cave_web_seats:407")
	for index: int in range(ACROSS.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:408")
		held.append(from + along * half * ACROSS[index] + way * hits[index])
	LapSpy_cave_web_seats.lap("cave_web_seats:409")
	held.append(from + way * reach + along * half)
	LapSpy_cave_web_seats.lap("cave_web_seats:410")
	return _openings.any(func(opening: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(held, opening).is_empty())

func drawn_rock(store: TileStore, layout: MapLayout, id: String) -> PackedVector3Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:413")
	place(layout, id)
	LapSpy_cave_web_seats.lap("cave_web_seats:414")
	_store = store
	LapSpy_cave_web_seats.lap("cave_web_seats:415")
	_desk = _desk_of(store)
	LapSpy_cave_web_seats.lap("cave_web_seats:416")
	_gather(layout, id)
	LapSpy_cave_web_seats.lap("cave_web_seats:417")
	_read_rock()
	LapSpy_cave_web_seats.lap("cave_web_seats:418")
	_store = null
	LapSpy_cave_web_seats.lap("cave_web_seats:419")
	_desk = null
	LapSpy_cave_web_seats.lap("cave_web_seats:420")
	_tiles = []
	LapSpy_cave_web_seats.lap("cave_web_seats:421")
	return _points

func _run(_index: int) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:424")
	var begun: int = Time.get_ticks_usec()
	LapSpy_cave_web_seats.lap("cave_web_seats:425")
	var faults: int = _store.faults
	LapSpy_cave_web_seats.lap("cave_web_seats:426")
	var above: Array[PackedVector3Array] = _read_rock()
	LapSpy_cave_web_seats.lap("cave_web_seats:427")
	_measure()
	LapSpy_cave_web_seats.lap("cave_web_seats:428")
	for world: PackedVector3Array in above:
		LapSpy_cave_web_seats.lap("cave_web_seats:429")
		keep_rock(world)
	LapSpy_cave_web_seats.lap("cave_web_seats:430")
	if hung:
		LapSpy_cave_web_seats.lap("cave_web_seats:431")
		_bin_rock()
	else:
		LapSpy_cave_web_seats.lap("cave_web_seats:433")
		_points = PackedVector3Array()
		LapSpy_cave_web_seats.lap("cave_web_seats:434")
		_facing = PackedVector2Array()
	LapSpy_cave_web_seats.lap("cave_web_seats:435")
	_slices.clear()
	LapSpy_cave_web_seats.lap("cave_web_seats:436")
	_bins.clear()
	LapSpy_cave_web_seats.lap("cave_web_seats:437")
	unread = _store.faults != faults
	LapSpy_cave_web_seats.lap("cave_web_seats:438")
	_field = null
	LapSpy_cave_web_seats.lap("cave_web_seats:439")
	_store = null
	LapSpy_cave_web_seats.lap("cave_web_seats:440")
	_desk = null
	LapSpy_cave_web_seats.lap("cave_web_seats:441")
	_tiles = []
	LapSpy_cave_web_seats.lap("cave_web_seats:442")
	work_usec = Time.get_ticks_usec() - begun

func _read_rock() -> Array[PackedVector3Array]:
	LapSpy_cave_web_seats.lap("cave_web_seats:445")
	var low: Vector2 = _low - Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	LapSpy_cave_web_seats.lap("cave_web_seats:446")
	var high: Vector2 = _high + Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	LapSpy_cave_web_seats.lap("cave_web_seats:447")
	var above: Array[PackedVector3Array] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:448")
	for tile: Array in _tiles:
		LapSpy_cave_web_seats.lap("cave_web_seats:449")
		var cells: Dictionary = _soup(tile[0], tile[1])
		LapSpy_cave_web_seats.lap("cave_web_seats:450")
		for cell: Vector3i in cells:
			LapSpy_cave_web_seats.lap("cave_web_seats:451")
			if (cell.x + 1) * BUCKET < low.x or cell.x * BUCKET > high.x or (cell.y + 1) * BUCKET < low.y or cell.y * BUCKET > high.y:
				LapSpy_cave_web_seats.lap("cave_web_seats:452")
				continue
			LapSpy_cave_web_seats.lap("cave_web_seats:453")
			if cell.z != CaveShellMeshes.HIGH:
				LapSpy_cave_web_seats.lap("cave_web_seats:454")
				keep_rock(cells[cell])
			elif hung:
				LapSpy_cave_web_seats.lap("cave_web_seats:456")
				above.append(cells[cell])
	LapSpy_cave_web_seats.lap("cave_web_seats:457")
	return above

func _soup(key: String, row: Array) -> Dictionary:
	LapSpy_cave_web_seats.lap("cave_web_seats:460")
	_desk.lock.lock()
	LapSpy_cave_web_seats.lap("cave_web_seats:461")
	var found: Dictionary = _desk.soups.get(key, {})
	LapSpy_cave_web_seats.lap("cave_web_seats:462")
	_desk.lock.unlock()
	LapSpy_cave_web_seats.lap("cave_web_seats:463")
	if not found.is_empty():
		LapSpy_cave_web_seats.lap("cave_web_seats:464")
		return found
	LapSpy_cave_web_seats.lap("cave_web_seats:465")
	var faults: int = _store.faults
	LapSpy_cave_web_seats.lap("cave_web_seats:466")
	var shell: Dictionary = {}
	LapSpy_cave_web_seats.lap("cave_web_seats:467")
	var high: Dictionary = {}
	LapSpy_cave_web_seats.lap("cave_web_seats:468")
	var raw: PackedByteArray = _store.section(row)
	LapSpy_cave_web_seats.lap("cave_web_seats:469")
	if raw.is_empty():
		LapSpy_cave_web_seats.lap("cave_web_seats:470")
		_store.fault("a drawn tile with no section to read")
		LapSpy_cave_web_seats.lap("cave_web_seats:471")
		return found
	LapSpy_cave_web_seats.lap("cave_web_seats:472")
	var decoded: Dictionary = TileStore.decode_tile(raw, _store, [TileStore.GEOMETRY] as Array[int], _unpack)
	LapSpy_cave_web_seats.lap("cave_web_seats:473")
	for one: Array in (decoded.get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		LapSpy_cave_web_seats.lap("cave_web_seats:474")
		var batch: int = CaveShellMeshes.BATCH_OF.get(_store.material_key(int(one[1])), -1)
		LapSpy_cave_web_seats.lap("cave_web_seats:475")
		if batch in DRAWN or batch == CaveShellMeshes.HIGH:
			LapSpy_cave_web_seats.lap("cave_web_seats:476")
			_bin_batch(_store, one[2], shell if batch in DRAWN else high)
	LapSpy_cave_web_seats.lap("cave_web_seats:477")
	for cell: Vector2i in shell:
		LapSpy_cave_web_seats.lap("cave_web_seats:478")
		found[Vector3i(cell.x, cell.y, CaveShellMeshes.WALLS)] = PackedVector3Array(shell[cell] as Array)
	LapSpy_cave_web_seats.lap("cave_web_seats:479")
	for cell: Vector2i in high:
		LapSpy_cave_web_seats.lap("cave_web_seats:480")
		found[Vector3i(cell.x, cell.y, CaveShellMeshes.HIGH)] = PackedVector3Array(high[cell] as Array)
	LapSpy_cave_web_seats.lap("cave_web_seats:481")
	if _store.faults != faults:
		LapSpy_cave_web_seats.lap("cave_web_seats:482")
		return found
	LapSpy_cave_web_seats.lap("cave_web_seats:483")
	_desk.lock.lock()
	LapSpy_cave_web_seats.lap("cave_web_seats:484")
	_desk.soups[key] = found
	LapSpy_cave_web_seats.lap("cave_web_seats:485")
	while _desk.soups.size() > TILES_KEPT:
		LapSpy_cave_web_seats.lap("cave_web_seats:486")
		_desk.soups.erase(_desk.soups.keys()[0])
	LapSpy_cave_web_seats.lap("cave_web_seats:487")
	_desk.lock.unlock()
	LapSpy_cave_web_seats.lap("cave_web_seats:488")
	return found

static func _unpack(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:492")
	return [raw, at, points, count_indices, layer_count, base, flags]

static func _bin_batch(store: TileStore, packed: Array, lists: Dictionary) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:495")
	var raw: PackedByteArray = packed[0]
	LapSpy_cave_web_seats.lap("cave_web_seats:496")
	var at: int = packed[1]
	LapSpy_cave_web_seats.lap("cave_web_seats:497")
	var points: int = packed[2]
	LapSpy_cave_web_seats.lap("cave_web_seats:498")
	var count: int = packed[3]
	LapSpy_cave_web_seats.lap("cave_web_seats:499")
	var layers: int = packed[4]
	LapSpy_cave_web_seats.lap("cave_web_seats:500")
	var flags: int = packed[6]
	LapSpy_cave_web_seats.lap("cave_web_seats:501")
	var stride: int = 11 + layers + (4 if flags & TileStore.HAS_UV != 0 else 0) + (4 if flags & TileStore.HAS_UV2 != 0 else 0)
	LapSpy_cave_web_seats.lap("cave_web_seats:502")
	var vertices: PackedVector3Array = TileStore.positions(raw, at, points, packed[5])
	LapSpy_cave_web_seats.lap("cave_web_seats:503")
	var index: PackedInt32Array = TileStore.indices(raw, at + points * stride, count, points)
	LapSpy_cave_web_seats.lap("cave_web_seats:504")
	if index.size() != count:
		LapSpy_cave_web_seats.lap("cave_web_seats:505")
		store.fault("a batch's triangles name points it does not have")
		LapSpy_cave_web_seats.lap("cave_web_seats:506")
		return
	LapSpy_cave_web_seats.lap("cave_web_seats:507")
	for first: int in range(0, count, 3):
		LapSpy_cave_web_seats.lap("cave_web_seats:508")
		var a: Vector3 = vertices[index[first]]
		LapSpy_cave_web_seats.lap("cave_web_seats:509")
		var b: Vector3 = vertices[index[first + 1]]
		LapSpy_cave_web_seats.lap("cave_web_seats:510")
		var c: Vector3 = vertices[index[first + 2]]
		LapSpy_cave_web_seats.lap("cave_web_seats:511")
		var cell := Vector2i(floori((a.x + b.x + c.x) / (3.0 * BUCKET)), floori((a.z + b.z + c.z) / (3.0 * BUCKET)))
		LapSpy_cave_web_seats.lap("cave_web_seats:512")
		if not lists.has(cell):
			LapSpy_cave_web_seats.lap("cave_web_seats:513")
			lists[cell] = []
		LapSpy_cave_web_seats.lap("cave_web_seats:514")
		var list: Array = lists[cell]
		LapSpy_cave_web_seats.lap("cave_web_seats:515")
		list.append(a)
		LapSpy_cave_web_seats.lap("cave_web_seats:516")
		list.append(b)
		LapSpy_cave_web_seats.lap("cave_web_seats:517")
		list.append(c)

func keep_rock(world: PackedVector3Array) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:520")
	for first: int in range(0, world.size(), 3):
		LapSpy_cave_web_seats.lap("cave_web_seats:521")
		_keep(into_room * (world[first] + lift), into_room * (world[first + 1] + lift), into_room * (world[first + 2] + lift))

func _keep(a: Vector3, b: Vector3, c: Vector3) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:524")
	if minf(a.x, minf(b.x, c.x)) > BOX or maxf(a.x, maxf(b.x, c.x)) < -BOX \
			or minf(a.z, minf(b.z, c.z)) > BOX or maxf(a.z, maxf(b.z, c.z)) < -BOX \
			or minf(a.y, minf(b.y, c.y)) > BOX_HIGH or maxf(a.y, maxf(b.y, c.y)) < BOX_LOW:
		LapSpy_cave_web_seats.lap("cave_web_seats:527")
		return
	LapSpy_cave_web_seats.lap("cave_web_seats:528")
	var front: Vector3 = (c - a).cross(b - a)
	LapSpy_cave_web_seats.lap("cave_web_seats:529")
	_points.append(a)
	LapSpy_cave_web_seats.lap("cave_web_seats:530")
	_points.append(b)
	LapSpy_cave_web_seats.lap("cave_web_seats:531")
	_points.append(c)
	LapSpy_cave_web_seats.lap("cave_web_seats:532")
	_facing.append(Vector2(front.x, front.z))

func _measure() -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:535")
	var wanted: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:536")
	for index: int in range(RUNGS.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:537")
		_climb(RUNGS[index].x, RUNGS[index].y > 0.0)
		LapSpy_cave_web_seats.lap("cave_web_seats:538")
		wanted = wanted if wanted > 0 else maxi(seats.size(), 1)
		LapSpy_cave_web_seats.lap("cave_web_seats:539")
		if index >= SEEN_RUNGS - 1 and _enough(wanted):
			LapSpy_cave_web_seats.lap("cave_web_seats:540")
			break
	LapSpy_cave_web_seats.lap("cave_web_seats:541")
	if bundle > 0.0:
		LapSpy_cave_web_seats.lap("cave_web_seats:542")
		_seek_bundle(wanted)

func _seek_bundle(wanted: int) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:545")
	var held: Array[Vector3] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:546")
	for seat: Dictionary in seats.filter(_takes_bundle):
		LapSpy_cave_web_seats.lap("cave_web_seats:547")
		held.append(seat["position"])
	LapSpy_cave_web_seats.lap("cave_web_seats:548")
	for rung: Vector2 in RUNGS:
		LapSpy_cave_web_seats.lap("cave_web_seats:549")
		if held.size() >= wanted:
			LapSpy_cave_web_seats.lap("cave_web_seats:550")
			return
		LapSpy_cave_web_seats.lap("cave_web_seats:551")
		for candidate: Dictionary in _found(rung.x, rung.y > 0.0):
			LapSpy_cave_web_seats.lap("cave_web_seats:552")
			if held.size() >= wanted:
				LapSpy_cave_web_seats.lap("cave_web_seats:553")
				return
			LapSpy_cave_web_seats.lap("cave_web_seats:554")
			var at: Vector3 = candidate["position"]
			LapSpy_cave_web_seats.lap("cave_web_seats:555")
			if held.any(func(other: Vector3) -> bool: return Vector2(at.x - other.x, at.z - other.z).length() < APART):
				LapSpy_cave_web_seats.lap("cave_web_seats:556")
				continue
			LapSpy_cave_web_seats.lap("cave_web_seats:557")
			var exact: Dictionary = _exact(candidate, rung.x, rung.y > 0.0)
			LapSpy_cave_web_seats.lap("cave_web_seats:558")
			if not exact.is_empty() and _takes_bundle(exact):
				LapSpy_cave_web_seats.lap("cave_web_seats:559")
				seats.append(exact)
				LapSpy_cave_web_seats.lap("cave_web_seats:560")
				held.append(exact["position"])

func _enough(wanted: int) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:563")
	var clear: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:564")
	var missing: int = halves
	LapSpy_cave_web_seats.lap("cave_web_seats:565")
	for seat: Dictionary in seats:
		LapSpy_cave_web_seats.lap("cave_web_seats:566")
		clear += int(int(seat["crossed"]) == 0)
		LapSpy_cave_web_seats.lap("cave_web_seats:567")
		for side: int in DressingSite.SIDE_NORMALS.size():
			LapSpy_cave_web_seats.lap("cave_web_seats:568")
			if int(seat["crossed"]) == 1 << side or int(seat["crossed"]) == 0 and (seat["position"] as Vector3).dot(DressingSite.SIDE_NORMALS[side]) > 0.0:
				LapSpy_cave_web_seats.lap("cave_web_seats:569")
				missing &= ~(1 << side)
	LapSpy_cave_web_seats.lap("cave_web_seats:570")
	return clear >= wanted and missing == 0 and (bundle <= 0.0 or seats.any(_takes_bundle))

func _takes_bundle(seat: Dictionary) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:573")
	if float(seat["behind"]) > MIDDLE_GAP:
		LapSpy_cave_web_seats.lap("cave_web_seats:574")
		return false
	LapSpy_cave_web_seats.lap("cave_web_seats:575")
	if seat["raised"]:
		LapSpy_cave_web_seats.lap("cave_web_seats:576")
		return true
	LapSpy_cave_web_seats.lap("cave_web_seats:577")
	var out: Vector3 = seat["out"]
	LapSpy_cave_web_seats.lap("cave_web_seats:578")
	var normals: Array[Vector3] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:579")
	for side: int in DressingSite.SIDE_NORMALS.size():
		LapSpy_cave_web_seats.lap("cave_web_seats:580")
		if ways & 1 << side:
			LapSpy_cave_web_seats.lap("cave_web_seats:581")
			normals.append(DressingSite.SIDE_NORMALS[side])
	LapSpy_cave_web_seats.lap("cave_web_seats:582")
	return not is_inf(_pressed(normals, seat["position"], out, bundle, seat["hung"], seat["behind"]))

func _found(height: float, raised: bool) -> Array[Dictionary]:
	LapSpy_cave_web_seats.lap("cave_web_seats:585")
	var top: float = _top_of(height, raised)
	LapSpy_cave_web_seats.lap("cave_web_seats:586")
	var found: Array[Dictionary] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:587")
	for x: float in ORIGINS:
		LapSpy_cave_web_seats.lap("cave_web_seats:588")
		for z: float in ORIGINS:
			LapSpy_cave_web_seats.lap("cave_web_seats:589")
			if _field.depth_at(x, z) < ORIGIN_DEPTH:
				LapSpy_cave_web_seats.lap("cave_web_seats:590")
				continue
			LapSpy_cave_web_seats.lap("cave_web_seats:591")
			var from := Vector2(x, z)
			LapSpy_cave_web_seats.lap("cave_web_seats:592")
			var floor_y: float = _field.floor_at(x, z)
			LapSpy_cave_web_seats.lap("cave_web_seats:593")
			var eye: float = snappedf(floor_y + top, EYE_STEP)
			LapSpy_cave_web_seats.lap("cave_web_seats:594")
			for bearing: int in range(BEARINGS):
				LapSpy_cave_web_seats.lap("cave_web_seats:595")
				var levels: Array[float] = [eye]
				LapSpy_cave_web_seats.lap("cave_web_seats:596")
				var under: float = _hung(from, bearing, eye, top, half_of(height))
				LapSpy_cave_web_seats.lap("cave_web_seats:597")
				if not is_equal_approx(under, eye):
					LapSpy_cave_web_seats.lap("cave_web_seats:598")
					levels.append(under)
				LapSpy_cave_web_seats.lap("cave_web_seats:599")
				for level: float in levels:
					LapSpy_cave_web_seats.lap("cave_web_seats:600")
					var seat: Dictionary = _seat(from, bearing, level, floor_y, height, raised)
					LapSpy_cave_web_seats.lap("cave_web_seats:601")
					if not seat.is_empty():
						LapSpy_cave_web_seats.lap("cave_web_seats:602")
						found.append(seat)
	LapSpy_cave_web_seats.lap("cave_web_seats:603")
	found.sort_custom(_better)
	LapSpy_cave_web_seats.lap("cave_web_seats:604")
	return found

func _exact(candidate: Dictionary, height: float, raised: bool) -> Dictionary:
	LapSpy_cave_web_seats.lap("cave_web_seats:607")
	var top: float = _top_of(height, raised)
	LapSpy_cave_web_seats.lap("cave_web_seats:608")
	var exact: Dictionary = _seat(candidate["from"], candidate["bearing"], float(candidate["position"].y) + top, candidate["floor"], height, raised)
	LapSpy_cave_web_seats.lap("cave_web_seats:609")
	if not exact.is_empty():
		LapSpy_cave_web_seats.lap("cave_web_seats:610")
		exact["behind"] = _behind(exact)
		LapSpy_cave_web_seats.lap("cave_web_seats:611")
		exact["span"] = _backs(exact, half_of(height))
		LapSpy_cave_web_seats.lap("cave_web_seats:612")
		exact["hung"] = _backs(exact, bundle if bundle > 0.0 else TAKEN_MOST)
		LapSpy_cave_web_seats.lap("cave_web_seats:613")
		exact["crossed"] = _crossed(exact)
		LapSpy_cave_web_seats.lap("cave_web_seats:614")
		exact["top"] = top
		LapSpy_cave_web_seats.lap("cave_web_seats:615")
		exact["sill"] = _sill(exact)
	LapSpy_cave_web_seats.lap("cave_web_seats:616")
	return exact

static func _top_of(height: float, raised: bool) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:619")
	return PropSlots.HEAD_HEIGHT + height if raised else EYE

func _climb(height: float, raised: bool) -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:622")
	var tries: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:623")
	for candidate: Dictionary in _found(height, raised):
		LapSpy_cave_web_seats.lap("cave_web_seats:624")
		if tries >= MOST_TRIES:
			LapSpy_cave_web_seats.lap("cave_web_seats:625")
			break
		LapSpy_cave_web_seats.lap("cave_web_seats:626")
		if not _wanted(candidate["position"], _crossed(candidate), height, raised):
			LapSpy_cave_web_seats.lap("cave_web_seats:627")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:628")
		tries += 1
		LapSpy_cave_web_seats.lap("cave_web_seats:629")
		var exact: Dictionary = _exact(candidate, height, raised)
		LapSpy_cave_web_seats.lap("cave_web_seats:630")
		if not exact.is_empty() and _wanted(exact["position"], exact["crossed"], height, raised):
			LapSpy_cave_web_seats.lap("cave_web_seats:631")
			seats.append(exact)

func _sill(seat: Dictionary) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:634")
	var out: Vector3 = seat["out"]
	LapSpy_cave_web_seats.lap("cave_web_seats:635")
	var at: Vector3 = (seat["position"] as Vector3) - out * float(seat["behind"])
	LapSpy_cave_web_seats.lap("cave_web_seats:636")
	var along: Vector3 = Vector3(out.z, 0.0, -out.x) * TAKEN_MOST
	LapSpy_cave_web_seats.lap("cave_web_seats:637")
	var high: float = at.y
	LapSpy_cave_web_seats.lap("cave_web_seats:638")
	for foot: Vector3 in [at, at - along, at + along]:
		LapSpy_cave_web_seats.lap("cave_web_seats:639")
		high = maxf(high, _field.floor_at(foot.x, foot.z))
	LapSpy_cave_web_seats.lap("cave_web_seats:640")
	return high

func _behind(seat: Dictionary) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:643")
	var bearing: int = seat["bearing"]
	LapSpy_cave_web_seats.lap("cave_web_seats:644")
	var from: Vector2 = seat["from"]
	LapSpy_cave_web_seats.lap("cave_web_seats:645")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:646")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:647")
	var position: Vector3 = seat["position"]
	LapSpy_cave_web_seats.lap("cave_web_seats:648")
	var stand: float = INF
	LapSpy_cave_web_seats.lap("cave_web_seats:649")
	for strand: Vector2 in ObjectVariety.COCOON_BACK:
		LapSpy_cave_web_seats.lap("cave_web_seats:650")
		for up: float in STRAND_HEIGHTS:
			LapSpy_cave_web_seats.lap("cave_web_seats:651")
			var level: float = position.y + up
			LapSpy_cave_web_seats.lap("cave_web_seats:652")
			if seat["raised"]:
				LapSpy_cave_web_seats.lap("cave_web_seats:653")
				level = position.y + PropSlots.HEAD_HEIGHT + float(seat["height"]) * up / EYE
			LapSpy_cave_web_seats.lap("cave_web_seats:654")
			stand = minf(stand, _cast(level, bearing, from + along * strand.x) + strand.y)
	LapSpy_cave_web_seats.lap("cave_web_seats:655")
	return stand + SUNK - (Vector2(position.x, position.z) - from).dot(way)

func _crossed(seat: Dictionary) -> int:
	LapSpy_cave_web_seats.lap("cave_web_seats:658")
	var found: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:659")
	if seat["raised"]:
		LapSpy_cave_web_seats.lap("cave_web_seats:660")
		return found
	LapSpy_cave_web_seats.lap("cave_web_seats:661")
	var height: float = seat["height"]
	LapSpy_cave_web_seats.lap("cave_web_seats:662")
	var backs: PackedFloat32Array = seat["span"] if seat.has("span") else _backs(seat, half_of(height))
	LapSpy_cave_web_seats.lap("cave_web_seats:663")
	for side: int in DressingSite.SIDE_NORMALS.size():
		LapSpy_cave_web_seats.lap("cave_web_seats:664")
		if ways & 1 << side and _stands_in(DressingSite.SIDE_NORMALS[side], seat["position"], seat["out"], half_of(height), Vector2(0.0, deep_of(height)), backs, 0.0):
			LapSpy_cave_web_seats.lap("cave_web_seats:665")
			found |= 1 << side
	LapSpy_cave_web_seats.lap("cave_web_seats:666")
	return found

func _wanted(at: Vector3, crossed: int, height: float, raised: bool) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:669")
	if crossed & (crossed - 1) != 0:
		LapSpy_cave_web_seats.lap("cave_web_seats:670")
		return false
	LapSpy_cave_web_seats.lap("cave_web_seats:671")
	var alike: int = 0
	LapSpy_cave_web_seats.lap("cave_web_seats:672")
	for seat: Dictionary in seats:
		LapSpy_cave_web_seats.lap("cave_web_seats:673")
		if int(seat["crossed"]) != crossed or not is_equal_approx(seat["height"], height) or bool(seat["raised"]) != raised:
			LapSpy_cave_web_seats.lap("cave_web_seats:674")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:675")
		alike += 1
		LapSpy_cave_web_seats.lap("cave_web_seats:676")
		var other: Vector3 = seat["position"]
		LapSpy_cave_web_seats.lap("cave_web_seats:677")
		if Vector2(at.x - other.x, at.z - other.z).length() < APART:
			LapSpy_cave_web_seats.lap("cave_web_seats:678")
			return false
	LapSpy_cave_web_seats.lap("cave_web_seats:679")
	return alike < (MOST if crossed == 0 else 1) or crossed == 0 and _fills(at)

func _fills(at: Vector3) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:682")
	for side: int in DressingSite.SIDE_NORMALS.size():
		LapSpy_cave_web_seats.lap("cave_web_seats:683")
		var normal: Vector3 = DressingSite.SIDE_NORMALS[side]
		LapSpy_cave_web_seats.lap("cave_web_seats:684")
		if halves & 1 << side and at.dot(normal) > 0.0 \
				and not seats.any(func(seat: Dictionary) -> bool: return (seat["position"] as Vector3).dot(normal) > 0.0):
			LapSpy_cave_web_seats.lap("cave_web_seats:686")
			return true
	LapSpy_cave_web_seats.lap("cave_web_seats:687")
	return false

static func _better(a: Dictionary, b: Dictionary) -> bool:
	LapSpy_cave_web_seats.lap("cave_web_seats:690")
	if not is_equal_approx(a["corner"], b["corner"]):
		LapSpy_cave_web_seats.lap("cave_web_seats:691")
		return float(a["corner"]) > float(b["corner"])
	LapSpy_cave_web_seats.lap("cave_web_seats:692")
	var first: Vector3 = a["position"]
	LapSpy_cave_web_seats.lap("cave_web_seats:693")
	var second: Vector3 = b["position"]
	LapSpy_cave_web_seats.lap("cave_web_seats:694")
	return first.x < second.x if not is_equal_approx(first.x, second.x) else first.z < second.z

static func _way(bearing: int) -> Vector2:
	LapSpy_cave_web_seats.lap("cave_web_seats:697")
	var angle: float = TAU * bearing / BEARINGS
	LapSpy_cave_web_seats.lap("cave_web_seats:698")
	return Vector2(sin(angle), cos(angle))

func _across(from: Vector2, bearing: int, height: float, half: float) -> Array[float]:
	LapSpy_cave_web_seats.lap("cave_web_seats:701")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:702")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:703")
	var hits: Array[float] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:704")
	for share: float in ACROSS:
		LapSpy_cave_web_seats.lap("cave_web_seats:705")
		hits.append(_cast(height, bearing, from + along * half * share))
	LapSpy_cave_web_seats.lap("cave_web_seats:706")
	return hits

func _hung(from: Vector2, bearing: int, eye: float, top: float, half: float) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:709")
	var reach: float = float(_across(from, bearing, eye, half).min()) - STAND_OFF
	LapSpy_cave_web_seats.lap("cave_web_seats:710")
	if reach < NEAREST or reach >= FARTHEST:
		LapSpy_cave_web_seats.lap("cave_web_seats:711")
		return eye
	LapSpy_cave_web_seats.lap("cave_web_seats:712")
	var stand: Vector2 = from + _way(bearing) * (reach - FOOT_BACK)
	LapSpy_cave_web_seats.lap("cave_web_seats:713")
	return snappedf(_field.floor_at(stand.x, stand.y) + top, EYE_STEP)

func _seat(from: Vector2, bearing: int, eye: float, floor_y: float, height: float, raised: bool) -> Dictionary:
	LapSpy_cave_web_seats.lap("cave_web_seats:716")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:717")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:718")
	var half: float = half_of(height)
	LapSpy_cave_web_seats.lap("cave_web_seats:719")
	var share_of: float = height / FULL
	LapSpy_cave_web_seats.lap("cave_web_seats:720")
	if _cast(eye, posmod(bearing - QUARTER, BEARINGS), from) < half or _cast(eye, posmod(bearing + QUARTER, BEARINGS), from) < half:
		LapSpy_cave_web_seats.lap("cave_web_seats:721")
		return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:722")
	var hits: Array[float] = _across(from, bearing, eye, half)
	LapSpy_cave_web_seats.lap("cave_web_seats:723")
	var reach: float = float(hits.min()) - STAND_OFF
	LapSpy_cave_web_seats.lap("cave_web_seats:724")
	if reach < NEAREST or reach >= FARTHEST or hits[0] - reach > END_GAP or hits[ACROSS.size() - 1] - reach > END_GAP:
		LapSpy_cave_web_seats.lap("cave_web_seats:725")
		return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:726")
	var corner: float = 0.0
	LapSpy_cave_web_seats.lap("cave_web_seats:727")
	for index: int in range(1, ACROSS.size() - 1):
		LapSpy_cave_web_seats.lap("cave_web_seats:728")
		corner = maxf(corner, hits[index] - reach)
	LapSpy_cave_web_seats.lap("cave_web_seats:729")
	var seat: Vector2 = from + way * reach
	LapSpy_cave_web_seats.lap("cave_web_seats:730")
	if corner > MIDDLE_GAP * share_of or seat.length() > IN_ROOM or _in_opening(from, way, reach, hits, half):
		LapSpy_cave_web_seats.lap("cave_web_seats:731")
		return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:732")
	for side: float in [-half, 0.0, half]:
		LapSpy_cave_web_seats.lap("cave_web_seats:733")
		var foot: Vector2 = seat - way * FOOT_BACK + along * side
		LapSpy_cave_web_seats.lap("cave_web_seats:734")
		if absf(_field.floor_at(foot.x, foot.y) - floor_y) > FOOT_STEP or _field.depth_at(foot.x, foot.y) < FOOT_DEPTH:
			LapSpy_cave_web_seats.lap("cave_web_seats:735")
			return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:736")
	for share: float in ACROSS:
		LapSpy_cave_web_seats.lap("cave_web_seats:737")
		var under: float = _cast(eye - LOW_DROP * share_of, bearing, from + along * half * share) - reach
		LapSpy_cave_web_seats.lap("cave_web_seats:738")
		if under < LOW_BURIED or (absf(share) == 1.0 and under > LOW_GAP):
			LapSpy_cave_web_seats.lap("cave_web_seats:739")
			return {}
	LapSpy_cave_web_seats.lap("cave_web_seats:740")
	var stand: Vector2 = seat - way * FOOT_BACK
	LapSpy_cave_web_seats.lap("cave_web_seats:741")
	var under_stand: float = _field.floor_at(stand.x, stand.y)
	LapSpy_cave_web_seats.lap("cave_web_seats:742")
	if raised:
		LapSpy_cave_web_seats.lap("cave_web_seats:743")
		for share: float in ACROSS:
			LapSpy_cave_web_seats.lap("cave_web_seats:744")
			var foot: Vector2 = stand + along * half * share
			LapSpy_cave_web_seats.lap("cave_web_seats:745")
			under_stand = maxf(under_stand, _field.floor_at(foot.x, foot.y))
	LapSpy_cave_web_seats.lap("cave_web_seats:746")
	return {"position": Vector3(seat.x, under_stand, seat.y), "out": Vector3(-way.x, 0.0, -way.y),
		"corner": corner, "from": from, "bearing": bearing, "floor": floor_y, "height": height, "raised": raised}

func _slice(height: float, key: int) -> PackedFloat32Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:750")
	if _slices.has(key):
		LapSpy_cave_web_seats.lap("cave_web_seats:751")
		return _slices[key]
	LapSpy_cave_web_seats.lap("cave_web_seats:752")
	var lines := PackedFloat32Array()
	LapSpy_cave_web_seats.lap("cave_web_seats:753")
	for index: int in range(_facing.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:754")
		var a: Vector3 = _points[index * 3]
		LapSpy_cave_web_seats.lap("cave_web_seats:755")
		var b: Vector3 = _points[index * 3 + 1]
		LapSpy_cave_web_seats.lap("cave_web_seats:756")
		var c: Vector3 = _points[index * 3 + 2]
		LapSpy_cave_web_seats.lap("cave_web_seats:757")
		var over_a: bool = a.y >= height
		LapSpy_cave_web_seats.lap("cave_web_seats:758")
		var over_b: bool = b.y >= height
		LapSpy_cave_web_seats.lap("cave_web_seats:759")
		var over_c: bool = c.y >= height
		LapSpy_cave_web_seats.lap("cave_web_seats:760")
		if over_a == over_b and over_b == over_c:
			LapSpy_cave_web_seats.lap("cave_web_seats:761")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:762")
		var lone: Vector3 = a
		LapSpy_cave_web_seats.lap("cave_web_seats:763")
		var one: Vector3 = b
		LapSpy_cave_web_seats.lap("cave_web_seats:764")
		var two: Vector3 = c
		LapSpy_cave_web_seats.lap("cave_web_seats:765")
		if over_b != over_a and over_b != over_c:
			LapSpy_cave_web_seats.lap("cave_web_seats:766")
			lone = b
			LapSpy_cave_web_seats.lap("cave_web_seats:767")
			one = c
			LapSpy_cave_web_seats.lap("cave_web_seats:768")
			two = a
		elif over_c != over_a and over_c != over_b:
			LapSpy_cave_web_seats.lap("cave_web_seats:770")
			lone = c
			LapSpy_cave_web_seats.lap("cave_web_seats:771")
			one = a
			LapSpy_cave_web_seats.lap("cave_web_seats:772")
			two = b
		LapSpy_cave_web_seats.lap("cave_web_seats:773")
		var first: Vector3 = lone.lerp(one, (height - lone.y) / (one.y - lone.y))
		LapSpy_cave_web_seats.lap("cave_web_seats:774")
		var second: Vector3 = lone.lerp(two, (height - lone.y) / (two.y - lone.y))
		LapSpy_cave_web_seats.lap("cave_web_seats:775")
		var front: Vector2 = _facing[index]
		LapSpy_cave_web_seats.lap("cave_web_seats:776")
		lines.append_array(PackedFloat32Array([first.x, first.z, second.x, second.z, front.x, front.y]))
	LapSpy_cave_web_seats.lap("cave_web_seats:777")
	_slices[key] = lines
	LapSpy_cave_web_seats.lap("cave_web_seats:778")
	return lines

func _bin_rock() -> void:
	LapSpy_cave_web_seats.lap("cave_web_seats:781")
	var grown := Vector3.ONE * ROCK_GROWN
	LapSpy_cave_web_seats.lap("cave_web_seats:782")
	for index: int in range(_facing.size()):
		LapSpy_cave_web_seats.lap("cave_web_seats:783")
		var a: Vector3 = _points[index * 3]
		LapSpy_cave_web_seats.lap("cave_web_seats:784")
		var b: Vector3 = _points[index * 3 + 1]
		LapSpy_cave_web_seats.lap("cave_web_seats:785")
		var c: Vector3 = _points[index * 3 + 2]
		LapSpy_cave_web_seats.lap("cave_web_seats:786")
		var from := Vector3i(((a.min(b).min(c) - grown) / ROCK_CELL).floor())
		LapSpy_cave_web_seats.lap("cave_web_seats:787")
		var to := Vector3i(((a.max(b).max(c) + grown) / ROCK_CELL).floor())
		LapSpy_cave_web_seats.lap("cave_web_seats:788")
		for x: int in range(from.x, to.x + 1):
			LapSpy_cave_web_seats.lap("cave_web_seats:789")
			for y: int in range(from.y, to.y + 1):
				LapSpy_cave_web_seats.lap("cave_web_seats:790")
				for z: int in range(from.z, to.z + 1):
					LapSpy_cave_web_seats.lap("cave_web_seats:791")
					var cell := Vector3i(x, y, z)
					LapSpy_cave_web_seats.lap("cave_web_seats:792")
					if not rock.has(cell):
						LapSpy_cave_web_seats.lap("cave_web_seats:793")
						rock[cell] = []
					LapSpy_cave_web_seats.lap("cave_web_seats:794")
					(rock[cell] as Array).append(index)
	LapSpy_cave_web_seats.lap("cave_web_seats:795")
	for cell: Vector3i in rock:
		LapSpy_cave_web_seats.lap("cave_web_seats:796")
		rock[cell] = PackedInt32Array(rock[cell] as Array)

func proud(at: Vector3, out: Vector3) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:799")
	var way: Vector3 = Vector3(out.x, 0.0, out.z).normalized()
	LapSpy_cave_web_seats.lap("cave_web_seats:800")
	var front := Vector2(way.x, way.z)
	LapSpy_cave_web_seats.lap("cave_web_seats:801")
	var from: Vector3 = at + way * CAST_AHEAD
	LapSpy_cave_web_seats.lap("cave_web_seats:802")
	var reach: float = CAST_AHEAD + CAST_BEHIND
	LapSpy_cave_web_seats.lap("cave_web_seats:803")
	var best: float = INF
	LapSpy_cave_web_seats.lap("cave_web_seats:804")
	var seen: Dictionary = {}
	LapSpy_cave_web_seats.lap("cave_web_seats:805")
	for step: int in range(ceili(reach / ROCK_GROWN) + 1):
		LapSpy_cave_web_seats.lap("cave_web_seats:806")
		if step * ROCK_GROWN >= best + ROCK_GROWN:
			LapSpy_cave_web_seats.lap("cave_web_seats:807")
			break
		LapSpy_cave_web_seats.lap("cave_web_seats:808")
		var cell := Vector3i(((from - way * minf(step * ROCK_GROWN, reach)) / ROCK_CELL).floor())
		LapSpy_cave_web_seats.lap("cave_web_seats:809")
		if seen.has(cell):
			LapSpy_cave_web_seats.lap("cave_web_seats:810")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:811")
		seen[cell] = true
		LapSpy_cave_web_seats.lap("cave_web_seats:812")
		for index: int in rock.get(cell, PackedInt32Array()):
			LapSpy_cave_web_seats.lap("cave_web_seats:813")
			if _facing[index].dot(front) <= 0.0:
				LapSpy_cave_web_seats.lap("cave_web_seats:814")
				continue
			LapSpy_cave_web_seats.lap("cave_web_seats:815")
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, from - way * reach,
				_points[index * 3], _points[index * 3 + 1], _points[index * 3 + 2])
			LapSpy_cave_web_seats.lap("cave_web_seats:817")
			if hit != null:
				LapSpy_cave_web_seats.lap("cave_web_seats:818")
				best = minf(best, from.distance_to(hit))
	LapSpy_cave_web_seats.lap("cave_web_seats:819")
	return CAST_AHEAD - best if best < INF else -INF

func _binned(height: float, bearing: int) -> Array:
	LapSpy_cave_web_seats.lap("cave_web_seats:822")
	var key: int = roundi(height * 1000.0)
	LapSpy_cave_web_seats.lap("cave_web_seats:823")
	var asked := Vector2i(key, bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:824")
	if _bins.has(asked):
		LapSpy_cave_web_seats.lap("cave_web_seats:825")
		return _bins[asked]
	LapSpy_cave_web_seats.lap("cave_web_seats:826")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:827")
	var along := Vector2(-way.y, way.x)
	LapSpy_cave_web_seats.lap("cave_web_seats:828")
	var bins: Array = []
	LapSpy_cave_web_seats.lap("cave_web_seats:829")
	bins.resize(BINS)
	LapSpy_cave_web_seats.lap("cave_web_seats:830")
	for index: int in range(BINS):
		LapSpy_cave_web_seats.lap("cave_web_seats:831")
		bins[index] = []
	LapSpy_cave_web_seats.lap("cave_web_seats:832")
	var lines: PackedFloat32Array = _slice(height, key)
	LapSpy_cave_web_seats.lap("cave_web_seats:833")
	for at: int in range(0, lines.size(), 6):
		LapSpy_cave_web_seats.lap("cave_web_seats:834")
		if lines[at + 4] * way.x + lines[at + 5] * way.y >= 0.0:
			LapSpy_cave_web_seats.lap("cave_web_seats:835")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:836")
		var first := Vector2(lines[at], lines[at + 1])
		LapSpy_cave_web_seats.lap("cave_web_seats:837")
		var second := Vector2(lines[at + 2], lines[at + 3])
		LapSpy_cave_web_seats.lap("cave_web_seats:838")
		var s0: float = first.dot(along)
		LapSpy_cave_web_seats.lap("cave_web_seats:839")
		var s1: float = second.dot(along)
		LapSpy_cave_web_seats.lap("cave_web_seats:840")
		var t0: float = first.dot(way)
		LapSpy_cave_web_seats.lap("cave_web_seats:841")
		var t1: float = second.dot(way)
		LapSpy_cave_web_seats.lap("cave_web_seats:842")
		var line: Vector4 = Vector4(s0, s1, t0, t1) if s0 <= s1 else Vector4(s1, s0, t1, t0)
		LapSpy_cave_web_seats.lap("cave_web_seats:843")
		var from: int = clampi(floori(line.x / BIN) + (BINS >> 1), 0, BINS - 1)
		LapSpy_cave_web_seats.lap("cave_web_seats:844")
		var to: int = clampi(floori(line.y / BIN) + (BINS >> 1), 0, BINS - 1)
		LapSpy_cave_web_seats.lap("cave_web_seats:845")
		for index: int in range(from, to + 1):
			LapSpy_cave_web_seats.lap("cave_web_seats:846")
			(bins[index] as Array).append(line)
	LapSpy_cave_web_seats.lap("cave_web_seats:847")
	_bins[asked] = bins
	LapSpy_cave_web_seats.lap("cave_web_seats:848")
	return bins

func _cast(height: float, bearing: int, from: Vector2) -> float:
	LapSpy_cave_web_seats.lap("cave_web_seats:851")
	var way: Vector2 = _way(bearing)
	LapSpy_cave_web_seats.lap("cave_web_seats:852")
	var s: float = from.dot(Vector2(-way.y, way.x))
	LapSpy_cave_web_seats.lap("cave_web_seats:853")
	var t: float = from.dot(way)
	LapSpy_cave_web_seats.lap("cave_web_seats:854")
	var best: float = INF
	LapSpy_cave_web_seats.lap("cave_web_seats:855")
	for line: Vector4 in _binned(height, bearing)[clampi(floori(s / BIN) + (BINS >> 1), 0, BINS - 1)]:
		LapSpy_cave_web_seats.lap("cave_web_seats:856")
		if s < line.x or s > line.y or line.y - line.x < 0.000001:
			LapSpy_cave_web_seats.lap("cave_web_seats:857")
			continue
		LapSpy_cave_web_seats.lap("cave_web_seats:858")
		var run: float = lerpf(line.z, line.w, (s - line.x) / (line.y - line.x)) - t
		LapSpy_cave_web_seats.lap("cave_web_seats:859")
		if run > 0.0 and run < best:
			LapSpy_cave_web_seats.lap("cave_web_seats:860")
			best = run
	LapSpy_cave_web_seats.lap("cave_web_seats:861")
	return best
