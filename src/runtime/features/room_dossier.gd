class_name RoomDossier
extends RefCounted

# Everything known about one room, for the room details window (FEAT.26, src/runtime/hud/room_details_window.gd): a General
# part for players and Developer parts that say how Indemma draws the room and why -- where each value came from and
# what decided it. A plain data shape, which the window renders and copies:
#
#   {"key": the room's stable key ("mume:1234"), "name",
#    "sections": [{"title", "developer": bool, "rows": [{"label", "value", "why" (optional), "source" (optional)}]}]}
#
# build() reads what the explorer holds (Sources); whatever is missing -- no window, no session, a headless test --
# is skipped and its rows are left out. No file is read: it is asked again on every room change while the window is
# open. A section with nothing to say is left out, and so is a row.
#
# It lives in features, beside the HUD that shows it: it reads the window, the session's doors and the geometry
# editor's place words, which src/map may not name (tests/architecture_layers.txt). The developer CLI's room query
# (tools/geo_tool.gd, query_room) is the model for Placement.

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

## What build() reads, each optional: null (or empty) leaves its rows out.
class Sources extends RefCounted:
	## The bake's story (heights.json) for the Height section; null or not loaded where there is none.
	var story: HeightStory = null
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	## The window that draws the map: where a room is drawn, its built view and props, the exit lines, the theory mobs.
	var window: MapWindow = null
	## Whether MUME said the doors of the body's room are open.
	var door_state: DoorStateScript = null
	## What `look <dir>` showed, filed by the collector.
	var exits: ExitDatabase = null
	## Who MUME says is in the body's room.
	var room_chars: RoomChars = null
	## The room the body stands in, "" for none.
	var body_room: String = ""
	## The last MMapper.Map.Position, {} before one.
	var last_position: Dictionary = {}
	## NotableMobs.notables: each notable by key, with the stable keys of its `rooms`.
	var notables: Dictionary = {}

const RAW_WHILE_DISCOVERING: String = "Shown with Discovery off."
const BARE_ID_LENGTH: int = 3
const ID_LEADS: Array[String] = ["(", "[", "room ", "rooms ", "anchor ", "to ", "into ", "at ", "with ", "from ",
	"north ", "east ", "south ", "west ", "up ", "down ", "house-"]

## The directions in the order the exits are listed.
const ORDER: Array[String] = ["north", "east", "south", "west", "up", "down"]
## Longest a value is shown before it is cut.
const VALUE_LIMIT: int = 240

## The load flags in words (MMapper's names otherwise lower-cased).
const LOAD_WORDS: Dictionary = {"HERB": "herbs", "WATER": "water", "FOOD": "food", "KEY": "a key", "TREASURE": "treasure",
	"ARMOUR": "armour", "WEAPON": "weapons", "MULE": "a mule", "HORSE": "a horse", "PACK_HORSE": "a pack horse",
	"TRAINED_HORSE": "a trained horse", "ROHIRRIM": "a Rohirrim horse", "WARG": "a warg", "BOAT": "a boat",
	"ATTENTION": "attention", "TOWER": "a tower (view)", "CLOCK": "a clock", "MAIL": "the post", "STABLE": "a stable",
	"WHITE_WORD": "the white word", "DARK_WORD": "the dark word", "EQUIPMENT": "equipment", "COACH": "a coach",
	"FERRY": "a ferry", "DEATHTRAP": "a deathtrap"}
## The mob flags in words.
const MOB_WORDS: Dictionary = {"RENT": "inn (rent)", "SHOP": "shop", "WEAPON_SHOP": "weapon shop",
	"ARMOUR_SHOP": "armour shop", "FOOD_SHOP": "food shop", "PET_SHOP": "pet shop", "GUILD": "guild",
	"SCOUT_GUILD": "scout guild", "MAGE_GUILD": "mage guild", "CLERIC_GUILD": "cleric guild",
	"WARRIOR_GUILD": "warrior guild", "RANGER_GUILD": "ranger guild", "AGGRESSIVE_MOB": "aggressive mobs",
	"ELITE_MOB": "elite mobs", "QUEST_MOB": "quest mobs", "PASSIVE_MOB": "passive mobs", "SUPER_MOB": "super mobs",
	"MILKABLE": "something to milk", "RATTLESNAKE": "rattlesnakes"}
## The room's own fields in words, by field and flag.
const NATURE_WORDS: Dictionary = {
	"light": {"DARK": "dark", "LIT": "lit"},
	"sundeath": {"SUNDEATH": "the sun reaches it", "NO_SUNDEATH": "no sun"},
	"align": {"EVIL": "evil", "GOOD": "good", "NEUTRAL": "neutral"},
	"portable": {"PORTABLE": "portals reach it", "NOT_PORTABLE": "no portal"},
	"ridable": {"RIDABLE": "ridable", "NOT_RIDABLE": "not ridable"},
}
const NATURE_LABELS: Dictionary = {"light": "Light", "sundeath": "Sun", "align": "Alignment", "portable": "Portals",
	"ridable": "Riding"}

