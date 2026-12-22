class_name RoomOccupantsFight
extends RefCounted

# Who stands by whom when there is a fight: the pairs, a rider with its mount, and the places a fighter takes beside
# its foe. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is handed.

const BODY_APART: float = 0.6
const ELBOW_SHARE: float = 0.9
const HALF_TURN_STEPS: int = 24
const PAIR_TURNS: int = 3

static func fight_places(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> void:
	occ.clear_fight()
	occ.fight_rooms = rooms_of(occ, laid)
	var s: float = occ.room_scale
	var right := Vector3(-occ.look.z, 0.0, occ.look.x)
	var on_floor_ids: Dictionary = {}
	for id: int in laid:
		on_floor_ids[id] = true
	stand_round_player(occ, laid, taken)
	var pairs: Dictionary = {}
	var points: Dictionary[int, Vector3] = occ.fight_points()
	for id: int in laid:
		if points.has(id):
			continue
		var foe: int = unit_foe(occ, id)
		if foe < 0:
			continue
		var gap: float = fight_gap(occ, id, foe)
		if on_floor_ids.has(foe) and not points.has(foe):
			var key: String = "%d:%d" % [mini(id, foe), maxi(id, foe)]
			pairs[key] = true
			var left_one: int = id
			var right_one: int = foe
			if fighting_rider(occ, id) >= 0 and fighting_rider(occ, foe) < 0:
				left_one = foe
				right_one = id
			if not occ._pair_centre.has(key):
				occ.forget_held_fight(left_one)
				occ.forget_held_fight(right_one)
			var half: Vector3 = right * gap * 0.5 * s
			var room: float = (gap * 0.5 + maxf(room_for(occ, id), room_for(occ, foe)) / s) * s
			var fits: Callable = func(at: Vector3) -> bool: return pair_out_of_wells(occ, left_one, right_one, at, half)
			var centre: Vector3 = occ._pair_centre.get(key, Vector3(NAN, NAN, NAN))
			if is_nan(centre.x) or not RoomOccupantsFloor.on_floor(occ, centre) or not RoomOccupants.room_free(centre, taken, room) or not fits.call(centre):
				var near: Vector3 = (Vector3(occ._spot_of.get(id, occ.stand_point(id, occ.mob_of(id)))) +
					Vector3(occ._spot_of.get(foe, occ.stand_point(foe, occ.mob_of(foe))))) * 0.5
				centre = RoomOccupantsFloor.nearest_free(occ, near, taken, room, 0, 0.0, fits)
				if is_nan(centre.x):
					occ._pair_centre[key] = occ.inside(near)
					stand_pair_apart(occ, left_one, right_one, occ.inside(near), half, gap, taken)
					continue
			occ._pair_centre[key] = centre
			var on_left: Vector3 = occ.inside(centre - half)
			var on_right: Vector3 = occ.inside(centre + half)
			occ.stand_fighter(left_one, right_one, on_right, on_left, stance_place(occ, left_one, on_left, on_right), false)
			occ.stand_fighter(right_one, left_one, on_left, on_right, stance_place(occ, right_one, on_right, on_left), false)
			taken.append(Vector3(centre.x, centre.z, room))
			continue
		var base: Vector3 = points.get(foe, fighter_point(occ, foe))
		var wanted: Vector3 = beside(occ, base, taken, room_for(occ, id), gap)
		claim(occ, id, foe, base, wanted, stand_by(occ, id, foe, base, wanted, gap), taken)
	for key: String in occ._pair_centre.keys():
		if not pairs.has(key):
			occ._pair_centre.erase(key)
	occ.forget_ended_fights()

static func stand_round_player(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> void:
	var s: float = occ.room_scale
	var axis: Vector3 = fight_axis(occ)
	var axis_right := Vector3(-axis.z, 0.0, axis.x)
	var on_player: Array[int] = []
	for id: int in laid:
		if unit_foe(occ, id) == RoomChars.PLAYER:
			on_player.append(id)
	var wanted: Dictionary[int, Vector3] = {}
	var reach_of: Dictionary[int, float] = {}
	var saddled: bool = occ.own_mount_view() != null
	var first: int = 0
	var row: int = 0
	while first < on_player.size():
		var shape: Vector3 = RoomOccupants.MELEE_ROWS[mini(row, RoomOccupants.MELEE_ROWS.size() - 1)]
		var reach: float = shape.x + maxf(0.0, float(row - RoomOccupants.MELEE_ROWS.size() + 1)) * 1.0
		if saddled:
			reach -= RoomOccupants.MELEE_ROWS[0].x - RoomOccupants.SADDLE_ROW
		var count: int = 0
		var places: float = 0.0
		while first + count < on_player.size():
			var wide: float = 2.0 if fighting_rider(occ, on_player[first + count]) >= 0 else 1.0
			if count > 0 and places + wide > shape.y:
				break
			places += wide
			count += 1
		var cursor: float = -places * 0.5
		for index: int in range(count):
			var id: int = on_player[first + index]
			var mounted: bool = fighting_rider(occ, id) >= 0
			var wide: float = 2.0 if mounted else 1.0
			var angle: float = (cursor + (wide - 1.0) * 0.5 + 0.5) * shape.z
			cursor += wide
			var away: float = reach
			if mounted and row == 0:
				away = EntityView.SADDLES_APART if saddled else EntityView.SADDLE_REACH
			wanted[id] = occ.inside(occ.viewer + (axis * cos(angle) + axis_right * sin(angle)) * away * s)
			reach_of[id] = away
		first += count
		row += 1
	var held_ones: Array[int] = []
	var not_held: Array[int] = []
	for id: int in on_player:
		var held: Vector3 = held_place(occ, id, RoomChars.PLAYER, occ.viewer, true)
		if held.is_finite():
			stand_at(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id], held)
			held_ones.append(id)
		else:
			not_held.append(id)
	var crowded_out: Array[int] = []
	for id: int in not_held:
		if clear(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id]):
			claim(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id], wanted[id], taken)
		else:
			crowded_out.append(id)
	for id: int in crowded_out:
		claim(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id], stand_by(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id], reach_of[id]), taken)
	for id: int in held_ones:
		var held: Vector3 = occ.fight_points()[id]
		var at: Vector3 = held_or_nearer(occ, id, reach_of[id], held) if row == 1 else held
		claim(occ, id, RoomChars.PLAYER, occ.viewer, wanted[id], at, taken)
	if saddled and not on_player.is_empty() and occ.is_inside_tree() and occ.player.is_inside_tree():
		occ.player.saddle.face_foe(occ.to_global(occ.viewer + axis * RoomOccupants.SADDLE_ROW * s))

