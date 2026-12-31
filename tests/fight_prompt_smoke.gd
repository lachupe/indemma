# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false
var sent: Array[String] = []

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var bar: TargetBar

const GANDALF: int = 21
const ORC: int = 51

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()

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
	director.bind(feed, vitals, chars, null, null)
	bar = hud.target
	hud.group.watch(group)
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return true))
	say("Char.Vitals", {"hp": 66, "maxhp": 66, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90, "position": "standing"})
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 66, "maxhp": 66},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 40, "maxhp": 100},
	])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
	])
	await settle(3)

func reading() -> PackedStringArray:
	var names: PackedStringArray = []
	for part: Node in bar.row.get_children():
		if (part as Control).visible and String(part.name) in ["OwnHealth", "TargetHealth", "Buffer"] \
				or part == bar.target and bar.target.visible:
			names.append("Target" if part == bar.target else String(part.name))
	return names

static func has_figure(text: String) -> bool:
	for c: String in text:
		if c >= "0" and c <= "9":
			return true
	return false

func run() -> void:
	root.size = Vector2i(1280, 720)
	await build()
	await out_of_fight()
	await gandalf_tanks()
	await you_tank()
	await look_button()
	await fits_at_1280()
	await fight_over()
	await wide_out_of_fight()
	hud.queue_free()
	await settle(2)
	print("fight prompt smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func out_of_fight() -> void:
	await settle(2)
	check(not bar.own_health.visible and not bar.buffer.visible and not bar.health.visible,
		"out of a fight: no own hit points, no tank, no condition on the line")
	check(bar.get_theme_stylebox("panel").get_border_width_min() == 0, "and the line's ground has no fight edge")

func gandalf_tanks() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "fighting": ORC},
		{"id": ORC, "name": "an orc", "type": "npc", "fighting": GANDALF},
	])
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf",
		"buffer-hits": "wounded"})
	await settle(2)
	check(reading() == PackedStringArray(["OwnHealth", "Target", "TargetHealth", "Buffer"]),
		"in a fight the line reads your HP, the target, its condition, the tank: %s" % reading())
	check(bar.own_health.figures == "66/66" and is_equal_approx(bar.own_health.target, 1.0),
		"your HP from CharVitals, a bar and its figures: %s" % bar.own_health.figures)
	check(bar.own_health.segments == bar.health.segments and bar.own_health.custom_minimum_size == bar.health.custom_minimum_size
		and not bar.own_health.show_text and not bar.health.plated, "your health has the opponent's slots, with nothing written over yours")
	own_count_reads("66/66")
	check(bar.target.text == "Orc" and bar.health.word == "Hurt", "the target and MUME's word: %s %s" % [bar.target.text, bar.health.word])
	check(bar.health.figures.is_empty(), "the opponent's health has no figures: MUME gives none")
	check(bar.buffer.text == "→ Gandalf wounded" and not has_figure(bar.buffer.text),
		"the tank and MUME's word, no figure: %s" % bar.buffer.text)
	check(bar.get_theme_stylebox("panel").get_border_width_min() > 0
		and is_equal_approx((bar.get_theme_stylebox("panel") as StyleBoxFlat).border_color.r, HudStyle.ink(bar, &"danger").r),
		"in a fight the line's edge is the palette's danger")
	check(bar.row.get_node("Flee").visible, "the Flee button stays")
	say("Char.Vitals", {"hp": 30})
	check(bar.own_health.figures == "30/66", "your HP follows CharVitals: %s" % bar.own_health.figures)
	var bar_stood: float = bar.own_health.position.x
	own_count_reads("30/66")
	say("Char.Vitals", {"hp": 9})
	await settle(2)
	own_count_reads("9/66")
	check(is_equal_approx(bar.own_health.position.x, bar_stood), "a shorter number moves nothing in the line: %.1f, %.1f" % [bar_stood, bar.own_health.position.x])
	say("Char.Vitals", {"hp": 30})
	var own_frame := UnitFrame.new()
	own_frame.show_vitals(vitals)
	check(bar.own_health.fill_colour() == own_frame.hp.fill_colour() and bar.own_health.tier == own_frame.hp.tier
		and bar.own_health.tier == VitalBar.Tier.WOUNDED, "the fight bar's copy of your health is the colour of the frame's")
	own_frame.free()
	say("Char.Vitals", {"hp": null, "maxhp": null, "hp-string": "hurt"})
	check(bar.own_health.visible and bar.own_health.figures.is_empty() and bar.own_health.word == "Hurt" and bar.own_health.estimated,
		"with only MUME's word, the word and an estimated bar: %s" % bar.own_health.word)
	own_count_reads("Hurt")
	say("Char.Vitals", {"hp": 66, "maxhp": 66, "hp-string": null})
	unseen_hits()

func own_count_reads(words: String) -> void:
	var count := bar.row.get_node_or_null("OwnCount") as Label
	check(count != null and count.visible and count.text == words, "your health is written out: %s, not %s" % [words, count.text if count != null else "nothing"])
	check(count != null and count.get_index() == bar.own_health.get_index() - 1 and count.get_rect().end.x <= bar.own_health.position.x,
		"beside its bar, not over it")

func hear_blow(event: Dictionary) -> void:
	vitals.receive(Protocol.MMAPPER_COMBAT_EVENT, event)
	bar.refresh()

