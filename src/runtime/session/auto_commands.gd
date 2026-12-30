class_name AutoCommands
extends Node


const SOURCE_COLLECTOR: String = "collector"
const SOURCE_INVENTORY: String = "inventory window"
const SOURCE_SHOP: String = "shop window"
const SOURCE_GUILD: String = "guild window"
const SOURCE_TROPHIES: String = "trophies window"
const SOURCE_INN: String = "innkeeper card"
const SOURCE_LOG_OFF: String = "log off dialog"
const SOURCE_CHARACTER_SELECT: String = "character select"
const SOURCE_CHARACTER_SHEET: String = "character sheet"
const SOURCE_SKILLS: String = "skills"
const SOURCE_LEVEL: String = "level check"
const SOURCE_LOOT: String = "loot dialog"
const SOURCE_TELEPORT: String = "teleport"
const SOURCE_NEWS: String = "news reader"
const SOURCE_PEOPLE: String = "people window"
const SOURCE_CARRIED: String = "carried lists"
const SOURCES: PackedStringArray = [SOURCE_COLLECTOR, SOURCE_INVENTORY, SOURCE_SHOP, SOURCE_GUILD, SOURCE_TROPHIES,
	SOURCE_INN, SOURCE_LOG_OFF, SOURCE_CHARACTER_SELECT, SOURCE_CHARACTER_SHEET, SOURCE_SKILLS, SOURCE_LEVEL,
	SOURCE_LOOT, SOURCE_TELEPORT, SOURCE_NEWS, SOURCE_PEOPLE, SOURCE_CARRIED]
const COALESCE_MS: int = 60000
const COLOR: String = ""
const TAG: String = "auto"

var write: Callable
var default_clock := SessionClock.new()
var clock: Callable = default_clock.msec
var _written: Dictionary = {}
var said: int = 0
var lines_written: int = 0

func _init() -> void:
	name = "AutoCommands"

static func entry(text: String, source: String) -> Dictionary:
	return {"plain": text, "text": text, "local": true, "route": "log", "source": source,
		"tags": [TAG, TAG + ":" + source.replace(" ", "-")]}

func note(said_as: String, source: String) -> bool:
	said += 1
	var key: String = source + "\n" + said_as
	var now: int = int(clock.call())
	var last: Dictionary = _written.get(key, {})
	if not last.is_empty() and now - int(last["at"]) < COALESCE_MS:
		last["held"] = int(last["held"]) + 1
		return false
	var held: int = int(last.get("held", 0))
	_written[key] = {"at": now, "held": 0}
	var text: String = "· %s%s (auto: %s)" % [said_as, " ×%d" % (held + 1) if held > 0 else "", source]
	lines_written += 1
	if write.is_valid():
		write.call(text, COLOR, entry(text, source))
	return true

func forget() -> void:
	_written.clear()
