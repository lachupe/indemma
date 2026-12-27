class_name GroupState
extends Node

# The player's group, as MUME publishes it over GMCP and MMapper relays verbatim:
#
#     Group.Set     an array of members: the whole group, a HARD REPLACE (apply_set(), reconcile(); TODO 12.6)
#     Group.Add     one member
#     Group.Update  one member, carrying only what changed
#     Group.Remove  a bare number, the member's id
#
# This GMCP state is the one authoritative source of who is in the group and how they are: a Set makes `members`
# exactly its list (a member not in it is gone, a field not in it is absent, the order is its order), and Add, Update
# and Remove change one member on top of it. What a text line told on top (where a member went, note_departure()) is
# an overlay with an origin and a time, which the group's own word confirms or overrides (settle_overlays()).
#
# A member has an id and a name, and may carry a label, the name of the room it is in and MUME's
# id for that room (`mapid`), its position, its type, its three pools with their prompt words, and
# the affects MMapper's group panel knows, as true or false.
#
# The transcript's Group tab is written from here: one line when someone joins or leaves, and one
# when something about a member changes that a player would want to know -- a pool's word, where
# they are, how they stand, a spell or an ailment coming or going. A pool's figures alone are not
# news: they move with every blow, and the word is what says whether it matters. Nothing is read
# out of the prose.

signal member_joined(id: int, member: Dictionary)
signal member_updated(id: int, member: Dictionary, changed: PackedStringArray)
signal member_left(id: int, member: Dictionary)
signal group_reset
signal stands_changed
## One line for the Group tab.
signal event(text: String, kind: String)
## Where a member went is known, or no longer shown (note_departure(), TODO 12.3): the frames draw it.
signal departure_changed(id: int)

## The affects MMapper's group panel shows, as MUME names them, with how a line says each.
const AFFECTS: Dictionary[String, String] = {
	"ride": "riding", "sanctuary": "under sanctuary", "blind": "blind", "bashed": "bashed",
	"slept": "magically asleep", "poison": "poisoned", "wound": "bleeding", "hungry": "hungry",
	"thirsty": "thirsty", "snared": "snared", "waiting": "waiting",
}
const POOLS: Dictionary[String, String] = {"hp": "health", "mana": "mana", "mp": "moves"}

var members: Dictionary[int, Dictionary] = {}
## How many full snapshots (Group.Set) were taken in since the link came up, and when the last one was (now());
## -1.0 before any. MUME has no request for one (docs/current/session-and-protocol.md, "One source: the group in hard sync"): they come when MUME sends them,
## and MMapper replays its own to a client that attaches late.
var snapshots: int = 0
var forming: bool = false
var snapshot_at: float = -1.0
## The followers as one list for the HUD (TODO 12.0): the group's creatures here, merged with what MMapper's
## followers package of MMapper.Char tells of them and of those not in the group, once it sends one. It is handed
## that package here and is cleared with the group.
var following := FollowersState.new()
var _moves_heard_at: Dictionary[int, float] = {}

func _init() -> void:
	following.attach(self)
	_stood = _stands()
	member_joined.connect(func(_id: int, _member: Dictionary) -> void: _note_stands())
	member_updated.connect(func(_id: int, _member: Dictionary, _fields: PackedStringArray) -> void: _note_stands())
	member_left.connect(func(_id: int, _member: Dictionary) -> void: _note_stands())
	group_reset.connect(_note_stands)
	following.changed.connect(_note_stands)

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on_each([Protocol.GROUP_SET, Protocol.GROUP_ADD, Protocol.GROUP_UPDATE, Protocol.GROUP_REMOVE,
		Protocol.MMAPPER_CHAR_FOLLOWERS], receive)

func _hear_moves(id: int, fields: Dictionary) -> void:
	if fields.has("mp"):
		_moves_heard_at[id] = following.now()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.group_state")
	expire_stale_moves()
	FrameBudget.end(&"session.group_state")


func expire_stale_moves() -> void:
	for id: int in _moves_heard_at.keys():
		if not CharVitals.count_is_stale(_moves_heard_at[id], following.now()):
			continue
		_moves_heard_at.erase(id)
		if members.has(id) and CharVitals.outdate(members[id]):
			member_updated.emit(id, members[id], PackedStringArray([CharVitals.MOVES_OLD]))

func receive(package: String, payload: Variant) -> void:
	match package:
		Protocol.GROUP_SET:
			apply_set(payload if payload is Array else [])
		Protocol.GROUP_ADD:
			if payload is Dictionary:
				apply_add(payload)
		Protocol.GROUP_UPDATE:
			if payload is Dictionary:
				apply_update(payload)
		Protocol.GROUP_REMOVE:
			# Like Room.Chars.Remove, the payload is the bare id.
			if payload is float or payload is int:
				apply_remove(int(payload))
		Protocol.MMAPPER_CHAR_FOLLOWERS:
			following.receive(package, payload)

