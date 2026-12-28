extends RefCounted

# The effects on the character as MMapper tells them (ARCH.8): MMapper.Char.Affects, the whole list at each change. A test
# that wants an effect on the character says what MUME said (a spell took hold, was renewed, wore off, a `stat` listed
# it) and this does what MMapper's CharAffectsTracker (parser/CharAffects.cpp) does with it, then sends the list as
# ProtocolFrames.char_affects() builds it. The client itself keeps no such rules any more: CharAffects reads the list.
#
#   const AffectsFeed = preload("res://tests/affects_feed.gd")
#   var feed := AffectsFeed.new(func(frame: Array) -> void: link.feed([frame]), func() -> float: return unix)

## The event words that differ from `stat`'s (MMapper's charAffectName()).
const EVENT_NAMES: Dictionary = {"poisoned": "poison", "blind": "blindness"}

## (frame: Array): where the list goes (OfflineLink.feed([frame]), or a reader's receive()).
var send: Callable
## () -> float: unix seconds.
var clock: Callable
## The list as MMapper has it: {name, source, since?, refreshed?}.
var rows: Array[Dictionary] = []
## Whether a list was sent at all.
var told: bool = false

func _init(sink: Callable, now: Callable) -> void:
	send = sink
	clock = now

func up(name: String) -> void:
	var at: int = find(name)
	var row: Dictionary = {"name": word(name), "since": clock.call(), "source": "line"}
	if at >= 0:
		rows[at] = row
	else:
		rows.append(row)
	publish()

func refresh(name: String) -> void:
	var at: int = find(name)
	if at >= 0:
		rows[at]["refreshed"] = clock.call()
		rows[at]["source"] = "line"
	else:
		rows.append({"name": word(name), "refreshed": clock.call(), "source": "line"})
	publish()

func down(name: String) -> void:
	var at: int = find(name)
	if at >= 0:
		rows.remove_at(at)
		publish()

## A `condition` event that is an effect (blind, poisoned): listed once, the line repeating while it lasts.
func condition(name: String) -> void:
	if find(name) < 0:
		up(name)

## A `stat`'s list: what it does not list goes, what it lists and is not here is added, from the stat, with no time.
func stat(words: Array) -> void:
	var listed: Array[String] = []
	for item: Variant in words:
		if item is String and not CharAffects.normalise(item).is_empty() and not CharAffects.normalise(item) in listed:
			listed.append(CharAffects.normalise(item))
	var kept: Array[Dictionary] = []
	for row: Dictionary in rows:
		if row["name"] == "wound":
			kept.append(row)
		elif row["name"] in listed:
			kept.append(row)
			listed.erase(row["name"])
	for name: String in listed:
		kept.append({"name": name, "source": "stat"})
	rows = kept
	publish()

func wounds(listed: Array[Dictionary]) -> void:
	rows.assign(rows.filter(func(row: Dictionary) -> bool: return row["name"] != "wound"))
	for wound: Dictionary in listed:
		rows.append(wound.merged({"name": "wound", "source": "stat"}))
	publish()

func publish() -> void:
	told = true
	send.call(ProtocolFrames.char_affects(rows))

func word(name: String) -> String:
	var plain: String = CharAffects.normalise(name)
	return str(EVENT_NAMES.get(plain, plain))

func find(name: String) -> int:
	for index: int in range(rows.size()):
		if rows[index]["name"] == word(name):
			return index
	return -1
