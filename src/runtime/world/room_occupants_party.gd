class_name RoomOccupantsParty
extends RefCounted

# Where the player's own stand (TODO 12.1): the group's players and the followers, who they are and the places
# they are given by the player. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is
# handed.

## Asks who of the room is the player's own (`party`) and marks their figures (mark_party()). Says whether who
## they are changed.
static func take_party(occ: RoomOccupants) -> bool:
	var said: Dictionary = occ.party.call() if occ.party.is_valid() else {}
	var players: Dictionary[int, bool] = {}
	var followers: Dictionary[int, bool] = {}
	for id: Variant in said.get("followers", []):
		if occ.views.has(int(id)):
			followers[int(id)] = true
	for id: Variant in said.get("players", []):
		if occ.views.has(int(id)) and not followers.has(int(id)):
			players[int(id)] = true
	var changed: bool = players != occ._party_players or followers != occ._party_followers
	occ._party_players = players
	occ._party_followers = followers
	occ._party_picked = int(said.get("picked", -1))
	mark_party(occ)
	return changed

## The group, the followers or the follower picked changed (SessionController.on_group_changed()): the figures are
## marked afresh, and where who is the player's own changed the room is laid out again, the ones concerned walking.
static func party_changed(occ: RoomOccupants) -> void:
	if occ.chars == null or occ._batching:
		return
	if take_party(occ):
		occ.relayout(true)

## Each figure's mark of what it is to the player (EntityView.set_bond()): a player of the group, a follower, the
## follower orders go to, or nothing. The mount the player sits on has none: it is under the player.
static func mark_party(occ: RoomOccupants) -> void:
	var own: EntityView = occ.own_mount_view()
	for id: int in occ.views:
		var bond: EntityView.Bond = EntityView.Bond.NONE
		if occ.views[id] == own:
			pass
		elif occ._party_followers.has(id):
			bond = EntityView.Bond.PICKED if id == occ._party_picked else EntityView.Bond.FOLLOWER
		elif occ._party_players.has(id):
			bond = EntityView.Bond.GROUP
		occ.views[id].marks.set_bond(bond)

## What the one with the place `id` is to the player: itself, or for a mount the one it carries.
static func party_role(occ: RoomOccupants, id: int) -> RoomOccupants.Party:
	if occ._party_players.is_empty() and occ._party_followers.is_empty():
		return RoomOccupants.Party.NONE
	for one: int in [id, RoomOccupantsFight.rider_of(occ, id)]:
		if occ._party_followers.has(one):
			return RoomOccupants.Party.FOLLOWER
		if occ._party_players.has(one):
			return RoomOccupants.Party.PLAYER
	return RoomOccupants.Party.NONE

## The places given as `role` are given up: the group's spot moved, or is a hand's now.
static func forget_party(occ: RoomOccupants, role: RoomOccupants.Party) -> void:
	for id: int in occ._party_as.keys():
		if occ._party_as[id] == role:
			occ._party_at.erase(id)
			occ._party_as.erase(id)

## Where the player's own stand, into _party_at, each claimed in `taken` (see PARTY_FOLLOWERS_SIDE): whoever has
## a place keeps it while nothing else stands there -- one that fights too, which stands by its foe meanwhile
## (fight_places()) and comes back to it --; the others take, in MUME's order, the first of their side's places
## that fits (party_candidates(), party_fits()), else the floor's free place nearest the first of them. One the
## floor has no such place for stands with the room's crowd.
static func party_places(occ: RoomOccupants, laid: Array[int], taken: Array[Vector3]) -> void:
	var roles: Dictionary[int, RoomOccupants.Party] = {}
	for id: int in laid:
		var role: RoomOccupants.Party = party_role(occ, id)
		if role != RoomOccupants.Party.NONE:
			roles[id] = role
	for id: int in occ._party_at.keys():
		if roles.get(id, RoomOccupants.Party.NONE) != occ._party_as.get(id, RoomOccupants.Party.NONE):
			occ._party_at.erase(id)
			occ._party_as.erase(id)
	for id: int in laid:
		if not occ._party_at.has(id):
			continue
		var at: Vector3 = occ._party_at[id]
		var room: float = RoomOccupantsFight.room_for(occ, id)
		# One away at its fight keeps the place whatever stands there meanwhile: it is asked again when it comes back.
		if occ._fight_at.has(id) or RoomOccupants.room_free(at, taken, room):
			taken.append(Vector3(at.x, at.z, room))
		else:
			occ._party_at.erase(id)
			occ._party_as.erase(id)
	for id: int in laid:
		if not roles.has(id) or occ._party_at.has(id):
			continue
		var room: float = RoomOccupantsFight.room_for(occ, id)
		var at: Vector3 = party_place(occ, roles[id], taken, room)
		if is_nan(at.x):
			continue
		occ._party_at[id] = at
		occ._party_as[id] = roles[id]
		taken.append(Vector3(at.x, at.z, room))

## From the eyes, claims in `taken` the floor right behind each of the party in formation as the eyes see it
## (PARTY_SHADOW_STEPS): someone of the crowd standing there would be hidden by them. Nothing on the map, which
## looks down on everyone.
static func party_shadow(occ: RoomOccupants, taken: Array[Vector3]) -> void:
	if not occ.eyes:
		return
	for id: int in occ._party_at:
		if not in_formation(occ, id):
			continue
		var towards := Vector3(occ._party_at[id].x - occ.viewer.x, 0.0, occ._party_at[id].z - occ.viewer.z)
		for step: int in range(1, RoomOccupants.PARTY_SHADOW_STEPS + 1):
			var behind: Vector3 = occ._party_at[id] + towards.normalized() * RoomOccupants.PARTY_PITCH * float(step) * occ.room_scale
			taken.append(Vector3(behind.x, behind.z, RoomOccupants.PERSON_ROOM * occ.room_scale))

