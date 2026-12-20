class_name MenuRegistry
extends RefCounted

# Every menu entry and setting of the game, said by whoever owns each entry (docs/current/hud-and-input.md, "Menus and the menu registry"; TODO 9.12,
# FEAT.59). A feature registers its entries with a path ("Settings/Interface", "Developer/Sky/Weather"), an order
# inside it and, where it has a key, the command whose key is shown beside it. The top-level path names the
# place the entry is shown since FEAT.59 removed the menu bar:
#
#   Game        the corner game menu (EdgeMenu): Settings…, Keys and mouse…, Log off…, Quit
#   Settings    the Settings window (SettingsWindow): "Settings/<tab>" are a tab's rows; an entry directly under
#               "Settings" opens the tab of its name
#   Minimap     the minimap's right-click menu (RoomMenu), "Minimap/<section>" its sections
#   Character   the system buttons and their "…" (SystemButtons), the keeper's card
#   HUD         one control each: the avatar, the link mark, the magnifier, the system button Account
#   Developer   the Developer submenu of the game menu, shown only while `developer` is on
#
# So an entry's place no longer depends on which feature started first, and one test can read the whole tree.
#
# Orders: an entry stands by its `order`, and among equals in the order it was registered. The player
# menus use steps of ten with a separator between sections.

signal changed
signal developer_changed(on: bool)
signal offline_changed(on: bool)

enum Kind { ITEM, CHECK, RADIO, SEPARATOR, SUBMENU, PROVIDER }

## The places, in the tree's order. A top-level path not named here follows them.
const BAR: Array[String] = ["Game", "Settings", "Minimap", "Character", "HUD", "World", "Developer"]
const DEVELOPER: String = "Developer"
const WORLD: String = "World"
const DEFAULT_ORDER: int = 500

class Entry extends RefCounted:
	var id: StringName = &""
	## The menu the entry stands in: "View", "Developer/Sky".
	var path: String = ""
	var label: String = ""
	var kind: Kind = Kind.ITEM
	var order: int = DEFAULT_ORDER
	var sequence: int = 0
	var action: Callable
	## For a check or a radio entry: whether it is ticked, read each time the menu opens.
	var state: Callable
	## Whether it can be chosen, read each time the menu opens; always, when not given.
	var enabled: Callable
	## The command whose key the menu shows beside the label (the key bound exactly to it: spec rule 5).
	var key: String = ""
	## For a provider: the entries of the moment, as [label, Callable] pairs.
	var provider: Callable
	## The Settings window's line under the row (FEAT.432): what the setting does, and why it is greyed while it is.
	var note: String = ""
	var off_reason: String = ""
	## For a radio entry: (width: float) -> BaseButton, a toggle that shows what choosing the entry gives.
	var preview: Callable

	## Greys the entry while `condition` is false; `reason`, said under its row in Settings while it is greyed.
	func when(condition: Callable, reason: String = "") -> Entry:
		enabled = condition
		off_reason = reason
		return self

	## The line under the entry's row in Settings (FEAT.432).
	func noted(words: String) -> Entry:
		note = words
		return self

	func previewed(make: Callable) -> Entry:
		preview = make
		return self

	## For a submenu or a provider, the path of the menu it opens.
	func child_path() -> String:
		return path + "/" + label

	func is_enabled() -> bool:
		return not enabled.is_valid() or bool(enabled.call())

	func is_ticked() -> bool:
		return state.is_valid() and bool(state.call())

var developer: bool = false
var offline: bool = false

var _entries: Array[Entry] = []
var _by_id: Dictionary[StringName, Entry] = {}
var _sequence: int = 0

# -- Registering ------------------------------------------------------------------------------------

func add(id: StringName, path: String, label: String, action: Callable, order: int = DEFAULT_ORDER,
		key: String = "") -> Entry:
	return _add(id, path, label, Kind.ITEM, order, action, Callable(), key)

## An entry that shows a tick while `state` returns true.
func add_check(id: StringName, path: String, label: String, action: Callable, state: Callable,
		order: int = DEFAULT_ORDER, key: String = "") -> Entry:
	return _add(id, path, label, Kind.CHECK, order, action, state, key)

## One of several of which one is chosen: a renderer, a frame cap.
func add_radio(id: StringName, path: String, label: String, action: Callable, state: Callable,
		order: int = DEFAULT_ORDER) -> Entry:
	return _add(id, path, label, Kind.RADIO, order, action, state, "")

func add_separator(path: String, order: int = DEFAULT_ORDER, label: String = "") -> Entry:
	return _add(StringName("%s/-%d" % [path, _sequence]), path, label, Kind.SEPARATOR, order, Callable(), Callable(), "")

## A menu inside a menu: add_submenu("Developer", "Sky") makes the path "Developer/Sky". Said again,
## it is the same one.
func add_submenu(path: String, label: String, order: int = DEFAULT_ORDER) -> Entry:
	var id := StringName(path + "/" + label)
	if _by_id.has(id):
		return _by_id[id]
	return _add(id, path, label, Kind.SUBMENU, order, Callable(), Callable(), "")

