class_name RoomChars
extends Node

# The people and creatures MUME reports in the player's current room.
#
# This is observed state, not anything read out of the transcript: MUME publishes it as
# GMCP Room.Chars and MMapper relays those packages verbatim. Four messages maintain it,
# and they do not share a payload shape:
#
#     Room.Chars.Set     an array of character objects; replaces the whole room
#     Room.Chars.Add     one character object
#     Room.Chars.Update  one character object carrying only the fields that changed
#     Room.Chars.Remove  a bare number -- the id, with no object around it
#
# `id` is the only field always present, and is stable for as long as a character stays in
# view. Everything else is optional and may be absent from an update, so absent means
# "unchanged" rather than "empty". MUME also sends "weapon": false and "fighting": null in
# place of omitting them, which is why cleared fields are stored rather than dropped.

## A character MUME has not mentioned before, or one that entered the room.
signal occupant_added(id: int, mob: Dictionary)
## `changed` names only the fields this message actually carried.
signal occupant_updated(id: int, mob: Dictionary, changed: PackedStringArray)
signal occupant_removed(id: int, mob: Dictionary)
## The room's population was replaced wholesale, which is what happens on every move.
signal occupants_reset()
signal occupants_restated()
signal people_changed()
signal late_added(id: int, mob: Dictionary)
signal late_updated(id: int, mob: Dictionary, changed: PackedStringArray)
signal late_removed(id: int, mob: Dictionary)
signal late_reset()
signal late_restated()
signal people_drawn()

## The fields MUME defines. "riding" and "driving" are two names for the same mount slot.
## Anything outside this set is ignored rather than stored, so a protocol addition surfaces
## as a warning instead of quietly becoming render state.
const FIELDS: PackedStringArray = [
	"name", "type", "desc", "fighting", "flags", "labels", "riding", "driving", "position", "weapon",
]

## MUME's own classification of a character, which is better evidence than the asterisks
## around a name: "npc", "ally" and "enemy" for players of an allied or enemy (sub)race, and
## "neutral" for every other player. MMapper's own room panel discards this field, so it is
## only visible to a client reading the relayed package directly.
const TYPE_NPC: String = "npc"
const TYPE_ALLY: String = "ally"
const TYPE_ENEMY: String = "enemy"
const TYPE_NEUTRAL: String = "neutral"

## Longest a nameplate may get. Past this the name is cut at a word boundary: a label is
## there to tell two orcs apart, not to reproduce the room description.
const TITLE_LIMIT: int = 16
## Longest a name over a figure in the world may get before it is cut (plate_title()): it wraps instead.
const PLATE_LIMIT: int = 64

var occupants: Dictionary[int, Dictionary] = {}
var late: LateWork = null:
	set(value):
		if late != null:
			late.catch_up()
			late.caught_up.disconnect(tell_drawn)
		late = value
		late.caught_up.connect(tell_drawn)
## The room's characters in MUME's order: the order of the last Set, with arrivals since added
## at one end. This is what `2.orc` counts along, so it is what the crowd is laid out by and
## what a click on a figure is turned into a target from.
var order: Array[int] = []

## Where MUME puts a newcomer in the room's list. It comes from DikuMUD, whose rooms put a new
## arrival at the front, so `1.orc` would be the orc that walked in last -- but that is DikuMUD,
## not something seen of MUME, so it is a switch: set it once a live session has shown which.
## Room.Chars.Set re-states the true order on every move either way.
const ARRIVALS_FIRST: bool = false

## Whether MUME takes a word typed for a character as the start of any word of its name -- "wolf"
## for a wolfhound -- or only as a whole word. DikuMUD, which MUME grew out of, matches whole words;
## MUME has not been seen either way, so it is a switch, like ARRIVALS_FIRST: set it once a live
## session has shown which. Everything that counts `2.orc` goes through answers_to(), so the
## targets, the looks the mob database files and the looks the collector sends agree on it.
const KEYWORD_PREFIXES: bool = false

static func goes_by_own_name(mob: Dictionary) -> bool:
	return is_player(mob) and unstarred(mob) == bare_name(mob) and not bare_name(mob).contains(" ")

static func keyword(mob: Dictionary) -> String:
	return _keyword_from(mob, name_words(mob))

static func _keyword_from(mob: Dictionary, words: PackedStringArray) -> String:
	if is_player(mob):
		var bare: String = bare_name(mob).to_lower()
		if not bare.contains(" "):
			return bare
	return words[-1] if not words.is_empty() else ""

## The words of a name, lowercased and without punctuation, which is what MUME matches a keyword
## against: "a large, hairy spider" is large, hairy and spider.
static func name_words(mob: Dictionary) -> PackedStringArray:
	return CreatureCatalogue.split_words(bare_name(mob))

