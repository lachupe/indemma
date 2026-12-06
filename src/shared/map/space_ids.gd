class_name SpaceIds
extends RefCounted

# What names a space and says what an entry of it states, as the space rules read it (ARCH.16): the ids and their slugs,
# the way a space is entered by, the frame its numbers are seeded from, the rejected and hand-owned entries, the keys an id
# embeds bound to the map's. Hashed with the rules (RulesHash.SOURCES), since a change here changes the spaces' ids and
# fronts. SpaceSchema (the files' shape, their reading and writing) and OverlayKeys (the keys of an overlay file) call it.
#
# Threads: nothing here keeps state.

## The largest storey a stored position or frame may name (OverlaySchema.POSITION_STOREYS is this).
const POSITION_STOREYS: float = 64.0

## A space entry's `state` words (OverlaySchema.SPACE_STATES): a candidate turned down, kept so the rules do not offer it again,
## and one taken back over a layer that turned it down.
const REJECTED: String = "rejected"

const PREFIX: String = "space:"

## Whether `entry` (a space's line, any layer or the layers merged) is turned down. false for a value that is no object.
static func is_rejected(entry: Variant) -> bool:
	return entry is Dictionary and str((entry as Dictionary).get("state", "")) == REJECTED

## Whether `entry` states which rooms the space holds, by `rooms`, or changes what the rules found by `add` or `remove`.
static func names_members(entry: Variant) -> bool:
	return entry is Dictionary and ((entry as Dictionary).has("rooms") or (entry as Dictionary).has("add") or (entry as Dictionary).has("remove"))

## Whether `entry`, the line of `id`, is a hand's own space: it lists its rooms, is not turned down, and `stored` (found.json's
## spaces by id, any value) does not hold the id.
static func hand_owned(entry: Variant, id: String, stored: Variant) -> bool:
	return entry is Dictionary and (entry as Dictionary).has("rooms") and not is_rejected(entry) \
		and not (stored is Dictionary and (stored as Dictionary).has(id))

# --- Ids and names (DESIGN 2.4) -------------------------------------------------------------------------------------

## A name as an id's slug: lower case, every run of other characters one "-", none at either end; "place" for a name of
## no letter or digit.
static func slug(name: String) -> String:
	var lower: String = name.to_lower()
	var out: String = ""
	var gap: bool = false
	for index: int in range(lower.length()):
		var code: int = lower.unicode_at(index)
		var plain: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if plain:
			if gap and not out.is_empty():
				out += "-"
			out += char(code)
			gap = false
		else:
			gap = true
	return out if not out.is_empty() else "place"

## The id a space named `name` takes: `space:<slug>`, or `-2`, `-3` ... on it where `taken` holds it already.
static func mint(name: String, taken: Dictionary) -> String:
	var base: String = PREFIX + slug(name)
	if not taken.has(base):
		return base
	var number: int = 2
	while taken.has("%s-%d" % [base, number]):
		number += 1
	return "%s-%d" % [base, number]

## The name made up for a space the rules and the hand named nothing: "a cave in the Misty Mountains #12".
static func made_up_name(family: String, zone: String, number: int) -> String:
	return "a %s in %s #%d" % [family if not family.is_empty() else "place", zone if not zone.is_empty() else "the wild", number]

# --- The way a space is entered by ----------------------------------------------------------------------------------

## A way's key, "<outside room> <direction>".
static func way_key(room: String, direction: String) -> String:
	return "%s %s" % [room, direction]

## A way's key as [room, direction]; ["", ""] for none.
static func way_of(key: String) -> PackedStringArray:
	var cut: int = key.rfind(" ")
	if cut <= 0:
		return PackedStringArray(["", ""])
	return PackedStringArray([key.left(cut), key.substr(cut + 1)])

