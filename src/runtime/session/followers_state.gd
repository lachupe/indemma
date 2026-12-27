class_name FollowersState
extends RefCounted

# The player's followers (TODO 12.0, step 4): the charmed, tamed and summoned creatures and the led mount, as ONE
# list for the HUD, from two sources:
#
#   - GMCP `Group` (GroupState): a follower taken into the group is a member of `type` "npc", with its hit points,
#     position, label and room (`mapid`). What the client had before this class, and all it has until MMapper sends
#     the package below.
#   - MMapper's followers package of MMapper.Char (Protocol.MMAPPER_CHAR_FOLLOWERS; the spec's "who follows the
#     character and takes its orders"): the whole list at each change, from MUME's own lines. It knows a follower
#     that is not in the group, a refusal ("You failed to control X."), one left behind ("ACK! X didn't follow
#     you"), a bond ended and a death, and the answer to each `order` (`reply`).
#
# This is the one place that answers "what state is this follower in, and can it be ordered": GroupFrames' block
# and OrderBar ask here and nowhere else. TODO 8.13's action model (what blocks each action, docs/current/session-and-protocol.md, "Action rules")
# will slot in under this interface -- can_order() is where its rules will be asked -- without the HUD changing.
#
# An entry (list(), entry(), by_label()):
#
#     id            the Group member's id for a grouped follower; a negative number of this class's own for one
#                   only the package knows. current_id() follows a follower from one to the other.
#     name, label   MUME's name ("a mother eagle") and the player's label for it ("one", or "")
#     kind          the package's: charmie, mount, summoned, unknown; "" without the package
#     grouped       whether it is a member of the group
#     member        the Group member, or for an ungrouped one a Dictionary of the same shape (id, name, label, type)
#     here          whether it is in the player's room, as far as is known
#     state         following | refusing | lost | left | dead (below)
#     said          the package's own state word, "" for a follower it does not list
#     refusals      how many orders it refused in the last REFUSALS_SECONDS: the stand-in for the charm's age, since
#                   MUME tells no expiry
#     refused       whether a refusal is fresh (REFUSED_SECONDS), for the frame's "refused"
#     fade          1, or for one that left or died its share of FADE_SECONDS still to go
#     since, last_order, last_refused   the package's, only where known
#
# Merging. A package entry and a Group creature are one follower when they carry the same label; else when they
# have the same name (article off, any case) and their labels do not contradict, in order, preferring among
# several of a name the one whose room agrees with the package's `here`. A pairing once made is kept while both
# exist and still fit, so that two wolves do not swap lines. Grouped followers stand in the group's order; the
# ungrouped ones after them, in the package's.
#
# State. `left` and `dead` are in one package message: the follower is kept FADE_SECONDS for the frame to fade out,
# then dropped (tick()). A mount's `left` is the mounting ("A trained horse stops following you."), no loss: it is
# dropped at once, and the R badge has it. `lost` is the package's own (left behind, the player's death), or a
# follower out of the player's room for LOST_AFTER seconds: a grouped one by its `mapid` against the player's,
# which beats the package's `here` where both rooms are known (`here` is not corrected after a flight or a
# teleport), an ungrouped one by the package's `here`. The wait keeps a walk from flickering, since the follower's
# room arrives after the player's. `refusing` is the package's, until the next order it takes.
#
# Without the package nothing is known but the group: the list is GroupState.followers(), same ids, same order,
# every one `following`, or `lost` by its `mapid`; no refusals, no fading, no replies.
#
# GroupState owns one (GroupState.following), hands it the package and clears it with the group, which the
# explorer clears when the link goes or the character leaves the game. The clock is seconds from anywhere, only
# differences are read; a test replaces it. Nothing here sends a command, and nothing was seen live.

# The other side of following (TODO 12.9) is in the same package, where MMapper sends it (its `follow-leader`
# work; docs/specs/mmapper_frontend_protocol_spec.md): `following` (whom the player follows), `leader` ({name,
# you}), `players` (the players following the player) and `protect` ({protecting: [names]}). They are kept here as
# they come (followed, leader, players, protecting) and never guessed: `bonds_known` is false until a package
# carried one of them, `protect_known` until one carried `protect`. bond_offers() is the one place that says what
# can be asked of a player (Follow, Stop following, Protect, Stop protecting, Abandon) and with which command; asked() notes
# a command that went, and waiting() holds until the field changes, MMapper reports MUME's refusal (refused()) or
# BOND_SECONDS pass. Nothing here sends.

