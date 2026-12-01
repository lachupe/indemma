# tier: fast
extends "res://tests/test_support.gd"

# The warning before a room that takes no mounts (TODO 8.13 step 3; the user, 2026-10-01: "Riding in a fight is OK;
# only entering a noride room is a problem"), synthetic: a HUD alone under the root, the session's stores fed by
# hand, the action model bound as the session binds it, a clock of the test's own, and a send that does what
# CommandSink.send() does with a line (tells the model, ActionModel.line_sent(), and sends it) and
# records it. The map's word on riding is handed to the facts as the session hands it (ActionFacts.gather()'s
# `riding`, SessionController.riding_here()): the `ridable` field of the body's room and of the room behind each exit,
# RIDABLE, NOT_RIDABLE or none (ADR 0169: Indemma's own map, not MMapper's).
#
#   - the facts: the room's `ridable`, each exit's, and `noride` among the flags of an exit into a room that takes
#     no mounts; no word says nothing;
#   - riding beside such an exit: the smart panel's small alternative "Dismount · no riding east", which sends `lead`
#     (it dismounts and keeps the mount; the rules' row lead.riding), one command for one press;
#   - walking that way while riding: the step is sent, and the reason line says "No riding there: dismount first";
#     any other way is sent with no warning;
#   - a way the map does not flag: no warning, until MUME refuses the ride (MMapper.Char.Refused `move` `noride`
#     with its `dir`, or, with none, the step just sent); then it is known for that room
#     and that way, for the session, and for no other room; both ways of hearing one refusal count once;
#   - on foot: no offer and no warning; in a fight: no Dismount offer (riding in a fight is fine);
#   - nothing is ever sent without a press: no package, refusal or passing of time dismounts.
#
#   ./run.sh --headless --script tests/noride_warning_smoke.gd

const OOPS: String = "Oops! You cannot go there riding!"
const WARNING: String = "No riding there: dismount first"
const OFFER: String = "Dismount · no riding east"
## A stable: north may be ridden into, east may not, and the map does not say of down. No exit west.
const STABLE: Dictionary = {"here": "RIDABLE", "ways": {"down": "", "east": "NOT_RIDABLE", "north": "RIDABLE"}}
## A room of which the map says nothing.
const PLAIN: Dictionary = {"here": "", "ways": {"west": "", "east": ""}}

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "1"
var position: Dictionary = {}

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
var panel: SmartPanel

func _initialize() -> void:
	call_deferred("run")

## A line on its way to MUME, as CommandSink.send() takes it: the model is told, and the line goes.
func record(text: String) -> bool:
	model.line_sent(text)
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	if package == Protocol.MMAPPER_CHAR_REFUSED:
		model.refused_event(payload as Dictionary)
	tell()

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": room, "riding": position}))
	panel.refresh()

## The body stands in room `id`, of which the map says `payload` of riding.
func stand_in(id: String, payload: Dictionary) -> void:
	room = id
	position = payload
	tell()

func ride(on: bool, opponent: Variant = null) -> void:
	say(Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mp": 90, "maxmp": 100, "mana": 90, "maxmana": 100, "mood": "normal",
		"position": "fighting" if opponent != null else "standing", "opponent": opponent, "ride": on})

## The step a movement key sends (Navigator.move_key() sends the direction through send_to_mume()).
func walk(direction: String) -> Array[String]:
	sent.clear()
	notice.say("")
	record(direction)
	panel.refresh()
	return sent.duplicate()

func later(seconds: float) -> void:
	clock_now += seconds
	model.tick()
	panel.refresh()

## The small alternatives as they read.
func alternatives() -> Array[String]:
	var found: Array[String] = []
	for button: Button in panel.alts:
		if button.visible:
			found.append(button.text)
	return found

func dismount_at() -> int:
	for index: int in range(panel.shown_alts.size()):
		if str(panel.shown_alts[index]["row"]) == "noride.lead":
			return index
	return -1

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
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	panel = hud.smart
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("noride_warning_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	hud.set_band_panel_shown(true) # off as shipped, and the panel on the band is what is tested here
	notice = hud.notice()
	notice.clock = now

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say(Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10})
	ride(true)
	await settle(2)
	the_facts()
	the_offer()
	await the_layout()
	walking()
	learnt_from_mume()
	the_event_without_dir()
	on_foot()
	in_a_fight()
	nothing_by_itself()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: the noride warning: the ridable facts from the map, Dismount (lead) offered beside a room that takes no mounts, the step sent and warned of, MUME's refusal learnt per room and way (the event, counted once), nothing on foot, no offer in a fight, nothing without a press")
	end_test(0)

