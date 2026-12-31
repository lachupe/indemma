# tier: fast
extends "res://tests/test_support.gd"

# Checks the collector (src/runtime/features/collector.gd, docs/current/session-and-protocol.md, "The collector"): what it asks in a room with
# exits, objects and a creature, and in what order; that what is known is skipped; that a fight,
# echo off, sleep and a room change stop it and empty its queue; where the replies are filed and
# under which keys; the next word after "You do not see that here."; a look in the dark; the
# shared capture's prompt counting and twiddlers; a guessed word a creature answers to; carried
# items last; a typed look filed as the collector's would be; the stores' files; `collect` and
# the default; the modes, Careful's shunning after a fight, the per-kind switches, the pill and what is kept
# (FEAT.462); the word index of the carried things and the room's objects following them.
#
#   ./run.sh --headless --script tests/collector_smoke.gd
#
# Synthetic: no map, no MMapper, no MUME. The explorer is a stand-in that records what would have
# been sent, the link one that only carries packages, and every store is kept out of the tree.

## A link that says it is attached and drives when told to; kept out of the tree, it opens no socket.
class FakeApp extends Node:
	var link := OfflineLink.new()
	var remote_echo: bool = true
	var vitals: CharVitals = null
	var capture: ExamineCapture
	var sent: Array[String] = []
	var announced: Array[String] = []
	func send_to_mume(text: String) -> bool:
		sent.append(text)
		if remote_echo:
			capture.command_sent(text)
		return true
	func collecting_changed(mode: String) -> void:
		announced.append(mode)

const CHEST: String = "A wooden chest stands in the corner."
const STATUE: String = "The statue of a giant rat stands here."
const TORCH: String = "A large torch lies here among the dust."

var failed: bool = false
var app: FakeApp
var collector: Collector
var chars: RoomChars
var db: MobDatabase
var files: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func scratch(stem: String) -> String:
	var file: String = "user://collector-test-%s-%d.json" % [stem, OS.get_process_id()]
	files.append(file)
	return file

## MUME's reply to the last command, and the prompt that closes it.
func answer(text: String) -> void:
	collector.capture.output_received(text + "\r\n", "mud", false)
	collector.capture.output_received("* HP:Fine> ", "mud", true)

func tick() -> void:
	collector._process(0.0)

func package(name: String, payload: Variant) -> void:
	app.link.package_received.emit(name, payload)

func object(index: int, line: String, keyword: Variant = null) -> Dictionary:
	return {"index": index, "line": line, "name": null, "count": 1, "container": keyword != null, "keyword": keyword,
		"target": keyword, "state": {}}

