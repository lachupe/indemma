class_name CasterVoice
extends RefCounted

const TABLE: JSON = preload("res://data/spells/voices.json")
const PLAIN: String = "plain"
const ALLY: String = "ally"
const ENEMY: String = "enemy"

var player: EntityView = null
var vitals: CharVitals = null
var chars: RoomChars = null
var occupants: RoomOccupants = null
var profile: Callable = func() -> Dictionary: return {}

static func table() -> Dictionary:
	return TypedRead.dict_of(TABLE.data)

static func voices() -> PackedStringArray:
	return PackedStringArray(TypedRead.strings(table(), "voices"))

static func fallback() -> String:
	return TypedRead.text(table(), "default", PLAIN)

static func of_race(race: String, side: String) -> String:
	var own: String = TypedRead.text(TypedRead.dict(table(), "races"), race)
	if not own.is_empty():
		return own
	if race in TypedRead.strings(table(), "sided"):
		return of_side(side)
	return fallback()

static func of_side(side: String) -> String:
	return TypedRead.text(TypedRead.dict(table(), "sides"), side, fallback())

static func of_kind(kind: String, own_side: String) -> String:
	match kind:
		ALLY:
			return of_side(own_side)
		ENEMY:
			return of_side(TypedRead.text(TypedRead.dict(table(), "enemy_of"), own_side))
	return fallback()

static func race_word(name: String) -> String:
	var given: String = name.strip_edges()
	while given.length() > 2 and given.begins_with("*") and given.ends_with("*"):
		given = given.substr(1, given.length() - 2).strip_edges()
	var lower: String = given.to_lower()
	var words: PackedStringArray = [given]
	var after_the: int = lower.rfind(" the ")
	if after_the >= 0:
		words.append(given.substr(after_the + 5))
	for article: String in ["the ", "a ", "an "]:
		if lower.begins_with(article):
			words.append(given.substr(article.length()))
	var races: ProfileRaces = ProfileRaces.shared()
	for word: String in words:
		var found: String = races.race_for_mume(word)
		if not found.is_empty():
			return found
	return ""

static func of_name(name: String) -> String:
	var race: String = race_word(name)
	if race.is_empty():
		return ""
	return of_race(race, str(ProfileRaces.shared().race(race).get("side", "")))

func own_standing() -> Dictionary:
	var status: Dictionary = vitals.status if vitals != null else {}
	return ProfileRaces.shared().standing(status, TypedRead.dict_of(profile.call()) if profile.is_valid() else {})

func own() -> String:
	var standing: Dictionary = own_standing()
	return of_race(str(standing["race"]), str(standing["side"]))

func of_mob(mob: Dictionary) -> String:
	var database: MobDatabase = occupants.database if occupants != null else null
	if database == null:
		return fallback()
	var key: String = MobDatabase.key_of(str(mob.get("name", "")))
	return of_race(database.race_of(key), database.side_of(key))

func mob_of(view: EntityView) -> Dictionary:
	if view == null or occupants == null or chars == null:
		return {}
	var id: int = occupants.id_of(view)
	return chars.occupants.get(id, {}) if id >= 0 else {}

func of(view: EntityView, who: String) -> String:
	if (view != null and view == player) or (view == null and CombatFeed.is_you(who)):
		return own()
	var mob: Dictionary = mob_of(view)
	if not mob.is_empty() and not RoomChars.is_player(mob):
		return of_mob(mob)
	var named: String = of_name(who)
	if not named.is_empty():
		return named
	if not mob.is_empty():
		return of_kind(RoomChars.kind(mob), str(own_standing()["side"]))
	return fallback()