static func claim(occ: RoomOccupants, id: int, foe: int, base: Vector3, wanted: Vector3, at: Vector3, taken: Array[Vector3]) -> void:
	stand_at(occ, id, foe, base, wanted, at)
	taken.append(Vector3(at.x, at.z, occ.fight_rooms[id]))

static func stand_at(occ: RoomOccupants, id: int, foe: int, base: Vector3, wanted: Vector3, at: Vector3) -> void:
	occ.stand_fighter(id, foe, base, at, stance_place(occ, id, at, base), not at.is_equal_approx(wanted))

## Where one that keeps the place `held` round the player stands once everyone fits the first row: at its own reach, as
## near to `held` as there is a clear place, and never out of view for it; else `held`. Asked in a larger fight too, it
## made those who stay walk at every joining and leaving.
static func held_or_nearer(occ: RoomOccupants, id: int, reach: float, held: Vector3) -> Vector3:
	if RoomOccupants.flat_distance(held, occ.viewer) <= (reach + RoomOccupants.FIGHT_REACH_SLACK) * occ.room_scale:
		return held
	var held_seen: bool = RoomOccupantsFloor.in_sight(occ, held)
	for in_view: bool in [true, false]:
		if held_seen and not in_view:
			break
		var nearer: Vector3 = nearest_on_circle(occ, id, RoomChars.PLAYER, occ.viewer, held, reach, in_view)
		if nearer.is_finite():
			return nearer
	return held