func run() -> void:
	chars = RoomChars.new()
	db = MobDatabase.new()
	db.persist = false
	db.path = scratch("mobs")
	db.local_path = scratch("mobs-own")
	db.listen(chars)
	app = FakeApp.new()
	collector = Collector.new(SessionReaders.new().classifier())
	check(collector.mode == Collector.DISABLED and not collector.active(), "Nothing is examined until the player chooses it")
	collector.set_kinds({"items": true, "mobs": true, "objects": true})
	check(collector.mode == Collector.CAREFUL and collector.active(), "a kind chosen: Careful")
	# Today's behaviour, which the checks below hold, is Developer's; Careful's own are mode_checks().
	collector.set_mode(Collector.DEVELOPER, false)
	collector.exits.persist = false
	collector.items.persist = false
	# No shipped base here: the stores' own files are all they have (FEAT.417).
	collector.exits.path = ""
	collector.items.path = ""
	collector.exits.local_path = scratch("exits")
	collector.items.local_path = scratch("items")
	# What the explorer does in setup_link(): the typed contexts, over the stand-in's members.
	var contexts := Contexts.new()
	contexts.session.link = app.link
	contexts.session._remote_echo = func() -> bool: return app.remote_echo
	contexts.commands._send_to_mume = func(text: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.commands._send_auto = func(text: String, _source: String, _said: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.ui._collecting_changed = app.collecting_changed
	collector.bind_contexts(contexts)
	collector.settle_ms = 0
	collector.interval_ms = 0
	collector.player_quiet_ms = 0
	collector.listen(chars, db, app.link)
	app.capture = collector.capture
	check(db.capture == collector.capture, "The mob database's looks go through the collector's capture")

	room_checks()
	known_checks()
	stop_checks()
	capture_checks()
	aside_checks()
	collision_checks()
	private_words_checks()
	typed_checks()
	file_checks()
	mistaken_checks()
	toggle_checks()
	mode_checks()
	index_checks()
	week_checks()

	collector.free()
	app.link.free()
	app.free()
	db.free()
	chars.free()
	for file: String in files:
		for leftover: String in [file, file + ".tmp"]:
			if FileAccess.file_exists(leftover):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(leftover))
	print("PASS: the collector asks each unknown exit, object, carried item and creature once, in order, only when it may, and files the replies" if not failed else "FAIL: collector")
	end_test(1 if failed else 0)

## A room with a creature, two exits (one a closed door) and objects, one line listed twice.
func room_checks() -> void:
	chars.apply_set([{"id": 1, "name": "a giant rat", "type": "npc"}, {"id": 2, "name": "*Gandalf*", "type": "neutral"}])
	package("Room.Info", {"id": 100, "exits": {"n": {"id": 101}, "e": {"id": 102, "name": "gate", "flags": ["door", "closed"]}}})
	package("MMapper.Room.Contents", {"serverId": 100, "seen": true, "entered": true, "objects": [object(0, CHEST, "chest"),
		object(1, STATUE), object(2, TORCH), object(3, CHEST, "chest")]})
	package("MMapper.Char.Equipment", {"owner": "you", "items": [{"slot": "wielded", "label": "wielded",
		"name": "an engraved broadsword", "count": 1, "condition": null, "flags": [], "text": "<wielded> an engraved broadsword"}]})
	package("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": [{"name": "a sturdy chain mail hauberk",
		"count": 1, "condition": null, "flags": [], "text": "a sturdy chain mail hauberk"}]})
	collector.rebuild()
	var wanted: PackedStringArray = ["examine rat", "examine chest", "examine statue", "examine torch"]
	check(collector.commands() == wanted, "Creatures, then objects, each once, no exit, the player never, the carried things not yet: %s" % str(collector.commands()))
	check(collector.status_text() == "collecting: 4 waiting", "The status line counts them: " + collector.status_text())
	tick()
	check(str(app.sent) == str(["examine rat"]), "The creature is asked first: %s" % str(app.sent))
	tick()
	check(app.sent.size() == 1, "Nothing more goes while a look waits for its reply")
	answer("A big grey rat, its whiskers twitching.\nA giant rat is in an excellent condition.")
	check(str(db.entry("giant rat").get("description", "")) == "A big grey rat, its whiskers twitching.", "The creature's reply is in the mob database")
	tick()
	check(app.sent.back() == "examine chest", "then the first object")
	answer("A sturdy chest of dark oak, bound in iron.")
	tick()
	check(app.sent.back() == "examine statue", "then the statue, by its head noun")
	answer("A rat of white stone, its nose worn.")
	tick()
	check(app.sent.back() == "examine torch", "then the torch")
	answer("You do not see that here.")
	tick()
	check(app.sent.back() == "examine large", "and when MUME does not see the first word, the next: %s" % app.sent.back())
	answer("A large pine torch, soaked in pitch.")

	app.send_to_mume("look north")
	answer("A narrow path winds up the hill.")
	app.send_to_mume("look east")
	answer("The gate is closed.")
	var north: Dictionary = collector.exits.filed_exit("mume:100", "north")
	check(str(north.get("description", "")) == "A narrow path winds up the hill." and str(north.get("with", "")) == "look north",
		"The reply to an exit the player looks along is filed under mume:<server id> and its direction: %s" % str(collector.exits.entries))
	var east: Dictionary = collector.exits.filed_exit("mume:100", "east")
	check(str(east.get("door", "")) == "gate" and str(east.get("closed", "")) == "The gate is closed." and not east.has("description"),
		"A closed door's reply is kept with the door's name and is not taken for the description: %s" % str(east))
	var chest: Dictionary = collector.items.entries.get("line:a wooden chest stands in the corner", {})
	check(str(chest.get("description", "")) == "A sturdy chest of dark oak, bound in iron." and chest.get("keywords") == ["chest"]
		and chest.get("rooms") == ["mume:100"] and str(chest.get("line", "")) == CHEST,
		"The object is filed under its reduced line, with its keyword and room: %s" % str(collector.items.entries.keys()))
	var torch: Dictionary = collector.items.entries.get(ItemDatabase.object_key(TORCH), {})
	check(torch.get("keywords") == ["large"], "The word that answered is kept, the one that did not is not: %s" % str(torch))
	check(ItemDatabase.object_key("[ 3] " + TORCH) == ItemDatabase.object_key(TORCH) and ItemDatabase.object_key(TORCH + " [3]") == ItemDatabase.object_key(TORCH),
		"A folded count is no part of the key")

	# The room is done: the carried things are next, worn first.
	tick()
	check(app.sent.back() == "examine broadsword", "Once the room has nothing left, the worn things: %s" % app.sent.back())
	answer("A long blade engraved with runes.")
	tick()
	check(app.sent.back() == "examine hauberk", "then the carried ones: %s" % app.sent.back())
	answer("Rings of steel, closely linked.")
	var sword: Dictionary = collector.items.entries.get("engraved broadsword", {})
	check(str(sword.get("description", "")) == "A long blade engraved with runes." and sword.get("slots") == ["wielded"]
		and sword.get("names") == ["an engraved broadsword"], "A worn item is filed under its name with its slot: %s" % str(sword))
	var before: int = app.sent.size()
	tick()
	check(app.sent.size() == before and collector.queue.is_empty(), "and then there is nothing left to ask: %s" % str(collector.commands()))
	check(collector.filed["exit"] == 1 and collector.filed["object"] == 3 and collector.filed["item"] == 2 and collector.filed["mob"] == 1,
		"What was filed is counted: %s" % str(collector.filed))

## What the stores know is not asked again, in any room.
func known_checks() -> void:
	collector.exits.entries["mume:200"] = {"north": {"description": "Known already."}}
	collector.items.entries[ItemDatabase.object_key("A stone bench stands here.")] = {"description": "Cold stone."}
	db.record_examined("grey wolf", "examine wolf", "wolf", "A lean grey wolf with yellow eyes, watching you.\nA grey wolf is in an excellent condition.")
	chars.apply_set([{"id": 10, "name": "a grey wolf", "type": "npc"}, {"id": 11, "name": "a brown bear", "type": "npc"}])
	package("Room.Info", {"id": 200, "exits": {"n": {"id": 201}, "s": {"id": 202}}})
	package("MMapper.Room.Contents", {"serverId": 200, "objects": [object(0, "A stone bench stands here."), object(1, CHEST, "chest"),
		object(2, "A small fountain gurgles here.")]})
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine bear", "examine fountain"]),
		"A known creature and object are skipped, and so is what was filed in the last room: %s" % str(collector.commands()))
	var bench: Dictionary = collector.items.entries[ItemDatabase.object_key("A stone bench stands here.")]
	check(bench.get("rooms", []) == ["mume:200"], "A known object seen in a room keeps the room: %s" % str(bench))
	# FIX.43: a creature MUME renames after the look ("Clint the Dwarf" to "Clint") is not looked at again.
	collector.ask(collector.queue[0])
	chars.apply_update({"id": 11, "name": "Bruin"})
	collector.rebuild()
	check(not collector.commands().has("examine bruin") and not collector.commands().has("examine bear"),
		"A creature looked at and then renamed is not asked again in the room: %s" % str(collector.commands()))
	collector.capture.abort("test")

