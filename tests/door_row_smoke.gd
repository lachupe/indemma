# tier: fast
extends "res://tests/test_support.gd"


const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const GATE: Dictionary = {"east": {"flags": ["DOOR", "EXIT"], "door_flags": [], "door_name": "gate"}}
const BARE: Dictionary = {"south": {"flags": ["DOOR", "EXIT"], "door_flags": [], "door_name": ""}}
const SECRET: Dictionary = {"north": {"flags": ["DOOR", "EXIT"], "door_flags": ["HIDDEN"], "door_name": "secretdoor"}}
const SEVERAL: Dictionary = {"east": {"flags": ["DOOR"], "door_flags": [], "door_name": "gate"},
	"west": {"flags": ["DOOR"], "door_flags": ["NO_PICK"], "door_name": "door"}, "up": {"flags": ["DOOR"], "door_flags": [], "door_name": ""},
	"north": {"flags": ["DOOR"], "door_flags": ["HIDDEN"], "door_name": "panel"}, "south": {"flags": ["EXIT"], "door_flags": []}}
const LOCKED_LINE: String = "It seems to be locked."

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "100"
var exits: Dictionary = {}

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var model: ActionModel
var notice: ActionNotice
var doors: DoorStateScript
var skills: KnownSkills
var row: DoorRow

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed, skills]:
		reader.call("receive", package, payload)
	doors.on_package(package, payload)
	tell()

func map_doors() -> Array:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "Here", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": exits})
	BakedFixture.rooms(map)
	check_eq(BakedFixture.ways(map), "", "the made-up room's edges are baked")
	DiscoveryPolicy.of(map).enabled = true
	var found: Array = []
	for direction: String in MapDoorWord.offered_ways(map, "1", DiscoveryOptions.DOOR_NAMES_FOUND):
		var word: String = MapDoorWord.word(map, "1", direction, DiscoveryOptions.DOOR_NAMES_FOUND)
		found.append({"dir": direction, "name": "" if word == MapDoorWord.ANY_DOOR else word, "flags": []})
	return found

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room, "skills": skills,
		"doors": doors.doors_for(map_doors(), room), "room_keys": ["mume:" + room, room]}))
	look()

func look() -> void:
	row.refresh()
	hud.smart.refresh()
	hud.strip.refresh()

func enter(id: String, map_exits: Dictionary, info_exits: Dictionary) -> void:
	room = id
	exits = map_exits
	say(Protocol.ROOM_INFO, {"id": int(id), "exits": info_exits})

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	look()
	return sent.duplicate()

func shown() -> Array[String]:
	var found: Array[String] = []
	for action: Dictionary in DoorRow.ACTIONS:
		var button: Button = row.buttons[str(action["key"])]
		if button.visible:
			found.append(button.text)
	return found

func lit(button: Button) -> bool:
	return button.get_theme_stylebox("normal") == row._styles["lit"]

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	console = ConsolePanel.new()
	hud.attach(console, [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	doors = DoorStateScript.new()
	skills = KnownSkills.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, doors, skills]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	row = hud.doors
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("door_row_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say(Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10})
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "mood": "normal",
		"position": "standing", "opponent": null, "ride": false})
	await settle(2)
	no_door()
	one_door()
	a_hidden_door()
	several_doors()
	the_states()
	a_refusal_learnt()
	the_skills()
	on_the_quick_bar()
	await from_the_stats()
	out_of_the_game()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: the door row: no door no row, one door and its exact commands, the door keys' commands, a hidden door left out and a typed one shown, cycling several, the states' colours from Room.Info and MMapper.Room.Door, a refusal learnt, the skills known, unknown and absent, available from Stats, nothing without a press")
	end_test(0)

func no_door() -> void:
	enter("90", {"south": {"flags": ["EXIT"], "door_flags": []}}, {"s": {}})
	check(not row.visible and row.command_of("open").is_empty() and not row.press("open") and sent.is_empty(),
		"a room with no door: no row, and nothing to press")