## A full snapshot: the group IS this list now (TODO 12.6). Not a merge and not a silent swap: what differs from
## what was known is said through the same signals a partial change uses, once the new state stands, so that
## everything derived (the followers' list, the frames, the picks, the danger marks, whom Rescue names, the figures)
## is read again from it; the same snapshot again is nothing at all.
func apply_set(list: Array) -> void:
	_moves_heard_at.clear()
	var wanted: Dictionary[int, Dictionary] = {}
	for item: Variant in list:
		if not item is Dictionary:
			continue
		var member: Dictionary = (item as Dictionary).duplicate(true)
		var id: int = int(member.get("id", 0))
		if id <= 0:
			continue
		wanted[id] = member
		_hear_moves(id, member)
	var first: bool = snapshots == 0
	snapshots += 1
	snapshot_at = following.now()
	var before: Dictionary[int, Dictionary] = members
	forming = first
	var report: Dictionary = reconcile(wanted)
	forming = false
	if first or not (report["left"] as Array).is_empty() or not (report["joined"] as Array).is_empty():
		var names: PackedStringArray = []
		for id: int in members:
			names.append(label_of(members[id]))
		event.emit("The group: " + ", ".join(names) if not names.is_empty() else "No group.", "group.list")
		return
	var updated: Dictionary = report["updated"]
	for id: int in updated:
		var news: String = describe_change(before[id], members[id], updated[id])
		if not news.is_empty():
			event.emit(news, "group.changed")

## Makes the group exactly `wanted` (id -> member, in the group's order) and says what that changed: member_left for
## everyone no longer in it, member_joined for everyone new, member_updated with the fields that differ -- one the
## snapshot no longer carries among them: nothing is kept from before --, then the overlays settled against it
## (settle_overlays()), then group_reset where who is in the group or their order changed. All of it after the new
## state stands, so a listener never reads half of it. Returns {"left", "joined": the ids, "updated": id -> the
## fields, "reordered"}; with nothing different nothing is touched and nothing is said.
func reconcile(wanted: Dictionary[int, Dictionary], announce_reset: bool = true) -> Dictionary:
	var before: Dictionary[int, Dictionary] = members
	var left: Array[int] = []
	var joined: Array[int] = []
	var updated: Dictionary[int, PackedStringArray] = {}
	var stayed_before: Array[int] = []
	var stayed_after: Array[int] = []
	for id: int in before:
		if wanted.has(id):
			stayed_before.append(id)
		else:
			left.append(id)
	for id: int in wanted:
		if not before.has(id):
			joined.append(id)
			continue
		stayed_after.append(id)
		var changed: PackedStringArray = fields_changed(before[id], wanted[id])
		if not changed.is_empty():
			updated[id] = changed
	var reordered: bool = stayed_before != stayed_after
	var report: Dictionary = {"left": left, "joined": joined, "updated": updated, "reordered": reordered}
	if left.is_empty() and joined.is_empty() and updated.is_empty() and not reordered:
		return report
	members = wanted
	assign_colours()
	for id: int in left:
		member_left.emit(id, before[id])
	for id: int in joined:
		member_joined.emit(id, members[id])
	var moved: Array[int] = []
	for id: int in updated:
		if "mapid" in updated[id]:
			moved.append(id)
		member_updated.emit(id, members[id], updated[id])
	settle_overlays(moved)
	if announce_reset and (not left.is_empty() or not joined.is_empty() or reordered):
		group_reset.emit()
	return report

## The fields in which `after` differs from `before`, those `after` no longer has included; `id` aside.
static func fields_changed(before: Dictionary, after: Dictionary) -> PackedStringArray:
	var changed: PackedStringArray = []
	for field: Variant in after:
		if str(field) != "id" and RoomChars.differs(before.get(field), after[field]):
			changed.append(str(field))
	for field: Variant in before:
		if str(field) != "id" and not after.has(field) and before[field] != null:
			changed.append(str(field))
	return changed

func apply_add(payload: Dictionary) -> void:
	var id: int = int(payload.get("id", 0))
	if id <= 0:
		return
	if members.has(id):
		apply_update(payload)
		return
	members[id] = payload.duplicate(true)
	_hear_moves(id, payload)
	assign_colours()
	member_joined.emit(id, members[id])
	event.emit("%s joins the group." % label_of(members[id]), "group.joined")

func apply_update(payload: Dictionary) -> void:
	var id: int = int(payload.get("id", 0))
	if id <= 0:
		return
	if not members.has(id):
		apply_add(payload)
		return
	var member: Dictionary = members[id]
	var before: Dictionary = member.duplicate(true)
	for field: Variant in payload:
		if str(field) != "id" and RoomChars.differs(member.get(field), payload[field]):
			member[field] = payload[field]
	for pool: String in POOLS:
		CharVitals.reconcile_pool(member, payload, pool)
	if not member.has("mp"):
		_moves_heard_at.erase(id)
	elif payload.has("mp"):
		_hear_moves(id, payload)
	elif RoomChars.differs(before.get("mapid"), member.get("mapid")):
		CharVitals.outdate(member)
		_moves_heard_at.erase(id)
	var changed: PackedStringArray = fields_changed(before, member)
	if changed.is_empty():
		return
	members[id] = member
	if "type" in changed:
		assign_colours()
	member_updated.emit(id, member, changed)
	if "mapid" in changed:
		var moved: Array[int] = [id]
		settle_overlays(moved)
	var news: String = describe_change(before, member, changed)
	if not news.is_empty():
		event.emit(news, "group.changed")

func apply_remove(id: int) -> void:
	if not members.has(id):
		return
	var member: Dictionary = members[id]
	members.erase(id)
	_moves_heard_at.erase(id)
	assign_colours()
	member_left.emit(id, member)
	settle_overlays()
	event.emit("%s leaves the group." % label_of(member), "group.left")

