# tier: fast
extends "res://tests/test_support.gd"

# FEAT.480: in a fight the fight line (TargetBar) reads like MUME's classic prompt, left to right: the player's own hit
# points (a small bar and "66/66", from CharVitals), the target and its condition (Char.Vitals `opponent-hits`, the
# six-step bar and MUME's word), the tank (`buffer`, `buffer-hits`): "→ Gandalf wounded", or "→ you" in the danger
# colour. The opponent's and the tank's health are MUME's words only: no figure is made up. Out of a fight the line is
# as before. At 1280 wide the line fits on one line, folding its least needed readings first (FOLD_ORDER). Rules, not
# pixels. Synthetic: a HUD, no map, no MMapper.
#
#   ./run.sh --headless --script tests/fight_prompt_smoke.gd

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

## The prompt's pieces that show, in the line's order, by name.
func reading() -> PackedStringArray:
	var names: PackedStringArray = []
	for part: Node in bar.row.get_children():
		if (part as Control).visible and String(part.name) in ["OwnHealth", "TargetHealth", "Buffer"] \
				or part == bar.target and bar.target.visible:
			names.append("Target" if part == bar.target else String(part.name))
	return names

## Whether `text` has a figure in it.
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
	check(bar.target.text == "Orc" and bar.health.word == "Hurt", "the target and MUME's word: %s %s" % [bar.target.text, bar.health.word])
	check(bar.health.figures.is_empty(), "the opponent's health has no figures: MUME gives none")
	check(bar.buffer.text == "→ Gandalf wounded" and not has_figure(bar.buffer.text),
		"the tank and MUME's word, no figure: %s" % bar.buffer.text)
	check(bar.get_theme_stylebox("panel").get_border_width_min() > 0
		and is_equal_approx((bar.get_theme_stylebox("panel") as StyleBoxFlat).border_color.r, HudStyle.ink(bar, &"danger").r),
		"in a fight the line's edge is the palette's danger")
	for name: String in ["Flee", "Hit", "Assist"]:
		check(bar.row.get_node(name).visible, "the %s button stays" % name)
	say("Char.Vitals", {"hp": 30})
	check(bar.own_health.figures == "30/66", "your HP follows CharVitals: %s" % bar.own_health.figures)
	# MUME's word alone where it gave no figures (a prompt set to words).
	say("Char.Vitals", {"hp": null, "maxhp": null, "hp-string": "hurt"})
	check(bar.own_health.visible and bar.own_health.figures.is_empty() and bar.own_health.word == "Hurt" and bar.own_health.estimated,
		"with only MUME's word, the word and an estimated bar: %s" % bar.own_health.word)
	say("Char.Vitals", {"hp": 66, "maxhp": 66, "hp-string": null})

func you_tank() -> void:
	say("Char.Vitals", {"buffer": "you", "buffer-hits": "fine"})
	await settle(1)
	check(bar.buffer.visible and bar.buffer.text == "→ you", "you tanking: \"→ you\": %s" % bar.buffer.text)
	check(bar.buffer.get_theme_color("font_disabled_color") == HudStyle.ink(bar.buffer, &"danger"), "in the danger colour")
	check(reading() == PackedStringArray(["OwnHealth", "Target", "TargetHealth", "Buffer"]), "the order holds: %s" % reading())
	say("Char.Vitals", {"buffer": "Gandalf", "buffer-hits": "wounded"})

func fits_at_1280() -> void:
	# A full fight: pinned, resting words, the target's state, a friend to assist, the moods; everything long.
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "fighting": ORC},
		{"id": ORC, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "fighting": 0, "position": "fighting"},
		{"id": ORC + 1, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "fighting": 0},
	])
	say("Char.Vitals", {"opponent": "a huge black uruk-hai of the White Hand", "opponent-hits": "wounded",
		"buffer": "Gandalf", "buffer-hits": "wounded", "bashed": true})
	await settle(8)
	var lines: float = bar.row.size.y
	var one: float = 0.0
	for part: Node in bar.row.get_children():
		if (part as Control).visible:
			one = maxf(one, (part as Control).get_combined_minimum_size().y)
	check(bar.full_width() <= bar.size.x + 0.5 or bar.folded == TargetBar.FOLD_ORDER.size(),
		"at 1280 the line fits on one line, or everything that folds has: %.0f in %.0f, folded %d" % [bar.full_width(), bar.size.x, bar.folded])
	for at: int in TargetBar.FOLD_ORDER.size():
		var part: Control = bar.row.get_node(TargetBar.FOLD_ORDER[at])
		if at >= bar.folded:
			continue
		check(not part.visible, "%s folded" % part.name)
	check(reading() == PackedStringArray(["OwnHealth", "Target", "TargetHealth", "Buffer"]), "the prompt's pieces never fold: %s" % reading())
	for name: String in ["Flee", "Hit", "Assist"]:
		check(bar.row.get_node(name).visible, "nor the %s button" % name)
	print("1280: line %.0f wide in %.0f, %d folded, row %.0f high (one line %.0f)" % [bar.full_width(), bar.size.x, bar.folded, lines, one])
	# The rule itself: a line narrower than its parts folds one more, in FOLD_ORDER, never past it.
	var before: int = bar.folded
	if before < TargetBar.FOLD_ORDER.size():
		bar.size.x = 10.0
		bar.fold_to_fit()
		check(bar.folded == before + 1 and not bar.is_folded(bar.target) and not bar.is_folded(bar.own_health),
			"one more folds, in order, and never a prompt piece")
	bar.folded = TargetBar.FOLD_ORDER.size()
	bar.fold_to_fit()
	check(bar.folded == TargetBar.FOLD_ORDER.size(), "and never past the last")
	bar.unfold()
	check(bar.folded == 0, "a resize unfolds")
	say("Char.Vitals", {"bashed": false})

func fight_over() -> void:
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": "", "buffer-hits": "", "position": "standing"})
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
	])
	director.targets.select(-1)
	await settle(2)
	check(not bar.own_health.visible and not bar.buffer.visible and bar.folded == 0,
		"the fight over: no own hit points or tank, nothing folded")
	check(bar.get_theme_stylebox("panel").get_border_width_min() == 0, "and the fight edge is gone")

## The review of 2026-12-03 (A5): out of a fight a line wider than its room does not fold (a fold holds for one fight,
## so it would fold and unfold every frame): `folded` stays 0 over ten frames and the line keeps showing.
func wide_out_of_fight() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": ORC, "name": "a huge black uruk-hai of the White Hand", "type": "npc", "position": "standing"},
	])
	director.targets.select(ORC)
	await settle(2)
	check(bar.visible and not bar.in_fight(), "a target picked out of a fight: the line shows")
	var folds: Array[int] = []
	var shown: Array[bool] = []
	for frame: int in 10:
		bar.size.x = 10.0
		bar.fold_to_fit()
		folds.append(bar.folded)
		shown.append(bar.visible)
		await process_frame
	check(bar.full_width() > 10.0, "the line is wider than its room: %.0f" % bar.full_width())
	check(folds.count(0) == folds.size() and shown.count(true) == shown.size(),
		"out of a fight the fold is stable over ten frames: nothing folds, the line stays: %s %s" % [folds, shown])
	director.targets.select(-1)
	await settle(2)