func one_door() -> void:
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(row.has_door() and row.which.text == "east · gate" and not row.next_door(), "one door: \"%s\", and nothing to cycle" % row.which.text)
	check(sent.is_empty(), "showing the row sent nothing")
	var lines: Array[String] = []
	for key_name: String in ["open", "close", "unlock", "lock"]:
		lines.append_array(click(row.buttons[key_name]))
		clock_now += 5.0
	check(lines == ["open gate east", "close gate east", "unlock gate east", "lock gate east"],
		"each button sends its one command, the door's name and its direction: %s" % [lines])
	check(row.sends == 4, "a press sends one command: %d for four presses" % row.sends)
	check(row.buttons["knock"].visible and row.press("knock"), "Knock stands and sends")
	clock_now += 5.0
	check(row.buttons["call"].visible and not row.buttons["say_open"].visible, "no guard here: Call, not Say open")
	var called: Array[String] = click(row.buttons["call"])
	clock_now += 5.0
	chars.apply_set([{"id": 40, "name": "a tall guard", "type": "npc"}])
	look()
	check(row.buttons["say_open"].visible and not row.buttons["call"].visible, "a guard here: Say open, not Call")
	called.append_array(click(row.buttons["say_open"]))
	clock_now += 5.0
	check(called == ["call", "say open"], "Call sends `call`, Say open `say open`: %s" % [called])
	chars.apply_set([])
	look()
	check(DoorRow.is_gate({"name": "wolfgate"}) and DoorRow.is_gate({"name": "portcullis"}) and not DoorRow.is_gate({"name": "oakdoor"})
		and not DoorRow.is_gate({}), "a gate is told by its name")
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	check(row.buttons["call"].visible and not row.buttons["say_open"].visible,
		"any door with no guard by has Call and no Say open")
	var opened: Array[String] = click(row.buttons["open"])
	check(row.which.text == "south · exit" and opened == ["open exit south"],
		"an unnamed exit is `exit`, as $map.door.south reads it: %s" % [opened])
	clock_now += 5.0
	check(click(row.buttons["close"]) == ["close exit south"], "and Close the same")
	clock_now += 5.0

func a_hidden_door() -> void:
	enter("102", SECRET, {})
	check(not row.visible and model.current_facts().doors.is_empty(), "a room whose only door is hidden: no row, the name never filled in from the map")
	say(Protocol.ROOM_UPDATE_EXITS, {"n": {"flags": []}})
	check(not row.visible, "nor once MUME lists the way: the map's name stays out")
	check(doors.note_typed("open secretdoor n") and not doors.note_typed("open exit n") and not doors.note_typed("kill orc"),
		"a door's name is learnt from what the player typed, and `exit` names nothing")
	tell()
	check(row.has_door() and row.which.text == "north · secretdoor" and str(model.current_facts().doors[0]["named_by"]) == "typed",
		"a door the player typed is his own: \"%s\"" % row.which.text)
	check(doors.note_typed("cast normal 'block door' hatch u") and doors.name_of("up") == "hatch", "a door spell typed names its door too")
	sent.clear()

func several_doors() -> void:
	enter("103", SEVERAL, {"e": {"name": "gate", "flags": ["closed"]}, "w": {"flags": []}, "u": {"flags": ["closed"]}, "s": {}})
	var facts: ActionFacts = model.current_facts()
	var ways: PackedStringArray = []
	for one: Dictionary in facts.doors:
		ways.append(str(one["dir"]))
	check(ways == PackedStringArray(["east", "west", "up"]), "several doors, the hidden one and the plain exit left out: %s" % [ways])
	check(row.which.text == "east · gate ▸", "the first is the current one, and the control says there are more: \"%s\"" % row.which.text)
	var seen: Array[String] = []
	for step: int in range(3):
		click(row.which)
		seen.append(row.which.text)
	check(seen == ["west · door ▸", "up · exit ▸", "east · gate ▸"] and sent.is_empty(), "a click goes to the next door and round again, sending nothing: %s" % [seen])
	click(row.which)
	check(click(row.buttons["open"]) == ["open door west"], "the buttons are about the current door")
	clock_now += 5.0
	var explicit: Array[String] = ["exit u"]
	row.read_explicit = func() -> String: return explicit[0]
	row.write_explicit = func(words: String) -> void: explicit[0] = words
	hud.variables.refresh()
	check(hud.variables.door_value.text == "Door: u · exit" and row.command_of("open") == "open exit up",
		"an explicit door selection is shared by Stats and the door actions")
	check(row.next_door() and explicit[0] == "gate east" and row.selection_text() == "e · gate",
		"cycling from an explicit door also updates the selected command word")
	row.read_explicit = Callable()
	row.write_explicit = Callable()