## Whether `word`, typed in a command, addresses this character. See KEYWORD_PREFIXES.
static func answers_to(mob: Dictionary, word: String) -> bool:
	var wanted: String = word.to_lower()
	if wanted.is_empty():
		return false
	for part: String in name_words(mob):
		if part == wanted or (KEYWORD_PREFIXES and part.begins_with(wanted)):
			return true
	return false

## The character a typed `index.word` means -- "2.orc" -- counted along the room's order over
## everyone who answers to the word, as MUME counts; -1 when there are not that many.
func nth_answering(word: String, index: int) -> int:
	var remaining: int = index
	for id: int in order:
		if occupants.has(id) and answers_to(occupants[id], word):
			remaining -= 1
			if remaining == 0:
				return id
	return -1

func target_for(id: int) -> String:
	if not occupants.has(id):
		return ""
	var word: String = keyword(occupants[id])
	if word.is_empty():
		return ""
	var nth: int = 0
	var total: int = 0
	for other: int in order:
		if not occupants.has(other) or not answers_to(occupants[other], word):
			continue
		total += 1
		if other == id:
			nth = total
	return _counted(word, nth, total)

static func _counted(word: String, nth: int, total: int) -> String:
	return word if nth == 0 or total == 1 else "%d.%s" % [nth, word]

# -- The exact target (TODO 8.13 step 2b) -----------------------------------------------------------------------
#
# A command names exactly one figure: its label where the player gave it one (MUME's `label`, which wins whenever
# it can be meant for nobody else), else the keyword when nobody else in the room answers to it, else `N.keyword`
# by its place among those who do. Never a bare keyword another figure answers to.
#
# What the logs say of the order (docs/current/session-and-protocol.md, "Sides and exact targets"): `1.orc` is the first orc the room
# lists (two cases of 2005), and a newcomer is listed last (six cases), which is ARRIVALS_FIRST false. That
# Room.Chars' order is the listing's has not been seen live, so every Set checks the order the Adds since the last
# one predicted (order_checks, order_mismatches), and a count is not trusted for SETTLE_SECONDS after someone
# answering to the keyword came or went (order_certain()): MUME may have counted before the client heard.

## How long after an arrival or a departure among those answering to a keyword its count is not trusted.
const SETTLE_SECONDS: float = 0.5

## Seconds from anywhere; a test sets it.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.seconds
## A word of a name -> when someone answering to it last came or went, since the last Set.
var _stirred: Dictionary[String, float] = {}
## How many Sets restated an order that Adds had changed since the Set before, and how many of them put the
## figures in another order than the client had: the check of ARRIVALS_FIRST against a live session.
var order_checks: int = 0
var order_mismatches: int = 0
var _added_since_set: bool = false

## Everyone answering to `word`, in the room's order.
func answering(word: String) -> Array[int]:
	var found: Array[int] = []
	for id: int in order:
		if occupants.has(id) and answers_to(occupants[id], word):
			found.append(id)
	return found

static func label_text(value: Variant) -> String:
	if value is String or value is StringName:
		return str(value).strip_edges().to_lower()
	if value is int:
		return str(value)
	if value is float:
		return str(int(value)) if is_equal_approx(value, roundf(value)) else str(value)
	return ""

static func labels_of(mob: Dictionary) -> PackedStringArray:
	var words: PackedStringArray = []
	var given: Variant = mob.get("labels")
	if given is String or given is StringName or given is int or given is float:
		given = [given]
	if given is PackedStringArray or given is Array:
		for word: Variant in given:
			var text: String = label_text(word)
			if not text.is_empty():
				words.append(text)
	return words

## The label that can only mean this figure: one of its own that no other figure in the room carries or answers
## to as a keyword; "" for none.
func label_for(id: int) -> String:
	if not occupants.has(id):
		return ""
	for label: String in labels_of(occupants[id]):
		var alone: bool = true
		for other: int in order:
			if other != id and occupants.has(other) \
					and (label in labels_of(occupants[other]) or answers_to(occupants[other], label)):
				alone = false
				break
		if alone:
			return label
	return ""

## The figure carrying `label`, or -1 for nobody (the first in the room's order where several do).
func labelled(label: String) -> int:
	var wanted: String = label.to_lower()
	for id: int in order:
		if occupants.has(id) and wanted in labels_of(occupants[id]):
			return id
	return -1

## What to type to address exactly this figure: its label ("a"), else as target_for() counts it ("man", "2.man").
func exact_for(id: int) -> String:
	var label: String = label_for(id)
	return label if not label.is_empty() else target_for(id)

class TargetWord:
	var only: int = -1
	var last_answer: int = -1
	var total: int = 0

static func _claim(index: Dictionary[String, TargetWord], word: String, id: int) -> TargetWord:
	var claim: TargetWord = index.get(word)
	if claim == null:
		claim = TargetWord.new()
		claim.only = id
		index[word] = claim
	elif claim.only != id:
		claim.only = -1
	return claim