## Nothing is observed any more once the link is gone.
func clear() -> void:
	var nobody: Dictionary[int, Dictionary] = {}
	reconcile(nobody, false)
	for id: int in departures.keys():
		forget_departure(id)
	snapshots = 0
	snapshot_at = -1.0
	following.clear()
	_asked.clear()
	_moves_heard_at.clear()
	group_reset.emit()

## "Frodo: health hurt, now resting in The Prancing Pony", or "" when nothing worth a line changed.
static func describe_change(before: Dictionary, after: Dictionary, changed: PackedStringArray) -> String:
	var parts: PackedStringArray = []
	# A snapshot may leave a field out (fields_changed() names it then): the name is said only where there is one.
	if "name" in changed and not str(before.get("name", "")).is_empty() and not str(after.get("name", "")).is_empty():
		parts.append("now called %s" % str(after["name"]))
	for pool: String in POOLS:
		var was: String = pool_word(before, pool)
		var now: String = pool_word(after, pool)
		if not now.is_empty() and now != was:
			parts.append("%s %s" % [POOLS[pool], now])
	if "position" in changed and not str(after.get("position", "")).is_empty():
		parts.append(str(after["position"]))
	if ("room" in changed or "mapid" in changed) and not str(after.get("room", "")).is_empty():
		parts.append("in %s" % str(after["room"]))
	for affect: String in AFFECTS:
		if affect in changed:
			parts.append(("now " if bool(after.get(affect, false)) else "no longer ") + AFFECTS[affect])
	if "label" in changed:
		var text: String = label_word(after)
		if not text.is_empty():
			parts.append("labelled %s" % text)
	if parts.is_empty():
		return ""
	return "%s: %s" % [label_of(after), ", ".join(parts)]

## A pool's word: MUME's own where it sent one, otherwise the one its prompt would use.
static func pool_word(member: Dictionary, pool: String) -> String:
	var said: String = str(member.get(pool + "-string", ""))
	if not said.is_empty():
		return said.to_lower()
	var current: float = CharVitals.number(member.get(pool), -1.0)
	var maximum: float = CharVitals.number(member.get("max" + pool), -1.0)
	if current < 0.0 or maximum <= 0.0:
		return ""
	return CharVitals.word_for(pool, current, maximum)

## Whether a member is a creature rather than a player: a charmed, tamed or summoned follower, or a mount that was
## taken into the group (MUME's `type` "npc"). TODO 12.0.
static func is_npc(member: Dictionary) -> bool:
	return str(member.get("type", "")).to_lower() == "npc"

## The group's creatures, in the group's order.
func followers() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: int in members:
		if is_npc(members[id]):
			list.append(members[id])
	return list

# -- A colour per member (TODO 12.4) --------------------------------------------------------------
#
# Every member but the player has a colour of its own, the same on its frame and on its mark on the minimap. Plain
# Color data: what draws with it is the HUD's.

## The palette, in the order it is given out: the green of the ring the group's figures stand in first, then seven
## more that stay apart from one another, from the danger red and the player's white. No orange and no gold:
## the HUD's warning and title colours and the minimap's shops are those. Restrained: none is fully saturated.
const MEMBER_COLOURS: Array[Color] = [
	Color(0.47, 0.82, 0.56),  # green
	Color(0.71, 0.56, 0.95),  # violet
	Color(0.27, 0.78, 0.84),  # teal
	Color(0.94, 0.52, 0.74),  # pink
	Color(0.74, 0.86, 0.30),  # lime
	Color(0.42, 0.60, 0.97),  # blue
	Color(0.70, 0.50, 0.38),  # copper
	Color(0.80, 0.80, 0.88),  # pale slate
]
## No colour: the player's, and anyone's who is not in the group.
const NO_COLOUR := Color(0.0, 0.0, 0.0, 0.0)
## Which of the palette each member has, by id. Given in the group's order to whoever has none, the first one free;
## kept for as long as the member stays, whatever a snapshot reorders; free again once the member is gone. With more
## members than colours, the least used is shared.
var colour_slots: Dictionary[int, int] = {}

static func is_you(member: Dictionary) -> bool:
	return names_you(str(member.get("type", "")))

## Whether MUME's word for someone is "you" (a member's type, an owner, a rider, a speaker), in any case.
static func names_you(word: String) -> bool:
	return word.to_lower() == "you"

## The player's own member of the group (`type` "you"), or {}.
func own_member() -> Dictionary:
	for id: int in members:
		if is_you(members[id]):
			return members[id]
	return {}

## Whether the group has anyone but the player.
func has_company() -> bool:
	for id: int in members:
		if not is_you(members[id]):
			return true
	return false

func leader_member() -> Dictionary:
	var id: int = leader_id()
	if id == 0 or not members.has(id) or is_you(members[id]):
		return {}
	return members[id]

## Member `id`'s colour, or NO_COLOUR for the player and for nobody of the group.
func colour_of(id: int) -> Color:
	if not colour_slots.has(id) and members.has(id) and not is_you(members[id]):
		assign_colours()
	return MEMBER_COLOURS[colour_slots[id]] if colour_slots.has(id) else NO_COLOUR

