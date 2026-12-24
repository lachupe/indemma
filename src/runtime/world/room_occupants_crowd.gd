class_name RoomOccupantsCrowd
extends RefCounted

# The crowd on the floor: everyone's place, handed out group by group, and the spots the places taken so far leave
# free. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is handed.

const TIGHT_LEVEL: int = 4
const LAST_LEVEL: int = 50

class Places extends RefCounted:
	var spots: Dictionary[int, Vector3]
	var spares: Dictionary[int, Vector3]
	var kinds: Dictionary[String, Vector3]
	var pairs: Dictionary[String, Vector3]
	var fights: Dictionary[int, RoomOccupants.FightPlace]
	var party: Dictionary[int, Vector3]
	var party_roles: Dictionary[int, RoomOccupants.Party]
	var level: int
	var size: float

	func _init(occ: RoomOccupants) -> void:
		spots = occ._spot_of.duplicate()
		spares = occ._spare_of.duplicate()
		kinds = occ._kind_centre.duplicate()
		pairs = occ._pair_centre.duplicate()
		fights = occ._fight_held.duplicate()
		party = occ._party_at.duplicate()
		party_roles = occ._party_as.duplicate()
		level = occ.crowd_level
		size = occ.crowd_scale

	func give_back(occ: RoomOccupants) -> void:
		var resized: bool = not is_equal_approx(size, occ.crowd_scale)
		occ._spot_of = spots.duplicate()
		occ._spare_of = spares.duplicate()
		occ._kind_centre = kinds.duplicate()
		occ._pair_centre = pairs.duplicate()
		occ._fight_held = fights.duplicate()
		occ._party_at = party.duplicate()
		occ._party_as = party_roles.duplicate()
		occ._overflow.clear()
		if resized:
			occ._fight_held.clear()
			occ._party_at.clear()
			occ._party_as.clear()

static func pitch_at(level: int) -> float:
	return maxf(RoomOccupants.TIGHTEST, 1.0 - RoomOccupants.TIGHTEN_STEP * float(level))

static func size_at(level: int) -> float:
	return pow(RoomOccupants.SHRINK_SHARE, float(maxi(0, level - TIGHT_LEVEL)))

static func take_level(occ: RoomOccupants, level: int) -> void:
	occ.crowd_level = level
	occ.crowd_pitch = pitch_at(level)
	occ.crowd_scale = size_at(level)
	if occ.spots_level != level:
		occ.spots_level = level
		take_spots(occ)

static func lay_out(occ: RoomOccupants, laid: Array[int]) -> void:
	var before := Places.new(occ)
	var few: bool = laid.size() * 4 <= occ.crowd_most * 3
	var start: int = 0 if few else occ.crowd_level
	occ.crowd_strict = true
	if lay_at(occ, laid, start, before):
		occ.crowd_most = laid.size() if few else maxi(occ.crowd_most, laid.size())
		return
	occ.crowd_most = laid.size()
	var failed: int = start
	var fits: int = -1
	var reach: int = 1
	while fits < 0 and failed < LAST_LEVEL:
		var level: int = mini(start + reach, LAST_LEVEL)
		if lay_at(occ, laid, level, before):
			fits = level
		else:
			failed = level
			reach *= 2
	if fits < 0:
		occ.crowd_strict = false
		lay_at(occ, laid, 0, before)
		return
	while fits - failed > 1:
		var middle: int = (fits + failed) / 2
		if lay_at(occ, laid, middle, before):
			fits = middle
		else:
			failed = middle
	if occ.crowd_level != fits:
		lay_at(occ, laid, fits, before)

static func lay_at(occ: RoomOccupants, laid: Array[int], level: int, before: Places) -> bool:
	take_level(occ, level)
	before.give_back(occ)
	occ.clear_fight()
	occ.fight_rooms = RoomOccupantsFight.rooms_of(occ, laid)
	var taken: Array[Vector3] = []
	for corpse: Vector3 in occ.corpse_points():
		taken.append(Vector3(corpse.x, corpse.z, RoomOccupants.CORPSE_ROOM * occ.unit()))
	return lay_floor(occ, laid, taken, level != before.level) if occ.ahead else lay_rings(occ, laid, taken)

