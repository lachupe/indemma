extends SceneTree

# The mobs of each room "in theory" (RoomMobs; the user, 2026-10-09: "Work on placing mobs in the rooms where they in
# theory belong. Per switch."): which creature stands in a room, how many, and why, as far as the map and the mob
# database say before anyone has walked there. Generated data, written to data/mobs/room_mobs.json; never edited by
# hand, and never data/world_overlay.json. The game draws it only with Game > Mobs where they belong on
# (MapWindow.set_theory_mobs()), and never while MUME itself says who is in the room.
#
#     ./run.sh --headless --script tools/room_mobs.gd -- --map=/path/adra.xml
#         [--mobs=res://data/mobs/mobs.json] [--out=res://data/mobs/room_mobs.json] [--dry] [--report=FILE.json]
#
# Run it again whenever data/mobs/mobs.json changes, the map is exported anew, or the creature catalogue or
# data/mobs/notables.json changes which model a name draws (the `kind` and the counts by model are of that day).
#
# The sources, best first; a room gets a mob only where one of them says so, each entry with its `source` and
# `evidence`:
#   contents  the map's saved room contents (MMapper's `<contents>`: the lines that stood in the room when it was
#             mapped), each line looked up among the room lines data/mobs/mobs.json files with its mobs: the mapper
#             saw that mob standing there. The evidence is the line.
#   line      a contents line no mob of the database answers to, that reads as a creature being somewhere ("An old,
#             strong cave troll is standing here.") and whose subject the creature catalogue reads as a kind; not a
#             corpse, a mount ridden, a player, a thing made of a creature (OBJECT_WORDS) or a plant.
#   seen      the rooms a mob was seen in by this client (mobs.json `sources.seen[].rooms`).
#   mark      the map's MOB infomarks (MapCatalogue.mob_marks), where the mark is a name the database or the
#             notables' table knows.
#   reading   the stored room readings' `life.mobs_seen` (data/world/readings, an LLM's reading of each room's
#             description and contents with the quote it rests on), only in a room none of the sources above put a
#             mob in: who the reading says stands in the room itself, stated, alive, not a player or a passer-by and
#             not one seen or heard from afar, where the catalogue reads a kind in the name. In a room MMapper flags
#             AGGRESSIVE_MOB, ELITE_MOB, SUPER_MOB, PASSIVE_MOB or QUEST_MOB the evidence says it is a guess for
#             that flag.
#   flag      MMapper's mob flags of the room where no mob found so far answers them: a keeper for SHOP, WEAPON_SHOP,
#             ARMOUR_SHOP, FOOD_SHOP, PET_SHOP, RENT and the guilds (of the area's people: PEOPLE), a rattlesnake for
#             RATTLESNAKE, a cow for MILKABLE. AGGRESSIVE_MOB, ELITE_MOB, SUPER_MOB, PASSIVE_MOB and QUEST_MOB say that
#             a mob is there and not which: see `reading` and `people`; `generated.flags_unanswered` counts those
#             nothing answered and `flags_guessed` those a guess did.
#   loadflag  MMapper's load flags HORSE, PACK_HORSE, TRAINED_HORSE, MULE, WARG and STABLE: the mount sold or stabled
#             there, where no such animal stands in the room already.
#   name      the room's own name, only in a room nothing else gave a mob: a stable its horse, a kennel its hound,
#             barracks and guard rooms their guards (orcs where the name or the area says orcs), a smithy its smith,
#             and a room named after orcs, trolls, wolves, wargs, spiders or goblins one of them (NAME_RULES).
#   people    a guess, last of all, for a room flagged AGGRESSIVE_MOB, ELITE_MOB or SUPER_MOB that still has nothing:
#             an orc, a troll or a wight where the room's reading says orcs, trolls or the undead use it
#             (`provenance.used_by`), else one of the area's people where those are a traveller's foes (HOSTILE_PEOPLE).
#             The evidence says it is a guess and from what.
# Not used, and why: the room notes (875, of which 626 name a herb and the rest commands and warnings; a handful
# name creatures); the things database (data/things/mob: a look for each mob, its zones taken from these same
# contents, no rooms); the readings' other `life` rows (residents, animals, activity: prose such as "hobbits everywhere
# you look", with no count and no one creature).
#
# In a water room (WATER, SHALLOW, RAPIDS, UNDERWATER) only water creatures stay (WATER_KINDS); the others are
# counted in `generated.dropped_in_water`. A room holds ROOM_MOST mobs at the most and ENTRY_MOST of one kind.
#
# Each entry: `name` (what Room.Chars would call it), `n`, `kind` (the catalogue's archetype, "" for townsfolk; with
# `kind_from` race or area where the name says only a trade or nothing and the mob database's race or the area's
# people say the kind, which the game then draws in place of the name's reading),
# `role` (keeper, guard, mount, animal or person: where it stands, RoomMobs.plan()), `source`, `evidence`, and
# `line` (the room line, where a source gave one: it is the figure's `desc`, and the evidence where no `evidence`
# is written beside it).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MOBS_PATH: String = "res://data/mobs/mobs.json"
const OUT_PATH: String = "res://data/mobs/room_mobs.json"
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const ABOUT: String = "The mobs of each room in theory: per room (its stable key) which creature stands there, how many and why (source, evidence), from the map's saved room contents, the rooms mobs were seen in, the MOB infomarks, MMapper's mob and load flags and the rooms' names. Generated by tools/room_mobs.gd; never edited by hand. Drawn only with Game > Mobs where they belong on, and never while MUME says who is in the room (src/runtime/world/room_mobs.gd)."
const ROOM_MOST: int = 8
const ENTRY_MOST: int = 4
## The kinds that stay in a water room.
const WATER_KINDS: Array[String] = ["fish", "fowl", "waterfowl", "lizard", "snake", "beast", "insect"]
## The kinds a contents line of no known mob is not read as: plants and mists are things of the room, and a statue
## is a prop.
const LINE_KINDS_LEFT: Array[String] = ["undergrowth", "plant", "vapour", "construct"]
## Words that make a line a thing, whatever creature it names.
const OBJECT_WORDS: Array[String] = ["corpse", "corpses", "carcass", "remains", "skeleton", "skull", "skulls", "bones", "bone", "hide",
	"hides", "skin", "skins", "pelt", "pelts", "fur", "furs", "head", "tooth", "teeth", "claw", "claws", "horn", "antler", "antlers",
	"feather", "feathers", "tail", "meat", "trough", "table", "rack", "banner", "statue", "statues", "figurine", "doll", "sign",
	"signpost", "cart", "wagon", "nest", "web", "webs", "egg", "eggs", "trap", "cage", "saddle", "bridle", "tapestry", "painting",
	"carving", "tracks", "track", "trophy", "blood", "pile", "piles", "barrel", "chest", "crate", "boat", "canoe", "lamp", "lantern",
	"fountain", "well", "bench", "board", "mailbox", "fireplace", "campfire", "fire", "tree", "bush", "shrub", "flower", "flowers",
	"plant", "plants", "herb", "mushroom", "mushrooms", "pond", "pool", "spring", "water", "snow", "rock", "rocks", "boulder",
	"boulders", "stone", "stones", "bed", "desk", "stove", "clock", "bookshelf", "cabinet", "peg", "jar", "pail", "rope", "coins",
	"penny", "arrow", "dung", "droppings", "footprints", "shadow", "shadows", "forge", "brick", "oven", "anvil", "burden", "door",
	"gate", "wall", "walls", "throne", "altar", "tent", "hut", "tower"]
