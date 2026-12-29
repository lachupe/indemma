class_name Collector
extends Node

# Examines, on its own, everything the character meets that the databases have no description of
# yet: every exit of the room, every object lying in it, every item the character carries or
# wears, and every creature. The descriptions are what better models come from -- exits give the
# way to draw connections and doors, objects and items what to model and where to place it. See
# docs/current/session-and-protocol.md, "The collector".
#
# It decides only what to look at, and when. Each look goes out through the explorer's own
# send_to_mume(), which refuses unless this client is connected and driving, echoes it into the
# transcript like any typed command, and hands it to the one ExamineCapture every look shares; the
# capture keeps MUME's reply up to the prompt that answers it. So what collecting files is exactly
# what a hand-typed look would have filed, and a hand-typed look is filed as the collector's is.
#
# The gatherers, one per kind, each give the targets of their kind still wanted in the room, in
# the order they are asked:
#
#   mobs      the creatures with no description (MobDatabase), in the order MUME listed them;
#             players never
#   exits     `look <direction>` for each exit Room.Info lists, doors closed or open included,
#             filed in data/world/exits.json (ExitDatabase)
#   objects   `examine <keyword>` for each MMapper.Room.Contents line, filed in
#             data/items/items.json (ItemDatabase); the keyword is guessed from the line's words,
#             and the next is tried when MUME does not see the first
#   items     `examine <keyword>` for what MMapper.Char.Inventory and MMapper.Char.Equipment list,
#             in the same file, and only once the room has nothing left to ask, since they go
#             along from room to room
#
# They share one queue, rebuilt from what is known whenever anything changes; the first in it is
# asked next. Care about when to speak is the same for every kind:
#
# - only while this client drives the session, never while MUME has echo off (a password), never
#   while the character sleeps;
# - never while anyone in the room fights or the character has an opponent: a blow landing in
#   the middle of a reply would be filed with it. A fight empties the queue;
# - only once the room has been quiet for a moment after anyone came or went or the body moved;
# - one look at a time, and only once MUME has answered everything sent before it;
# - a few seconds between looks;
# - never while a player of the other side stands in the room (enemy_near());
# - only while the player shares what play discovers (`allowed`, FEAT.865);
# - each target at most once a session, answered or not; a look MUME did not see ("You do not see
#   that here.") is not filed, and the object's next word is tried, up to NOUNS_PER_LINE; a look in
#   the dark is not counted, and is asked again on a later visit;
# - the queue is dropped when the room changes: what was not asked is asked on a later visit.
#
# A target is wanted only while its store holds no description for it. It sends nothing but look and examine.
#
# Its mode and switches (FEAT.462; the user, 2026-12-02) are owned here, and only here; the menu, the top-bar pill
# (CollectorPill), `collect` and the explorer's saved settings read and set them through set_mode(), toggle(),
# set_kind(), settings() and restore():
#
#   disabled   the player's choice (a click on the pill, the menu, `collect off`): nothing goes out
#   developer  looks whenever the rules above allow ("dangerous, doesn't care")
#   careful    as developer, but from the first sign of a fight (fighting()) no look goes out, and it stays
#              "shunned" until no fight has been seen for SHUN_SECONDS; then it resumes by itself. The default.
#
# and one switch per kind, each on or off: exits (without a door), doors (exits with one), mobs, items_objects (the
# room's objects and the carried things). A click on an active mode gives disabled, a click on disabled the last
# mode. The explorer keeps all of it in its settings (the user settings' "collect", Settings).

signal status_changed(text: String)
## The mode or a switch changed, by any means: the explorer keeps the choice.
signal mode_changed(mode: String)

const DISABLED: String = "disabled"
const DEVELOPER: String = "developer"
const CAREFUL: String = "careful"
## The modes, in the menu's order.
const MODES: PackedStringArray = [DISABLED, DEVELOPER, CAREFUL]
const MODE_NAMES: Dictionary[String, String] = {DISABLED: "Disabled", DEVELOPER: "Developer", CAREFUL: "Careful"}
## The per-kind switches, in the menu's order, and their menu words.
const KINDS: PackedStringArray = ["exits", "doors", "mobs", "items_objects"]
const KIND_NAMES: Dictionary[String, String] = {"exits": "Examine exits automatically", "doors": "Examine doors automatically",
	"mobs": "Examine mobs automatically", "items_objects": "Examine items and objects automatically"}
## How long Careful stays shunned after the last sign of a fight (the user: "turns back on if no fight for 1-2 minutes").
const SHUN_SECONDS: int = 90
signal asked(target: Dictionary, command: String, said: String)

## How many words of an object's line are tried before it is given up for the session.
const NOUNS_PER_LINE: int = 3
## The order exits are asked in.
const DIRECTION_ORDER: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
## The words that end the part of a room line that names the object: "A wooden chest | stands in
## the corner."
const VERBS: PackedStringArray = ["is", "are", "lies", "lie", "lying", "stands", "stand", "standing", "sits",
	"sit", "sitting", "hangs", "hang", "hanging", "rests", "rest", "resting", "has", "have", "grows", "grow",
	"growing", "flows", "flow", "leads", "lead", "burns", "burn", "burning", "here", "floats", "leans", "was",
	"were", "lays", "sways", "covers", "fills", "stretches", "rises", "stares", "glows", "flickers"]
## Words never tried as a keyword.
const STOP_WORDS: PackedStringArray = ["a", "an", "the", "some", "of", "there", "here", "and", "with", "in", "on",
	"at", "to", "its", "their", "his", "her", "this", "that", "from", "by", "into", "onto", "upon", "for", "few",
	"many", "several"]

