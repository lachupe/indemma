class_name CharAffects
extends RefCounted

# The effects on the player's own character, for the effects strip in the middle of the status line (TODO 8.2,
# src/runtime/hud/effects_strip.gd; docs/current/hud-and-input.md, "Lower right: effects, modes and figures"). MUME gives no durations and lists what is on a character
# only in `stat`, so the list is kept from the lines that say an effect took hold, was renewed or wore off, and set right by each
# `stat` (docs/specs/mmapper_frontend_protocol_spec.md, "the effects on the character").
#
# One source (ARCH.8): MMapper's own list, the affects package of MMapper.Char (Protocol.MMAPPER_CHAR_AFFECTS): the whole
# list at each change, replayed to a client that attaches late, and published after the first `stat` of a character even
# when it is empty. The rules that made the list here from the player's own `affect` and `condition` events and the
# `affects` of each Char.Stat ("for an MMapper without the package") are MMapper's now (parser/CharAffects.cpp,
# CharAffectsTracker) and are gone from the client; an MMapper without the package is below its minimum.
#
# Names are `stat`'s words in lowercase without what `stat` puts in brackets (normalise(); MMapper's
# charAffectName()). The times are unix seconds, MMapper's clock, read against clock() (which a test replaces) for how
# long ago. An entry's `kind` (good, bad, lock, neutral) is its side in the place table (MessagePlaces, data/ui/message_places.json);
# the strip reads its short words from data/ui/affects.json (table).
#
# The bleeding is ended here (FEAT.423 decision 5): MUME never says it stopped, and MMapper keeps the entry, its
# `refreshed` renewed by each bleed line, until a bind or a `stat` ends it. The client takes it as stopped once no bleed
# line came for BLEED_QUIET_SECONDS (the timeout MMapper's own timer used until step 5d): a package with an older one
# leaves it out, and a timer (tick()) takes it out when that time comes.
#
# Nothing says who cast a spell: MUME's line is the same whoever did ("You feel protected."), so the package cannot tell
# the player's own cast from another's.
#
# CharSheet owns one (CharSheet.affects): it listens on the sheet's link and is cleared with the sheet, which
# the explorer clears when the link goes or the character leaves the game. Nothing here is seen live yet.

## Emitted when the list changed, became known, or was forgotten.
signal changed

const TABLE_PATH: String = "res://data/ui/affects.json"
## The entry MUME's bleed lines keep on ("You bleed from open wounds."), and how long it stays after the last of them.
const BLEEDING: String = "bleeding"
const BLEED_QUIET_SECONDS: float = 90.0
## What `stat` lists that is not an effect on the character.
const NOT_AN_EFFECT: String = "stored spell"
const START_UNSEEN: String = "On, but its start was not seen"

## Unix seconds now; a test replaces it.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall
## Whether MMapper's own list has arrived.
var from_package: bool = false
## Whether the list is known at all: the package came. Before that an empty list is "nothing seen", not "nothing on
## the character".
var known: bool = false
## How often the list was forgotten (clear()): what a listener keeps of the effects it has seen belongs to one
## count of it, since a forgotten list reads the same as an empty one that was never known.
var epoch: int = 0
## data/ui/affects.json's `affects` (name -> {kind, short, flag, strip, colour, prefix}) and `default`.
var table: Dictionary = {}
var default_look: Dictionary = {"colour": "#9aa3a8"}
## Where each message is shown and which side an effect stands on (data/ui/message_places.json); a test may give another.
var places := MessagePlaces.new()

## In the order they became known: {name, source} with `since` and `refreshed` only where known.
var _entries: Array[Dictionary] = []
var _link: MumeLink = null
## Counts the bleed timers started; a timer whose count is not the last one's does nothing.
var _bleed_timer: int = 0

func _init() -> void:
	load_table()
	places.load_file(MessagePlaces.PATH)
	places.load_timings(MessagePlaces.TIMINGS_PATH)

func load_table(path: String = TABLE_PATH) -> void:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_warning("CharAffects: %s is missing or is not a JSON object; every effect is neutral" % path)
		return
	if (parsed as Dictionary).get("affects") is Dictionary:
		table = (parsed as Dictionary)["affects"]
	if (parsed as Dictionary).get("default") is Dictionary:
		default_look = (parsed as Dictionary)["default"]

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	PackageRouter.of(link).on(Protocol.MMAPPER_CHAR_AFFECTS, receive)

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	if package == Protocol.MMAPPER_CHAR_AFFECTS:
		take_package(payload)

