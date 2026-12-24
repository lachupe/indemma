class_name RoomOccupantsFight
extends RefCounted

const Camp = RoomOccupantsLine.Camp
const BODY_APART: float = 0.6
const FULL_REACH: float = 2.2
const SADDLE_ROW: float = 1.5
const LINE_GAP: float = 1.6
const FLANK_GAP: float = 2.0
const FILE_PITCH: float = 1.25
const RANK_PITCH: float = 1.1
const FRONT_HALF: float = 6.5
const BACK_HALF: float = 4.0
const FLANK_HALF: float = 3.5
const LEAST_FILES: int = 2
const MOST_RANKS: int = 12
const MOST_SHIFTS: int = 3
const FOE_ROOM: float = 1.2
const ACROSS_COST: float = 0.35
const UNSEEN_COST: float = 5.0
const NARROW_WIDTH: float = 3.0
const DUEL_AHEAD: float = 4.5
const DENSE_COST: float = 0.05
const INF_ACROSS: float = 100.0
const REACH_ASIDE: float = 0.4
const MOST_ASIDE: float = 0.75
const STAY_NEAR: float = 0.9
const STAY_FAR: float = 1.5
const WRONG_HALF: float = 100.0
const ROW_APART: float = 0.5
const DECK_EDGE: float = 0.2

class Field extends RefCounted:
	var origin := Vector3.ZERO
	var axis := Vector3.FORWARD
	var right := Vector3.RIGHT
	var front: float = 0.0
	var gap: float = 0.0
	var deck: Deck
	var by_player: bool = false
	var player_first: bool = false
	var dense: bool = false

	func _init(at: Vector3, towards: Vector3) -> void:
		origin = at
		axis = towards
		right = Vector3(-towards.z, 0.0, towards.x)

	func across(point: Vector3) -> float:
		return (point - origin).dot(right)

	func along(point: Vector3) -> float:
		return (point - origin).dot(axis)

	func at(x: float, y: float) -> Vector3:
		return origin + right * x + axis * y

	func middle() -> float:
		return front + gap * 0.5

	func depth(camp: Camp, y: float) -> float:
		return front - y if camp == Camp.OURS else y - front - gap

	func line(camp: Camp, away: float) -> float:
		return front - away if camp == Camp.OURS else front + gap + away

	func faces(camp: Camp, from: Vector3) -> Vector3:
		match camp:
			Camp.OURS:
				return axis
			Camp.THEIRS:
				return -axis
		return at(0.0, middle()) - from

class Deck extends RefCounted:
	var way := Vector3.FORWARD
	var side := Vector3.RIGHT
	var middle := Vector3.ZERO
	var low: float = 0.0
	var high: float = 0.0
	var spots: Array[Vector3] = []

class Slots extends RefCounted:
	var points: Array[Vector3] = []
	var across: PackedFloat64Array = PackedFloat64Array()
	var cost: PackedFloat64Array = PackedFloat64Array()
	var depth: PackedFloat64Array = PackedFloat64Array()
	var near: PackedFloat64Array = PackedFloat64Array()
	var near_foe: PackedFloat64Array = PackedFloat64Array()
	var taken: PackedByteArray = PackedByteArray()

	func add(point: Vector3, x: float, away: float, price: float) -> void:
		points.append(point)
		across.append(x)
		depth.append(away)
		cost.append(price)
		near.append(INF)
		near_foe.append(INF)
		taken.append(0)

	func fold(circle: Vector3, foe_room: float = 0.0) -> void:
		var foe: bool = foe_room > 0.0
		var own: float = (minf(circle.z, foe_room) if foe else circle.z) - 0.001
		for index: int in range(points.size()):
			var distance: float = Vector2(points[index].x - circle.x, points[index].z - circle.y).length()
			if distance < own:
				taken[index] = 1
			elif foe:
				near_foe[index] = minf(near_foe[index], distance)
			else:
				near[index] = minf(near[index], distance)

	func best(room: float, foe_room: float, want: float, weight: float, fits: Callable) -> int:
		var found: int = -1
		var least: float = INF
		for index: int in range(points.size()):
			if taken[index] != 0 or near[index] < room - 0.001 or near_foe[index] < foe_room - 0.001:
				continue
			var price: float = cost[index] + weight * absf(across[index] - want)
			if price < least - 0.0001 and (not fits.is_valid() or fits.call(points[index])):
				least = price
				found = index
		return found

class Stand extends RefCounted:
	var points: Dictionary[int, Vector3] = {}
	var camps: Dictionary[int, Camp] = {}
	var rooms: Dictionary[int, float] = {}
	var deepest: Dictionary[Camp, float] = {}
	var deepest_back: Dictionary[Camp, float] = {}
	var missing: Array[int] = []

	func put(unit: int, camp: Camp, point: Vector3, room: float) -> void:
		points[unit] = point
		camps[unit] = camp
		rooms[unit] = room

	func copy() -> Stand:
		var twin := Stand.new()
		twin.take(self)
		return twin

	func take(other: Stand) -> void:
		points = other.points.duplicate()
		camps = other.camps.duplicate()
		rooms = other.rooms.duplicate()
		deepest = other.deepest.duplicate()
		deepest_back = other.deepest_back.duplicate()
		missing = other.missing.duplicate()

