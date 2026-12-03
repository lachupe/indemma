# tier: fast
extends "res://tests/test_support.gd"

# The followers' order bar (OrderBar, TODO 12.0), synthetic: a HUD alone under the root, the group, the room and
# the fight fed by hand as GMCP and MMapper packages, a send that records what would have gone to MUME, and the
# bar's clock in the test's hand. No map, no link.
#
#   - hidden without a follower to order with the player: out of the game, with only a mount (ridden or led, in the
#     group or by the package's kind), with one of unknown kind outside the group, with every follower lost, and
#     after MUME's "You have no loyal subjects here." until a follower arrives; a row of its own over the
#     fight row, inside the band;
#   - the exact command of every button: to all (`order followers ...`) and to one (`order <label> ...`), with a
#     target and without, "Rescue me" naming the player's own character; never a bare `order`;
#   - the pill says whom the orders go to, and a click on it goes back to all;
#   - a follower without a label: the first button reads "Label it" and sends `label <keyword> <next free word>`,
#     the others send nothing; nothing where the figure is not known to be the follower's;
#   - the wait: a button pressed fades and takes no press until its answer -- a follower's assist, rescue, bash or
#     flight in MMapper.Combat.Event, a follower's position in Room.Chars or Group, the target's or a follower's
#     `fighting`, the label arriving -- or five seconds;
#   - nothing is sent while every follower addressed is known to be in another room;
#   - Open and Close only while the bar can ask for the room's door word and the room has a door;
#   - MMapper's followers package (FollowersState): a follower that is not in the group is ordered with the others,
#     and picked it gets "Group it" (`group <keyword>`) on the first button; MUME's answer to an order ends the
#     button's wait at once -- ok, failed (the refusing follower's line flashes), none-here ("no followers here" on
#     the pill for two seconds), syntax and asleep (the pill says so); the package's `here` disables the orders
#     when every follower addressed is lost. Before it arrives nothing is different (the_waits() runs without it).
#
#   ./run.sh --headless --script tests/order_bar_smoke.gd

var failed: bool = false
var sent: Array[String] = []
## Everything that went to MUME in the whole run.
var everything: Array[String] = []
var accept: bool = true
var playing: bool = false
var time: float = 100.0

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var column: GroupFrames
var bar: OrderBar

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	if accept:
		sent.append(text)
		everything.append(text)
	return accept

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()

## What a click on the button of `key` sends; the wait it began is ended, unless `keep`.
func click(key: String, keep: bool = false) -> Array[String]:
	sent.clear()
	(bar.buttons[key] as Button).pressed.emit()
	var went: Array[String] = sent.duplicate()
	if not keep:
		bar.pending.clear()
		bar.refresh()
	return went

## What every button sends, in the bar's order: one entry each, "" for a button that sends nothing.
func every_click() -> Array[String]:
	var lines: Array[String] = []
	for order: Dictionary in OrderBar.ORDERS:
		var went: Array[String] = click(str(order["key"]))
		lines.append(went[0] if went.size() == 1 else ("" if went.is_empty() else "MORE THAN ONE: %s" % [went]))
	return lines

func disabled_keys() -> Array[String]:
	var keys: Array[String] = []
	for order: Dictionary in OrderBar.ORDERS:
		if (bar.buttons[str(order["key"])] as Button).disabled:
			keys.append(str(order["key"]))
	return keys

static func faded(control: Control) -> bool:
	return control.modulate.a < 0.6

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

const TESTER: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100}

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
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
	column = hud.group
	bar = hud.orders

func run() -> void:
	root.size = Vector2i(1920, 1080)
	build()
	await settle()
	hud.layout(Vector2(1920, 1080))
	column.watch(group)
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	bar.clock = func() -> float: return time
	group.following.clock = func() -> float: return time
	await settle()
	await hidden()
	await to_all()
	await to_one()
	await label_it()
	await the_waits()
	await out_of_reach()
	the_doors()
	await the_layout()
	await the_package()

	var bare: Array[String] = []
	for line: String in everything:
		var words: PackedStringArray = line.split(" ", false)
		var fine: bool = words.size() >= 3 and ((words[0] == "order" and (words[1] == "followers" or words[1] in OrderBar.LABELS))
			or (words[0] == "label" and words[2] in OrderBar.LABELS)) or line == "group spider"
		if not fine:
			bare.append(line)
	check(bare.is_empty() and everything.size() > 30, "of %d lines sent none is a bare or unaddressed order: %s" % [everything.size(), bare])

	hud.queue_free()
	await settle()
	if failed:
		end_test(1)
		return
	print("PASS: the order bar: hidden without followers, every command to all and to one, the label, the waits and their answers, never a bare order")
	end_test(0)