## How long after the last arrival, departure or move the room must stay unchanged before a look
## is sent, in milliseconds.
var settle_ms: int = 1500
## The least time between two looks, in milliseconds. MUME answers a look in about 0.2 s; 4 s made
## collecting feel very slow in the live test of 2026-10-03 (FIX.27).
var interval_ms: int = 1500
## How long after the player's own command no look goes: a look 62 ms before the player's `north` went out in the
## live test of 2026-10-03 (FIX.43), and a look between the player's commands may be taken for an answer to them.
var player_quiet_ms: int = 2000
## The mode (MODES); written by set_mode() and restore() only.
var mode: String = CAREFUL
## The mode a click on Disabled brings back: never DISABLED.
var last_mode: String = CAREFUL
## Whether the player shares what play discovers (FindsShare.consent_changed): without it no look goes out.
var allowed: bool = true
## Opens the program's page; what a click does while `allowed` is false.
var ask_consent: Callable = Callable()
## The per-kind switches, by KINDS.
var kinds: Dictionary[String, bool] = {"exits": true, "doors": true, "mobs": true, "items_objects": true}
## The clock every wait reads, in milliseconds (Time.get_ticks_msec()); a test drives its own.
var clock: Callable = func() -> int: return Time.get_ticks_msec()
## When a fight was last seen while Careful, in now_ms(); -1 for none since.
var _fight_seen_ms: int = -1
## What is read of the explorer, typed: send_to_mume(), its link, whether MUME has echo on, and the
## character's vitals. Set by the explorer through bind_contexts(); null for one not wired, which asks nothing.
var ctx: Contexts = null
## The one reply capture every look goes through, the typed ones included.
var capture := ExamineCapture.new()
var mobs: MobDatabase
var exits := ExitDatabase.new()
var items := ItemDatabase.new()
var chars: RoomChars
var classifier: ItemClassifier = null

## Where the body is: "mume:<server id>" from the last Room.Info, "" while unknown.
var room: String = ""
## The room's exits, by the map's direction word, to the door's name ("" for none).
var room_exits: Dictionary[String, String] = {}
## The exits with a door, by direction: Room.Info names the door or flags it "door".
var door_exits: Dictionary[String, bool] = {}
## The exits Room.Info flags hidden (found by the player): never looked along by the collector, since MUME's rules
## forbid a client to learn a hidden door's name by itself (docs/current/session-and-protocol.md, "Place actions and doors").
var hidden_exits: Dictionary[String, bool] = {}
## The room's objects from MMapper.Room.Contents, in MUME's order: {index, line, name, count, keyword}.
var objects: Array[Dictionary] = []:
	set(value):
		objects = value
		objects_changed()
## False when the room could not be seen (darkness, fog): the objects are then unknown.
var objects_seen: bool = true
## What the character wears, then what it carries: {name, count, slot}.
var carried: Array[Dictionary] = []:
	set(value):
		carried = value
		carried_changed()
var _equipment: Array[Dictionary] = []
var _inventory: Array[Dictionary] = []

## The targets still wanted here, in the order they will be asked: {kind, key, word, command, ...}.
var queue: Array[Dictionary] = []
## Looks sent this session, and the last of them.
var sent: int = 0
var last_command: String = ""
## Descriptions filed this session, by kind, the typed looks' included.
var filed: Dictionary[String, int] = {"mob": 0, "exit": 0, "object": 0, "item": 0}

## Every target asked this session, answered or not, by target_id().
var _tried: Dictionary[String, bool] = {}
## Targets a look in the dark could not answer; asked again on the next visit.
var _blocked: Dictionary[String, bool] = {}
## The words already sent for each object or item, by target_id().
var _used_words: Dictionary[String, PackedStringArray] = {}
var _last_sent_ms: int = -1000000
var _quiet_since_ms: int = 0
## When the player last sent a command of their own (not the collector's), in Time.get_ticks_msec().
var _player_ms: int = -1000000
## True while ask() sends, so that its own look is not taken for the player's.
var _asking: bool = false
## The creatures of this room already looked at, by Room.Chars id: MUME may rename one after a look (FIX.43).
var _examined_ids: Dictionary[int, bool] = {}
var _stale: bool = true
var _status: String = ""
## Why the collector last said it could not ask (blocked()), so that a change of reason is logged once.
var _paused: String = ""
## Whether "no room id" was logged for the room the body is in (exit_targets()).
var _said_no_room: bool = false

# A rebuild asks, for every word of every item and object still wanted, which carried things and
# which of the room's objects answer to it, and each look it thinks of is asked again of the
# capture's resolvers; reading every name afresh for each question cost 70 ms at 40 carried items
# and 145 at 60 (archive: review-2026-09-30 (git tag docs-archive-2026-10-21), P5). So the names are read once, when the carried things
# or the room's objects change, into these.
## The carried and worn things by the words they answer to: word to {key: item}, as carried_keys()
## gives it; rebuilt when needed after the carried things change.
var _carried_index: Dictionary[String, Dictionary] = {}
var _carried_indexed: bool = false
## The words each object's text answers to, by that text, and every word any object answers to.
var _object_words: Dictionary[String, Dictionary] = {}
var _room_words: Dictionary[String, bool] = {}
var _objects_indexed: bool = false
## What subject_of() cuts out of a line: anything in brackets.
static var _bracket: RegEx = RegEx.create_from_string("\\([^)]*\\)")

## A collector built without the session's classifier (a test's, a probe's) takes the bare one, as the windows do: the
## keyword guess never meets a null classifier (FIX.815).
func _init(sorter: ItemClassifier = null) -> void:
	classifier = sorter if sorter != null else SessionReaders.bare_classifier()
	name = "Collector"
	add_child(exits)
	add_child(items)

