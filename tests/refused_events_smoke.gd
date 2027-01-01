# tier: fast
extends "res://tests/test_support.gd"

# What MMapper says of a refusal and of the room's doors (TODO 8.13 step 3, docs/current/session-and-protocol.md, "Action rules"),
# synthetic: a HUD alone under the root, the session's stores fed by hand (DoorState and KnownSkills among them), the
# action model bound as the session binds it (the mood pills and the mode letters too), a clock of the test's own,
# and a send that records what would have gone to MUME. No map, no link, no world scene. The packages are in the
# shapes MMapper sends (its notes of 2026-10-01): MMapper.Char.Refused {action, reason, text, target, dir} and
# MMapper.Room.Door {room, doors: [{dir, name, state, since}]}.
#
#   - a Refused event blocks the action it names, in MUME's words, with its reason code kept, whoever sent the
#     command; `already` is useless, `queued` nothing; a sentence that names no action answers the press just sent,
#     and nothing when nothing was pressed;
#   - an MMapper that sends no such package: the terminal's line is still matched after a press;
#   - the same sentence as a line and as an event is one refusal, in either order; two refusals are two;
#   - MMapper.Room.Door: a locked door stays locked past the thirty seconds of a refusal learnt and past a change of
#     the facts, until the package says otherwise or the room is left; a typed command's result is on the row with no
#     press of the row's; a door with no side is found by its name; a package that comes before its room's Room.Info
#     is kept; a name MUME printed is taken and goes with the room;
#   - the ice door: "Melt the ice" lit while iced, gone once molten or open;
#   - the mood pill and the letter R ask the model: a block holds the first press and says why, the second within a
#     second sends; a Refused event ends their wait at once, with MUME's words on the reason line;
#   - nothing is ever sent without a press.
#
#   ./run.sh --headless --script tests/refused_events_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const FightHooksScript = preload("res://src/runtime/features/fight_hooks.gd")
const GATE: Dictionary = {"east": {"flags": ["DOOR", "EXIT"], "door_flags": [], "door_name": "gate"}}
const BARE: Dictionary = {"south": {"flags": ["DOOR", "EXIT"], "door_flags": [], "door_name": ""}}
const TWO: Dictionary = {"east": {"flags": ["DOOR"], "door_flags": [], "door_name": "gate"},
	"up": {"flags": ["DOOR"], "door_flags": [], "door_name": "trapdoor"}}
const ICE: Dictionary = {"west": {"flags": ["DOOR", "SPECIAL"], "door_flags": [], "door_name": ""}}
const ICE_ROOM: String = "5988992"
const LOCKED_LINE: String = "It seems to be locked."
const REST_LINE: String = "Rest while fighting? Are you MAD?"
const BUSY_LINE: String = "You are too busy right now!"
const UNWILLING_LINE: String = "A pack horse doesn't want to follow you!"

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "100"
var exits: Dictionary = {}
var door_maps: Dictionary[String, MapCatalogue] = {}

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
var badges: ModeBadges
var letters: ModeLetters

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
	return true

## One package to everything that reads it, as the link hands it out; a refusal goes to the model as the session
## hands it (SessionController.on_game_package()).
func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed, skills]:
		reader.call("receive", package, payload)
	doors.on_package(package, payload)
	if package == Protocol.MMAPPER_CHAR_REFUSED:
		model.refused_event(payload as Dictionary)
	tell()

func door_map() -> MapCatalogue:
	var key: String = JSON.stringify(exits)
	if not door_maps.has(key):
		var map := MapCatalogue.new()
		map.index_room({"room_id": "here", "server_id": "", "name": "Here", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]},
			"exits": exits.duplicate(true)})
		BakedFixture.rooms(map)
		DiscoveryPolicy.of(map).enabled = true
		door_maps[key] = map
	return door_maps[key]

func map_doors() -> Array:
	var map: MapCatalogue = door_map()
	var found: Array = []
	for direction: String in MapDoorWord.offered_ways(map, "here", DiscoveryOptions.DOOR_NAMES_FOUND):
		var word: String = MapDoorWord.word(map, "here", direction, DiscoveryOptions.DOOR_NAMES_FOUND)
		found.append({"dir": direction, "name": "" if word == MapDoorWord.ANY_DOOR else word, "flags": []})
	return found

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room, "skills": skills,
		"doors": doors.doors_for(map_doors(), room), "room_keys": ["mume:" + room, room]}))
	look()

func offered() -> String:
	return str(hud.strip.shown[0].get("words", "")) if hud.strip.visible else ""