# -- Hidden -----------------------------------------------------------------------------------

func hidden() -> void:
	check(bar.get_parent() == hud.bars and not bar.visible and bar.frames == column and bar.group == group and bar.bindings == hud.bindings,
		"the bar is the band's, bound to the group's column and the HUD's key table, and out of sight")
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"})])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}, {"id": 41, "name": "a mother eagle", "type": "npc"}])
	check(not bar.visible and not bar.press("assist") and click("assist").is_empty(), "out of the game: hidden, and nothing is sent")
	playing = true
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing"})
	check(bar.visible and bar.has_followers(), "in the game with a follower in the group: the bar stands")
	say("Group.Set", [TESTER, GANDALF])
	check(not bar.visible and not bar.press("assist") and click("stand").is_empty(), "no creature in the group: hidden, nothing sent")
	say("Group.Set", [TESTER, npc(32, "a trained horse", {"label": "my"})])
	say("Room.Chars.Set", [{"id": 43, "name": "a trained horse", "type": "npc", "riding": "you"}])
	check(not bar.visible and click("stand").is_empty(), "only the mount being ridden: hidden, nothing sent")
	say("Room.Chars.Update", {"id": 43, "riding": null})
	# Since 2026-10-02 (the user's inn: the row with every button, for a horse): a mount takes no orders, led or ridden.
	check(not bar.visible and bar.followers().is_empty() and click("stand").is_empty(), "the mount led, in the group: still hidden, nothing sent")
	# The same by MMapper's package: a horse that follows and is not in the group.
	say("Group.Set", [TESTER, GANDALF])
	package([follower("a trained horse", "", "following", {"kind": "mount"})])
	await settle()
	check(not bar.visible and bar.followers().is_empty() and column.follower_shown.size() == 1,
		"a mount following alone: no row, and the group's column still lists it: %s" % [column.follower_shown])
	package([follower("a trained horse", "", "following", {"kind": "unknown"})])
	check(not bar.visible, "one the package cannot name the kind of, not in the group: no row")
	package([follower("a trained horse", "", "following", {"kind": "mount"}), follower("a black wolf", "two")])
	check(bar.visible and bar.followers().size() == 1 and click("stand") == ["order followers stand"], "a charmie beside the horse: the row, for the charmie")
	package([follower("a trained horse", "", "following", {"kind": "mount"}), follower("a black wolf", "two", "lost")])
	check(not bar.visible, "the charmie lost: no row")
	package([follower("a summoned shade", "", "refusing", {"kind": "summoned"})])
	check(bar.visible, "a summoned one, refusing: the row")
	package([])
	group.following.clear()
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"})])
	say("Room.Chars.Set", [{"id": 21, "name": "*Gandalf*", "type": "ally"}, {"id": 41, "name": "a mother eagle", "type": "npc"}])
	check(bar.visible, "a creature of the group again: the row")
	var tips: bool = not bar.mode.tooltip_text.is_empty()
	for key: String in bar.buttons:
		tips = tips or not bar.buttons[key].tooltip_text.is_empty()
	var names: Array[String] = []
	for index: int in range(1, bar.row.get_child_count()):
		var button := bar.row.get_child(index) as Button
		if button != null and button.visible:
			names.append(button.text)
	check(not tips and names.size() == 10 and bar.row.get_child(0) == bar.mode, "ten buttons after the pill, no tooltips")
	check(names == ["Assist", "Hit", "Kill", "Bash", "Rescue me", "Stand", "Rest", "Sleep", "Wake", "Flee"], "in the order of the user's own usage: %s" % [names])

# -- To all -----------------------------------------------------------------------------------

