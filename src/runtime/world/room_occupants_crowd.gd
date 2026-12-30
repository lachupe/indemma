class_name RoomOccupantsCrowd
extends RefCounted

const TIGHT_LEVEL: int = 4
const LAST_LEVEL: int = 50

static func pitch_at(level: int) -> float:
	return maxf(RoomOccupants.TIGHTEST, 1.0 - RoomOccupants.TIGHTEN_STEP * float(level))

static func size_at(level: int) -> float:
	return pow(RoomOccupants.SHRINK_SHARE, float(maxi(0, level - TIGHT_LEVEL)))

static func take_level(occ: RoomOccupants, level: int, wide: bool) -> void:
	occ.crowd_level = level
	occ.crowd_pitch = pitch_at(level)
	occ.crowd_scale = size_at(level)
	if occ.spots_level != level or occ.crowd_wide != wide:
		occ.spots_level = level
		occ.crowd_wide = wide
		occ.take_spots()

static func lay_out(occ: RoomOccupants, laid: Array[int]) -> void:
	var at_x: int = Time.get_ticks_usec()
	lay_out_x(occ, laid)
	RoomOccupantsDrawn.spent("lay_out", at_x)

static func lay_out_x(occ: RoomOccupants, laid: Array[int]) -> void:
	if occ.ahead:
		occ.line.refresh(occ)
	var before: RoomOccupants.Places = occ.kept_places()
	var few: bool = occ.line.ended or laid.size() * 4 <= occ.crowd_most * 3
	occ.line.ended = false
	before.eased = few and occ.field != null and occ.field.close > 0
	before.wide = before.wide and not few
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

static func lay_at(occ: RoomOccupants, laid: Array[int], level: int, before: RoomOccupants.Places) -> bool:
	if level == 0 and occ.crowd_strict and not before.wide and lay_on(occ, laid, level, false, before):
		return true
	return lay_on(occ, laid, level, true, before)

static func lay_on(occ: RoomOccupants, laid: Array[int], level: int, wide: bool, before: RoomOccupants.Places) -> bool:
	take_level(occ, level, wide)
	occ.take_places(before)
	occ.clear_fight()
	occ.fight_rooms = RoomOccupantsFight.rooms_of(occ, laid)
	var taken: Array[Vector3] = []
	for corpse: Vector3 in occ.corpse_points():
		taken.append(Vector3(corpse.x, corpse.z, RoomOccupants.CORPSE_ROOM * occ.unit()))
	return lay_floor(occ, laid, taken, level != before.level or before.eased) if occ.ahead else lay_rings(occ, laid, taken)

static func lay_floor(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3], relevelled: bool) -> bool:
	if not RoomOccupantsFight.fight_places(occ, laid, taken, relevelled) and occ.crowd_strict:
		return false
	RoomOccupantsParty.party_places(occ, laid, taken)
	var held: Dictionary[int, bool] = occ.keep_stayed(laid, taken)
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
	var stood: Dictionary[int, Vector3] = occ._spot_of.duplicate()
	for id: int in occ._spot_of.keys():
		if not living.has(id):
			occ._spot_of.erase(id)
	occ.keep_areas(by_kind)
	for kind: String in occ._kind_order:
		for value: Variant in by_kind.get(kind, []):
			var id: int = int(value)
			if held.has(id) or not occ._spot_of.has(id):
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
		var first: int = int(members[0])
		var named: bool = RoomChars.goes_by_own_name(occ.mob_of(first))
		var centre: Vector3
		if occ._kind_centre.has(kind):
			centre = occ._kind_centre[kind]
		elif named and stood.has(first):
			centre = stood[first]
		else:
			centre = RoomOccupantsFloor.group_centre(occ, members.size(), taken)
		if not named:
			occ._kind_centre[kind] = centre
		var places: Array[Vector3] = []
		var moving: Array[int] = []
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
			if held.has(id):
				continue
			moving.append(id)
			if occ._spot_of.has(id):
				places.append(occ._spot_of[id])
				continue
			var prefer: int = 1 if not kept.is_empty() and index > last_kept else (-1 if not kept.is_empty() and index < first_kept else 0)
			var room: float = occ.fight_rooms[id]
			var spot: Vector3 = RoomOccupantsFloor.nearest_free(occ, stood.get(id, centre) if relevelled else centre, taken, room, prefer, kept.max() if prefer > 0 else (kept.min() if prefer < 0 else 0.0))
			if is_nan(spot.x):
				continue
			taken.append(Vector3(spot.x, spot.z, room))
			places.append(spot)
		places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return RoomOccupantsFloor.bearing_of(occ, a) < RoomOccupantsFloor.bearing_of(occ, b))
		for index: int in range(moving.size()):
			var id: int = moving[index]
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
					and RoomOccupants.room_free(point, party, occ.person_room()) and RoomOccupantsFloor.clear_floor(occ, point) \
					and RoomOccupantsFloor.in_stage(occ, point):
				at = point
				occ.slots[id] = slot
			slot += 1
		if is_nan(at.x):
			at = RoomOccupantsFloor.nearest_fitting(occ.legal_places(), occ.anchor, func(place: Vector3) -> bool:
				return RoomOccupants.flat_distance(place, occ.viewer) >= body and RoomOccupants.room_free(place, taken, occ.fight_rooms[id]) \
					and RoomOccupantsFloor.in_stage(occ, place))
			if at.is_finite():
				occ._spot_of[id] = at
			else:
				occ._overflow[id] = occ.viewer
				if occ.crowd_strict:
					return false
				continue
		taken.append(Vector3(at.x, at.z, occ.fight_rooms[id]))
	return occ._overflow.is_empty()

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
