class_name GroundItems
extends Node

# What MUME says is lying on the floor of the room.
#
# Named for the loose items a room happens to hold, not for its contents in general: the
# furniture a room is built with is its props (RoomProps, placed by MapProps), which are a
# different thing and are read from the map and the overlay rather than observed.
#
# There is no GMCP package for room contents -- Room.Info describes the room and Room.Chars
# its people, and nothing carries the ground -- so the only structured sight of an item is
# the <object> tag in MUME's XML, which MMapper now relays instead of stripping.
#
# Where that tag turns up depends on how MUME nests it. An <object> inside the room's own
# markup arrives as a child of a room element rather than on its own, because MMapper hands
# over whole elements with their children inside them, so both shapes are looked for. Tags
# inside speech and combat are deliberately ignored: a weapon named in a blow is being swung,
# and an item named in a tell is being talked about, and neither is on the floor.
#
# Two things this cannot do yet, both because the element arrives without the line it stood
# in: it cannot tell a room listing from an inventory or equipment listing, and it cannot
# tell an item that has since been picked up from one still lying there. The list is
# therefore what MUME has named in this room since the player arrived, and it is cleared on
# every move. Narrowing it needs MMapper to say which line an element came from.
#
# MMapper now does say it: MMapper.Room.Contents is the room's own object list, read off the
# room display, in MUME's order, with the containers told apart (see room_contents.gd). Once
# one has arrived, that list is what lies here and the markup is no longer read for it, since a
# top-level <object> may just as well be something in the player's own pack. The containers
# among the objects are drawn as chests of their own by the container view, so the pile only
# stands in for the rest (pile_items()), while `items` still names everything for the room
# panel, a container with what is known of it.
#
# When a list is cleared matters as much as what is in it. The room element of a move comes
# before MMapper.Map.Position, and the explorer clears on every move, so the new room's objects
# used to be wiped the moment the move arrived. A room element now starts the list again
# itself, and the move that follows it leaves it standing; and a list from MMapper.Room.Contents
# is kept by a move into the very room it names (`keeps`), which happens when a position is
# applied late, once the map has loaded.

signal objects_changed(items: PackedStringArray)

## Categories whose objects are on the ground rather than in somebody's hand or mouth.
const GROUND_CATEGORIES: PackedStringArray = ["room", "entity"]
## A room can name a great many things. Past this the pile stops growing, which keeps the
## tooltip readable and the scene cheap.
const LIMIT: int = 24

var items: PackedStringArray = []
## What the pile stands in for once MMapper.Room.Contents is read: the objects that are not
## containers, each as the room panel names it.
var loose: PackedStringArray = []
## MMapper.Room.Contents' objects as they came (RoomContents.objects: index, line, name, count, container, keyword,
## target, state), containers too, for the loot rows (LootRows.from_objects(), FEAT.24), which count as MUME counts.
var objects: Array[Dictionary] = []
## True once MMapper.Room.Contents has filled the list; the markup is not read for it then.
var from_contents: bool = false
## What stays where it is (FixedObjects): named in the room panel's list, but no part of the loose pile. Set by the readers' composition.
var fixed: FixedObjects = FixedObjects.new()
## Asked by clear() while the list is MMapper's: true when that list names the room the body
## has just been put in, which a move there must not wipe. Set by the container view.
var keeps: Callable = Callable()
## True from a room element until the move after it, which leaves its objects standing.
var _room_pending: bool = false

func listen(stream: XmlStream) -> void:
	stream.element_received.connect(receive)

func receive(element: Dictionary) -> void:
	if not XmlStream.category(element) in GROUND_CATEGORIES:
		return
	if from_contents:
		return
	if XmlStream.tag(element) == "room":
		# A room display names everything lying there, so it starts the list again; the move it
		# belongs to comes after it and must not wipe it.
		items = PackedStringArray()
		_room_pending = true
		for text: String in collect(element):
			if items.size() >= LIMIT:
				break
			if not text.is_empty() and not text in items:
				items.append(text)
		objects_changed.emit(items)
		return
	var added: bool = false
	for text: String in collect(element):
		if items.size() >= LIMIT:
			break
		# MUME names the same thing again every time the room is looked at.
		if text.is_empty() or text in items:
			continue
		items.append(text)
		added = true
	if added:
		objects_changed.emit(items)

