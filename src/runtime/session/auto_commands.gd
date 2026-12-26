class_name AutoCommands
extends Node

# The commands the client sends to MUME by itself, each said in the Log (FIX.213). The user, 2026-10-15:
# "Background looks should not show up in log or popups. I'd like to know they are running though. Maybe add a line
# in the log — examining X. Sometimes these extra commands might be deadly." and, on the first "(auto)" line: "Maybe
# we need to specify which automation exactly caused the command (shop dialog, inventory, capture)".
#
# note(said, source): the sink notes every automatic send (CommandSink.send_auto(), note_auto(); nothing else calls
# note()), when its command went, with the command or a few words for it and its source in plain words (the SOURCE_* labels: "collector", "inventory window", "shop window", ...). One muted
# line goes in the Log tab through `write`: "· examining the hardened ranger (auto: collector)", "· inventory (auto:
# inventory window)". The line carries a Log entry of its own, `local`, tagged "auto" and "auto:<source>" (entry()),
# so the Log's filter can leave them all or one source's out (FEAT.36: ConsolePanel.log_hides(), switched in the Log's
# menu and View); a right click on it opens no rule.
# A command the player typed, or a button or menu verb the player pressed for that very command, never comes here.
#
# Repeats: the same line from the same source within COALESCE_MS of the last one written is not written again but
# counted, and the next one written after that carries the count, "· inventory ×7 (auto: inventory window)": seven
# sent since the line before (the Inventory window's 10 s poll, the level check's `info MMXP` every <= 45 s).
#
# Every reply is shown as MMapper gives it (FEAT.125, the user 2026-10-27: "Right click should send out examine and
# this one may as well be shown to the user. No need to filter."): the collector's looks and the details dialog's
# examine no longer keep their replies out of the Log, as FIX.213 and FIX.237 had them. The quiet reads are hidden by
# MMapper itself (MMapper.Input.Quiet) and need nothing here.

## The sources, in the words the Log line gives them.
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
## FEAT.24: the quiet look after a take from the ground's loot (GroundLoot), so that the room's list is the server's.
const SOURCE_LOOT: String = "loot dialog"
const SOURCE_TELEPORT: String = "teleport"
## Every source, in the order the Log & Transcript settings list them (FEAT.36, FEAT.57).
const SOURCES: PackedStringArray = [SOURCE_COLLECTOR, SOURCE_INVENTORY, SOURCE_SHOP, SOURCE_GUILD, SOURCE_TROPHIES,
	SOURCE_INN, SOURCE_LOG_OFF, SOURCE_CHARACTER_SELECT, SOURCE_CHARACTER_SHEET, SOURCE_SKILLS, SOURCE_LEVEL,
	SOURCE_LOOT, SOURCE_TELEPORT]
## How long the same line from the same source is counted rather than written again, in milliseconds.
const COALESCE_MS: int = 60000
## The Log line's colour: "" for the console's colour of the client's own lines, the palette's `text_dim` when written
## (FIX.453; a palette change reaches the lines written after it).
const COLOR: String = ""
## The tag every line here carries in its Log entry; each also carries TAG + ":" + its source, spaces as dashes.
const TAG: String = "auto"

## (text: String, color: String, entry: Dictionary): writes one line in the Log tab (ConsolePanel.write_log_note()).
var write: Callable
## Milliseconds, from a clock that only goes forward; the tests give their own.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.msec
## The last line written per source and said text: {at: int, held: int (repeats not written since)}.
var _written: Dictionary = {}
## How many commands were noted and how many lines written, for the checks.
var said: int = 0
var lines_written: int = 0

func _init() -> void:
	name = "AutoCommands"

## The Log entry of a line of `source`'s: no rule of MMapper's, tagged for a filter.
static func entry(text: String, source: String) -> Dictionary:
	return {"plain": text, "text": text, "local": true, "route": "log", "source": source,
		"tags": [TAG, TAG + ":" + source.replace(" ", "-")]}

## The client sent `said_as` (the command, or a few words for it) by itself, for `source`: one line in the Log, or a
## repeat counted (see the header). Whether a line was written.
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

## The link went: the counts start again.
func forget() -> void:
	_written.clear()