func look() -> void:
	row.refresh()
	hud.smart.refresh()
	hud.strip.refresh()
	badges.refresh()
	letters.refresh()

func enter(id: String, map_exits: Dictionary, info_exits: Dictionary) -> void:
	room = id
	exits = map_exits
	say(Protocol.ROOM_INFO, {"id": int(id), "exits": info_exits})

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	look()
	return sent.duplicate()

## Time passes: the model's refusals grow old, the reason line fades.
func later(seconds: float) -> void:
	clock_now += seconds
	model.tick()
	look()

func lit(button: Button) -> bool:
	return button.get_theme_stylebox("normal") == row._styles["lit"]

func calm(mood: String = "normal", riding: bool = false) -> void:
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "mood": mood,
		"position": "standing", "opponent": null, "ride": riding})

func fight(mood: String = "normal", riding: bool = false) -> void:
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "mood": mood,
		"position": "fighting", "opponent": "an orc", "ride": riding})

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
	model.report_path = test_path("refused_events_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	# As SessionController.setup_actions() binds them.
	badges = hud.stats.badges
	letters = hud.modes
	badges.bind_actions(model)
	letters.bind_actions(model)
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say(Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10})
	calm()
	await settle(2)
	the_event_blocks()
	counted_once()
	doors_persist()
	a_typed_command()
	sides_and_names()
	the_ice_door()
	the_mood_pill()
	the_letter()
	nothing_by_itself()
	movement_refusal_center_notice_checks()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: refusals and doors from MMapper: a Refused event blocks its action in MUME's words by action and reason")
	end_test(0)

func the_event_blocks() -> void:
	var heard: int = model.refusals_heard
	# Nothing pressed: the command was typed. The event names the action, so it is learnt all the same.
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "rest", "reason": "fighting", "text": REST_LINE})
	var rest: Dictionary = model.state_of(&"rest")
	check(rest["status"] == "blocked" and rest["mume"] == REST_LINE and rest["refused"] == "fighting" and bool(rest["learnt"]),
		"a Refused event blocks the action it names, in MUME's words, the reason code kept: %s / %s" % [rest["status"], rest["refused"]])
	check(model.state_of(&"sleep")["status"] != "blocked" and model.state_of(&"stand")["rule"] != rest["rule"],
		"and no other action")
	check(model.refusals_heard == heard + 1 and notice.shown_text().is_empty(), "counted once; a typed command's refusal is not put on the reason line")
	check(not model.press(&"rest") and notice.shown_text().begins_with(REST_LINE), "the next press of it is held, with MUME's line: \"%s\"" % notice.shown_text())
	later(40.0)
	check(model.state_of(&"rest")["status"] != "blocked", "it grows old like any refusal learnt")
	# `already` is useless, not a block; with a row for the line, the row's short words.
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "lead", "reason": "already", "target": "A pack horse", "text": "A pack horse is already following you!"})
	var lead: Dictionary = model.state_of(&"lead")
	check(lead["status"] == "useless" and lead["rule"] == "lead.leading" and lead["refused"] == "already", "`already` is useless, and the line's own row gives the words: %s" % lead["reason"])
	# A reason no row has a line for: a block in MUME's words.
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "kick", "reason": "no-target", "text": "Kick whom?"})
	var camp: Dictionary = model.state_of(&"kick")
	check(camp["status"] == "blocked" and camp["reason"] == "Kick whom?" and camp["refused"] == "no-target" and camp["rule"] == "",
		"a refusal no row knows is a block in MUME's words")
	# MUME keeps a flee: nothing is blocked, and the timed state begins from the event's text.
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "flee", "reason": "queued", "text": "You will attempt to flee!"})
	check("flee_scheduled" in model.active_states() and model.may_send(&"flee"), "`queued` blocks nothing, and the flee is known to be scheduled")
	later(40.0)
	# A sentence that names no action: nothing, unless something was just pressed.
	var before: int = model.refusals_heard
	var loose: Dictionary = model.refused_event({"reason": "afraid", "text": "You are too afraid."})
	check(str(loose["action"]).is_empty() and not bool(loose["learnt"]) and model.refusals_heard == before,
		"a sentence that names no action, with nothing pressed, blocks nothing")
	check(model.press(&"rest"), "rest is sent")
	clock_now += 0.4
	say(Protocol.MMAPPER_CHAR_REFUSED, {"reason": "busy", "text": BUSY_LINE})
	var busy: Dictionary = model.state_of(&"rest")
	check(busy["status"] == "blocked" and busy["mume"] == BUSY_LINE and busy["refused"] == "busy" and notice.shown_text() == BUSY_LINE,
		"after a press it is that press's answer, and MUME's words stand on the reason line: \"%s\"" % notice.shown_text())
	later(40.0)