func to_all() -> void:
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf")])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]},
		{"id": 44, "name": "a black wolf", "type": "npc"},
		{"id": 7, "name": "a big orc", "type": "npc"},
		{"id": 8, "name": "a big orc", "type": "npc"},
	])
	await settle()
	check(bar.mode.text == "all" and bar.address() == "followers" and bar.picked_id() == 0, "the pill says all")
	check(bar.target_word().is_empty() and disabled_keys() == ["hit", "kill", "bash"], "without a target Hit, Kill and Bash are disabled: %s" % [disabled_keys()])
	var lines: Array[String] = every_click()
	check(lines == ["order followers assist", "", "", "", "order followers rescue tester", "order followers stand", "order followers rest",
		"order followers sleep", "order followers wake", "order followers flee"], "to all, no target: %s" % [lines])
	director.targets.select(8)
	bar.refresh()
	check(bar.target_word() == "2.orc" and disabled_keys().is_empty(), "the second orc picked is the target: 2.orc")
	check(bar.aim.visible and bar.aim.text == "→ 2.orc" and bar.aim.get_index() == (bar.buttons["bash"] as Button).get_index() + 1,
		"and the bar says so after Hit, Kill and Bash: %s" % bar.aim.text)
	lines = every_click()
	check(lines == ["order followers assist", "order followers hit 2.orc", "order followers kill 2.orc", "order followers bash 2.orc",
		"order followers rescue tester", "order followers stand", "order followers rest", "order followers sleep", "order followers wake",
		"order followers flee"], "to all, at the target: %s" % [lines])
	# Nobody of the group is a target, a follower least of all.
	for own: int in [41, 44, 21]:
		director.targets.select(own)
		bar.refresh()
		check(bar.target_word().is_empty() and not bar.aim.visible and click("kill").is_empty() and (bar.buttons["kill"] as Button).disabled,
			"a figure of the player's own group picked (%s) is no target for the followers" % chars.occupants[own]["name"])
	# The player's own name, from MUME alone.
	var alone := OrderBar.new()
	var bare_director := CombatDirector.new()
	var bare_vitals := CharVitals.new()
	var bare_chars := RoomChars.new()
	for node: Node in [bare_director, bare_vitals, bare_chars, alone]:
		root.add_child(node)
	bare_director.vitals = bare_vitals
	bare_director.chars = bare_chars
	alone.bind(bare_director.targets, record, SessionGate.playing_when(func() -> bool: return true), group)
	sent.clear()
	check(alone.visible and alone.own_word().is_empty() and not alone.press("rescue") and (alone.buttons["rescue"] as Button).disabled
		and alone.press("stand") and sent == ["order followers stand"] and alone.bindings == null and (alone.buttons["assist"] as OrderBar.OrderButton).hint.is_empty(),
		"while MUME has not named the character Rescue me sends nothing; a bar with no bindings says no keys: %s" % [sent])
	bare_chars.name_source = func() -> String: return "Woland"
	check(alone.command_of("rescue") == "order followers rescue woland", "Char.Name is enough: %s" % alone.command_of("rescue"))
	alone.pending.clear()
	alone.next_one()
	check(alone.picked_id() == 30 and alone.command_of("rest") == "order one rest", "alone it keeps the one itself")
	alone.next_one()
	check(alone.picked_id() == 31 and alone.command_of("rest").is_empty() and alone.command_of("assist").is_empty(),
		"and with no column to find the figure an unlabelled one gets no order and no label")
	alone.next_one()
	check(alone.picked_id() == 0, "after the last, all")
	for node: Node in [alone, bare_director, bare_vitals, bare_chars]:
		node.queue_free()
	director.targets.select(-1)
	accept = false
	check(click("assist", true).is_empty() and not bar.waiting("assist"), "a send that refuses leaves no wait")
	accept = true

# -- To one -----------------------------------------------------------------------------------

func to_one() -> void:
	column.click_follower(30)
	await settle()
	check(bar.picked_id() == 30 and bar.mode.text == "only one" and bar.address() == "one" and director.targets.selected == 41,
		"the eagle's line clicked: the pill says only one: %s" % bar.mode.text)
	check(disabled_keys() == ["hit", "kill", "bash"], "its own figure, picked by the click, is no target")
	var lines: Array[String] = every_click()
	check(lines == ["order one assist", "", "", "", "order one rescue tester", "order one stand", "order one rest", "order one sleep",
		"order one wake", "order one flee"], "to one, no target: %s" % [lines])
	director.targets.select(7)
	bar.refresh()
	lines = every_click()
	check(lines == ["order one assist", "order one hit 1.orc", "order one kill 1.orc", "order one bash 1.orc", "order one rescue tester",
		"order one stand", "order one rest", "order one sleep", "order one wake", "order one flee"], "to one, at the target: %s" % [lines])
	say("Group.Update", {"id": 30, "label": "pet"})
	check(bar.mode.text == "only pet" and click("sleep") == ["order pet sleep"], "the label changed: the order follows it")
	say("Group.Update", {"id": 30, "label": "one"})
	bar.mode.pressed.emit()
	check(bar.picked_id() == 0 and column.picked == 0 and bar.mode.text == "all" and click("sleep") == ["order followers sleep"],
		"a click on the pill goes back to all")
	bar.mode.pressed.emit()
	check(bar.picked_id() == 0 and sent == ["order followers sleep"], "and on all it does nothing")

