class_name SpaceSchema
extends RefCounted

# Overlay schema 4 (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.1-2.4): the shape spaces are written in and held in
# memory (FEAT.83 step 5: no other shape of a space is kept), and how room positions are written.
#
#   A space:  `space:<slug>` id; `family`; `parent` (an id, "" the world); `frame` (numbers, LayoutPlacement
#             .frame_numbers()); `front`, the main way, "<outside room> <direction>"; `into`, the room inside where the map
#             would give another (SpaceIds.room_inside()); `portals`, only what a hand set, keyed by the way each serves (MAIN_WAY
#             for the main way's where a layer does not name it): the front's `at` (absolute, cells of the parent frame,
#             the rectangle's centre), `size` (cells), `facing`, `own`, `look` ("none": nothing drawn; "door": a legend's
#             home, whose display is "instance"), `stands` ("room"); another way's `look` ("model" or "none"), `icon`,
#             `model`, `evidence`, `sized`, `sized_front`, `sink`, and `at` (cells of the frame its model stands in) and
#             `facing` where a hand moved or turned it (FEAT.84; with no `look`, the rules' model). `display` "instance",
#             "miniature", "hidden" or "group"; the layout says "portal" for an instance (said_display()). The readers
#             below (said_fit(), said_ways() ...) are the layout's way into it.
#   A room:   `position` is the world's alone; `local` {space, at, was, ...} its place in its space; a `size` made in its
#             space says `"in": "local"`. Held in memory as the files write them; read and written by place_in(),
#             put_place(), size_frame(), put_size() alone.
#   found.json: its spaces the same (`front`, `frame`, `into`; the rules' SpaceRules.emit() alike). A layer of schema 3 or
#             older (a user's file, pandora.json) is read into schema 4 once (spaces_from_v3()), and names spaces by the ids
#             before FEAT.83's rekey: read through the table it wrote (IDS, translate_ids()); a save writes schema 4.
#
# Threads: nothing here keeps state; the table is JsonFile.cached()'s.

## The table of the rekey (FEAT.83 step 3): each id a file wrote before it, by the form a file writes it and the
## map's, to the id the space has now.
## The overlay schema's number (OverlaySchema.SCHEMA), kept under this name for src/shared/map/space_rules.gd, whose text keys found.json
## (RulesHash.SOURCES); other code says OverlaySchema.SCHEMA.
const SCHEMA: int = OverlaySchema.SCHEMA
const IDS: String = "res://data/overlays/space_ids.json"
const INSTANCE: String = "instance"
const ACCEPTED: String = "accepted"
## How a space is drawn, the layout's word (MapLayout.DISPLAYS) to the word a layer writes (the values of this table): an
## instance is the layout's "portal", and a legend's home is an instance whose front Portal looks "door" (said_display()). The
## first layout word of a file word is the one a layer's word is read as.
const DISPLAYS: Dictionary[String, String] = {
	"portal": INSTANCE, "miniature": "miniature", "hidden": "hidden", "group": "group", "legendhome": INSTANCE,
}
## A Portal's look, as a hand states it (DESIGN 2.1).
const LOOK_NONE: String = "none"
const LOOK_DOOR: String = "door"
const LOOK_MODEL: String = "model"
## How many room units a cell is across (Grid.SIZE): a schema-3 footprint's `size` is in units, a Portal's in cells.
const UNITS: float = Grid.SIZE  # FIX.800: the one home of a cell's size
## The key of `portals` for the Portal of a space's main way, whichever way that is, where a layer does not name the way
## (a hand's word over the rules' way in, the editor's on a space whose `front` it does not state): laid over the main
## way's Portal (front_said(); SpaceEntries.resolve_entry()). No way's key is one word.
const MAIN_WAY: String = "front"
## A Portal's place as a layer of schema 3 or older said it, read once (spaces_from_v3()): room units round the middle
## of the room its way leaves from, which the layout reads where no `at` is said over it (LayoutPlacement.stated_fit())
## and a save writes as the absolute `at` (file_to_v4()). Nothing writes it otherwise.
const OFFSET: String = "offset"