## A fight, echo off, sleep and a room change stop the collector and empty its queue.
func stop_checks() -> void:
	var before: int = app.sent.size()
	chars.apply_update({"id": 11, "fighting": "you"})
	tick()
	check(app.sent.size() == before and collector.queue.is_empty(), "Nothing is asked while someone fights, and the queue is emptied")
	chars.apply_update({"id": 11, "fighting": null})
	collector.rebuild()
	check(not collector.queue.is_empty(), "After the fight the queue is made again")
	app.remote_echo = false
	tick()
	check(app.sent.size() == before and collector.queue.is_empty(), "Nor while MUME has echo off")
	app.remote_echo = true
	app.vitals = CharVitals.new()
	collector.ctx.session.vitals = app.vitals
	app.vitals.vitals["position"] = "sleeping"
	tick()
	check(app.sent.size() == before and collector.queue.is_empty(), "Nor while the character sleeps")
	app.vitals.vitals["position"] = "standing"
	app.vitals.vitals["opponent"] = "a brown bear"
	tick()
	check(app.sent.size() == before, "Nor while the character has an opponent")
	app.vitals.free()
	app.vitals = null
	collector.ctx.session.vitals = null
	app.link.driving = false
	tick()
	check(app.sent.size() == before, "Nor while another client drives")
	app.link.driving = true
	collector.rebuild()
	check(not collector.queue.is_empty(), "Room 200 still has things to ask")
	enter_well_room()
	check(collector.queue.is_empty(), "A room change drops the queue at once")
	chars.apply_set([])
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine well"]), "and the next is the new room's own: %s" % str(collector.commands()))
	# A look in the dark counts for nothing, and is asked again on the next visit.
	tick()
	check(app.sent.back() == "examine well", "The new room's well is asked")
	answer("It is pitch black...")
	check(not collector.items.known(ItemDatabase.object_key(WELL)), "A look in the dark is not filed")
	collector.rebuild()
	check(collector.queue.is_empty(), "nor asked again in this visit")
	package("Room.Info", {"id": 200, "exits": {"n": {"id": 201}, "s": {"id": 202}}})
	enter_well_room()
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine well"]), "but on the next: %s" % str(collector.commands()))
	answer_next("examine well", "A deep well.")

const WELL: String = "A mossy well stands here."

func enter_well_room() -> void:
	package("Room.Info", {"id": 300, "exits": {"w": {"id": 301}}})
	package("MMapper.Room.Contents", {"serverId": 300, "objects": [object(0, WELL)]})

func answer_next(command: String, reply: String) -> void:
	tick()
	check(app.sent.back() == command, "%s is asked: %s" % [command, app.sent.back()])
	answer(reply)

## The capture's prompt counting: a look sent behind another command starts after that command's
## prompt, and a twiddler neither ends a reply nor is part of it.
func capture_checks() -> void:
	package("Room.Info", {"id": 400, "exits": {}})
	package("MMapper.Room.Contents", {"serverId": 400, "objects": [object(0, "A black anvil stands here."), object(1, "An iron chest is here.", "chest")]})
	collector.set_mode(Collector.DISABLED, false)
	app.send_to_mume("n")
	app.send_to_mume("examine chest")
	collector.capture.output_received("Village Square\r\nA busy square, full of people.\r\nExits: north.\r\n", "mud", false)
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	check(collector.capture.examining(), "The room display went to the walk, and the look still waits")
	answer("An iron-bound chest, dented.")
	var chest: Dictionary = collector.items.entries.get(ItemDatabase.object_key("An iron chest is here."), {})
	check(str(chest.get("description", "")) == "An iron-bound chest, dented.", "The chest's own reply is filed, not the room display: %s" % str(chest))
	app.send_to_mume("examine anvil")
	collector.capture.output_received("The anvil is heavy", "mud", false)
	collector.capture.output_received("|", "mud", true)
	collector.capture.output_received(" and black.\r\nA dwarf arrives from the north.\r\n", "mud", false)
	package("MMapper.Xml.Element", {"tag": "move_in", "category": "movement", "text": "A dwarf arrives from the north."})
	check(collector.capture.examining(), "A twiddler does not end the reply")
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	var anvil: Dictionary = collector.items.entries.get(ItemDatabase.object_key("A black anvil stands here."), {})
	check(str(anvil.get("description", "")) == "The anvil is heavy and black.",
		"and is no part of it, nor is someone arriving: %s" % str(anvil.get("description", "")))
	check(ExamineCapture.is_prompt("* HP:Fine> ") and ExamineCapture.is_prompt("text\n> ") and not ExamineCapture.is_prompt("|"),
		"A prompt is told from a twiddler by its closing >")
	# The user's own prompt shape on 2026-10-01 (a whole evening collected nothing; the prompt was a suspect).
	check(ExamineCapture.is_prompt("!#~ HP:Fine>") and ExamineCapture.is_prompt("!#~>") and ExamineCapture.is_prompt("text\n!#~ HP:Fine> "),
		"The user's prompts count as prompts")
	# The live test of 2026-10-03 (FIX.27): MUME answers a look along a plain exit with its prompt alone. That is
	# filed as nothing to see, so the exit is known and not asked again.
	package("Room.Info", {"id": 401, "exits": {"w": {"id": 402}}})
	app.send_to_mume("look west")
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	var plain: Dictionary = collector.exits.filed_exit("mume:401", "west")
	check(plain.get("description") == "" and bool(plain.get("nothing", false)) and plain.has("description"),
		"A look answered with the prompt alone is filed as nothing to see: %s" % str(plain))
	# A look sent while MUME's pager waits is the pager's to read: the collector holds back until a prompt.
	collector.capture.output_received("\r\n", "mud", false)
	collector.capture.output_received("*** Ret:cont, b:back, r:redisp, q:quit, <:top, >:bot (21%) *** ", "mud", true)
	check(collector.capture.pager_open and ExamineCapture.is_pager("*** Return: continue, b: back, r: redisplay, q: quit ***"),
		"MUME's pager line is told from a prompt and a twiddler")
	collector.set_mode(Collector.DEVELOPER, false)
	check(collector.blocked() == "pager open", "Nothing is asked while the pager waits: " + collector.blocked())
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	check(not collector.capture.pager_open and collector.blocked() == "", "and the next prompt frees it")
	# FIX.43: no look within player_quiet_ms of the player's own command; the collector's own looks do not count.
	collector.player_quiet_ms = 60000
	collector._player_ms = -1000000
	collector.ask({"kind": "mob", "key": "nobody here", "command": "examine nobody"})
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	check(collector.ready_to_speak(), "The collector's own look does not hold it back")
	app.send_to_mume("north")
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	check(not collector.ready_to_speak(), "The player's own command holds the looks back for a while")
	collector.player_quiet_ms = 0
	var typing: Array[bool] = [true]
	collector.ctx.ui._command_pending = func() -> bool: return typing[0]
	check(not collector.ready_to_speak(), "A command half typed on the command line holds the looks back")
	typing[0] = false
	check(collector.ready_to_speak(), "and sending or clearing it frees them")

