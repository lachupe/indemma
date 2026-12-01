class_name CombatGroup
extends RefCounted

# The player's group in the fight (TODO 12.3): whose blow a blow is, who of the room is close to death, where a member went.
# Moved out of combat_director.gd as a group; the state (group, _own, _gone, _washed, _ways, ...) stays on the CombatDirector it is handed.

## How strongly the one struck is washed in the tint at a hit by or on one of the group, and the least time between
## two washes of one figure: several on one foe must not strobe.
const FRIEND_WASH: float = 0.1
const FRIEND_WASH_GAP: float = 0.4
## How long after a member's figure left the room a word about where it went is still theirs.
const GONE_SECONDS: float = 3.0
## The arrow at the exit a member left by (show_way()): its length and width in room units, how far inside the
## way out it lies, and how far over the floor.
const WAY_ARROW := Vector2(0.62, 0.46)
const WAY_INSIDE: float = 0.55
const WAY_LIFT: float = 0.07

## Takes in the player's group, and follows who leaves the room. After `chars` and `occupants` are set.
static func bind_group(dir: CombatDirector, state: GroupState) -> void:
	dir.group = state
	if dir.occupants != null and not dir.occupants.departed.is_connected(dir.departed_link):
		dir.occupants.departed.connect(dir.departed_link)
	if dir.chars != null and not dir.chars.occupant_removed.is_connected(dir.removed_link):
		dir.chars.occupant_removed.connect(dir.removed_link)
		dir.chars.occupants_reset.connect(func() -> void: dir._own.clear())

## Whose blow it is, for its tint (GroupState.blow_side(), the one place that says who is the group's): "" for the
## player's own, dealt or taken, and for strangers'. A name several figures answer to is the group's only where
## every one of them is: with a wild wolf beside the player's, "a black wolf" is nobody's.
static func blow_side(dir: CombatDirector, event: Dictionary, attacker: EntityView, defender: EntityView) -> String:
	if dir.group == null or dir.chars == null or dir.occupants == null:
		return ""
	var attacker_name: String = str(event.get("actor", ""))
	var target_name: String = str(event.get("target", ""))
	var with_player: bool = CombatFeed.is_you(attacker_name) or CombatFeed.is_you(target_name) \
		or (attacker != null and attacker == dir.actor) or (defender != null and defender == dir.actor)
	return dir.group.blow_side(dir.chars, sure_id(dir, attacker_name, attacker), sure_id(dir, target_name, defender), with_player)

## The room's id of `view`, the figure `name` was taken to mean, or -1 where others of that name stand in the
## room that are not the group's: which of them the line meant is then a guess.
static func sure_id(dir: CombatDirector, name: String, view: EntityView) -> int:
	var id: int = dir.occupants.id_of(view)
	if id < 0:
		return -1
	var own: Dictionary[int, int] = dir.group.own_figures(dir.chars)
	for other: int in dir.ids_named(name):
		if other != id and not own.has(other):
			return -1
	return id

## The one struck by a hit of the group's, or struck as one of the group, is washed in the tint for a moment.
static func friend_wash(dir: CombatDirector, view: EntityView, side: String) -> void:
	if side.is_empty() or view == null:
		return
	var key: int = view.get_instance_id()
	var now: float = CombatBlows.now_seconds(dir)
	if now - float(dir._washed.get(key, -INF)) < FRIEND_WASH_GAP:
		return
	if dir._washed.size() > 64:
		dir._washed.clear()
	dir._washed[key] = now
	view.marks.pulse(Color(CombatDirector.FRIEND_TAKES if side == GroupState.SIDE_TAKES else CombatDirector.FRIEND_DEALS, FRIEND_WASH))

## Who of the room is the group's, and who of them is close to death: the ring of such a figure turns to the
## danger colour (EntityView.set_peril()). Only a figure that can be nobody else's carries it: among several
## followers of one name it is not known whose the hit points are.
static func mark_group(dir: CombatDirector) -> void:
	dir._marked_at = CombatBlows.now_seconds(dir)
	if dir.group == null or dir.chars == null or dir.occupants == null:
		return
	dir._own.clear()
	var perils: Dictionary[int, bool] = {}
	var all: Dictionary[int, Dictionary] = dir.group.figures(dir.chars)
	for id: int in all:
		var occupant: int = int(all[id]["occupant"])
		if occupant < 0:
			continue
		dir._own[occupant] = id
		if bool(all[id]["certain"]) and GroupState.danger_rank(dir.group.member_of(id)) > 0:
			perils[occupant] = true
	for occupant: int in dir.occupants.views:
		dir.occupants.views[occupant].marks.set_peril(perils.has(occupant))

## A figure left the room (Room.Chars.Remove): one of the group's is remembered a moment, for the line about
## where it went, or the group's word of its new room, coming after.
static func on_occupant_removed(dir: CombatDirector, id: int, mob: Dictionary) -> void:
	if dir.group == null or not dir._own.has(id):
		return
	var member: int = dir._own[id]
	dir._own.erase(id)
	dir._gone[member] = {"at": CombatBlows.now_seconds(dir), "fought": RoomChars.in_combat(mob), "name": RoomOccupants.who(mob)}