# --- What an entry says (ARCH.7): the one place each question about a space's entry is answered ------------------------

## Whether a hand picks the space's rooms: it names a `rule` to find them with, or lists them (`rooms`).
static func hand_picks_rooms(entry: Variant) -> bool:
	return entry is Dictionary and ((entry as Dictionary).has("rule") or (entry as Dictionary).has("rooms"))

## The rooms an exit of `catalogue` leads to, as a Callable func(room, direction) -> Array ([] for a room it lacks).
static func catalogue_targets(catalogue: MapCatalogue) -> Callable:
	return func(room: String, direction: String) -> Array:
		return ExitRule.of_room(catalogue.rooms, room, direction) if catalogue != null and catalogue.rooms.has(room) else []

## A room's MMapper cell in `catalogue`, as a Callable func(room) -> Vector3i, or null for a room it lacks.
static func catalogue_cells(catalogue: MapCatalogue) -> Callable:
	return func(room: String) -> Variant:
		if catalogue == null or not catalogue.rooms.has(room):
			return null
		var p: Array = catalogue.rooms[room]["map_position_enu"]
		return Vector3i(int(p[0]), int(p[1]), int(p[2]))

## `entry` (schema 4) under the frame `frame` with the room it is entered at kept: `into` names that room where the map
## would give another under the new frame, and goes where it would not. A frame stored once (DESIGN 2.3) laid over a find
## whose own was seeded otherwise. In place; returns `entry`.
static func reframe(entry: Dictionary, frame: Dictionary, targets: Callable, cell_of: Callable) -> Dictionary:
	var inside: String = SpaceIds.room_inside(entry, targets, cell_of)
	entry["frame"] = frame
	entry.erase("into")
	if not inside.is_empty() and SpaceIds.room_inside(entry, targets, cell_of) != inside:
		entry["into"] = inside
	return entry

## The Portal a space's entry states for its main way: `portals` under its `front`, with what it says under MAIN_WAY
## over it; {} for none.
static func front_said(entry: Dictionary) -> Dictionary:
	if not entry.get("portals") is Dictionary:
		return {}
	var portals: Dictionary = entry["portals"]
	var said: Variant = portals.get(str(entry["front"])) if entry.get("front") is String and not str(entry["front"]).is_empty() else null
	var main: Variant = portals.get(MAIN_WAY)
	if not main is Dictionary:
		return said if said is Dictionary else {}
	if not said is Dictionary:
		return main
	var both: Dictionary = (said as Dictionary).duplicate()
	both.merge(main, true)
	return both

## The display an entry says, in the layout's words (MapLayout.DISPLAYS): an "instance" is drawn as a "portal", or is a
## legend's home (LayoutPlacement.LEGEND_HOME) where its front Portal looks "door"; "" where it says none.
static func said_display(entry: Dictionary) -> String:
	if str(front_said(entry).get("look", "")) == LOOK_DOOR:
		return LayoutPlacement.LEGEND_HOME
	if not entry.has("display"):
		return ""
	return said_word(str(entry["display"]))

## The layout's word for a display word a layer wrote: the first of DISPLAYS to write it ("instance" is "portal"), the word itself
## where none does.
static func said_word(file_word: String) -> String:
	for layout_word: String in DISPLAYS:
		if DISPLAYS[layout_word] == file_word:
			return layout_word
	return file_word

## Whether an entry says how its space is drawn: its `display`, or a front Portal that looks "door" (a legend's home).
static func says_display(entry: Dictionary) -> bool:
	return entry.has("display") or str(front_said(entry).get("look", "")) == LOOK_DOOR

## The display a layer writes for one the layout says (MapLayout.DISPLAYS): "instance" for a "portal" and a legend's home
## (whose front Portal then looks "door", said_display()), the word itself otherwise.
static func written_display(display: String) -> String:
	return DISPLAYS.get(display, display)