# -- A follower without a label ---------------------------------------------------------------

func label_it() -> void:
	director.targets.select(7)
	column.click_follower(31)
	director.targets.select(7)
	await settle()
	var first: OrderBar.OrderButton = bar.buttons["assist"]
	check(bar.picked_id() == 31 and bar.needs_label() and bar.mode.text == "only Black wolf · no label" and first.text == "Label it",
		"the wolf has no label: the pill says so, and the first button reads Label it: %s / %s" % [bar.mode.text, first.text])
	check(disabled_keys() == ["hit", "kill", "bash", "rescue", "stand", "rest", "sleep", "wake", "flee"], "the other buttons wait for the label: %s" % [disabled_keys()])
	var lines: Array[String] = every_click()
	check(lines == ["label wolf two", "", "", "", "", "", "", "", "", ""], "only the label is sent, with the next free word (one is the eagle's): %s" % [lines])
	say("Room.Chars.Add", {"id": 45, "name": "a black wolf", "type": "npc"})
	check(bar.label_command().is_empty() and first.disabled and click("assist").is_empty(),
		"a wild wolf in the room too: which figure is the follower is not known, nothing is labelled")
	say("Group.Add", npc(33, "a black wolf"))
	check(bar.label_command() == "label 1.wolf two", "two wolves here and two in the group: both are the player's, this one the first as MUME counts: %s" % bar.label_command())
	say("Group.Update", {"id": 33, "label": "two"})
	say("Room.Chars.Update", {"id": 45, "labels": ["two"]})
	check(bar.label_command() == "label 1.wolf three" and column.follower_occupant(group.members[31]) == 44,
		"the other wolf took two: this one, the first of the room's order, gets three: %s" % bar.label_command())
	say("Group.Remove", 33)
	say("Room.Chars.Remove", 45)
	say("Room.Chars.Update", {"id": 7, "labels": ["two", "three", "pet"]})
	check(bar.free_label().is_empty() and first.disabled and click("assist").is_empty(), "every word taken: nothing to label it with")
	say("Room.Chars.Update", {"id": 7, "labels": []})
	say("Group.Update", {"id": 31, "mapid": 200})
	check(bar.label_command().is_empty() and click("assist").is_empty(), "in another room it cannot be labelled")
	say("Group.Update", {"id": 31, "mapid": 100})
	# The wait for the label, and its answer.
	check(click("assist", true) == ["label wolf two"] and bar.waiting(OrderBar.LABEL_KEY) and not bar.waiting("assist") and faded(first) and first.disabled,
		"Label it pressed: it waits, faded")
	check(click("assist", true).is_empty(), "and takes no second press")
	say("Group.Update", {"id": 31, "label": "two"})
	check(not bar.waiting(OrderBar.LABEL_KEY) and first.text == "Assist" and not faded(first) and bar.mode.text == "only two" and disabled_keys().is_empty(),
		"the label arrives: the button is Assist again, the pill says only two")
	check(click("rest") == ["order two rest"] and click("hit") == ["order two hit 1.orc"], "and the orders go to two")
	# Room.Chars' label alone does as well.
	say("Group.Update", {"id": 31, "label": ""})
	check(bar.needs_label() and click("assist", true) == ["label wolf two"], "without it again: Label it")
	say("Room.Chars.Update", {"id": 44, "labels": ["two"]})
	check(not bar.waiting(OrderBar.LABEL_KEY) and not bar.needs_label() and click("wake") == ["order two wake"],
		"Room.Chars' label for the only wolf here answers too")
	say("Group.Update", {"id": 31, "label": "two"})
	column.set_picked(0)
	director.targets.select(-1)
	bar.refresh()

# -- The waits --------------------------------------------------------------------------------