## Wires the collector to the room's people, the mob database and the link's packages (listen()).
func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func listen(room_chars: RoomChars, mob_db: MobDatabase, link: Object = null) -> void:
	chars = room_chars
	mobs = mob_db
	# Anything that changes who is in the room starts the quiet over again.
	chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: stir())
	chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: stir())
	chars.occupant_updated.connect(func(_id: int, _mob: Dictionary, _fields: PackedStringArray) -> void: _stale = true)
	chars.occupants_reset.connect(stir)
	mobs.use_capture(capture)
	capture.add_resolver(resolve_exit)
	capture.add_resolver(resolve_object)
	capture.add_resolver(resolve_item)
	capture.replied.connect(on_replied)
	capture.given_up.connect(on_given_up)
	capture.command_noted.connect(func(_line: String) -> void:
		if not _asking:
			_player_ms = now_ms())
	if link != null:
		var router: PackageRouter = PackageRouter.of(link)
		router.on_each(ExamineCapture.NAMED_BY, capture.line_named)
		router.on_each([Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS, Protocol.MMAPPER_ROOM_CONTENTS,
			Protocol.MMAPPER_CHAR_EQUIPMENT, Protocol.MMAPPER_CHAR_INVENTORY], on_package)
		router.on_session_state(on_session_state)
		router.on_link_state(func(state: String) -> void:
			if state == "disconnected":
				forget())

## Reads the two stores; `persist` false keeps what is learnt for the run only, as a test run does.
func load_stores(persist: bool) -> void:
	exits.persist = persist
	items.persist = persist
	exits.load_file()
	items.load_file()

func stir() -> void:
	_quiet_since_ms = now_ms()
	_stale = true

func now_ms() -> int:
	return int(clock.call())

# -- Mode and switches (the one owner) ------------------------------------------------------

## Whether any look may go out at all by the player's choice: any mode but disabled.
func active() -> bool:
	return allowed and mode != DISABLED

## The pill's and the menu's click: an active mode gives Disabled, Disabled the last mode.
func toggle() -> void:
	if not allowed:
		if ask_consent.is_valid():
			ask_consent.call()
		return
	set_mode(DISABLED if active() else last_mode)

func set_allowed(on: bool) -> void:
	if on == allowed:
		return
	allowed = on
	stir()
	queue.clear()
	update_status()

## Sets the mode; `announce` says so in the transcript (ctx.ui.collecting_changed()).
func set_mode(chosen: String, announce: bool = true) -> void:
	if not chosen in MODES or chosen == mode:
		return
	mode = chosen
	if chosen != DISABLED:
		last_mode = chosen
	_fight_seen_ms = -1
	stir()
	queue.clear()
	update_status()
	mode_changed.emit(mode)
	if announce and ctx != null:
		ctx.ui.collecting_changed(mode)

## Switches one kind (KINDS) on or off.
func set_kind(kind: String, on: bool) -> void:
	if not kind in KINDS or kinds[kind] == on:
		return
	kinds[kind] = on
	stir()
	queue.clear()
	update_status()
	mode_changed.emit(mode)

func kind_on(kind: String) -> bool:
	return bool(kinds.get(kind, false))

## What the explorer keeps: {mode, last, kinds}.
func settings() -> Dictionary:
	return {"mode": mode, "last": last_mode, "kinds": kinds.duplicate()}

## Takes back what settings() gave, quietly; anything unknown keeps its default. A settings file from before
## FEAT.462, whose "collect" was on or off, reads as Careful or Disabled.
func restore(saved: Variant) -> void:
	if saved is bool:
		mode = CAREFUL if saved else DISABLED
	elif saved is Dictionary:
		var given: Dictionary = saved
		var chosen: String = str(given.get("mode", CAREFUL))
		mode = chosen if chosen in MODES else CAREFUL
		var last: String = str(given.get("last", CAREFUL))
		last_mode = last if last in MODES and last != DISABLED else CAREFUL
		var switches: Variant = given.get("kinds")
		if switches is Dictionary:
			for kind: String in KINDS:
				if (switches as Dictionary).get(kind) is bool:
					kinds[kind] = bool((switches as Dictionary)[kind])
	if mode != DISABLED:
		last_mode = mode
	_fight_seen_ms = -1
	queue.clear()
	stir()
	update_status()

## Whether Careful is shunned now: a fight goes on or was seen less than SHUN_SECONDS ago.
func shunned() -> bool:
	return shun_left_ms() > 0

## How long Careful stays shunned, in milliseconds; 0 when it is not.
func shun_left_ms() -> int:
	if mode != CAREFUL or _fight_seen_ms < 0:
		return 0
	return maxi(0, SHUN_SECONDS * 1000 - (now_ms() - _fight_seen_ms))

## Careful's watch, each frame: any sign of a fight (re)starts the shunning, and it ends by itself.
func watch_fight() -> void:
	if mode != CAREFUL:
		return
	if fighting():
		if _fight_seen_ms < 0:
			note("shunned: a fight")
		_fight_seen_ms = now_ms()
	elif _fight_seen_ms >= 0 and shun_left_ms() == 0:
		_fight_seen_ms = -1
		note("no fight for %d s: resumed" % SHUN_SECONDS)

## The pill's words: Developer, Careful, Shunned m:ss, Disabled.
func pill_text() -> String:
	if not allowed:
		return "off, needs your consent"
	if shunned():
		var seconds: int = ceili(shun_left_ms() / 1000.0)
		return "Shunned %d:%02d" % [seconds / 60, seconds % 60]
	return MODE_NAMES[mode]

## The link went away: nothing observed outlives it.
func forget() -> void:
	room = ""
	room_exits.clear()
	door_exits.clear()
	objects.clear()
	objects_changed()
	objects_seen = true
	_equipment.clear()
	_inventory.clear()
	carried.clear()
	carried_changed()
	_blocked.clear()
	queue.clear()
	capture.abort()
	update_status()