## The way the party stands along: where the eyes look, or on the map the way the player faces.
static func party_axis(occ: RoomOccupants) -> Vector3:
	return occ.look if occ.eyes else occ.viewer_facing

## Which side of the player the followers take, -1 the left of party_axis() and 1 the right: PARTY_FOLLOWERS_SIDE,
## but on the map the side away from the camera where it looks across the way the player faces.
static func followers_side(occ: RoomOccupants) -> float:
	if not occ.eyes:
		var across: float = occ.look.dot(Vector3(-occ.viewer_facing.z, 0.0, occ.viewer_facing.x))
		if absf(across) > RoomOccupants.PARTY_SIDE_ON:
			return signf(across)
	return RoomOccupants.PARTY_FOLLOWERS_SIDE

## The places `role` tries, in order: round a hand's group spot for the group's players; else its side's, on the
## map or from the eyes.
static func party_candidates(occ: RoomOccupants, role: RoomOccupants.Party) -> Array[Vector3]:
	var s: float = occ.room_scale
	var found: Array[Vector3] = []
	if role == RoomOccupants.Party.PLAYER and occ.group_anchored:
		found.append(occ.group_anchor)
		for ring: int in [1, 2]:
			for index: int in range(6 * ring):
				var angle: float = TAU * float(index) / float(6 * ring)
				found.append(occ.group_anchor + Vector3(sin(angle), 0.0, cos(angle)) * RoomOccupants.PARTY_PITCH * float(ring) * s)
		return found
	var axis: Vector3 = party_axis(occ)
	var side: Vector3 = Vector3(-axis.z, 0.0, axis.x) * (followers_side(occ) if role == RoomOccupants.Party.FOLLOWER else -followers_side(occ))
	if occ.eyes:
		for place: Vector2 in RoomOccupants.PARTY_EYES_PLACES:
			found.append(occ.viewer + (axis * cos(place.x) + side * sin(place.x)) * place.y * s)
	else:
		for place: Vector2 in (RoomOccupants.PARTY_MAP_FOLLOWERS if role == RoomOccupants.Party.FOLLOWER else RoomOccupants.PARTY_MAP_PLAYERS):
			found.append(occ.viewer + (side * place.x + axis * place.y) * s)
	return found

## The first of `role`'s places that fits, else the floor's free place (floor_spots()) nearest the first of them
## that the party may stand on; NAN where there is none.
static func party_place(occ: RoomOccupants, role: RoomOccupants.Party, taken: Array[Vector3], room: float) -> Vector3:
	var candidates: Array[Vector3] = party_candidates(occ, role)
	var by_hand: bool = role == RoomOccupants.Party.PLAYER and occ.group_anchored
	for at: Vector3 in candidates:
		if party_fits(occ, at, taken, room, not by_hand):
			return at
	var best := Vector3(NAN, NAN, NAN)
	var best_distance: float = INF
	for spot: Vector3 in occ._spots:
		var distance: float = RoomOccupants.flat_distance(spot, candidates[0])
		if distance < best_distance and RoomOccupants.room_free(spot, taken, room) and (by_hand or party_seen(occ, spot)):
			best_distance = distance
			best = spot
	return best

## Whether one of the party can stand at `at`: on the floor inside its walls, clear of what stands on it, of the
## ways in and of the keepers' spots, off everyone placed, not on the player; and with `in_view` where the view
## sees it without its hiding anything (party_seen()) -- a hand's group spot is not asked that.
static func party_fits(occ: RoomOccupants, at: Vector3, taken: Array[Vector3], room: float, in_view: bool) -> bool:
	if occ.inside(at).distance_to(at) > 0.01 or not RoomOccupantsFloor.clear_floor(occ, at) or not RoomOccupants.room_free(at, taken, room):
		return false
	if RoomOccupants.flat_distance(at, occ.viewer) < RoomOccupants.PARTY_NEAREST * occ.room_scale:
		return false
	return party_seen(occ, at) if in_view else true

## Whether one of the party standing at `point` is seen and hides nothing: from the eyes, within their view as
## the crowd is (seen()) but for its nearness, and off the middle of it (PARTY_CENTRE_CONE); on the map, not
## behind the player, inside the camera's picture and out of its shadow.
static func party_seen(occ: RoomOccupants, point: Vector3) -> bool:
	var s: float = occ.room_scale
	var towards := Vector3(point.x - occ.viewer.x, 0.0, point.z - occ.viewer.z)
	var distance: float = towards.length()
	if occ.eyes:
		var off: float = towards.angle_to(occ.look)
		return off >= RoomOccupants.PARTY_CENTRE_CONE - 0.001 and off <= RoomOccupants.EYES_LIMIT - atan2(RoomOccupants.BODY_HALF_WIDTH * s, distance) + 0.001
	if towards.dot(occ.viewer_facing) < -0.001:
		return false
	if RoomOccupantsFloor.large_floor(occ) and not RoomOccupantsFloor.in_map_frame(occ, towards):
		return false
	return not (distance < RoomOccupants.CAMERA_SHADOW_REACH * s and towards.angle_to(-occ.look) < RoomOccupants.CAMERA_SHADOW)

## Whether the one with the place `id` stands in the party's formation by the player, and so faces the way the
## player does: not one at a hand's group spot, who faces the player as the room does.
static func in_formation(occ: RoomOccupants, id: int) -> bool:
	return occ._party_at.has(id) and not occ._fight_at.has(id) and not (occ.group_anchored and occ._party_as.get(id, RoomOccupants.Party.NONE) == RoomOccupants.Party.PLAYER)