func unseen_hits() -> void:
	var time: Array[float] = [vitals.now() + 1.0]
	vitals.clock = func() -> float: return time[0]
	var hit: Dictionary = {"kind": "blow", "actor": "An orc", "target": "you", "outcome": "hit", "part": "body"}
	say("Char.Vitals", {"hp": 65, "hp-string": "fine"})
	hear_blow(hit)
	check(bar.own_health.figures == "65/66", "the hit a count came with leaves it known: %s" % bar.own_health.figures)
	time[0] += 1.0
	hear_blow({"kind": "blow", "actor": "An orc", "target": "you", "outcome": "dodge"})
	hear_blow({"kind": "blow", "actor": "An orc", "target": "Gandalf", "outcome": "hit"})
	check(bar.own_health.figures == "65/66", "a dodge, or a hit on another, leaves it known: %s" % bar.own_health.figures)
	hear_blow(hit)
	check(bar.own_health.figures.is_empty() and bar.own_health.word == "Fine" and bar.own_health.estimated,
		"a later hit with no new count leaves MUME's word alone: %s %s" % [bar.own_health.figures, bar.own_health.word])
	say("Char.Vitals", {"hp": 45, "hp-string": "hurt"})
	check(bar.own_health.figures == "45/66" and not bar.own_health.estimated, "the next count is shown again: %s" % bar.own_health.figures)
	say("Char.Vitals", {"hp": 66, "maxhp": 66, "hp-string": null})

func you_tank() -> void:
	say("Char.Vitals", {"buffer": "you", "buffer-hits": "fine"})
	await settle(1)
	check(bar.buffer.visible and bar.buffer.text == "→ you", "you tanking: \"→ you\": %s" % bar.buffer.text)
	check(bar.buffer.get_theme_color("font_disabled_color") == HudStyle.ink(bar.buffer, &"danger"), "in the danger colour")
	check(reading() == PackedStringArray(["OwnHealth", "Target", "TargetHealth", "Buffer"]), "the order holds: %s" % reading())
	say("Char.Vitals", {"buffer": "Gandalf", "buffer-hits": "wounded"})

func look_button() -> void:
	var look := bar.row.get_node("Look") as Button
	check(look.is_visible_in_tree(), "in a fight the line has a Look button")
	check(KeyHints.hint_of(look) == hud.bindings.hint("look") and not hud.bindings.hint("look").is_empty(), "and it names the key: %s" % KeyHints.hint_of(look))
	check(not "look" in sent, "the fight so far sent no look by itself: %s" % [sent])
	sent.clear()
	look.pressed.emit()
	check(sent == ["look"], "one press sends one look: %s" % [sent])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "fighting": ORC},
		{"id": ORC, "name": "an orc", "type": "npc", "fighting": GANDALF},
	])
	await settle(30)
	check(sent == ["look"], "and nothing sends another: %s" % [sent])
	look.pressed.emit()
	check(sent == ["look", "look"], "the next press sends the next: %s" % [sent])
	sent.clear()

func fits_at_1280() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "fighting": ORC},
		{"id": ORC, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "fighting": 0, "position": "fighting"},
		{"id": ORC + 1, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "fighting": 0},
	])
	say("Char.Vitals", {"opponent": "a huge black uruk-hai of the White Hand", "opponent-hits": "wounded",
		"buffer": "Gandalf", "buffer-hits": "wounded", "bashed": true, "hp": 394, "maxhp": 394})
	await settle(8)
	own_count_reads("394/394")
	var lines: float = bar.row.size.y
	var one: float = 0.0
	for part: Node in bar.row.get_children():
		if (part as Control).visible:
			one = maxf(one, (part as Control).get_combined_minimum_size().y)
	check(bar.full_width() <= bar.size.x + 0.5, "at 1280 the line fits on one line: %.0f in %.0f" % [bar.full_width(), bar.size.x])
	check(reading() == PackedStringArray(["OwnHealth", "Target", "TargetHealth", "Buffer"]), "the prompt's pieces stand in order: %s" % reading())
	for name: String in ["Flee", "Look"]:
		check(bar.row.get_node(name).visible, "nor the %s button" % name)
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "fighting": ORC},
		{"id": ORC, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "fighting": GANDALF, "position": "fighting"},
	])
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 66, "maxhp": 66},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 3, "maxhp": 100},
	])
	await settle(8)
	check(bar.save.visible and bar.row.get_node("Look").visible, "with a friend close to death Rescue and Look both stand")
	check(bar.full_width() <= bar.size.x + 0.5, "at 1280 the line with Rescue fits on one line: %.0f in %.0f" % [bar.full_width(), bar.size.x])
	say("Char.Vitals", {"bashed": false, "hp": 66, "maxhp": 66})

func fight_over() -> void:
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": "", "buffer-hits": "", "position": "standing"})
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
	])
	director.targets.select(-1)
	await settle(2)
	check(not bar.own_health.visible and not (bar.row.get_node("OwnCount") as Label).visible and not bar.buffer.visible,
		"the fight over: no own hit points or tank")
	check(bar.get_theme_stylebox("panel").get_border_width_min() == 0, "and the fight edge is gone")
	check(not "look" in sent, "and no look was sent by itself to the end")

func wide_out_of_fight() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": ORC, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "position": "standing"},
	])
	director.targets.select(ORC)
	await settle(2)
	check(not bar.visible and not bar.in_fight(), "a target picked out of a fight stays in Stats")
	for frame: int in 10:
		await process_frame
		check(not bar.visible, "outside combat the fight row stays closed")
	director.targets.select(-1)
	await settle(2)