## Every object named by this element or anything inside it, itself included.
static func collect(element: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	if XmlStream.tag(element) == "object":
		var text: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
		if not text.is_empty():
			found.append(text)
	for child: Variant in XmlStream.children(element):
		if child is Dictionary:
			found.append_array(collect(child))
	return found

## Called on every move. What was on the floor of the last room is not evidence about this
## one, and saying otherwise would be inventing knowledge the player does not have.
##
## Two lists survive it, because they already are about the new room: one a room element began
## just before this move, and one MMapper.Room.Contents gave for the room moved into.
##
## `whole`: empty it whatever it came from and go back to reading the markup until the next MMapper.Room.Contents,
## for when the link has gone or a window starts over.
func clear(whole: bool = false) -> void:
	if whole:
		from_contents = false
		_room_pending = false
		objects.clear()
	elif from_contents:
		if keeps.is_valid() and bool(keeps.call()):
			return
	elif _room_pending:
		_room_pending = false
		return
	if items.is_empty() and loose.is_empty():
		return
	items = PackedStringArray()
	loose = PackedStringArray()
	objects.clear()
	objects_changed.emit(items)

## The room's objects from MMapper.Room.Contents, each a Dictionary as RoomContents keeps them.
## A line MUME folded several objects into is named as many times, so the room panel counts it.
func take_contents(listed: Array) -> void:
	from_contents = true
	_room_pending = false
	items = PackedStringArray()
	loose = PackedStringArray()
	objects.clear()
	for object: Variant in listed:
		if not object is Dictionary:
			continue
		objects.append(object)
		var named: String = shown_name(object)
		if named.is_empty():
			continue
		var container: bool = bool((object as Dictionary).get("container", false))
		for copy: int in range(clampi(int((object as Dictionary).get("count", 1)), 1, LIMIT)):
			if items.size() >= LIMIT:
				break
			items.append(named + state_words((object as Dictionary).get("state", {})) if container else named)
			if not container and not (fixed != null and fixed.is_fixed(object as Dictionary)):
				loose.append(named)
	objects_changed.emit(items)

## What the pile stands in for: everything named while the markup is read, and everything but
## the containers once MMapper's list is, since those are drawn as themselves.
func pile_items() -> PackedStringArray:
	return loose if from_contents else items

## The loot rows of what lies here (LootRows, FEAT.24), made by `rows`: from MMapper's objects once they are read, each
## with the target MUME counts it by; from the markup's names before, with none.
func loot_rows(rows: LootRows) -> Array[Dictionary]:
	return rows.from_objects(objects) if from_contents else rows.from_names(items)

## An object as the room panel names it: MUME's own name for it where the display marked one
## up, and otherwise its line, without the full stop.
static func shown_name(object: Dictionary) -> String:
	var name: Variant = object.get("name")
	if name != null and not str(name).strip_edges().is_empty():
		return str(name).strip_edges()
	return str(object.get("line", "")).strip_edges().trim_suffix(".")

## What is known of a container, in plain words after its name -- " (locked)", " (open, empty)" --
## or nothing while nothing is. Only what MMapper's state says as true or false.
static func state_words(state: Variant) -> String:
	if not state is Dictionary:
		return ""
	var known: Dictionary = state
	var words: PackedStringArray = []
	if known.get("open") == true:
		words.append("open")
	elif known.get("locked") == true:
		words.append("locked")
	elif known.get("open") == false:
		words.append("closed")
	if known.get("pickproof") == true:
		words.append("pickproof")
	if known.get("empty") == true:
		words.append("empty")
	return "" if words.is_empty() else " (%s)" % ", ".join(words)