func exact_targets() -> Dictionary[int, String]:
	var targets: Dictionary[int, String] = {}
	if order.size() < 2 or KEYWORD_PREFIXES:
		for id: int in order:
			if occupants.has(id):
				targets[id] = exact_for(id)
		return targets
	var index: Dictionary[String, TargetWord] = {}
	var ranks: Dictionary[int, int] = {}
	var labels: Dictionary[int, PackedStringArray] = {}
	for id: int in order:
		if not occupants.has(id):
			continue
		var mob: Dictionary = occupants[id]
		var words := name_words(mob)
		var primary := _keyword_from(mob, words)
		targets[id] = primary
		for word: String in words:
			var claim := _claim(index, word, id)
			if claim.last_answer == id:
				continue
			claim.last_answer = id
			claim.total += 1
			if word == primary:
				ranks[id] = claim.total
		if mob.has("labels"):
			labels[id] = labels_of(mob)
			for label: String in labels[id]:
				_claim(index, label, id)
	for id: int in ranks:
		var word: String = targets[id]
		targets[id] = _counted(word, ranks[id], index[word].total)
	for id: int in labels:
		for label: String in labels[id]:
			if index[label].only == id:
				targets[id] = label
				break
	return targets

## Whether the count along `word` can be trusted now: nobody answering to it came or went in the last
## SETTLE_SECONDS, or the whole room was restated since.
func order_certain(word: String) -> bool:
	var at: float = _stirred.get(word.to_lower(), -INF)
	return float(clock.call()) - at >= SETTLE_SECONDS

func stir(mob: Dictionary) -> void:
	var at: float = float(clock.call())
	for word: String in name_words(mob):
		_stirred[word] = at

## Where the character's name is asked (CharVitals keeps it, from Char.Name and Char.StatusVars: SessionReaders.build()
## wires it); "" without one. Used only to keep the player out of their own room's crowd.
var name_source: Callable = Callable()
var own_name: String:
	get:
		return str(name_source.call()) if name_source.is_valid() else ""

func _init() -> void:
	late = LateWork.new()

func tell_drawn() -> void:
	people_drawn.emit()

func listen(link: MumeLink) -> void:
	late = link.late
	PackageRouter.of(link).on_each([Protocol.ROOM_INFO, Protocol.ROOM_CHARS_SET, Protocol.ROOM_CHARS_ADD,
		Protocol.ROOM_CHARS_UPDATE, Protocol.ROOM_CHARS_REMOVE, Protocol.MMAPPER_XML_ELEMENT], receive)
	PackageRouter.of(link).on_link_state(on_link_state)

func watch(feed: CombatFeed) -> void:
	feed.death.connect(func(event: Dictionary) -> void: shown_left(TypedRead.text(event, "actor")))
	feed.flee.connect(func(event: Dictionary) -> void:
		if TypedRead.text(event, "phase") == "escaped":
			shown_left(TypedRead.text(event, "actor")))

func listed() -> bool:
	return _set_seen and not _room_shown

func await_list() -> void:
	_room_id = ""
	_room_shown = true

func forget() -> void:
	await_list()
	apply_set([])

func on_link_state(state: String) -> void:
	if state == "disconnected":
		await_list()

func receive(package: String, payload: Variant) -> void:
	match package:
		Protocol.ROOM_INFO:
			var id: String = Protocol.room_id_of(payload if payload is Dictionary else {})
			if id in NO_ROOM or id != _room_id:
				_room_shown = true
				_shown.fresh_room = true
				leave_shown()
			_room_id = id
		Protocol.ROOM_CHARS_SET:
			var list: Array = payload if payload is Array else []
			if _set_seen and not _room_shown:
				apply_restated(list)
			else:
				apply_set(list)
			_set_seen = true
			_room_shown = false
		Protocol.ROOM_CHARS_ADD:
			apply_add(payload if payload is Dictionary else {})
		Protocol.ROOM_CHARS_UPDATE:
			apply_update(payload if payload is Dictionary else {})
		Protocol.ROOM_CHARS_REMOVE:
			if payload is float or payload is int:
				apply_remove(_shown.known_as(int(payload)))
		Protocol.MMAPPER_XML_ELEMENT:
			if payload is Dictionary:
				take_element(payload)

func take_element(element: Dictionary) -> void:
	match XmlStream.tag(element):
		ShownPeople.ROOM_TAG:
			if not _room_id in NO_ROOM and XmlStream.attribute(element, "id") == _room_id and not XmlStream.is_truncated(element):
				take_shown(ShownPeople.in_room(element))
		Protocol.XML_TAG_MOVE_OUT:
			for person: Dictionary in XmlStream.participants(element):
				shown_left(AnsiText.plain(XmlStream.text(person)))