func counted_once() -> void:
	enter("105", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	var heard: int = model.refusals_heard
	click(row.buttons["open"])
	clock_now += 0.3
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	look()
	check(model.refusals_heard == heard + 1 and row.which.text == "east · gate · locked" and notice.shown_text() == LOCKED_LINE,
		"the event: one refusal, MUME's words on the reason line")
	# Two refusals are two.
	later(2.0)
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	check(model.refusals_heard == heard + 2, "a second refusal of the same words is counted")
	later(40.0)

func doors_persist() -> void:
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	var unlock: Button = row.buttons["unlock"]
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 100, "doors": [{"dir": "e", "name": "gate", "state": "locked", "since": 1790000010}]})
	check(lit(unlock) and row.which.text == "east · gate · locked", "MMapper.Room.Door: the door is locked: \"%s\"" % row.which.text)
	later(120.0)
	calm("brave")
	check(lit(unlock) and row.which.text == "east · gate · locked",
		"two minutes and a change of the facts later it is still locked: the package's state, not a refusal's thirty seconds")
	var open: Array[String] = click(row.buttons["open"])
	check(open.is_empty() and notice.shown_text().begins_with(LOCKED_LINE), "Open at it is held by the rule, in MUME's words")
	later(5.0)
	for state: String in ["iced", "blocked", "molten", "broken"]:
		say(Protocol.MMAPPER_ROOM_DOOR, {"room": 100, "doors": [{"dir": "e", "name": "gate", "state": state, "since": 1790000020}]})
		later(60.0)
		check(row.which.text == "east · gate · " + state, "%s stays: \"%s\"" % [state, row.which.text])
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 100, "doors": [{"dir": "e", "name": "gate", "state": "closed", "since": 1790000030}]})
	check(not lit(unlock) and row.which.text == "east · gate", "until the package says otherwise: \"%s\"" % row.which.text)
	# The room left: MMapper begins every room afresh, and so does the client.
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 100, "doors": [{"dir": "e", "name": "gate", "state": "locked", "since": 1790000040}]})
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(row.which.text == "east · gate", "a room left and entered again: what was printed there before is not kept")
	# The package of a room may come before that room's Room.Info: it is kept by its `room`.
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 106, "doors": [{"dir": "e", "state": "locked", "since": 1790000050}]})
	check(row.which.text == "east · gate", "a package for another room says nothing of this one")
	enter("106", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	check(row.which.text == "east · gate · locked", "and is there when that room's Room.Info comes: \"%s\"" % row.which.text)

func a_typed_command() -> void:
	enter("107", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	sent.clear()
	var presses: int = row.sends
	# The player types `open gate e`: MMapper pairs MUME's answer with it and says both.
	doors.note_typed("open gate e")
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "open", "dir": "e", "reason": "door-locked", "text": LOCKED_LINE})
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 107, "doors": [{"dir": "e", "name": "gate", "state": "locked", "since": 1790000060}]})
	check(row.which.text == "east · gate · locked" and lit(row.buttons["unlock"]) and row.sends == presses and sent.is_empty(),
		"a typed command's result is on the row, with no press of the row's: \"%s\"" % row.which.text)
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 107, "doors": [{"dir": "e", "name": "gate", "state": "open", "since": 1790000070}]})
	say(Protocol.ROOM_UPDATE_EXITS, {"e": {"name": "gate", "flags": []}})
	check(row.which.text == "east · gate" and row.buttons["open"].modulate.a < 0.6, "and so is the door somebody opened from the other side")

func sides_and_names() -> void:
	# A door MMapper could give no side: the door of that name.
	enter("108", TWO, {"e": {"name": "gate", "flags": ["closed"]}, "u": {"name": "trapdoor", "flags": ["closed"]}})
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 108, "doors": [{"dir": "e", "since": 1790000080, "state": "closed"},
		{"name": "trapdoor", "since": 1790000081, "state": "blocked"}]})
	var states: Dictionary = {}
	for one: Dictionary in model.current_facts().doors:
		states[one["dir"]] = one["state"]
	check(states == {"east": "closed", "up": "blocked"}, "a door the package gives no side is the door of that name: %s" % [states])
	# A name MUME printed is taken where the map has none, and goes when the room is left.
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": 101, "doors": [{"dir": "s", "name": "oakdoor", "state": "closed", "since": 1790000090}]})
	check(row.which.text == "south · oakdoor" and str(model.current_facts().doors[0]["named_by"]) == "mume", "a name MUME printed is taken: \"%s\"" % row.which.text)
	check(click(row.buttons["open"]) == ["open oakdoor south"], "and used")
	later(5.0)
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	check(row.which.text == "south · exit", "it is forgotten with the room, as MMapper forgets it: \"%s\"" % row.which.text)
	# The name the player typed himself is his own, for the session.
	doors.note_typed("open hatch s")
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	enter("101", BARE, {"s": {"flags": ["closed"]}})
	check(row.which.text == "south · hatch", "a name the player typed stays his for the session")
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": []})
	check(row.which.text == "south · hatch", "an empty package (no `room`: the body's) leaves the map's door and his name")