static func stand_pair_apart(occ: RoomOccupants, left_one: int, right_one: int, centre: Vector3, half: Vector3, gap: float, taken: Array[Vector3]) -> void:
	var on_left: Vector3 = stand_by(occ, left_one, right_one, centre, occ.inside(centre - half), gap * 0.5)
	var on_right: Vector3 = stand_by(occ, right_one, left_one, on_left, occ.inside(centre + half), gap)
	for turn: int in range(PAIR_TURNS):
		if fighting_rider(occ, left_one) < 0 or out_of_wells(occ, left_one, on_right, on_left):
			break
		on_left = stand_by(occ, left_one, right_one, on_right, on_left, gap)
		on_right = stand_by(occ, right_one, left_one, on_left, on_right, gap)
	claim(occ, left_one, right_one, on_right, occ.inside(centre - half), on_left, taken)
	claim(occ, right_one, left_one, on_left, occ.inside(centre + half), on_right, taken)

static func stand_by(occ: RoomOccupants, id: int, foe: int, base: Vector3, wanted: Vector3, reach: float) -> Vector3:
	var kept: Vector3 = held_place(occ, id, foe, base, true)
	if kept.is_finite():
		return kept
	if clear(occ, id, foe, base, wanted):
		return wanted
	var held: Vector3 = held_place(occ, id, foe, base, false)
	if held.is_finite():
		return held
	var reaches: Array[float] = [reach]
	for shape: Vector3 in RoomOccupants.MELEE_ROWS:
		if not is_equal_approx(shape.x, reach):
			reaches.append(shape.x)
	for in_view: bool in [true, false]:
		for away: float in reaches:
			var round_it: Vector3 = nearest_on_circle(occ, id, foe, base, wanted, away, in_view)
			if round_it.is_finite():
				return round_it
	var grid: Array[Vector3] = RoomOccupantsFloor.floor_grid(occ)
	for radius: float in RoomOccupantsFloor.WELL_RADII:
		for roomy: bool in [true, false]:
			var least: float = (RoomOccupants.PARTY_NEAREST if roomy else BODY_APART) * occ.room_scale
			var fits: Callable = func(at: Vector3) -> bool:
				return RoomOccupants.flat_distance(at, base) >= least and apart(occ, id, foe, at, roomy) and out_of_wells(occ, id, base, at, radius)
			var on_floor: Vector3 = RoomOccupantsFloor.nearest_fitting(grid, base, fits)
			if on_floor.is_finite():
				return on_floor
	return wanted if out_of_wells(occ, id, base, wanted) else occ.viewer

static func held_place(occ: RoomOccupants, id: int, foe: int, base: Vector3, moved_only: bool) -> Vector3:
	var held: Vector3 = occ.held_fight_point(id, foe, base, moved_only)
	return held if held.is_finite() and clear(occ, id, foe, base, held) else Vector3(NAN, NAN, NAN)

static func nearest_on_circle(occ: RoomOccupants, id: int, foe: int, base: Vector3, wanted: Vector3, away: float, in_view: bool) -> Vector3:
	var towards: Vector3 = wanted - base if RoomOccupants.flat_distance(wanted, base) > 0.01 else occ.look
	var bearing: float = atan2(towards.x, towards.z)
	for step: int in range(HALF_TURN_STEPS + 1):
		for side: float in [1.0, -1.0]:
			var angle: float = bearing + side * PI * float(step) / float(HALF_TURN_STEPS)
			var at: Vector3 = base + Vector3(sin(angle), 0.0, cos(angle)) * away * occ.room_scale
			if occ.inside(at).distance_to(at) > 0.01 or (in_view and not RoomOccupantsFloor.in_sight(occ, at)):
				continue
			if apart(occ, id, foe, at, true) and out_of_wells(occ, id, base, at):
				return at
	return Vector3(NAN, NAN, NAN)

static func clear(occ: RoomOccupants, id: int, foe: int, base: Vector3, at: Vector3) -> bool:
	return RoomOccupants.flat_distance(at, base) >= BODY_APART * occ.room_scale - 0.001 \
		and apart(occ, id, foe, at, false) and out_of_wells(occ, id, base, at)

