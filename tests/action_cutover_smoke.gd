# tier: fast
extends "res://tests/test_support.gd"

# The action model wired to the fight band (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules"), synthetic:
# a HUD alone under the root with its real bindings (hud.bindings; a key is answered by the resolver and its command
# done by the part the click reaches, tests/hud_keys_support.gd), the session's stores fed by hand as GMCP and MMapper packages,
# the model bound as the session binds it (Hud.bind_actions(); its facts from ActionFacts.gather() after each
# package, as SessionController.update_facts() does on the stores' signals), a clock of the test's own, and a send
# that records what would have gone to MUME. No map, no link, no world scene.
#
#   - assist while fighting: nothing sent, the line over the band says MUME's own words, a second press within a
#     second sends `assist ...`, a press 1.2 s later is blocked again; the key and the click are answered alike;
#   - flee is always sent, walking is always sent, lead while riding is sent;
#   - Hit at the one already fought is useless, and never goes without a target; at a member of the group it is
#     the friend block (step 2b): mashing sends nothing, a press after a pause sends;
#   - bashed: the slots are dimmed, and a press sends once, since MUME holds the command and runs it when the bash
#     ends (the line says so); by Char.Vitals and by MUME's lines (the bash, "Your head stops stinging."); Stand is
#     offered after it only when the position is sitting; a verified block that is not held (asleep) sends nothing;
#   - a useless answer (Hit at the one already fought, F1 with no target) sends once, with its quiet reason;
#   - the orders: no follower in the room dims the row in MUME's words; a refusal MUME gave is learnt and blocks
#     the orders until a fact changes (a follower arrives) or it grows old;
#   - the line: one at a time, gone after its seconds, a right click reports the block (one line to the file);
#   - nothing is ever sent without a press, across a scripted fight;
#   - the facts: what gather() and about() say from the stores.
#
#   ./run.sh --headless --script tests/action_cutover_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const Keys = preload("res://tests/hud_keys_support.gd")
const ASSIST_WORDS: String = "No way! You are fighting for your life!"
const NO_FOLLOWERS: String = "You have no loyal subjects here."
const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true}

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0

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
var bar: TargetBar
var orders: OrderBar
var skills: ActionButtons
var spells: ActionButtons

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
	return true

## One package to everything that reads it, as the link would hand it out; then the facts, as the session does.
func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	tell()

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects))
	bar.refresh()
	orders.refresh()

## Nothing waits for MUME any more: the next press is taken.
func answered() -> void:
	Answers.answer(bar)
	Answers.answer(orders)
	bar.refresh()
	orders.refresh()

## A chord pressed: the command it is bound to, done; what it sent.
func key(chord: String, _unicode: int = 0) -> Array[String]:
	sent.clear()
	Keys.press(hud, chord)
	await settle(1)
	return sent.duplicate()

func act(action: Callable) -> Array[String]:
	sent.clear()
	action.call()
	return sent.duplicate()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	return sent.duplicate()

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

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
	bar = hud.target
	orders = hud.orders
	skills = hud.skill_buttons
	spells = hud.spell_buttons
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	# The slots show the character's own skills in the game; here the placeholder list is given by hand.
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = func() -> float: return clock_now
	model.report_path = test_path("action_cutover_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	notice = hud.notice()
	notice.clock = model.clock

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	hud.bindings.lay([fixture_layer("input/fight_keys.txt")])
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null})
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 7, "name": "a big orc", "type": "npc"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": 21},
	])
	await settle(2)
	await the_assist()
	await the_fight_line()
	await bashed()
	await the_orders()
	await the_line()
	await nothing_by_itself()
	the_facts()
	hud.queue_free()
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: the action model wired: the band, the slots, the orders and their keys ask before they send")
	end_test(0)

# -- Assist ---------------------------------------------------------------------------------------