## Seconds now, by clock().
func now() -> float:
	return float(clock.call())

## The effects on the character, in the order they became known: {name, source ("line" or "stat"), kind
## ("good", "bad", "lock" or "neutral")}, with `since` and `refreshed` (unix seconds) only where a line
## told them. Copies: changing them changes nothing here.
func list() -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		var copy: Dictionary = entry.duplicate()
		copy["kind"] = kind_of(str(entry["name"]))
		copies.append(copy)
	return copies

func has(name: String) -> bool:
	return _find(name) >= 0

static func began_at(entry: Dictionary) -> float:
	return TypedRead.num(entry, "since", last_told(entry))

static func last_told(entry: Dictionary) -> float:
	if entry.has("refreshed"):
		return float(entry["refreshed"])
	if entry.has("since"):
		return float(entry["since"])
	return -1.0

## The table's entry for `name`: its own, or the one whose key it begins with where that says `prefix`
## (mandos sleep for 89 days), or the default (neutral, no word).
func look_of(name: String) -> Dictionary:
	if table.get(name) is Dictionary:
		return table[name]
	for key: String in table:
		var look: Variant = table[key]
		if look is Dictionary and bool((look as Dictionary).get("prefix", false)) and name.begins_with(key):
			return look
	return default_look

## The side of the status line the effect stands on: good, bad, lock or neutral (the place table's, MessagePlaces).
func kind_of(name: String) -> String:
	return places.side_of(name) if places != null else "neutral"

## The name an effect goes by, from `stat`'s word: lowercase, without what `stat` puts in brackets after it; ""
## for what is not an effect (a stored spell, an empty word).
static func normalise(raw: String) -> String:
	var name: String = raw.to_lower().strip_edges()
	var bracket: int = name.find("(")
	if bracket >= 0:
		name = name.left(bracket).strip_edges()
	if name.begins_with(NOT_AN_EFFECT):
		return ""
	return name

## The detail fields an entry may carry (round 4, MMapper.Char.Affects for a wound: severity light|deep|serious|
## critical|grievous, location "left foot", state clean|dirty|poorly bound|bound up|securely bound, dirty, bandaged).
const DETAIL_FIELDS: PackedStringArray = ["severity", "location", "state", "dirty", "bandaged"]

## A wound in words, as much as its entry says: "Deep wound, left foot: poorly bound", "Wound, left foot: dirty",
## "Wound" with nothing more.
static func wound_label(entry: Dictionary) -> String:
	var severity: String = str(entry.get("severity", "")).strip_edges()
	var words: String = (severity.capitalize() + " wound") if not severity.is_empty() else "Wound"
	var location: String = str(entry.get("location", "")).strip_edges()
	if not location.is_empty():
		words += ", " + location
	var state: String = str(entry.get("state", "")).strip_edges()
	if state.is_empty():
		var parts: PackedStringArray = []
		if entry.get("bandaged") is bool:
			parts.append("bandaged" if bool(entry["bandaged"]) else "not bandaged")
		if entry.get("dirty") is bool and bool(entry["dirty"]):
			parts.append("dirty")
		state = ", ".join(parts)
	return words + (": " + state if not state.is_empty() else "")

static func span(seconds: float) -> String:
	if seconds < 60.0:
		return "%d s" % int(seconds)
	if seconds < 3600.0:
		return "%d min" % int(seconds / 60.0)
	return "%d h" % int(seconds / 3600.0)

static func left_words(timer: Dictionary) -> String:
	if timer.is_empty():
		return ""
	var left: float = float(timer["seconds_left"])
	if left < 0.0:
		return "over its usual time"
	return "about %s left (%s)" % [span(left), "measured" if bool(timer["measured"]) else "~ community-observed"]