static func lay_floor(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3], relevelled: bool) -> bool:
	if not RoomOccupantsFight.fight_places(occ, laid, taken, relevelled) and occ.crowd_strict:
		return false
	RoomOccupantsParty.party_places(occ, laid, taken)
	RoomOccupantsParty.party_shadow(occ, taken)
	var by_kind: Dictionary = {}
	var living: Dictionary[int, bool] = {}
	for id: int in laid:
		if occ._fight_at.has(id) or occ._party_at.has(id):
			continue
		living[id] = true
		var kind: String = RoomChars.keyword(occ.mob_of(id))
		if not by_kind.has(kind):
			by_kind[kind] = []
		(by_kind[kind] as Array).append(id)
	if occ.crowd_strict and living.size() > occ.total_spot_count():
		return false
	var stood: Dictionary[int, Vector3] = {}
	if relevelled:
		stood = occ._spot_of.duplicate()
	for id: int in occ._spot_of.keys():
		if not living.has(id):
			occ._spot_of.erase(id)
	for kind: String in occ._kind_centre.keys():
		if not by_kind.has(kind):
			occ._kind_centre.erase(kind)
	for kind: String in occ._kind_order:
		for value: Variant in by_kind.get(kind, []):
			var id: int = int(value)
			if not occ._spot_of.has(id):
				continue
			var at: Vector3 = occ._spot_of[id]
			var room: float = occ.fight_rooms[id]
			if RoomOccupantsFloor.on_floor(occ, at) and RoomOccupants.room_free(at, taken, room):
				taken.append(Vector3(at.x, at.z, room))
			else:
				occ._spot_of.erase(id)
	var left_over: Array[int] = []
	for kind: String in occ._kind_order:
		var members: Array = by_kind.get(kind, [])
		if members.is_empty():
			continue
		if not occ._kind_centre.has(kind):
			occ._kind_centre[kind] = RoomOccupantsFloor.group_centre(occ, members.size(), taken)
		var centre: Vector3 = occ._kind_centre[kind]
		var places: Array[Vector3] = []
		var kept: Array[float] = []
		var first_kept: int = -1
		var last_kept: int = -1
		for index: int in range(members.size()):
			if occ._spot_of.has(int(members[index])):
				kept.append(RoomOccupantsFloor.bearing_of(occ, occ._spot_of[int(members[index])]))
				first_kept = index if first_kept < 0 else first_kept
				last_kept = index
		for index: int in range(members.size()):
			var id: int = int(members[index])
			if occ._spot_of.has(id):
				places.append(occ._spot_of[id])
				continue
			var prefer: int = 1 if not kept.is_empty() and index > last_kept else (-1 if not kept.is_empty() and index < first_kept else 0)
			var room: float = occ.fight_rooms[id]
			var spot: Vector3 = RoomOccupantsFloor.nearest_free(occ, stood.get(id, centre), taken, room, prefer, kept.max() if prefer > 0 else (kept.min() if prefer < 0 else 0.0))
			if is_nan(spot.x):
				continue
			taken.append(Vector3(spot.x, spot.z, room))
			places.append(spot)
		places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return RoomOccupantsFloor.bearing_of(occ, a) < RoomOccupantsFloor.bearing_of(occ, b))
		for index: int in range(members.size()):
			var id: int = int(members[index])
			if index < places.size():
				occ._spot_of[id] = places[index]
			else:
				occ._spot_of.erase(id)
				left_over.append(id)
	var beside: Dictionary[int, Vector3] = {}
	for id: int in left_over:
		var room: float = occ.fight_rooms[id]
		var spot := Vector3(NAN, NAN, NAN)
		if occ._spare_of.has(id) and occ._spare_known.has(Vector2(occ._spare_of[id].x, occ._spare_of[id].z)) and RoomOccupants.room_free(occ._spare_of[id], taken, room):
			spot = occ._spare_of[id]
		else:
			for spare: Vector3 in occ._spare:
				if RoomOccupants.room_free(spare, taken, room):
					spot = spare
					break
		if is_nan(spot.x):
			occ._overflow[id] = occ.viewer
			continue
		taken.append(Vector3(spot.x, spot.z, room))
		occ._spot_of[id] = spot
		beside[id] = spot
	occ._spare_of = beside
	return occ._overflow.is_empty()