func the_assist() -> void:
	check(hud.get_node_or_null("FightKeys") != null and bar.model == model and skills.model == model and spells.model == model
		and orders.model == model and notice.model == model, "one model, bound to the line, the slots, the orders and the notice")
	check(bar.assist_ally().get("word", "") == "gandalf", "idle, the leader fighting: Assist names him")
	check(act(bar.press_assist) == ["assist gandalf"] and notice.shown_text().is_empty(), "and a click sends it, with nothing to say")
	answered()
	# In a fight of one's own.
	say("Char.Vitals", {"position": "fighting", "opponent": "a big orc"})
	say("Room.Chars.Update", {"id": 7, "fighting": "you"})
	director.targets.select(7)
	await settle(2)
	check(str(model.state_of(&"assist", null, {"kind": "ally"})["status"]) == "blocked", "fighting: Assist is blocked and still takes the press")
	var by_key: Array[String] = await key("F4")
	check(by_key.is_empty() and not bar.waiting("assist"), "F4 while fighting sends nothing, and nothing waits: %s" % [by_key])
	check(notice.shown_text() == ASSIST_WORDS + ActionModel.AGAIN_WORDS and notice.visible,
		"the line over the band says why, in MUME's words, and how to send anyway: %s" % notice.shown_text())
	clock_now += 0.5
	var again: Array[String] = await key("F4")
	check(again == ["assist gandalf"] and bar.waiting("assist") and notice.shown_text() == ASSIST_WORDS + ActionModel.ANYWAY_WORDS,
		"a second press within a second sends anyway: %s, %s" % [again, notice.shown_text()])
	answered()
	clock_now += 1.2
	check((await key("F4")).is_empty(), "a press 1.2 s later is a first press again: nothing sent")
	clock_now += 1.2
	var by_click: Array[String] = act(bar.press_assist)
	check(by_click.is_empty() and notice.shown_text() == ASSIST_WORDS + ActionModel.AGAIN_WORDS, "the click is answered as the key: nothing, the same words")
	clock_now += 0.4
	check((await key("F4")) == ["assist gandalf"], "and the key within a second of the click sends: one action, whichever pressed")
	answered()
	clock_now += 5.0

# -- The fight line: flee, hit, walking, lead ---------------------------------------------------------

func the_fight_line() -> void:
	check(click(bar.flee) == ["flee"] and click(bar.flee) == ["flee"], "Flee is sent when fighting, every press")
	say("Char.Vitals", {"position": "resting"})
	check(str(model.state_of(&"flee")["status"]) == "blocked" and click(bar.flee) == ["flee"] and bar.flee.modulate.a < 1.0,
		"and even where a rule blocks it (resting): dimmed, and sent all the same")
	say("Char.Vitals", {"position": "fighting"})
	var pinned: ActionFacts = model.current_facts()
	check(pinned.pinned == ActionFacts.YES and str(model.state_of(&"move.north")["status"]) == "blocked" and model.press(&"move.north")
		and model.press(&"move.north"), "walking is always sent, pinned or not")
	var hit: Array[String] = act(bar.press_hit)
	check(hit.size() == 1 and hit[0].begins_with("kill ") and hit[0].ends_with("orc"), "Hit at the figure picked is sent: %s" % [hit])
	var opponent: Dictionary = {"id": 7, "kind": "creature", "opponent": true, "engaged": true}
	check(str(model.state_of(&"attack", null, opponent)["status"]) == "useless" and model.press(&"attack", opponent)
		and str(model.last_notice["line"]) == "You're already fighting!" and bool(model.last_notice["sent"]),
		"Hit at the one already fought is useless, no block: sent on the first press, MUME's words alone on the line")
	var nobody: Dictionary = {"kind": "none"}
	check(str(model.state_of(&"attack", null, nobody)["status"]) == "useless" and model.press(&"attack", nobody)
		and not str(model.last_notice["line"]).contains(ActionModel.AGAIN_WORDS), "F1 with no target is useless too: a bare kill is sent, MUME asks whom")
	clock_now += 2.0
	director.targets.select(21)
	bar.refresh()
	# Step 2b: a member of the group is a friend. Hit is no longer dead on one (it was disabled): the press is the
	# model's to stop, and only a deliberate second press, after a pause, attacks.
	check(act(bar.press_hit).is_empty() and bar.hit_about()["kind"] == "ally" and bool(bar.hit_about()["friend"])
		and str(model.last_notice["line"]) == "Friend: Gandalf" + ActionModel.PAUSE_WORDS,
		"at a member of the group Hit sends nothing and says whose friend: '%s'" % str(model.last_notice.get("line", "")))
	var mashed: Array[String] = []
	for press: int in range(10):
		clock_now += 0.1
		mashed.append_array(act(bar.press_hit))
	check(mashed.is_empty(), "ten presses in a second send nothing: %s" % [mashed])
	clock_now += 0.6
	check(act(bar.press_hit) == ["kill gandalf"], "a press after a pause of 0.6 s sends once")
	clock_now += 3.0
	director.targets.select(7)
	# Lead while riding (the user: "already implemented in MUME").
	say("Char.Vitals", {"position": "standing", "opponent": null, "ride": true})
	say("Room.Chars.Update", {"id": 7, "fighting": null})
	check(model.current_facts().riding == ActionFacts.YES and str(model.state_of(&"lead")["status"]) == "available" and model.press(&"lead"),
		"lead while riding is available, and sent")
	say("Char.Vitals", {"ride": false})
	clock_now += 5.0

