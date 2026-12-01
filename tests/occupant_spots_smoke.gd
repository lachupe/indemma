# tier: fast
extends "res://tests/test_support.gd"

# One figure to a keeper's spot (FIX.186). The Crown of Arnor Inn (map #3926, Fornost): its RENT flag gives the
# innkeeper's spot, which an inn's shopkeeper shares (NotableMobs.SHARED_ROLES), and "merchant" is a shopkeeper's
# word. The innkeeper, a strolling wealthy merchant, a servant, a sleeping player and a pack horse -- and two
# merchants at once, as the user's capture had them (captures/live/all-2026-10-14-230826.log 23:38-23:40) -- all
# stand apart; only the innkeeper is on the spot. A shop's own keeper still keeps his spot over a passing vendor.
#
#   ./run.sh --headless --script tests/occupant_spots_smoke.gd

const SPOT := Vector3(1.5, 0.0, -2.5)

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var occupants: RoomOccupants

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await inn_checks()
	await shop_checks()
	print("occupant spots smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func stage(roles: Dictionary) -> void:
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 4), Vector3(0, 0, -1), true, Rect2(-5, -5, 10, 10))
	occupants.set_spots(roles, Vector3(0, 0, -1), false)

func strike() -> void:
	occupants.queue_free()
	chars.free()
	link.free()
	await process_frame
	await process_frame

static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

## Everyone's stand points, pairwise apart by a person's room (a mount's for a mount), and who is on `spot`.
func spread_checks(what: String, keeper: int) -> void:
	var points: Dictionary = {}
	for id: int in chars.order:
		if occupants.views.has(id):
			points[id] = occupants.stand_point(id, chars.occupants[id])
	var ids: Array = points.keys()
	var nearest: float = INF
	for a: int in range(ids.size()):
		for b: int in range(a + 1, ids.size()):
			nearest = minf(nearest, flat(points[ids[a]]).distance_to(flat(points[ids[b]])))
	print("%s: %d figures, nearest two %.2f apart" % [what, ids.size(), nearest])
	check(nearest >= RoomOccupants.PERSON_ROOM * occupants.room_scale - 0.01,
		"%s: no two figures stand within a person's room (%.2f)" % [what, nearest])
	check(flat(points[keeper]).distance_to(flat(SPOT)) < 0.05, "%s: the keeper keeps the spot" % what)
	for id: int in ids:
		if id != keeper:
			check(flat(points[id]).distance_to(flat(SPOT)) > 0.5, "%s: %s is off the keeper's spot" % [what, chars.occupants[id].get("name")])

func inn_checks() -> void:
	stage({"innkeeper": SPOT, "shopkeeper": SPOT})
	chars.apply_set([
		{"id": 1, "name": "an old innkeeper", "desc": "An old innkeeper stands here, talking to some guests.", "type": "npc", "position": "standing"},
		{"id": 2, "name": "Melrandir", "desc": "Melrandir the Elf, holding an engraved warhammer, is sleeping here.", "type": "player", "position": "sleeping"},
		{"id": 3, "name": "a sturdy pack horse", "desc": "A sturdy pack horse is standing here.", "type": "npc", "position": "standing"},
		{"id": 4, "name": "a wealthy merchant", "desc": "A wealthy merchant is slowly strolling around here.", "type": "npc", "position": "standing"},
		{"id": 5, "name": "a simple servant", "desc": "A simple servant quietly walks around, performing his duties.", "type": "npc", "position": "standing"}])
	await create_timer(0.3).timeout
	spread_checks("the Crown of Arnor Inn", 1)
	link.receive('Room.Chars.Add {"desc":"A wealthy merchant is slowly strolling around here.","id":6,"name":"wealthy merchant","position":"standing","type":"npc"}')
	await create_timer(0.3).timeout
	spread_checks("two merchants and the innkeeper", 1)
	# A merchant listed before the innkeeper still leaves him the spot.
	await strike()
	stage({"innkeeper": SPOT, "shopkeeper": SPOT})
	chars.apply_set([
		{"id": 7, "name": "a wealthy merchant", "desc": "A wealthy merchant is standing here.", "type": "npc", "position": "standing"},
		{"id": 8, "name": "an old innkeeper", "desc": "An old innkeeper stands here, talking to some guests.", "type": "npc", "position": "standing"}])
	await create_timer(0.3).timeout
	spread_checks("a merchant listed first", 8)
	await strike()

func shop_checks() -> void:
	stage({"shopkeeper": SPOT})
	chars.apply_set([
		{"id": 1, "name": "a pedlar", "desc": "A pedlar is wandering around, looking for customers.", "type": "npc", "position": "standing"},
		{"id": 2, "name": "the weaponsmith", "desc": "The weaponsmith is standing behind the counter.", "type": "npc", "position": "standing"}])
	await create_timer(0.3).timeout
	spread_checks("a shop with a passing pedlar", 2)
	await strike()