## Holds the colours against the group as it stands: the gone give theirs back, the new take the first free.
func assign_colours() -> void:
	for id: int in colour_slots.keys():
		if not members.has(id) or is_you(members[id]):
			colour_slots.erase(id)
	for id: int in members:
		if colour_slots.has(id) or is_you(members[id]):
			continue
		var used: Array[int] = []
		used.resize(MEMBER_COLOURS.size())
		used.fill(0)
		for slot: int in colour_slots.values():
			used[slot] += 1
		colour_slots[id] = used.find(used.min())

## Short enough to stand beside a dot on the minimap: a player's name; a follower's label ("one"), else the last
## word of its name ("wolf" of "a black wolf").
static func map_name(member: Dictionary) -> String:
	if not is_npc(member):
		return RoomChars.bare_name(member)
	var word: String = label_word(member)
	if not word.is_empty():
		return word
	var words: PackedStringArray = RoomChars.bare_name(member).split(" ", false)
	return words[words.size() - 1] if not words.is_empty() else ""

## The group for the minimap, as plain data in the group's order, the player left out: each {"id", "name"
## (map_name()), "colour", "mapid" (MUME's id of the member's room, 0 where none is known), "follower"},
## and "leader": true on the one who leads (leader_id()), on nobody else.
func map_marks() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var leads: int = leader_id()
	for id: int in members:
		var member: Dictionary = members[id]
		if is_you(member):
			continue
		var mark: Dictionary = {"id": id, "name": map_name(member), "colour": colour_of(id),
			"mapid": int(CharVitals.number(member.get("mapid"), 0.0)), "follower": is_npc(member)}
		if id == leads:
			mark["leader"] = true
		list.append(mark)
	return list

# -- Which figure in the room is whom (TODO 12.1) -------------------------------------------------

## How a member was matched to its figure (figures()): by the label both carry; by its name, the one figure of
## that name; or, where every creature of that name in the room is one of the player's followers, by its place among
## them in MUME's order -- the figure is then one of the player's own, but which of them is not known.
const BY_LABEL: String = "label"
const BY_NAME: String = "name"
const BY_ORDER: String = "order"

## Whether `member` is in the player's room, as far as is known: true where either room is unknown. A follower's
## is FollowersState's to say (its package may know of one the group has no room for).
func in_room(member: Dictionary) -> bool:
	if is_npc(member):
		var entry: Dictionary = following.entry(int(member.get("id", 0)))
		if not entry.is_empty():
			return bool(entry["here"])
	var here: int = following.own_room()
	var there: int = int(CharVitals.number(member.get("mapid"), 0.0))
	return here <= 0 or there <= 0 or here == there

static func room_labels(mob: Dictionary) -> PackedStringArray:
	return RoomChars.labels_of(mob)