func take_shown(people: Array[Dictionary]) -> void:
	_shown.looked()
	var listed: Array[Dictionary] = []
	for id: int in order:
		if not id in _shown.ids:
			listed.append(occupants[id])
	var missing: Array[Dictionary] = ShownPeople.unlisted(people, listed)
	for id: int in _shown.ids.duplicate():
		var index: int = missing.find_custom(func(person: Dictionary) -> bool:
			return ShownPeople.alike(TypedRead.text(person, "name"), TypedRead.text(occupants[id], "name")))
		if index < 0:
			apply_remove(id)
			continue
		var again: Dictionary = missing.pop_at(index)
		apply_update(again.merged({"id": id}))
	var fresh: bool = _shown.fresh_room
	_shown.fresh_room = false
	if missing.is_empty():
		return
	for person: Dictionary in missing:
		var mob: Dictionary = person.merged({"id": _shown.new_id(), "type": TYPE_NPC, "position": "standing"})
		if fresh:
			occupants[mob["id"]] = mob
			order.append(mob["id"])
		else:
			admit(TypedRead.int_of(mob, "id"), mob)
	if fresh:
		tell_reset()

func shown_left(given: String) -> void:
	if _shown.was_listed(given):
		return
	for id: int in _shown.ids:
		if ShownPeople.alike(given, TypedRead.text(occupants[id], "name")):
			apply_remove(id)
			return

func leave_shown() -> void:
	for id: int in _shown.ids.duplicate():
		apply_remove(id)

func adopt_shown(entry: Dictionary) -> void:
	var mume_id: int = TypedRead.int_of(entry, "id")
	if mume_id <= 0 or occupants.has(_shown.known_as(mume_id)):
		return
	for id: int in _shown.ids:
		if ShownPeople.alike(TypedRead.text(entry, "name"), TypedRead.text(occupants[id], "name")):
			_shown.adopt(mume_id, id)
			return

## Leaving a room does not produce Remove messages for everyone in it, so the room is
## cleared here rather than waiting for MUME to take the old occupants away one by one.
func apply_set(list: Array) -> void:
	leave_late_room()
	check_order(list)
	_stirred.clear()
	_added_since_set = false
	_shown.clear()
	_shown.fresh_room = true
	occupants.clear()
	order.clear()
	for entry: Variant in list:
		if entry is Dictionary:
			var mob: Dictionary = normalise(entry)
			var id: int = int(mob.get("id", 0))
			if id > 0:
				occupants[id] = mob
				if not id in order:
					order.append(id)
	tell_reset()

func tell_reset() -> void:
	leave_late_room()
	_pairs_known = false
	late.put(LateWork.NEW_ROOM, late_reset.emit)
	occupants_reset.emit()
	people_changed.emit()

const NO_ROOM: PackedStringArray = ["", "0"]

var _pairs: Dictionary[int, int] = {}
var _pairs_own: String = ""
var _pairs_known: bool = false
var _set_seen: bool = false
var _room_id: String = ""
var _room_shown: bool = false
var _shown := ShownPeople.new()

func leave_late_room() -> void:
	for old: StringName in [LateWork.NEW_ROOM, LateWork.PEOPLE, LateWork.PARTY, LateWork.DRAWN]:
		late.drop(old)

func apply_restated(list: Array) -> void:
	check_order(list)
	var listed: Dictionary[int, Dictionary] = {}
	var stated: Array[int] = []
	for entry: Variant in list:
		if entry is Dictionary:
			adopt_shown(entry)
	for entry: Variant in list:
		if entry is Dictionary:
			var mob: Dictionary = normalise(entry)
			var id: int = int(mob.get("id", 0))
			if id > 0 and not listed.has(id):
				listed[id] = mob
				stated.append(id)
	var gone: Dictionary[int, Dictionary] = {}
	for id: int in order:
		if id in _shown.ids:
			continue
		if not listed.has(id) or differs(occupants[id].get("name"), listed[id].get("name")):
			gone[id] = occupants[id]
	for id: int in gone:
		occupants.erase(id)
		_shown.listed_left(TypedRead.text(gone[id], "name"))
	order.assign(stated.filter(func(id: int) -> bool: return occupants.has(id)))
	order.append_array(_shown.ids)
	_pairs_known = false
	for id: int in gone:
		stir(gone[id])
		occupant_removed.emit(id, gone[id])
		late.put(LateWork.PEOPLE, late_removed.emit.bind(id, gone[id]))
	for index: int in range(stated.size()):
		var id: int = stated[index]
		var mob: Dictionary = listed[id]
		if not occupants.has(id):
			occupants[id] = mob
			order.insert(index, id)
			_pairs_known = false
			stir(mob)
			occupant_added.emit(id, mob)
			late.put(LateWork.PEOPLE, late_added.emit.bind(id, mob))
			continue
		var was: Dictionary = occupants[id]
		var changed := PackedStringArray()
		for field: String in FIELDS:
			if differs(was.get(field), mob.get(field)):
				changed.append(field)
		occupants[id] = mob
		if not changed.is_empty():
			forget_pairs(changed)
			occupant_updated.emit(id, mob, changed)
			late.put(LateWork.PEOPLE, late_updated.emit.bind(id, mob, changed))
	_added_since_set = false
	occupants_restated.emit()
	late.put(LateWork.PEOPLE, late_restated.emit)
	people_changed.emit()