static func apart(occ: RoomOccupants, id: int, foe: int, at: Vector3, roomy: bool) -> bool:
	var s: float = occ.room_scale
	if RoomOccupants.flat_distance(at, occ.viewer) < (RoomOccupants.PARTY_NEAREST if roomy else BODY_APART) * s - 0.001:
		return false
	var points: Dictionary[int, Vector3] = occ.fight_points()
	for other: int in points:
		if other == id or other == foe:
			continue
		var least: float = BODY_APART * s
		if roomy:
			least = ELBOW_SHARE * maxf(occ.fight_rooms[id], occ.fight_rooms[other]) * s / occ.spacing()
		if RoomOccupants.flat_distance(at, points[other]) < least - 0.001:
			return false
	if roomy:
		for corpse: Vector3 in occ.corpse_points():
			if RoomOccupants.flat_distance(at, corpse) < RoomOccupants.CORPSE_ROOM * s:
				return false
	return true

static func out_of_wells(occ: RoomOccupants, id: int, base: Vector3, at: Vector3, radius: float = RoomOccupants.PROP_CLEARANCE) -> bool:
	if RoomOccupantsFloor.in_well(occ, at, radius):
		return false
	var stood: Vector3 = stance_place(occ, id, at, base)
	return stood.is_equal_approx(at) or not RoomOccupantsFloor.in_well(occ, stood, radius)

static func pair_out_of_wells(occ: RoomOccupants, left_one: int, right_one: int, centre: Vector3, half: Vector3) -> bool:
	var on_left: Vector3 = occ.inside(centre - half)
	var on_right: Vector3 = occ.inside(centre + half)
	return out_of_wells(occ, left_one, on_right, on_left) and out_of_wells(occ, right_one, on_left, on_right)

## The room's id of whoever rides the figure `id`, or -1.
static func rider_of(occ: RoomOccupants, id: int) -> int:
	var view: EntityView = occ.views.get(id)
	if view == null:
		return -1
	for other: int in occ.views:
		if other != id and occ.views[other].saddle.mount == view:
			return other
	return -1

## The rider on `id` that fights someone (engaged_foe()), or -1: its mount stands the fighting stance for it.
static func fighting_rider(occ: RoomOccupants, id: int) -> int:
	var rider: int = rider_of(occ, id)
	return rider if rider >= 0 and engaged_foe(occ, rider) != -1 and not occ._dead.has(rider) else -1

## The one of a rider and its mount that has the place on the floor: the mount; anyone else, itself.
static func unit_of(occ: RoomOccupants, id: int) -> int:
	var view: EntityView = occ.views.get(id)
	if view != null and view.saddle.mount != null:
		var mount: int = occ.id_of(view.saddle.mount)
		return mount if mount >= 0 else id
	return id

## Whom the one with the place `id` fights, for where it stands: its own opponent (engaged_foe()) or, for a
## mount, its rider's -- as the one with that one's place (unit_of()); the player's own mount is the player.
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

## How far apart the fighters of the places `id` and `foe` stand, before the room's scale: PAIR_GAP on foot,
## a rider SADDLE_REACH from one on foot, saddle to it, and two riders SADDLES_APART.
static func fight_gap(occ: RoomOccupants, id: int, foe: int) -> float:
	var riders: int = (1 if fighting_rider(occ, id) >= 0 else 0) + (1 if foe >= 0 and fighting_rider(occ, foe) >= 0 else 0)
	return [RoomOccupants.PAIR_GAP, EntityView.SADDLE_REACH, EntityView.SADDLES_APART][riders]

## Where the fighter of the place `id` is now, in this node's space: the saddle of a mount carrying a rider
## that fights, else where the figure stands.
static func fighter_point(occ: RoomOccupants, id: int) -> Vector3:
	var at: Vector3 = occ.stand_point(id, occ.mob_of(id))
	if fighting_rider(occ, id) >= 0:
		var mount: EntityView = occ.views[id]
		at += Basis(Vector3.UP, mount.rotation.y) * mount.saddle.saddle_offset() * occ.room_scale
	return at