# -- Bashed: the slots ------------------------------------------------------------------------------

func bashed() -> void:
	say("Char.Vitals", {"position": "fighting", "opponent": "a big orc"})
	say("Room.Chars.Update", {"id": 7, "fighting": "you"})
	await settle(2)
	var all: Array = skills.get_children() + spells.get_children()
	check(not skills.dimmed and all.all(func(b: Button) -> bool: return not b.disabled) and not (await key("1", 49)).is_empty(),
		"fighting, on the feet: the slots are lit and slot 1 sends: %s" % [sent])
	hud.get_node("FightKeys").set("armed", {})
	say("Char.Vitals", {"bashed": true})
	await settle(2)
	check(skills.dimmed and spells.dimmed and all.all(func(b: Button) -> bool:
		return not b.disabled and is_equal_approx(b.modulate.a, ActionNotice.BLOCKED_ALPHA)), "bashed: every slot is dimmed, and still takes the press")
	# Held, not blocked: MUME keeps a command typed while bashed and runs it when the bash ends.
	var by_key: Array[String] = await key("1", 49)
	check(by_key.size() == 1 and by_key[0].begins_with("bash") and notice.shown_text() == "Bashed: MUME runs it when the bash ends"
		and bool(model.last_notice["sent"]) and bool(model.last_notice["held"]),
		"a slot pressed while bashed sends once, and the line says what MUME will do: %s, %s" % [by_key, notice.shown_text()])
	check(click(spells.buttons[spells.place_named("armour")]) == ["cast 'armour'"] and click(skills.buttons[skills.place_named("kick")]).size() == 1
		and not notice.shown_text().contains(ActionModel.AGAIN_WORDS), "by click as by key, one command a press, no 'press again'")
	check(str(model.state_of(&"stand")["status"]) == "blocked" and bool(model.state_of(&"stand")["held"]), "Stand while bashed is held too")
	check(click(bar.flee) == ["flee"], "a flee is sent while bashed: MUME keeps it")
	hud.get_node("FightKeys").set("armed", {})
	# A verified block that is not held still stops the first press.
	say("Char.Vitals", {"bashed": false, "position": "sleeping"})
	await settle(2)
	clock_now += 5.0
	check(click(spells.buttons[spells.place_named("armour")]).is_empty() and notice.shown_text() == "In your dreams, or what?" + ActionModel.AGAIN_WORDS,
		"asleep: a cast sends nothing the first time: %s" % notice.shown_text())
	clock_now += 0.3
	check(click(spells.buttons[spells.place_named("armour")]) == ["cast 'armour'"], "the same slot again within a second sends anyway")
	hud.get_node("FightKeys").set("armed", {})
	say("Char.Vitals", {"position": "fighting"})
	say("Char.Vitals", {"bashed": false})
	await settle(2)
	check(not skills.dimmed and not spells.dimmed, "the bash over: lit again")
	check(str(model.state_of(&"stand")["status"]) == "useless", "on the feet after the bash: Stand is not offered (already up)")
	say("Char.Vitals", {"position": "sitting"})
	var stand: Dictionary = model.state_of(&"stand")
	check(str(stand["status"]) == "available" and str(stand["rule"]) == "stand.down", "stuck sitting after it: Stand is offered")
	say("Char.Vitals", {"position": "fighting"})
	# The same by MUME's own lines, where Char.Vitals does not say it.
	clock_now += 5.0
	check(model.heard("A big orc sends you sprawling with a powerful bash.") and "bashed" in model.active_states(), "MUME's line begins the bash")
	await settle(2)
	check(skills.dimmed and (await key("2", 50)).size() == 1 and notice.shown_text().begins_with("Bashed: MUME runs it"),
		"the slots dim on it, and a press is sent for MUME to keep")
	hud.get_node("FightKeys").set("armed", {})
	check(model.heard("Your head stops stinging.") and model.active_states().is_empty(), "and its end line ends it")
	await settle(2)
	clock_now += 5.0
	check(not skills.dimmed and not (await key("2", 50)).is_empty(), "lit again, and slot 2 sends: %s" % [sent])
	hud.get_node("FightKeys").set("armed", {})
	say("Char.Vitals", {"position": "standing", "opponent": null})
	say("Room.Chars.Update", {"id": 7, "fighting": null})
	director.targets.select(-1)
	clock_now += 5.0