func the_waits() -> void:
	director.targets.select(8)
	bar.refresh()
	var assist: Button = bar.buttons["assist"]
	check(click("assist", true) == ["order followers assist"] and bar.waiting("assist") and faded(assist) and assist.disabled,
		"Assist pressed: it waits, faded")
	check(click("assist", true).is_empty() and not bar.press("assist"), "and takes no second press")
	check(click("stand", true) == ["order followers stand"] and not faded(bar.buttons["rest"]), "another button is pressed meanwhile; a third is untouched")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "Gandalf", "target": "Tester"})
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Gandalf"})
	check(bar.waiting("assist"), "an assist by anyone else is no answer")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "A mother eagle", "target": "Tester"})
	check(not bar.waiting("assist") and not faded(assist) and not assist.disabled and bar.waiting("stand"), "a follower's assist answers Assist, and only it")
	# Positions.
	say("Room.Chars.Update", {"id": 7, "position": "resting"})
	say("Group.Update", {"id": 2, "position": "resting"})
	check(bar.waiting("stand"), "an orc's position, or a player's, is no answer")
	say("Room.Chars.Update", {"id": 41, "position": "resting"})
	check(not bar.waiting("stand") and not faded(bar.buttons["stand"]), "a follower's position in Room.Chars answers Stand")
	for key: String in ["rest", "sleep", "wake"]:
		click(key, true)
	check(bar.waiting("rest") and bar.waiting("sleep") and bar.waiting("wake"), "Rest, Sleep and Wake wait")
	say("Group.Update", {"id": 31, "position": "sleeping"})
	check(not bar.waiting("rest") and not bar.waiting("sleep") and not bar.waiting("wake"), "a follower's position in Group answers them")
	# The target's fighting, or a follower's.
	check(click("hit", true) == ["order followers hit 2.orc"] and int(bar.pending["hit"]["target"]) == 8, "Hit waits, remembering its target")
	say("Room.Chars.Update", {"id": 7, "fighting": 21})
	check(bar.waiting("hit"), "another orc's fight is no answer")
	say("Room.Chars.Update", {"id": 8, "fighting": 41})
	check(not bar.waiting("hit"), "the target fighting answers Hit")
	click("kill", true)
	say("Room.Chars.Update", {"id": 41, "fighting": 8})
	check(not bar.waiting("kill"), "a follower fighting answers Kill")
	# A follower's bash, rescue and flight.
	for key: String in ["bash", "rescue", "flee"]:
		click(key, true)
	say("MMapper.Combat.Event", {"kind": "bash", "actor": "Gandalf", "target": "a big orc"})
	say("MMapper.Combat.Event", {"kind": "rescue", "actor": "Gandalf", "target": "Tester"})
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "escaped", "actor": "a big orc"})
	check(bar.waiting("bash") and bar.waiting("rescue") and bar.waiting("flee"), "what others do is no answer")
	say("MMapper.Combat.Event", {"kind": "bash", "actor": "a black wolf", "target": "a big orc"})
	check(not bar.waiting("bash") and bar.waiting("rescue"), "a follower's bash answers Bash")
	say("MMapper.Combat.Event", {"kind": "rescue", "actor": "A mother eagle", "target": "Tester"})
	check(not bar.waiting("rescue") and bar.waiting("flee"), "a follower's rescue answers Rescue me")
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "escaped", "actor": "a black wolf"})
	check(not bar.waiting("flee") and bar.pending.is_empty(), "a follower's flight answers Flee")
	# Five seconds, by the bar's own clock.
	var rest: Button = bar.buttons["rest"]
	check(click("rest", true) == ["order followers rest"] and faded(rest), "Rest pressed, and nothing answers")
	time += OrderBar.AWAIT_SECONDS - 0.2
	bar.refresh()
	check(bar.waiting("rest") and faded(rest) and click("rest", true).is_empty(), "just under five seconds it still waits")
	time += 0.4
	bar.refresh()
	check(not bar.waiting("rest") and not faded(rest) and not rest.disabled, "after five seconds it is free again")
	check(click("rest") == ["order followers rest"], "and sends again")
	# Gone with the followers.
	click("flee", true)
	say("Group.Set", [TESTER, GANDALF])
	check(not bar.visible and bar.pending.is_empty(), "the followers gone: the bar is, and nothing waits")
	check(not group.following.has_package and bar.notice.is_empty(), "all of that without MMapper's followers package: the five seconds are the only end of a wait MUME does not answer")
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"label": "two"})])
	director.targets.select(-1)
	bar.refresh()

# -- Out of reach -----------------------------------------------------------------------------

func out_of_reach() -> void:
	check(bar.visible and bar.in_reach() and disabled_keys() == ["hit", "kill", "bash"], "both followers in the room: in reach")
	say("Group.Update", {"id": 30, "mapid": 200})
	check(bar.in_reach() and click("stand") == ["order followers stand"], "one of them elsewhere: the other still hears")
	column.click_follower(30)
	bar.refresh()
	check(not bar.in_reach() and disabled_keys().size() == 10 and click("stand").is_empty(), "the one that is elsewhere, alone: nothing is sent")
	column.set_picked(0)
	say("Group.Update", {"id": 31, "mapid": 300})
	check(bar.visible and not bar.in_reach() and disabled_keys().size() == 10 and click("stand").is_empty() and click("assist").is_empty(),
		"every follower known to be elsewhere, this moment: the bar stands, disabled, and sends nothing")
	time += FollowersState.LOST_AFTER + 0.1
	bar.refresh()
	check(not bar.visible, "and still elsewhere a moment later (lost): the row goes")
	say("Group.Update", {"id": 1, "mapid": null})
	column.set_player_room(0)
	check(bar.in_reach() and click("stand") == ["order followers stand"], "where the player's room is not known nobody is taken to be away")
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"label": "two"})])