## Which of the room's figures (`chars`, Room.Chars) each member of the group and each follower is: the one place
## that says so, for the frames' pick, the orders and where the figures stand. By id -- a member's, or a follower's
## in FollowersState (negative for one that is not in the group) -- for everyone but the player:
##
##     occupant    the Room.Chars id of its figure, or -1: not in the room, or not known
##     by          BY_LABEL, BY_NAME, BY_ORDER, or "" for none
##     certain     whether that figure can only be this one (BY_LABEL, BY_NAME)
##     ambiguous   whether figures it could be are in the room and nothing tells which: nothing is guessed
##     candidates  the figures it could be, in MUME's order
##     follower    whether it is a follower (a creature) rather than a player of the group
##
## A player is the one figure of their name in the room (a player's before a creature's). A follower is, first,
## the creature carrying its label (Room.Chars' `labels`): of its name, else any, when exactly one does. Then by
## name among the creatures no label gave away, less those whose own labels are another's: the only one of its
## name while it is the only follower of that name left; where there are no more such creatures than such
## followers they are all the player's, and are handed out in order (BY_ORDER); where there are more, a wild one
## stands among them and none of them is matched. Nobody known to be in another room is matched.
func figures(chars: RoomChars) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	if chars == null:
		return found
	var by_name: Dictionary[String, Array] = {}
	for id: int in chars.order:
		if chars.occupants.has(id):
			var named: String = RoomChars.bare_name(chars.occupants[id]).to_lower()
			if not by_name.has(named):
				by_name[named] = []
			by_name[named].append(id)
	for id: int in members:
		var member: Dictionary = members[id]
		if is_npc(member) or str(member.get("type", "")).to_lower() == "you":
			continue
		var like: Array[int] = []
		if in_room(member):
			var all: Array = by_name.get(RoomChars.bare_name(member).to_lower(), [])
			for occupant: int in all:
				if RoomChars.is_player(chars.occupants[occupant]):
					like.append(occupant)
			if like.is_empty():
				like.assign(all)
		found[id] = _figure(like[0] if like.size() == 1 else -1, BY_NAME if like.size() == 1 else "", like, false)
	# The followers: those here, each with the creatures of its name.
	var waiting: Array[Dictionary] = []
	var claimed: Dictionary[int, bool] = {}
	for entry: Dictionary in following.list():
		if not FollowersState.bound(entry):
			continue
		var id: int = int(entry["id"])
		var like: Array[int] = []
		var named: String = RoomChars.bare_name(entry["member"]).to_lower()
		if bool(entry["here"]):
			for occupant: int in by_name.get(named, []):
				if not RoomChars.is_player(chars.occupants[occupant]):
					like.append(occupant)
			waiting.append({"id": id, "name": named, "label": str(entry["label"])})
		found[id] = _figure(-1, "", like, true)
	# By label: the one creature of its name carrying it, else the one creature in the room carrying it.
	for follower: Dictionary in waiting:
		var label: String = follower["label"]
		if label.is_empty():
			continue
		var carrying: Array[int] = []
		for occupant: int in found[int(follower["id"])]["candidates"]:
			if not claimed.has(occupant) and label in room_labels(chars.occupants[occupant]):
				carrying.append(occupant)
		if carrying.is_empty():
			for occupant: int in chars.order:
				if chars.occupants.has(occupant) and not claimed.has(occupant) and not RoomChars.is_player(chars.occupants[occupant]) \
						and label in room_labels(chars.occupants[occupant]):
					carrying.append(occupant)
		if carrying.size() == 1:
			claimed[carrying[0]] = true
			found[int(follower["id"])] = _figure(carrying[0], BY_LABEL, [carrying[0]], true)
			follower["done"] = true
	# By name, among what is left.
	var names: Array[String] = []
	for follower: Dictionary in waiting:
		if not follower.has("done") and not follower["name"] in names:
			names.append(follower["name"])
	for named: String in names:
		var left: Array[Dictionary] = []
		for follower: Dictionary in waiting:
			if not follower.has("done") and follower["name"] == named:
				left.append(follower)
		var free: Array[int] = []
		for occupant: int in by_name.get(named, []):
			if not claimed.has(occupant) and not RoomChars.is_player(chars.occupants[occupant]):
				free.append(occupant)
		for index: int in range(left.size()):
			var label: String = left[index]["label"]
			# A figure carrying labels that are not this follower's is another's.
			var like: Array[int] = []
			for occupant: int in free:
				var carried: PackedStringArray = room_labels(chars.occupants[occupant])
				if label.is_empty() or carried.is_empty() or label in carried:
					like.append(occupant)
			var id: int = int(left[index]["id"])
			# No more creatures of the name here than followers of it: they are all the player's, the first of them
			# the first follower's; a follower past the last figure has none. More: a wild one is among them.
			var mine: int = free[index] if free.size() <= left.size() and index < free.size() else -1
			if mine >= 0 and not mine in like:
				mine = -1
			if mine < 0:
				found[id] = _figure(-1, "", like, true)
			else:
				found[id] = _figure(mine, BY_NAME if free.size() == 1 and left.size() == 1 else BY_ORDER, free, true)
	return found

static func _figure(occupant: int, by: String, candidates: Array[int], follower: bool) -> Dictionary:
	return {"occupant": occupant, "by": by, "certain": by in [BY_LABEL, BY_NAME], "ambiguous": occupant < 0 and not candidates.is_empty(),
		"candidates": candidates, "follower": follower}

## The one entry of figures() for `id`, or one that says nothing is known.
func figure_of(chars: RoomChars, id: int) -> Dictionary:
	return figures(chars).get(id, _figure(-1, "", [], false))

## Whose figure `occupant` is: the id figures() has it under (a member's, or a follower's), or 0 for nobody of the
## group.
func whose_figure(chars: RoomChars, occupant: int) -> int:
	var all: Dictionary[int, Dictionary] = figures(chars)
	for id: int in all:
		if int(all[id]["occupant"]) == occupant:
			return id
	return 0

static func label_word(member: Dictionary) -> String:
	return RoomChars.label_text(member.get("label"))

static func label_of(member: Dictionary) -> String:
	var given: String = RoomChars.bare_name(member)
	if is_you(member):
		return "you" if given.is_empty() else given + " (you)"
	return given if not given.is_empty() else "someone"

# -- Friends in a fight (TODO 12.3) -------------------------------------------------------------
#
# What the fight shows of the group is decided here, once, from figures(): whose blow a blow is (blow_side(), for the
# tints of CombatDirector), who is in danger (danger_rank(), for the mark on a frame and on a figure), whom the one
# key would save (most_endangered(), for the fight line's "Rescue Sam"), where a member went (note_departure(), for
# "fled east" on a frame), and who leads (leader_id(), for whose call is shown large). Nothing here sends anything.

## MUME's words for hit points nearly gone, with how bad each is: the tiers the bars already paint as danger
## (VitalBar.grade(): pulsing red at "bad" and "awful", black at "dying").
const DANGER_TIERS: Dictionary[String, int] = {"bad": 1, "awful": 2, "dying": 3}
## A blow's side, as the group sees it: one of the group dealt it, or took it; "" for neither, and for the player's own.
const SIDE_DEALS: String = "deals"
const SIDE_TAKES: String = "takes"
## How long where a member went stays on their frame, in seconds of the followers' clock.
const DEPARTURE_SECONDS: float = 6.0