## What each field means, for the details window's tooltips (FEAT.27): "Section/Label" -> the words a player reads.
## Written from the code and the contracts, not guessed: what the field is, its units or coordinate space where it has
## one, how Indemma uses it, and which override decides the value shown. `help_for()` stands in for a section's own
## words where a row has none of its own.
const HELP: Dictionary = {
	"Room/Name": "The room's name as MMapper's map has it. The card's title shows the same name, shortened where it would cover the icons.",
	"Room/Area": "The area MMapper files this room under.",
	"Room/Region": "The region the overlay groups this room into, which gives rooms of one region the same look. Set by hand or by a rule.",
	"Room/MUME id": "MUME's own number for the room, as MMapper read it off the game. The map id below is the one Indemma shows and copies.",
	"Room/Map id": "The map's own number for this room: what the card shows beside the name, and what its copy icon puts on the clipboard.",
	"Room/Stable key": "The room's key across runs (mume:, then MUME's id). Every authored change to the room is filed under this key.",
	"Nature/Terrain": "The kind of ground MMapper gives the room.",
	"Nature/Sky": "Whether the sky stands open over the room, is roofed, or is rock: what is drawn above it.",
	"Nature/Light": "Whether MUME has the room dark, and whether it is lit regardless.",
	"Nature/Sun": "Whether the sun reaches this room, or never does.",
	"Nature/Alignment": "The room's alignment as MMapper has it: good, evil or neutral.",
	"Nature/Portals": "Whether a mage's portal can reach this room.",
	"Nature/Riding": "Whether a mount may be ridden here.",
	"Features & services/Found here": "What MMapper's load flags say the room holds: a shop's wares, water, food, a stable's horses.",
	"Features & services/Who and what": "MMapper's mob flags: which kinds of creature live or trade here.",
	"Features & services/Services": "The services the room offers in play, read from the map's flags, its name and its saved contents.",
	"Features & services/Guild": "The guild whose hall this is, where the map says so.",
	"Features & services/Keepers": "The keepers MMapper places here (an innkeeper, a shopkeeper). The card's verbs open their windows.",
	"Exits/North": "The way out to the north: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Exits/East": "The way out to the east: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Exits/South": "The way out to the south: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Exits/West": "The way out to the west: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Exits/Up": "The way up out of the room: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Exits/Down": "The way down out of the room: where it goes, and what is known of it -- a door, its name and whether MUME last said it was open, and the exit's flags (a climb, a fall, a one-way).",
	"Note/Note": "The mapper's own note on this room, from MMapper's map. A note is written by hand; the description under it is the map's own text.",
	"Description/Text": "The room's description as MMapper's map gives it: the words a player reads on looking. The card shows them cut to its line; here they are whole.",
	"Contents/Saved": "What MMapper's map says lies in this room, saved when the map was made. Who is here right now is the room card's, and the developer's Live rows.",
	"Where/MMapper cell": "The room's cell on MMapper's integer map: x east, y north, z up, in map units.",
	"Where/Drawn as": "How Indemma draws the room's place: in the world, in a miniature, in an instance entered through a model, or hidden.",
	"Where/Spaces": "The spaces this room lies in, outermost first.",
	"Where/Space": "The space itself: its id, how it is drawn, whether it was placed by hand or by a rule, and its storey.",
	"Where/Storey": "The storey of the layout the room stands on.",
	"Who is here/Keepers": "The keepers MMapper places here, from the room's mob flags.",
	"Who is here/Map marks": "MMapper's informarks for this room, where it has any.",
	"Who is here/Notables": "The notable figures the data files place in this room.",
	"Who is here/In theory": "Who the room's own data suggests is here: the mob database's entries, each with the evidence for it.",
	"Who is here/Present now": "Who MUME says is in your body's room at this moment (live). The room card lists them.",
	"Discovery/Visited": "Whether your character has entered this room, kept in the profile. In Discovery mode an unentered room is not drawn or shown.",
	"Discovery/Seen": "Whether this room has been seen from next door, kept in the profile.",
	"Placement/Frame": "The frame the room's positions are given in: the world's, or a space's own. Every position and transform for the room is read in this frame; one given in another is moved into it.",
	"Placement/Our cell": "The room's cell in Indemma's own frame, where a hand edit, a rule or the space's layout has moved it from MMapper's (shown after an arrow).",
	"Placement/Rect": "The rectangle the room covers in its frame, in cells.",
	"Placement/Size": "The room's size in cells.",
	"Placement/Scale": "The room's scale in its frame, where it is not one.",
	"Placement/World centre": "Where the room's centre stands in world coordinates, as the built view has it.",
	"Placement/Placed by": "What put the room where it is drawn: the map's own cell, a space's layout, a rule, or a hand placement that is kept.",
	"Placement/Moved by": "A hand edit or a found.json move that put the room elsewhere, with the rule it came from and where it was before.",
	"Placement/Hand position": "A hand-placed position for the room: where it stands now, in which frame, and where it was moved from.",
	"Height/Floor": "The room's floor height in levels: the land under it (or its miniature) plus its own raising.",
	"Height/Baked floor": "The floor the world bake gave the room (data/world/heights.json): what the fine grid holds under its flat core.",
	"Height/Source": "Where the room's floor comes from: the bake's grid (a room of the world on storey 0), its storey (the ground at its centre plus whole storeys), or its frame (a miniature or instance, laid out on its own).",
	"Height/Sides": "The kind of each of the room's four sides in the bake's grid: flat, a slope, steep or a cliff, from the drop to what lies across.",
	"Height/Storey": "The room's storey in the world and the one reason for it, with where the reason came from: the layout (stacked over or under another room), the bake's rule (the room's words) or a hand statement. A room put on storey 0 had none.",
	"Height/Statement": "A hand height statement that names this room (data/overlays/heights_hand.json): its kind, the other rooms, why, who made it, and whether the bake held it.",
	"Height/Unmet": "A way up or down with this room at one end that the bake could not keep, with the step it needed and the rise it got, and why.",
	"Height/Origin": "Where the room's raising came from: the map, a rule, or a hand edit.",
	"Height/Group": "The raising group the room belongs to, and why it was put in it.",
	"Overlay": "The overlay's merged entry for this room, key by key: every authored change and the value it gives.",
	"Sources": "Where each field's value came from: the layer that won, why it won, and the values it won over.",
	"Live": "What MUME is saying now, live: your body's last position, the doors of the room you are in, and who is in it.",
	"Edges": "Each way out's one record, shared by both rooms of the edge (EdgeWay): how it passes, what opens, what closes each face, the door and its look, an archway, a Portal, what is secret -- and in why, what said each part. The builders read its door; the rest they still decide for themselves.",
	"Ways": "How a way out is drawn where the rooms do not simply touch: the stair or ladder, a road, a door's look, or an arrow for a jump.",
	"Look": "How the room is drawn: its region's and its own culture, masonry, wall kit, materials and light, from the overlay and the rules.",
}

## What the details window's tooltip says of the row `label` of section `title` (FEAT.27); "" where nothing is known.
static func help_for(title: String, label: String) -> String:
	var row: String = str(HELP.get(title + "/" + label, ""))
	return row if not row.is_empty() else str(HELP.get(title, ""))

static func build(sources: Sources, id: String) -> Dictionary:
	var result: Dictionary = {"key": "", "name": "", "sections": []}
	if sources == null or sources.catalogue == null or id.is_empty() or not sources.catalogue.room_table.has(id):
		return result
	var catalogue: MapCatalogue = sources.catalogue
	result["key"] = OverlayKeys.stable_key(catalogue, id)
	result["name"] = catalogue.room_table.name_of(id)
	var sections: Array[Dictionary] = []
	if catalogue.mapped(id):
		sections.append(identity(sources, id))
		sections.append(nature(sources, id))
		sections.append(features(sources, id))
		sections.append(exits(sources, id))
		sections.append(text_section("Note", "Note", catalogue.field(id, "note"), "MMapper"))
		sections.append(text_section("Description", "Text", catalogue.field(id, "description"), "MMapper"))
		sections.append(text_section("Contents", "Saved", catalogue.field(id, "contents"), "MMapper"))
		sections.append(where(sources, id))
		sections.append(who(sources, id))
	else:
		result["name"] = "Undiscovered"
	sections.append(discovery(sources, id))
	if catalogue.mapped(id):
		sections.append(RoomNotesLines.section(RoomNotes.of(catalogue, str(result["key"]))))
	sections.append(look(sources, id))
	sections.append(overlay_section(sources, id))
	sections.append(placement(sources, id))
	sections.append(height(sources, id))
	sections.append(props(sources, id))
	sections.append(ways(sources, id))
	sections.append(edges(sources, id))
	sections.append(provenance(sources, id))
	sections.append(live(sources, id))
	var behind: PackedStringArray = unfound_rooms(catalogue, id)
	var keys: PackedStringArray = []
	for far: String in behind:
		keys.append(OverlayKeys.stable_key(catalogue, far))
	var kept: Array = []
	for section: Dictionary in sections:
		if not behind.is_empty():
			section["rows"] = (section["rows"] as Array).filter(func(row: Dictionary) -> bool: return not names_room(row, behind, keys))
		if not (section["rows"] as Array).is_empty():
			kept.append(section)
	result["sections"] = kept
	return result