## A submenu whose entries are asked for each time it opens, as [label, Callable] pairs: lists that
## follow the room, such as its exits. Greyed while there are none.
func add_provider(id: StringName, path: String, label: String, provider: Callable, order: int = DEFAULT_ORDER) -> Entry:
	var entry: Entry = _add(id, path, label, Kind.PROVIDER, order, Callable(), Callable(), "")
	entry.provider = provider
	return entry

func _add(id: StringName, path: String, label: String, kind: Kind, order: int, action: Callable, state: Callable,
		key: String) -> Entry:
	if _by_id.has(id):
		push_warning("MenuRegistry: '%s' is registered twice; the later one stands" % id)
		_entries.erase(_by_id[id])
	ensure_path(path)
	var entry := Entry.new()
	entry.id = id
	entry.path = path
	entry.label = label
	entry.kind = kind
	entry.order = order
	entry.sequence = _sequence
	entry.action = action
	entry.state = state
	entry.key = key
	_sequence += 1
	_entries.append(entry)
	_by_id[id] = entry
	changed.emit()
	return entry

## A path used before its submenus were said makes them, at the default order.
func ensure_path(path: String) -> void:
	var parts: PackedStringArray = path.split("/")
	var parent: String = parts[0]
	for i: int in range(1, parts.size()):
		add_submenu(parent, parts[i])
		parent += "/" + parts[i]

func remove(id: StringName) -> void:
	if _by_id.has(id):
		_entries.erase(_by_id[id])
		_by_id.erase(id)
		changed.emit()

## Lets every entry go, and with them their Callables, without a word (the bar is going): a lambda registered here
## may hold this registry itself, a RefCounted cycle that would otherwise outlive the game (EdgeMenu calls it).
func clear() -> void:
	_entries.clear()
	_by_id.clear()

## Whether this run starts in developer mode whatever the settings say (FEAT.77): a run from the source where the
## machine says so (machine.conf DEV_MODE=1, passed by run.sh as INDEMMA_DEV_MODE), never an exported release.
static func machine_developer() -> bool:
	return OS.get_environment("INDEMMA_DEV_MODE") == "1" and not OS.has_feature("template")

func set_developer(on: bool) -> void:
	if developer == on:
		return
	developer = on
	developer_changed.emit(on)

func set_offline(on: bool) -> void:
	if offline == on:
		return
	offline = on
	offline_changed.emit(on)

func gated(path: String) -> bool:
	return path == DEVELOPER or path == WORLD

func gate_open(path: String) -> bool:
	return developer if path == DEVELOPER else offline if path == WORLD else true

# -- Reading ----------------------------------------------------------------------------------------

func find(id: StringName) -> Entry:
	return _by_id.get(id)

func has(id: StringName) -> bool:
	return _by_id.has(id)

## Does what choosing the entry does; false for an unknown, greyed or actionless one.
func run(id: StringName) -> bool:
	var entry: Entry = find(id)
	if entry == null or not entry.action.is_valid() or not entry.is_enabled():
		return false
	entry.action.call()
	return true

## The top-level paths that hold anything, in BAR's order.
func menus() -> Array[String]:
	var found: Array[String] = []
	for entry: Entry in _entries:
		var top: String = entry.path.get_slice("/", 0)
		if top not in found:
			found.append(top)
	var ordered: Array[String] = []
	for name: String in BAR:
		if name in found:
			ordered.append(name)
	for name: String in found:
		if name not in ordered:
			ordered.append(name)
	return ordered

## A menu's entries as they stand in it.
func entries(path: String) -> Array[Entry]:
	var found: Array[Entry] = []
	for entry: Entry in _entries:
		if entry.path == path:
			found.append(entry)
	found.sort_custom(func(a: Entry, b: Entry) -> bool:
		return a.order < b.order or (a.order == b.order and a.sequence < b.sequence))
	return found

static func is_developer_path(path: String) -> bool:
	return path == DEVELOPER or path.begins_with(DEVELOPER + "/")

static func is_world_path(path: String) -> bool:
	return path == WORLD or path.begins_with(WORLD + "/")

## Every entry that does something, as "Place › Submenu › Label" lines in BAR's order: the tree for
## the tests and the docs. Providers are named without what they hold at the moment.
func tree(with_developer: bool = true) -> PackedStringArray:
	var lines: PackedStringArray = []
	for menu: String in menus():
		if not with_developer and is_developer_path(menu):
			continue
		_walk(menu, lines)
	return lines

func _walk(path: String, lines: PackedStringArray) -> void:
	for entry: Entry in entries(path):
		match entry.kind:
			Kind.SEPARATOR:
				continue
			Kind.SUBMENU:
				_walk(entry.child_path(), lines)
			_:
				lines.append(path.replace("/", " › ") + " › " + entry.label)

## The id of the entry a tree() line names, or &"".
func id_at(line: String) -> StringName:
	var at: int = line.rfind(" › ")
	if at < 0:
		return &""
	var path: String = line.substr(0, at).replace(" › ", "/")
	var label: String = line.substr(at + 3)
	# A submenu is no line of its own: an entry may share its label (the Settings window's tab openers).
	for entry: Entry in _entries:
		if entry.path == path and entry.label == label and entry.kind != Kind.SEPARATOR and entry.kind != Kind.SUBMENU:
			return entry.id
	return &""