func forget_pairs(changed: PackedStringArray) -> void:
	if mount_changed(changed) or changed.has("name"):
		_pairs_known = false

## A Set after Adds: whether it lists those the client still has in the order the client put them in.
func check_order(list: Array) -> void:
	if not _added_since_set:
		return
	var stated: Array[int] = []
	for entry: Variant in list:
		if entry is Dictionary and occupants.has(int((entry as Dictionary).get("id", 0))):
			stated.append(int((entry as Dictionary).get("id", 0)))
	var kept: Array[int] = []
	for id: int in order:
		if id in stated:
			kept.append(id)
	if kept.size() < 2:
		return
	order_checks += 1
	if kept != stated:
		order_mismatches += 1
		IoQueue.log_line("[room-order] Room.Chars.Set lists %s where the client had %s (ARRIVALS_FIRST=%s): %d of %d differ" % [
			str(stated), str(kept), str(ARRIVALS_FIRST), order_mismatches, order_checks])

func place_in_order(id: int) -> void:
	if id in order:
		return
	if ARRIVALS_FIRST:
		order.push_front(id)
	else:
		order.append(id)

func apply_add(payload: Dictionary) -> void:
	adopt_shown(payload)
	var mob: Dictionary = normalise(payload)
	var id: int = int(mob.get("id", 0))
	if id <= 0:
		return
	if occupants.has(id):
		apply_update(payload)
		return
	admit(id, mob)

func admit(id: int, mob: Dictionary) -> void:
	occupants[id] = mob
	place_in_order(id)
	_pairs_known = false
	_added_since_set = true
	stir(mob)
	occupant_added.emit(id, mob)
	late.put(LateWork.PEOPLE, late_added.emit.bind(id, mob))
	people_changed.emit()

func apply_update(payload: Dictionary) -> void:
	adopt_shown(payload)
	var incoming: Dictionary = normalise(payload)
	var id: int = int(incoming.get("id", 0))
	if id <= 0:
		return
	if not occupants.has(id):
		admit(id, incoming)
		return
	var mob: Dictionary = occupants[id]
	var changed := PackedStringArray()
	if incoming.has("name") and differs(mob.get("name"), incoming["name"]):
		stir(mob)
		stir(incoming)
	for field: String in FIELDS:
		if incoming.has(field) and differs(mob.get(field), incoming[field]):
			mob[field] = incoming[field]
			changed.append(field)
	if changed.is_empty():
		return
	occupants[id] = mob
	forget_pairs(changed)
	occupant_updated.emit(id, mob, changed)
	late.put(LateWork.PEOPLE, late_updated.emit.bind(id, mob, changed))
	people_changed.emit()

## Whether a field's value changed. MUME sends `fighting`, `riding` and `driving` as an id, a name or null, `weapon`
## as a name or false and `labels` as a word or a list, and GDScript's `!=` between two kinds (a number and a
## String, false and a String) is a script error that would drop the whole update: two kinds are a change, and
## only values of one kind (an int and JSON's float are one) are compared.
static func differs(was: Variant, now: Variant) -> bool:
	var numbers: bool = (was is int or was is float) and (now is int or now is float)
	if typeof(was) != typeof(now) and not numbers:
		return true
	return was != now

func apply_remove(id: int) -> void:
	if id <= 0 or not occupants.has(id):
		return
	var mob: Dictionary = occupants[id]
	occupants.erase(id)
	order.erase(id)
	if not id in _shown.ids:
		_shown.listed_left(TypedRead.text(mob, "name"))
	_shown.forget(id)
	_pairs_known = false
	stir(mob)
	occupant_removed.emit(id, mob)
	late.put(LateWork.PEOPLE, late_removed.emit.bind(id, mob))
	people_changed.emit()

## Keeps the documented fields and nothing else, and flattens the string arrays MUME uses
## for flags and labels so that consumers do not each have to handle both shapes.
func normalise(payload: Dictionary) -> Dictionary:
	var mob: Dictionary = {"id": _shown.known_as(int(payload.get("id", 0)))}
	for key: Variant in payload:
		var field: String = str(key)
		if field == "id":
			continue
		if not field in FIELDS:
			push_warning("RoomChars: ignoring unknown Room.Chars field '%s'" % field)
			continue
		var value: Variant = payload[key]
		if value is Array:
			var words := PackedStringArray()
			for item: Variant in value:
				words.append(str(item))
			mob[field] = words
		elif (value is int or value is float) and _shown.known_as(int(value)) != int(value):
			mob[field] = _shown.known_as(int(value))
		else:
			mob[field] = value
	return mob