func the_ice_door() -> void:
	say(Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "rows": [{"name": "burning hands", "knowledge": "Good", "mana": 30}], "complete": true})
	enter(ICE_ROOM, ICE, {"w": {"name": "door", "flags": ["closed"]}})
	var place: Button = row.place_buttons[0]
	check(not (place.visible and lit(place)), "the Backroom's door merely shut: \"Melt the ice\" is not lit")
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000100, "state": "iced"}]})
	check(place.visible and lit(place) and place.text == "Melt the ice" and row.which.text == "west · door · iced",
		"iced (MMapper.Room.Door): \"Melt the ice\" is lit: \"%s\" at \"%s\"" % [place.text, row.which.text])
	check(offered() == "Melt the ice", "and the strip offers it: \"%s\"" % offered())
	later(90.0)
	check(place.visible and lit(place), "and stays lit while the door stays iced")
	check(click(place) == ["cast 'burning hands' door"], "one press, one command")
	later(5.0)
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000110, "state": "iced"}]})
	check(place.visible and lit(place), "some of the ice melts down: still iced, still offered")
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000120, "state": "molten"}]})
	check(not place.visible and row.place_offer(0).is_empty() and row.which.text == "west · door · molten" and offered() != "Melt the ice",
		"molten: the offer is gone: \"%s\"" % row.which.text)
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000130, "state": "open"}]})
	say(Protocol.ROOM_UPDATE_EXITS, {"w": {"name": "door", "flags": []}})
	check(not place.visible and row.which.text == "west · door", "open: gone too")
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000140, "state": "iced"}]})
	say(Protocol.ROOM_UPDATE_EXITS, {"w": {"name": "door", "flags": ["closed"]}})
	check(place.visible and lit(place), "the door slams shut under ice again: offered again")

func the_mood_pill() -> void:
	enter("100", GATE, {"e": {"name": "gate", "flags": ["closed"]}})
	later(40.0)
	# Not in a fight: a mood change is sent at the first press.
	calm("berserk")
	sent.clear()
	badges.choose_mood("wimpy")
	check(sent == ["change mood wimpy"] and badges.waiting("mood"), "out of a fight the mood's click is sent at once: %s" % [sent])
	Answers.answer(badges)
	fight("berserk")
	check(not badges.waiting("mood"), "its own answer ends the wait")
	# Berserk in a fight: the rule holds the first press.
	sent.clear()
	badges.choose_mood("wimpy")
	look()
	check(sent.is_empty() and not badges.waiting("mood") and notice.shown_text() == "Berserk: no mood change in a fight" + ActionModel.AGAIN_WORDS,
		"berserk in a fight: the first press is held, and the line says why: \"%s\"" % notice.shown_text())
	clock_now += 2.0
	badges.choose_mood("wimpy")
	check(sent.is_empty(), "a press later than a second is held again")
	clock_now += 0.6
	badges.choose_mood("wimpy")
	look()
	check(sent == ["change mood wimpy"] and badges.waiting("mood") and badges.mood.disabled and badges.mood.modulate.a <= HudStyle.HELD_ALPHA + 0.01,
		"the second press within a second sends, and the pill waits: %s" % [sent])
	# The keys' step asks the same question.
	Answers.answer(badges)
	later(5.0)
	sent.clear()
	badges.press_mood(-1)
	check(sent.is_empty() and notice.shown_text().begins_with("Berserk"), "the mood's key is held like the click")
	clock_now += 0.5
	badges.press_mood(-1)
	check(sent == ["change mood aggressive"] and badges.waiting("mood"), "and sent by its second press: %s" % [sent])
	# MUME refuses: the wait ends at once, with its words.
	clock_now += 0.4
	say(Protocol.MMAPPER_CHAR_REFUSED, {"reason": "busy", "text": BUSY_LINE})
	check(badges.waiting("mood"), "a Refused event names no command, so the pill still waits")
	Answers.answer(badges, CommandLine.REFUSED, BUSY_LINE)
	badges.refresh()
	check(not badges.waiting("mood") and not badges.mood.disabled and notice.shown_text() == BUSY_LINE,
		"the refusal of its own line ends the pill's wait, with MUME's words: \"%s\"" % notice.shown_text())
	# The alertness has no rule against it: sent at the first press, in a fight too.
	later(40.0)
	sent.clear()
	say(Protocol.CHAR_VITALS, {"alertness": "normal"})
	badges.press_alertness()
	check(sent == ["change alertness paranoid"], "the alertness is asked too, and nothing holds it: %s" % [sent])
	Answers.answer(badges)