func tick_lines() -> void:
	for word: String in ["hunger", "thirst"]:
		var line: String = "You are %s." % ("hungry" if word == "hunger" else "thirsty")
		collector.capture.output_received(line + "\r\n", "mud", false)
		package("MMapper.Combat.Event", {"kind": "affect", "phase": "refresh", "actor": "you", "detail": word, "text": line})

func prompt() -> void:
	collector.capture.output_received("* HP:Fine> ", "mud", true)

func aside_checks() -> void:
	collector.set_mode(Collector.DISABLED, false)
	package("Room.Info", {"id": 410, "exits": {"n": {"id": 411}, "e": {"id": 412}, "s": {"id": 413}, "w": {"id": 414}, "u": {"id": 415}}})
	app.send_to_mume("look south")
	collector.capture.output_received("\r\n", "mud", false)
	tick_lines()
	prompt()
	check(collector.capture.examining() and collector.capture.prompts_awaited() == 1, "A minute tick with its own prompt closes no look")
	answer("A dusty road runs south.")
	check(collector.exits.filed_exit("mume:410", "south").get("description") == "A dusty road runs south.",
		"and the look's own answer is filed: %s" % str(collector.exits.filed_exit("mume:410", "south")))

	app.send_to_mume("look north")
	collector.capture.output_received("\r\nA stranger waves at you.\r\n", "mud", false)
	prompt()
	check(collector.capture.examining(), "Nor does any other text nobody asked for, named by the library or not")
	collector.capture.output_received("A gate stands north.\r\n", "mud", false)
	tick_lines()
	prompt()
	check(collector.exits.filed_exit("mume:410", "north").get("description") == "A gate stands north.",
		"Minute lines inside the answer's own block are left out of it: %s" % str(collector.exits.filed_exit("mume:410", "north")))

	app.send_to_mume("look east")
	tick_lines()
	prompt()
	check(not collector.capture.examining() and not collector.exits.filed_exit("mume:410", "east").has("description"),
		"An answer's block with nothing but minute lines ends the look and files nothing: %s" % str(collector.exits.filed_exit("mume:410", "east")))

	app.send_to_mume("look west")
	for told: Array in [["Bob says 'hello'", "say", "communication"], ["The sky grows cloudy.", "weather", "status"]]:
		collector.capture.output_received(str(told[0]) + "\r\n", "mud", false)
		package("MMapper.Xml.Element", {"tag": told[1], "category": told[2], "text": told[0]})
	answer("A wall.")
	check(collector.exits.filed_exit("mume:410", "west").get("description") == "A wall.",
		"Speech and weather are left out too: %s" % str(collector.exits.filed_exit("mume:410", "west")))

	var refusal: String = "Alas, you cannot go that way..."
	app.send_to_mume("look up")
	collector.capture.output_received(refusal + "\r\n", "mud", false)
	package("MMapper.Combat.Event", {"kind": "refused", "phase": "refused", "actor": "you", "detail": "no-exit", "text": refusal})
	prompt()
	check(bool(collector.exits.filed_exit("mume:410", "up").get("none", false)), "A refusal the library names is still the look's answer")

	app.send_to_mume("examine anvil")
	app.send_to_mume("exits")
	collector.capture.output_received("The anvil.\r\n", "mud", false)
	prompt()
	collector.capture.output_received("\r\n", "mud", false)
	prompt()
	check(collector.capture.idle(), "An answer that is only an empty line still counts as one")
	collector.set_mode(Collector.DEVELOPER, false)

func mistaken_checks() -> void:
	var wrong: Dictionary = {"description": "You are hungry.\nYou are thirsty.", "with": "look south", "at": "2026-12-27"}
	for kept: Dictionary in [{}, {"north": {"description": "A path."}}]:
		var file_name: String = scratch("mistaken-%d" % kept.size())
		var room: Dictionary = kept.duplicate(true)
		room["south"] = wrong
		var file := FileAccess.open(file_name, FileAccess.WRITE)
		file.store_string(JSON.stringify({"exits": {"mume:4242926": room, "mume:7": {"south": wrong}}}))
		file.close()
		var store := ExitDatabase.new()
		store.persist = false
		store.path = ""
		store.local_path = file_name
		store.load_file()
		check(not store.filed_exit("mume:4242926", "south").has("description") and store.filed_exit("mume:4242926", "north").has("description") == kept.has("north") and store.dirty,
			"The minute lines filed for one exit are dropped on load: %s" % str(store.entries))
		check(store.save_file() == OK, "and the file is written again")
		var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file_name))
		var left: Dictionary = stored["exits"]
		check(left.get("mume:4242926", {}) == kept and left.has("mume:7"), "without them, everything else kept: %s" % str(left))
		store.free()