# -- Reading a character -------------------------------------------------------------

## True for a player. MUME's own `type` decides it when present; the asterisks it wraps
## player names in are the fallback for a character described before the field arrived.
static func is_player(mob: Dictionary) -> bool:
	var given_kind: String = kind(mob)
	if not given_kind.is_empty():
		return given_kind != TYPE_NPC
	var given: String = str(mob.get("name", ""))
	return given.length() > 2 and given.begins_with("*") and given.ends_with("*")

## True when this character is attacking the player specifically, rather than someone else.
static func fights_you(mob: Dictionary) -> bool:
	var target: Variant = mob.get("fighting")
	return target is String and (target as String).to_lower() == "you"

## MUME sends fighting, riding and driving either as a name, as the id of another character
## in the room, or as null, so a fight is not only the string case.
static func in_combat(mob: Dictionary) -> bool:
	var target: Variant = mob.get("fighting")
	if target is String:
		return not (target as String).is_empty()
	return (target is float or target is int) and int(target) > 0

static func is_foe(mob: Dictionary) -> bool:
	if fights_you(mob) or TypedRead.text(mob, "type") == TYPE_ENEMY or TypedRead.flag(mob, "other_side", false):
		return true
	return not is_player(mob) and in_combat(mob)

## True where MUME says the character holds no weapon: `"weapon": false`, rather than a weapon's
## name or nothing said at all. Such a figure fights with fists, claws or teeth.
static func unarmed(mob: Dictionary) -> bool:
	var held: Variant = mob.get("weapon")
	return held is bool and not held

# -- Riders and their mounts ------------------------------------------------------------
#
# In MUME a mount is a character of its own in the room, and who rides what is this reader's one answer
# (mount_pairs(); the facts registry's figure.mount): the seat of every rider on its mount and of the player on
# theirs is drawn from it (RoomOccupants.sync_pairs()). MUME says it in the room lines Room.Chars carries as `desc`
# (seen live 2026-12-03, MAPEDIT.1356: no `riding` field came in any capture, the mount's position stays
# "standing"):
#
#     the mount   "A pack horse is standing here, ridden by you."    -> the player rides it
#                 "A hungry warg is standing here, ridden by *an Orc*."
#     the rider   "*an Orc* is here, riding a hungry warg."
#
# MUME's GMCP also names `riding` and `driving` fields carrying the other one as an id in this room, a name or
# "you"; where they come they are read first, either way round: the one whose position is `riding` is the rider
# where MUME says so; otherwise the one carrying `riding` rides what it names; otherwise the one carrying
# `driving` does, since a driver sits on what it drives. A link naming the player means the player rides that
# character: it is the player's own mount.

## The player, where a mount link names them. Never an occupant's id.
const PLAYER: int = -2

## The fields whose change can change who rides what (mount_pairs()): who listens to Room.Chars re-pairs on them.
const MOUNT_FIELDS: PackedStringArray = ["riding", "driving", "position", "desc"]

## Whether an update's fields (occupant_updated's `changed`) can change who rides what: MOUNT_FIELDS.
static func mount_changed(changed: PackedStringArray) -> bool:
	for field: String in MOUNT_FIELDS:
		if changed.has(field):
			return true
	return false

## The room line's words for a mount link: ", ridden by X" says the line's character is the mount, ", riding X"
## that it is the rider. Checked in this order ("ridden" begins with "rid").
const DESC_LINKS: Array[Array] = [[", ridden by ", false], [", riding ", true]]

## What a character's mount link says, as MUME gave it -- `riding` first, then `driving`, then the room line's
## words (DESC_LINKS) -- or {} when it says nothing: {"link": the other half (an id, a name, "you"), "rides":
## whether this character is the rider, "field": whether a GMCP field said it (its side is then worked out
## against the other's, rides_other_way())}.
static func mount_word(mob: Dictionary) -> Dictionary:
	for field: String in ["riding", "driving"]:
		var link: Variant = mob.get(field)
		if link is String and not (link as String).is_empty():
			return {"link": link, "rides": true, "field": true}
		if (link is float or link is int) and int(link) > 0:
			return {"link": int(link), "rides": true, "field": true}
	var line: String = str(mob.get("desc", "")).strip_edges()
	for pair: Array in DESC_LINKS:
		var at: int = line.findn(str(pair[0]))
		if at < 0:
			continue
		var named: String = line.substr(at + str(pair[0]).length())
		# "*an Orc* is here, riding a hungry warg, fighting you!": the name ends at the next clause.
		var clause: int = named.find(", ")
		if clause >= 0:
			named = named.substr(0, clause)
		named = named.strip_edges().rstrip(".!").strip_edges()
		if not named.is_empty():
			var names: PackedStringArray = [named] if bool(pair[1]) else named.split(" and ", false)
			return {"link": names[0], "links": Array(names), "rides": bool(pair[1]), "field": false}
	return {}

