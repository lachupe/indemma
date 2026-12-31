extends Node

# What lies in the room where the body stands, and what the player has learnt of its containers,
# as MMapper reads them off MUME's text.
#
# MUME has no GMCP package for a room's objects. Its room display lists them after the
# description, mixed with the people there, and it never says there whether a chest is open or
# locked: that is only told in its replies to commands aimed at the chest -- "Ok.", "*click*",
# "It seems to be locked." -- which do not say what they are about. MMapper does both readings
# once: it takes the room's lines less the people Room.Chars names and publishes them as
# MMapper.Room.Contents, and it pairs each container command with MUME's reply and publishes that
# as MMapper.Room.Container, keeping what the replies said per room so that the next
# MMapper.Room.Contents carries it. This reads those two packages and nothing else, so this client
# never matches MUME's prose itself.
#
# MMapper.Room.Contents comes at the prompt that ends a room display, after the
# MMapper.Map.Position of that move, and names the same room. It comes again, with `entered`
# false, at the prompt after a reply that changed what is known of a container.
#
# What a looked-into container here holds is kept too (`looked`), from the two packages that say
# it: MMapper.Room.Container for a look that listed things (action "look"), and MMapper.Char.Container with where "here" (matched to the object by its `target`).
# It is only as good as its moment, as MMapper's own cache is: a new room display, and any
# successful MMapper.Char.Item (a get, a put, anything moved), drop it, as does a get or put
# aimed at that container. The client never edits a container's listing on its own guess.
#
# The room's own objects are the one list of what lies here (FIX.845): the room panel's things, the
# Ground drawer and the pile all read `objects`. MUME's confirmed get off the ground and drop
# (MMapper.Char.Item) change it at once (apply_item_event(), FIX.819's rule moved here), and
# contents_changed tells every reader in the same frame. MUME's other ways of moving a thing off the
# floor (a mob picking it up, sacrifice, junk) have no MMapper event yet.
#
# It can stand on its own -- listen(link) -- or join the explorer through add_feature(), which
# gives it the typed contexts (bind_contexts()); it then listens to the explorer's link itself, and
# forgets on disconnect.
#
# The chest view and the room menu's container actions are built on this in
# src/runtime/features/container_view.gd, which brings this node into the explorer and follows its signals;
# the functions marked Stub below are left for anything that would rather override them.

## MMapper.Room.Contents arrived, or the objects moved without a new listing (`from_event`): the room's MUME id (-1 when MUME gave none) and its objects,
## each a Dictionary as the protocol spec describes: index, line, name, count, container,
## keyword, target and state.
signal contents_changed(server_id: int, objects: Array)
## MMapper.Room.Container arrived: one reply to a container command, with target, action, result,
## text, and index and items when they apply.
signal container_event(event: Dictionary)