# -- When to speak --------------------------------------------------------------------------

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"collector")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	if not active():
		return
	watch_fight()
	var why: String = blocked()
	if why != _paused:
		_paused = why
		note("paused: " + why if not why.is_empty() else "free to ask")
		update_status()
	if not why.is_empty():
		if not queue.is_empty():
			queue.clear()
			update_status()
		_stale = true
		return
	if _stale:
		rebuild()
	if queue.is_empty() or not ready_to_speak():
		return
	ask(queue[0])

## Why nothing may be asked at all now, or "" when something may: the queue is emptied meanwhile.
func blocked() -> String:
	if ctx == null or chars == null or mobs == null:
		return "unwired"
	if not ctx.sink().driving():
		return "not driving"
	if not ctx.session.remote_echo():
		return "echo off"
	# A look sent into MUME's pager is read by the pager ("Type help for help on the text viewer.").
	if capture != null and capture.pager_open:
		return "pager open"
	var vitals: CharVitals = ctx.session.vitals
	if vitals != null and vitals.position() == "sleeping":
		return "asleep"
	if fighting():
		return "fighting"
	if enemy_near():
		return "enemy player here"
	if shunned():
		return "shunned"
	return ""

func quiet_reader() -> QuietRead:
	var reader: QuietRead = ctx.session.quiet
	return reader if reader != null and reader.quiet >= 1 else null

func ready_to_speak() -> bool:
	var now: int = now_ms()
	if now - _last_sent_ms < interval_ms or now - _quiet_since_ms < settle_ms or now - _player_ms < player_quiet_ms:
		return false
	# A look between the steps of a trade MMapper runs for us would stop it.
	if ctx.ui.trade_running():
		return false
	# Nor while the player is in the middle of typing a command (FIX.43).
	if ctx.ui.command_pending():
		return false
	var reader: QuietRead = quiet_reader()
	if reader != null and (not reader.playing or not reader.allowed() or reader.reading() or not reader.queue.is_empty()
			or not reader.settled() or not reader.gate_open()):
		return false
	return capture.idle()

## Whether a player of the other side stands in the room: MUME's rules allow no automatic command then, fight or none.
func enemy_near() -> bool:
	return chars != null and chars.occupants.values().any(func(mob: Dictionary) -> bool:
		return RoomChars.is_player(mob) and RoomChars.kind(mob) == RoomChars.TYPE_ENEMY)

## Whether anyone in the room is in a fight, the character included.
func fighting() -> bool:
	if chars != null:
		for mob: Dictionary in chars.occupants.values():
			if RoomChars.fights_you(mob) or RoomChars.in_combat(mob):
				return true
	var vitals: CharVitals = ctx.session.vitals if ctx != null else null
	return vitals != null and vitals.engaged()

func ask(target: Dictionary) -> void:
	var id: String = target_id(target)
	_last_sent_ms = now_ms()
	_stale = true
	if str(target["kind"]) in ["object", "item"]:
		var used: PackedStringArray = _used_words.get(id, PackedStringArray())
		used.append(str(target["word"]))
		_used_words[id] = used
	else:
		_tried[id] = true
	if target.has("occupant"):
		_examined_ids[int(target["occupant"])] = true
	var command: String = str(target["command"])
	if send_look(target, command):
		sent += 1
		last_command = command
		note("asked: %s (%s %s)" % [command, target["kind"], target["key"]])
		asked.emit(target, command, describe(target))
	else:
		note("not sent: " + command)

func send_look(target: Dictionary, command: String) -> bool:
	var reader: QuietRead = quiet_reader()
	if reader != null:
		return ctx.sink().auto_refusal().is_empty() and reader.ask(command, on_quiet_look.bind(target, command),
			AutoCommands.SOURCE_COLLECTOR, describe(target)) != QuietRead.Way.NONE
	_asking = true
	var went: bool = ctx.commands.send_auto(command, AutoCommands.SOURCE_COLLECTOR, describe(target), true)
	_asking = false
	return went

func on_quiet_look(reply: Dictionary, target: Dictionary, command: String) -> void:
	match str(reply.get("status", "")):
		"done":
			capture.answer(target, command, "\n".join(PackedStringArray(TypedRead.arr_of(reply.get("lines", [])))))
		"refused", "stopped":
			untry(target)
			_stale = true
		_:
			on_given_up(target, command, str(reply.get("reason", "")))

func untry(target: Dictionary) -> void:
	var id: String = target_id(target)
	_tried.erase(id)
	if target.has("occupant"):
		_examined_ids.erase(int(target["occupant"]))
	var used: PackedStringArray = _used_words.get(id, PackedStringArray())
	var at: int = used.find(str(target.get("word", "")))
	if at >= 0:
		used.remove_at(at)
		_used_words[id] = used

# -- The queue ------------------------------------------------------------------------------

## The queue again from what is known: the room's creatures, exits and objects, and the carried
## items once nothing of the room is left; each kind only while its switch is on.
func rebuild() -> void:
	_stale = false
	queue.clear()
	if chars != null and mobs != null and kind_on("mobs"):
		queue.append_array(mob_targets())
	queue.append_array(exit_targets())
	if kind_on("items_objects"):
		queue.append_array(object_targets())
		if queue.is_empty():
			queue.append_array(item_targets())
	update_status()

## The commands in the queue, in order.
func commands() -> PackedStringArray:
	var result := PackedStringArray()
	for target: Dictionary in queue:
		result.append(str(target["command"]))
	return result