## Member id -> {"direction": "east", "fled": whether they ran from a fight, "at": when, by now(), "from": when it
## is first said, "origin": ORIGIN_LINE or ORIGIN_GROUP, "confirmed": whether the group has said they are in another
## room}. An overlay on the group's state, never part of it: settle_overlays() keeps or drops it.
var departures: Dictionary[int, Dictionary] = {}
## Where an overlay came from: a line of MUME's text (a `move_out`, a flee attempt) the group has not borne out yet;
## or the group's own word of the member's room, which it agrees with from the start.
const ORIGIN_LINE: String = "line"
const ORIGIN_GROUP: String = "group"
## How long a line's word stands against a group that still places the member in the player's room: the member's
## new room arrives after the line (FollowersState.LOST_AFTER is the same wait, for the same reason).
const SETTLE_SECONDS: float = 1.5

## How near death a member is: 0, or 1 to 3 for "bad", "awful" and "dying" (no hit points left is dying too). One
## who is dead is in no danger any more.
static func danger_rank(member: Dictionary) -> int:
	if member.is_empty() or str(member.get("position", "")).to_lower() == "dead":
		return 0
	var said: String = pool_word(member, "hp")
	if DANGER_TIERS.has(said):
		return DANGER_TIERS[said]
	var left: Variant = member.get("hp")
	return 3 if (left is float or left is int) and float(left) <= 0.0 else 0

## The member with `id`: one of the group, or FollowersState's member-shaped Dictionary for a follower that is not
## in the group; empty for neither.
func member_of(id: int) -> Dictionary:
	if members.has(id):
		return members[id]
	var entry: Dictionary = following.entry(id)
	return entry["member"] if not entry.is_empty() else {}

## Which of the room's figures are the player's own: Room.Chars id -> the id figures() has it under. A figure is
## in it where the matching gave it one -- by its label, by its name, or by its place among creatures that are all
## the player's --, and never where a wild creature of the name stands among them (`ambiguous`): nothing is guessed.
func own_figures(chars: RoomChars) -> Dictionary[int, int]:
	var own: Dictionary[int, int] = {}
	var all: Dictionary[int, Dictionary] = figures(chars)
	for id: int in all:
		var occupant: int = int(all[id]["occupant"])
		if occupant >= 0:
			own[occupant] = id
	return own

## Whose blow it is, for its tint: SIDE_TAKES where the one struck is of the group, SIDE_DEALS where the striker
## is, "" for a blow between strangers. `attacker` and `defender` are Room.Chars ids, -1 for the player or nobody;
## the player's own blows, dealt or taken, are never the group's (`with_player`). One of the group struck comes
## before one striking: that is the blow someone may have to answer.
func blow_side(chars: RoomChars, attacker: int, defender: int, with_player: bool = false) -> String:
	if with_player or chars == null:
		return ""
	var own: Dictionary[int, int] = own_figures(chars)
	if defender >= 0 and own.has(defender):
		return SIDE_TAKES
	if attacker >= 0 and own.has(attacker):
		return SIDE_DEALS
	return ""

static func being_fought(chars: RoomChars, occupant: int, buffer: String = "") -> bool:
	if chars == null or not chars.occupants.has(occupant):
		return false
	var named: String = RoomChars.bare_name(chars.occupants[occupant]).to_lower()
	if not named.is_empty() and RoomChars.bare_name({"name": buffer}).to_lower() == named:
		return true
	return not attackers(chars, occupant).is_empty()

static func attackers(chars: RoomChars, occupant: int) -> Array[int]:
	var found: Array[int] = []
	if chars == null or not chars.occupants.has(occupant):
		return found
	var named: String = RoomChars.bare_name(chars.occupants[occupant]).to_lower()
	for id: int in chars.order:
		if id == occupant or not chars.occupants.has(id):
			continue
		var target: Variant = chars.occupants[id].get("fighting")
		if (target is float or target is int) and int(target) == occupant:
			found.append(id)
		elif target is String and not named.is_empty() and RoomChars.bare_name({"name": target}).to_lower() == named:
			found.append(id)
	return found

static func fought_by_player(chars: RoomChars, occupant: int) -> bool:
	for id: int in attackers(chars, occupant):
		if RoomChars.is_player(chars.occupants[id]):
			return true
	return false

func fought(chars: RoomChars, buffer: String = "") -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if chars == null or not anyone_fights(chars, buffer):
		return found
	var all: Dictionary[int, Dictionary] = figures(chars)
	var held: String = RoomChars.bare_name({"name": buffer}).to_lower()
	var place: int = 0
	for id: int in all:
		place += 1
		var figure: Dictionary = all[id]
		if not bool(figure["certain"]) or int(figure["occupant"]) < 0:
			continue
		var member: Dictionary = member_of(id)
		var rank: int = danger_rank(member)
		var occupant: int = int(figure["occupant"])
		if not being_fought(chars, occupant, buffer):
			continue
		var word: String = chars.target_for(occupant)
		if word.is_empty():
			continue
		var on_it: bool = not held.is_empty() and RoomChars.bare_name(chars.occupants[occupant]).to_lower() == held
		found.append({"id": id, "occupant": occupant, "rank": rank, "title": RoomChars.title(member), "word": word,
			"follower": bool(figure["follower"]), "key": [-rank, 1 if bool(figure["follower"]) else 0, 0 if on_it else 1, place]})
	found.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one["key"] < other["key"])
	return found

static func anyone_fights(chars: RoomChars, buffer: String = "") -> bool:
	if not buffer.is_empty():
		return true
	for id: int in chars.occupants:
		if RoomChars.in_combat(chars.occupants[id]):
			return true
	return false