const READ_COMMAND: String = "examine"
const NUMBER_WORDS: PackedStringArray = ["two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
const VAGUE_NUMBERS: PackedStringArray = ["several", "many"]

## The room the objects lie in: MUME's id, -1 while unknown or where MUME gave none.
var server_id: int = -1
## False when the room display could not show the room (darkness, fog): the list is then empty
## without meaning the room is.
var seen: bool = true
## True when the last contents came with a room display, false when only a container's state
## changed.
var entered: bool = true
## The objects, in MUME's order: `index` is the position here, and the order MUME counts in.
var objects: Array[Dictionary] = []
## The last MMapper.Room.Container.
var last_event: Dictionary = {}
## What each looked-into container here was last listed as holding, by its index in `objects`:
## {"items": [{name, count, text}], "listingMode": "separate", "grouped" or "unknown", "target"}.
## An empty items list is a container seen empty.
var looked: Dictionary = {}
## How many of each package arrived, for the stubs and the tests.
var contents_received: int = 0
var events_received: int = 0
var from_event: bool = false
## Names the things MUME's replies name (ItemClassifier.keyword()); set by the readers' composition.
var classifier: ItemClassifier = null

var _link: MumeLink = null
var _told: Array[Dictionary] = []
var _moved: bool = false

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	PackageRouter.of(link).on_each([Protocol.MMAPPER_ROOM_CONTENTS, Protocol.MMAPPER_ROOM_CONTAINER, Protocol.MMAPPER_CHAR_CONTAINER,
		Protocol.MMAPPER_CHAR_ITEM], receive)

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	match package:
		Protocol.MMAPPER_ROOM_CONTENTS:
			on_contents(payload)
		Protocol.MMAPPER_ROOM_CONTAINER:
			on_container(payload)
		Protocol.MMAPPER_CHAR_CONTAINER:
			on_char_container(payload)
		Protocol.MMAPPER_CHAR_ITEM:
			if not take_from_looked(payload) and str((payload as Dictionary).get("action", "")) != "refused":
				looked.clear()
			apply_item_event(payload)

func on_contents(payload: Dictionary) -> void:
	var previous: Array[Dictionary] = objects.duplicate()
	var old_id: int = server_id
	server_id = MumeLink.server_id(payload)
	seen = bool(payload.get("seen", true))
	entered = bool(payload.get("entered", true))
	var listed: Array[Dictionary] = _entries(payload.get("objects"))
	if _moved and not entered and server_id == old_id and _is_told_again(listed):
		_take_state(listed)
		contents_received += 1
		_tell_moved()
		show_containers()
		return
	if entered or server_id != old_id:
		looked.clear()
	objects.clear()
	for entry: Dictionary in listed:
		objects.append(_object(entry))
	count_grouped()
	_told.clear()
	_moved = false
	for place: int in range(listed.size()):
		_told.append(_told_row(listed[place], objects[place]))
	for index: int in looked.keys():
		var current: Dictionary = object_at(index)
		if current.is_empty() or index >= previous.size() or not same_container(previous[index], current, previous):
			looked.erase(index)
	for object: Dictionary in objects if entered else []:
		var holds: Array[Dictionary] = _listed(object.get("holds"))
		if bool(object.get("container", false)) and not holds.is_empty():
			looked[int(object["index"])] = {"items": holds, "listingMode": "separate", "complete": not Protocol.cut_short(payload),
				"target": "" if object.get("target") == null else str(object["target"])}
	contents_received += 1
	contents_changed.emit(server_id, objects)
	show_containers()

static func _entries(listed: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if listed is Array:
		for entry: Variant in listed:
			if entry is Dictionary:
				result.append(entry)
	return result

static func _told_row(entry: Dictionary, object: Dictionary) -> Dictionary:
	return {"line": entry.get("line"), "name": entry.get("name"), "object": object, "state_of": object}

func _is_told_again(listed: Array[Dictionary]) -> bool:
	if listed.size() < _told.size():
		return false
	for place: int in range(_told.size()):
		if listed[place].get("line") != _told[place]["line"] or listed[place].get("name") != _told[place]["name"]:
			return false
	return true

func _take_state(listed: Array[Dictionary]) -> void:
	for place: int in range(listed.size()):
		var fresh: Dictionary = _object(listed[place])
		if place < _told.size():
			_told[place]["state_of"]["state"] = fresh["state"]
		else:
			var added: Dictionary = counted(fresh, classifier)
			objects.append(added)
			_told.append(_told_row(listed[place], added))

func count_grouped() -> void:
	var grouped: bool = false
	for place: int in range(objects.size()):
		var one: Dictionary = counted(objects[place], classifier)
		grouped = grouped or not is_same(one, objects[place])
		objects[place] = one
	if not grouped:
		return
	for object: Dictionary in objects:
		if not bool(object["container"]):
			object["target"] = null

static func counted(entry: Dictionary, sorter: ItemClassifier) -> Dictionary:
	var words: PackedStringArray = str(entry.get("line", "")).to_lower().split(" ", false)
	if words.size() < 5 or words[0] != "there" or words[1] != "are" or words[-1] != "here.":
		return entry
	if sorter == null or entry.get("container") == true or int(entry.get("count", 1)) != 1:
		return entry
	var many: int = number_of(words[2])
	if many < 2:
		return entry
	var one: Dictionary = entry.duplicate()
	var given: Variant = entry.get("name")
	if given is String and not (given as String).strip_edges().is_empty():
		var named: String = (given as String).strip_edges()
		var first: String = named.get_slice(" ", 0).to_lower()
		if number_of(first) >= 2:
			named = named.substr(first.length() + 1)
		var noun: String = sorter.noun(named)
		var at: int = named.findn(noun)
		if at >= 0 and not noun.is_empty():
			named = named.left(at) + sorter.singular(noun) + named.substr(at + noun.length())
		one["name"] = named
		one["keyword"] = sorter.keyword(named)
	elif entry.get("keyword") is String:
		one["keyword"] = sorter.singular(str(entry["keyword"]))
	one["count"] = many
	one["target"] = null
	return one

static func number_of(word: String) -> int:
	if word.is_valid_int():
		return int(word)
	if word in VAGUE_NUMBERS:
		return 2
	var at: int = NUMBER_WORDS.find(word)
	return 0 if at < 0 else at + 2

func same_container(previous: Dictionary, current: Dictionary, prior: Array[Dictionary]) -> bool:
	for field: String in ["index", "name", "target", "keyword", "count", "handle", "container"]:
		if previous.get(field) != current.get(field):
			return false
	for other: Dictionary in prior + objects:
		if other.container and other.index != current.index and other.keyword == current.keyword and other.name == current.name:
			return false
	return true

func record_look(index: int, payload: Dictionary) -> void:
	var complete: bool = not Protocol.cut_short(payload) and payload.get("contentsKnown") != false
	var before: Dictionary = looked.get(index, {})
	if not complete and before.has("items"):
		before["complete"] = false
		return
	var items: Array[Dictionary] = _listed(payload.get("items"))
	var mode: String = str(before.get("listingMode", "unknown")) if before.get("items") == items else "unknown"
	var target: String = "" if payload.get("target") == null else str(payload.target)
	looked[index] = {"items": items, "listingMode": str(payload.get("listingMode", mode)), "target": target, "complete": complete}

func on_container(told: Dictionary) -> void:
	var event: Dictionary = _at_our_place(told) if _moved else told
	last_event = event
	events_received += 1
	var index: int = _id(event.get("index"))
	var action: String = str(event.get("action", ""))
	var result: String = str(event.get("result", ""))
	if index >= 0:
		if action == "look" and result in ["contents", "empty"]:
			var target: String = target_for(index)
			if not object_at(index).get("container", false) or (not target.is_empty() and event.get("target") != null and str(event.target) != target):
				looked.erase(index)
			else:
				record_look(index, event)
		elif action in ["get", "put"] or result in ["closed", "not-found"]:
			looked.erase(index)
	container_event.emit(event)
	react_to_container(event)

func _at_our_place(told: Dictionary) -> Dictionary:
	var row: int = _id(told.get("index"))
	var known: Dictionary = _told[row] if row >= 0 and row < _told.size() else {}
	var target: String = "" if told.get("target") == null else str(told["target"])
	var place: int = -1
	if not target.is_empty():
		place = _place_named(target)
		if place >= 0 and not known.is_empty():
			known["state_of"] = objects[place]
	elif not known.is_empty():
		place = _place_of_same(known["object"])
	var event: Dictionary = told.duplicate()
	event["index"] = place if place >= 0 else null
	return event

func _place_named(target: String) -> int:
	var dot: int = target.find(".")
	var word: String = target.substr(dot + 1).to_lower()
	var ordinal: int = maxi(int(target.left(dot)), 1) if dot > 0 else 1
	var seen_so_far: int = 0
	for object: Dictionary in containers():
		var keyword: String = "" if object.get("keyword") == null else str(object["keyword"]).to_lower()
		if keyword.is_empty() or not ((word.length() >= 3 and keyword.begins_with(word)) or word.ends_with(keyword)):
			continue
		seen_so_far += int(object["count"])
		if seen_so_far >= ordinal:
			return int(object["index"])
	return -1

func on_char_container(payload: Dictionary) -> void:
	var where: String = "" if payload.get("where") == null else str(payload.get("where"))
	if where != "here" and not where.is_empty():
		return
	var target: String = "" if payload.get("target") == null else str(payload.get("target"))
	var index: int = index_for(target, "" if payload.get("keyword") == null else str(payload.get("keyword")))
	if index < 0:
		return
	if bool(payload.get("closed", false)):
		looked.erase(index)
	elif not where.is_empty():
		record_look(index, payload)

func apply_item_event(event: Dictionary) -> bool:
	var action: String = str(event.get("action", ""))
	var name: String = "" if event.get("item") == null else str(event.get("item"))
	var from: String = "" if event.get("container") == null else str(event.get("container"))
	if name.is_empty() or action not in ["get", "drop"]:
		return false
	if not from.is_empty():
		return action == "get" and take_from_holds(name, from)
	if action == "get":
		var at: int = _find(name)
		if at < 0:
			return false
		var count: int = int(objects[at].get("count", 1))
		if count > 1:
			objects[at]["count"] = count - 1
		else:
			objects.remove_at(at)
	else:
		objects.insert(0, _object({"index": 0, "line": "", "name": name, "count": 1,
			"keyword": classifier.keyword(name) if classifier != null else null}))
	_tell_moved()
	return true

func leave_corpse(line: String, server: int) -> Dictionary:
	if not is_for_room(server):
		objects.clear()
		looked.clear()
		_told.clear()
		server_id = server
		seen = true
	var row: Dictionary = _object({"index": 0, "line": line, "count": 1, "container": true, "keyword": "corpse"})
	objects.insert(0, row)
	var held: Dictionary = looked.duplicate()
	looked.clear()
	for index: int in held:
		looked[index + 1] = held[index]
	_tell_moved()
	return row

func place_of(row: Dictionary) -> int:
	var place: int = _place_of_same(row)
	if place >= 0:
		return place
	var index: int = TypedRead.int_of(row, "index", -1)
	return index if not row.is_empty() and object_at(index).get("line") == row.get("line") else -1

func _place_of_same(row: Dictionary) -> int:
	for place: int in range(objects.size()):
		if is_same(objects[place], row):
			return place
	return -1

func _tell_moved() -> void:
	_moved = true
	for place: int in range(objects.size()):
		objects[place]["index"] = place
		objects[place]["target"] = null
	from_event = true
	contents_changed.emit(server_id, objects)
	from_event = false

func take_from_holds(name: String, from: String) -> bool:
	var index: int = index_for("", _bare(from))
	if index < 0:
		return false
	var items: Array[Dictionary] = _listed(objects[index].get("holds"))
	var at: int = _held(items, name)
	if at < 0:
		return false
	var count: int = int(items[at].get("count", 1))
	if count > 1:
		items[at]["count"] = count - 1
	else:
		items.remove_at(at)
	objects[index]["holds"] = items
	_moved = true
	from_event = true
	contents_changed.emit(server_id, objects)
	from_event = false
	return true

func take_from_looked(event: Dictionary) -> bool:
	var from: String = "" if event.get("container") == null else str(event.get("container"))
	var name: String = "" if event.get("item") == null else str(event.get("item"))
	if str(event.get("action", "")) != "get" or from.is_empty() or name.is_empty():
		return false
	var index: int = index_for("", _bare(from))
	if index < 0 or not looked.has(index):
		return false
	var items: Array[Dictionary] = looked[index]["items"]
	var at: int = _held(items, name)
	if at < 0:
		return false
	if ItemClassifier.loss_unsure(items, str(items[at].get("name", ""))):
		var chest: Dictionary = looked[index]
		var unplaced: Array = chest.get_or_add("unplaced", [])
		unplaced.append(str(items[at]["name"]).to_lower())
	var count: int = int(items[at].get("count", 1))
	if count > 1:
		items[at]["count"] = count - 1
	else:
		items.remove_at(at)
	from_event = true
	contents_changed.emit(server_id, objects)
	from_event = false
	return true

const ARTICLES: PackedStringArray = ["a ", "an ", "the ", "some "]

static func _bare(phrase: String) -> String:
	var text: String = phrase.strip_edges().to_lower()
	for article: String in ARTICLES:
		if text.begins_with(article):
			return text.substr(article.length())
	return text

func _held(items: Array[Dictionary], name: String) -> int:
	var wanted: String = _bare(name)
	for place: int in range(items.size()):
		if _bare(str(items[place].get("name", ""))) == wanted:
			return place
	if classifier == null:
		return -1
	var word: String = classifier.keyword(name)
	for place: int in range(items.size()):
		if classifier.answers(str(items[place].get("name", "")), word):
			return place
	return -1

## The object MUME's reply names: by its whole name, else the first that answers to its keyword. -1 for none.
func _find(name: String) -> int:
	var wanted: String = name.strip_edges().to_lower()
	for place: int in range(objects.size()):
		if _named(objects[place]).to_lower() == wanted:
			return place
	if classifier == null:
		return -1
	var word: String = classifier.keyword(name)
	for place: int in range(objects.size()):
		if classifier.answers(_named(objects[place]), word):
			return place
	return -1

## An object's name as MUME gave it, else its line.
static func _named(object: Dictionary) -> String:
	var given: Variant = object.get("name")
	return str(given) if given != null and not str(given).is_empty() else str(object.get("line", ""))

## The container here a listing is about: the one whose target is `target`, or, with no target,
## the only container whose keyword is in MUME's own (a corpse keeps its whole phrase, "the corpse
## of *an Elf*"). -1 when none or several could be.
func index_for(target: String, keyword: String) -> int:
	if not target.is_empty():
		var derived: int = -1
		for object: Dictionary in containers():
			var index: int = int(object["index"])
			if target_for(index) == target:
				return index
			if target_for(index).is_empty() and LootRows.plain_target(objects, index, classifier) == target:
				derived = index if derived == -1 else -2
		return maxi(-1, derived)
	var found: int = -1
	var word: String = keyword.to_lower()
	for object: Dictionary in containers():
		if object.get("keyword") == null or word.is_empty() or not str(object["keyword"]) in word:
			continue
		if found >= 0:
			return -1
		found = int(object["index"])
	return found

## What the container at `index` was last listed as holding (see `looked`), or empty when unknown.
func looked_into(index: int) -> Dictionary:
	return looked.get(index, {})

## The link went away: nothing observed outlives it.
func forget() -> void:
	looked.clear()
	server_id = -1
	seen = true
	entered = true
	objects.clear()
	_told.clear()
	_moved = false
	last_event = {}

## The objects MMapper takes for containers, in MUME's order.
func containers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for object: Dictionary in objects:
		if bool(object.get("container", false)):
			result.append(object)
	return result

## The object at `index` in MUME's list, or an empty Dictionary.
func object_at(index: int) -> Dictionary:
	if index < 0 or index >= objects.size():
		return {}
	return objects[index]

## What a command sent now has to say to reach the container at `index`: "chest", "2.chest".
## Empty for anything that is not a container.
func target_for(index: int) -> String:
	var target: Variant = object_at(index).get("target")
	return "" if target == null else str(target)

## What is known of the container at `index`: open, locked, pickproof and empty are true, false,
## or null while unknown, and known is when the latest evidence came, in Unix seconds, 0 for none.
func state_of(index: int) -> Dictionary:
	var state: Variant = object_at(index).get("state", {})
	return state if state is Dictionary else {}

## Whether a state field is known to be true; null counts as not known.
func is_state(index: int, field: String) -> bool:
	return state_of(index).get(field) == true

## The indices of the objects whose line is `line`, for matching a prop drawn from the map's saved
## contents to the live object it stands for.
func indices_of_line(line: String) -> PackedInt32Array:
	var result := PackedInt32Array()
	for object: Dictionary in objects:
		if str(object.get("line", "")) == line:
			result.append(int(object.get("index", -1)))
	return result

## Whether these objects lie in the room with this MUME id (ADR 0169: rooms are keyed by MUME's id alone). Objects
## MUME named no room for belong to a room that has no MUME id either: MMapper sends a room's contents with its own
## display, so they are the body's; a room with an id never takes objects without one.
func is_for_room(room_server_id: int) -> bool:
	if server_id >= 0 or room_server_id >= 0:
		return server_id == room_server_id
	return true

## Stub. The room's objects changed: this is where the chest view places an observed container
## (matching a prop from the room's words by its line where there is one) and shows its known
## state -- open, a padlock when locked -- without any text. Nothing is drawn yet.
func show_containers() -> void:
	pass

## Stub. One reply to a container command. The state it implies comes with the next contents, so
## this is only for what is momentary: a chest lid opening as the reply arrives, the lock picking
## under way, a failed pick. Nothing reacts yet.
func react_to_container(_event: Dictionary) -> void:
	pass

func with_looked(object: Dictionary) -> Dictionary:
	var known: Dictionary = looked.get(object["index"], {})
	if known.is_empty():
		return object
	var shown: Dictionary = object.duplicate()
	shown["holds"] = known["items"]
	return shown

func _object(entry: Dictionary) -> Dictionary:
	var state: Variant = entry.get("state", {})
	return {
		"index": int(entry.get("index", objects.size())),
		"line": str(entry.get("line", "")),
		"name": entry.get("name"),
		"count": int(entry.get("count", 1)),
		"container": bool(entry.get("container", false)),
		"keyword": entry.get("keyword"),
		"target": entry.get("target"),
		"selector": entry.get("selector"),
		"handle": entry.get("handle"),
		"targetEvidence": entry.get("targetEvidence"),
		"holds": entry.get("holds", []),
		"state": state if state is Dictionary else {},
	}

## A listing's items as {name, count, text}, whatever else they carry.
static func _listed(items: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not items is Array:
		return result
	for entry: Variant in items:
		if entry is Dictionary:
			var name: String = "" if entry.get("name") == null else str(entry.get("name"))
			var text: String = "" if entry.get("text") == null else str(entry.get("text"))
			result.append({"name": name, "count": maxi(int(entry.get("count", 1)), 1),
				"text": text if not text.is_empty() else name})
	return result

static func _id(value: Variant) -> int:
	if value is int or value is float:
		return int(value)
	return -1