func the_states() -> void:
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	var open: Button = row.buttons["open"]
	var close: Button = row.buttons["close"]
	var unlock: Button = row.buttons["unlock"]
	check(open.modulate.a == 1.0 and close.modulate.a < 0.6 and not lit(unlock), "a shut door (Room.Info): Open full, Close dim")
	say(Protocol.ROOM_UPDATE_EXITS, {"e": {"name": "gate", "flags": []}})
	check(open.modulate.a < 0.6 and close.modulate.a == 1.0 and row.buttons["lock"].modulate.a < 0.6, "an open door: Open and Lock dim, Close full")
	say(Protocol.ROOM_UPDATE_EXITS, {"e": {"name": "gate", "flags": ["closed"]}})
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "locked", "since": 12}]})
	check(lit(unlock) and unlock.modulate.a == 1.0 and row.which.text == "east · gate · locked" and row.buttons["lock"].modulate.a < 0.6,
		"a locked door (MMapper.Room.Door): Unlock lit, and the door says so: \"%s\"" % row.which.text)
	var first: Array[String] = click(open)
	check(first.is_empty() and notice.shown_text().begins_with(LOCKED_LINE), "Open at a locked door is stopped, in MUME's words: \"%s\"" % notice.shown_text())
	clock_now += 0.5
	check(click(open) == ["open gate east"], "and the same press again sends it anyway")
	clock_now += 5.0
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "closed"}]})
	check(not lit(unlock) and row.which.text == "east · gate", "unlocked: Unlock is a plain button again")
	var far: Array = []
	doors.far_side.connect(func(direction: String, named: String, state: String) -> void: far.append([direction, named, state]))
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "open", "since": 30, "by": "other side"}]})
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "open", "since": 30, "by": "other side"}]})
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "closed", "since": 31}]})
	check(far == [["east", "gate", "open"]], "a door opened from the other side is told once: %s" % [far])
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "s", "name": "oakdoor", "state": "closed"}]})
	check(row.which.text == "south · oakdoor" and str(model.current_facts().doors[0]["named_by"]) == "mume", "a name MUME printed is taken: \"%s\"" % row.which.text)