static func lay_rings(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> bool:
	occ._spot_of.clear()
	RoomOccupantsParty.party_places(occ, laid, taken)
	var corpses: Array[Vector3] = occ.corpse_points()
	var party: Array[Vector3] = []
	for id: int in occ._party_at:
		party.append(Vector3(occ._party_at[id].x, occ._party_at[id].z, occ.fight_rooms[id]))
	var body: float = RoomOccupantsFight.BODY_APART * occ.unit()
	var slot: int = 0
	for id: int in laid:
		if occ._party_at.has(id):
			continue
		var at := Vector3(NAN, NAN, NAN)
		while slot < RoomOccupants.SLOT_COUNT and is_nan(at.x):
			var point: Vector3 = occ.place_point(slot)
			if not occ.on_corpse(point, corpses) and RoomOccupants.flat_distance(point, occ.viewer) >= body \
					and RoomOccupants.room_free(point, party, occ.person_room()) and RoomOccupantsFloor.clear_floor(occ, point):
				at = point
				occ.slots[id] = slot
			slot += 1
		if is_nan(at.x):
			at = RoomOccupantsFloor.nearest_fitting(RoomOccupantsFloor.legal_grid(occ), occ.anchor, func(place: Vector3) -> bool:
				return RoomOccupants.flat_distance(place, occ.viewer) >= body and RoomOccupants.room_free(place, taken, occ.fight_rooms[id]))
			if at.is_finite():
				occ._spot_of[id] = at
			else:
				occ._overflow[id] = occ.viewer
				if occ.crowd_strict:
					return false
				continue
		taken.append(Vector3(at.x, at.z, occ.fight_rooms[id]))
	return occ._overflow.is_empty()

static func take_spots(occ: RoomOccupants) -> void:
	occ._grid_known = false
	var lattice: Array[Vector3] = RoomOccupantsFloor.floor_lattice(occ)
	occ._spots = RoomOccupantsFloor.seen_spots(occ, lattice)
	occ._spot_known.clear()
	for spot: Vector3 in occ._spots:
		occ._spot_known[Vector2(spot.x, spot.z)] = true
	occ._spare = RoomOccupantsFloor.spare_spots(occ, lattice)
	occ._spare_known.clear()
	for spot: Vector3 in occ._spare:
		occ._spare_known[Vector2(spot.x, spot.z)] = true
	occ._folded.clear()
	occ._spot_near.resize(0)

## Brings what is known of the floor's places up to `taken` (x, z, room): for each of _spots, the distance to the
## nearest of them (_spot_near) and whether it stands inside the room one of them keeps (_spot_crowded). Only the
## places added since the last call are gone through; a `taken` that is not the last one grown starts it afresh.
static func fold_taken(occ: RoomOccupants, taken: Array[Vector3]) -> void:
	var known: int = occ._folded.size()
	var count: int = occ._spots.size()
	if occ._spot_near.size() != count or known > taken.size() or (known > 0 and taken.slice(0, known) != occ._folded):
		occ._spot_near.resize(count)
		occ._spot_near.fill(INF)
		occ._spot_crowded.resize(count)
		occ._spot_crowded.fill(0)
		occ._folded.clear()
		known = 0
	for index: int in range(known, taken.size()):
		var other: Vector3 = taken[index]
		var own: float = other.z - 0.001
		for at: int in range(count):
			var spot: Vector3 = occ._spots[at]
			var distance: float = Vector2(spot.x - other.x, spot.z - other.y).length()
			if distance < occ._spot_near[at]:
				occ._spot_near[at] = distance
			if distance < own:
				occ._spot_crowded[at] = 1
		occ._folded.append(other)