## The room a way leads into, of the rooms `members` (a set): of the rooms the way's exit leads to (`targets`, in the
## exit's order), the one on the frame's base cell (`base`, the cell storey 0 is chosen by, which a space's frame was
## seeded with from the room its way led into); else the member on the base cell (`ordered`, the members in their
## order); else the first the exit leads to; else "". `cell_of` gives a room's MMapper cell. A record that names the
## room itself (`into`, where the map gives another: a way out only, a rule's choice past the exit) is not asked.
static func way_into(targets: Array, members: Dictionary, ordered: Array, base: Variant, cell_of: Callable) -> String:
	var first: String = ""
	for target: Variant in targets:
		if not members.has(str(target)):
			continue
		if first.is_empty():
			first = str(target)
		if base is Vector3i and cell_of.call(str(target)) == base:
			return str(target)
	var at_base: String = member_at(ordered, base, cell_of)
	return at_base if not at_base.is_empty() else first

## The first of `ordered` whose MMapper cell is `base`, "" for none.
static func member_at(ordered: Array, base: Variant, cell_of: Callable) -> String:
	if not base is Vector3i:
		return ""
	for room: Variant in ordered:
		if cell_of.call(str(room)) == base:
			return str(room)
	return ""

## A stored frame's base cell, or null.
static func base_of(frame: Variant) -> Variant:
	if frame is Dictionary and valid_frame(frame):
		var base: Array = (frame as Dictionary)["base"]
		return Vector3i(int(base[0]), int(base[1]), int(base[2]))
	return null

# --- The rules' spaces and found.json -------------------------------------------------------------------------------

## The room a space is entered at, from its record (found.json's, the rules', bound to map ids, its `members` in order):
## its `into` where it names one; else, of the rooms its front's exit leads to, the one on its frame's base cell, else
## the member there, else the first (way_into()); else its first member. For a space entered from nowhere (no `front`):
## its `into`, else the member on its frame's base cell, else its first member. "" for one with no members. `targets`
## func(room, direction) -> Array (the rooms an exit leads to), `cell_of` func(room) -> Vector3i or null.
static func room_inside(entry: Dictionary, targets: Callable, cell_of: Callable) -> String:
	var members: Array = entry.get("members", [])
	var first: String = str(members[0]) if not members.is_empty() else ""
	if entry.get("into") is String and not str(entry["into"]).is_empty():
		return str(entry["into"])
	var base: Variant = base_of(entry.get("frame"))
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	if front.is_empty():
		var at_base: String = member_at(members, base, cell_of)
		return at_base if not at_base.is_empty() else first
	var held: Dictionary = {}
	for room: Variant in members:
		held[str(room)] = true
	var way: PackedStringArray = way_of(front)
	var found: String = way_into(targets.call(way[0], way[1]), held, members, base, cell_of)
	return found if not found.is_empty() else first

## The numbers a found space's frame is seeded with, once (DESIGN 2.3; LayoutPlacement.seed_frame() seeds a layout's
## alike): `base` the MMapper cell of `seed`, the room its way leads into (the room it is shown from where it is entered
## from nowhere), and for an open space (a perch) `toward`, from it to the first other of `members` as MMapper drew
## them. In the stored form; {} where `cell_of` knows no `seed`.
static func seeded_frame(seed: String, members: Array, open: bool, cell_of: Callable) -> Dictionary:
	var at: Variant = cell_of.call(seed)
	if not at is Vector3i:
		return {}
	var base: Vector3i = at
	var frame: Dictionary = {"base": [base.x, base.y, base.z]}
	if open:
		var toward: Array = [1, 0, 0]
		for room: Variant in members:
			var there: Variant = cell_of.call(str(room))
			if str(room) == seed or not there is Vector3i:
				continue
			var offset: Vector3i = (there as Vector3i) - base
			if absi(offset.y) > absi(offset.x):
				toward = [0, 1 if offset.y > 0 else -1, 0]
			elif offset.x != 0:
				toward = [1 if offset.x > 0 else -1, 0, 0]
			break
		frame["toward"] = toward
	return frame

## A space's front and frame as the rules hand them on (SpaceRules.emit(), FEAT.83 step 4): the main way `room`
## `side` as `front` ("" for a space entered from nowhere), `frame` seeded from `inside` (the room the way leads into,
## or the one it is shown from), and `into` where the map would give another room inside under that frame. Into `entry`.
static func put_front(entry: Dictionary, room: String, side: String, inside: String, targets: Callable, cell_of: Callable) -> void:
	if not room.is_empty():
		entry["front"] = way_key(room, side)
	var frame: Dictionary = seeded_frame(inside, entry.get("members", []), bool(entry.get("open", false)), cell_of)
	if not frame.is_empty():
		entry["frame"] = frame
	if not inside.is_empty() and room_inside(entry, targets, cell_of) != inside:
		entry["into"] = inside