func private_words_checks() -> void:
	package("Room.Info", {"id": 510, "exits": {}})
	chars.apply_set([])
	package("MMapper.Room.Contents", {"serverId": 510, "objects": [object(0, "The corpse of Somebody is lying here."),
		object(1, "Somebody the Man is standing here (linkless).")]})
	collector.rebuild()
	check(collector.commands().is_empty(), "nobody's corpse and no linkless player is examined: %s" % str(collector.commands()))
	var store := ItemDatabase.new()
	store.persist = false
	store.record_object("The corpse of Somebody is lying here.", "mume:1", "corpse", "examine corpse", "A pale face.")
	store.record_object("A large board is mounted here.", "mume:1", "board", "examine board",
		"General board - 2 messages (out of 38)\n20097#: News (Somebody)\n- 21842#: More (Another)")
	store.record_object("A guard is here.", "mume:1", "guard", "examine guard", "A tall man.\nThe guard is in an excellent condition.")
	for state: String in ["An elf has a few scratches.", "An elf has some big nasty scratches.", "An elf looks pretty hurt.", "An elf is in very bad shape.", "An elf is using:"]:
		store.record_object("An elf stands here.", "mume:1", "elf", "examine elf", "Fair and tall.\n%s\n<wielded> a longsword" % state)
	store.record_object("Somebody is here.", "mume:1", "me", "examine me", "OB: 20%, DB: 26%, PB: 22%, Armour: 19%.")
	store.record_item("a leather pouch", "", "pouch", "examine pouch", "In a leather pouch (carried):\na ring")
	store.record_object("A large oak table stands here.", "mume:1", "table", "examine table", "On the large oak table (here):\na mug\nIt is full of a clear liquid.")
	check(store.entries.is_empty(), "corpses, boards, the living, a score and mere contents are not kept: %s" % str(store.entries.keys()))
	store.record_object("A wooden chest stands here.", "mume:1", "chest", "examine chest", "A chest of oak.\nIn a wooden chest (here):\na golden ring")
	check_eq(str(store.entries["line:a wooden chest stands here"]["description"]), "A chest of oak.", "of a chest its looks are kept, not what lies in it")
	store.record_item("a green cloak", "about body", "cloak", "examine cloak", "It is in good shape, sewn with care.")
	store.record_item("a long blade", "", "blade", "examine blade", "The blade is in good condition and has some fine scratches near the hilt.")
	check(store.known("green cloak") and store.known("long blade"), "an item's own words are kept")
	store.free()
	var older: Dictionary = {"line:somebody is here (linkless)": {"description": "Tall."}, "line:a chest is here": {"description": "Oak.\nIn a chest (here):\na ring"},
		"line:a well is here": {"description": "Deep."}}
	check(JsonStore.drop_mistaken("items", older) == 2 and older.keys() == ["line:a chest is here", "line:a well is here"]
		and older["line:a chest is here"]["description"] == "Oak.", "what an older client kept is cleaned: %s" % str(older))

## A word guessed from an object's line that a creature answers to is not used.
func collision_checks() -> void:
	db.record_examined("giant rat", "examine rat", "rat", "A big grey rat, its whiskers twitching.\nA giant rat is in an excellent condition.")
	chars.apply_set([{"id": 20, "name": "a giant rat", "type": "npc"}])
	package("Room.Info", {"id": 500, "exits": {}})
	package("MMapper.Room.Contents", {"serverId": 500, "objects": [object(0, "The statue of a rotting rat lies here.")]})
	var words: PackedStringArray = collector.object_words(collector.objects[0])
	check(words[0] == "statue", "The statue is named by its head noun first: %s" % str(words))
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine statue"]), "and never by the rat: %s" % str(collector.commands()))
	answer_next("examine statue", "A rat, carved.")
	check(str(db.entry("giant rat").get("description", "")) == "A big grey rat, its whiskers twitching.", "The creature's description is untouched")
	check(str(collector.items.entries.get(ItemDatabase.object_key("The statue of a rotting rat lies here."), {}).get("description", "")) == "A rat, carved.",
		"and the statue's is filed as the statue's")
	check(Collector.subject_of("[ 2] There are two small (glowing) stones here.") == "two small stones", "A line's naming part: %s" % Collector.subject_of("[ 2] There are two small (glowing) stones here."))
	# Every word used up: given up for the session.
	package("Room.Info", {"id": 501, "exits": {}})
	chars.apply_set([])
	package("MMapper.Room.Contents", {"serverId": 501, "objects": [object(0, "A strange thing is here.")]})
	answer_next("examine thing", "You do not see that here.")
	answer_next("examine strange", "You do not see that here.")
	collector.rebuild()
	check(collector.queue.is_empty() and not collector.items.known(ItemDatabase.object_key("A strange thing is here.")),
		"When no word is seen the object is left for the session and not filed: %s" % str(collector.commands()))