## Where the figure `id` stands so that its fighter is at `point` fighting someone at `other`: `point` itself
## on foot; a mount carrying a rider that fights, where its saddle comes over `point` once it has turned its
## weapon side to `other` (EntityView.mount_heading()).
static func stance_place(occ: RoomOccupants, id: int, point: Vector3, other: Vector3) -> Vector3:
	if fighting_rider(occ, id) < 0:
		return point
	var heading: Vector3 = BodySaddle.mount_heading(other - point)
	if heading.length() < 0.01:
		return point
	return point - Basis(Vector3.UP, atan2(heading.x, heading.z)) * occ.views[id].saddle.saddle_offset() * occ.room_scale

## Which way the fight round the player fans out from them: where the eyes look; on the map, between
## where the player faces and where the camera looks, so that the fight stands beyond the player as
## the camera sees it rather than hiding them.
static func fight_axis(occ: RoomOccupants) -> Vector3:
	if occ.eyes:
		return occ.look
	var blend: Vector3 = occ.viewer_facing + occ.look * 1.5
	blend.y = 0.0
	return blend.normalized() if blend.length() > 0.3 else occ.look

## A free place PAIR_GAP beside `base` for one joining the fight there: to the side as the player sees
## it first, then behind and in front, where the player sees it; else anywhere on the floor round it.
static func beside(occ: RoomOccupants, base: Vector3, taken: Array[Vector3], room: float, gap: float = RoomOccupants.PAIR_GAP) -> Vector3:
	var right := Vector3(-occ.look.z, 0.0, occ.look.x)
	var ways: Array[Vector3] = [right, -right, occ.look, -occ.look, (right + occ.look).normalized(), (-right + occ.look).normalized(),
		(right - occ.look).normalized(), (-right - occ.look).normalized()]
	for strict: bool in [true, false]:
		for way: Vector3 in ways:
			var at: Vector3 = base + way * gap * occ.room_scale
			if occ.inside(at).distance_to(at) > 0.01 or not RoomOccupants.room_free(at, taken, room):
				continue
			if strict and not RoomOccupantsFloor.seen(occ, at):
				continue
			return at
	return occ.inside(base + right * gap * occ.room_scale)

## Who `id` fights, for where it stands: Room.Chars' `fighting` (foe_of()), or failing that what the
## text last said (hint_engaged()); a dead one is fought no longer.
static func engaged_foe(occ: RoomOccupants, id: int) -> int:
	var foe: int = occ.foe_of(id)
	if foe == -1:
		foe = int(occ._hint_foe.get(id, -1))
	if foe == RoomChars.PLAYER:
		return foe
	if foe < 0 or foe == id or not occ.views.has(foe) or occ._dead.has(foe):
		return -1
	return foe

## The text says `id` fights `foe` (a room id, or RoomChars.PLAYER) before Room.Chars does
## (CombatBlows.on_blow()): it goes to stand by it. Room.Chars' own word wins once it names anyone.
static func hint_engaged(occ: RoomOccupants, id: int, foe: int) -> void:
	if not occ.views.has(id) or occ._dead.has(id) or foe == id or occ.foe_of(id) != -1 \
			or (occ._hint_foe.has(id) and occ._hint_foe[id] == foe):
		return
	occ._hint_foe[id] = foe
	occ.relayout(true)

## The text says `id` has left the fight (a disengage): it goes back to its own place, unless
## Room.Chars still says it fights.
static func clear_engaged(occ: RoomOccupants, id: int) -> void:
	if occ._hint_foe.erase(id):
		occ.relayout(true)

static func rooms_of(occ: RoomOccupants, ids: Array[int]) -> Dictionary[int, float]:
	var rooms: Dictionary[int, float] = {}
	for id: int in ids:
		rooms[id] = room_for(occ, id)
	return rooms

## How much floor round the place of `id` others keep off: more for a mount carrying someone.
static func room_for(occ: RoomOccupants, id: int) -> float:
	var view: EntityView = occ.views.get(id)
	if view != null:
		for other: int in occ.views:
			if occ.views[other].saddle.mount == view:
				return occ.mount_room()
	return occ.person_room()