func the_facts() -> void:
	stand_in("1", STABLE)
	var facts: ActionFacts = model.current_facts()
	check(facts.ridable == ActionFacts.YES and facts.exit_ridable == {"down": ActionFacts.UNSAID, "east": ActionFacts.NO, "north": ActionFacts.YES},
		"the room's ridable and each exit's, as plain facts: %s %s" % [facts.ridable, facts.exit_ridable])
	check(facts.ahead("east") == PackedStringArray(["noride"]) and facts.ahead("north").is_empty() and facts.ahead("down").is_empty()
		and not "noride" in facts.place, "an exit into a room that takes no mounts carries `noride`; null says nothing")
	var east: Dictionary = model.state_of(&"move.east")
	check(east["rule"] == "move.noride" and east["offer"] == "lead" and model.may_send(&"move.east"),
		"the rule holds of that step, offers lead, and the step is still sent")
	check(model.noride_ways() == PackedStringArray(["east"]), "the ways that cannot be ridden: %s" % [model.noride_ways()])
	# A room that takes no mounts itself: `noride` is in its place.
	var indoors: ActionFacts = ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": "3", "riding": {"here": "NOT_RIDABLE", "ways": {}}})
	check(indoors.ridable == ActionFacts.NO and "noride" in indoors.place, "a room that takes none says so of itself")
	# A room and exits of which the map says nothing (null): nothing said, no way flagged.
	var plain: ActionFacts = ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": "5", "riding": PLAIN})
	check(plain.ridable == ActionFacts.UNSAID and plain.exit_ridable == {"west": ActionFacts.UNSAID, "east": ActionFacts.UNSAID}
		and model.noride_ways(plain).is_empty(), "no word for the room and its exits says nothing: %s" % [plain.exit_ridable])

func the_offer() -> void:
	sent.clear()
	check(OFFER in alternatives() and dismount_at() >= 0, "riding beside a room that takes no mounts: \"%s\" among %s" % [OFFER, alternatives()])
	check(panel.large_text() != "Dismount" and not bool(panel.shown_large.get("row", "") == "noride.lead"),
		"a small alternative, never the large button: \"%s\"" % panel.large_text())
	check(sent.is_empty(), "showing it sent nothing")
	var at: int = dismount_at()
	panel.alts[at].pressed.emit()
	panel.refresh()
	check(sent == ["lead"] and panel.sends == 1, "its press sends `lead`, one command: %s" % [sent])
	panel.alts[at].pressed.emit()
	check(sent == ["lead"], "and not twice while MUME has not answered")
	# MUME answers: the character is down, the mount follows. The offer is gone.
	ride(false)
	check(dismount_at() < 0 and not OFFER in alternatives(), "once the character is down the offer is gone: %s" % [alternatives()])
	ride(true)
	later(6.0)

func the_layout() -> void:
	await settle(3)
	hud.layout()
	await settle(2)
	var at: int = dismount_at()
	check(at >= 0, "the offer stands")
	if at < 0:
		return
	var button: Button = panel.alts[at]
	var font: Font = button.get_theme_font("font")
	var wanted: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, button.get_theme_font_size("font_size")).x
	check(button.size.x >= wanted and panel.get_global_rect().end.x <= hud.bars.get_global_rect().end.x + 1.0,
		"its button is wide enough for its words (%d of %d), inside the band" % [int(button.size.x), int(wanted)])

func walking() -> void:
	check(walk("east") == ["east"] and notice.shown_text() == WARNING, "riding east: the step is sent, and the line says \"%s\"" % notice.shown_text())
	check(model.last_notice.get("rule") == "move.noride" and bool(model.last_notice.get("sent")), "the warning is the rule's, and says the step went")
	check(walk("north") == ["north"] and notice.shown_text().is_empty(), "north may be ridden: sent, no warning")
	check(walk("e") == ["e"] and notice.shown_text() == WARNING, "the letter typed is the same step")
	check(walk("down") == ["down"] and notice.shown_text().is_empty(), "down, of which the map says nothing: sent, no warning")
	check(walk("look") == ["look"] and notice.shown_text().is_empty(), "a line that is no step is no step")