## What a hand stated of its front Portal, in the placer's terms (LayoutPlacement.stated_fit()): `cell_at` the Portal's
## centre, absolute, in cells of the parent's frame; `at` a layer of schema 3's place round the room outside (OFFSET);
## `size` in room units; `facing` and `own` as said. {} for none.
static func said_fit(entry: Dictionary) -> Dictionary:
	var portal: Dictionary = front_said(entry)
	var fit: Dictionary = {}
	if portal.get("at") is Array:
		fit["cell_at"] = (portal["at"] as Array).duplicate()
	if portal.get(OFFSET) is Array:
		fit["at"] = (portal[OFFSET] as Array).duplicate()
	if portal.get("size") is Array:
		fit["size"] = [float(portal["size"][0]) * UNITS, float(portal["size"][1]) * UNITS]
	if portal.has("facing"):
		fit["facing"] = portal["facing"]
	if bool(portal.get("own", false)):
		fit["own"] = true
	if bool(portal.get("claim", false)):
		fit["claim"] = true      # its size the layout's claim only, a rule's: no hand box for the drawn front (SpaceEntries.list_portals())
	return fit

## Whether a hand wants nothing drawn at its main way: its front Portal looks "none" (LocalSpaceRoot.configure()).
static func said_nothing_outside(entry: Dictionary) -> bool:
	return str(front_said(entry).get("look", "")) == LOOK_NONE

## Whether a hand stands the space on the floor of its main way's outside room: its front Portal's `stands` "room".
static func said_stands(entry: Dictionary) -> bool:
	return str(front_said(entry).get("stands", "")) == "room"

## The other ways in a hand said (its Portals but the front's), by key, each as the layout keeps a hand's way in
## (record["hand_ways"], SpaceEntries.place_side_doors(), list_portals()): {room, side, display?, icon?, model?,
## evidence?, size?, front?, sink?, at?, facing?}. `display` "portal" where it looks "model" with no icon or model of its
## own, "plain" where it looks "none" with one (or placed); unsaid it follows OverlaySchema.entrance_display().
static func said_ways(entry: Dictionary) -> Array:
	var ways: Array = []
	if not entry.get("portals") is Dictionary:
		return ways
	var portals: Dictionary = entry["portals"]
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	var keys: Array = portals.keys()
	keys.sort()
	for key: Variant in keys:
		if str(key) == front or str(key) == MAIN_WAY or not portals[key] is Dictionary:
			continue
		var portal: Dictionary = portals[key]
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		var said: Dictionary = {"room": way[0], "side": way[1]}
		var drawn: bool = portal.has("icon") or portal.has("model")
		var look: String = str(portal.get("look", LOOK_MODEL if drawn else LOOK_NONE))
		var placed: bool = portal.has("at") or portal.has("facing")
		if look == LOOK_MODEL and not drawn:
			said["display"] = "portal"
		elif look == LOOK_NONE and (drawn or (placed and portal.has("look"))):
			said["display"] = "plain"
		# Another way's `at` and `facing` (FEAT.84): with no look of its own, the rules' model placed (display "rule").
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["sized", "size"], ["sized_front", "front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"]]:
			if portal.has(pair[0]):
				said[pair[1]] = portal[pair[0]]
		ways.append(said)
	return ways

## Moves an entry's main way to the way `key` ("" for none), in place: its `front`, its `into` (`into`, the room inside
## where the map would give another, else none), and the hand's front Portal with it (under its old `front`, or
## MAIN_WAY where it stated none) -- its place, size and look are the main way's -- where a hand's Portal at that way goes.
static func move_front(entry: Dictionary, key: String, into: String) -> void:
	var was: String = str(entry["front"]) if entry.get("front") is String else MAIN_WAY
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	var front_portal: Variant = portals.get(was)
	portals.erase(was)
	portals.erase(key)
	if front_portal is Dictionary and not (front_portal as Dictionary).is_empty() and not key.is_empty():
		portals[key] = front_portal
	if key.is_empty():
		entry.erase("front")
	else:
		entry["front"] = key
	if into.is_empty():
		entry.erase("into")
	else:
		entry["into"] = into
	if portals.is_empty():
		entry.erase("portals")
	else:
		entry["portals"] = portals