## What a line says of a creature being somewhere: the subject is what stands before the first of these.
const VERBS: Array[String] = [" is ", " are ", " stands ", " stand ", " sits ", " lies ", " lurks ", " crouches ", " walks ",
	" flies ", " hovers ", " slithers ", " prowls ", " snarls ", " watches ", " tends ", " lumbers ", " paces ", " waits ",
	" sleeps ", " rests ", " grazes ", " wanders ", " crawls ", " hops ", " swims ", " guards ", " patrols ", " glares ",
	" growls ", " scampers ", " bounces ", " clings ", " flutters ", " buzzes ", " stares ", " looks ", " squeaks ", " assesses "]
## Words of a line that is not a creature of the room: a mount under a rider, a player, a fight caught in passing.
const LINE_LEFT: Array[String] = ["ridden by", "fighting", "(", "*", "has been", "have been", "grows", "growing", "grow ", "hung",
	"hanging", "mounted", "blooming", "burns", "burning", "was put", "set here", "left here", "lying here", "lies here", "lie here"]
const PLAYER_EXTRA_TITLES: Array[String] = ["woman"]
## The people of an area, for a keeper or a guard a flag or a name asks for and no line names: the word put before
## the trade ("a hobbit shopkeeper"), which the catalogue reads. An area not here keeps plain townsfolk.
const PEOPLE: Dictionary[String, String] = {"the Shire": "hobbit", "Rivendell": "elven", "Lorien": "elven", "the Grey Havens": "elven",
	"Ost-in-Edhil": "elven", "Valinor": "elven", "the Blue Mountains": "dwarven", "Moria": "orc", "Goblin-town": "orc",
	"Dol Guldur": "orc", "Isengard": "orc", "Angmar": "orc", "the Troll Warrens": "troll"}
## The keeper a flag asks for where no line names one: [flag, trade], the first that fits.
const KEEPERS: Array[Array] = [["WEAPON_SHOP", "weaponsmith"], ["ARMOUR_SHOP", "armourer"], ["FOOD_SHOP", "barman"],
	["PET_SHOP", "stablemaster"], ["SHOP", "shopkeeper"], ["RENT", "innkeeper"], ["MAGE_GUILD", "sage"], ["CLERIC_GUILD", "cleric"],
	["WARRIOR_GUILD", "soldier"], ["RANGER_GUILD", "ranger"], ["SCOUT_GUILD", "hunter"], ["GUILD", "sage"]]
## The mount a load flag puts in a room, and the kinds that answer it already: [flag, name, kinds].
const MOUNTS: Array[Array] = [["PACK_HORSE", "a pack horse", ["horse", "pony"]], ["TRAINED_HORSE", "a trained horse", ["horse", "pony"]],
	["HORSE", "a horse", ["horse", "pony"]], ["MULE", "a mountain mule", ["horse", "pony"]], ["WARG", "a hungry warg", ["warg", "wolf"]],
	["STABLE", "a horse", ["horse", "pony", "warg"]]]