func endangered(chars: RoomChars, buffer: String = "") -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if chars == null or not anyone_in_danger():
		return found
	for one: Dictionary in fought(chars, buffer):
		if int(one["rank"]) > 0:
			found.append(one)
	return found

## Whether any member but the player is in danger at all: asked every frame, before the room's figures are matched.
## The group's creatures are members; of a follower outside the group no hit points are known.
func anyone_in_danger() -> bool:
	for id: int in members:
		if danger_rank(members[id]) > 0 and str(members[id].get("type", "")).to_lower() != "you":
			return true
	return false

## The first of endangered(), or empty with nobody to save.
func most_endangered(chars: RoomChars, buffer: String = "") -> Dictionary:
	var all: Array[Dictionary] = endangered(chars, buffer)
	return all[0] if not all.is_empty() else {}

## The member who leads the group; 0 while nobody is known to. First by MMapper's word of whom the player follows
## (FollowersState.leader, TODO 12.9; the user: "Following gives information on who leads."): the member of that
## name, or the player where it says the player leads. Else by MUME's own word in the group (a true `leader` on a
## member), which is all there is until MMapper sends the first, and where it names nobody of the group.
func leader_id() -> int:
	var group: Dictionary = following.group_leader
	if not group.is_empty() and not bool(group.get("grouped", false)):
		return 0
	var said: Dictionary = group if not group.is_empty() else following.leader
	if bool(said.get("you", false)):
		for id: int in members:
			if is_you(members[id]):
				return id
	elif not said.is_empty():
		var named: int = member_called(str(said.get("name", "")))
		if named != 0:
			return named
	for id: int in members:
		if members[id].get("leader") is bool and bool(members[id]["leader"]):
			return id
	return 0

const REMOVE: String = "remove"
const TRANSFER: String = "transfer"
const LEAVE: String = "leave"
const DISBAND: String = "disband"
const ASK_SECONDS: float = 5.0
const REMOVE_COMMAND: String = "group %s remove"
const TRANSFER_COMMAND: String = "group %s transfer"
const LEAVE_COMMAND: String = "group me"
const DISBAND_COMMAND: String = "group %s"
const ADD_COMMAND: String = "group %s"
var revision: int = 0
var _stood: Array = []
var _asked: Dictionary[String, Dictionary] = {}

func has_players() -> bool:
	for id: int in members:
		if not is_you(members[id]) and not is_npc(members[id]):
			return true
	return false

func you_lead() -> bool:
	var leads: int = leader_id()
	return leads != 0 and is_you(members.get(leads, {}))

func may_lead() -> bool:
	return leader_id() == 0 or you_lead()

static func name_words(name: String) -> PackedStringArray:
	var words: PackedStringArray = []
	var word: String = ""
	for ch: String in RoomChars.bare_name({"name": name}):
		if ch.to_lower() != ch.to_upper():
			word += ch
		elif not word.is_empty():
			words.append(word)
			word = ""
	if not word.is_empty():
		words.append(word)
	return words

static func command_word(name: String) -> String:
	var words: PackedStringArray = name_words(name)
	return words[0] if not words.is_empty() else ""

static func unique_word(name: String, others: PackedStringArray) -> String:
	var word: String = command_word(name)
	if word.is_empty():
		return ""
	var wanted: String = word.to_lower()
	for other: String in others:
		for one: String in name_words(other):
			if one.to_lower().begins_with(wanted):
				return ""
	return word

func names_besides(id: int) -> PackedStringArray:
	var names: PackedStringArray = []
	for other: int in members:
		if other != id:
			names.append(str(members[other].get("name", "")))
	return names

func add_word(name: String) -> String:
	var others: PackedStringArray = names_besides(0)
	var word: String = command_word(name).to_lower()
	for player: String in following.players:
		if command_word(player).to_lower() != word:
			others.append(player)
	return unique_word(name, others)

func add_command(name: String) -> String:
	var word: String = add_word(name)
	return ADD_COMMAND % word if not word.is_empty() else ""

static func room_add_command(keyword: String) -> String:
	return ADD_COMMAND % keyword if not keyword.is_empty() else ""

func group_offers(id: int) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	if not has_players() or not members.has(id):
		return offers
	var member: Dictionary = members[id]
	if is_npc(member):
		return offers
	var word: String = unique_word(str(member.get("name", "")), names_besides(id)).to_lower()
	if is_you(member):
		if not you_lead():
			offers.append(_offer(id, LEAVE, "Leave group", LEAVE_COMMAND, ""))
		if may_lead() and not word.is_empty():
			offers.append(_offer(id, DISBAND, "Disband group", DISBAND_COMMAND % word, ""))
		return offers
	if word.is_empty() or not may_lead():
		return offers
	offers.append(_offer(id, REMOVE, "Remove from group", REMOVE_COMMAND % word, word))
	offers.append(_offer(id, TRANSFER, "Make leader", TRANSFER_COMMAND % word, word))
	return offers

func _offer(id: int, kind: String, label: String, command: String, word: String) -> Dictionary:
	return {"id": id, "kind": kind, "label": label, "command": command, "name": word, "revision": revision,
		"waiting": group_waiting(kind, word), "by": "group", "confirm": kind == DISBAND}