## The Portal a hand states at the way `key` of `entry` (a copy, {} for none), and writes `portal` back there (none
## where it is empty): the editor's steps on one Portal.
static func portal_said(entry: Dictionary, key: String) -> Dictionary:
	var portals: Variant = entry.get("portals")
	var said: Variant = (portals as Dictionary).get(key) if portals is Dictionary else null
	return (said as Dictionary).duplicate(true) if said is Dictionary else {}

static func put_portal(entry: Dictionary, key: String, portal: Dictionary) -> void:
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	if portal.is_empty():
		portals.erase(key)
	else:
		portals[key] = portal
	if portals.is_empty():
		entry.erase("portals")
	else:
		entry["portals"] = portals

# --- A hand's layer -------------------------------------------------------------------------------------------------

## A layer of schema 4 as the layout holds it, in place: as written (spaces and room lines alike). "" or the first
## problem.
static func file_from_v4(candidate: Dictionary) -> String:
	candidate["schema"] = OverlaySchema.SCHEMA
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary:
		for id: Variant in spaces:
			if not spaces[id] is Dictionary:
				return "Overlay entry spaces/%s must be an object" % id
	return ""

## A hand's layer as a save writes it (FEAT.83 step 6; OverlayIO.save_file()), in place: schema 4, its spaces and room
## lines as held but a Portal's OFFSET (a layer of schema 3's, read once) made its absolute `at` round the room its way
## leaves from as `catalogue`'s layout draws it (where it has that room; else kept). "" or the first problem.
static func file_to_v4(candidate: Dictionary, catalogue: MapCatalogue = null) -> String:
	candidate["schema"] = OverlaySchema.SCHEMA
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary and catalogue != null and catalogue.layout != null:
		var layout: MapLayout = catalogue.layout
		for id: Variant in spaces:
			var entry: Variant = spaces[id]
			if not entry is Dictionary or not (entry as Dictionary).get("portals") is Dictionary:
				continue
			for key: Variant in entry["portals"]:
				var portal: Variant = entry["portals"][key]
				if not portal is Dictionary or not (portal as Dictionary).get(OFFSET) is Array:
					continue
				var room: String = SpaceNesting.resolve_key(layout, SpaceIds.way_of(str(key))[0]) if str(key) != MAIN_WAY \
					else str(layout.front_way(StringName(SpaceIds.bound_space_id(str(id), catalogue))).get("room", ""))
				if room.is_empty() or not layout.rooms.has(room):
					continue
				var offset: Array = portal[OFFSET]
				var centre: Vector2 = layout.centre_of(room) + Vector2(float(offset[0]), float(offset[1])) / UNITS
				portal["at"] = [snappedf(centre.x, 0.0001), snappedf(centre.y, 0.0001)]
				(portal as Dictionary).erase(OFFSET)
	return ""

# --- A room's lines (schema 4, held so in memory) -------------------------------------------------------------------
#
# A room has one place: `position`, in the world, or `local` {space, at, was}, in that space (DESIGN 2.1); a `size`
# counts in the world, or with "in": "local" in its `local` space (a `local` of a space alone, no `at`, where only the
# size was made there). The layout (MapLayout.hand_position(), hand_local(), RoomPositions.hand_size_line()) and the
# editor's steps read and write them here alone.

## The space a room line's place is in: its `local` space where its `local` has an `at`; "" (the world) otherwise.
static func place_frame(entry: Dictionary) -> String:
	var local: Variant = entry.get("local")
	if local is Dictionary and (local as Dictionary).has("at"):
		return str((local as Dictionary).get("space", ""))
	return ""

## The frame a room line's `size` was made in: its `local` space where the size says "in": "local", else "" (the world).
static func size_frame(entry: Dictionary) -> String:
	var size: Variant = entry.get("size")
	if not size is Dictionary or str((size as Dictionary).get("in", "")) != "local":
		return ""
	var local: Variant = entry.get("local")
	return str((local as Dictionary).get("space", "")) if local is Dictionary else ""