## The dossier as plain text, for Copy all: the name and key, then each section's title and its rows, the developer's
## sections only where `developer`, behind the same divider the window draws them with.
static func to_text(dossier: Dictionary, developer: bool) -> String:
	var lines: PackedStringArray = []
	lines.append("%s (%s)" % [str(dossier.get("name", "")), str(dossier.get("key", ""))])
	var developer_started: bool = false
	for section: Variant in dossier.get("sections", []):
		if not section is Dictionary:
			continue
		if bool((section as Dictionary).get("developer", false)) and not developer:
			continue
		if bool((section as Dictionary).get("developer", false)) and not developer_started:
			developer_started = true
			lines.append("")
			lines.append("── for developers ──")
		lines.append("")
		lines.append("== %s ==" % str(section.get("title", "")))
		for row: Variant in section.get("rows", []):
			if not row is Dictionary:
				continue
			var line: String = "%s: %s" % [str(row.get("label", "")), str(row.get("value", ""))]
			if not str(row.get("source", "")).is_empty():
				line += "  [%s]" % str(row["source"])
			lines.append(line)
			if not str(row.get("why", "")).is_empty():
				lines.append("    why: " + str(row["why"]))
	return "\n".join(lines)

# --- Building blocks -------------------------------------------------------------------------------------------------

static func section(title: String, developer: bool) -> Dictionary:
	return {"title": title, "developer": developer, "rows": []}

## Adds a row where `value` says something. A row whose value is only MMapper's own, or a standing rule's or the
## engine's derived figure, is marked routine (FEAT.27): where it came from is not written under it in the normal
## view -- one section label is enough there -- while the full provenance stays in the data, for the developer
## sections, the explanations and the copies.
static func add(into: Dictionary, label: String, value: Variant, source: String = "", why: String = "") -> void:
	var shown: String = short(value)
	if shown.is_empty():
		return
	var row: Dictionary = {"label": label, "value": shown}
	if not source.is_empty():
		row["source"] = source
		row["routine"] = not overridden(source)
	if not why.is_empty():
		row["why"] = why.left(VALUE_LIMIT * 2)
	(into["rows"] as Array).append(row)

## Whether `source` says more than MMapper's own data or a standing rule's figure: a hand edit, an overlay layer,
## the profile's discovery, the data notables, or what was seen live. Those are named where a normal field shows
## them; everything else is routine (add()).
static func overridden(source: String) -> bool:
	for prefix: String in ["hand", "overlay", "found.json", "live", "profile", "data notables"]:
		if source.begins_with(prefix):
			return true
	return false

## A value in short words: numbers snapped, cells as x, y, z, collections as JSON, all cut at VALUE_LIMIT.
static func short(value: Variant, limit: int = VALUE_LIMIT) -> String:
	var text: String = ""
	match typeof(value):
		TYPE_NIL:
			return ""
		TYPE_BOOL:
			text = "yes" if value else "no"
		TYPE_FLOAT:
			text = str(snappedf(float(value), 0.01))
		TYPE_VECTOR3I:
			var cell: Vector3i = value
			text = "%d, %d, %d" % [cell.x, cell.y, cell.z]
		TYPE_VECTOR2I:
			var pair: Vector2i = value
			text = "%d × %d" % [pair.x, pair.y]
		TYPE_VECTOR3:
			var point: Vector3 = value
			text = "%.2f, %.2f, %.2f" % [point.x, point.y, point.z]
		TYPE_VECTOR2:
			var flat: Vector2 = value
			text = "%.2f, %.2f" % [flat.x, flat.y]
		TYPE_RECT2:
			var rect: Rect2 = value
			text = "at %.2f, %.2f size %.2f × %.2f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
		TYPE_DICTIONARY, TYPE_ARRAY:
			if (value is Dictionary and (value as Dictionary).is_empty()) or (value is Array and (value as Array).is_empty()):
				return ""
			text = JSON.stringify(value)
		TYPE_PACKED_STRING_ARRAY:
			text = ", ".join(value as PackedStringArray)
		_:
			text = str(value)
	text = text.strip_edges()
	return text if text.length() <= limit else text.left(limit - 1) + "…"

## A flag's word from `words`, else the flag lower-cased.
static func flag_word(flag: String, words: Dictionary) -> String:
	return str(words.get(flag, flag.to_lower().replace("_", " ")))

static func text_section(title: String, label: String, text: String, source: String) -> Dictionary:
	var found: Dictionary = section(title, false)
	if not text.strip_edges().is_empty():
		(found["rows"] as Array).append({"label": label, "value": text.strip_edges(), "source": source})
	return found

static func layout_of(sources: Sources) -> MapLayout:
	return sources.catalogue.layout

static func sky_word(sky: String) -> String:
	match sky:
		BakedRooms.OPEN: return "open sky"
		BakedRooms.ROOFED: return "roofed"
		BakedRooms.UNDERGROUND: return "underground (rock)"
	return sky

# --- General ----------------------------------------------------------------------------------------------------------

static func identity(sources: Sources, id: String) -> Dictionary:
	var catalogue: MapCatalogue = sources.catalogue
	var found: Dictionary = section("Room", false)
	add(found, "Name", catalogue.room_table.name_of(id), "MMapper")
	add(found, "Area", catalogue.field(id, "area"), "MMapper")
	if sources.overlay != null:
		add(found, "Region", sources.overlay.region_of(catalogue, id), "overlay regions")
	add(found, "MUME id", catalogue.room_table.server_of(id), "MMapper")
	add(found, "Map id", id, "MMapper")
	add(found, "Stable key", OverlayKeys.stable_key(catalogue, id), "OverlayKeys")
	return found