## What a look does, in a few words, for its line in the Log (FIX.213): "looking north", "examining the hardened
## ranger", "examining a wooden chest"; the word sent where no name is known.
static func describe(target: Dictionary) -> String:
	if str(target.get("kind", "")) == "exit":
		return "looking " + str(target.get("direction", target.get("word", "")))
	var label: String = str(target.get("label", "")).strip_edges()
	if label.is_empty():
		return "examining " + str(target.get("word", target.get("command", "")))
	if str(target.get("kind", "")) == "mob":
		var lowered: String = label.to_lower()
		for article: String in ["a ", "an ", "the ", "some "]:
			if lowered.begins_with(article):
				return "examining the " + label.substr(article.length())
		# A proper name ("Clint", "Melrandir") stands alone; a common one takes "the".
		if label.left(1) == label.left(1).to_upper():
			return "examining " + label
		return "examining the " + label
	return "examining " + label

static func target_id(target: Dictionary) -> String:
	return "%s|%s" % [target.get("kind", ""), target.get("key", "")]

## Whether the capture reads `command` as a look at this very target, so that the reply cannot be
## filed under anything else.
func means(command: String, kind: String, key: String) -> Dictionary:
	var target: Dictionary = capture.resolve(command)
	if str(target.get("kind", "")) != kind or str(target.get("key", "")) != key:
		return {}
	target["command"] = command
	return target

func wanted(id: String) -> bool:
	return not _tried.has(id) and not _blocked.has(id)

# -- Mobs -----------------------------------------------------------------------------------

func mob_look_due(key: String) -> bool:
	return not mobs.entry(key).has("description") and not mobs.looked_recently(key)

func mob_targets() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var listed: Dictionary[String, bool] = {}
	for id: int in chars.occupants:
		var mob: Dictionary = chars.occupants[id]
		if RoomChars.is_player(mob):
			continue
		var key: String = MobDatabase.key_of(str(mob.get("name", "")))
		if key.is_empty():
			continue
		key = mobs.filed_under(key)
		if listed.has(key) or _examined_ids.has(id) or not wanted("mob|" + key) or not mob_look_due(key):
			continue
		# A creature whose look cannot be named is left for later, not counted as tried.
		var target: Dictionary = means(command_for(chars, id), "mob", key)
		if target.is_empty():
			continue
		target["occupant"] = id
		target["label"] = str(mob.get("name", ""))
		listed[key] = true
		found.append(target)
	return found

## The look that means this creature and no other: what a kill would be aimed at, "examine 2.uruk"
## for the second uruk in the room. RoomChars.target_for counts it, as MobDatabase.match_occupant
## does in reading the reply, so the two cannot disagree about which creature was looked at.
static func command_for(room_chars: RoomChars, id: int) -> String:
	var word: String = room_chars.target_for(id)
	return "" if word.is_empty() else "examine " + word

# -- Exits ----------------------------------------------------------------------------------

func exit_targets() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if room.is_empty():
		# Exits are filed by MUME's room id; a Room.Info without one (dark, fog, or a client setting) leaves none
		# to ask, which was silent before (the ThinkPad's 2026-10-01 evening filed no exit).
		if not room_exits.is_empty() and not _said_no_room:
			_said_no_room = true
			note("exits not asked: Room.Info gave no room id")
		return found
	_said_no_room = false
	for direction: String in DIRECTION_ORDER:
		if not room_exits.has(direction) or hidden_exits.has(direction) or exits.known(room, direction):
			continue
		# Doors and the other exits are switched apart (FEAT.462).
		if not kind_on("doors" if door_exits.has(direction) else "exits"):
			continue
		var key: String = "%s/%s" % [room, direction]
		if not wanted("exit|" + key):
			continue
		var target: Dictionary = means("look " + direction, "exit", key)
		if not target.is_empty():
			found.append(target)
	return found

## The capture's resolver for `look <direction>` along an exit Room.Info listed.
func resolve_exit(command: String) -> Dictionary:
	var direction: String = ExamineCapture.direction_looked(command)
	if direction.is_empty() or room.is_empty() or not room_exits.has(direction):
		return {}
	return {"kind": "exit", "key": "%s/%s" % [room, direction], "room": room, "direction": direction,
		"door": room_exits[direction], "word": direction}

# -- Objects in the room --------------------------------------------------------------------

func object_targets() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not objects_seen:
		return found
	var listed: Dictionary[String, bool] = {}
	for object: Dictionary in objects:
		var key: String = ItemDatabase.object_key(str(object["line"]))
		var id: String = "object|" + key
		if ThingWords.of_somebody(key) or key.is_empty() or listed.has(key) or items.known(key) or not wanted(id):
			continue
		listed[key] = true
		var left: PackedStringArray = words_left(id, object_words(object))
		if left.is_empty():
			# Every word tried, and none was seen: not asked again this session.
			_tried[id] = true
			continue
		for word: String in left:
			# A word a creature or a carried thing answers to could be taken for that instead.
			if mob_answers(word) or carried_answers(word):
				continue
			var target: Dictionary = means("examine " + ItemClassifier.target(word, object_place(object, word)), "object", key)
			if not target.is_empty():
				var named: Variant = object.get("name")
				target["label"] = str(named) if named is String and not (named as String).is_empty() else subject_of(str(object["line"]))
				found.append(target)
				break
	return found

## The words of `words` not yet sent for this target.
func words_left(id: String, words: PackedStringArray) -> PackedStringArray:
	var used: PackedStringArray = _used_words.get(id, PackedStringArray())
	var left := PackedStringArray()
	for word: String in words:
		if not word in used:
			left.append(word)
	return left