## The room's place made in `frame` ("" the world), as {at, was, keep ...} (no `space`): its `position` for the world, its
## `local` where that names `frame` and places it; {} for none. A copy.
static func place_in(entry: Dictionary, frame: String) -> Dictionary:
	if frame.is_empty():
		return (entry["position"] as Dictionary).duplicate(true) if entry.get("position") is Dictionary else {}
	var local: Variant = entry.get("local")
	if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame or not (local as Dictionary).has("at"):
		return {}
	var line: Dictionary = (local as Dictionary).duplicate(true)
	line.erase("space")
	return line

## The room's place, whichever frame it is made in: [frame, line] (place_frame(), place_in()), ["", {}] for none.
static func place_of(entry: Dictionary) -> Array:
	var frame: String = place_frame(entry)
	var line: Dictionary = place_in(entry, frame)
	if frame.is_empty() and line.is_empty():
		return ["", {}]
	return [frame, line]

## Writes `line` ({at, was ...}; {} to take it out) as the room's place in `frame` ("" the world), in place: its world
## `position`, or its `local` in a space (DESIGN 2.1: a room has its place in the world and in its current space; the
## other stays).
static func put_place(entry: Dictionary, frame: String, line: Dictionary) -> void:
	if frame.is_empty():
		if line.is_empty():
			entry.erase("position")
		else:
			entry["position"] = line.duplicate(true)
		return
	if line.is_empty():
		if place_frame(entry) == frame:
			drop_local_place(entry)
		return
	var local: Dictionary = {"space": frame}
	local.merge(line.duplicate(true), true)
	local.erase("frame")
	entry["local"] = local
	# A size made in another space no longer counts there: the line names one space.
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local" and size_frame(entry) != frame:
		entry.erase("size")

## Writes `line` ({cells ...}; {} to take it out) as the room's size in `frame` ("" the world), in place: "in": "local"
## and its `local` naming `frame` for a space (a `local` of another space goes: the line names one space).
static func put_size(entry: Dictionary, frame: String, line: Dictionary) -> void:
	if line.is_empty():
		entry.erase("size")
		var local: Variant = entry.get("local")
		if local is Dictionary and not (local as Dictionary).has("at"):
			entry.erase("local")
		return
	var size: Dictionary = line.duplicate(true)
	size.erase("frame")
	size.erase("in")
	if not frame.is_empty():
		size["in"] = "local"
		var local: Variant = entry.get("local")
		if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame:
			entry["local"] = {"space": frame}
	elif entry.get("local") is Dictionary and not (entry["local"] as Dictionary).has("at"):
		entry.erase("local")
	entry["size"] = size

## Takes the room's place in a space out of its `local`, in place: the `local` goes, or keeps its space alone where the
## room's size counts there.
static func drop_local_place(entry: Dictionary) -> void:
	var local: Variant = entry.get("local")
	if not local is Dictionary:
		return
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local":
		entry["local"] = {"space": str((local as Dictionary).get("space", ""))}
	else:
		entry.erase("local")

## Points a room line's place and size made in the space `from` at the space `to` ("" the world), in place; whether it
## changed.
static func repoint_room(entry: Dictionary, from: String, to: String) -> bool:
	var local: Variant = entry.get("local")
	if from.is_empty() or not local is Dictionary or str((local as Dictionary).get("space", "")) != from:
		return false
	if to.is_empty():
		var place: Dictionary = place_in(entry, from)
		var size: Variant = entry.get("size")
		var sized: bool = size is Dictionary and str((size as Dictionary).get("in", "")) == "local"
		entry.erase("local")
		if not place.is_empty():
			entry["position"] = place
		if sized:
			(entry["size"] as Dictionary).erase("in")
	else:
		local["space"] = to
	return true