## The kinds a name gives that say a trade and no people ("" is townsfolk: nothing read): the mob's race in the mob
## database, or the area's people, outranks them (`kind_from`: race, area).
const TRADE_KINDS: Array[String] = ["", "civilian"]
## Where the stored room readings are (docs/current/map-knowledge.md, "Room readings"): one gzipped JSON-lines file an area, each record keyed as
## this layer's rooms are.
const READINGS_DIR: String = "res://data/world/readings"
## Roles of a reading's `life.mobs_seen` that are not mobs of the room: players and those passing through.
const READING_ROLES_LEFT: Array[String] = ["player_like", "passer_by", "object", "fixture"]
## Words of a reading's `who` or its quote that say the creature is not in the room itself, or not alive.
const READING_LEFT: Array[String] = ["corpse", "carcass", "ridden", " you", "(", "*", "in the distance", "distant", "far off", "far away",
	"far below", "far above", "below", "overhead", "beyond", "across the", "can be seen", "can be heard", "hear ", "heard", "tracks",
	"signs of", "sound of", "sounds of", "howl", "statue", "carved", "painted", "skeleton", "bones"]
## Who uses a room, by its reading (`provenance.used_by`), to the mob a vague flag is guessed to mean there.
const USED_BY_MOBS: Dictionary[String, String] = {"orcish": "an orc", "trollish": "a troll", "undead": "a wight"}
## The area's people (PEOPLE) that a vague flag is guessed to mean: only those a traveller fights.
const HOSTILE_PEOPLE: Dictionary[String, String] = {"orc": "an orc", "goblin": "a goblin", "troll": "a troll"}
## The flags that say a mob to fight is there: guessed at from who uses the room and the area's people.
const FIGHT_FLAGS: Array[String] = ["AGGRESSIVE_MOB", "ELITE_MOB", "SUPER_MOB"]
## Flags that say a mob is there and not which.
const VAGUE_FLAGS: Array[String] = ["AGGRESSIVE_MOB", "ELITE_MOB", "SUPER_MOB", "PASSIVE_MOB", "QUEST_MOB"]
## A room's name to the mob it is named after: [pattern, name, role, how many]. `{people}` is the area's (PEOPLE)
## or nothing. The first that matches.
const NAME_RULES: Array[Array] = [
	["\\bstables?\\b", "a horse", "mount", 1],
	["\\bkennels?\\b", "a hound", "animal", 2],
	["\\borc(s|ish)?\\b.*\\b(barracks|guard ?room|guard ?post|guardroom)\\b", "an orc guard", "guard", 2],
	["\\b(barracks|guard ?room|guardroom|guard ?house|guardhouse|guard ?post|gatehouse|guard ?tower|watch ?post|sentry)\\b", "a {people} guard", "guard", 2],
	["\\b(smithy|blacksmith|forge)\\b", "a {people} blacksmith", "keeper", 1],
	["\\buruks?\\b", "an uruk", "person", 1],
	["\\b(orcs?|orkish|orcish)\\b", "an orc", "person", 1],
	["\\bgoblins?\\b", "a goblin", "person", 1],
	["\\btrolls?\\b", "a troll", "person", 1],
	["\\bwargs?\\b", "a warg", "animal", 1],
	["\\b(wolf|wolves)\\b", "a wolf", "animal", 1],
	["\\b(spiders?|cobwebs?|webs?|webbed)\\b", "a spider", "animal", 1],
	["\\bbear'?s?'? (den|cave|lair)\\b", "a bear", "animal", 1],
]
## A room's name that says its mobs are gone, or names something else after them: no mob by the name.
const NAME_LEFT: String = "\\b(ruined|abandoned|razed|decaying|deserted|forsaken|shattered|unfinished|faltering|empty|former|collapsed|trap|market|board|rubble|approaching|entrance to|under a|base of|west of|east of|north of|south of|near|outside|towards?|road|trail|path)\\b|-shaped"
## Name words that make a mob a guard or a keeper, whatever found it.
const GUARD_WORDS: Array[String] = ["guard", "guards", "guardian", "sentry", "sentinel", "watchman", "bounder", "warden", "gatekeeper",
	"doorkeeper", "doorman", "doorward", "gate-guard", "wraith-guard", "orc-guard", "watcher", "lookout"]
const KEEPER_WORDS: Array[String] = ["shopkeeper", "innkeeper", "keeper", "barman", "barmaid", "bartender", "tavern-keeper", "baker",
	"smith", "blacksmith", "weaponsmith", "armourer", "merchant", "trader", "grocer", "herbalist", "butcher", "tailor", "smelter",
	"stablemaster", "ostler", "master", "guildmaster", "warrior-master", "trainer", "teacher", "receptionist", "clerk", "landlord"]
const SHOP_FLAGS: Array[String] = ["SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "FOOD_SHOP", "PET_SHOP", "RENT", "GUILD", "SCOUT_GUILD",
	"MAGE_GUILD", "CLERIC_GUILD", "WARRIOR_GUILD", "RANGER_GUILD"]

var _room_key: String = ""
var _notables: Node = null