func learnt_from_mume() -> void:
	later(5.0)
	var heard: int = model.refusals_heard
	check(not model.noride_learnt("1", "down"), "nothing is known of down yet")
	walk("down")
	clock_now += 0.4
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "move", "dir": "d", "reason": "noride", "text": OOPS})
	check(model.noride_learnt("1", "down") and model.noride_ways() == PackedStringArray(["east", "down"]) and notice.shown_text() == OOPS,
		"MUME's refusal teaches it, and its words stand on the line: %s, \"%s\"" % [model.noride_ways(), notice.shown_text()])
	check(model.refusals_heard == heard + 1, "the event is one refusal")
	panel.refresh()
	check("Dismount · no riding east, down" in alternatives(), "the offer names both ways: %s" % [alternatives()])
	later(5.0)
	check(walk("down") == ["down"] and notice.shown_text() == WARNING, "the next step down is warned of, and sent")
	# For that room and that way only, and for the session.
	stand_in("5", PLAIN)
	check(model.noride_ways().is_empty() and walk("down") == ["down"] and notice.shown_text().is_empty(), "another room's down is not this one's")
	stand_in("1", STABLE)
	later(300.0)
	check(model.noride_ways() == PackedStringArray(["east", "down"]), "back in the stable it is still known, minutes later")
	# The line that may only be the terrain's chance is not kept as a flag of the room.
	walk("north")
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "move", "dir": "n", "reason": "noride", "text": "It's too difficult to ride here."})
	check(not model.noride_learnt("1", "north"), "\"It's too difficult to ride here.\" is not learnt as the room's flag")

func the_event_without_dir() -> void:
	# A refusal that names no side, and a map that says nothing: the step just sent is the one meant.
	later(5.0)
	stand_in("5", PLAIN)
	var heard: int = model.refusals_heard
	check(walk("west") == ["west"] and notice.shown_text().is_empty(), "west is not flagged: sent, no warning")
	clock_now += 0.5
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "move", "reason": "noride", "text": OOPS})
	check(model.noride_learnt("5", "west") and not model.noride_learnt("5", "east"),
		"MUME's refusal after the step teaches that way of that room")
	check(model.refusals_heard == heard + 1, "counted once")
	later(1.0)
	panel.refresh()
	check("Dismount · no riding west" in alternatives() and walk("west") == ["west"] and notice.shown_text() == WARNING,
		"and from then on it is offered and warned of: %s" % [alternatives()])
	# The line long after any step teaches nothing.
	later(10.0)
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "move", "reason": "noride", "text": "You cannot ride there."})
	check(not model.noride_learnt("5", "east"), "the refusal with no step just sent teaches nothing")

func on_foot() -> void:
	later(5.0)
	stand_in("1", STABLE)
	ride(false)
	check(model.noride_ways().is_empty() and dismount_at() < 0, "on foot: no offer: %s" % [alternatives()])
	check(walk("east") == ["east"] and notice.shown_text().is_empty(), "and no warning: the step is just sent")
	# Nobody has said whether the character rides: nothing either.
	modes.clear()
	vitals.clear()
	say(Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing", "opponent": null})
	check(model.noride_ways().is_empty() and walk("east") == ["east"] and notice.shown_text().is_empty(), "nor while MUME has not said the character rides")

func in_a_fight() -> void:
	later(5.0)
	ride(true)
	check(dismount_at() >= 0, "riding again, the offer is back")
	ride(true, "an orc")
	check(dismount_at() < 0 and not OFFER in alternatives(), "in a fight: no Dismount offer (riding in a fight is fine): %s" % [alternatives()])
	ride(true)

func nothing_by_itself() -> void:
	later(5.0)
	sent.clear()
	var presses: int = panel.sends
	stand_in("5", PLAIN)
	stand_in("1", STABLE)
	say(Protocol.MMAPPER_CHAR_REFUSED, {"action": "move", "dir": "e", "reason": "noride", "text": OOPS})
	later(30.0)
	panel.refresh()
	check(sent.is_empty() and panel.sends == presses and dismount_at() >= 0, "the offer standing, MUME's refusals and time passing send nothing: no dismount by itself")