## The words to try for an object, best first, at most NOUNS_PER_LINE: MMapper's own keyword for a
## container, the head noun of the part of the line that names the object ("statue" for "The statue
## of a giant rat stands here."), then that part's other words from the last.
func object_words(object: Dictionary) -> PackedStringArray:
	var words := PackedStringArray()
	var keyword: Variant = object.get("keyword")
	if keyword is String and not (keyword as String).is_empty():
		words.append((keyword as String).to_lower())
	var subject: String = subject_of(object_text(object))
	var noun: String = classifier.noun(subject)
	if not noun.is_empty() and not noun in words and not noun in STOP_WORDS:
		words.append(noun)
	var phrase: PackedStringArray = CreatureCatalogue.split_words(classifier.normalise(subject))
	for i: int in range(phrase.size() - 1, -1, -1):
		var word: String = phrase[i]
		if word.length() > 1 and not word in words and not word in STOP_WORDS:
			words.append(word)
	return words.slice(0, NOUNS_PER_LINE)

## What names an object: the text of MUME's <object> element when MMapper gave one, or its line.
static func object_text(object: Dictionary) -> String:
	var given: Variant = object.get("name")
	return (given as String) if given is String and not (given as String).is_empty() else str(object.get("line", ""))

## The part of a room line that names the object, lower case: the line without its folded count,
## anything in brackets or a leading "There is", cut before its first verb.
static func subject_of(line: String) -> String:
	var text: String = ItemDatabase.unfolded(line).to_lower()
	text = _bracket.sub(text, " ", true)
	var words: PackedStringArray = CreatureCatalogue.split_words(text)
	# "There are two stones here.": the verb has been, and a word in -s before "here" is a noun.
	var verb_said: bool = words.size() > 2 and words[0] == "there" and words[1] in ["is", "are"]
	if verb_said:
		words = words.slice(2)
	var cut: int = words.size()
	for i: int in range(1, words.size()):
		if words[i] in VERBS:
			cut = i
			break
	# A verb of its own before "here" -- "A small fountain gurgles here." -- ends the name too, as
	# long as something is left of the name without it.
	if not verb_said and cut < words.size() and words[cut] == "here" and cut >= 2 and words[cut - 1].ends_with("s") \
			and not words[cut - 1].ends_with("ss") and has_name_word(words.slice(0, cut - 1)):
		cut -= 1
	return " ".join(words.slice(0, cut))

static func has_name_word(words: PackedStringArray) -> bool:
	for word: String in words:
		if not word in STOP_WORDS:
			return true
	return false

## Every word an object may answer to, as far as its line tells.
func object_answers(object: Dictionary, word: String) -> bool:
	var keyword: Variant = object.get("keyword")
	if keyword is String and (keyword as String).to_lower() == word:
		return true
	return text_words(object_text(object)).has(word)

## The words of the part of an object's text that names it, with the pieces of the hyphenated ones:
## read once per text while the room's objects stay the same.
func text_words(text: String) -> Dictionary:
	var known: Variant = _object_words.get(text)
	if known != null:
		return known
	var words: Dictionary[String, bool] = {}
	var subject: String = subject_of(text)
	for word: String in CreatureCatalogue.split_words(subject):
		words[word] = true
	for word: String in CreatureCatalogue.split_words(subject.replace("-", " ")):
		words[word] = true
	_object_words[text] = words
	return words

## The room's objects changed: what their names answer to is read again when next asked.
func objects_changed() -> void:
	_objects_indexed = false
	_object_words.clear()
	_room_words.clear()

## Where this object stands among the room's objects answering to `word`, counted as MUME counts
## `2.chest`, a folded line taking as many places as it counts.
func object_place(object: Dictionary, word: String) -> int:
	var place: int = 1
	for other: Dictionary in objects:
		if int(other["index"]) >= int(object["index"]):
			break
		if object_answers(other, word):
			place += maxi(1, int(other.get("count", 1)))
	return place

## The object `index.word` means, counted the same way; empty when there are not that many.
func nth_object(word: String, index: int) -> Dictionary:
	var remaining: int = index
	for object: Dictionary in objects:
		if object_answers(object, word):
			remaining -= maxi(1, int(object.get("count", 1)))
			if remaining <= 0:
				return object
	return {}

func mob_answers(word: String) -> bool:
	return chars != null and chars.nth_answering(word, 1) >= 0

## The capture's resolver for a look at an object lying here. A word a creature answers to is the
## creature's, and one a carried thing answers to could be either, so neither is taken.
func resolve_object(command: String) -> Dictionary:
	var target: Dictionary = ExamineCapture.examine_target(command)
	if target.is_empty() or not objects_seen:
		return {}
	var word: String = str(target["word"])
	if mob_answers(word) or carried_answers(word):
		return {}
	var object: Dictionary = nth_object(word, int(target["index"]))
	if object.is_empty():
		return {}
	var line: String = str(object["line"])
	return {"kind": "object", "key": ItemDatabase.object_key(line), "line": line, "room": room, "word": word}

# -- Carried and worn items -----------------------------------------------------------------

func item_targets() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var listed: Dictionary[String, bool] = {}
	for item: Dictionary in carried:
		var key: String = ItemDatabase.item_key(str(item["name"]))
		var id: String = "item|" + key
		if key.is_empty() or listed.has(key) or items.known(key) or not wanted(id):
			continue
		listed[key] = true
		var left: PackedStringArray = words_left(id, item_words(item))
		if left.is_empty():
			_tried[id] = true
			continue
		for word: String in left:
			if mob_answers(word) or room_answers(word) or carried_keys(word).size() != 1:
				continue
			var target: Dictionary = means("examine " + word, "item", key)
			if not target.is_empty():
				target["label"] = str(item["name"])
				found.append(target)
				break
	return found