func _initialize() -> void:
	var map_path: String = ""
	var mobs_path: String = MOBS_PATH
	var out: String = OUT_PATH
	var report: String = ""
	var dry: bool = false
	map_path = HeadlessWorld.argument("map", map_path)
	mobs_path = HeadlessWorld.argument("mobs", mobs_path)
	out = HeadlessWorld.argument("out", out)
	report = HeadlessWorld.argument("report", report)
	dry = dry or HeadlessWorld.flag("dry")
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		printerr("room_mobs: --map=FILE is needed (MMapper's XML export)")
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(mobs_path))
	if not parsed is Dictionary or not (parsed as Dictionary).get("mobs") is Dictionary:
		printerr("room_mobs: cannot read the mobs of %s" % mobs_path)
		quit(1)
		return
	print("room_mobs: reading %s ..." % map_path)
	var catalogue := MapCatalogue.new()
	if not catalogue.load_map(map_path):
		printerr("room_mobs: cannot read the map %s" % map_path)
		quit(1)
		return
	var database := MobDatabase.new()
	database.persist = false
	database.load_file(mobs_path)
	_notables = NotableMobsScript.new()
	_notables.call("load_table")
	var occupants := RoomOccupants.new()
	occupants.database = database
	occupants.appearance_hooks.append(notable_look)
	print("room_mobs: %d rooms; finding the mobs of each ..." % catalogue.room_table.size())
	var resolve: Callable = func(name: String, line: String, room_key: String) -> Dictionary:
		_room_key = room_key
		return RoomOccupantsBodies.appearance_for(occupants, {"name": name, "desc": line, "type": "npc"})
	var notable: Callable = func(name: String, room_key: String) -> bool:
		return not str(_notables.call("match_key", {"name": name, "type": "npc"}, room_key)).is_empty()
	print("room_mobs: reading the stored room readings ...")
	var readings: Dictionary = read_readings()
	print("room_mobs: %d readings say who lives in their room" % readings.size())
	var player_races := ProfileRaces.new()
	var notable_names: Dictionary[String, bool] = exact_notable_names(TypedRead.dict_of(_notables.get("notables")))
	var data: Dictionary = build(catalogue, (parsed as Dictionary)["mobs"], occupants.catalogue, resolve, notable, readings, player_races, notable_names)
	var made: Dictionary = data["generated"]
	made["map"] = map_path.get_file()
	made["mobs_file"] = mobs_path.trim_prefix("res://")
	made["on"] = Time.get_date_string_from_system(true)
	for key: String in ["rooms", "rooms_with_mobs", "mobs", "entries", "by_source", "by_role", "flags_unanswered", "flags_guessed", "kind_from", "dropped_in_water",
			"trimmed"]:
		print("room_mobs: %s = %s" % [key, JSON.stringify(made[key])])
	occupants.free()
	database.free()
	_notables.free()
	if not report.is_empty():
		AtomicFile.write_text(report, JsonFile.text(made))
	if not dry:
		var written: Error = AtomicFile.write_text(out, JsonFile.text(data))
		if written != OK:
			printerr("room_mobs: cannot write %s" % out)
			quit(1)
			return
		print("room_mobs: wrote %s" % ProjectSettings.globalize_path(out))
	quit(0)

## Hook: RoomOccupants.appearance_hooks. A notable's look in the room being read.
func notable_look(mob: Dictionary, _identity: String) -> Dictionary:
	var key: String = str(_notables.call("match_key", mob, _room_key))
	return _notables.call("look_of", key) if not key.is_empty() else {}

## The name Room.Chars would give a mob the database files with `names`: the first, its article in lower case.
static func chars_name(names: Array) -> String:
	if names.is_empty():
		return ""
	var name: String = str(names[0]).strip_edges()
	for article: String in MobDatabase.ARTICLES:
		if name.to_lower().begins_with(article):
			return name.substr(0, article.length()).to_lower() + name.substr(article.length())
	return name

## Who a room line is about: what stands before the first verb (VERBS) or comma, or "" for a line that says nothing
## of a creature being here (no verb, or one of LINE_LEFT's words).
static func subject_of(line: String) -> String:
	var text: String = " ".join(line.strip_edges().split(" ", false))
	var lower: String = text.to_lower()
	for word: String in LINE_LEFT:
		if word in lower:
			return ""
	var cut: int = -1
	for verb: String in VERBS:
		var at: int = lower.find(verb)
		if at > 0 and (cut < 0 or at < cut):
			cut = at
	if cut < 0:
		return ""
	var comma: int = lower.find(",")
	# "Aghuk the smith, wielding a hammer, is standing here": the name ends at the comma, an aside closed by a second
	# comma before the verb; "An old, strong cave troll is standing here" and "A small, mean earth troll is standing
	# here, thinking...": the comma is inside the name, and a comma after the verb is none of the name's.
	var second: int = lower.find(",", comma + 1) if comma > 0 else -1
	# A single word between the commas is one more describing word ("A big, brown, angry-looking bear is here").
	if comma > 0 and comma < cut and second > comma and second < cut \
			and lower.substr(comma + 1, second - comma - 1).strip_edges().contains(" "):
		cut = comma
	var subject: String = text.substr(0, cut).strip_edges()
	return subject if subject.split(" ", false).size() <= 9 else ""

## Whether a name's words say a thing made of a creature, or no creature at all (OBJECT_WORDS).
static func names_object(subject: String) -> bool:
	for word: String in CreatureCatalogue.split_words(subject):
		if word in OBJECT_WORDS:
			return true
	return false

## The role a mob takes in a room, which is where it stands (RoomMobs.plan()): a keeper behind the counter, a guard
## by the door, a mount and an animal loose in the room, anyone else a person.
static func role_of(name: String, kind: String, beast: bool, flags: Array, mob_flags: Array) -> String:
	var words: PackedStringArray = CreatureCatalogue.hyphen_parts(CreatureCatalogue.split_words(name))
	words.append_array(CreatureCatalogue.split_words(name))
	if beast:
		return "mount" if kind in ["horse", "pony"] else "animal"
	for word: String in words:
		if word in GUARD_WORDS:
			return "guard"
	var shop: bool = false
	for flag: Variant in flags:
		shop = shop or str(flag) in SHOP_FLAGS
	if shop:
		for flag: Variant in mob_flags:
			if str(flag) in ["shop", "guild", "rent"]:
				return "keeper"
		for word: String in words:
			if word in KEEPER_WORDS:
				return "keeper"
	return "person"