func fresh_offer(offer: Dictionary) -> Dictionary:
	if int(offer.get("revision", -1)) != revision:
		return {}
	for current: Dictionary in group_offers(int(offer.get("id", 0))):
		if current["kind"] == offer.get("kind") and current["command"] == offer.get("command"):
			return current
	return {}

func _stands() -> Array:
	var ids: Array = members.keys()
	ids.sort()
	var names: Array = []
	for id: int in ids:
		names.append(str(members[id].get("name", "")))
	return [ids, names, leader_id()]

func _note_stands() -> void:
	var now_stands: Array = _stands()
	if now_stands == _stood:
		return
	_stood = now_stands
	revision += 1
	stands_changed.emit()

func group_asked(kind: String, word: String) -> void:
	_asked[kind + ":" + word] = {"at": following.now(), "revision": revision}

func group_waiting(kind: String, word: String) -> bool:
	var key: String = kind + ":" + word
	var wait: Dictionary = _asked.get(key, {})
	if wait.is_empty():
		return false
	if following.now() - float(wait["at"]) >= ASK_SECONDS or int(wait["revision"]) != revision:
		_asked.erase(key)
		return false
	return true

## The member of the group called `named`, a name with its group label already off ("*Gandalf the Grey*", "gandalf"), the
## player aside: its id, or 0. By the bare name, or by its first word where the line adds a title to it.
func member_called(named: String) -> int:
	var wanted: String = RoomChars.bare_name({"name": named}).to_lower()
	if wanted.is_empty():
		return 0
	for id: int in members:
		var member: Dictionary = members[id]
		if str(member.get("type", "")).to_lower() == "you":
			continue
		var given: String = RoomChars.bare_name(member).to_lower()
		if not given.is_empty() and (given == wanted or wanted.begins_with(given + " ")):
			return id
	return 0

## A member left the player's room towards `direction`; `fled` where they ran from a fight, and then the way may
## be unknown (""). Kept DEPARTURE_SECONDS for their frame ("fled east", "fled", "left east"). One who only walked
## out is said LEFT_AFTER later, and never where the player went too meanwhile (player_moved()): a group on the
## road leaves a room at every step.
const LEFT_AFTER: float = 0.5
func note_departure(id: int, direction: String, fled: bool) -> void:
	if (direction.is_empty() and not fled) or member_of(id).is_empty():
		return
	var away: bool = room_says(id) == 0
	departures[id] = {"direction": direction, "fled": fled, "at": following.now(), "from": following.now() + (0.0 if fled else LEFT_AFTER),
		"origin": ORIGIN_GROUP if away else ORIGIN_LINE, "confirmed": away}
	departure_changed.emit(id)

## What the group says of whether member `id` is in the player's room: 1 yes, 0 no, -1 where either room is unknown
## or `id` is no member of the group (a follower outside it has no room here).
func room_says(id: int) -> int:
	if not members.has(id):
		return -1
	var here: int = following.own_room()
	var there: int = int(CharVitals.number(members[id].get("mapid"), 0.0))
	if here <= 0 or there <= 0:
		return -1
	return 1 if here == there else 0

## Holds every overlay against the group's state as it stands now -- after a snapshot, a partial change, a member
## gone --, `moved` being the members whose room just changed:
##   - of one who is nobody's any more (not in the group, no follower): dropped;
##   - the group places them in another room: confirmed, and kept for its time;
##   - the group places them in the player's room: overridden and dropped where their room just changed, where the
##     group had confirmed them away before, or where the note is older than SETTLE_SECONDS; a younger one stands,
##     since the line comes before the group's word of the new room;
##   - the group says nothing of a room: kept for its time.
func settle_overlays(moved: Array[int] = []) -> void:
	for id: int in departures.keys():
		if member_of(id).is_empty():
			forget_departure(id)
			continue
		var went: Dictionary = departures[id]
		match room_says(id):
			0:
				went["confirmed"] = true
			1:
				if id in moved or bool(went.get("confirmed", false)) or following.now() - float(went["at"]) >= SETTLE_SECONDS:
					forget_departure(id)

## The player is in another room now: where anyone went from the last one is said no longer.
func player_moved() -> void:
	for id: int in departures.keys():
		forget_departure(id)

func forget_departure(id: int) -> void:
	if departures.has(id):
		departures.erase(id)
		departure_changed.emit(id)

## Where member `id` went, while it is still to be shown: {"direction", "fled", "at"}, or empty.
func departure_of(id: int) -> Dictionary:
	if not departures.has(id):
		return {}
	var went: Dictionary = departures[id]
	return went if following.now() >= float(went["from"]) and following.now() - float(went["at"]) < DEPARTURE_SECONDS else {}

## "fled east", "left east", or "" with nothing to say.
func departure_words(id: int) -> String:
	var went: Dictionary = departure_of(id)
	if went.is_empty():
		return ""
	return ("%s %s" % ["fled" if bool(went["fled"]) else "left", went["direction"]]).strip_edges()

## Drops what is no longer shown, and says when the next one ends (INF for none): the frames ask.
func departures_due() -> float:
	var due: float = INF
	for id: int in departures.keys():
		var until: float = float(departures[id]["at"]) + DEPARTURE_SECONDS
		if until <= following.now():
			departures.erase(id)
		else:
			# One not said yet is due when it is; one said, when it ends.
			var from: float = float(departures[id]["from"])
			due = minf(due, from if from > following.now() else until)
	return due