## The words to try for an item: the word the inventory window names it by, then the name's other
## words from the last, at most NOUNS_PER_LINE.
func item_words(item: Dictionary) -> PackedStringArray:
	var item_name: String = str(item["name"])
	var words := PackedStringArray()
	var keyword: String = classifier.keyword(item_name, int(item.get("count", 1)))
	if not keyword.is_empty() and not keyword in STOP_WORDS:
		words.append(keyword)
	var phrase: PackedStringArray = CreatureCatalogue.split_words(classifier.head_phrase(item_name))
	for i: int in range(phrase.size() - 1, -1, -1):
		var word: String = phrase[i]
		if word.length() > 1 and not word in words and not word in STOP_WORDS:
			words.append(word)
	return words.slice(0, NOUNS_PER_LINE)

func carried_answers(word: String) -> bool:
	return not carried_keys(word).is_empty()

## The keys of the carried and worn things answering to `word`, in the order they are carried, each
## with the last thing of that key.
func carried_keys(word: String) -> Dictionary[String, Dictionary]:
	if not _carried_indexed:
		index_carried()
	var keys: Variant = _carried_index.get(word)
	var result: Dictionary[String, Dictionary] = {}
	if keys != null:
		result.assign(keys)
	return result

## Reads every carried and worn name once: word to the keys answering to it, as the classifier's
## answers() reads a name.
func index_carried() -> void:
	_carried_index.clear()
	for item: Dictionary in carried:
		var item_name: String = str(item["name"])
		var key: String = ItemDatabase.item_key(item_name)
		for word: String in classifier.answer_words(item_name):
			var keys: Variant = _carried_index.get(word)
			if keys == null:
				var fresh: Dictionary[String, Dictionary] = {}
				_carried_index[word] = fresh
				keys = fresh
			(keys as Dictionary)[key] = item
	_carried_indexed = true

## The carried or worn things changed: their names are read again when next asked.
func carried_changed() -> void:
	_carried_indexed = false
	_carried_index.clear()

func room_answers(word: String) -> bool:
	if not objects_seen:
		return false
	if not _objects_indexed:
		for object: Dictionary in objects:
			var keyword: Variant = object.get("keyword")
			if keyword is String:
				_room_words[(keyword as String).to_lower()] = true
			_room_words.merge(text_words(object_text(object)))
		_objects_indexed = true
	return _room_words.has(word)

## The capture's resolver for a look at something the character carries or wears: only where the
## word means one kind of thing and nothing in the room answers to it.
func resolve_item(command: String) -> Dictionary:
	var target: Dictionary = ExamineCapture.examine_target(command)
	if target.is_empty():
		return {}
	var word: String = str(target["word"])
	if mob_answers(word) or room_answers(word):
		return {}
	var keys: Dictionary[String, Dictionary] = carried_keys(word)
	if keys.size() != 1:
		return {}
	var key: String = keys.keys()[0]
	var item: Dictionary = keys[key]
	return {"kind": "item", "key": key, "name": str(item["name"]), "slot": str(item.get("slot", "")), "word": word}

# -- What MUME shows ------------------------------------------------------------------------