## A typed look is filed as the collector's would be.
func typed_checks() -> void:
	package("Room.Info", {"id": 600, "exits": {"d": {"id": 601, "name": "trapdoor"}}})
	package("MMapper.Room.Contents", {"serverId": 600, "objects": [object(0, "A barrel of ale stands here.", "barrel")]})
	collector.set_mode(Collector.DISABLED, false)
	app.send_to_mume("look d")
	answer("A ladder leads down into the cellar.")
	app.send_to_mume("exa barrel")
	answer("A big barrel smelling of ale.")
	var down: Dictionary = collector.exits.filed_exit("mume:600", "down")
	check(str(down.get("description", "")) == "A ladder leads down into the cellar." and str(down.get("door", "")) == "trapdoor",
		"A typed look along an exit is filed with its door: %s" % str(down))
	check(collector.items.known(ItemDatabase.object_key("A barrel of ale stands here.")), "and a typed examine of an object as the object's")
	app.send_to_mume("say look at the barrel")
	answer("You say 'look at the barrel'")
	check(not collector.capture.examining(), "Anything else is not a look")
	collector.set_mode(Collector.DEVELOPER, false)

## The stores' files: sorted, one-space indent, what another run wrote kept, a broken file left alone.
func file_checks() -> void:
	var exits_file: String = collector.exits.local_path
	check(collector.exits.save_file() == OK, "The exits are written")
	var text: String = FileAccess.get_file_as_string(exits_file)
	var parsed: Variant = JSON.parse_string(text)
	check(parsed is Dictionary and (parsed as Dictionary).get("exits", {}).has("mume:100") and text.begins_with("{\n \"about\""),
		"with the about first and one space of indent: %s" % text.left(60))
	# Another run added a room since.
	var other: Dictionary = parsed
	other["exits"]["mume:999"] = {"up": {"description": "Written by another run."}}
	var file := FileAccess.open(exits_file, FileAccess.WRITE)
	file.store_string(JSON.stringify(other, " ", true))
	file.close()
	collector.exits.record("mume:100", "west", "A wall.", "look west")
	collector.exits.save_file()
	var again: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(exits_file))
	check(again["exits"].has("mume:999") and again["exits"]["mume:100"].has("west"), "What another run wrote is kept with this run's")
	var broken: String = scratch("broken")
	file = FileAccess.open(broken, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	var items_path: String = collector.items.local_path
	collector.items.local_path = broken
	check(collector.items.save_file() != OK and FileAccess.get_file_as_string(broken) == "{ not json", "A broken file is left alone")
	collector.items.local_path = items_path
	check(collector.items.save_file() == OK and FileAccess.file_exists(items_path), "The items are written")
	var fresh := ItemDatabase.new()
	fresh.path = ""
	fresh.local_path = items_path
	fresh.load_file()
	check(fresh.known(ItemDatabase.object_key(CHEST)) and fresh.known("engraved broadsword"), "and read back")
	fresh.free()

## `collect on|off|status` and the default.
func toggle_checks() -> void:
	var shown: Array[String] = []
	collector.status_changed.connect(func(text: String) -> void: shown.append(text))
	var switched: Array[String] = []
	collector.mode_changed.connect(func(mode: String) -> void: switched.append(mode))
	var said: String = collector.command("collect off")
	check(not collector.active() and said.begins_with("Collecting is off"), "collect off switches it off: " + said)
	check(shown.back() == "collecting: off" and str(switched) == str([Collector.DISABLED]), "and the status line and the setting follow")
	var before: int = app.sent.size()
	package("Room.Info", {"id": 700, "exits": {"n": {"id": 701}}})
	package("MMapper.Room.Contents", {"serverId": 700, "objects": [object(0, "A tall mirror hangs here.")]})
	tick()
	check(app.sent.size() == before, "Off, nothing is asked")
	said = collector.command("collect on")
	check(collector.mode == Collector.DEVELOPER and said.begins_with("Collecting is on (items, creatures, objects (developer))"), "collect on brings back the last mode: " + said)
	check(collector.command("collect").begins_with("Collecting is on"), "collect alone says how it stands")
	collector.toggle()
	check(not collector.active() and app.announced.back() == Collector.DISABLED, "A toggle switches it off and says so in the transcript")
	collector.toggle()
	check(collector.mode == Collector.DEVELOPER and app.announced.back() == Collector.DEVELOPER, "and on again in the last mode")
	var another := Collector.new(SessionReaders.new().classifier())
	check(another.mode == Collector.DISABLED and another.last_mode == Collector.CAREFUL, "A new collector examines nothing")
	another.toggle()
	check(not another.active() and another.command("collect on").contains("tick what to examine"), "on with nothing ticked: still nothing, and it says where to tick")
	another.free()

func said(pill: CollectorPill, words: String) -> bool:
	return pill.tooltip_text.begins_with("Auto-examine: %s\n" % words)

const ALL_KINDS: String = "items, creatures, objects"

## FEAT.462: the modes, Careful's shunning (on a driven clock: no real waits), the per-kind switches, the pill and its click, and what the explorer keeps.
func mode_checks() -> void:
	var now: Array[int] = [5000000]
	collector.clock = func() -> int: return now[0]
	chars.apply_set([])
	package("Room.Info", {"id": 900, "exits": {"n": {"id": 901}, "e": {"id": 902, "name": "hatch", "flags": ["door"]},
		"s": {"id": 903, "flags": ["door", "closed"]}}})
	package("MMapper.Room.Contents", {"serverId": 900, "objects": [object(0, "A rusty anvil stands here.")]})
	collector.set_mode(Collector.CAREFUL, false)
	var share := FindsShare.new()
	share.root = OS.get_user_data_dir().path_join("collector_smoke_%d" % Time.get_ticks_usec())
	share.collector = collector
	share.shares = DataProgramDialog.all_of(true)
	share.consent_changed.connect(func() -> void: collector.set_allowed(share.shares))
	var pill := CollectorPill.new()
	pill.bind(share)
	check(said(pill, ALL_KINDS), "The eye names what is examined: " + pill.tooltip_text)

	chars.apply_set([{"id": 91, "name": "a cave bat", "type": "npc"}])
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine bat", "examine anvil"]), "Every kind on, and no exit ever: %s" % str(collector.commands()))
	collector.set_kind("objects", false)
	collector.rebuild()
	check(collector.commands() == PackedStringArray(["examine bat"]), "Objects off: %s" % str(collector.commands()))
	collector.set_kind("mobs", false)
	collector.rebuild()
	check(collector.commands().is_empty() and collector.active(), "Creatures off too: %s" % str(collector.commands()))
	collector.set_kind("items", false)
	check(collector.mode == Collector.DISABLED, "the last kind off: nothing is examined")
	collector.set_kind("mobs", true)
	check(collector.mode == Collector.CAREFUL and collector.kind_on("mobs") and not collector.kind_on("items"), "one kind ticked: that kind alone")
	collector.set_kinds({"items": true, "mobs": true, "objects": true})
	chars.apply_set([])

	# Careful: from the first sign of a fight nothing goes, and for SHUN_SECONDS after the last.
	var before: int = app.sent.size()
	chars.apply_set([{"id": 92, "name": "a cave troll", "type": "npc", "fighting": "you"}])
	tick()
	pill.refresh()
	check(app.sent.size() == before and collector.shunned() and said(pill, "Shunned 1:30"),
		"A fight shuns Careful at once, and the pill counts from 1:30: " + pill.tooltip_text)
	now[0] += 20000
	tick()
	pill.refresh()
	check(said(pill, "Shunned 1:30"), "While the fight goes on the count stays full: " + pill.tooltip_text)
	chars.apply_set([])
	now[0] += 30000
	tick()
	pill.refresh()
	check(app.sent.size() == before and collector.blocked() == "shunned" and said(pill, "Shunned 1:00"),
		"The fight over, it stays shunned and counts down: " + pill.tooltip_text)
	check(collector.report().begins_with("Collecting is on (Shunned 1:00)"), "collect says so too: " + collector.report())
	now[0] += 59000
	tick()
	check(app.sent.size() == before and collector.shunned(), "Still shunned a second before the end")
	now[0] += 1000
	tick()
	pill.refresh()
	check(not collector.shunned() and said(pill, ALL_KINDS) and app.sent.size() == before + 1,
		"90 s after the fight it resumes by itself: %s, %s" % [pill.tooltip_text, str(app.sent.slice(before))])
	collector.capture.abort("test")

	# Developer: a fight pauses only while it lasts, no shunning.
	collector.set_mode(Collector.DEVELOPER, false)
	chars.apply_set([{"id": 93, "name": "a cave troll", "type": "npc", "fighting": "you"}])
	tick()
	chars.apply_set([])
	tick()
	pill.refresh()
	check(not collector.shunned() and collector.blocked() == "" and said(pill, ALL_KINDS + " (developer)"),
		"Developer is never shunned: " + pill.tooltip_text)
	collector.capture.abort("test")

	collector.toggle()
	pill.refresh()
	check(collector.mode == Collector.DISABLED and said(pill, "off") and pill.struck, "Off strikes the eye: " + pill.tooltip_text)
	collector.toggle()
	check(collector.mode == Collector.DEVELOPER, "and on again as before")
	collector.set_mode(Collector.CAREFUL, false)

	pill.fill_menu()
	var words := PackedStringArray()
	for index: int in pill.menu.item_count:
		words.append(pill.menu.get_item_text(index))
	check(words == PackedStringArray(["Send", "Rooms", "Exits", "Items", "Creatures", "Objects", "Examine", "Items", "Creatures", "Objects", "",
		DataProgramDialog.MENU_WORDS]), "the menu: what is sent, what is examined, the page: %s" % str(words))
	var examine_mobs: int = CollectorPill.MENU_EXAMINE_BASE + Collector.KINDS.find("mobs")
	var send_mobs: int = CollectorPill.MENU_SEND_BASE + FindsShare.FINDS.find(FindsShare.MOBS)
	pill.menu.id_pressed.emit(examine_mobs)
	check(not collector.kind_on("mobs") and collector.kind_on("items") and not pill.menu.is_item_checked(pill.menu.get_item_index(examine_mobs)),
		"an Examine line switches that kind alone")
	pill.menu.id_pressed.emit(examine_mobs)
	pill.menu.id_pressed.emit(send_mobs)
	check(not share.shares[FindsShare.MOBS] and share.shares[FindsShare.ITEMS] and not collector.kind_on("mobs")
		and pill.menu.is_item_disabled(pill.menu.get_item_index(examine_mobs)), "Send off for creatures: they are not examined, and Examine waits")
	pill.menu.id_pressed.emit(send_mobs)
	check(not collector.kind_on("mobs") and collector.kind_on("items"), "Send on again does not examine by itself")
	pill.menu.id_pressed.emit(examine_mobs)
	collector.set_kinds({"items": false, "mobs": true, "objects": false})
	collector.set_allowed({"items": true, "mobs": false, "objects": true})
	var told: String = collector.command("collect on")
	check(not collector.active() and collector.kinds == ({"items": false, "mobs": true, "objects": false} as Dictionary[String, bool]),
		"collect on examines nothing the player did not choose: " + told)
	check(told.contains("tick what to examine"), "and says why: " + told)
	collector.set_allowed(share.shares)
	collector.set_kinds({"items": true, "mobs": true, "objects": true})
	# Without consent (FEAT.865) nothing goes out, and a click asks for it instead of opening the menu.
	share.set_shares(DataProgramDialog.all_of(false))
	pill.refresh()
	check(not collector.active() and collector.queue.is_empty() and pill.struck and pill.tooltip_text.contains("needs your consent"),
		"without consent nothing is examined, and the eye says why: " + pill.tooltip_text)
	pill.pressed.emit()
	check(not pill.menu.visible and not share.enabled, "a click opens the page, not the menu, and shares nothing")
	var asked: Array[int] = [0]
	collector.ask_consent = func() -> void: asked[0] += 1
	collector.toggle()
	check(asked[0] == 1, "nor does the command turn it on")
	share.set_shares(DataProgramDialog.all_of(true))
	check(not collector.active(), "sharing again examines nothing until it is ticked")
	collector.set_kinds({"items": true, "mobs": true, "objects": true})
	# A player of the other side in the room, no fight yet: nothing goes out in any mode.
	var there: Dictionary = collector.chars.occupants.duplicate()
	collector.chars.occupants[990] = {"id": 990, "name": "*an Orc*", "type": RoomChars.TYPE_ENEMY}
	check(RoomChars.is_player(collector.chars.occupants[990]) and collector.enemy_near() and collector.blocked() == "enemy player here",
		"an enemy player in the room stops the looks: " + collector.blocked())
	collector.chars.occupants.assign(there)
	check(not collector.enemy_near(), "and they go on once the enemy is gone")
	pill.free()
	share.free()

	# What the explorer keeps, and a settings file from before.
	collector.set_kind("objects", false)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(collector.settings()))
	var again := Collector.new(SessionReaders.new().classifier())
	again.restore(kept)
	check(again.mode == Collector.CAREFUL and again.kind_on("items") and not again.kind_on("objects"), "What was chosen survives a restart: %s" % str(again.settings()))
	for old: Variant in [true, false, {}, {"mode": "careful", "last": "careful", "kinds": {"exits": true, "doors": true, "mobs": true, "items_objects": true}}]:
		again.restore(old)
		check(again.mode == Collector.DISABLED and not again.active(), "a file from before the choice examines nothing: %s" % str(old))
	again.free()
	collector.set_kind("objects", true)
	collector.set_mode(Collector.DEVELOPER, false)
	collector.clock = func() -> int: return Time.get_ticks_msec()

