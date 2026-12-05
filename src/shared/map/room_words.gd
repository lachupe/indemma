class_name RoomWords
extends RefCounted

# The words of a room as the rules read them (ARCH.25): one casing (lower case), one whitespace (a run collapsed to a
# single space, the ends stripped) and one seam between the name and the description, " . ", which no word list
# matches across: the seam is a sentence end, so `stone walls` cannot be made of a name ending "Stone" and a
# description beginning "Walls" (a seam of " " made it so). The description is what the catalogue's field() holds, and
# that is already the Discovery filter's (docs/current/map-knowledge.md): no rule applies it again.
#
# Map layer; pure statics over a catalogue, no state but the one pattern, made at class load (a static initializer
# runs once before any thread reads the class, which is why it is not a lazy `if _x == null:` cache) and each room's words,
# kept in the catalogue's own memo (MapCatalogue.derived_keep()) and so as old as the map.
#
# Every rule that reads a room's name and description reads them here (room_ceiling, room_ways, way_openings,
# room_ways_builder, ground_way_builder, room_borders, sky_rule, spiral_stair, path_climbs, map_presentation); a rule that
# holds a layout's raw rooms and no catalogue (MapLayout.death_words()) joins with normalize() and SEAM. ProfileKnowledge's
# legacy_fingerprint() stays on its own text: it is the hash old records were made with.

static var _spaces: RegEx = RegEx.create_from_string("\\s+")

## The seam between a room's name and its description.
const SEAM: String = " . "

## Lower case, whitespace collapsed to one space, the ends stripped.
static func normalize(text: String) -> String:
	return _spaces.sub(text.to_lower(), " ", true).strip_edges()

## The catalogue's memo table (MapCatalogue.derived_get()) holding a room's words by its id: a room's text is read by many
## rules, any thread, and does not change while the map is held.
const MEMO: StringName = &"room_words"

## {name, description, contents, joined} of a room, each normalized (contents: one line per entry, the lines
## joined by SEAM); joined is name + SEAM + description, the text the rules of a room's words read. Made once for each
## room of a catalogue; the dictionary is shared, so a caller does not change it.
static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	var kept: Variant = catalogue.derived_get(MEMO, id)
	if kept != null:
		return kept
	var name: String = normalize(str(catalogue.rooms[id].get("name", "")))
	var description: String = normalize(catalogue.field(id, "description"))
	var lines := PackedStringArray()
	for line: String in catalogue.field(id, "contents").split("\n"):
		var one: String = normalize(line)
		if not one.is_empty():
			lines.append(one)
	return catalogue.derived_keep(MEMO, id, {"name": name, "description": description, "contents": SEAM.join(lines), "joined": normalize(name + SEAM + description)})

## What `of()` calls `joined`, for the rules that read nothing else.
static func joined(catalogue: MapCatalogue, id: String) -> String:
	return str(of(catalogue, id)["joined"])

## A room's name, normalized.
static func name_of(catalogue: MapCatalogue, id: String) -> String:
	return str(of(catalogue, id)["name"])

## A room's description, normalized (the catalogue's field, Discovery's filter already applied).
static func description_of(catalogue: MapCatalogue, id: String) -> String:
	return str(of(catalogue, id)["description"])

static func room_texts(catalogue: MapCatalogue, id: String) -> Dictionary:
	var room: Dictionary = catalogue.rooms[id]
	var contents: Array[String] = []
	for line: String in catalogue.field(id, "contents").split("\n"):
		var clean: String = RoomWords.normalize(line)
		if not clean.is_empty():
			contents.append(clean)
	return {
		"name": RoomWords.normalize(str(room.get("name", ""))),
		"description": RoomWords.normalize(catalogue.field(id, "description")),
		"note": RoomWords.normalize(catalogue.field(id, "note")),
		"contents": contents,
	}
