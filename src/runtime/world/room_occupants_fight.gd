class_name RoomOccupantsFight
extends RefCounted

# Who stands by whom when there is a fight: the pairs, a rider with its mount, and the places a fighter takes beside
# its foe. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is handed.

## Where those fighting stand, into _fight_at, each claimed in `taken`: whoever fights the player at
## the player's side, fanned out in rows along the way the player is seen (MELEE_ROWS), in MUME's
## order left to right; two fighting each other PAIR_GAP apart, side on to the player, round a free
## place kept while they fight; and one joining a fight already placed, or fighting someone who has no
## place on the floor (a keeper), PAIR_GAP beside that one, where the player sees it.
##
## A rider's fight is its mount's place (2026-10-01): the mount goes to the fight with the rider on it
## (unit_foe()), and stands so that its saddle, not its middle, is at the fighter's point and the one fought is
## on the weapon's side (stance_place()) -- EntityView.SADDLE_REACH from one on foot, SADDLES_APART from another
## rider's saddle. Of a pair with one rider the rider takes the right, where it is seen from the front. Whoever
## fights a rider stands at that reach of the saddle, not of the mount's middle. A mounted attacker takes two
## places of the fan round the player; and round the player in the saddle the fan stands nearer (SADDLE_ROW)
## and the player's mount turns its weapon side to it.
static func fight_places(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> void:
	occ._fight_at.clear()
	occ._fight_point.clear()
	var s: float = occ.room_scale
	var right := Vector3(-occ.look.z, 0.0, occ.look.x)
	var axis: Vector3 = fight_axis(occ)
	var axis_right := Vector3(-axis.z, 0.0, axis.x)
	var on_floor_ids: Dictionary = {}
	for id: int in laid:
		on_floor_ids[id] = true
	var on_player: Array[int] = []
	for id: int in laid:
		if unit_foe(occ, id) == RoomChars.PLAYER:
			on_player.append(id)
	var saddled: bool = occ.own_mount_view() != null
	var first: int = 0
	var row: int = 0
	while first < on_player.size():
		var shape: Vector3 = RoomOccupants.MELEE_ROWS[mini(row, RoomOccupants.MELEE_ROWS.size() - 1)]
		var reach: float = shape.x + maxf(0.0, float(row - RoomOccupants.MELEE_ROWS.size() + 1)) * 1.0
		if saddled:
			reach -= RoomOccupants.MELEE_ROWS[0].x - RoomOccupants.SADDLE_ROW
		# How many stand in this row: a mount with its rider takes two places of it.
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
			var at: Vector3 = occ.inside(occ.viewer + (axis * cos(angle) + axis_right * sin(angle)) * away * s)
			occ._fight_point[id] = at
			occ._fight_at[id] = stance_place(occ, id, at, occ.viewer)
			taken.append(Vector3(at.x, at.z, room_for(occ, id)))
		first += count
		row += 1
	if saddled and not on_player.is_empty() and occ.is_inside_tree() and occ.player.is_inside_tree():
		# The player's mount turns its weapon side to the middle of the fan; the blows turn the player in the saddle.
		occ.player.saddle.face_foe(occ.to_global(occ.viewer + axis * RoomOccupants.SADDLE_ROW * s))
	var pairs: Dictionary = {}
	for id: int in laid:
		if occ._fight_at.has(id):
			continue
		var foe: int = unit_foe(occ, id)
		if foe < 0:
			continue
		var gap: float = fight_gap(occ, id, foe)
		if on_floor_ids.has(foe) and not occ._fight_at.has(foe):
			var key: String = "%d:%d" % [mini(id, foe), maxi(id, foe)]
			pairs[key] = true
			var room: float = (gap * 0.5 + maxf(room_for(occ, id), room_for(occ, foe)) / s) * s
			var centre: Vector3 = occ._pair_centre.get(key, Vector3(NAN, NAN, NAN))
			if is_nan(centre.x) or not RoomOccupantsFloor.on_floor(occ, centre) or not RoomOccupants.room_free(centre, taken, room):
				var near: Vector3 = (Vector3(occ._spot_of.get(id, occ.stand_point(id, occ.mob_of(id)))) +
					Vector3(occ._spot_of.get(foe, occ.stand_point(foe, occ.mob_of(foe))))) * 0.5
				centre = RoomOccupantsFloor.nearest_free(occ, near, taken, room)
				if is_nan(centre.x):
					centre = occ.inside(near)
			occ._pair_centre[key] = centre
			var half: Vector3 = right * gap * 0.5 * s
			# The one first in MUME's order on the left; of one rider and one on foot, the rider on the right.
			var left_one: int = id
			var right_one: int = foe
			if fighting_rider(occ, id) >= 0 and fighting_rider(occ, foe) < 0:
				left_one = foe
				right_one = id
			occ._fight_point[left_one] = occ.inside(centre - half)
			occ._fight_point[right_one] = occ.inside(centre + half)
			occ._fight_at[left_one] = stance_place(occ, left_one, occ._fight_point[left_one], occ._fight_point[right_one])
			occ._fight_at[right_one] = stance_place(occ, right_one, occ._fight_point[right_one], occ._fight_point[left_one])
			taken.append(Vector3(centre.x, centre.z, room))
			continue
		var base: Vector3 = occ._fight_point.get(foe, fighter_point(occ, foe))
		var at: Vector3 = beside(occ, base, taken, room_for(occ, id), gap)
		occ._fight_point[id] = at
		occ._fight_at[id] = stance_place(occ, id, at, base)
		taken.append(Vector3(at.x, at.z, room_for(occ, id)))
	for key: String in occ._pair_centre.keys():
		if not pairs.has(key):
			occ._pair_centre.erase(key)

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

## How much floor round the place of `id` others keep off: more for a mount carrying someone.
static func room_for(occ: RoomOccupants, id: int) -> float:
	var view: EntityView = occ.views.get(id)
	if view != null:
		for other: int in occ.views:
			if occ.views[other].saddle.mount == view:
				return RoomOccupants.MOUNT_ROOM * occ.room_scale
	return RoomOccupants.PERSON_ROOM * occ.room_scale