## The words the carried things and the room's objects answer to are read once, and again whenever
## either changes, however it changes.
func index_checks() -> void:
	package("Room.Info", {"id": 800, "exits": {}})
	package("MMapper.Room.Contents", {"serverId": 800, "objects": [object(0, CHEST), object(1, "A pick-axe (glowing) lies here.")]})
	check(collector.room_answers("chest") and collector.room_answers("pick") and collector.room_answers("pick-axe")
		and not collector.room_answers("glowing"), "The room's objects answer to their words, and to a hyphenated word's pieces")
	package("MMapper.Room.Contents", {"serverId": 800, "objects": [object(0, TORCH)]})
	check(collector.room_answers("torch") and not collector.room_answers("chest"), "New contents are read afresh")
	package("MMapper.Char.Equipment", {"items": []})
	package("MMapper.Char.Inventory", {"items": [{"name": "a steel dagger"}]})
	check(collector.carried_keys("dagger").keys() == ["steel dagger"], "A carried dagger answers: %s" % str(collector.carried_keys("dagger")))
	package("MMapper.Char.Inventory", {"items": [{"name": "a steel dagger"}, {"name": "two bronze daggers", "count": 2}]})
	check(collector.carried_keys("dagger").size() == 2 and collector.carried_keys("daggers").size() == 1,
		"A new inventory is read afresh: %s" % str(collector.carried_keys("dagger")))
	package("MMapper.Char.Inventory", {"complete": false, "items": [{"name": "a steel dagger"}]})
	check(collector.carried_keys("dagger").size() == 2, "a list cut at the pager takes nothing away")
	collector.carried = []
	check(collector.carried_keys("dagger").is_empty(), "and so is a list set by hand")
	package("Room.Info", {"id": 801, "exits": {}})
	check(not collector.room_answers("torch"), "Another room has no objects until its contents come")