# -- The orders -------------------------------------------------------------------------------------

func the_orders() -> void:
	say("Group.Set", [GANDALF, TESTER, npc(30, "a mother eagle", {"label": "one"})])
	say("Room.Chars.Add", {"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]})
	await settle(2)
	var assist: Button = orders.buttons["assist"]
	check(orders.visible and model.current_facts().followers_here == ActionFacts.YES and not assist.disabled and is_equal_approx(assist.modulate.a, 1.0),
		"a follower in the room: the orders are lit")
	check(click(assist) == ["order followers assist"], "and one is sent")
	answered()
	# Nobody of them here.
	say("Group.Update", {"id": 30, "mapid": 200})
	await settle(2)
	check(model.current_facts().followers_here == ActionFacts.NO and not assist.disabled and is_equal_approx(assist.modulate.a, ActionNotice.BLOCKED_ALPHA)
		and orders.mode.text == NO_FOLLOWERS, "the follower elsewhere: the orders are dimmed, not disabled, and the pill says MUME's words: %s" % orders.mode.text)
	var by_key: Array[String] = await key("Ctrl+F1")
	check(by_key.is_empty() and notice.shown_text() == NO_FOLLOWERS + ActionModel.AGAIN_WORDS, "Ctrl+F1 sends nothing, and the line says why: %s" % notice.shown_text())
	clock_now += 0.5
	check(click(assist) == ["order followers assist"], "the click within a second sends anyway: the key and the click are one action")
	answered()
	clock_now += 5.0
	say("Group.Update", {"id": 30, "mapid": 100})
	await settle(2)
	check(is_equal_approx(assist.modulate.a, 1.0) and orders.mode.text == OrderBar.ALL_TEXT, "the follower back: lit, and the pill says whom again")
	# A refusal MUME gives is learnt: by MMapper.Char.Refused after the press.
	check(click(orders.buttons["stand"]) == ["order followers stand"], "an order goes")
	answered()
	clock_now += 0.4
	model.refused_event({"action": "order", "reason": "no-target", "text": NO_FOLLOWERS})
	check(str(model.state_of(&"order.assist")["status"]) == "blocked" and bool(model.state_of(&"order.assist")["learnt"]),
		"MUME answers that nobody is here: learnt")
	await settle(2)
	clock_now += 2.0
	# Since 2026-10-02 the row goes (it stood dimmed with MUME's sentence on its pill): nobody here takes orders.
	check(not orders.visible and click(assist).is_empty() and click(orders.buttons["rest"]).is_empty(),
		"every order is blocked, whichever was refused, and the row is out of sight")
	check(model.contradictions.size() == 1 and str(model.contradictions[0]["line"]) == NO_FOLLOWERS, "and the contradiction is counted, for correcting the rules")
	clock_now += 5.0
	# Until a fact changes: a follower arrives.
	say("Group.Add", npc(31, "a black wolf", {"label": "two"}))
	say("Group.Update", {"id": 31, "mapid": 200})
	say("Group.Update", {"id": 30, "mapid": 200})
	say("Group.Update", {"id": 30, "mapid": 100})
	await settle(2)
	check(str(model.state_of(&"order.assist")["status"]) == "available" and orders.visible and click(assist) == ["order followers assist"],
		"a follower arrives (the facts changed): the row is back and the orders are free again")
	answered()
	# Or as the session takes MMapper's reply to an order typed by hand; and it grows old.
	model.refused(&"order", NO_FOLLOWERS)
	check(click(orders.buttons["rest"]).is_empty(), "the reply to an order typed by hand blocks them the same")
	clock_now += model.refusal_seconds + 1.0
	model.tick()
	check(click(orders.buttons["rest"]) == ["order followers rest"], "and after 30 s the rules decide again")
	answered()
	say("Group.Set", [GANDALF, TESTER])
	say("Room.Chars.Remove", 41)
	clock_now += 5.0

# -- The line, and the report -----------------------------------------------------------------------

func the_line() -> void:
	say("Char.Vitals", {"position": "fighting", "opponent": "a big orc"})
	say("Room.Chars.Update", {"id": 7, "fighting": "you"})
	await settle(2)
	check(act(bar.press_assist).is_empty() and notice.shown_text().begins_with(ASSIST_WORDS), "a block stands on the line")
	say("Char.Vitals", {"bashed": true})
	clock_now += 0.1
	check(click(skills.buttons[skills.place_named("kick")]).size() == 1 and notice.shown_text().begins_with("Bashed"), "the next one replaces it: one line")
	say("Char.Vitals", {"bashed": false})
	var before: int = model.reports.size()
	var path: String = model.report_path
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	notice._gui_input(right)
	var written: String = FileAccess.get_file_as_string(path)
	check(model.reports.size() == before + 1 and written.contains("wrong block?") and written.contains("action=kick") and written.contains("rule=bashed.held"),
		"a right click on the line reports the block it shows: one line in the file: %s" % written.strip_edges())
	check(notice.shown_text() == ActionNotice.REPORTED_TEXT and not notice.report(), "the line says reported, and is not reported again")
	clock_now += ActionNotice.REPORTED_SECONDS + 0.1
	notice.refresh()
	check(notice.shown_text().is_empty() and not notice.visible, "and is gone")
	clock_now += 2.0
	act(bar.press_assist)
	clock_now += ActionNotice.SHOW_SECONDS + 0.1
	notice.refresh()
	check(notice.shown_text().is_empty() and not notice.visible and not notice.report(), "a reason stands for its seconds, then goes; nothing to report then")
	clock_now += 5.0

# -- Nothing by itself ------------------------------------------------------------------------------

func nothing_by_itself() -> void:
	sent.clear()
	var before: int = model.revision
	for step: Array in [
		["Char.Vitals", {"position": "standing", "opponent": null, "hp": 90}],
		["Room.Chars.Add", {"id": 9, "name": "a wolf", "type": "npc"}],
		["Room.Chars.Update", {"id": 9, "fighting": "you"}],
		["Char.Vitals", {"position": "fighting", "opponent": "a wolf", "opponent-hits": "fine"}],
		["MMapper.Combat.Event", {"kind": "blow", "actor": "a wolf", "target": "you", "outcome": "hit"}],
		["Room.Chars.Update", {"id": 21, "fighting": 9}],
		["MMapper.Combat.Event", {"kind": "assist", "actor": "Gandalf", "target": "you"}],
		["Char.Vitals", {"bashed": true, "hp": 20}],
		["MMapper.Combat.Event", {"kind": "bash", "actor": "a wolf", "target": "you"}],
		["Char.Vitals", {"bashed": false, "position": "sitting"}],
		["Group.Update", {"id": 2, "hp": 5}],
		["Char.Vitals", {"hp": 4}],
		["MMapper.Combat.Event", {"kind": "refused", "detail": "fighting", "actor": "you"}],
		["Char.Vitals", {"position": "standing", "opponent": null}],
		["Room.Chars.Remove", 9],
	]:
		say(str(step[0]), step[1])
		model.heard("A wolf sends you sprawling with a powerful bash.")
		model.heard(ASSIST_WORDS)
		model.heard("Your head stops stinging.")
		clock_now += 0.7
		model.tick()
		await settle(2)
	check(sent.is_empty() and model.revision > before, "a fight, a bash, the wimpy passed, refusals heard: nothing is sent without a press: %s" % [sent])

# -- The facts --------------------------------------------------------------------------------------

func the_facts() -> void:
	say("Char.Vitals", {"position": "fighting", "opponent": "a big orc", "hp": 90, "mp": 0})
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 7, "name": "a big orc", "type": "npc", "fighting": "you"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": 21},
		{"id": 30, "name": "*Grishnakh*", "type": "enemy"},
	])
	var facts: ActionFacts = model.current_facts()
	check(facts.position == "fighting" and facts.fighting == ActionFacts.YES and facts.pinned == ActionFacts.YES
		and facts.ally_fighting == ActionFacts.YES and facts.in_group == ActionFacts.YES and facts.exhausted == ActionFacts.YES
		and facts.bashed == ActionFacts.NO, "the facts said: %s" % facts.said())
	check(facts.place.is_empty() and facts.exits.is_empty() and facts.dark == ActionFacts.UNSAID and facts.mount_here == ActionFacts.UNSAID
		and facts.fleeing == ActionFacts.UNSAID and facts.silenced == ActionFacts.UNSAID and facts.leader_here == ActionFacts.UNSAID,
		"and left unsaid: the place, the exits, the light, a mount to take, a flee under way, the effects while nobody told of them, the leader")
	check(ActionFacts.about(chars, group, 21, 7) == {"id": 21, "kind": "ally", "fighting": true, "title": "Gandalf", "friend": true, "anger": false,
			"opponent": false, "engaged": false, "attacked": true},
		"a member of the group who is being fought: %s" % [ActionFacts.about(chars, group, 21, 7)])
	check(ActionFacts.about(chars, group, 7, 7) == {"id": 7, "kind": "creature", "fighting": true, "title": "Big orc", "friend": false, "anger": false,
			"opponent": true, "engaged": true},
		"the opponent: %s" % [ActionFacts.about(chars, group, 7, 7)])
	check(ActionFacts.about(chars, group, 30, -2) == {"id": 30, "kind": "player", "fighting": false, "title": "Grishnakh", "friend": false, "anger": false} and ActionFacts.about(chars, group, -1) == {"kind": "none"},
		"a player with the opponent unknown says nothing of it; nobody is none")
	say("Room.Chars.Set", [])
	check(model.current_facts().pinned == ActionFacts.UNSAID, "an empty room says nothing of who is on the player")