# --- A space's entry as a layer says it (held so in memory) --------------------------------------------------------

## Whether a key is one only the map can resolve (MapCatalogue.room_of_key()): any key with a prefix but the game's id
## (`mume:`, which the layout resolves itself): `mm:<MMapper id>`, and any other form, which names no room and is said so.
static func stored_key(key: String) -> bool:
	return key.contains(":") and not key.begins_with(RoomKey.SERVER_PREFIX)

## The map id a stored key names in `catalogue`: for `mm:` keys the room they name there, where it has one and `source`
## binds it (MapCatalogue.room_of_key(), FIX.941). Anything else -- `mume:<server id>`, a map id, a key the map cannot
## resolve -- comes back as it is: the layout resolves `mume:` keys itself (SpaceNesting.resolve_key()).
static func bound_key(key: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	if catalogue == null or not stored_key(key):
		return key
	var id: String = catalogue.room_of_key(key, source)
	return id if not id.is_empty() else key

## A space's id, or the frame a position or a size names, with each room key it embeds passed through
## `translate`. Ids are `<kind>:<room key>`, the key the door room's (SpaceRules, the editor), with a
## second key after ">" for a second space at one door and "#<n>" after that for a third. A hand's id that
## embeds no key -- `village:hobbiton` -- comes back as it was, and so does the world's frame, "".
static func map_space_id(id: String, translate: Callable) -> String:
	var cut: int = id.find(":")
	if cut <= 0:
		return id
	var rest: String = id.substr(cut + 1)
	var suffix: String = ""
	var mark: int = rest.rfind("#")
	if mark >= 0 and rest.substr(mark + 1).is_valid_int():
		suffix = rest.substr(mark)
		rest = rest.left(mark)
	var parts: PackedStringArray = rest.split(">")
	for index: int in range(parts.size()):
		parts[index] = str(translate.call(parts[index]))
	return id.left(cut + 1) + ">".join(parts) + suffix

## A space's id as held in memory, from the id a file wrote: `house:fp:...` is `house:2447`, which is the
## id the rules give the space of that door room (SpaceRules keys by SpaceNesting.key_of()).
static func bound_space_id(id: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	return map_space_id(id, func(part: String) -> String: return bound_key(part, catalogue, source))

## A room's `position`: {"at": [east, north(, storey)]} with an optional `frame`, `was`, `over` and `afloat`, or
## {"keep": true}; `origin` and `evidence` where a command wrote it (valid_provenance()).
## A space's `frame` (SPACE_FIELDS): {"base": [x, y, z]}, whole numbers, and for a perch "toward": [x, y, 0], one step
## east, west, north or south.
static func valid_frame(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).has("base"):
		return false
	for key: Variant in value:
		if not str(key) in ["base", "toward"]:
			return false
	var whole: Callable = func(axis: Variant) -> bool: return ((axis is float or axis is int) and is_finite(float(axis))) and float(axis) == floorf(float(axis))
	var base: Variant = value["base"]
	if not base is Array or (base as Array).size() != 3 or not (base as Array).all(whole) or absf(float(base[2])) > POSITION_STOREYS:
		return false
	if not (value as Dictionary).has("toward"):
		return true
	var toward: Variant = value["toward"]
	return toward is Array and (toward as Array).size() == 3 and (toward as Array).all(whole) \
		and absi(int(toward[0])) + absi(int(toward[1])) == 1 and int(toward[2]) == 0

## The matcher's thresholds (section 3). A find keeps a stored id when their members' Jaccard index is at least
## KEEP_SHARE, or at least FRONT_SHARE with the same front way (FEAT.83 DESIGN 2.4: the way, "<outside room>
## <direction>", stands for the front room and the room entered both). A pair's score, which orders the greedy pass,
## adds FRONT_BONUS for the same front way.
const KEEP_SHARE: float = 0.5