func enter_named(room_id: int, mob_id: int, name: String) -> void:
	chars.apply_set([{"id": mob_id, "name": name, "type": "npc"}])
	package("Room.Info", {"id": room_id, "exits": {}})
	package("MMapper.Room.Contents", {"serverId": room_id, "objects": []})
	collector.rebuild()

func week_checks() -> void:
	var day: float = 86400.0
	var clock: SessionClock = SessionClock.frozen_at(1000.0)
	db.clock = clock
	collector.set_mode(Collector.DEVELOPER, false)
	enter_named(300, 1, "a black boar")
	check(collector.commands() == PackedStringArray(["examine boar"]), "FIX.1082: a creature never looked at is asked: %s" % str(collector.commands()))
	collector.ask(collector.queue[0])
	collector.capture.abort("timeout")
	enter_named(301, 2, "a black boar")
	check(collector.commands().is_empty(), "FIX.1082: a creature whose look timed out is not asked in the next room: %s" % str(collector.commands()))
	enter_named(302, 3, "a black boar")
	check(collector.commands().is_empty(), "FIX.1082: nor in the one after: %s" % str(collector.commands()))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(db.own_entries))
	var again := MobDatabase.new()
	again.persist = false
	again.path = scratch("week-mobs")
	again.local_path = scratch("week-mobs-own")
	again.clock = clock
	again.take_in_own(kept)
	check(again.looked_recently("black boar"), "FIX.1082: the time of a look survives a restart")
	again.free()
	db.note_looked("red stag")
	clock.advance(6.0 * day)
	enter_named(303, 4, "a red stag")
	check(collector.commands().is_empty(), "FIX.1082: six days on a creature is still not asked: %s" % str(collector.commands()))
	clock.advance(2.0 * day)
	enter_named(304, 5, "a red stag")
	check(collector.commands() == PackedStringArray(["examine stag"]), "FIX.1082: eight days on it is asked again: %s" % str(collector.commands()))
	db.record_examined("grey fox", "examine fox", "fox", "A lean grey fox with yellow eyes, watching you.\nA grey fox is in an excellent condition.")
	check(db.looked_recently("grey fox"), "FIX.1082: a look by the player counts as well")