## A trade of the area's people as a name the catalogue reads: "a hobbit shopkeeper", "an elven innkeeper".
static func of_people(pattern: String, area: String, room_name: String) -> String:
	var people: String = str(PEOPLE.get(area, ""))
	var lower: String = room_name.to_lower()
	if "khazad" in lower or "dwar" in lower:
		people = "dwarven"
	var name: String = pattern.replace("{people} ", people + " " if not people.is_empty() else "")
	var bare: String = name.trim_prefix("a ").trim_prefix("an ")
	return ("an " if bare.left(1) in ["a", "e", "i", "o", "u"] else "a ") + bare

## The stored readings' word on who lives in each room: {key: {"mobs": [[who, role, n, quote]...], "used_by": String}},
## for the rooms whose reading says either. `life.mobs_seen` only where it is stated, of a creature in the room itself
## and alive (READING_ROLES_LEFT, READING_LEFT), not one a mapper rode or met passing.
static func read_readings(dir: String = READINGS_DIR) -> Dictionary:
	var result: Dictionary = {}
	for file: String in DirAccess.get_files_at(dir):
		if not file.ends_with(".jsonl.gz"):
			continue
		var packed: PackedByteArray = FileAccess.get_file_as_bytes(dir.path_join(file))
		var text: String = packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		for line: String in text.split("\n", false):
			var record: Variant = JSON.parse_string(line)
			if not record is Dictionary:
				continue
			var found: Dictionary = {}
			for feature: Variant in (record as Dictionary).get("features", []):
				if not feature is Array or (feature as Array).size() < 5:
					continue
				var row: Array = feature
				if str(row[0]) == "provenance" and str(row[1]) == "used_by":
					found["used_by"] = str(row[2])
				if str(row[0]) != "life" or str(row[1]) != "mobs_seen" or str(row[3]) != "stated" or not row[2] is Array:
					continue
				var quote: String = str(row[4])
				var mobs: Array = []
				for seen: Variant in row[2]:
					if not seen is Dictionary:
						continue
					var who: String = str((seen as Dictionary).get("who", "")).strip_edges()
					var role: String = str((seen as Dictionary).get("role", ""))
					if who.is_empty() or role in READING_ROLES_LEFT or (seen as Dictionary).get("fixed", true) == false:
						continue
					var left: bool = false
					for word: String in READING_LEFT:
						left = left or word in (" " + who.to_lower() + " ") or word in quote.to_lower()
					if not left:
						mobs.append([who, role, maxi(int((seen as Dictionary).get("n", 1)), 1), quote])
				if not mobs.is_empty():
					found["mobs"] = mobs
			if not found.is_empty():
				result[str((record as Dictionary).get("key", ""))] = found
	return result

## A reading's `who` as Room.Chars would name it: with its article.
static func with_article(who: String) -> String:
	var lower: String = who.to_lower()
	for article: String in ["a ", "an ", "the ", "some "]:
		if lower.begins_with(article):
			return chars_name([who])
	if who.left(1) != who.left(1).to_lower():
		return who
	return ("an " if lower.left(1) in ["a", "e", "i", "o", "u"] else "a ") + who

static func known_mob_names(mobs: Dictionary) -> Dictionary[String, String]:
	var by_name: Dictionary[String, String] = {}
	for key: Variant in mobs:
		var mob: Dictionary = mobs[key] if mobs[key] is Dictionary else {}
		var filed: String = str(key)
		var shown: Array = (mob.get("names", []) as Array).duplicate()
		var sources: Dictionary = mob.get("sources", {})
		var seen: Variant = sources.get("seen", [])
		for entry: Variant in (seen as Array if seen is Array else [seen]):
			if entry is Dictionary:
				shown.append_array((entry as Dictionary).get("names", []))
		if not MobDatabase.is_line(filed):
			by_name[filed] = filed
			if shown.is_empty():
				shown = [filed]
		for name: Variant in shown:
			var reduced: String = MobDatabase.key_of(str(name))
			if not reduced.is_empty() and not by_name.has(reduced):
				by_name[reduced] = filed
	return by_name

static func exact_notable_names(table: Dictionary) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for key: Variant in table:
		var entry: Variant = table[key]
		if not entry is Dictionary:
			continue
		for phrase: Variant in (entry as Dictionary).get("names", []):
			var reduced: String = MobDatabase.key_of(str(phrase))
			if not reduced.is_empty():
				found[reduced] = true
	return found

static func player_race_title(title: String, looks: CreatureCatalogue, player_races: ProfileRaces) -> bool:
	var plain: String = ProfileRaces.plain(title)
	if plain.is_empty():
		return false
	if plain in PLAYER_EXTRA_TITLES:
		return true
	if player_races != null and not player_races.race_for_mume(plain).is_empty():
		return true
	return looks != null and plain in looks.player_races

static func is_player_name(name: String, looks: CreatureCatalogue, player_races: ProfileRaces) -> bool:
	var text: String = " ".join(name.strip_edges().split(" ", false))
	var at: int = text.to_lower().find(" the ")
	if at <= 0:
		return false
	var before: String = text.substr(0, at)
	var after: String = text.substr(at + 5)
	if before.contains(" ") or before.ends_with(",") or before.to_lower() + " " in MobDatabase.ARTICLES:
		return false
	var first: String = before.left(1)
	if first != first.to_upper() or first == first.to_lower():
		return false
	return player_race_title(after, looks, player_races)