class Muster extends RefCounted:
	var units: Array[int] = []
	var fixed: Dictionary[int, Vector3] = {}
	var foes: Dictionary[int, int] = {}
	var corpses: Array[Vector3] = []
	var line: RoomOccupantsLine

	func members(camp: Camp, first: bool) -> Array[int]:
		return units.filter(func(unit: int) -> bool: return line.camp_of(unit) == camp and line.stands_first(unit) == first)

	func of_camp(camp: Camp) -> Array[int]:
		return units.filter(func(unit: int) -> bool: return line.camp_of(unit) == camp)

static func fight_places(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3], relevelled: bool) -> bool:
	var muster: Muster = muster_of(occ, laid, taken)
	if muster.units.is_empty():
		occ.field = null
		occ._fight_held.clear()
		return true
	var deck: Deck = occ.deck_here()
	var spill: bool = not occ.crowd_strict or occ.crowd_level >= RoomOccupantsCrowd.TIGHT_LEVEL
	if deck != null and not spill and files_of(occ, deck) < LEAST_FILES and muster.units.size() > LEAST_FILES:
		return false
	var by_player: bool = occ.line.camps.has(RoomChars.PLAYER)
	var ways: Array[Vector3] = ways_by_player(occ, deck) if by_player else ways_apart(occ, muster, deck)
	var base: Vector3 = occ.viewer if by_player else ground_between(occ, muster)
	var best: Stand = null
	var on: Field = null
	var best_dense: bool = false
	var packings: Array[bool] = [false]
	if deck != null:
		var held_dense: bool = occ.field != null and occ.field.dense and not relevelled
		packings = [held_dense, not held_dense]
	var tries: int = 1
	if deck != null and by_player and spill:
		tries = 2
	elif deck == null and by_player:
		tries = MOST_SHIFTS + 1
	for turn: int in range(tries):
		for way: Vector3 in ways:
			var field: Field = field_by_player(occ, muster, deck, way, turn) if by_player else field_apart(occ, muster, deck, base, way)
			if spill and deck != null and occ.crowd_level == 4 and muster.units.size() == 7:
				print("DBG field turn %d way %s %s" % [turn, way, "none" if field == null else str(field.front) + " gap " + str(field.gap)])
			if field == null:
				continue
			for dense: bool in packings:
				field.dense = dense
				var stand: Stand = lay_lines(occ, muster, field, dense, null)
				if spill and deck != null and occ.crowd_level == 4 and muster.units.size() == 7:
					var said: Array = []
					for unit: int in stand.points:
						said.append([unit, stand.camps[unit], muster.line.stands_first(unit), snappedf(field.along(stand.points[unit]), 0.01)])
					print("DBG laid dense %s %s missing %s" % [dense, said, stand.missing])
				if stand.missing.is_empty():
					if not relevelled and not occ._fight_held.is_empty():
						var kept: Stand = lay_lines(occ, muster, field, dense, stand)
						stand = kept if kept.missing.is_empty() else stand
					take_stand(occ, muster, field, stand, taken)
					return true
				if best == null or stand.missing.size() < best.missing.size():
					best = stand
					on = field
					best_dense = dense
	if not spill:
		return false
	if best == null:
		on = Field.new(base, ways[0])
		on.by_player = by_player
		on.gap = RoomOccupants.PAIR_GAP * occ.unit()
		on.deck = deck
		best = lay_lines(occ, muster, on, true, null)
	on.dense = best_dense
	squeeze_in(occ, muster, on, best)
	if occ.crowd_level == 4 and muster.units.size() == 7:
		print("DBG squeezed front %.2f still missing %s" % [on.front, best.missing])
	take_stand(occ, muster, on, best, taken)
	return best.missing.is_empty()