## Lays one layer's room line over the one under it (MapOverlay.layer()): a copy of `patch` whose `local` that only names
## the space its size counts in keeps the place the line under it gives the room in that space (a layer that sizes the
## room there keeps where the one under it put it); `under` loses a size made in its `local` space where the patch
## places the room in another.
static func lay_room_over(under: Dictionary, patch: Dictionary) -> Dictionary:
	var over: Dictionary = patch.duplicate(true)
	if over.get("local") is Dictionary and under.get("local") is Dictionary:
		if str((over["local"] as Dictionary).get("space", "")) == str((under["local"] as Dictionary).get("space", "")):
			if not (over["local"] as Dictionary).has("at"):
				over["local"] = (under["local"] as Dictionary).duplicate(true)
		elif not over.has("size") and under.get("size") is Dictionary and str((under["size"] as Dictionary).get("in", "")) == "local":
			# A size made in the space the line under named counts nowhere once the room's place is in another.
			under.erase("size")
	return over

# --- A layer of schema 3 or older, read once ------------------------------------------------------------------------

## A layer of schema 3 or older (a user's file, pandora.json ...): its spaces in schema 4, in place, as a load reads it
## once. Each one's `anchor` is its `front` (and `into` where it names the room inside), its `footprint`, `outside: none`,
## `stands: anchor` and a legend's home its front Portal (under MAIN_WAY where it names no anchor: a hand's word over the
## rules' way in), a footprint's `at` the Portal's OFFSET, its `entrances` (`outsides` before them) Portals of their own,
## and `display` "portal" an "instance". What schema 4 cannot say -- an anchor naming no room or no side, a way in's own
## footprint -- is left out, each with a warning. Returns the warnings.
static func spaces_from_v3(candidate: Dictionary) -> Array[String]:
	var warnings: Array[String] = []
	var spaces: Variant = candidate.get("spaces", {})
	if not spaces is Dictionary:
		return warnings
	for id: Variant in spaces:
		if not spaces[id] is Dictionary:
			continue
		var record: Dictionary = (spaces[id] as Dictionary).duplicate(true)
		if record.has("outsides"):
			var ways: Array = record.get("entrances", []) if record.get("entrances") is Array else []
			if record["outsides"] is Array:
				ways.append_array(record["outsides"])
			record["entrances"] = ways
			record.erase("outsides")
		var anchor: Dictionary = record["anchor"] if record.get("anchor") is Dictionary else {}
		var front: String = ""
		if not anchor.is_empty():
			if str(anchor.get("room", "")).is_empty() or str(anchor.get("side", "")).is_empty():
				warnings.append("Space %s: its anchor %s names no room or no side, left out" % [id, anchor])
			else:
				front = SpaceIds.way_key(str(anchor["room"]), str(anchor["side"]))
		for entrance: Variant in record.get("entrances", []):
			if entrance is Dictionary and (entrance as Dictionary).has("footprint"):
				warnings.append("Space %s: the footprint of its way in at %s %s is left out" % [id, entrance.get("room", ""), entrance.get("side", "")])
				(entrance as Dictionary).erase("footprint")
		# What it says of its main way's Portal with no anchor (a hand's footprint over the rules' way in): the Portal of
		# the main way, whichever it is (MAIN_WAY).
		var converted: Dictionary = space_to_v4(record, front if not front.is_empty() else MAIN_WAY)
		var out: Dictionary = converted["record"]
		if anchor.get("to") is String and not front.is_empty():
			out["into"] = anchor["to"]
		if not str(converted["problem"]).is_empty():
			warnings.append("Space %s: %s" % [id, converted["problem"]])
		spaces[id] = out
	return warnings

