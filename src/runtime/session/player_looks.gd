class_name PlayerLooks
extends JsonStore

const AvatarCatalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")
const DEFAULT_PATH: String = "user://play/looks.json"
const SECTION: String = "looks"
const ABOUT: String = "The avatar each player introduced themselves with in a group tell, by name. Stays on this machine, never sent."
const GREETING: String = "My pleasure! %s %s at your service. [%s]"
const HEARD: String = "at your service\\. \\[([a-z0-9 -]{5,60})\\]$"
const SUBRACES: Dictionary[String, String] = {"zaugurz": "zaugurz", "beorning-bear": "beorning"}

var avatars := AvatarCatalogue.new()
var races: PlayerRaces = null

func _init() -> void:
	name = "PlayerLooks"
	path = ""
	local_path = DEFAULT_PATH
	section = SECTION
	about = ABOUT
	persist = false

func greeting(avatar: String) -> String:
	var item: Dictionary = avatars.entry(avatar)
	if item.is_empty():
		return ""
	var race: String = str(SUBRACES.get(str(item["race"]), str(item["race"])))
	return GREETING % ["An" if race.left(1) in "aeio" else "A", race, avatar.replace("--", " ")]

func avatar_in(words: String) -> String:
	var found: RegExMatch = WordLists.compiled(HEARD).search(AnsiText.plain(words).strip_edges())
	if found == null:
		return ""
	var id: String = found.get_string(1).replace(" ", "--")
	return id if not avatars.entry(id).is_empty() else ""

func hear(speaker: String, words: String) -> void:
	var key: String = PlayerRaces.key_of(speaker)
	var avatar: String = avatar_in(words)
	if key.is_empty() or GroupState.names_you(speaker) or avatar.is_empty() or str(entries.get(key, {}).get("avatar", "")) == avatar:
		return
	entries[key] = {"avatar": avatar}
	touch(key)

func avatar_of(player_name: String, race: String = "") -> String:
	var known: Dictionary = entries.get(PlayerRaces.key_of(player_name), {})
	var avatar: String = str(known.get("avatar", ""))
	var item: Dictionary = avatars.entry(avatar)
	if item.is_empty():
		return ""
	var drawn: String = race if not race.is_empty() or races == null else races.race_of({"name": player_name})
	return avatar if drawn.is_empty() or fits(item, drawn) else ""

func body_of(player_name: String, race: String = "") -> String:
	var body: String = str(avatars.entry(avatar_of(player_name, race)).get("body", ""))
	return body if not body.is_empty() and ResourceLoader.exists(body) else ""

func fits(item: Dictionary, race: String) -> bool:
	return avatars.compatible(item, {"race": race, "sex": str(item.get("sex", "")),
		"subrace": str(SUBRACES.get(str(item.get("race", "")), ""))})