# -- Open and Close ---------------------------------------------------------------------------

func the_doors() -> void:
	var open: Button = bar.buttons["open"]
	var close: Button = bar.buttons["close"]
	check(not bar.door.is_valid() and not open.visible and not close.visible and not bar.press("open") and click("close").is_empty(),
		"nobody to ask for the room's door: no Open, no Close, nothing sent")
	var word: Array[String] = ["gate"]
	bar.door = func() -> String: return word[0]
	bar.refresh()
	check(open.visible and close.visible and open.get_index() > (bar.buttons["flee"] as Button).get_index() and open.text == "Open"
		and (open as OrderBar.OrderButton).hint.is_empty(), "the room has a door: Open and Close stand after Flee, with no key")
	check(click("open") == ["order followers open gate"] and click("close") == ["order followers close gate"], "to all: %s" % [sent])
	column.click_follower(31)
	bar.refresh()
	check(click("open") == ["order two open gate"] and click("close") == ["order two close gate"], "to one: %s" % [sent])
	column.set_picked(0)
	word[0] = "exit"
	bar.refresh()
	check(click("open") == ["order followers open exit"], "MUME's own word where the door has no name of its own")
	check(click("open", true) == ["order followers open exit"] and bar.waiting("open") and faded(open) and click("open", true).is_empty(), "Open waits as the others")
	time += OrderBar.AWAIT_SECONDS + 0.1
	bar.refresh()
	check(not bar.waiting("open") and not faded(open), "for five seconds")
	word[0] = ""
	bar.refresh()
	check(not open.visible and not close.visible and click("open").is_empty(), "a room with no door: the two are gone, and send nothing")
	bar.door = Callable()

# -- Where it stands --------------------------------------------------------------------------

func the_layout() -> void:
	say("Room.Chars.Update", {"id": 8, "fighting": null})
	say("Room.Chars.Update", {"id": 8, "fighting": "you"})
	say("Char.Vitals", {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})
	await settle(4)
	var band: Rect2 = hud.bars.get_global_rect()
	var orders: Rect2 = bar.get_global_rect()
	var fight: Rect2 = hud.fight_row.get_global_rect()
	check(hud.target.visible and band.encloses(orders) and orders.end.y <= fight.position.y and absf(fight.end.y - band.end.y) < 1.0,
		"a row of its own over the fight row, inside the band: %s over %s in %s" % [orders, fight, band])
	check(absf(orders.get_center().x - hud.screen.x * 0.5) < 2.0 and absf(fight.get_center().x - hud.screen.x * 0.5) < 2.0,
		"both in the middle of the screen: %s" % orders)
	check(not hud.target.escape.visible and hud.target.escape.text.is_empty()
		and KeyHints.hint_of(hud.target.flee) == TargetBar.ESCAPE_TEXT % "Space",
		"nothing stands over Flee, so nothing is under the orders: Flee's hint says the words, '%s'" % KeyHints.hint_of(hud.target.flee))
	check(not orders.intersects(hud.status_corner.words_rect()) and not orders.intersects(hud.left_row.get_global_rect()),
		"clear of the band's corners")
	var before: float = bar.position.y - hud.bars.size.y
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "position": "standing"})
	say("Room.Chars.Update", {"id": 8, "fighting": null})
	await settle(4)
	check(not hud.target.escape.visible and absf((bar.position.y - hud.bars.size.y) - before) < 0.5,
		"the orders stand as high over the bottom window out of the fight as in it: nothing moves when a fight begins")
	check(hud.group.get_rect().end.y <= hud.bars.position.y or not hud.group.visible, "the group's column stops above the taller band")
	# Narrow: still inside the band.
	hud.layout(Vector2(1280, 720))
	await settle(4)
	check(bar.get_rect().position.x >= 0.0 and bar.get_rect().end.x <= hud.bars.size.x + 0.5, "at 1280 wide it is still inside the band: %s in %s" % [bar.get_rect(), hud.bars.size])
	hud.layout(Vector2(1920, 1080))
	playing = false
	bar.refresh()
	check(not bar.visible, "out of the game it is gone")
	playing = true
	bar.refresh()