## A line said someone left the room, and which way (RoomOccupants.departed): where that is one of the group, it
## is noted for their frame -- "fled" where they had tried to flee or were in a fight, else "left" -- and an arrow
## lies at that way out for as long.
static func on_departed(dir: CombatDirector, named: String, direction: String, ran: bool) -> void:
	if dir.group == null or dir.chars == null or named.is_empty():
		return
	var member: int = 0
	var fought: bool = false
	# Still in the room: the line came before the figure went.
	var here: Array[int] = []
	for occupant: int in dir.group.own_figures(dir.chars):
		if dir.chars.occupants.has(occupant) and RoomOccupants.who(dir.chars.occupants[occupant]) == named:
			here.append(occupant)
	if here.size() == 1 and sure_id(dir, named, dir.occupants.view_of(here[0]) if dir.occupants != null else null) == here[0]:
		member = dir.group.own_figures(dir.chars)[here[0]]
		fought = RoomChars.in_combat(dir.chars.occupants[here[0]]) or GroupState.being_fought(dir.chars, here[0])
	else:
		# Gone already: the one figure of that name that just left.
		var found: Array[int] = []
		for id: int in dir._gone:
			if str(dir._gone[id]["name"]) == named and CombatBlows.now_seconds(dir) - float(dir._gone[id]["at"]) <= GONE_SECONDS:
				found.append(id)
		if found.size() == 1 and here.is_empty():
			member = found[0]
			fought = bool(dir._gone[member]["fought"])
	if member == 0:
		return
	dir._gone.erase(member)
	dir.group.note_departure(member, direction, ran or fought)
	show_way(dir, direction)

## The group says member `id` is in another room now (Group.Update's `mapid`; SessionController.on_member_updated()),
## `direction` the way there from the player's room where the map has it as a neighbour, else "". Only where its
## figure just left and no line said which way: "fled east", or "fled" alone where it ran and the way is not known.
static func member_moved(dir: CombatDirector, id: int, direction: String) -> void:
	if dir.group == null or not dir._gone.has(id) or dir.group.departures.has(id):
		return
	var went: Dictionary = dir._gone[id]
	dir._gone.erase(id)
	if CombatBlows.now_seconds(dir) - float(went["at"]) > GONE_SECONDS:
		return
	var ran: bool = bool(went["fought"]) or (dir.occupants != null and RoomOccupantsHints.fleeing(dir.occupants, str(went["name"])))
	dir.group.note_departure(id, direction, ran)
	if dir.group.departures.has(id):
		show_way(dir, direction)

## Lays an arrow on the floor at the way out `direction`, pointing out, for as long as the frame says where the
## member went: one to a way, in the green of the group's ring. Nothing where the room has no such way.
static func show_way(dir: CombatDirector, direction: String) -> void:
	if dir.occupants == null or dir.group == null or not dir.occupants.doors.has(direction) or not dir.is_inside_tree():
		return
	var arrow: MeshInstance3D = dir._ways.get(direction)
	if arrow == null or not is_instance_valid(arrow):
		arrow = MeshInstance3D.new()
		arrow.name = "Way" + direction.capitalize()
		var head := ShapeLibrary.make_prism(Vector3(WAY_ARROW.y, WAY_ARROW.x, 0.02))
		arrow.mesh = head
		arrow.material_override = MaterialLibrary.standard(Color(CombatDirector.FRIEND_DEALS, 0.9), 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA)
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dir.add_child(arrow)
		dir._ways[direction] = arrow
	var door: Vector3 = dir.occupants.way_point(direction)
	var out := Vector3(door.x - dir.occupants.anchor.x, 0.0, door.z - dir.occupants.anchor.z)
	out = out.normalized() if out.length() > 0.1 else Vector3.FORWARD
	var scale_by: float = dir.occupants.room_scale
	# The prism's point is its +y: laid flat, pointing out of the room.
	arrow.global_transform = Transform3D(Basis(out.cross(Vector3.UP), out, Vector3.UP).scaled(Vector3.ONE * scale_by),
		door - out * WAY_INSIDE * scale_by + Vector3(0.0, WAY_LIFT, 0.0))
	dir._way_until[direction] = dir.group.following.now() + GroupState.DEPARTURE_SECONDS

## The ways out an arrow lies at now.
static func ways_shown(dir: CombatDirector) -> PackedStringArray:
	var shown: PackedStringArray = []
	for direction: String in dir._ways:
		if is_instance_valid(dir._ways[direction]):
			shown.append(direction)
	return shown

static func clear_ways(dir: CombatDirector, only_due: bool = false) -> void:
	for direction: String in dir._ways.keys():
		if only_due and dir.group != null and dir.group.following.now() < float(dir._way_until.get(direction, 0.0)):
			continue
		if is_instance_valid(dir._ways[direction]):
			dir._ways[direction].queue_free()
		dir._ways.erase(direction)
		dir._way_until.erase(direction)