## The other half of a character's mount link (mount_word()), or null when it has none.
static func mount_link(mob: Dictionary) -> Variant:
	return mount_word(mob).get("link")

## A name as a mount link and a room line give it, to be matched: no labels ("(my)"), no player asterisks, no
## leading article, lower case.
static func plain_name(said: String) -> String:
	var bare: String = said
	var open: int = bare.find("(")
	while open >= 0:
		var close: int = bare.find(")", open)
		if close < 0:
			break
		bare = bare.substr(0, open) + bare.substr(close + 1)
		open = bare.find("(")
	return RoomChars.bare_name({"name": bare.strip_edges()}).to_lower()

## Who a room line is about: its words before the verb ("A sturdy pack horse", "*Ugúlukk the Orc*"), plain
## (plain_name()). MUME's `name` is a short keyword ("pack horse"); a link by words names the line's subject.
static func line_subject(mob: Dictionary) -> String:
	var line: String = str(mob.get("desc", "")).strip_edges()
	var end: int = line.length()
	for mark: String in [" is ", " are ", ", "]:
		var at: int = line.find(mark)
		if at > 0 and at < end:
			end = at
	return plain_name(line.substr(0, end)) if end < line.length() else ""

func mount_pairs() -> Dictionary[int, int]:
	var own: String = own_name.to_lower()
	if not _pairs_known or own != _pairs_own:
		_pairs = read_pairs(own)
		_pairs.make_read_only()
		_pairs_own = own
		_pairs_known = true
	return _pairs

func ids_called() -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	for id: int in order:
		if not occupants.has(id):
			continue
		var names: Dictionary[String, bool] = {}
		names[plain_name(str(occupants[id].get("name", "")))] = true
		names[line_subject(occupants[id])] = true
		for called: String in names:
			if not found.has(called):
				found[called] = [] as Array[int]
			found[called].append(id)
	return found

func read_pairs(own: String) -> Dictionary[int, int]:
	var pairs: Dictionary[int, int] = {}
	var ridden: Dictionary[int, bool] = {}
	var words: Dictionary[int, Dictionary] = {}
	for id: int in order:
		if occupants.has(id):
			var said: Dictionary = mount_word(occupants[id])
			if not said.is_empty():
				words[id] = said
	if words.is_empty():
		return pairs
	var called: Dictionary[String, Array] = ids_called()
	var passed: Dictionary[String, int] = {}
	var named_riders: Dictionary[int, bool] = {}
	var by_id: Array = words.keys().filter(func(id: int) -> bool: return words[id]["link"] is int)
	var by_words: Array = words.keys().filter(func(id: int) -> bool: return not words[id]["link"] is int)
	for id: int in by_id + by_words:
		var mount_line: bool = not bool(words[id]["field"]) and not bool(words[id]["rides"])
		if pairs.has(id) or (ridden.has(id) and not mount_line):
			continue
		for link: Variant in words[id].get("links", [words[id]["link"]]):
			var wanted: String = plain_name(link) if link is String else ""
			if wanted == "you" or (not own.is_empty() and wanted == own):
				if not pairs.has(PLAYER):
					pairs[PLAYER] = id
					ridden[id] = true
				continue
			if mount_line and seated_already(pairs, called.get(wanted, [] as Array[int]), id, named_riders):
				continue
			var other: int = int(link) if link is int else -1
			if not wanted.is_empty():
				var ids: Array[int] = called.get(wanted, [] as Array[int])
				var at: int = passed.get(wanted, 0)
				while at < ids.size() and (pairs.has(ids[at]) or ridden.has(ids[at])):
					at += 1
				passed[wanted] = at
				while at < ids.size() and (ids[at] == id or pairs.has(ids[at]) or ridden.has(ids[at])):
					at += 1
				other = ids[at] if at < ids.size() else -1
			if other == id or not occupants.has(other):
				continue
			var rides: bool = bool(words[id]["rides"])
			if bool(words[id]["field"]):
				rides = not rides_other_way(occupants[id], occupants[other])
			var rider: int = id if rides else other
			var mount: int = other if rides else id
			if pairs.has(rider) or ridden.has(rider) or pairs.has(mount):
				continue
			if ridden.has(mount) and not (mount_line or link is int):
				continue
			pairs[rider] = mount
			ridden[mount] = true
	return pairs