static func nature(sources: Sources, id: String) -> Dictionary:
	var catalogue: MapCatalogue = sources.catalogue
	var found: Dictionary = section("Nature", false)
	var terrain: String = catalogue.field(id, "terrain")
	add(found, "Terrain", terrain.capitalize(), "MMapper", "terrain " + terrain if not terrain.is_empty() else "")
	if sources.overlay != null:
		var sky: String = BakedRooms.look_sky(catalogue, id)
		add(found, "Sky", sky_word(sky), "SkyRule")
	for field: String in NATURE_WORDS:
		var flag: String = catalogue.field(id, field)
		if flag.is_empty():
			continue
		add(found, str(NATURE_LABELS[field]), flag_word(flag, NATURE_WORDS[field]), "MMapper", "%s %s" % [field, flag])
	return found

static func features(sources: Sources, id: String) -> Dictionary:
	var catalogue: MapCatalogue = sources.catalogue
	var found: Dictionary = section("Features & services", false)
	var load_flags: Array = catalogue.room_table.values(id, "loadflag")
	var mob_flags: Array = catalogue.room_table.values(id, "mobflag")
	var loads: PackedStringArray = []
	for flag: Variant in load_flags:
		loads.append(flag_word(str(flag), LOAD_WORDS))
	add(found, "Found here", ", ".join(loads), "MMapper load flags", JSON.stringify(load_flags))
	var mobs: PackedStringArray = []
	for flag: Variant in mob_flags:
		mobs.append(flag_word(str(flag), MOB_WORDS))
	add(found, "Who and what", ", ".join(mobs), "MMapper mob flags", JSON.stringify(mob_flags))
	add(found, "Services", PackedStringArray(BakedRooms.ids(catalogue, id, "services")), "MapPresentation.services")
	var guild: String = BakedRooms.word(catalogue, id, "guild")
	add(found, "Guild", guild, "MapPresentation.guild_kind", "from the guild flags, else the name and saved contents" if not guild.is_empty() else "")
	add(found, "Keepers", ", ".join(BakedRooms.ids(catalogue, id, "keepers")), "MapPresentation.keeper_roles")
	return found

static func exits(sources: Sources, id: String) -> Dictionary:
	var catalogue: MapCatalogue = sources.catalogue
	var found: Dictionary = section("Exits", false)
	var shown: Dictionary = catalogue.exits_of(id)
	var server: String = catalogue.room_table.server_of(id)
	var filed_key: String = RoomKey.server(server) if not server.is_empty() else ""
	var directions: Array = shown.keys()
	directions.sort_custom(func(a: Variant, b: Variant) -> bool:
		return (ORDER.find(a) if a in ORDER else 99) < (ORDER.find(b) if b in ORDER else 99))
	for direction: String in directions:
		var entry: Dictionary = shown[direction]
		if not BakedRooms.visible(catalogue, id, direction) and catalogue.room_table.leads(id, direction).is_empty():
			continue
		var parts: PackedStringArray = []
		var whys: PackedStringArray = []
		var names: PackedStringArray = []
		for target: String in catalogue.room_table.leads(id, direction):
			if catalogue.mapped(target):
				names.append("%s (%s)" % [catalogue.room_table.name_of(target), target])
		parts.append("→ " + (", ".join(names) if not names.is_empty() else "unknown"))
		var flags: Array = entry.get("flags", [])
		if "DOOR" in flags:
			var door: String = KnownExits.door_name(catalogue, id, direction)
			var state: String = ""
			if sources.door_state != null and id == sources.body_room:
				state = ", open" if sources.door_state.is_open(DoorStateScript.key_of(catalogue, id), direction) else ", shut"
			parts.append("door%s%s" % [" \"" + door + "\"" if not door.is_empty() else "", state])
			if not (entry.get("door_flags", []) as Array).is_empty():
				whys.append("door flags " + JSON.stringify(entry["door_flags"]))
		var words: PackedStringArray = ExitSigns.flag_words(catalogue, id, direction)
		if not words.is_empty():
			parts.append(", ".join(words))
		if sources.overlay != null:
			var road: Dictionary = KnownExits.road(catalogue, id, direction)
			if not road.is_empty():
				parts.append(str(road.get("classification", "road")))
		whys.append("exit flags " + JSON.stringify(flags))
		if sources.exits != null and not filed_key.is_empty():
			var filed: Dictionary = sources.exits.filed_exit(filed_key, direction)
			var seen: String = str(filed.get("description", filed.get("closed", ""))).strip_edges()
			if not seen.is_empty():
				whys.append("look %s: %s" % [direction, seen])
		add(found, direction.capitalize(), " · ".join(parts), "MMapper", "; ".join(whys))
	return found

static func where(sources: Sources, id: String) -> Dictionary:
	var layout: MapLayout = layout_of(sources)
	var found: Dictionary = section("Where", false)
	if layout == null:
		return found
	add(found, "MMapper cell", layout.mmapper_cell(id), "MMapper")
	var place: Array = DrawnPlace.place_of(layout, id)
	add(found, "Drawn as", str(place[0]).to_lower(), "DrawnPlace.place_of")
	add(found, "Spaces", place[3], "layout spaces")
	add(found, "Space", place[4], "DrawnPlace.space_words")
	add(found, "Storey", layout.storey_of(id), "MapLayout")
	return found

static func who(sources: Sources, id: String) -> Dictionary:
	var catalogue: MapCatalogue = sources.catalogue
	var found: Dictionary = section("Who is here", false)
	add(found, "Keepers", ", ".join(BakedRooms.ids(catalogue, id, "keepers")), "MMapper mob flags")
	add(found, "Map marks", ", ".join(catalogue.marks_of(id)), "MMapper MOB infomarks")
	var key: String = OverlayKeys.stable_key(catalogue, id)
	var notable: PackedStringArray = []
	for name: Variant in sources.notables:
		var entry: Variant = sources.notables[name]
		if entry is Dictionary and key in ((entry as Dictionary).get("rooms", []) as Array):
			notable.append(str((entry as Dictionary).get("title", name)))
	add(found, "Notables", ", ".join(notable), "data notables")
	if sources.window != null and sources.window.mobs != null:
		var mobs: PackedStringArray = []
		var whys: PackedStringArray = []
		for mob: Variant in sources.window.mobs.entries_of(catalogue, id):
			if mob is Dictionary:
				var n: int = int((mob as Dictionary).get("n", 1))
				mobs.append(("%d × " % n if n > 1 else "") + str(mob.get("name", mob.get("kind", ""))))
				whys.append("%s: %s" % [str(mob.get("source", "")), str(mob.get("line", mob.get("evidence", "")))])
		add(found, "In theory", ", ".join(mobs), "RoomMobs room_mobs.json", "; ".join(whys))
	if sources.room_chars != null and id == sources.body_room:
		var here: PackedStringArray = []
		for char_id: int in sources.room_chars.order:
			var occupant: Dictionary = sources.room_chars.occupants.get(char_id, {})
			if not occupant.is_empty():
				here.append(str(occupant.get("name", "?")))
		add(found, "Present now", ", ".join(here), "live Room.Chars")
	return found