static func is_known_named(name: String, by_name: Dictionary[String, String], notable_names: Dictionary[String, bool]) -> bool:
	var reduced: String = MobDatabase.key_of(name)
	return by_name.has(reduced) or notable_names.has(reduced)

static func build(catalogue: MapCatalogue, mobs: Dictionary, looks: CreatureCatalogue, resolve: Callable,
		notable: Callable = Callable(), readings: Dictionary = {}, player_races: ProfileRaces = null,
		notable_names: Dictionary[String, bool] = {}) -> Dictionary:
	var race_table: ProfileRaces = player_races if player_races != null else ProfileRaces.new()
	var by_line: Dictionary[String, String] = {}
	var by_name: Dictionary[String, String] = known_mob_names(mobs)
	var names: Dictionary[String, String] = {}
	var mob_flags: Dictionary[String, Array] = {}
	var races: Dictionary[String, String] = {}
	var by_kind_from: Dictionary = {}
	for key: Variant in mobs:
		var mob: Dictionary = mobs[key] if mobs[key] is Dictionary else {}
		var filed: String = str(key)
		var shown: Array = (mob.get("names", []) as Array).duplicate()
		var lines: Array = (mob.get("room", []) as Array).duplicate()
		var sources: Dictionary = mob.get("sources", {})
		var seen: Variant = sources.get("seen", [])
		for entry: Variant in (seen as Array if seen is Array else [seen]):
			if entry is Dictionary:
				shown.append_array((entry as Dictionary).get("names", []))
				lines.append_array((entry as Dictionary).get("room", []))
		var flags: Array = []
		var yml: Variant = sources.get("mobs.yml", [])
		for entry: Variant in (yml as Array if yml is Array else [yml]):
			if entry is Dictionary:
				flags.append_array((entry as Dictionary).get("flags", []))
		mob_flags[filed] = flags
		races[filed] = str(mob.get("race", ""))
		if not MobDatabase.is_line(filed) and shown.is_empty():
			shown = [filed]
		names[filed] = chars_name(shown)
		for line: Variant in lines:
			var reduced: String = MobDatabase.line_key(str(line))
			if not reduced.is_empty() and not by_line.has(reduced):
				by_line[reduced] = filed
	var seen_rooms: Dictionary[String, Array] = {}
	for key: Variant in mobs:
		var seen: Variant = ((mobs[key] as Dictionary).get("sources", {}) as Dictionary).get("seen", []) if mobs[key] is Dictionary else []
		for entry: Variant in (seen as Array if seen is Array else [seen]):
			if not entry is Dictionary:
				continue
			for room: Variant in (entry as Dictionary).get("rooms", []):
				var id: String = str(room)
				if id.begins_with(RoomKey.SERVER_PREFIX):
					id = catalogue.room_table.by_server(RoomKey.server_id_of(id))
				if catalogue.room_table.has(id):
					(seen_rooms.get_or_add(id, []) as Array).append(str(key))
	var appearances: Dictionary[String, Dictionary] = {}
	var rules: Array[Array] = []
	for rule: Array in NAME_RULES:
		rules.append([RegEx.create_from_string(str(rule[0])), rule[1], rule[2], rule[3]])
	var name_left: RegEx = RegEx.create_from_string(NAME_LEFT)
	var out: Dictionary = {}
	var by_source: Dictionary = {}
	var by_kind: Dictionary = {}
	var by_role: Dictionary = {}
	var by_model: Dictionary = {}
	var rooms_by_kind: Dictionary = {}
	var rooms_by_source: Dictionary = {}
	var wanted: Dictionary = {}
	var unanswered: Dictionary = {}
	var flags_answered: Dictionary = {}
	var counts: Dictionary = {"rooms": catalogue.room_table.size(), "rooms_with_mobs": 0, "mobs": 0, "entries": 0, "lines_read": 0,
		"lines_matched": 0, "lines_read_as_kind": 0, "dropped_in_water": 0, "trimmed": 0}
	var ids: Array[String] = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		var server: String = catalogue.room_table.server_of(id)
		var room_key: String = RoomKey.memory(server, id)
		var area: String = catalogue.field(id, "area").strip_edges()
		var room_name: String = catalogue.room_table.name_of(id)
		var flags: Array = catalogue.room_table.values(id, "mobflag")
		var load_flags: Array = catalogue.room_table.values(id, "loadflag")
		var entries: Array[Dictionary] = []
		var at: Dictionary[String, int] = {}
		var look: Callable = func(name: String, line: String) -> Dictionary:
			var cache: String = "%s|%s|%s" % [name, line, room_key if notable.is_valid() and notable.call(name, room_key) else ""]
			if not appearances.has(cache):
				appearances[cache] = resolve.call(name, line, room_key)
			return appearances[cache]
		var add: Callable = func(name: String, line: String, source: String, evidence: String, filed: String, role: String, n: int) -> void:
			if name.is_empty():
				return
			var same: String = MobDatabase.key_of(name)
			if at.has(same):
				var entry: Dictionary = entries[at[same]]
				if str(entry["source"]) == source and source in ["contents", "line"]:
					entry["n"] = int(entry["n"]) + n
				return
			var appearance: Dictionary = look.call(name, line)
			var kind: String = str(appearance.get("archetype", ""))
			var kind_from: String = ""
			if kind in TRADE_KINDS:
				var race: String = str(races.get(filed, ""))
				var people: String = looks.match_archetype(str(PEOPLE.get(area, "")))
				if looks.archetypes.has(race) and not race in TRADE_KINDS and race != "man":
					kind = race
					kind_from = "race"
				elif race.is_empty() and not people.is_empty():
					kind = people
					kind_from = "area"
				if not kind_from.is_empty():
					appearance = looks.appearance_of(kind, MobDatabase.key_of(name))
			var entry: Dictionary = {"name": name, "n": n, "kind": kind, "source": source, "evidence": evidence,
				"role": role if not role.is_empty() else role_of(name, kind, looks.is_beast(kind), flags, mob_flags.get(filed, []))}
			if not kind_from.is_empty():
				entry["kind_from"] = kind_from
				by_kind_from[kind_from] = int(by_kind_from.get(kind_from, 0)) + n
			if not line.is_empty():
				entry["line"] = line
				if evidence == line:
					entry.erase("evidence")
			entry["_model"] = str(appearance.get("model", ""))
			entry["_borrowed"] = "silhouette" if appearance.has("silhouette") or Silhouettes.is_path(str(entry["_model"])) \
				else ("stand-in" if appearance.has("stand_in") else ("townsfolk" if kind.is_empty() else ""))
			at[same] = entries.size()
			entries.append(entry)
		for text: Variant in catalogue.room_table.values(id, "contents"):
			for raw: String in str(text).split("\n", false):
				var line: String = raw.strip_edges()
				if line.is_empty():
					continue
				counts["lines_read"] += 1
				var filed: String = str(by_line.get(MobDatabase.line_key(line), ""))
				if not filed.is_empty():
					counts["lines_matched"] += 1
					var name: String = str(names.get(filed, ""))
					if name.is_empty() or MobDatabase.is_line(filed) and by_name.get(MobDatabase.key_of(name), "") != filed:
						var subject: String = subject_of(line)
						if not subject.is_empty():
							name = chars_name([subject])
					add.call(name, line, "contents", line, filed, "", 1)
					continue
				var subject: String = subject_of(line)
				if subject.is_empty() or names_object(subject):
					continue
				if is_player_name(subject, looks, race_table) and not is_known_named(subject, by_name, notable_names):
					continue
				var kind: String = looks.match_archetype(subject)
				if kind.is_empty() or kind in LINE_KINDS_LEFT:
					continue
				counts["lines_read_as_kind"] += 1
				add.call(chars_name([subject]), line, "line", line, "", "", 1)
		for filed: Variant in seen_rooms.get(id, []):
			add.call(str(names.get(str(filed), "")), "", "seen", "seen here by this client (mobs.json, sources.seen)", str(filed), "", 1)
		for mark: String in catalogue.marks_of(id):
			var filed: String = str(by_name.get(MobDatabase.key_of(mark), ""))
			if filed.is_empty() and not (notable.is_valid() and notable.call(mark, room_key)):
				continue
			add.call(str(names.get(filed, mark)) if not filed.is_empty() else mark, "", "mark", "the map's MOB mark \"%s\"" % mark, filed, "", 1)
		var read: Dictionary = readings.get(OverlayKeys.stable_key(catalogue, id), {}) if not readings.is_empty() else {}
		var vague: String = ""
		for flag: String in VAGUE_FLAGS:
			if vague.is_empty() and flag in flags:
				vague = flag
		if entries.is_empty():
			for seen: Variant in read.get("mobs", []):
				var who: String = str(seen[0])
				var kind: String = looks.match_archetype(who)
				if kind.is_empty() or kind in LINE_KINDS_LEFT or names_object(who):
					continue
				if is_player_name(who, looks, race_table) and not is_known_named(who, by_name, notable_names):
					continue
				var role: String = str(seen[1])
				add.call(with_article(who), "", "reading", "%sthe room's reading (life.mobs_seen, %s): \"%s\"" % [
					"a guess for MMapper's flag %s: " % vague if not vague.is_empty() else "", role, str(seen[3])], "",
					"guard" if role == "guard" else ("keeper" if role == "keeper" else ""), mini(int(seen[2]), ENTRY_MOST))
			if not entries.is_empty() and not vague.is_empty():
				flags_answered["reading"] = int(flags_answered.get("reading", 0)) + 1
		var keeper: bool = false
		var people: bool = false
		for entry: Dictionary in entries:
			keeper = keeper or str(entry["role"]) == "keeper"
			people = people or str(entry["role"]) in ["person", "guard"]
		for pair: Array in KEEPERS:
			if not str(pair[0]) in flags:
				continue
			if keeper:
				break
			if people:
				for entry: Dictionary in entries:
					if str(entry["role"]) == "person":
						entry["role"] = "keeper"
						break
			else:
				add.call(of_people("a {people} " + str(pair[1]), area, room_name), "", "flag", "MMapper's mob flag %s" % str(pair[0]), "", "keeper", 1)
			break
		var kinds: Dictionary[String, bool] = {}
		for entry: Dictionary in entries:
			kinds[str(entry["kind"])] = true
		if "RATTLESNAKE" in flags and not kinds.has("snake"):
			add.call("a diamondback rattlesnake", "", "flag", "MMapper's mob flag RATTLESNAKE", "", "animal", 1)
		if "MILKABLE" in flags and not kinds.has("cattle") and not kinds.has("sheep"):
			add.call("a cow", "", "flag", "MMapper's mob flag MILKABLE", "", "animal", 1)
		for mount: Array in MOUNTS:
			if not str(mount[0]) in load_flags:
				continue
			var answered: bool = false
			for kind: String in mount[2]:
				answered = answered or kinds.has(kind)
			if not answered:
				add.call(str(mount[1]), "", "loadflag", "MMapper's load flag %s" % str(mount[0]), "", "mount", 1)
				for kind: String in mount[2]:
					kinds[kind] = true
		if entries.is_empty() and name_left.search(room_name.to_lower()) == null:
			var lower: String = room_name.to_lower()
			for rule: Array in rules:
				if (rule[0] as RegEx).search(lower) != null:
					add.call(of_people(str(rule[1]), area, room_name), "", "name", "the room's name \"%s\"" % room_name, "", str(rule[2]), int(rule[3]))
					break
		if entries.is_empty():
			var fight: String = ""
			for flag: String in FIGHT_FLAGS:
				if fight.is_empty() and flag in flags:
					fight = flag
			var used: String = str(read.get("used_by", ""))
			var folk: String = str(PEOPLE.get(area, ""))
			if not fight.is_empty() and USED_BY_MOBS.has(used):
				add.call(str(USED_BY_MOBS[used]), "", "people", "a guess for MMapper's flag %s: the room's reading says it is used by the %s (provenance.used_by)" % [fight, used], "", "", 1)
				flags_answered["used_by"] = int(flags_answered.get("used_by", 0)) + 1
			elif not fight.is_empty() and HOSTILE_PEOPLE.has(folk):
				add.call(str(HOSTILE_PEOPLE[folk]), "", "people", "a guess for MMapper's flag %s: the people of %s" % [fight, area], "", "", 1)
				flags_answered["area"] = int(flags_answered.get("area", 0)) + 1
		if entries.is_empty():
			for flag: String in VAGUE_FLAGS:
				if flag in flags:
					unanswered[flag] = int(unanswered.get(flag, 0)) + 1
			continue
		if catalogue.field(id, "terrain", "") in Vocab.terrain("water_and_under"):
			var kept: Array[Dictionary] = []
			for entry: Dictionary in entries:
				if str(entry["kind"]) in WATER_KINDS:
					kept.append(entry)
				else:
					counts["dropped_in_water"] += int(entry["n"])
			entries = kept
			if entries.is_empty():
				continue
		var total: int = 0
		var listed: Array[Dictionary] = []
		var room_kinds: Dictionary[String, bool] = {}
		var room_sources: Dictionary[String, bool] = {}
		for entry: Dictionary in entries:
			var n: int = mini(int(entry["n"]), mini(ENTRY_MOST, ROOM_MOST - total))
			counts["trimmed"] += int(entry["n"]) - n
			if n <= 0:
				continue
			entry["n"] = n
			total += n
			var kind: String = str(entry["kind"]) if not str(entry["kind"]).is_empty() else "townsfolk"
			var model: String = str(entry["_model"]).get_file()
			var borrowed: String = str(entry["_borrowed"])
			by_source[entry["source"]] = int(by_source.get(entry["source"], 0)) + n
			by_kind[kind] = int(by_kind.get(kind, 0)) + n
			by_role[entry["role"]] = int(by_role.get(entry["role"], 0)) + n
			by_model[model] = int(by_model.get(model, 0)) + n
			room_kinds[kind] = true
			room_sources[str(entry["source"])] = true
			if not borrowed.is_empty() and borrowed != "townsfolk":
				var want: Dictionary = wanted.get_or_add(kind, {"rooms": 0, "mobs": 0, "drawn_as": borrowed + " " + model, "names": {}})
				want["mobs"] = int(want["mobs"]) + n
				want["names"][entry["name"]] = int((want["names"] as Dictionary).get(entry["name"], 0)) + 1
				want["_room"] = id
			entry.erase("_model")
			entry.erase("_borrowed")
			listed.append(entry)
		for kind: String in room_kinds:
			rooms_by_kind[kind] = int(rooms_by_kind.get(kind, 0)) + 1
			if wanted.has(kind) and str((wanted[kind] as Dictionary).get("_room", "")) == id:
				wanted[kind]["rooms"] = int(wanted[kind]["rooms"]) + 1
		for source: String in room_sources:
			rooms_by_source[source] = int(rooms_by_source.get(source, 0)) + 1
		out[OverlayKeys.stable_key(catalogue, id)] = listed
		counts["rooms_with_mobs"] += 1
		counts["mobs"] += total
		counts["entries"] += listed.size()
	var missing: Array[Dictionary] = []
	for kind: String in wanted:
		var want: Dictionary = wanted[kind]
		var ordered: Array[Array] = []
		for name: String in want["names"]:
			ordered.append([-int(want["names"][name]), name])
		ordered.sort()
		var named: Array[String] = []
		for row: Array in ordered.slice(0, 6):
			named.append(row[1])
		missing.append({"kind": kind, "rooms": int(want["rooms"]), "mobs": int(want["mobs"]), "drawn_as": want["drawn_as"], "names": named})
	missing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rooms"]) > int(b["rooms"]) if int(a["rooms"]) != int(b["rooms"]) else str(a["kind"]) < str(b["kind"]))
	counts["by_source"] = by_source
	counts["by_kind"] = by_kind
	counts["by_role"] = by_role
	counts["by_model"] = by_model
	counts["rooms_by_kind"] = rooms_by_kind
	counts["rooms_by_source"] = rooms_by_source
	counts["kind_from"] = by_kind_from
	counts["flags_unanswered"] = unanswered
	counts["flags_guessed"] = flags_answered
	counts["models_wanted"] = missing
	counts["by"] = "tools/room_mobs.gd"
	return {"about": ABOUT, "schema": 1, "generated": counts, "rooms": out}