func timing_of(entry: Dictionary, timer: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	if entry.is_empty():
		return lines
	var began: float = began_at(entry)
	lines.append("On for %s" % span(maxf(now() - began, 0.0)) if began >= 0.0 else START_UNSEEN)
	if began >= 0.0 and last_told(entry) > began:
		lines.append("Renewed %s ago" % span(maxf(now() - last_told(entry), 0.0)))
	var left: String = left_words(timer)
	if not left.is_empty():
		lines.append(left.left(1).to_upper() + left.substr(1))
	return lines

func tooltip_of(name: String, entry: Dictionary = {}, timer: Dictionary = {}, usual: PackedStringArray = []) -> String:
	var title: String = wound_label(entry) if name == "wound" and not entry.is_empty() else name.capitalize()
	var lines: PackedStringArray = [title]
	var about: String = str(look_of(name).get("about", ""))
	if not about.is_empty():
		lines.append(about)
	lines.append_array(usual)
	lines.append_array(timing_of(entry, timer))
	return "\n".join(lines)

## MMapper's own list, whole.
func take_package(payload: Dictionary) -> void:
	if not payload.get("affects") is Array:
		return
	var entries: Array[Dictionary] = []
	var seen: Dictionary = {}
	for item: Variant in payload["affects"]:
		if not item is Dictionary or not (item as Dictionary).get("name") is String:
			continue
		var given: Dictionary = item
		var name: String = normalise(str(given["name"]))
		# One entry per wound (round 4): a wound is told apart by where it is and how bad.
		var seen_as: String = "%s|%s|%s" % [name, str(given.get("location", "")), str(given.get("severity", ""))]
		if name.is_empty() or seen.has(seen_as):
			continue
		seen[seen_as] = true
		var entry: Dictionary = {"name": name, "source": "stat" if str(given.get("source", "")) == "stat" else "line"}
		for key: String in ["since", "refreshed"]:
			if given.get(key) is float or given.get(key) is int:
				entry[key] = float(given[key])
		# A wound's detail where MMapper gives it (DETAIL_FIELDS); today's MMapper gives none, and nothing is made up.
		for key: String in DETAIL_FIELDS:
			if given.has(key) and given[key] != null:
				entry[key] = given[key]
		entries.append(entry)
	entries = without_stopped_bleeding(entries, now())
	var first: bool = not from_package or not known
	from_package = true
	known = true
	if first or entries != _entries:
		_entries = entries
		changed.emit()
	_watch_bleeding()

## When the bleeding counts as stopped (unix seconds by clock()), or -1 when the list has none.
func bleeding_ends_at() -> float:
	var at: int = _find(BLEEDING)
	if at < 0:
		return -1.0
	var told: float = last_told(_entries[at])
	return (told if told >= 0.0 else now()) + BLEED_QUIET_SECONDS

## The bleeding's end, when its time has come: no bleed line for BLEED_QUIET_SECONDS. The bleed timer calls it; a test
## may, after moving the clock.
func tick() -> void:
	var kept: Array[Dictionary] = without_stopped_bleeding(_entries, now())
	if kept.size() != _entries.size():
		_entries = kept
		changed.emit()
	_watch_bleeding()

## `entries` without a bleeding no bleed line renewed for BLEED_QUIET_SECONDS by `at`.
static func without_stopped_bleeding(entries: Array[Dictionary], at: float) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var told: float = last_told(entry)
		if entry["name"] == BLEEDING and told >= 0.0 and told + BLEED_QUIET_SECONDS <= at:
			continue
		kept.append(entry)
	return kept

## Starts the bleed timer for the bleeding's end, where there is one (a SceneTree timer: none outside a tree).
func _watch_bleeding() -> void:
	_bleed_timer += 1
	var ends: float = bleeding_ends_at()
	var tree := Engine.get_main_loop() as SceneTree
	if ends < 0.0 or tree == null:
		return
	var mine: int = _bleed_timer
	tree.create_timer(maxf(ends - now(), 0.0) + 0.1).timeout.connect(func() -> void:
		if mine == _bleed_timer:
			tick())

## The link went away or the character left the game: nothing observed outlives it.
func clear() -> void:
	_entries = []
	from_package = false
	known = false
	_bleed_timer += 1
	epoch += 1
	changed.emit()

func _find(name: String) -> int:
	for index: int in range(_entries.size()):
		if _entries[index]["name"] == name:
			return index
	return -1
