class_name KeeperRoles
extends RefCounted

# Who keeps a role in a room (RoomSpots.ROLES): the words MUME gives its keepers and the names a feature has said keep one.
# Moved out of RoomLayout (ARCH.7): NotableMobs, the mob database and TradeState tell it the names, RoomOccupants asks it.

## What MUME calls its keepers, since hardly any says "guildmaster" or "shopkeeper": an armourer,
## a weaponsmith, a baker, the innkeeper, a ranger teaching woodcraft, a thief teaching his art.
## Whole words, checked in this order, so that a master fletcher sells arrows rather than teaching.
## A word here only says what someone would be in a room that has that role's spot; in a street a
## ranger is only a ranger, because no street has a guildmaster's spot.
const ROLE_WORDS: Dictionary = {
	"shopkeeper": ["shopkeeper", "storekeeper", "merchant", "trader", "smith", "blacksmith", "weaponsmith",
		"armourer", "armorer", "smelter", "baker", "butcher", "grocer", "herbalist", "tailor", "fletcher",
		"bowyer", "jeweller", "jeweler", "vendor", "pedlar", "peddler", "apothecary", "cobbler", "tanner",
		"potter", "furrier", "clothier", "brewer", "vintner", "provisioner", "fishmonger"],
	"innkeeper": ["innkeeper", "bartender", "barman", "barmaid", "host", "hostess", "landlord", "landlady",
		"publican", "tapster", "warden", "steward", "caretaker"],
	"guildmaster": ["guildmaster", "scoutmaster", "master", "teacher", "trainer", "tutor", "mage", "sorcerer",
		"wizard", "illusionist", "priest", "priestess", "acolyte", "druid", "druidess", "cleric", "ranger",
		"thief", "hunter", "woodsman", "tracker", "knight", "warrior", "archer", "assassin"],
}
## Words that say someone is not the one keeping the place, whatever else the name says: a smith's
## apprentice, a ranger's pupil, the innkeeper's son.
const NOT_KEEPERS: Array[String] = ["apprentice", "assistant", "pupil", "student", "recruit", "customer",
	"patron", "visitor", "guest", "son", "daughter", "wife", "boy", "girl", "child", "lad", "corpse"]
## Names a feature has said keep a role, whatever their words: the named keepers of the notable
## table, and the mob database's shop, guild and rent entries. Phrase (see name_words) -> role.
static var known_roles: Dictionary = {}
static var _role_by_name: Dictionary[String, String] = {}

## The role a character's name says it has, or "" for anyone else. Whole words, the way
## CreatureCatalogue matches names, so that a "guildmaster's apprentice" is not one.
##
## In order: the role's own word, as before; a name a feature has said keeps a role (the notable
## table's Vig, the mob database's "old wise druid"); and then what MUME calls its keepers
## (ROLE_WORDS), unless the name says it is someone else there (NOT_KEEPERS).
static func role_of(name: String) -> String:
	if not _role_by_name.has(name):
		_role_by_name[name] = read_role(RoomSpots.name_words(name))
	return _role_by_name[name]

static func read_role(words: PackedStringArray) -> String:
	for role: String in RoomSpots.ROLES:
		if role in words:
			return role
	var known: String = known_role(words)
	if not known.is_empty():
		return known
	for word: String in NOT_KEEPERS:
		if word in words:
			return ""
	for role: String in ROLE_WORDS:
		for word: String in ROLE_WORDS[role]:
			if word in words:
				return role
	return ""

## Says that a name keeps a role, from here on: `role` one of ROLES, or "" to take it back.
static func remember(name: String, role: String) -> void:
	var phrase: String = " ".join(RoomSpots.name_words(name))
	var kept: String = role if role in RoomSpots.ROLES else ""
	if phrase.is_empty() or known_roles.get(phrase, "") == kept:
		return
	if kept.is_empty():
		known_roles.erase(phrase)
	else:
		known_roles[phrase] = kept
	_role_by_name.clear()

## The role of the known name that starts earliest among `words`, the longest where two start
## together, or "".
static func known_role(words: PackedStringArray) -> String:
	var best: String = ""
	var best_start: int = 1 << 30
	var best_length: int = 0
	for phrase: String in known_roles:
		var wanted: PackedStringArray = phrase.split(" ", false)
		var start: int = RoomSpots.phrase_at(words, wanted)
		if start < 0:
			continue
		if start < best_start or (start == best_start and wanted.size() > best_length):
			best = str(known_roles[phrase])
			best_start = start
			best_length = wanted.size()
	return best