## Whether, of `carrier` (which holds the link) and `other` (which it names), it is `other` that
## rides: MUME's position says so, or only `other` holds a `riding` link while `carrier` has
## `driving`.
static func rides_other_way(carrier: Dictionary, other: Dictionary) -> bool:
	var carrier_rides: bool = str(carrier.get("position", "")).to_lower() == "riding"
	var other_rides: bool = str(other.get("position", "")).to_lower() == "riding"
	if carrier_rides != other_rides:
		return other_rides
	var carrier_says: bool = carrier.get("riding") != null and not carrier.get("riding") is bool
	var other_says: bool = other.get("riding") != null and not other.get("riding") is bool
	return other_says and not carrier_says and mount_link(other) != null

static func seated_already(pairs: Dictionary[int, int], called: Array, mount: int, named: Dictionary[int, bool]) -> bool:
	for rider: int in called:
		if pairs.get(rider, -1) == mount and not named.has(rider):
			named[rider] = true
			return true
	return false

func seat_of(rider: int) -> int:
	var pairs: Dictionary[int, int] = mount_pairs()
	if not pairs.has(rider):
		return 0
	var ahead: int = 0
	var passed_itself: bool = false
	for other: int in pairs:
		if other == rider:
			passed_itself = true
		elif pairs[other] == pairs[rider]:
			var theirs: int = seat_rank(other)
			var own_rank: int = seat_rank(rider)
			if theirs < own_rank or (theirs == own_rank and not passed_itself):
				ahead += 1
	return ahead

func seat_rank(rider: int) -> int:
	var mob: Dictionary = occupants.get(rider, {})
	if mob.get("driving") != null and not mob.get("driving") is bool:
		return 0
	return 2 if mob.get("riding") != null and not mob.get("riding") is bool else 1

## The mount this character rides, by id, or -1.
func mount_of(id: int) -> int:
	return int(mount_pairs().get(id, -1))

## The character riding this one, by id, or -1. The player riding it answers -1 here: see own_mount().
func rider_of(id: int) -> int:
	var pairs: Dictionary[int, int] = mount_pairs()
	for rider: int in pairs:
		if rider != PLAYER and pairs[rider] == id:
			return rider
	return -1

## The character the player rides, by id, or -1.
func own_mount() -> int:
	return int(mount_pairs().get(PLAYER, -1))

func is_own_mount(id: int) -> bool:
	return id >= 0 and own_mount() == id

## MUME's classification, or "" when this character arrived without one.
static func kind(mob: Dictionary) -> String:
	var given: Variant = mob.get("type")
	return (given as String).to_lower() if given is String else ""

## What the character is holding, or "" when MUME says false rather than a weapon.
static func weapon(mob: Dictionary) -> String:
	var held: Variant = mob.get("weapon")
	return held if held is String else ""

## Stable across sessions, unlike the id, so a given kind of creature keeps its appearance.
static func identity(mob: Dictionary) -> String:
	return bare_name(mob)

static func unstarred(mob: Dictionary) -> String:
	var given: String = str(mob.get("name", "")).strip_edges()
	while given.begins_with("*") and given.ends_with("*") and given.length() > 2:
		given = given.substr(1, given.length() - 2).strip_edges()
	return given

## The name with MUME's decoration removed: no player asterisks, no leading article.
static func bare_name(mob: Dictionary) -> String:
	var given: String = unstarred(mob)
	for article: String in ["the ", "a ", "an "]:
		if given.to_lower().begins_with(article):
			given = given.substr(article.length())
			break
	return given.strip_edges()

## The name over a figure in the world (Nameplate, TargetMarker): whole, capitalised, wrapped by the plate onto at most
## three lines rather than cut at TITLE_LIMIT (the user, 2026-10-10: "Mob names are almost never written fully, reduce
## font, allow word wrap"); only past PLATE_LIMIT, which no creature of MUME's reaches, is it cut at a word.
static func plate_title(mob: Dictionary) -> String:
	var given: String = bare_name(mob)
	if given.is_empty():
		return ""
	given = given.substr(0, 1).to_upper() + given.substr(1)
	if given.length() <= PLATE_LIMIT:
		return given
	var cut: int = given.rfind(" ", PLATE_LIMIT - 1)
	return (given.substr(0, cut) if cut > PLATE_LIMIT / 2 else given.substr(0, PLATE_LIMIT - 1)) + "…"

## Short enough to stand on one line of the HUD's panels (the target bar, the smart panel, the group's figures).
static func title(mob: Dictionary) -> String:
	var given: String = bare_name(mob)
	if given.is_empty():
		return ""
	given = given.substr(0, 1).to_upper() + given.substr(1)
	if given.length() <= TITLE_LIMIT:
		return given
	var cut: int = given.rfind(" ", TITLE_LIMIT - 1)
	return (given.substr(0, cut) if cut > TITLE_LIMIT / 2 else given.substr(0, TITLE_LIMIT - 1)) + "…"