func the_letter() -> void:
	later(40.0)
	fight("normal", true)
	var ride: Button = letters.buttons["R"]
	sent.clear()
	ride.pressed.emit()
	look()
	check(sent.is_empty() and not letters.waiting("R") and notice.shown_text().begins_with("No way! You are fighting for your life!"),
		"R in a fight (lead): held by the rule, with MUME's line: \"%s\"" % notice.shown_text())
	clock_now += 0.5
	ride.pressed.emit()
	look()
	check(sent == ["lead"] and letters.waiting("R") and ride.disabled, "the second click within a second sends, and the letter waits: %s" % [sent])
	clock_now += 0.5
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "lead", "reason": "unwilling", "target": "A pack horse", "text": UNWILLING_LINE})
	Answers.answer(letters, CommandLine.REFUSED, UNWILLING_LINE)
	letters.refresh()
	check(not letters.waiting("R") and not ride.disabled and notice.shown_text() == UNWILLING_LINE,
		"the refusal of lead ends R's wait, with MUME's words: \"%s\"" % notice.shown_text())
	# Riding, no fight: lead is free, and MUME's refusal of a typed dismount ends the wait as well.
	later(40.0)
	calm("normal", true)
	sent.clear()
	ride.pressed.emit()
	look()
	check(sent == ["lead"] and letters.waiting("R"), "out of a fight R is sent at once")
	later(4.0)
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "dismount", "reason": "already", "text": "You are not riding."})
	check(letters.waiting("R"), "a refusal of somebody's typed dismount does not end it")
	Answers.answer(letters)

func nothing_by_itself() -> void:
	later(40.0)
	calm()
	sent.clear()
	var presses: int = row.sends + hud.smart.sends
	enter(ICE_ROOM, ICE, {"w": {"name": "door", "flags": ["closed"]}})
	say(Protocol.MMAPPER_ROOM_DOOR, {"room": int(ICE_ROOM), "doors": [{"dir": "w", "name": "door", "since": 1790000200, "state": "iced"}]})
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "open", "dir": "w", "reason": "door-iced", "text": "The ice layer is too thick and prevents you from reaching it."})
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "ride", "reason": "already", "text": "You are already riding."})
	later(3.0)
	check(sent.is_empty() and row.sends + hud.smart.sends == presses, "packages, refusals, a lit offer and time passing send nothing")

func movement_refusal_center_notice_checks() -> void:
	check(CombatFeed.refusal_notice("door-closed", "irongate") == "The irongate is closed", "door-closed names obstacle")
	check(CombatFeed.refusal_notice("door-closed") == "The way is closed", "door-closed falls back cleanly")
	check(CombatFeed.refusal_notice("exhausted") == "Too tired to move", "exhausted wording")
	check(CombatFeed.refusal_notice("cannot-ride") == "Can't ride there", "cannot-ride wording")
	check(CombatFeed.refusal_notice("no-exit") == "No way there", "no-exit wording")
	check(CombatFeed.refusal_notice("mount-exhausted") == "Mount is too tired", "mount-exhausted wording")
	var c := Contexts.new()
	c.ui.hud = hud
	c.ui.combat = director
	var flashed: Array[String] = []
	c.ui.host_flash = func(text: String) -> void: flashed.append(text)
	var hooks: Node = FightHooksScript.new()
	hooks.bind_contexts(c)
	root.add_child(hooks)
	director.step_refused.emit(CombatFeed.refusal_notice("door-closed", "irongate"))
	check(notice.shown_text() == "The irongate is closed", "step_refused shows on center ActionNotice: %s" % notice.shown_text())
	check(flashed.is_empty(), "step_refused does not call flash/status/Log: %s" % [flashed])
	check(notice.mouse_filter == Control.MOUSE_FILTER_IGNORE, "movement refusal notice is click-through")
	root.remove_child(hooks)
	hooks.ctx = null
	hooks.free()
	c.ui.hud = null
	c.ui.combat = null