## One space of schema 3 in schema 4 (spaces_from_v3()): `front` the way key it is entered by (MAIN_WAY where it names
## none). A footprint's `at`, room units round the middle of the room the way leaves from, is the front Portal's `offset`
## (OFFSET). Ids are the caller's. Returns {"record", "problem"}.
static func space_to_v4(record: Dictionary, front: String) -> Dictionary:
	var out: Dictionary = {}
	# What a layer already says in schema 4 (a tool that writes it into an older file) is kept.
	var portals: Dictionary = (record["portals"] as Dictionary).duplicate(true) if record.get("portals") is Dictionary else {}
	var front_portal: Dictionary = (portals.get(front, {}) as Dictionary).duplicate(true) if portals.get(front) is Dictionary else {}
	var problem: String = ""
	for field: Variant in record:
		match str(field):
			"anchor", "entrances", "footprint", "outside", "stands", "portals":
				pass
			"display":
				var display: String = str(record[field])
				if display == "portal":
					out["display"] = INSTANCE
				elif display == LayoutPlacement.LEGEND_HOME:
					out["display"] = INSTANCE
					front_portal["look"] = LOOK_DOOR
				else:
					out["display"] = record[field]
			_:
				out[field] = record[field] if not record[field] is Dictionary and not record[field] is Array else record[field].duplicate(true)
	var footprint: Dictionary = record.get("footprint", {}) if record.get("footprint") is Dictionary else {}
	if footprint.has("at"):
		front_portal[OFFSET] = (footprint["at"] as Array).duplicate()
	if footprint.has("size"):
		front_portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
	if footprint.has("facing"):
		front_portal["facing"] = footprint["facing"]
	if bool(footprint.get("own", false)):
		front_portal["own"] = true
	if str(record.get("outside", "")) == "none":
		front_portal["look"] = LOOK_NONE
	if str(record.get("stands", "")) == "anchor":
		front_portal["stands"] = "room"
	for entrance: Variant in record.get("entrances", []):
		if not entrance is Dictionary:
			continue
		var said: Dictionary = entrance
		var display: String = OverlaySchema.entrance_display(said)
		var portal: Dictionary = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["size", "sized"], ["front", "sized_front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"]]:
			if said.has(pair[0]):
				portal[pair[1]] = said[pair[0]]
		portals[SpaceIds.way_key(str(said.get("room", "")), str(said.get("side", "")))] = portal
	if not front.is_empty() and front != MAIN_WAY:
		out["front"] = front
	if not front_portal.is_empty():
		portals[front] = front_portal
	if not portals.is_empty():
		out["portals"] = portals
	return {"record": out, "problem": problem}

## The room lines of a layer of schema 3 or older (a user's file, pandora.json, readings_ways.json ...), in place, as a
## load reads them once (OverlayIO.read_file()): each by room_from_v3(). Returns the warnings.
static func rooms_from_v3(candidate: Dictionary) -> Array[String]:
	var warnings: Array[String] = []
	var rooms: Variant = candidate.get("rooms", {})
	if not rooms is Dictionary:
		return warnings
	for key: Variant in rooms:
		if not rooms[key] is Dictionary:
			continue
		var converted: Dictionary = room_from_v3(rooms[key])
		if not str(converted["problem"]).is_empty():
			warnings.append("Room %s: %s" % [key, converted["problem"]])
		rooms[key] = converted["entry"]
	return warnings

## One room's line of schema 3 in schema 4 (rooms_from_v3()), its frames already the ids they have now: a `position`
## made in a space (its `frame`) is its `local` there, a world one keeps no `frame`; a `size` made in a space says
## "in": "local". Where it says a position in a space and a `local` both, the position wins (it was written after).
## Returns {"entry", "problem"}.
static func room_from_v3(entry: Dictionary) -> Dictionary:
	var out: Dictionary = entry.duplicate(true)
	var problem: String = ""
	var position: Variant = out.get("position")
	if position is Dictionary:
		var frame: String = str((position as Dictionary).get("frame", ""))
		(position as Dictionary).erase("frame")
		if not frame.is_empty():
			var local: Dictionary = {"space": frame}
			local.merge(position)
			out["local"] = local
			out.erase("position")
	var size: Variant = out.get("size")
	if size is Dictionary:
		var frame: String = str((size as Dictionary).get("frame", ""))
		(size as Dictionary).erase("frame")
		if not frame.is_empty():
			size["in"] = "local"
			if not out.get("local") is Dictionary:
				out["local"] = {"space": frame}
			elif str((out["local"] as Dictionary).get("space", "")) != frame:
				problem = "a size in %s and a place in %s" % [frame, (out["local"] as Dictionary).get("space", "")]
				(size as Dictionary).erase("in")
				out.erase("size")
	return {"entry": out, "problem": problem}