static func muster_of(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> Muster:
	var muster := Muster.new()
	muster.line = occ.line
	muster.corpses = taken.duplicate()
	for id: int in laid:
		if occ.line.camp_of(id) != Camp.NONE:
			muster.units.append(id)
	for unit: int in occ.line.camps:
		if unit != RoomChars.PLAYER and not muster.units.has(unit) and occ.views.has(unit) and not occ.is_dead(unit):
			muster.fixed[unit] = fighter_point(occ, unit)
	for unit: int in muster.units + muster.fixed.keys():
		var foe: int = unit_foe(occ, unit)
		if foe != -1:
			muster.foes[unit] = foe
	if occ.line.player_foe != -1:
		muster.foes[RoomChars.PLAYER] = occ.line.player_foe
	return muster

static func player_reach(occ: RoomOccupants, unit: int) -> float:
	var mounted: bool = unit >= 0 and occ.views.has(unit) and fighting_rider(occ, unit) >= 0
	if occ.own_mount_view() != null:
		return EntityView.SADDLES_APART if mounted else SADDLE_ROW
	return EntityView.SADDLE_REACH if mounted else FULL_REACH

static func ways_by_player(occ: RoomOccupants, deck: Deck) -> Array[Vector3]:
	var ahead: Vector3 = fight_axis(occ)
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	var ways: Array[Vector3] = [ahead, right, -right, -ahead]
	if deck != null:
		var way: Vector3 = deck.way if deck.way.dot(ahead + right * 0.01) >= 0.0 else -deck.way
		ways = [way, -way]
	return held_way_first(occ, ways, true)

static func ways_apart(occ: RoomOccupants, muster: Muster, deck: Deck) -> Array[Vector3]:
	var right := Vector3(-occ.look.z, 0.0, occ.look.x)
	var ways: Array[Vector3] = [right, -right, occ.look, -occ.look]
	if deck != null:
		var way: Vector3 = deck.way if deck.way.dot(right + occ.look * 0.5) >= 0.0 else -deck.way
		ways = [way, -way]
	var keeper: int = first_fixed(occ, muster)
	if keeper >= 0 and occ.line.camp_of(keeper) == Camp.THEIRS:
		var first: Vector3 = ways[0]
		ways[0] = ways[1]
		ways[1] = first
	return held_way_first(occ, ways, false)

static func held_way_first(occ: RoomOccupants, ways: Array[Vector3], by_player: bool) -> Array[Vector3]:
	if occ.field == null or occ.field.by_player != by_player:
		return ways
	for index: int in range(1, ways.size()):
		if ways[index].is_equal_approx(occ.field.axis):
			ways.push_front(ways.pop_at(index))
			break
	return ways

static func first_fixed(occ: RoomOccupants, muster: Muster) -> int:
	for unit: int in muster.fixed:
		if occ.line.stands_first(unit):
			return unit
	return -1

static func field_by_player(occ: RoomOccupants, muster: Muster, deck: Deck, way: Vector3, turn: int) -> Field:
	var s: float = occ.unit()
	var field := Field.new(occ.viewer, way)
	field.by_player = true
	var hit: bool = occ.line.stands_first(RoomChars.PLAYER)
	field.player_first = hit and (deck == null or turn == 0)
	field.deck = deck
	field.gap = RoomOccupants.PAIR_GAP * s
	if field.player_first:
		field.gap = player_reach(occ, -1) * s
	elif not hit:
		var ranks: int = ceili(float(muster.members(Camp.OURS, true).size()) / (2.0 * FRONT_HALF / FILE_PITCH + 1.0))
		field.front = LINE_GAP * s + float(maxi(0, ranks - 1)) * RANK_PITCH * occ.spacing()
	if deck == null:
		field.front += float(turn) * FILE_PITCH * occ.spacing()
		return field
	keep_front(occ, field)
	var least: float = -INF
	if turn == 0 and not hit:
		var ranks: int = ceili(float(muster.members(Camp.OURS, true).size()) / float(files_of(occ, deck)))
		least = occ.person_room() + (float(ranks) - 0.5) * occ.spacing()
	if not fit_on_deck(occ, muster, field, least):
		return null
	if field.front < FOE_ROOM * occ.spacing() - field.gap or (field.player_first and field.front > 0.001):
		return null
	return field

static func field_apart(occ: RoomOccupants, muster: Muster, deck: Deck, base: Vector3, way: Vector3) -> Field:
	var gap: float = RoomOccupants.PAIR_GAP * occ.unit()
	var keeper: int = first_fixed(occ, muster)
	var origin: Vector3 = base
	if keeper >= 0:
		origin = muster.fixed[keeper] + way * gap * (0.5 if occ.line.camp_of(keeper) == Camp.OURS else -0.5)
	elif deck != null:
		origin = deck.middle + deck.way * (base - deck.middle).dot(deck.way) + deck.side * (deck.low + deck.high) * 0.5
	else:
		origin = duel_ground(occ, muster, base, way * gap * 0.5)
		if not origin.is_finite():
			return null
	var field := Field.new(origin, way)
	field.gap = gap
	field.front = -gap * 0.5
	field.deck = deck
	if deck == null:
		return field
	keep_front(occ, field)
	return field if fit_on_deck(occ, muster, field, -INF) else null

static func files_of(occ: RoomOccupants, deck: Deck) -> int:
	return floori((deck.high - deck.low) / occ.spacing() + 0.001) + 1

static func keep_front(occ: RoomOccupants, field: Field) -> void:
	var held: Field = occ.field
	if held != null and held.by_player == field.by_player and held.player_first == field.player_first \
			and held.axis.is_equal_approx(field.axis) and held.origin.is_equal_approx(field.origin):
		field.front = held.front

static func ground_between(occ: RoomOccupants, muster: Muster) -> Vector3:
	if occ.field != null and not occ.field.by_player:
		return occ.field.origin
	var sum := Vector3.ZERO
	var count: int = 0
	for unit: int in muster.units:
		var stood: Vector3 = occ._spot_of.get(unit, Vector3(NAN, NAN, NAN))
		if occ.line.stands_first(unit) and stood.is_finite():
			sum += stood
			count += 1
	var ahead: Vector3 = occ.viewer + (occ.look if occ.eyes else occ.viewer_facing) * DUEL_AHEAD * occ.unit()
	if count == 0:
		return occ.inside(ahead)
	return occ.inside((sum / float(count)).lerp(ahead, clampf(float(muster.units.size() - 2) / 8.0, 0.0, 1.0)))

static func duel_ground(occ: RoomOccupants, muster: Muster, near: Vector3, half: Vector3) -> Vector3:
	var room: float = occ.person_room()
	for in_view: bool in [true, false]:
		var fits: Callable = func(at: Vector3) -> bool:
			for point: Vector3 in [at - half, at + half]:
				if not RoomOccupants.room_free(point, muster.corpses, room) or RoomOccupants.flat_distance(point, occ.viewer) < room \
						or (in_view and not RoomOccupantsFloor.seen(occ, point)) or not occ.legal(point):
					return false
			return true
		var flat := Vector3(near.x, occ.viewer.y, near.z)
		if fits.call(flat):
			return flat
		var found: Vector3 = RoomOccupantsFloor.nearest_fitting(occ.legal_places(), flat, fits)
		if found.is_finite():
			return found
	return Vector3(NAN, NAN, NAN)

static func fit_on_deck(occ: RoomOccupants, muster: Muster, field: Field, from: float) -> bool:
	var least: float = maxf(from, edge_needed(occ, muster, field, Camp.OURS))
	var most: float = edge_needed(occ, muster, field, Camp.THEIRS) - field.gap
	if is_nan(least) or is_nan(most) or least > most + 0.001:
		return false
	if occ.crowd_level == 4 and muster.units.size() == 7:
		print("DBG edges %.2f %.2f" % [least, most])
	field.front = maxf(least, minf(most, field.front))
	return true

static func edge_needed(occ: RoomOccupants, muster: Muster, field: Field, camp: Camp) -> float:
	var towards: float = 1.0 if camp == Camp.OURS else -1.0
	var slots := Slots.new()
	for spot: Vector3 in field.deck.spots:
		var along: float = field.along(spot) * towards
		slots.add(spot, field.across(spot), along, along)
	for circle: Vector3 in muster.corpses:
		slots.fold(circle)
	slots.fold(player_circle(occ))
	var edge: float = -INF
	if camp == Camp.THEIRS:
		edge = packed(occ, field, slots, Camp.THIRD, muster, edge)
		for index: int in range(slots.points.size()):
			if slots.depth[index] < edge + LINE_GAP * occ.spacing():
				slots.taken[index] = 1
	var led: bool = (camp == Camp.OURS and field.player_first) or not muster.members(camp, true).is_empty()
	var behind: float = occ.spacing() if led and not muster.members(camp, false).is_empty() else 0.0
	return (packed(occ, field, slots, camp, muster, edge) + behind) * towards

static func packed(occ: RoomOccupants, field: Field, slots: Slots, camp: Camp, muster: Muster, from: float) -> float:
	var edge: float = from
	for unit: int in muster.of_camp(camp):
		var room: float = occ.fight_rooms[unit]
		var index: int = slots.best(room, 0.0, -INF_ACROSS, DENSE_COST, footing(occ, field, camp, unit))
		if index < 0:
			return NAN
		edge = maxf(edge, slots.depth[index])
		slots.fold(circle_of(slots.points[index], room))
	return edge

static func circle_of(point: Vector3, room: float) -> Vector3:
	return Vector3(point.x, point.z, room)

static func player_circle(occ: RoomOccupants) -> Vector3:
	return circle_of(occ.viewer, occ.mount_room() if occ.own_mount_view() != null else occ.person_room())

static func lay_lines(occ: RoomOccupants, muster: Muster, field: Field, dense: bool, ideal: Stand) -> Stand:
	var stand := Stand.new()
	for unit: int in muster.fixed:
		stand.put(unit, occ.line.camp_of(unit), muster.fixed[unit], occ.person_room())
	for first: bool in [true, false]:
		for camp: Camp in [Camp.OURS, Camp.THEIRS]:
			var people: Array[int] = muster.members(camp, first)
			if not people.is_empty():
				place_line(occ, muster, field, stand, camp, people, first, dense, ideal)
	if not muster.of_camp(Camp.THIRD).is_empty():
		place_flank(occ, muster, field, stand, dense, ideal)
	return stand

static func place_line(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, camp: Camp, people: Array[int], first: bool,
		dense: bool, ideal: Stand) -> void:
	var base: float = 0.0
	if not first:
		base = stand.deepest.get(camp, 0.0) + (occ.spacing() if dense else LINE_GAP * occ.spacing())
	var slots: Slots
	if field.deck != null:
		slots = deck_slots(field, camp, base)
	else:
		slots = ranks_of(occ, field, camp, base, people.size(), first)
	place_all(occ, muster, field, stand, camp, people, first, dense, ideal, slots, base)

static func place_all(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, camp: Camp, people: Array[int], first: bool,
		dense: bool, ideal: Stand, slots: Slots, base: float) -> void:
	var foe_room: float = FOE_ROOM * occ.spacing()
	for circle: Vector3 in muster.corpses:
		slots.fold(circle)
	slots.fold(player_circle(occ), foe_room if camp != Camp.OURS else 0.0)
	for unit: int in stand.points:
		slots.fold(circle_of(stand.points[unit], stand.rooms[unit]), foe_room if stand.camps[unit] != camp else 0.0)
	var in_rows: bool = dense or (field.deck != null and people.size() > 1)
	var waiting: Array[int] = []
	for unit: int in people:
		var held: RoomOccupants.FightPlace = occ._fight_held.get(unit) if ideal != null else null
		if held != null and held.camp == camp and held.first == first and keeps(occ, muster, field, stand, unit, held, ideal, base):
			stand_at(occ, stand, slots, unit, camp, held.point, first, base if camp == Camp.THIRD else field.depth(camp, field.along(held.point)))
		elif muster.foes.get(unit, -1) == RoomChars.PLAYER or muster.foes.get(RoomChars.PLAYER, -1) == unit:
			waiting.push_front(unit)
		else:
			waiting.append(unit)
	for unit: int in waiting:
		var room: float = occ.fight_rooms[unit]
		var partner: Vector3 = partner_point(occ, muster, field, stand, unit)
		var want: float = 0.0
		if in_rows:
			want = -INF_ACROSS
		elif first and partner.is_finite():
			want = field.across(partner)
		var index: int = slots.best(room, minf(room, foe_room), want, DENSE_COST if in_rows else ACROSS_COST, footing(occ, field, camp, unit))
		if index < 0:
			stand.missing.append(unit)
			continue
		var point: Vector3 = slots.points[index]
		if first and camp != Camp.THIRD and partner.is_finite() and slots.depth[index] < 0.6 * occ.spacing():
			point = in_reach(occ, muster, field, stand, unit, camp, point, partner)
		stand_at(occ, stand, slots, unit, camp, point, first, slots.depth[index])

static func footing(occ: RoomOccupants, field: Field, camp: Camp, unit: int) -> Callable:
	if fighting_rider(occ, unit) < 0:
		return Callable()
	return func(at: Vector3) -> bool: return body_stands(occ, unit, at + field.faces(camp, at), at)

static func stand_at(occ: RoomOccupants, stand: Stand, slots: Slots, unit: int, camp: Camp, point: Vector3, first: bool, depth: float) -> void:
	var room: float = occ.fight_rooms[unit]
	stand.put(unit, camp, point, room)
	slots.fold(circle_of(point, room))
	if first:
		stand.deepest[camp] = maxf(stand.deepest.get(camp, 0.0), depth)
	else:
		stand.deepest_back[camp] = maxf(stand.deepest_back.get(camp, 0.0), depth)

static func keeps(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, unit: int, held: RoomOccupants.FightPlace, ideal: Stand,
		base: float) -> bool:
	var s: float = occ.unit()
	if not occ.legal(held.point) or not free_at(occ, stand, unit, held.camp, held.point) or not body_stands(occ, unit, held.point + field.faces(held.camp, held.point), held.point):
		return false
	if held.camp == Camp.THIRD:
		return true
	var depth: float = field.depth(held.camp, field.along(held.point))
	var least: float = -FULL_REACH + RoomOccupants.PAIR_GAP - 0.1 if held.first else base / s - 0.1
	var most: float = (ideal.deepest if held.first else ideal.deepest_back).get(held.camp, 0.0) / s + (1.0 if held.first else 2.0) * RANK_PITCH + 0.1
	if depth < least * s or depth > most * s:
		return false
	var partner: Vector3 = partner_point(occ, muster, field, stand, unit)
	if not held.first or not partner.is_finite() or depth >= 0.6 * occ.spacing():
		return true
	var apart: float = RoomOccupants.flat_distance(held.point, partner) / reach_to(occ, muster, field, unit, partner)
	if apart > STAY_NEAR and apart < STAY_FAR:
		return true
	return RoomOccupants.flat_distance(in_reach(occ, muster, field, stand, unit, held.camp, held.point, partner), held.point) < 0.1 * s

static func partner_point(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, unit: int) -> Vector3:
	var other: int = partner_of(muster, field, stand, unit)
	if other == RoomChars.PLAYER:
		return occ.viewer
	return stand.points.get(other, Vector3(NAN, NAN, NAN))

static func partner_of(muster: Muster, field: Field, stand: Stand, unit: int) -> int:
	var foe: int = muster.foes.get(unit, -1)
	if field.player_first and (foe == RoomChars.PLAYER or muster.foes.get(RoomChars.PLAYER, -1) == unit):
		return RoomChars.PLAYER
	if stand.points.has(foe) and muster.line.stands_first(foe):
		return foe
	for other: int in stand.points:
		if muster.foes.get(other, -1) == unit and muster.line.stands_first(other):
			return other
	return -1

static func reach_to(occ: RoomOccupants, muster: Muster, field: Field, unit: int, partner: Vector3) -> float:
	if field.player_first and partner == occ.viewer:
		return player_reach(occ, unit) * occ.unit()
	return fight_gap(occ, unit, muster.foes.get(unit, -1)) * occ.unit()

static func in_reach(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, unit: int, camp: Camp, point: Vector3, partner: Vector3) -> Vector3:
	var reach: float = reach_to(occ, muster, field, unit, partner)
	var aside: float = field.across(point) - field.across(partner)
	aside = 0.0 if absf(aside) <= REACH_ASIDE * occ.unit() else clampf(aside, -MOST_ASIDE * reach, MOST_ASIDE * reach)
	var at: Vector3 = partner + field.right * aside + field.axis * sqrt(reach * reach - aside * aside) * (1.0 if camp == Camp.THEIRS else -1.0)
	at.y = point.y
	if occ.legal(at) and free_at(occ, stand, unit, camp, at) and body_stands(occ, unit, partner, at):
		return at
	return point

static func free_at(occ: RoomOccupants, stand: Stand, unit: int, camp: Camp, at: Vector3) -> bool:
	var room: float = occ.fight_rooms[unit]
	var by_foe: float = FOE_ROOM * occ.spacing()
	var own: Vector3 = player_circle(occ)
	var off: float = maxf(room, own.z)
	if RoomOccupants.flat_distance(at, occ.viewer) < (off if camp == Camp.OURS else minf(off, by_foe)) - 0.001:
		return false
	for other: int in stand.points:
		off = maxf(room, stand.rooms[other])
		if RoomOccupants.flat_distance(at, stand.points[other]) < (off if stand.camps[other] == camp else minf(off, by_foe)) - 0.001:
			return false
	return true

static func deck_slots(field: Field, camp: Camp, base: float) -> Slots:
	var slots := Slots.new()
	for spot: Vector3 in field.deck.spots:
		var depth: float = field.depth(camp, field.along(spot))
		if depth >= base - 0.001:
			slots.add(spot, field.across(spot), depth, depth)
	return slots

static func ranks_of(occ: RoomOccupants, field: Field, camp: Camp, base: float, count: int, first: bool) -> Slots:
	var slots := Slots.new()
	var file: float = FILE_PITCH * occ.spacing()
	var half: float = (FRONT_HALF if first else BACK_HALF) * occ.unit()
	var in_view: int = 0
	var staggered: int = 0 if first or (camp == Camp.OURS and field.by_player and not field.player_first) else 1
	for rank: int in range(MOST_RANKS):
		var depth: float = base + float(rank) * RANK_PITCH * occ.spacing()
		var offset: float = file * 0.5 * float((rank + staggered) % 2)
		var most: int = floori((half - offset) / file + 0.001)
		for index: int in range(-most - (1 if offset > 0.0 else 0), most + 1):
			var x: float = float(index) * file + offset
			in_view += 1 if add_slot(occ, field, slots, field.at(x, field.line(camp, depth)), x, depth) else 0
		if in_view >= count * 2 + 6:
			break
	return slots

static func add_slot(occ: RoomOccupants, field: Field, slots: Slots, point: Vector3, across: float, depth: float) -> bool:
	if not occ.legal(point):
		return false
	var in_view: bool = RoomOccupantsFloor.in_sight(occ, point) if field.by_player else RoomOccupantsFloor.seen(occ, point)
	slots.add(point, across, depth, depth + (0.0 if in_view else UNSEEN_COST * occ.unit()))
	return in_view

static func place_flank(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, dense: bool, ideal: Stand) -> void:
	var ways: Array[float] = [1.0, -1.0]
	for unit: int in muster.of_camp(Camp.THIRD):
		var held: RoomOccupants.FightPlace = occ._fight_held.get(unit)
		if held != null and held.camp == Camp.THIRD and field.across(held.point) < 0.0:
			ways = [-1.0, 1.0]
			break
	var best: Stand = null
	for way: float in ([1.0] if field.deck != null else ways):
		var tried: Stand = stand.copy()
		for first: bool in [true, false]:
			var people: Array[int] = muster.members(Camp.THIRD, first)
			if people.is_empty():
				continue
			var slots: Slots = flank_slots(occ, field, stand, way, people.size(), 0.0 if first else (tried.deepest.get(Camp.THIRD, 0.0) + LINE_GAP * occ.spacing()))
			place_all(occ, muster, field, tried, Camp.THIRD, people, first, dense, ideal, slots, 0.0)
		if best == null or tried.missing.size() < best.missing.size():
			best = tried
		if best.missing.size() == stand.missing.size():
			break
	stand.take(best)

static func flank_slots(occ: RoomOccupants, field: Field, stand: Stand, way: float, count: int, base: float) -> Slots:
	var slots := Slots.new()
	var edge: float = 0.0
	if field.deck != null:
		edge = field.front + field.gap
		for unit: int in stand.points:
			edge = maxf(edge, field.along(stand.points[unit]))
		edge += LINE_GAP * occ.spacing() + base
		for spot: Vector3 in field.deck.spots:
			var depth: float = field.along(spot) - edge
			if depth >= -0.001:
				slots.add(spot, field.across(spot), depth + base, depth)
		return slots
	for unit: int in stand.points:
		edge = maxf(edge, field.across(stand.points[unit]) * way)
	var file: float = FILE_PITCH * occ.spacing()
	var most: int = floori(FLANK_HALF * occ.unit() / file)
	var in_view: int = 0
	for rank: int in range(MOST_RANKS):
		var depth: float = base + float(rank) * RANK_PITCH * occ.spacing()
		for index: int in range(-most, most + 1):
			var aside: float = (float(index) + 0.5 * float(rank % 2)) * file
			in_view += 1 if add_slot(occ, field, slots, field.at(way * (edge + FLANK_GAP * occ.unit() + depth), field.middle() + aside), aside, depth) else 0
		if in_view >= count * 2 + 6:
			break
	return slots

static func squeeze_in(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand) -> void:
	var places: Array[Vector3] = field.deck.spots if field.deck != null else occ.legal_places()
	var left: Array[int] = []
	for unit: int in stand.missing:
		var camp: Camp = muster.line.camp_of(unit)
		var best := Vector3(NAN, NAN, NAN)
		var least: float = INF
		var row: float = 0.0 if muster.line.stands_first(unit) else stand.deepest.get(camp, 0.0) + ROW_APART * occ.spacing()
		for place: Vector3 in places:
			var depth: float = field.depth(camp, field.along(place))
			var astray: bool = camp != Camp.THIRD and depth < row - 0.001
			if astray and occ.crowd_strict:
				continue
			var price: float = absf(depth) + (WRONG_HALF if astray else 0.0)
			if price < least and free_at(occ, stand, unit, camp, place) and body_stands(occ, unit, place + field.faces(camp, place), place):
				least = price
				best = place
		if best.is_finite():
			stand.put(unit, camp, best, occ.fight_rooms[unit])
		else:
			left.append(unit)
	stand.missing = left

static func take_stand(occ: RoomOccupants, muster: Muster, field: Field, stand: Stand, taken: Array[Vector3]) -> void:
	occ.field = field
	occ._fight_held.clear()
	for unit: int in stand.points:
		if muster.fixed.has(unit):
			continue
		var point: Vector3 = stand.points[unit]
		var camp: Camp = stand.camps[unit]
		var foe: int = muster.foes.get(unit, -1)
		var other: Vector3 = occ.viewer if foe == RoomChars.PLAYER else stand.points.get(foe, point + field.faces(camp, point))
		if not body_stands(occ, unit, other, point):
			other = point + field.faces(camp, point)
		var held := RoomOccupants.FightPlace.new()
		held.point = point
		held.camp = camp
		held.first = occ.line.stands_first(unit)
		occ._fight_held[unit] = held
		occ._fight_point[unit] = point
		occ._fight_at[unit] = stance_place(occ, unit, point, other)
		taken.append(circle_of(point, stand.rooms[unit]))
	if field.by_player and occ.own_mount_view() != null and occ.is_inside_tree() and occ.player.is_inside_tree():
		occ.player.saddle.face_foe(occ.to_global(occ.viewer + field.axis * SADDLE_ROW * occ.unit()))

static func deck_of(occ: RoomOccupants) -> Deck:
	var s: float = occ.unit()
	var inner: Rect2 = RoomOccupantsFloor.floor_inner(occ)
	var middle := Vector3(inner.get_center().x, occ.viewer.y, inner.get_center().y)
	var deck := Deck.new()
	var half: float = 0.0
	if is_narrow(minf(inner.size.x, inner.size.y), maxf(inner.size.x, inner.size.y), s):
		var along: Vector3 = Vector3.BACK if inner.size.y >= inner.size.x else Vector3.RIGHT
		deck.middle = RoomOccupantsFloor.from_floor(occ, middle)
		deck.way = (RoomOccupantsFloor.from_floor(occ, middle + along) - deck.middle).normalized()
		deck.high = minf(inner.size.x, inner.size.y) * 0.5
		deck.low = -deck.high
		half = maxf(inner.size.x, inner.size.y) * 0.5
	else:
		var area: ActiveArea = RoomOccupantsFloor.area_of(occ)
		if area == null or area.zone.is_empty():
			return null
		half = measure_deck(occ, deck, s)
		if half <= 0.0:
			return null
	deck.side = Vector3(-deck.way.z, 0.0, deck.way.x)
	fill_deck(occ, deck, half)
	return deck if not deck.spots.is_empty() else null

static func is_narrow(width: float, length: float, s: float) -> bool:
	return width <= NARROW_WIDTH * s and length >= 2.0 * width + 2.0 * s

static func measure_deck(occ: RoomOccupants, deck: Deck, s: float) -> float:
	var places: Array[Vector3] = occ.legal_places()
	if places.is_empty():
		return 0.0
	var sum := Vector3.ZERO
	for place: Vector3 in places:
		sum += place
	deck.middle = sum / float(places.size())
	var xx: float = 0.0
	var zz: float = 0.0
	var xz: float = 0.0
	for place: Vector3 in places:
		var off: Vector3 = place - deck.middle
		xx += off.x * off.x
		zz += off.z * off.z
		xz += off.x * off.z
	var angle: float = 0.5 * atan2(2.0 * xz, xx - zz)
	deck.way = Vector3(cos(angle), 0.0, sin(angle))
	var side := Vector3(-deck.way.z, 0.0, deck.way.x)
	var half: float = 0.0
	for place: Vector3 in places:
		var off: Vector3 = place - deck.middle
		half = maxf(half, absf(off.dot(deck.way)))
		deck.low = minf(deck.low, off.dot(side))
		deck.high = maxf(deck.high, off.dot(side))
	if not is_narrow(deck.high - deck.low, half * 2.0, s):
		return 0.0
	deck.low -= DECK_EDGE * s
	deck.high += DECK_EDGE * s
	return half + DECK_EDGE * s

static func fill_deck(occ: RoomOccupants, deck: Deck, half: float) -> void:
	var step: float = 0.5 * occ.spacing()
	var files: int = 2 * floori((deck.high - deck.low) / occ.spacing() + 0.001)
	var ranks: int = floori(2.0 * half / step + 0.001)
	for rank: int in range(ranks + 1):
		for file: int in range(files + 1):
			var across: float = lerpf(deck.low, deck.high, float(file) / float(files)) if files > 0 else (deck.low + deck.high) * 0.5
			var at: Vector3 = deck.middle + deck.way * (float(rank) - float(ranks) * 0.5) * step + deck.side * across
			if occ.legal(at):
				deck.spots.append(at)

static func body_stands(occ: RoomOccupants, id: int, base: Vector3, at: Vector3) -> bool:
	var stood: Vector3 = stance_place(occ, id, at, base)
	return stood.is_equal_approx(at) or RoomOccupantsFloor.clear_floor(occ, stood)

static func rider_of(occ: RoomOccupants, id: int) -> int:
	var view: EntityView = occ.views.get(id)
	if view == null:
		return -1
	for other: int in occ.views:
		if other != id and occ.views[other].saddle.mount == view:
			return other
	return -1

static func fighting_rider(occ: RoomOccupants, id: int) -> int:
	var rider: int = rider_of(occ, id)
	return rider if rider >= 0 and engaged_foe(occ, rider) != -1 and not occ._dead.has(rider) else -1

static func unit_of(occ: RoomOccupants, id: int) -> int:
	var view: EntityView = occ.views.get(id)
	if view == null:
		return id
	if view == occ.own_mount_view():
		return RoomChars.PLAYER
	if view.saddle.mount != null:
		var mount: int = occ.id_of(view.saddle.mount)
		return mount if mount >= 0 else id
	return id

static func unit_foe(occ: RoomOccupants, id: int) -> int:
	var foe: int = engaged_foe(occ, id)
	if foe == -1:
		var rider: int = rider_of(occ, id)
		if rider >= 0 and not occ._dead.has(rider):
			foe = engaged_foe(occ, rider)
	if foe < 0:
		return foe
	if occ.views[foe] == occ.own_mount_view():
		return RoomChars.PLAYER
	var unit: int = unit_of(occ, foe)
	return unit if unit != id else -1

static func fight_gap(occ: RoomOccupants, id: int, foe: int) -> float:
	var riders: int = (1 if fighting_rider(occ, id) >= 0 else 0) + (1 if foe >= 0 and fighting_rider(occ, foe) >= 0 else 0)
	return [RoomOccupants.PAIR_GAP, EntityView.SADDLE_REACH, EntityView.SADDLES_APART][riders]

static func fighter_point(occ: RoomOccupants, id: int) -> Vector3:
	var at: Vector3 = occ.stand_point(id, occ.mob_of(id))
	if fighting_rider(occ, id) >= 0:
		var mount: EntityView = occ.views[id]
		at += Basis(Vector3.UP, mount.rotation.y) * mount.saddle.saddle_offset() * occ.unit()
	return at

static func stance_place(occ: RoomOccupants, id: int, point: Vector3, other: Vector3) -> Vector3:
	if fighting_rider(occ, id) < 0:
		return point
	var heading: Vector3 = BodySaddle.mount_heading(other - point)
	if heading.length() < 0.01:
		return point
	return point - Basis(Vector3.UP, atan2(heading.x, heading.z)) * occ.views[id].saddle.saddle_offset() * occ.unit()

static func fight_axis(occ: RoomOccupants) -> Vector3:
	if occ.eyes:
		return occ.look
	var blend: Vector3 = occ.viewer_facing + occ.look * 1.5
	blend.y = 0.0
	return blend.normalized() if blend.length() > 0.3 else occ.look

static func engaged_foe(occ: RoomOccupants, id: int) -> int:
	var foe: int = occ.foe_of(id)
	if foe == -1:
		foe = int(occ._hint_foe.get(id, -1))
	if foe == RoomChars.PLAYER:
		return foe
	if foe < 0 or foe == id or not occ.views.has(foe) or occ._dead.has(foe):
		return -1
	return foe

static func hint_engaged(occ: RoomOccupants, id: int, foe: int) -> void:
	if not occ.views.has(id) or occ._dead.has(id) or foe == id or occ.foe_of(id) != -1 \
			or (occ._hint_foe.has(id) and occ._hint_foe[id] == foe):
		return
	occ._hint_foe[id] = foe
	occ.relayout(true)

static func clear_engaged(occ: RoomOccupants, id: int) -> void:
	if occ._hint_foe.erase(id):
		occ.relayout(true)

static func rooms_of(occ: RoomOccupants, ids: Array[int]) -> Dictionary[int, float]:
	var carrying: Dictionary[EntityView, bool] = {}
	for id: int in occ.views:
		if occ.views[id].saddle.mount != null:
			carrying[occ.views[id].saddle.mount] = true
	var rooms: Dictionary[int, float] = {}
	for id: int in ids:
		rooms[id] = occ.mount_room() if carrying.has(occ.views[id]) else occ.person_room()
	return rooms
