class_name RoomOccupantsCrowd
extends RefCounted

# The crowd on the floor: everyone's place, handed out group by group, and the spots the places taken so far leave
# free. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is handed.

## Gives everyone in `laid` (MUME's order, grouped by keyword) a place on the floor: first whoever
## fights (fight_places()); then everyone who has a place keeps it while it is still free and on the
## floor; then each group's newcomers take the free place nearest the group's own spot
## (group_centre()), and the group's places are handed out left to right in MUME's order, so that
## `2.orc` is the second orc from the left. Nobody is stood within reach of a corpse or of someone
## else, a mount taking more room. Those the floor has no place left for stand in the rows ahead.
static func lay_floor(occ: RoomOccupants, laid: Array[int]) -> void:
	fit_pitch(occ, laid.size())
	var taken: Array[Vector3] = []
	for corpse: Vector3 in occ.corpse_points():
		taken.append(Vector3(corpse.x, corpse.z, RoomOccupants.CORPSE_ROOM * occ.room_scale))
	RoomOccupantsFight.fight_places(occ, laid, taken)
	RoomOccupantsParty.party_places(occ, laid, taken)
	RoomOccupantsParty.party_shadow(occ, taken)
	var by_kind: Dictionary = {}
	var living: Dictionary = {}
	for id: int in laid:
		if occ._fight_at.has(id) or occ._party_at.has(id):
			continue
		living[id] = true
		var kind: String = RoomChars.keyword(occ.mob_of(id))
		if not by_kind.has(kind):
			by_kind[kind] = []
		(by_kind[kind] as Array).append(id)
	for id: int in occ._spot_of.keys():
		if not living.has(id):
			occ._spot_of.erase(id)
	for kind: String in occ._kind_centre.keys():
		if not by_kind.has(kind):
			occ._kind_centre.erase(kind)
	# Whoever has a place keeps it while nothing else stands there.
	for kind: String in occ._kind_order:
		for value: Variant in by_kind.get(kind, []):
			var id: int = int(value)
			if not occ._spot_of.has(id):
				continue
			var at: Vector3 = occ._spot_of[id]
			var room: float = RoomOccupantsFight.room_for(occ, id)
			if RoomOccupantsFloor.on_floor(occ, at) and RoomOccupants.room_free(at, taken, room):
				taken.append(Vector3(at.x, at.z, room))
			else:
				occ._spot_of.erase(id)
	occ._overflow.clear()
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
			# A newcomer after all who stay is to their right, one before them all to their left, so that
			# the group does not have to change places to keep MUME's order.
			var prefer: int = 1 if not kept.is_empty() and index > last_kept else (-1 if not kept.is_empty() and index < first_kept else 0)
			var room: float = RoomOccupantsFight.room_for(occ, id)
			var spot: Vector3 = RoomOccupantsFloor.nearest_free(occ, centre, taken, room, prefer, kept.max() if prefer > 0 else (kept.min() if prefer < 0 else 0.0))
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
	# Whoever the view has no place left for stands on the floor beside it (spare_spots()), on the place it had
	# there while that is free; only where the floor has none either, in the rows.
	var rows: Array[int] = []
	var beside: Dictionary[int, Vector3] = {}
	for id: int in left_over:
		var room: float = RoomOccupantsFight.room_for(occ, id)
		var spot := Vector3(NAN, NAN, NAN)
		if occ._spare_of.has(id) and occ._spare_known.has(Vector2(occ._spare_of[id].x, occ._spare_of[id].z)) and RoomOccupants.room_free(occ._spare_of[id], taken, room):
			spot = occ._spare_of[id]
		else:
			for spare: Vector3 in occ._spare:
				if RoomOccupants.room_free(spare, taken, room):
					spot = spare
					break
		if is_nan(spot.x):
			rows.append(id)
			continue
		taken.append(Vector3(spot.x, spot.z, room))
		occ._spot_of[id] = spot
		beside[id] = spot
	occ._spare_of = beside
	for index: int in range(rows.size()):
		occ._overflow[rows[index]] = RoomOccupants.row_of(index, rows.size())

static func fit_pitch(occ: RoomOccupants, count: int) -> void:
	if count == occ._pitch_for:
		return
	occ._pitch_for = count
	var pitch: float = 1.0
	var size: float = 1.0
	while true:
		if not is_equal_approx(pitch, occ.crowd_pitch) or not is_equal_approx(size, occ.crowd_scale) or occ._spots.is_empty():
			occ.crowd_pitch = pitch
			occ.crowd_scale = size
			take_spots(occ)
		if occ._spots.size() + occ._spare.size() >= count:
			return
		if pitch > RoomOccupants.TIGHTEST + 0.0001:
			pitch = maxf(RoomOccupants.TIGHTEST, pitch - RoomOccupants.TIGHTEN_STEP)
		elif size > RoomOccupants.SMALLEST + 0.0001:
			size = maxf(RoomOccupants.SMALLEST, size - RoomOccupants.SHRINK_STEP)
		else:
			return

## Works the floor's places out (floor_spots()) for the room and the view as they are now.
static func take_spots(occ: RoomOccupants) -> void:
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