static func discovery(sources: Sources, id: String) -> Dictionary:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(sources.catalogue)
	var found: Dictionary = section("Discovery", false)
	if not policy.enabled:
		return found
	add(found, "Visited", policy.visited.has(id), "profile")
	add(found, "Seen", policy.seen.has(id), "profile")
	return found

# --- Developer --------------------------------------------------------------------------------------------------------

static func hidden_way(map: MapCatalogue, id: String, direction: String, knowledge: WayKnowledge) -> bool:
	if not knowledge.way_unknown(map, id, direction):
		return false
	var owner: BakedEdges = BakedEdges.of(map)
	return owner == null or not owner.described(id, direction)

static func unfound_ways(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var unfound: PackedStringArray = []
	for direction: String in catalogue.room_table.exits(id):
		if hidden_way(catalogue, id, direction, policy):
			unfound.append(direction)
	return unfound

static func unfound_rooms(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var unfound: PackedStringArray = unfound_ways(catalogue, id)
	var behind: PackedStringArray = []
	var open: PackedStringArray = [id]
	for direction: String in catalogue.room_table.exits(id):
		for far: String in catalogue.room_table.leads(id, direction):
			if direction in unfound:
				behind.append(far)
			else:
				open.append(far)
	var only: PackedStringArray = []
	for far: String in behind:
		if not far in open:
			only.append(far)
	return only

static func names_room(row: Dictionary, ids: PackedStringArray, keys: PackedStringArray) -> bool:
	var text: String = ("%s | %s | %s | %s" % [row["label"], row["value"], row.get("why", ""), row.get("source", "")]).to_lower()
	for key: String in keys:
		if text.contains(key):
			return true
	for id: String in ids:
		if names_number(text, id):
			return true
	return false

static func names_number(text: String, id: String) -> bool:
	var at: int = text.find(id)
	while at >= 0:
		if whole_number(text, at, id.length()) and (id.length() >= BARE_ID_LENGTH or written_as_id(text.left(at))):
			return true
		at = text.find(id, at + 1)
	return false

static func whole_number(text: String, at: int, length: int) -> bool:
	if at > 0 and (text[at - 1] == "." or text[at - 1].is_valid_int()):
		return false
	var rest: String = text.substr(at + length, 2)
	return rest.is_empty() or not (rest[0].is_valid_int() or (rest.length() > 1 and rest[0] == "." and rest[1].is_valid_int()))

static func written_as_id(before: String) -> bool:
	var head: String = before
	while head.ends_with(", "):
		var listed: String = head.trim_suffix(", ")
		var from: int = listed.length()
		while from > 0 and listed[from - 1].is_valid_int():
			from -= 1
		if from == listed.length():
			break
		head = listed.left(from)
	return ID_LEADS.any(func(lead: String) -> bool: return head.ends_with(lead))

static func placement(sources: Sources, id: String) -> Dictionary:
	var layout: MapLayout = layout_of(sources)
	var found: Dictionary = section("Placement", true)
	if layout == null:
		return found
	var frame: StringName = layout.frame_of(id)
	add(found, "Frame", "world" if frame == MapLayout.WORLD else str(frame), "MapLayout.frame_of")
	add(found, "Our cell", layout.cell_of(id), "MapLayout.cell_of")
	add(found, "Rect", layout.rect_of(id), "MapLayout.rect_of")
	add(found, "Size", layout.size_of(id), "MapLayout.size_of")
	add(found, "Scale", layout.scale_of(id), "MapLayout.scale_of")
	var centre: Vector3 = sources.window.center(id) if sources.window != null else RectIndex.room_transform(layout, id).origin
	add(found, "World centre", centre, "MapWindow.placement" if sources.window != null else "RectIndex.room_transform")
	var moved: Dictionary = layout.moved(id)
	if not moved.is_empty():
		add(found, "Moved by", "%s%s" % [str(moved.get("by", "rule")), " " + str(moved["rule"]) if not str(moved.get("rule", "")).is_empty() else ""],
			"rule " + str(moved.get("rule", "")) if str(moved.get("by", "")) != "hand" else "hand",
			"%s; from %s%s" % [str(moved.get("evidence", "")), short(moved.get("from")),
				", anchor " + str(moved["anchor"]) if not str(moved.get("anchor", "")).is_empty() else ""])
	elif layout.kept(id):
		add(found, "Placed by", "hand (kept)", "hand", "kept where the map has it by hand")
	else:
		add(found, "Placed by", "map", "MMapper" if frame == MapLayout.WORLD else "space layout",
			"MMapper's cell" if frame == MapLayout.WORLD else "the space's own layout")
	for move: Variant in layout.found_moves.get("detached", []):
		if move is Array and (move as Array).size() >= 3 and str(move[0]) == id:
			add(found, "found.json move", move[1], "found.json", str(move[2]))
	# Its place in the world (`position`) and in a space (`local`).
	for hand: Dictionary in [layout.hand_position(id), layout.hand_local(id)]:
		if not hand.is_empty():
			add(found, "Hand position", "%s in %s%s" % [short(hand.get("exact")), str(hand.get("frame", "")) if not str(hand.get("frame", "")).is_empty() else "world",
				" (keep)" if bool(hand.get("keep", false)) else ""], "hand", "was " + short(hand.get("was")) if hand.get("was") != null else "")
	for item: Dictionary in layout.places.stale + layout.places.base_moved:
		if str(item.get("room", "")) == id:
			add(found, "Hand position stale", str(item.get("text", item.get("reason", "stale"))), "hand",
				"reason " + str(item.get("reason", "")))
	return found

static func height(sources: Sources, id: String) -> Dictionary:
	var layout: MapLayout = layout_of(sources)
	var found: Dictionary = section("Height", true)
	if layout == null:
		return found
	var land: float = layout.ground.ground_under(id)
	var raised: float = layout.ground.raise_of(id)
	add(found, "Floor", "%.2f = land %.2f + elevation %.2f" % [land + raised, land, raised], "MapLayout",
		"the land under the room (or its miniature) and its own raising")
	var record: Dictionary = layout.elevation_record(id)
	if not record.is_empty():
		add(found, "Origin", record.get("origin", ""), "MapElevation", str(record.get("evidence", "")))
		if record.has("derived") and absf(float(record["derived"]) - float(record.get("height", 0.0))) > 0.001:
			add(found, "Rules gave", float(record["derived"]), "MapElevation")
		add(found, "Kind", record.get("kind", ""), "MapElevation")
		var group: String = str(record.get("group", ""))
		if not group.is_empty():
			for entry: Dictionary in layout.elevation_groups:
				if str(entry.get("id", "")) == group:
					add(found, "Group", "%s (%s)" % [group, str(entry.get("title", entry.get("kind", "")))], "MapElevation",
						"; ".join(PackedStringArray(entry.get("why", []))))
					break
	var steps: Dictionary = {"Arch": layout.ground.deck_arch(id)}
	for label: String in steps:
		if absf(float(steps[label])) > 0.0001:
			add(found, label, float(steps[label]), "MapLayout")
	if layout.is_bridge(id):
		add(found, "Bridge", "deck over water at %.2f" % layout.deck_water(id), "MapLayout")
	for climb: Dictionary in LandRead.climbs_of(layout, id):
		add(found, "Climb", "%s to %s, rise %.2f, side %s (%s)" % [str(climb["kind"]), str(climb["to"]), float(climb["rise"]),
			BakedRooms.SIDES[clampi(int(climb["side"]), 0, 3)], str(climb["lay"])], "RoomFacts.climb_of",
			("%s: %s" % [str(climb["by"]), str(climb["why"])]).strip_edges())
	var entry: Dictionary = sources.overlay.room_entry(id) if sources.overlay != null else {}
	if entry.has("instance_grade"):
		add(found, "Instance grade", ElevationRead.instance_grade(layout, id, entry), "hand",
			"the overlay's `instance_grade`: the rise of the ground under the room's street and houses, added to `elevation`")
	if entry.has("elevation"):
		add(found, "Hand override", str(entry["elevation"]), "hand",
			"the overlay's `elevation`; for a room of the world the bake takes it as a step and the editor shows it read-only: use a height statement")
	story_rows(found, layout, id, sources.story)
	return found

## The bake's story for a room (HeightStory, SPEC sections 4 and 5), the developer's Height section: the floor it baked and where the
## floor comes from, the four sides, the storey with its reason and origin, every hand statement naming the room (held or not, and why)
## and every up or down at the room the bake could not keep.
static func story_rows(found: Dictionary, layout: MapLayout, id: String, story: HeightStory) -> void:
	if story == null or not story.loaded:
		add(found, "Source", "none: no heights.json has been baked", "HeightStory")
		return
	var baked: Dictionary = story.baked(id)
	var in_world: bool = layout.frame_of(id) == MapLayout.WORLD and not layout.realised(id)
	var source: String = "frame" if not in_world else "storey" if baked.has("reason") else "grid" if baked.has("core") else ""
	add(found, "Source", source if not source.is_empty() else "none: not in the bake's grid", "HeightStory", "heights.json")
	if baked.has("floor"):
		add(found, "Baked floor", "%.2f" % float(baked["floor"]), "world bake", "heights.json rooms[%s].floor" % id)
	if baked.has("sides"):
		add(found, "Sides", HeightStory.sides_words(str(baked["sides"])), "world bake", str(baked["sides"]))
	var storey: Dictionary = story.storey_of(id)
	if not storey.is_empty():
		add(found, "Storey", "%d: %s" % [int(storey["storey"]), str(storey["reason"])], str(storey["origin"]),
			"origin %s%s" % [str(storey["origin"]), ", was storey %d" % int(storey["was"]) if int(storey["was"]) != int(storey["storey"]) else ""])
	for statement: Dictionary in story.statements_of(id):
		var others: PackedStringArray = []
		for room: Variant in statement.get("rooms", []):
			if str(room) != id:
				others.append(str(room))
		var by: String = "" if statement.get("by_at_least") == null else " by at least %s" % str(statement["by_at_least"])
		var held: String = "held" if bool(statement.get("held", false)) else "NOT held: %s" % str(statement.get("why", ""))
		add(found, "Statement", "%s %s with %s%s%s, %s" % [str(statement.get("id", "")), str(statement.get("kind", "")), ", ".join(others), by,
			" (a storey)" if bool(statement.get("storey", false)) else "", held], "hand",
			"%s (%s, %s%s)" % [str(statement.get("reason", "")), str(statement.get("author", "")), str(statement.get("made", "")),
				", " + str(statement["request"]) if not str(statement.get("request", "")).is_empty() else ""])
	for row: Dictionary in story.unmet_of(id):
		add(found, "Unmet", "%s %s to %s: needs %s, got %s (%s)" % [str(row.get("dir", "")), str(row.get("a", "")), str(row.get("b", "")),
			str(row.get("need", "")), str(row.get("got", "")), str(row.get("why", ""))], "world bake", "heights.json unmet")

static func props(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Props", true)
	if sources.overlay == null:
		return found
	var catalogue: MapCatalogue = sources.catalogue
	var placed: Dictionary = {}
	var unplaced: Array = []
	var built: bool = false
	var view: MapRoomView = sources.window.view_of(id) if sources.window != null else null
	if view != null and is_instance_valid(view):
		var group: Node = view.get_node_or_null("Props")
		if group != null:
			built = true
			for record: Variant in group.get_meta("records", []):
				if record is Dictionary:
					placed[str(record.get("item", ""))] = str(record.get("place", ""))
			unplaced = group.get_meta("unplaced", [])
	for item: Dictionary in sources.overlay.room_items(catalogue, id):
		var state: String = ""
		if built:
			state = " · placed (%s)" % placed[str(item["id"])] if placed.has(str(item["id"])) else " · not placed"
		var flags: String = (" · by hand" if bool(item.get("by_hand", false)) else "") + (" · stale" if bool(item.get("stale", false)) else "")
		add(found, str(item["prop"]), "%s%s%s" % [str(item["origin"]), flags, state], str(item["origin"]),
			"%s%s" % [str(item.get("evidence", "")), " (id %s)" % str(item["id"])])
	if built and not unplaced.is_empty():
		add(found, "Not placed", ", ".join(PackedStringArray(unplaced)), "MapProps", "no room left for them in the built room")
	var patch: Dictionary = sources.overlay.resolve(catalogue, id)
	add(found, "Removed", patch.get("remove", []), "overlay remove")
	add(found, "Suppressed", patch.get("suppress", []), "overlay suppress")
	var stale: PackedStringArray = []
	for edit: Dictionary in sources.overlay.stale_edits(catalogue, id):
		stale.append("%s (%s)" % [str(edit["id"]), str(edit["state"])])
	add(found, "Stale edits", ", ".join(stale), "overlay fingerprints", "hand edits that no longer name what they were made to")
	return found

static func look(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Look", true)
	if sources.overlay == null:
		return found
	var catalogue: MapCatalogue = sources.catalogue
	var overlay: MapOverlay = sources.overlay
	var patch: Dictionary = overlay.resolve(catalogue, id)
	add(found, "Region", overlay.region_of(catalogue, id), "overlay regions")
	add(found, "Culture", "%s (%s)" % [BakedRooms.word(catalogue, id, "people"), BakedRooms.word(catalogue, id, "people_by")] if not BakedRooms.word(catalogue, id, "people").is_empty() else "",
		"people.json (bake/inputs/folk.py)", "who built the room, and the level of the people step's chain that named them")
	add(found, "Masonry", str(patch.get("masonry", "")) + (" (hewn)" if bool(patch.get("hewn", false)) else ""), "MaterialRule / overlay")
	add(found, "Wall kit", patch.get("wall_kit", ""), "WallKitRule")
	if patch.get("dressing") is Dictionary:
		add(found, "Complex dressing", str(patch["dressing"].get("wears", "")), "ComplexRule", str(patch["dressing"].get("why", "")))
	var materials: Dictionary = RoomMaterials.materials_of(catalogue, overlay, id)
	for key: Variant in materials:
		var value: Variant = materials[key]
		var why: String = ""
		if value is Dictionary:
			why = str((value as Dictionary).get("evidence", (value as Dictionary).get("how", "")))
		add(found, "Material: " + str(key), value, "overlay materials", why)
	for field: String in ["ground_cover", "particles", "mist", "lamp", "waterfall", "street_floor", "road_style", "ground_color"]:
		var value: Variant = patch.get(field)
		var why: String = ""
		if value is Dictionary:
			why = str((value as Dictionary).get("evidence", ""))
		add(found, field.capitalize(), value, "overlay " + field, why)
	var sky: String = BakedRooms.sky(catalogue, id)
	var look_sky: String = BakedRooms.look_sky(catalogue, id)
	var rule: String = "overlay look_sky" if patch.has("look_sky") else "overlay sky" if patch.has("sky") else "SkyRule"
	add(found, "Sky", sky_word(sky) + (" (drawn %s)" % sky_word(look_sky) if look_sky != sky else ""), rule)
	var gloom: float = MapLighting.gloom_of(catalogue, overlay, id)
	if gloom > 0.0:
		add(found, "Gloom", gloom, "overlay gloom")
	var edges: PackedStringArray = []
	for side: int in range(4):
		if BakedRooms.on_side(catalogue, id, "sea_cliff", side):
			edges.append(BakedRooms.SIDES[side] + " cliff")
		elif BakedRooms.on_side(catalogue, id, "sea_edge", side):
			edges.append(BakedRooms.SIDES[side] + " sea")
	add(found, "Sea sides", ", ".join(edges), "hand sea list")
	add(found, "Indoor", BakedRooms.indoor(catalogue, id), "MapPresentation.is_indoor")
	var view: MapRoomView = sources.window.view_of(id) if sources.window != null else null
	if view != null and is_instance_valid(view):
		var caves: PackedStringArray = []
		for side: int in range(mini(4, view.cave_sides.size())):
			if not view.cave_sides[side].is_empty():
				caves.append("%s %s" % [BakedRooms.SIDES[side], view.cave_sides[side]])
		add(found, "Cave sides", ", ".join(caves), "built view")
		if view.bridge:
			add(found, "Bridge", "deck" if layout_of(sources).is_deck(id) else "bridge", "built view")
		bridge_rows(found, catalogue, view, id)
		if view.aloft:
			add(found, "Aloft", true, "built view")
		add(found, "Lamp source", view.lamp_source, "built view")
	return found

## What the bridge catalogue read from the room's words (FEAT.124, data/props/bridges.json: PropLooks.bridge_room()) and
## what its deck was built as: the look, whether that is a stand-in waiting for a model (ObjectBridges.PLACEHOLDERS), and how
## wide its people stand.
static func bridge_rows(found: Dictionary, catalogue: MapCatalogue, view: MapRoomView, id: String) -> void:
	var read: Dictionary = PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, id)) if catalogue != null else {}
	if not read.is_empty():
		var said: PackedStringArray = []
		for field: String in ["material", "rails", "arch", "condition", "width"]:
			var value: String = str(read.get(field, ""))
			if not value.is_empty() and value != "unstated":
				said.append("%s %s" % [field, value])
		add(found, "Bridge kind", "%s (%s)" % [read.get("kind", ""), read.get("role", "")], "bridge catalogue",
			"; ".join(said) + ((". " + str(read["note"])) if read.has("note") else ""))
	for kind: String in ["bridge", "drawbridge"]:
		var holder: Node = view.get_node_or_null("Props/" + kind)
		if holder == null:
			continue
		for child: Node in holder.get_children():
			if child is RoomObjectView and child.has_meta(ObjectBridges.LOOK_META):
				var look: String = str(child.get_meta(ObjectBridges.LOOK_META))
				add(found, "Bridge look", "%s%s, %.1f wide" % [look if not look.is_empty() else "planks",
					" (stand-in, a model to make)" if look in ObjectBridges.PLACEHOLDERS else "",
					float(child.get_meta(ObjectBridges.WIDTH_META, WayShape.deck_width()))], "built view")

static func ways(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Ways", true)
	var catalogue: MapCatalogue = sources.catalogue
	var room_exits: Dictionary = catalogue.room_table.exits(id)
	var unfound: PackedStringArray = unfound_ways(catalogue, id)
	if sources.overlay != null:
		for direction: String in ["up", "down"]:
			if not room_exits.has(direction) or direction in unfound or not BakedRooms.visible(catalogue, id, direction):
				continue
			var way: Dictionary = BakedRooms.exit_record(catalogue, id, direction, "way")
			add(found, "Way " + direction, "%s (%s)" % [str(way.get("kind", "")), str(way.get("material", ""))],
				str(way.get("origin", "")), str(way.get("evidence", "")))
	if sources.window != null and sources.window.exit_lines != null:
		for jump: Variant in sources.window.exit_lines.jumps_of(id):
			if jump is Dictionary and not str(jump["direction"]) in unfound:
				add(found, "Arrow " + str(jump["direction"]), "to %s%s" % [str(jump["to"]), " (fall)" if bool(jump.get("fall", false)) else ""],
					"ExitLines", "the rooms do not touch where the layout stands them, so the exit is drawn as an arrow")
	if sources.overlay != null:
		var roads: Dictionary = KnownWays.roads(catalogue, id, DiscoveryPolicy.of(catalogue))
		for direction: Variant in roads:
			add(found, "Road " + str(direction), roads[direction], "MapPresentation.roads")
		for side: int in range(4):
			var entry: Dictionary = KnownExits.entry_on(catalogue, id, side)
			if not entry.is_empty():
				var door: Dictionary = BakedEdges.door_on(catalogue, id, side)
				var look: String = "%s %s" % [str(door.get("leaf", "unbaked")), str(door.get("material", ""))] if door.has("leaf") else "unbaked (no record: a plain plank)"
				var by: Variant = door.get("by", {})
				add(found, "Door " + BakedRooms.SIDES[side], look.strip_edges(), "BakedEdges.door_on",
					"the bake's record of the name \"%s\": %s" % [str(door.get("named", "")), str(by)] if not door.is_empty() else "")
				if door.has("growth") and not (door["growth"] as Dictionary).is_empty():
					var growth: Dictionary = door["growth"]
					add(found, "Door %s growth" % BakedRooms.SIDES[side], "%s%s%s" % [growth.get("style", ""),
						"" if float(growth.get("tall", 1.0)) == 1.0 else ", %s" % ("tall" if float(growth.get("tall", 1.0)) > 1.0 else "thin"),
						", thorny" if bool(growth.get("thorny", false)) else ""], "from the bake", str(growth.get("evidence", "")))
	return found

## Each way out's edge record (EdgeWay, FEAT.142): the one answer both rooms of the edge get, with what said each part. The
## builders read its door (FEAT.141 package 2); the rest they still decide for themselves (tools/edge_ways_census.gd lays the
## two side by side).
static func edges(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Edges", true)
	if sources.overlay == null or sources.catalogue.layout == null:
		return found
	var owner: BakedEdges = BakedEdges.of(sources.catalogue)
	if owner == null:
		return found
	var records: Dictionary[String, EdgeWay] = owner.of_room(id)
	var unfound: PackedStringArray = unfound_ways(sources.catalogue, id)
	for direction: String in ORDER:
		if not records.has(direction) or direction in unfound:
			continue
		var edge: EdgeWay = records[direction]
		var mine: Dictionary = edge.closure_of(id)
		var theirs: Dictionary = edge.closure_b if edge.face_of(id) == "a" else edge.closure_a
		var parts: PackedStringArray = [edge.passage, edge.way_kind]
		if not mine.is_empty():
			var layout: MapLayout = sources.catalogue.layout
			var other: String = edge.b if edge.face_of(id) == "a" else edge.a
			parts.append("closed here by %s, there by %s" % [edge_closure_word(mine, land_path(layout, id)),
				edge_closure_word(theirs, land_path(layout, other))])
		if not edge.door.is_empty():
			parts.append("door \"%s\" look %s%s" % [str(edge.door.get("called", "")), str(edge.door.get("look", "")) if not str(edge.door.get("look", "")).is_empty() else "built",
				", cover " + str(edge.door["cover"]) if not str(edge.door.get("cover", "")).is_empty() else ""])
		if not edge.doorway_prop.is_empty():
			parts.append("%s%s%s" % [str(edge.doorway_prop["kind"]), " (loose: nothing closed)" if bool(edge.doorway_prop["loose_arch"]) else "",
				" (the place's model draws it)" if bool(edge.doorway_prop["dropped"]) else ""])
		if not edge.portal.is_empty():
			parts.append("portal %s (%s)" % [str(edge.portal["space"]), str(edge.portal["look"])])
		if bool(edge.discovery.get("secret", false)):
			parts.append("secret")
		if edge.one_way:
			parts.append("one way (%s, from %s)%s" % [edge.one_way_kind, edge.a if edge.high_face == "a" else edge.b,
				": \"%s\"" % edge.cue.left(80) if not edge.cue.is_empty() else ""])
		add(found, "Edge " + direction, ", ".join(parts), "BakedEdges", "%s %s" % [edge.key, edge.class_pair])
	return found

static func edge_closure_word(closure: Dictionary, path: String) -> String:
	if closure.is_empty():
		return "nothing"
	var word: String = str(closure.get("accent", "")) if not str(closure.get("accent", "")).is_empty() else str(closure.get("kind", "none"))
	return "%s (%s path)" % [word, path]

static func land_path(layout: MapLayout, id: String) -> String:
	return "land" if not id.is_empty() and layout != null and layout.ground != null and layout.ground.land_holds(id) else "bands"

static func said_while_discovering(catalogue: MapCatalogue, found: Dictionary) -> bool:
	if not DiscoveryPolicy.of(catalogue).enabled:
		return false
	add(found, str(found["title"]), RAW_WHILE_DISCOVERING)
	return true

static func overlay_section(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Overlay", true)
	if sources.overlay == null or said_while_discovering(sources.catalogue, found):
		return found
	var entry: Dictionary = sources.overlay.room_entry(id)
	var keys: Array = entry.keys()
	keys.sort()
	for key: Variant in keys:
		add(found, str(key), entry[key], "overlay (merged layers)")
	return found

## Where each field's final value came from (MapOverlay.field_sources(), where the overlay keeps it): the winning
## layer and why it won over the others listed.
static func provenance(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Sources", true)
	if sources.overlay == null or not sources.overlay.has_method("field_sources") or said_while_discovering(sources.catalogue, found):
		return found
	var given: Variant = sources.overlay.call("field_sources", id)
	if not given is Dictionary:
		return found
	var fields: Array = (given as Dictionary).keys()
	fields.sort()
	for field: Variant in fields:
		var candidates: Variant = given[field]
		if not candidates is Array:
			continue
		var winner: Dictionary = {}
		var others: PackedStringArray = []
		for candidate: Variant in candidates:
			if not candidate is Dictionary:
				continue
			if bool((candidate as Dictionary).get("won", false)) and winner.is_empty():
				winner = candidate
			else:
				others.append("%s: %s" % [str(candidate.get("layer", "")), short(candidate.get("value"), 60)])
		if winner.is_empty():
			continue
		var why: String = str(winner.get("why", ""))
		if not others.is_empty():
			why += ("; " if not why.is_empty() else "") + "over " + ", ".join(others)
		var value: String = short(winner.get("value"), 120)
		(found["rows"] as Array).append({"label": str(field), "value": value if not value.is_empty() else "(none)",
			"source": str(winner.get("layer", "")), "why": why})
	return found

static func live(sources: Sources, id: String) -> Dictionary:
	var found: Dictionary = section("Live", true)
	if not sources.last_position.is_empty():
		add(found, "Last position", sources.last_position, "live MMapper.Map.Position")
	if id != sources.body_room or sources.body_room.is_empty():
		return found
	add(found, "Body here", true, "live")
	if sources.door_state != null:
		add(found, "Doors open", sources.door_state.open, "live Room.Info", "for MUME room " + sources.door_state.room)
	if sources.room_chars != null:
		add(found, "Characters", sources.room_chars.occupants.size(), "live Room.Chars")
	return found