func a_refusal_learnt() -> void:
	enter("104", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	var unlock: Button = row.buttons["unlock"]
	check(not lit(unlock), "a door merely shut: Unlock is not lit")
	check(click(row.buttons["open"]) == ["open gate east"], "Open is sent")
	model.refused_event({"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	look()
	check(lit(unlock) and row.which.text == "east · gate · locked", "MUME's \"%s\" is learnt: Unlock lit, the door locked: \"%s\"" % [LOCKED_LINE, row.which.text])
	clock_now += 2.0
	check(click(row.buttons["open"]).is_empty() and notice.shown_text().begins_with(LOCKED_LINE), "Open again is stopped, with MUME's line on the reason line")
	clock_now += 2.0
	check(click(unlock) == ["unlock gate east"], "Unlock is offered and sent")
	look()
	check(not lit(unlock) and click(row.buttons["open"]) == ["open gate east"], "after it the Open is asked afresh, and sent")
	clock_now += 5.0
	click(row.buttons["close"])
	clock_now += 2.0
	click(row.buttons["open"])
	model.refused_event({"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	enter("105", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(not lit(unlock), "a refusal learnt of one door says nothing of the next room's")
	clock_now += 40.0
	model.tick()

func the_skills() -> void:
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(shown() == ["Open", "Close", "Unlock", "Lock", "Bash ?", "Break ?", "Pick ?", "Block ?", "Knock", "Call"]
		and row.buttons["bash"].modulate.a < 0.7, "no `prac` table yet: the door skills stand dim with \"?\": %s" % [shown()])
	check(click(row.buttons["bash"]) == ["bash gate east"], "and still take the press: MUME answers for itself")
	clock_now += 5.0
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": [{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}], "complete": true})
	check(shown() == ["Open", "Close", "Unlock", "Lock", "Bash", "Knock", "Call"] and row.buttons["bash"].modulate.a == 1.0,
		"a warrior's table: Bash, and no Break, Pick or Block: %s" % [shown()])
	sent.clear()
	check(not row.press("pick") and sent.is_empty(), "a skill not known has no button and its key sends nothing")
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": [{"name": "break door", "knowledge": "Good", "mana": 50}, {"name": "block door", "knowledge": "Good", "mana": 30},
		{"name": "pick", "knowledge": "Bad"}], "complete": true})
	var lines: Array[String] = []
	for key_name: String in ["break", "pick", "block"]:
		lines.append_array(click(row.buttons[key_name]))
		clock_now += 5.0
	check(shown() == ["Open", "Close", "Unlock", "Lock", "Break", "Pick", "Block", "Knock", "Call"]
		and lines == ["cast 'break door' gate east", "pick gate east", "cast 'block door' gate east"], "the spells and the pick: %s %s" % [shown(), lines])
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": [{"name": "bash", "knowledge": "Fair"}], "paged": true, "complete": false})
	check(shown().has("Bash") and shown().has("Pick ?"), "a table the pager cut: what it lacks is not known, not absent: %s" % [shown()])

func on_the_quick_bar() -> void:
	var quick: QuickButtons = hud.quick
	quick.run = func(command: String, _values: Dictionary) -> void:
		record(command)
		model.line_sent(command)
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": [{"name": "bash", "knowledge": "Fair"}], "complete": true})
	enter("90", {"south": {"flags": ["EXIT"], "door_flags": []}}, {"s": {}})
	check(quick.labels().is_empty(), "no door, no door button on the bar: %s" % [quick.labels()])
	sent.clear()
	enter("110", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(quick.labels() == ["Open gate · e", "Call", "Lock gate · e"], "a shut gate with no guard by: %s" % [quick.labels()])
	chars.apply_set([{"id": 40, "name": "a tall guard", "type": "npc"}])
	look()
	check(quick.labels() == ["Open gate · e", "Say open", "Lock gate · e"], "a guard by: Say open in place of Call: %s" % [quick.labels()])
	check(sent.is_empty(), "the offers send nothing: %s" % [sent])
	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)
	for label: String in ["Open gate · e", "Say open"]:
		quick.press_number(quick.entry_of(label).number)
	check(sent == ["open gate east", "say open"], "the numbers Alt+1 to Alt+6 press send them: %s" % [sent])
	chars.apply_set([])
	say(Protocol.ROOM_UPDATE_EXITS, {"e": {"name": "gate", "flags": []}})
	check(quick.labels() == ["Close gate · e"], "an open gate: Close alone: %s" % [quick.labels()])
	say(Protocol.ROOM_UPDATE_EXITS, {"e": {"name": "gate", "flags": ["closed"]}})
	model.refused_event({"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	look()
	check(quick.labels() == ["Unlock gate · e", "Call"], "MUME said it is locked, no pick known: %s" % [quick.labels()])
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": [{"name": "pick", "knowledge": "Fair"}, {"name": "escape", "knowledge": "Fair"}], "complete": true})
	model.refused_event({"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	look()
	check(quick.labels() == ["Unlock gate · e", "Call", "Pick gate · e"], "with the skill, Pick too: %s" % [quick.labels()])
	quick.press("Unlock gate · e")
	look()
	check("Open gate · e" in quick.labels() and "Unlock gate · e" not in quick.labels(), "Unlock sent: Open is offered again: %s" % [quick.labels()])
	quick.put("Call", "tell Sam come", QuickButtons.PRIORITY_USUAL)
	enter("111", BARE, {"s": {"flags": ["closed"]}})
	check(quick.labels() == ["Call", "Open exit · s", "Lock exit · s"] and quick.entry_of("Call").command == "tell Sam come",
		"an unnamed door is `exit`, and the player's own button of a name stays his: %s" % [quick.labels()])
	for index: int in range(QuickButtons.MOST - 1):
		quick.put("Own%d" % index, "look", QuickButtons.PRIORITY_USUAL)
	look()
	check(quick.labels().size() == QuickButtons.MOST and "Open exit · s" not in quick.labels(), "a bar full of the player's buttons keeps them: %s" % [quick.labels()])
	for index: int in range(QuickButtons.MOST - 1):
		quick.take("Own%d" % index)
	quick.take("Call")
	look()
	check(quick.labels() == ["Open exit · s", "Call", "Lock exit · s"], "and the door's return when there is room: %s" % [quick.labels()])
	var vars: Array[String] = ["gate e"]
	enter("90", {"south": {"flags": ["EXIT"], "door_flags": []}}, {"s": {}})
	row.read_explicit = func() -> String: return vars[0]
	look()
	check(quick.labels().is_empty(), "a door only named by $door is not here, and is not offered: %s" % [quick.labels()])
	row.read_explicit = Callable()
	chars.apply_set([{"id": 41, "name": "an orc", "type": "npc", "fighting": "you"}])
	say(Protocol.CHAR_VITALS, {"opponent": "an orc", "opponent-hits": "fine", "position": "fighting"})
	check(quick.labels() == ["Escape"], "attacked, with the skill: Escape: %s" % [quick.labels()])
	var switch := PkSwitch.new()
	hud.bind_pk(switch)
	switch.set_manual(true)
	check(quick.labels().is_empty(), "PK on: nothing the client worked out is offered: %s" % [quick.labels()])
	switch.set_manual(false)
	check(quick.labels() == ["Escape"], "PK off: it is back: %s" % [quick.labels()])
	chars.apply_set([])
	say(Protocol.CHAR_VITALS, {"opponent": null, "position": "standing"})
	check(quick.labels().is_empty(), "the fight over, Escape is gone: %s" % [quick.labels()])
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	sent.clear()

func from_the_stats() -> void:
	for width: int in [1366, 1600]:
		root.size = Vector2i(width, 900 if width == 1600 else 768)
		await settle(4)
		check(hud.variables.door_value.text == "Door: e · gate" and not row.is_visible_in_tree(),
			"the current door shows in Stats with its actions closed")
		hud.variables.door_value.pressed.emit()
		await settle(2)
		check(row.is_visible_in_tree() and row.get_parent() == hud.popup_layer
			and hud.full_dialog_region().grow(1.0).encloses(row.get_global_rect()),
			"the door actions open from Stats inside the dialog area")
		clock_now += 5.0
		check(click(row.buttons["open"]) == ["open gate east"], "the door actions send the selected door's command")
		check(DialogStack.close_top(self) and not row.visible, "Close dialog dismisses the door actions")
		clock_now += 5.0

func out_of_the_game() -> void:
	sent.clear()
	playing = false
	look()
	check(hud.quick.labels().is_empty(), "out of the game no door button is left on the bar")
	check(not row.visible and not row.press("open") and not row.press_place(0) and sent.is_empty(), "out of the game: no row, and nothing sent")
	playing = true
	look()
	sent.clear()
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "east", "name": "gate", "state": "locked"}]})
	model.refused_event({"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	clock_now += 3.0
	model.tick()
	look()
	check(sent.is_empty(), "a door locking, MUME's lines and time passing send nothing")