# -- MMapper's followers package --------------------------------------------------------------

static func follower(name: String, label: String = "", state_word: String = "following", extra: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"name": name, "label": label, "kind": "charmie", "here": state_word != "lost", "state": state_word, "since": 1000}
	entry.merge(extra, true)
	return entry

func package(followers: Array, reply: Dictionary = {}) -> void:
	var payload: Dictionary = {"followers": followers}
	if not reply.is_empty():
		payload["reply"] = reply
	say(Protocol.MMAPPER_CHAR_FOLLOWERS, payload)

func answer(result: String, order: String, who: String = "followers", refused: Array = []) -> Dictionary:
	return {"failed": refused, "order": order, "result": result, "who": who}

func the_package() -> void:
	say("Group.Set", [TESTER, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"label": "two"})])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]},
		{"id": 44, "name": "a black wolf", "type": "npc", "labels": ["two"]},
		{"id": 46, "name": "a hairy spider", "type": "npc"},
		{"id": 7, "name": "a big orc", "type": "npc"},
	])
	var both: Array = [follower("a mother eagle", "one"), follower("a black wolf", "two")]
	var three: Array = both + [follower("a hairy spider")]
	package(three)
	director.targets.select(-1)
	await settle()
	var spider: int = column.follower_shown.back()
	var first: OrderBar.OrderButton = bar.buttons["assist"]
	check(bar.followers().size() == 3 and spider < 0 and bar.mode.text == "all" and click("stand") == ["order followers stand"],
		"a follower that is not in the group is one of the followers the orders go to")

	# Group it, the way Label it works.
	column.click_follower(spider)
	director.targets.select(7)
	bar.refresh()
	check(bar.picked_id() == spider and bar.needs_group() and not bar.needs_label() and bar.mode.text == "only Hairy spider · not grouped" and first.text == "Group it",
		"the spider picked: the pill says not grouped, and the first button reads Group it: %s / %s" % [bar.mode.text, first.text])
	check(disabled_keys() == ["hit", "kill", "bash", "rescue", "stand", "rest", "sleep", "wake", "flee"] and not bar.aim.visible,
		"without a label the other buttons wait: %s" % [disabled_keys()])
	var lines: Array[String] = every_click()
	check(lines == ["group spider", "", "", "", "", "", "", "", "", ""], "only the grouping is sent: %s" % [lines])
	say("Room.Chars.Add", {"id": 47, "name": "a hairy spider", "type": "npc"})
	check(bar.group_command().is_empty() and first.disabled and click("assist").is_empty(), "a second spider in the room: which figure is the follower is not known, nothing is grouped")
	say("Room.Chars.Remove", 47)
	package(both + [follower("a hairy spider", "pet")])
	check(first.text == "Group it" and bar.mode.text == "only pet" and click("assist") == ["group spider"] and click("rest") == ["order pet rest"]
		and click("kill") == ["order pet kill orc"] and bar.aim.visible, "labelled and not grouped: Group it, and the other orders go by its label")
	package(three)
	check(click("assist", true) == ["group spider"] and bar.waiting(OrderBar.GROUP_KEY) and not bar.waiting("assist") and faded(first) and click("assist", true).is_empty(),
		"Group it pressed: it waits, faded, and takes no second press")
	say("Group.Add", npc(33, "a hairy spider"))
	check(not bar.waiting(OrderBar.GROUP_KEY) and bar.picked_id() == 33 and column.picked == 33 and first.text == "Label it" and bar.mode.text == "only Hairy spider · no label"
		and bar.command_of("assist") == "label spider three", "it joins the group: the wait ends, it is still the one, and now wants a label: %s" % bar.command_of("assist"))
	say("Group.Update", {"id": 33, "label": "three"})
	check(first.text == "Assist" and click("assist") == ["order three assist"], "labelled: Assist again")
	column.set_picked(0)
	director.targets.select(-1)
	three = both + [follower("a hairy spider", "three")]
	package(three)
	bar.refresh()

	# MUME's answer ends the wait at once.
	var assist: Button = bar.buttons["assist"]
	check(click("assist", true) == ["order followers assist"] and click("stand", true) == ["order followers stand"] and bar.waiting("assist") and bar.waiting("stand"),
		"Assist and Stand pressed: both wait")
	package(three, answer("ok", "sleep", "one"))
	check(bar.waiting("assist") and bar.waiting("stand"), "the answer to an order typed by hand (order one sleep) is nobody's")
	package(three, answer("ok", "assist"))
	check(not bar.waiting("assist") and not faded(assist) and not assist.disabled and bar.waiting("stand") and bar.mode.text == "all",
		"Ok. to `order followers assist`: Assist is free at once, Stand still waits")
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "stand"}), follower("a black wolf", "two"), follower("a hairy spider", "three")],
		answer("failed", "stand", "followers", ["a mother eagle"]))
	var eagle: GroupFrames.FollowerLine = column.follower_items[30]
	check(not bar.waiting("stand") and bar.pending.is_empty() and eagle.flashing and eagle.status == "refused" and not (column.follower_items[31] as GroupFrames.FollowerLine).flashing
		and bar.mode.text == "all", "a refusal: Stand is free, and the refusing follower's line flashes and says refused")
	check(click("rest", true) == ["order followers rest"], "Rest pressed")
	package(three, answer("none-here", "rest"))
	# Since 2026-10-02 the row goes instead of the pill saying "no followers here" for two seconds.
	check(not bar.visible and not bar.waiting("rest") and bar.pending.is_empty(), "You have no loyal subjects here: the wait ends and the row goes")
	time += OrderBar.NOTICE_SECONDS + 30.0
	package(three)
	bar.refresh()
	check(not bar.visible, "and stays away while the same followers are all there is")
	package(three + [follower("a grey wolf", "pet")])
	check(bar.visible and bar.mode.text == "all" and bar.notice.is_empty(), "a follower to order arrives: the row again, and the pill says all: %s" % bar.mode.text)
	package(three)
	check(bar.visible and bar.followers().size() == 3, "and it stays when that one goes")
	check(click("sleep", true) == ["order followers sleep"], "Sleep pressed")
	package(three, answer("asleep", "sleep"))
	check(not bar.waiting("sleep") and bar.mode.text == "you are asleep", "asleep: free, and the pill says so: %s" % bar.mode.text)
	package(three, answer("syntax", ""))
	check(bar.mode.text == "order who to do what?", "an order MUME did not understand: %s" % bar.mode.text)
	column.click_follower(31)
	bar.refresh()
	check(bar.mode.text == "order who to do what?" and bar.whom_text() == "only two", "the pill's words stand over whom the orders go to")
	time += OrderBar.NOTICE_SECONDS + 0.1
	bar.refresh()
	check(bar.mode.text == "only two" and click("wake", true) == ["order two wake"], "then: only two")
	package(three, answer("ok", "wake", "two"))
	check(not bar.waiting("wake"), "the answer to an order to one ends its wait")
	column.set_picked(0)
	director.targets.select(7)
	bar.refresh()
	check(click("hit", true) == ["order followers hit orc"], "Hit pressed")
	package(three, answer("ok", "Hit  ORC"))
	check(not bar.waiting("hit"), "the order as MMapper says it is compared without case or doubled spaces")

	# The package's `here`: every follower addressed lost, nothing is sent.
	director.targets.select(-1)
	say("Group.Set", [TESTER, GANDALF])
	package([follower("a mother eagle", "one", "lost"), follower("a black wolf", "two")])
	await settle()
	check(bar.visible and bar.followers().size() == 2 and bar.in_reach() and click("stand") == ["order followers stand"],
		"followers out of the group alone: the bar stands; one of them lost, the other still hears")
	var eagle_id: int = column.follower_shown[0]
	column.click_follower(eagle_id)
	bar.refresh()
	check(not bar.in_reach() and disabled_keys().size() == 10 and click("stand").is_empty() and click("assist").is_empty(), "the lost one alone: nothing is sent")
	column.set_picked(0)
	package([follower("a mother eagle", "one", "lost"), follower("a black wolf", "two", "lost")])
	check(not bar.visible and not bar.in_reach() and click("stand").is_empty() and column.followers_block.warning == "all lost",
		"both lost by the package: no row (since 2026-10-02), nothing sent, and the block says all lost")
	package([follower("a mother eagle", "one"), follower("a black wolf", "two")])
	check(bar.in_reach() and click("stand") == ["order followers stand"], "back in the room: ordered again")
	package([follower("a mother eagle", "one", "dead"), follower("a black wolf", "two", "left")])
	check(not bar.visible and bar.followers().is_empty() and click("stand").is_empty(), "the last ones dead and gone: no bar, while their lines fade")
	package([])
	group.clear()
	say("Group.Set", [TESTER, GANDALF])
	bar.refresh()
	check(not bar.visible and bar.pending.is_empty(), "the group cleared: nothing left")