func on_package(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var fields: Dictionary = payload
	match package:
		Protocol.ROOM_INFO:
			on_room_info(fields)
		Protocol.ROOM_UPDATE_EXITS:
			on_update_exits(fields)
		Protocol.MMAPPER_ROOM_CONTENTS:
			on_contents(fields)
		Protocol.MMAPPER_CHAR_EQUIPMENT:
			if str(fields.get("owner", "you")) == "you" and not Protocol.cut_short(fields):
				_equipment = listed_items(fields.get("items"))
				update_carried()
		Protocol.MMAPPER_CHAR_INVENTORY:
			if not bool(fields.get("peek", false)) and not Protocol.cut_short(fields):
				_inventory = listed_items(fields.get("items"))
				update_carried()

func on_session_state(payload: Dictionary) -> void: # the session is not up: what MUME showed is dropped
	if not payload.is_empty() and not SessionState.of(payload).up():
		forget()

## MUME's Room.Info: the room the body is in and its exits. A room display breaks into any reply
## being recorded, and another room than before drops the queue and whatever was asked about the
## last one.
func on_room_info(fields: Dictionary) -> void:
	capture.interrupt()
	var key: String = ExitDatabase.room_key(server_id(fields.get("id")))
	room_exits.clear()
	hidden_exits.clear()
	door_exits.clear()
	var listed: Variant = fields.get("exits")
	if listed is Dictionary:
		for given: Variant in listed:
			note_exit(str(given), (listed as Dictionary)[given])
	if key != room:
		room = key
		queue.clear()
		objects.clear()
		objects_changed()
		objects_seen = true
		_blocked.clear()
		_examined_ids.clear()
		var here: String = room
		capture.drop_unless(func(target: Dictionary) -> bool:
			return not target.has("room") or str(target["room"]) == here)
	stir()

## Room.UpdateExits: exits that changed, `false` for one that has gone.
func on_update_exits(fields: Dictionary) -> void:
	for given: Variant in fields:
		var direction: String = str(ExamineCapture.DIRECTIONS.get(str(given).to_lower(), ""))
		if direction.is_empty():
			continue
		if fields[given] is Dictionary:
			note_exit(direction, fields[given])
		else:
			room_exits.erase(direction)
			door_exits.erase(direction)
			hidden_exits.erase(direction)
	_stale = true

func note_exit(given: String, exit: Variant) -> void:
	var direction: String = str(ExamineCapture.DIRECTIONS.get(given.to_lower(), ""))
	if direction.is_empty() or not exit is Dictionary:
		return
	var door: Variant = (exit as Dictionary).get("name")
	room_exits[direction] = str(door) if door is String else ""
	door_exits.erase(direction)
	if not room_exits[direction].is_empty():
		door_exits[direction] = true
	var flags: Variant = (exit as Dictionary).get("flags", [])
	if flags is Array:
		for flag: Variant in flags:
			match str(flag).to_lower():
				"hidden": hidden_exits[direction] = true
				"door": door_exits[direction] = true

## MMapper.Room.Contents: the room's objects. Only this room's are taken.
func on_contents(fields: Dictionary) -> void:
	var key: String = ExitDatabase.room_key(MumeLink.server_id(fields))
	if not key.is_empty() and not room.is_empty() and key != room:
		return
	objects.clear()
	objects_seen = bool(fields.get("seen", true))
	var listed: Variant = fields.get("objects", [])
	if listed is Array:
		for given: Variant in listed:
			if not given is Dictionary:
				continue
			var entry: Dictionary = given
			var object: Dictionary = {"index": int(entry.get("index", objects.size())), "line": str(entry.get("line", "")),
				"name": entry.get("name"), "count": int(entry.get("count", 1)), "keyword": entry.get("keyword")}
			if not str(object["line"]).is_empty():
				objects.append(object)
				items.saw_object(str(object["line"]), room)
	objects_changed()
	stir()

## MUME's room id as a package gives it, a number or its digits; -1 for none.
static func server_id(raw: Variant) -> int:
	return MumeLink.id_number(raw)

static func listed_items(given: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if given is Array:
		for entry: Variant in given:
			if entry is Dictionary and not str((entry as Dictionary).get("name", "")).is_empty():
				result.append({"name": str(entry["name"]), "count": int((entry as Dictionary).get("count", 1)),
					"slot": str((entry as Dictionary).get("slot", "")) if (entry as Dictionary).get("slot") is String else ""})
	return result

func update_carried() -> void:
	carried = _equipment.duplicate()
	carried.append_array(_inventory)
	carried_changed()
	_stale = true

# -- Replies --------------------------------------------------------------------------------

## A reply to a look, the collector's own or a typed one: filed in the store of its kind when it
## describes the thing. A look in the dark is not counted; "You do not see that here." leaves the
## object's next word to be tried.
func on_replied(target: Dictionary, command: String, text: String) -> void:
	var kind: String = str(target.get("kind", ""))
	var id: String = target_id(target)
	var said: String = ExamineCapture.reply_kind(text)
	note("reply to %s: %s, %d characters" % [command, said if not said.is_empty() else kind, text.length()])
	_stale = true
	if said == "dark":
		untry(target)
		_blocked[id] = true
		return
	if said == "absent":
		return
	match kind:
		"mob":
			mobs.note_looked(str(target["key"]))
			filed["mob"] += 1
		"exit":
			exits.record(str(target["room"]), str(target["direction"]), text, command, str(target.get("door", "")), said)
			if said != "closed":
				filed["exit"] += 1
		"object":
			if not said.is_empty():
				return
			items.record_object(str(target["line"]), str(target.get("room", "")), str(target["word"]), command, text)
			filed["object"] += 1
		"item":
			if not said.is_empty():
				return
			items.record_item(str(target["name"]), str(target.get("slot", "")), str(target["word"]), command, text)
			filed["item"] += 1

## A look that got no reply to file: tried for the session all the same. A look along an exit that
## MUME answered with its prompt alone is an answer: MUME has nothing to show that way, and that is
## filed so the exit is not asked again (30 of 34 looks in the live test of 2026-10-03, FIX.27).
func on_given_up(target: Dictionary, command: String, why: String) -> void:
	_tried[target_id(target)] = true
	_stale = true
	if str(target.get("kind", "")) == "mob":
		mobs.note_looked(str(target["key"]))
	if why == "empty" and str(target.get("kind", "")) == "exit":
		note("reply to %s: nothing to see" % command)
		exits.record(str(target["room"]), str(target["direction"]), "", command, str(target.get("door", "")), "nothing")
		filed["exit"] += 1
		return
	note("no reply: %s (%s)" % [command, why])

# -- Shown and typed ------------------------------------------------------------------------

## The line shown in the console's header: "collecting: 4 waiting", "collecting: paused (fighting)" while
## blocked() holds it (an empty queue looked the same, and hid a whole evening of nothing asked), or
## "collecting: off".
func status_text() -> String:
	if not allowed:
		return "collecting: off (needs your consent)"
	if not active():
		return "collecting: off"
	if not _paused.is_empty():
		return "collecting: paused (%s)" % _paused
	return "collecting: %d waiting" % queue.size()

## One line in the play log (user://logs/play.log, IoQueue.log_line(): batched, off the main thread; printed where no
## writer is installed) for each thing the collector decides: a pause and its reason, a look sent, a reply filed or
## given up. The next live session then says what it did and why. It was a print(), which wrote godot.log on the main
## thread at every look and reply (TODO P.18).
func note(what: String) -> void:
	IoQueue.log_line("collector: " + what)

func update_status() -> void:
	var text: String = status_text()
	if text != _status:
		_status = text
		status_changed.emit(text)

## Runs a `collect [on|off|disabled|developer|careful|status]` line (#collect, CommandRunner) and says what came of
## it: on is the last mode, off Disabled.
func command(text: String) -> String:
	var words: PackedStringArray = text.strip_edges().to_lower().split(" ", false)
	var word: String = words[1] if words.size() > 1 else "status"
	match word:
		"on": set_mode(last_mode, false)
		"off": set_mode(DISABLED, false)
		_:
			if word in MODES:
				set_mode(word, false)
	return report()

func report() -> String:
	var state: String = "on (%s), %d waiting" % [pill_text(), queue.size()] if active() else "off"
	if not allowed:
		state = "off until you share what you discover (Settings, Profiles & Data, Data collection program)"
	return "Collecting is %s: %d looks sent this session; filed %d exits, %d objects, %d items, %d mobs." % [
		state, sent, filed["exit"], filed["object"], filed["item"], filed["mob"]]