# --- Layers written before the rekey --------------------------------------------------------------------------------

## The rekey's table (IDS' `ids`): old id -> new id. Empty where there is none. JsonFile.cached(): read once while the file
## stays as it is, shared, read only.
static func table() -> Dictionary:
	var parsed: Variant = JsonFile.cached(IDS)
	return parsed["ids"] if parsed is Dictionary and (parsed as Dictionary).get("ids") is Dictionary else {}

## A space's stored number (FEAT.106): what settles a tie between two spaces placed alike (LayoutPlacement.placing_order(),
## LocalSpaceRoot's claims) and what every look a space seeds is seeded with (seed_of()). found.json stores it for the
## rules' spaces (the found tool carries it and mints one for a new find), the hand layer for a hand's own
## (tools/place_by_hand.py, OpsMembership mint one for a new space; tools/space_numbers.py). The numbers were minted once
## in the order of the ids before FEAT.83's rekey, so every tie settles as it did. -1 where `layout` has no such space or
## it stores none (a test's made-up space, a user's file of a space made before FEAT.106).
static func number_of(layout: MapLayout, id: String) -> int:
	if layout == null:
		return -1
	var said: Variant = (layout.space(StringName(id)).get("entry", {}) as Dictionary).get("number")
	return int(said) if said is int or said is float else -1

## The text a look of the space `id` is seeded with ("town:" + it, "smial:" + it, a ruin's corner ...): its stored number,
## never its id; the id only where it stores none (number_of()), and for the world.
static func seed_of(layout: MapLayout, id: String) -> String:
	var number: int = number_of(layout, id)
	return str(number) if number >= 0 else id

## Whether the space `a` goes before `b` where all else ties: by their stored numbers; by the ids where either has none.
static func precedes(layout: MapLayout, a: String, b: String) -> bool:
	var first: int = number_of(layout, a)
	var second: int = number_of(layout, b)
	if first >= 0 and second >= 0:
		return first < second
	return a < b

## The id a space has now, for one a file wrote before the rekey; the id itself where the table has none.
static func rekeyed(id: String) -> String:
	return str(table().get(id, id))

## A layer of schema 3 or older, in place: every space id it names (a space's own, its `parent` and `taken_by`, the frame
## of a room's `position` and `size`, the space of its `local`) through `map` (the rekey's table, table()). Returns how
## many it changed.
static func translate_ids(candidate: Dictionary, map: Dictionary) -> int:
	if map.is_empty():
		return 0
	var changed: int = 0
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary:
		var renamed: Dictionary = {}
		for id: Variant in spaces:
			var entry: Variant = spaces[id]
			if entry is Dictionary:
				var parent: Variant = (entry as Dictionary).get("parent")
				if parent is String and map.has(parent):
					entry["parent"] = map[parent]
					changed += 1
				if (entry as Dictionary).get("taken_by") is Array:
					var taken: Array = []
					for other: Variant in entry["taken_by"]:
						taken.append(map.get(other, other) if other is String else other)
						changed += 1 if other is String and map.has(other) else 0
					entry["taken_by"] = taken
			var now: String = str(map.get(str(id), str(id)))
			if now != str(id):
				changed += 1
			if renamed.has(now) and renamed[now] is Dictionary and entry is Dictionary:
				(renamed[now] as Dictionary).merge(entry, true)
			else:
				renamed[now] = entry
		candidate["spaces"] = renamed
	var rooms: Variant = candidate.get("rooms", {})
	if rooms is Dictionary:
		for key: Variant in rooms:
			var entry: Variant = rooms[key]
			if not entry is Dictionary:
				continue
			for field: String in ["position", "size"]:
				var line: Variant = (entry as Dictionary).get(field)
				if line is Dictionary and (line as Dictionary).get("frame") is String and map.has(line["frame"]):
					line["frame"] = map[line["frame"]]
					changed += 1
			var local: Variant = (entry as Dictionary).get("local")
			if local is Dictionary and (local as Dictionary).get("space") is String and map.has(local["space"]):
				local["space"] = map[local["space"]]
				changed += 1
	return changed
