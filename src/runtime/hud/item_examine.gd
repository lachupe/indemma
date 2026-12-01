extends RefCounted

# Examining a set of lock picks on pointing (FEAT.56). The user, 2026-10-16: "Examining lockpicks on pointing would be
# great. Lockpicks have upgrades, upgrades are very different." Two sets of one name can differ widely, so what an
# item card shows for a set is what examining that very set said, not ItemDatabase's one entry filed by name.
#
# Pointing at a set (point()) sends at most one examine, by its place in the listing as MUME counts it
# ("examine inventory.2.set", "examine equipment.set"): quietly, through QuietRead (MMapper.Input.Quiet, its reply
# kept out of the terminal and handed back as MMapper.Input.Reply), only where `may_speak` allows it (this client
# drives, no password is being typed, no fight), and never while another of these is out. The reply is kept for that
# row until its listing changes: a row is its role, its place, and the names and counts of the whole listing it
# stands in, so a fresh listing of the same things keeps the words and a changed one asks again. A listing that
# groups several sets in one row ("two sets of lock picks") has each examined in turn, one per pointing.
#
# MUME's help (examine, keywords) searches the equipment, the inventory and the room: a set on a keyring or in a
# pouch cannot be examined where it lies, so container rows send nothing (worth_asking()).
#
# The upgrades are read from the reply by the sentence each adds (data/items/lockpick_upgrades.json, from Faine's
# site). Reading MUME's words here goes against the rule that MUME is parsed in MMapper: it is a labelled stub until
# MMapper reads these lines (the planned MMapper.Examine.Reply, docs/current/session-and-protocol.md, "The collector"); the reply's words themselves come
# from MMapper already.

## A set's examine words came, or its examine ended without them: `key` is the row's (row_key()).
signal changed(key: String)

const UPGRADES_PATH: String = "res://data/items/lockpick_upgrades.json"
## Categories examined on pointing (ItemClassifier's). Other items with per-copy differences may join (FEAT.56).
const CATEGORIES: PackedStringArray = ["lockpick"]
## The roles whose rows MUME can examine where they are.
const ROLES: PackedStringArray = ["inventory", "equipment"]
## The most rows' words kept.
const KEPT: int = 64

## (text: String, on_reply: Callable) -> bool: sends one quiet read; whether it went (QuietRead.ask() != NONE).
var ask: Callable
## () -> bool: whether one of the window's own reads may go now (Inventory.may_speak()).
var may_speak: Callable
## By row key: {"copies": {copy: {"lines": PackedStringArray, "upgrades": Array[Dictionary]}}, "count": int}.
var rows: Dictionary = {}
## The examine that is out: {key, copy, command}; empty for none.
var out: Dictionary = {}
## What was sent, for the tests.
var sent: Array[String] = []
var _table: Dictionary = {}

## Whether an item of this classification is examined on pointing at all, wherever it lies.
static func wanted(info: Dictionary) -> bool:
	return str(info.get("category", "")) in CATEGORIES and not bool(info.get("container", false))

## Whether a row of `role` can be examined where it is.
static func worth_asking(role: String) -> bool:
	return role in ROLES

## The row's key: its role, its place and the listing it stands in (names and counts, in order).
static func row_key(role: String, items: Array, index: int) -> String:
	var listing: Array = []
	for entry: Variant in items:
		if entry is Dictionary:
			listing.append([str(entry.get("name", "")), int(entry.get("count", 1))])
	return "%s|%d|%d" % [role, index, JSON.stringify(listing).hash()]

## Pointing at the row `key`, which holds `count` items (a grouped row more than one); `command_for(copy)` is the
## examine of its `copy`th item (0 the first). Sends the examine of the first copy not yet examined, unless one is
## out, all are known, or no read may go. Whether one went.
func point(key: String, count: int, command_for: Callable) -> bool:
	if not out.is_empty() or not ask.is_valid() or (may_speak.is_valid() and not bool(may_speak.call())):
		return false
	var row: Dictionary = rows.get(key, {})
	var copies: Dictionary = row.get("copies", {})
	var copy: int = -1
	for at: int in range(maxi(count, 1)):
		if not copies.has(at):
			copy = at
			break
	if copy < 0:
		return false
	var command: String = str(command_for.call(copy))
	if command.is_empty():
		return false
	out = {"key": key, "copy": copy, "command": command}
	if not bool(ask.call(command, on_reply)):
		out = {}
		return false
	sent.append(command)
	return true

## MMapper.Input.Reply (or QuietRead's own, `local`) for the examine that is out. Words that came are kept; a reply
## that says nothing was found ("You do not see that here.") is kept empty, so the row is not asked again until its
## listing changes. A request that never reached MUME (busy, not idle, observing) keeps nothing: the next pointing
## may ask again.
func on_reply(reply: Dictionary) -> void:
	if out.is_empty():
		return
	var key: String = str(out["key"])
	var copy: int = int(out["copy"])
	out = {}
	var status: String = str(reply.get("status", ""))
	if status != "done":
		changed.emit(key)
		return
	var lines: PackedStringArray = []
	for line: Variant in reply.get("lines", []):
		lines.append(str(line))
	var said: String = ExamineCapture.reply_kind("\n".join(lines))
	if said == "dark":
		# Nothing could be seen (dark, blind, asleep): not an answer about the set, so it may be asked again.
		changed.emit(key)
		return
	if not said.is_empty():
		lines = PackedStringArray()
	var row: Dictionary = rows.get(key, {"copies": {}})
	(row["copies"] as Dictionary)[copy] = {"lines": lines, "upgrades": upgrades_in(lines)}
	rows[key] = row
	while rows.size() > KEPT:
		rows.erase(rows.keys()[0])
	changed.emit(key)

## What is known of the row `key`: {copy: {lines, upgrades}}, the copies examined so far.
func known(key: String) -> Dictionary:
	return (rows.get(key, {}) as Dictionary).get("copies", {})

## Whether the row's examine is out now.
func asking(key: String) -> bool:
	return not out.is_empty() and str(out["key"]) == key

## The link dropped or the character left: nothing examined outlives it.
func forget() -> void:
	rows.clear()
	out = {}

# -- The upgrades (a labelled stub: MUME's words, read here until MMapper reads them) ----------------------------------

func table() -> Dictionary:
	if _table.is_empty():
		var parsed: Variant = JsonFile.read(UPGRADES_PATH)
		_table = parsed if parsed is Dictionary else {"upgrades": []}
	return _table

## The upgrades whose sentence the reply holds, in the table's order: {by, line} each. MUME wraps a description's
## lines, so the reply is read as one run of words.
func upgrades_in(lines: PackedStringArray) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var text: String = flat(" ".join(lines))
	if text.is_empty():
		return found
	for upgrade: Variant in table().get("upgrades", []):
		if upgrade is Dictionary and text.contains(flat(str(upgrade.get("line", "")))):
			found.append({"by": str(upgrade.get("by", "")), "line": str(upgrade.get("line", ""))})
	return found

## The pick skill a set adds with `upgrades` upgrades, in per cent, from the table: 25 plain, 3 more for each.
func pick_bonus(upgrades: int) -> int:
	var data: Dictionary = table()
	return int(data.get("base_bonus", 25)) + upgrades * int(data.get("per_upgrade", 3))

## Lower case, one space between words.
static func flat(text: String) -> String:
	return " ".join(text.to_lower().replace("\n", " ").replace("\t", " ").split(" ", false))