## The list changed: a package, the group, or tick() dropping a follower that left; or what is known of whom the
## player follows, who leads and whom the player protects, or a wait for one of those ending.
signal changed
## A follower MUME says the player lost ("ACK! A pack horse didn't follow you, you lost him.", TODO G.11), once, as it
## turns lost in the package: its name as MUME wrote it.
signal left_behind(name: String)
## MUME answered an `order`: {order, who, result, failed (the names that refused), ids (their entries' ids)}.
signal reply(answer: Dictionary)

const FOLLOWING: String = "following"
const REFUSING: String = "refusing"
const LOST: String = "lost"
const LEFT: String = "left"
const DEAD: String = "dead"
const STATES: PackedStringArray = [FOLLOWING, REFUSING, LOST, LEFT, DEAD]
const RESULTS: PackedStringArray = ["ok", "failed", "none-here", "syntax", "asleep"]
const KINDS: PackedStringArray = ["charmie", "mount", "summoned", "unknown"]
## The mount's kind, and the kinds that take orders whether or not they are in the group.
const MOUNT: String = "mount"
const ORDERED_KINDS: PackedStringArray = ["charmie", "summoned"]
## How long a follower that left or died is still listed, fading.
const FADE_SECONDS: float = 3.0
## How long a refusal is fresh.
const REFUSED_SECONDS: float = 6.0
## How long a refusal counts.
const REFUSALS_SECONDS: float = 300.0
## How long a follower is out of the player's room before it is called lost.
const LOST_AFTER: float = 1.5

## The actions on a player (bond_offers()), and how long one waits for MUME's word.
const FOLLOW: String = "follow"
const UNFOLLOW: String = "unfollow"
const PROTECT: String = "protect"
const UNPROTECT: String = "unprotect"
const ABANDON: String = "abandon"
const BOND_SECONDS: float = 5.0
## MUME's commands (MMapper's follow-leader notes, "Commands for the client's actions", from the player's logs:
## `fol grayelf` -> "You now follow Grayelf." log-2005.09.02-23.20.17.txt:22833; `follow self` -> "You will not
## follow anyone else now." log-2005.11.03-21.45.23.txt:5425; `protect b` -> "You will now try to protect X."
## log-2005.09.15-21.01.17.txt:156, and the same again -> "You will no longer try to protect X."
## log-2005.11.17-17.17.33.txt:83438: `protect <name>` is a switch).
const FOLLOW_COMMAND: String = "follow %s"
const UNFOLLOW_COMMAND: String = "follow self"
const PROTECT_COMMAND: String = "protect %s"
const ABANDON_COMMAND: String = "drop %s"
## MUME's refusals, as a line holds them: a wait of that kind ends at once.

## Seconds now; a test replaces it.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.seconds
## Whether a package carried the fields of following (`players` is always in one that has them).
var bonds_known: bool = false
## Whom the player follows ("Grayelf"), "" for nobody or not known.
var followed: String = ""
## Who leads: {} while nobody is known to, {"you": true} for the player, {"name": X, "you": false}.
var leader: Dictionary = {}
## Who leads the player's group by MUME's group sentences (MMapper's `groupLeader`, FEAT.681): {} until one was read,
## {"grouped": false} for no group, {"grouped": true, "you": true}, {"grouped": true, "name": X, "you": false}.
var group_leader: Dictionary = {}
## The players following the player, in the order they began.
var players: PackedStringArray = []
## Whom the player said it will try to protect; and whether a package said so at all (MMapper leaves `protect` out
## until a line of the session stated it).
var protecting: PackedStringArray = []
var protect_known: bool = false
var beckoned_by: String = ""
## What was asked and is not answered yet: "follow" or "protect:<name, lower case>" -> {"at", "was", "kind", "name"}.
var _asked: Dictionary[String, Dictionary] = {}
## Whether the package has arrived: until then (and after clear()) the group is all there is.
var has_package: bool = false
var group: GroupState
## MUME's id for the player's room from MMapper's position, 0 while unknown; the "you" member's own comes first.
var player_room: int = 0

## The package's followers still bound, in its order: {uid, name, bare, label, kind, here, state} and since,
## lastOrder, lastRefused where it said them.
var _package: Array[Dictionary] = []
var _next_uid: int = -1
## Package uid -> the Group member it is paired with.
var _pairs: Dictionary[int, int] = {}
## An id a follower had -> the id it has now (grouped since, or no longer).
var _alias: Dictionary[int, int] = {}
## Package uid -> when it refused, by clock().
var _refusals: Dictionary[int, PackedFloat64Array] = {}
## The followers that left or died, as their entries were, with `until` and `index`.
var _ghosts: Array[Dictionary] = []
## Entry id -> since when it has been out of the player's room.
var _away_since: Dictionary[int, float] = {}

func attach(group_state: GroupState) -> void:
	group = group_state
	group.member_joined.connect(func(_id: int, member: Dictionary) -> void: _group_changed(member))
	group.member_updated.connect(func(_id: int, member: Dictionary, _fields: PackedStringArray) -> void: _group_changed(member))
	group.member_left.connect(func(_id: int, member: Dictionary) -> void: _group_changed(member))
	group.group_reset.connect(func() -> void:
		_live(now())
		changed.emit())

func receive(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_CHAR_FOLLOWERS and payload is Dictionary:
		take_package(payload)

func now() -> float:
	return float(clock.call())

# -- Reading ------------------------------------------------------------------------------------

## The followers: the grouped ones in the group's order, then the ungrouped, with those that just left or died
## where they stood. Copies, but for `member`, which is the group's own.
func list() -> Array[Dictionary]:
	var at: float = now()
	var entries: Array[Dictionary] = _live(at)
	for ghost: Dictionary in _ghosts:
		var left: float = float(ghost["until"]) - at
		if left <= 0.0:
			continue
		var copy: Dictionary = ghost.duplicate()
		copy["fade"] = clampf(left / FADE_SECONDS, 0.0, 1.0)
		entries.insert(mini(int(ghost["index"]), entries.size()), copy)
	return entries

## The entry with `id`, or an empty Dictionary.
func entry(id: int) -> Dictionary:
	if id == 0:
		return {}
	for item: Dictionary in list():
		if int(item["id"]) == id:
			return item
	return {}

## The follower carrying `label`, or an empty Dictionary; one that left or died is not found.
func by_label(label: String) -> Dictionary:
	var wanted: String = label.strip_edges().to_lower()
	if wanted.is_empty():
		return {}
	for item: Dictionary in list():
		if str(item["label"]) == wanted and bound(item):
			return item
	return {}

## The id the follower that had `id` has now: a grouped one's member id, an ungrouped one's own; `id` itself
## where nothing changed.
func current_id(id: int) -> int:
	_live(now())
	return int(_alias.get(id, id))

## Whether an entry is a follower still bound: not one fading out.
static func bound(item: Dictionary) -> bool:
	return not item.is_empty() and not str(item.get("state", "")) in [LEFT, DEAD]

## Whether an entry is a follower that takes orders at all: a charmed or summoned creature -- a creature of the
## group, or one the package calls a charmie or summoned -- still bound. Never a mount, ridden or led (kind
## `mount`: "You have no loyal subjects here." is MUME's answer to an order with only a horse following), and
## never one the package cannot name the kind of while it is not in the group. The players who follow are not
## in this list at all (`players`).
static func takes_orders(item: Dictionary) -> bool:
	if not bound(item):
		return false
	var kind: String = str(item.get("kind", ""))
	return kind in ORDERED_KINDS or (kind != MOUNT and bool(item.get("grouped", false)))

## Whether an entry is a follower to order now: one that takes orders and is with the player, following or
## refusing; not one lost (left behind, or out of the player's room for LOST_AFTER seconds).
static func with_player(item: Dictionary) -> bool:
	return takes_orders(item) and str(item.get("state", "")) in [FOLLOWING, REFUSING]

func state_of(id: int) -> String:
	return str(entry(id).get("state", ""))

func is_here(id: int) -> bool:
	return bool(entry(id).get("here", false))

## Whether an order can reach this follower: it is bound, and in the player's room as far as is known. TODO 8.13's
## rules (asleep, bashed, fighting) will be asked here.
func can_order(id: int) -> bool:
	var item: Dictionary = entry(id)
	return bound(item) and bool(item["here"])

## Whether there are followers and every one of them is lost.
func all_lost() -> bool:
	var any: bool = false
	for item: Dictionary in list():
		if not bound(item):
			continue
		if str(item["state"]) != LOST:
			return false
		any = true
	return any

## MUME's id for the player's room: the "you" member's `mapid`, else MMapper's position, else 0.
func own_room() -> int:
	if group != null:
		for id: int in group.members:
			var member: Dictionary = group.members[id]
			if str(member.get("type", "")).to_lower() == "you":
				var said: int = int(CharVitals.number(member.get("mapid"), 0.0))
				if said > 0:
					return said
	return player_room

func set_player_room(id: int) -> void:
	if id != player_room:
		player_room = id
		_live(now())
		changed.emit()

## When the list next changes by itself: now while a follower fades, the end of a fresh refusal, of a refusal's
## count or of the wait before `lost`; INF when nothing is due.
func next_change_at() -> float:
	var at: float = now()
	if not _ghosts.is_empty():
		return at
	var due: float = INF
	for key: String in _asked:
		due = minf(due, float(_asked[key]["at"]) + BOND_SECONDS)
	for item: Dictionary in _live(at):
		var id: int = int(item["id"])
		if _away_since.has(id) and str(item["state"]) != LOST:
			due = minf(due, float(_away_since[id]) + LOST_AFTER)
	for uid: int in _refusals:
		var times: PackedFloat64Array = _refusals[uid]
		if times.is_empty():
			continue
		if times[-1] + REFUSED_SECONDS > at:
			due = minf(due, times[-1] + REFUSED_SECONDS)
		due = minf(due, times[0] + REFUSALS_SECONDS)
	return due

## Drops what time has ended: the followers that faded out, the refusals too old to count.
func tick() -> void:
	var at: float = now()
	var different: bool = false
	for key: String in _asked.keys():
		if float(_asked[key]["at"]) + BOND_SECONDS <= at:
			_asked.erase(key)
			different = true
	for index: int in range(_ghosts.size() - 1, -1, -1):
		if float(_ghosts[index]["until"]) <= at:
			_ghosts.remove_at(index)
			different = true
	for uid: int in _refusals.keys():
		var times: PackedFloat64Array = _refusals[uid]
		while not times.is_empty() and times[0] + REFUSALS_SECONDS <= at:
			times.remove_at(0)
			different = true
		if times.is_empty():
			_refusals.erase(uid)
		else:
			_refusals[uid] = times
	if different:
		changed.emit()

# -- The package --------------------------------------------------------------------------------

## One followers package, whole. The first after clear() may be a replay: a follower it shows refusing refused at
## a time not known, which is neither counted nor fresh.
func take_package(payload: Dictionary) -> void:
	if not payload.get("followers") is Array:
		return
	var first: bool = not has_package
	has_package = true
	var bonds_differ: bool = take_bonds(payload)
	var at: float = now()
	var before: Array[Dictionary] = _package
	var said: Array[Dictionary] = []
	var lost_now: PackedStringArray = []
	var from: int = 0
	for item: Variant in payload["followers"]:
		if not item is Dictionary or not (item as Dictionary).get("name") is String:
			continue
		var given: Dictionary = item
		var name: String = str(given["name"]).strip_edges()
		var bare: String = RoomChars.bare_name({"name": name}).to_lower()
		if bare.is_empty():
			continue
		var state: String = str(given.get("state", FOLLOWING)).to_lower()
		var kind: String = str(given.get("kind", "unknown")).to_lower()
		var follower: Dictionary = {
			"name": name, "bare": bare,
			"label": RoomChars.label_text(given.get("label")),
			"kind": kind if kind in KINDS else "unknown",
			"here": bool(given["here"]) if given.get("here") is bool else state != LOST,
			"state": state if state in STATES else FOLLOWING,
		}
		if given.get("since") is float or given.get("since") is int:
			follower["since"] = float(given["since"])
		for key: String in ["lastOrder", "lastRefused"]:
			if given.get(key) is String:
				follower[key] = str(given[key])
		# Whose entry this was in the message before: the list keeps its order and only loses entries or gains
		# them at its end, so the next one of that name from where the last match stood, its label the same first.
		var was: int = _find_before(before, from, bare, str(follower["label"]))
		if not first and follower["state"] == LOST and (was < 0 or str(before[was]["state"]) != LOST):
			lost_now.append(name)
		if was >= 0:
			follower["uid"] = before[was]["uid"]
			from = was + 1
			if before[was].get("since") != follower.get("since"):
				_refusals.erase(int(follower["uid"]))
			elif not first and follower["state"] == REFUSING and before[was]["state"] != REFUSING:
				follower["refused_now"] = true
		else:
			follower["uid"] = _next_uid
			_next_uid -= 1
			if not first and follower["state"] == REFUSING:
				follower["refused_now"] = true
		said.append(follower)
	var answer: Dictionary = _answer_of(payload.get("reply"), said)
	for uid: Variant in answer.get("uids", []):
		for follower: Dictionary in said:
			if follower["uid"] == uid:
				follower["refused_now"] = true
	for follower: Dictionary in said:
		if follower.erase("refused_now"):
			var times: PackedFloat64Array = _refusals.get(int(follower["uid"]), PackedFloat64Array())
			times.append(at)
			_refusals[int(follower["uid"])] = times
	for lost: String in lost_now:
		left_behind.emit(lost)
	# Those that left or died are in this message alone: their entries as they stand now are kept to fade.
	_package = said
	var merged: Array[Dictionary] = _live(at)
	var kept: Array[Dictionary] = []
	var different: bool = first or said.size() != before.size()
	for follower: Dictionary in said:
		if not str(follower["state"]) in [LEFT, DEAD]:
			kept.append(follower)
			continue
		different = true
		var uid: int = int(follower["uid"])
		# A mount's `left` is the player mounting it: no loss.
		if not (follower["state"] == LEFT and follower["kind"] == "mount"):
			for index: int in range(merged.size()):
				if int(merged[index]["uid"]) == uid:
					var ghost: Dictionary = merged[index].duplicate(true)
					ghost["until"] = at + FADE_SECONDS
					ghost["index"] = index
					ghost["here"] = false
					ghost["refused"] = false
					_ghosts.append(ghost)
		_alias.erase(uid)
		_alias.erase(int(_pairs.get(uid, 0)))
		_pairs.erase(uid)
		_refusals.erase(uid)
	_package = kept
	if not different:
		for index: int in range(kept.size()):
			different = different or kept[index] != before[index]
	if different or bonds_differ or not answer.is_empty():
		changed.emit()
	if not answer.is_empty():
		var ids: Array[int] = []
		for uid: Variant in answer["uids"]:
			ids.append(int(_pairs.get(int(uid), int(uid))))
		answer.erase("uids")
		answer["ids"] = ids
		reply.emit(answer)

## The link went away or the character left the game: nothing observed outlives it, and the group is all there is
## again until the package comes.
func clear() -> void:
	_package = []
	_pairs.clear()
	_alias.clear()
	_refusals.clear()
	_ghosts.clear()
	_away_since.clear()
	has_package = false
	bonds_known = false
	followed = ""
	leader = {}
	group_leader = {}
	players = PackedStringArray()
	protecting = PackedStringArray()
	protect_known = false
	beckoned_by = ""
	_asked.clear()
	changed.emit()

# -- Following, the leader, protect (TODO 12.9) -------------------------------------------------

## A name as two are compared: decoration and article off, lower case.
static func plain(name: String) -> String:
	return RoomChars.bare_name({"name": name}).to_lower()

static func _names(given: Variant) -> PackedStringArray:
	var names: PackedStringArray = []
	if given is Array:
		for name: Variant in given:
			if name is String and not (name as String).strip_edges().is_empty():
				names.append((name as String).strip_edges())
	return names

## The package's fields of following, as they are; a package without any of them (an MMapper before them) says
## nothing and leaves what is known. Says whether anything differs, a wait ended by it included.
func take_bonds(payload: Dictionary) -> bool:
	if not (payload.has("players") or payload.has("following") or payload.has("leader") or payload.has("protect")):
		return false
	var was: Array = [bonds_known, followed, leader, group_leader, players, protecting, protect_known]
	bonds_known = true
	followed = str(payload["following"]).strip_edges() if payload.get("following") is String else ""
	leader = {}
	if payload.get("leader") is Dictionary:
		var said: Dictionary = payload["leader"]
		var name: String = str(said["name"]).strip_edges() if said.get("name") is String else ""
		if said.get("you") is bool and bool(said["you"]):
			leader = {"you": true}
		elif not name.is_empty():
			leader = {"name": name, "you": false}
	group_leader = {}
	if payload.get("groupLeader") is Dictionary:
		var group: Dictionary = payload["groupLeader"]
		var head: String = str(group["name"]).strip_edges() if group.get("name") is String else ""
		if not (group.get("grouped") is bool and bool(group["grouped"])):
			group_leader = {"grouped": false}
		elif group.get("you") is bool and bool(group["you"]):
			group_leader = {"grouped": true, "you": true}
		elif not head.is_empty():
			group_leader = {"grouped": true, "name": head, "you": false}
	players = _names(payload.get("players"))
	if payload.get("protect") is Dictionary:
		protect_known = true
		protecting = _names((payload["protect"] as Dictionary).get("protecting"))
	if follows(beckoned_by):
		beckoned_by = ""
	var differ: bool = was != [bonds_known, followed, leader, group_leader, players, protecting, protect_known]
	for key: String in _asked.keys():
		if _asked[key]["was"] != _stands(key):
			_asked.erase(key)
			differ = true
	return differ

## Whether the player follows `name`, as far as is known.
func follows(name: String) -> bool:
	return not followed.is_empty() and plain(followed) == plain(name)

## Whether `name` is among the players following the player, as far as is known.
func followed_by(name: String) -> bool:
	var wanted: String = plain(name)
	for other: String in players:
		if plain(other) == wanted:
			return true
	return false

## Whether the player said it will try to protect `name`, as far as is known.
func protects(name: String) -> bool:
	var wanted: String = plain(name)
	for other: String in protecting:
		if plain(other) == wanted:
			return true
	return false

static func _key(kind: String, name: String) -> String:
	if kind == ABANDON:
		return "abandon:" + plain(name)
	return "follow" if kind in [FOLLOW, UNFOLLOW] else "protect:" + plain(name)

## What the field a wait hangs on says now.
func _stands(key: String) -> Variant:
	if key == "follow":
		return plain(followed)
	if key.begins_with("abandon:"):
		return followed_by(key.trim_prefix("abandon:"))
	return protects(key.trim_prefix("protect:"))

## What can be asked about the player called `name`, each {"kind", "label", "command", "name", "waiting"}: Follow,
## or Stop following for the one followed (both while it is not known whom the player follows); Protect or Stop
## protecting for a `member` of the group alone (MUME: "You can only protect those in your group."), `protect
## <name>` being a switch. None while the player is fighting them (`fought`), and none for no name. The caller
## leaves out creatures and the player. One command each, sent by whoever offers it at a click or a key, never by
## itself.
func bond_offers(name: String, member: bool, fought: bool = false) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var words: PackedStringArray = RoomChars.bare_name({"name": name}).split(" ", false)
	if words.is_empty() or fought:
		return offers
	var shown: String = words[0]
	var word: String = shown.to_lower()
	var kinds: Array[String] = [FOLLOW, UNFOLLOW]
	if follows(name):
		kinds.erase(FOLLOW)
	elif bonds_known:
		kinds.erase(UNFOLLOW)
	if member:
		kinds.append(UNPROTECT if protects(name) else PROTECT)
	if followed_by(name):
		kinds.append(ABANDON)
	for kind: String in kinds:
		var label: String = "Follow %s" % shown
		var command: String = FOLLOW_COMMAND % word
		match kind:
			UNFOLLOW:
				label = "Stop following"
				command = UNFOLLOW_COMMAND
			PROTECT:
				label = "Protect %s" % shown
				command = PROTECT_COMMAND % word
			UNPROTECT:
				label = "Stop protecting %s" % shown
				command = PROTECT_COMMAND % word
			ABANDON:
				label = "Abandon %s" % shown
				command = ABANDON_COMMAND % word
		offers.append({"kind": kind, "label": label, "command": command, "name": name, "waiting": waiting(kind, name)})
	return offers

func creature_offers(name: String, target: String, fought: bool = false) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var shown: String = RoomChars.title({"name": name})
	if shown.is_empty() or target.is_empty() or fought:
		return offers
	var kind: String = UNFOLLOW if follows(name) else FOLLOW
	offers.append({"kind": kind, "label": "Stop following" if kind == UNFOLLOW else "Follow %s" % shown,
		"command": UNFOLLOW_COMMAND if kind == UNFOLLOW else FOLLOW_COMMAND % target, "name": name,
		"waiting": waiting(kind, name)})
	return offers

func beckon(name: String) -> void:
	if name.is_empty():
		return
	beckoned_by = name
	changed.emit()

func forget_beckon(chars: RoomChars) -> void:
	for id: int in chars.occupants:
		if plain(str(chars.occupants[id].get("name", ""))) == plain(beckoned_by):
			return
	beckoned_by = ""

## A command of an offer went to MUME: it waits for the field to change, a refusal or BOND_SECONDS.
func asked(kind: String, name: String) -> void:
	var key: String = _key(kind, name)
	_asked[key] = {"at": now(), "was": _stands(key), "kind": kind, "name": name}
	changed.emit()

## Whether an offer of this kind for `name` still waits for MUME's word: nothing more is sent meanwhile.
func waiting(kind: String, name: String) -> bool:
	var wait: Dictionary = _asked.get(_key(kind, name), {})
	return not wait.is_empty() and now() - float(wait["at"]) < BOND_SECONDS

## What is being waited for about `name`: FOLLOW (asked to be followed), PROTECT or UNPROTECT; "" for nothing.
func waiting_word(name: String) -> String:
	var wanted: String = plain(name)
	for key: String in _asked:
		var wait: Dictionary = _asked[key]
		if plain(str(wait["name"])) == wanted and wait["kind"] != UNFOLLOW and now() - float(wait["at"]) < BOND_SECONDS:
			return str(wait["kind"])
	return ""

## MMapper.Char.Refused with action follow or protect ends the wait it answers (unwilling, sent-away, loop,
## not-grouped). Nothing else is read: the state itself is MMapper's to tell.
func refused(event: Dictionary) -> void:
	if _asked.is_empty():
		return
	var ended: bool = false
	match str(event.get("action", "")):
		"follow":
			ended = _asked.erase("follow")
		"protect":
			for key: String in _asked.keys():
				if key.begins_with("protect:"):
					_asked.erase(key)
					ended = true
		"drop":
			for key: String in _asked.keys():
				if key.begins_with("abandon:"):
					_asked.erase(key)
					ended = true
	if ended:
		changed.emit()

func external_command(line: String) -> void:
	if _asked.is_empty():
		return
	var words: PackedStringArray = line.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return
	var head: String = words[0]
	var ended: bool = false
	if head == "flee":
		_asked.clear()
		ended = true
	elif head == "drop":
		for key: String in _asked.keys():
			if key.begins_with("abandon:"):
				_asked.erase(key)
				ended = true
	elif head in ["follow", "fol", "foll", "follo"]:
		ended = _asked.erase("follow")
	elif head in ["protect", "pro", "prot", "prote", "protec"]:
		for key: String in _asked.keys():
			if key.begins_with("protect:"):
				_asked.erase(key)
				ended = true
	if ended:
		changed.emit()

func _find_before(before: Array[Dictionary], from: int, bare: String, label: String) -> int:
	for index: int in range(from, before.size()):
		if before[index]["bare"] == bare and before[index]["label"] == label:
			return index
	for index: int in range(from, before.size()):
		if before[index]["bare"] == bare:
			return index
	return -1

## The package's `reply` as the signal carries it, with `uids` for the entries that refused; empty for none or one
## that is not understood. Of several followers of a refused name the one the order named by its label, else
## those whose last refused order this is, else all that are refusing.
func _answer_of(given: Variant, said: Array[Dictionary]) -> Dictionary:
	if not given is Dictionary or not str((given as Dictionary).get("result", "")) in RESULTS:
		return {}
	var fields: Dictionary = given
	var names: PackedStringArray = []
	if fields.get("failed") is Array:
		for name: Variant in fields["failed"]:
			names.append(str(name))
	var answer: Dictionary = {"order": str(fields.get("order", "")).strip_edges(), "who": str(fields.get("who", "")).strip_edges().to_lower(),
		"result": str(fields["result"]), "failed": names}
	var uids: Array[int] = []
	for name: String in names:
		var bare: String = RoomChars.bare_name({"name": name}).to_lower()
		var like: Array[Dictionary] = []
		var named: Array[Dictionary] = []
		var ordered: Array[Dictionary] = []
		for follower: Dictionary in said:
			if follower["bare"] != bare or follower["state"] != REFUSING:
				continue
			like.append(follower)
			if follower["label"] == answer["who"]:
				named.append(follower)
			if str(follower.get("lastRefused", "")) == answer["order"]:
				ordered.append(follower)
		if like.size() > 1 and not named.is_empty():
			like = named
		elif like.size() > 1 and not ordered.is_empty():
			like = ordered
		for follower: Dictionary in like:
			if not int(follower["uid"]) in uids:
				uids.append(int(follower["uid"]))
	answer["uids"] = uids
	return answer

# -- Merging ------------------------------------------------------------------------------------

func _group_changed(member: Dictionary) -> void:
	if GroupState.is_npc(member) or str(member.get("type", "")).to_lower() == "you":
		# Read now, so that the wait before `lost` runs from the change and not from when somebody next asks.
		_live(now())
		changed.emit()

## Whether a member is in the player's room by the two `mapid`s: 1 yes, 0 no, -1 where either is unknown.
func _same_room(member: Dictionary) -> int:
	var own: int = own_room()
	var there: int = int(CharVitals.number(member.get("mapid"), 0.0))
	if own <= 0 or there <= 0:
		return -1
	return 1 if own == there else 0

static func _fits(follower: Dictionary, member: Dictionary) -> bool:
	var label: String = GroupState.label_word(member)
	if not label.is_empty() and not str(follower["label"]).is_empty():
		return label == follower["label"]
	return RoomChars.bare_name(member).to_lower() == follower["bare"]

## Pairs the package's followers with the group's creatures: the pairings that still hold, then by label, then by
## name. Returns member id -> the package's follower.
func _pair(members: Array[Dictionary]) -> Dictionary[int, Dictionary]:
	var by_member: Dictionary[int, Dictionary] = {}
	var pairs: Dictionary[int, int] = {}
	var known: Dictionary[int, Dictionary] = {}
	for member: Dictionary in members:
		known[int(member.get("id", 0))] = member
	for follower: Dictionary in _package:
		var id: int = int(_pairs.get(int(follower["uid"]), 0))
		if id != 0 and known.has(id) and not by_member.has(id) and _fits(follower, known[id]):
			pairs[int(follower["uid"])] = id
			by_member[id] = follower
	for by_label: bool in [true, false]:
		for follower: Dictionary in _package:
			if pairs.has(int(follower["uid"])) or (by_label and str(follower["label"]).is_empty()):
				continue
			var best: int = 0
			for member: Dictionary in members:
				var id: int = int(member.get("id", 0))
				if by_member.has(id):
					continue
				var same_name: bool = RoomChars.bare_name(member).to_lower() == follower["bare"]
				if by_label:
					if GroupState.label_word(member) != follower["label"]:
						continue
					if same_name or best == 0:
						best = id
					if same_name:
						break
				elif same_name and _fits(follower, member):
					var room: int = _same_room(member)
					if best == 0:
						best = id
					if room < 0 or (room == 1) == bool(follower["here"]):
						best = id
						break
			if best != 0:
				pairs[int(follower["uid"])] = best
				by_member[best] = follower
	# An id that changed is found again through current_id().
	for uid: int in pairs:
		if int(_pairs.get(uid, 0)) != pairs[uid]:
			_alias[uid] = pairs[uid]
			_alias.erase(pairs[uid])
	for uid: int in _pairs:
		if not pairs.has(uid):
			_alias[_pairs[uid]] = uid
			_alias.erase(uid)
	_pairs = pairs
	return by_member

## The followers still bound, merged, as they stand at `at`.
func _live(at: float) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var members: Array[Dictionary] = []
	if group != null:
		members = group.followers()
	var by_member: Dictionary[int, Dictionary] = {}
	if has_package:
		by_member = _pair(members)
	var fading: Dictionary[int, bool] = {}
	for ghost: Dictionary in _ghosts:
		if float(ghost["until"]) > at:
			fading[int(ghost["id"])] = true
	var seen: Dictionary[int, bool] = {}
	for member: Dictionary in members:
		var id: int = int(member.get("id", 0))
		if fading.has(id):
			continue
		var follower: Dictionary = by_member.get(id, {})
		entries.append(_entry(id, member, follower, at))
		seen[id] = true
	for follower: Dictionary in _package:
		var uid: int = int(follower["uid"])
		if _pairs.has(uid) or fading.has(uid):
			continue
		entries.append(_entry(uid, {}, follower, at))
		seen[uid] = true
	for id: int in _away_since.keys():
		if not seen.has(id):
			_away_since.erase(id)
	return entries

func _entry(id: int, member: Dictionary, follower: Dictionary, at: float) -> Dictionary:
	var grouped: bool = not member.is_empty()
	var label: String = GroupState.label_word(member) if grouped else ""
	if label.is_empty() and not follower.is_empty():
		label = follower["label"]
	var name: String = str(member.get("name", "")) if grouped else str(follower["name"])
	var here: bool = true
	var room: int = _same_room(member) if grouped else -1
	if room >= 0:
		here = room == 1
	elif not follower.is_empty():
		here = bool(follower["here"])
	var said: String = str(follower.get("state", ""))
	var uid: int = int(follower.get("uid", 0))
	var times: PackedFloat64Array = _refusals.get(uid, PackedFloat64Array())
	var count: int = 0
	for time: float in times:
		if time + REFUSALS_SECONDS > at:
			count += 1
	var state: String = REFUSING if said == REFUSING else FOLLOWING
	if said in [LEFT, DEAD]:
		state = said
		_away_since.erase(id)
	elif here:
		_away_since.erase(id)
	else:
		if not _away_since.has(id):
			_away_since[id] = at
		# The package's own word needs no wait; a room that differs does, since a follower's arrives after the player's.
		if said == LOST or at - float(_away_since[id]) >= LOST_AFTER:
			state = LOST
	var item: Dictionary = {
		"id": id, "uid": uid, "name": name, "label": label, "kind": str(follower.get("kind", "")), "grouped": grouped,
		"member": member if grouped else {"id": id, "name": name, "label": label, "type": "npc"},
		"here": here, "state": state, "said": said, "refusals": count,
		"refused": said == REFUSING and not times.is_empty() and times[-1] + REFUSED_SECONDS > at, "fade": 1.0,
	}
	for pair: Array in [["since", "since"], ["lastOrder", "last_order"], ["lastRefused", "last_refused"]]:
		if follower.has(pair[0]):
			item[pair[1]] = follower[pair[0]]
	return item
