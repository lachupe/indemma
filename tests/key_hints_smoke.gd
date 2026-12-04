# tier: fast
extends "res://tests/test_support.gd"

# The HUD's key hints and the stats corner (the user, 2026-10-01). Hints: a control's key or short note is
# not on the control; it is drawn as a small bubble over it only after Alt alone has been held for the
# hold time (3 s by default, a setting), and goes when Alt is let go. Alt with another key (the ghost's
# step) asks for nothing. The corner, since HUD v1 the lower right's bottom row: one row -- "OB x ·
# DB y · PB z · Mood m · Cast e · Alert a" -- with no pill or tooltip around the words, each word still its
# click, and what a click does as its hint. Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/key_hints_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func key_event(code: Key, down: bool, alt: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.alt_pressed = alt
	return event

## The Alt the shipped `Alt=#peek reveal` hands over (HeldKeys, FEAT.478): its press, its release, another key; and
## Peeks, which times it and shows the hints through their row.
var held := HeldKeys.new()
var peeks := Peeks.new()

func alt_down(hints: KeyHints) -> void:
	if not peeks.rows.has("keys"):
		peeks.add(hints.peek())
	check(peeks.watch("reveal", held.down(key_event(KEY_ALT, true, true), InputBindings.PLAY)).is_empty(), "Alt's reveal is asked for")

## Time passes for the peeks and the hints.
func step(hints: KeyHints, delta: float) -> void:
	peeks.tick(delta)
	hints._process(delta)

func alt_up() -> void:
	for hold: HeldKeys.Hold in held.up(key_event(KEY_ALT, false)):
		hold.finish(false)

func run() -> void:
	await holding()
	await corner()
	await in_the_hud()
	if not failed:
		print("PASS: hints are hidden until Alt alone has been held for the hold time and gone when it is let go, another key with Alt asks for nothing, the setting makes them always or never; only visible controls with a hint get a bubble, over the control and inside the window; the stats corner is three bare lines whose words keep their clicks and say what a click does only as hints")
	peeks.free()
	end_test(1 if failed else 0)

func holding() -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(300.0, 400.0)
	root.add_child(box)
	var hit := Button.new()
	hit.text = "Hit"
	var assist := Button.new()
	assist.text = "Assist Gandalf"
	var hidden := Button.new()
	hidden.text = "Rescue Sam"
	hidden.visible = false
	var plain := Button.new()
	plain.text = "Nothing to say"
	for button: Button in [hit, assist, hidden, plain]:
		box.add_child(button)
	KeyHints.set_hint(hit, "F1")
	KeyHints.set_hint(assist, KeyHints.worded("F4", "assist"))
	KeyHints.set_hint(hidden, "Shift+F9")
	var hints := KeyHints.new()
	hints.scope = box
	root.add_child(hints)
	await process_frame
	check(KeyHints.hint_of(hit) == "F1" and KeyHints.hint_of(assist) == "F4 · assist" and KeyHints.hint_of(plain) == ""
		and KeyHints.worded("", "climb") == "climb" and KeyHints.worded("F4") == "F4", "a control's hint is its key, a note, or both")
	check(is_equal_approx(hints.hold_seconds, 3.0) and not hints.shown and hints.texts().is_empty(), "hints are hidden to begin with, and the hold is three seconds")
	# Alt alone, held.
	alt_down(hints)
	step(hints, 1.0)
	check(not hints.shown, "after a second of Alt nothing shows")
	step(hints, 1.9)
	check(not hints.shown, "nor just under three")
	step(hints, 0.2)
	check(hints.shown and hints.texts() == PackedStringArray(["F1", "F4 · assist"]), "after three the hints of the visible controls show, and no other: %s" % [hints.texts()])
	var over: Rect2 = hints.bubble_rect(hit, "F1")
	check(over.end.y <= hit.get_global_rect().position.y and absf(over.get_center().x - hit.get_global_rect().get_center().x) < 1.0
		and over.size.y < 20.0, "a bubble is small, over its control and centred on it: %s over %s" % [over, hit.get_global_rect()])
	# Narrow controls side by side: their bubbles do not cover one another.
	var letters := HBoxContainer.new()
	letters.position = Vector2(20.0, 300.0)
	box.get_parent().add_child(letters)
	for word: String in ["ride", "climb", "swim", "sneak"]:
		var letter := Button.new()
		letter.text = word.left(1).to_upper()
		KeyHints.set_hint(letter, word)
		letters.add_child(letter)
	await process_frame
	hints.scope = root
	hints.look_up()
	var stood: Array[Rect2] = hints.rects()
	var clear: bool = stood.size() == 6
	for i: int in range(stood.size()):
		for j: int in range(i + 1, stood.size()):
			clear = clear and not stood[i].intersects(stood[j])
	check(clear, "bubbles of controls that stand close step up clear of one another: %s" % [stood])
	letters.queue_free()
	await process_frame
	hints.scope = box
	hints.look_up()
	box.position = Vector2(-40.0, 0.0)
	await process_frame
	var kept: Rect2 = hints.bubble_rect(hit, "F1")
	check(kept.position.x >= 0.0 and kept.position.y >= hit.get_global_rect().end.y, "at the window's edge it stays inside, and goes under a control at the top: %s" % kept)
	box.position = Vector2(300.0, 400.0)
	# A hint taken away, and a control that comes into view, follow at the next look.
	KeyHints.set_hint(assist, "")
	hidden.visible = true
	step(hints, KeyHints.LOOKUP_SECONDS + 0.01)
	check(hints.texts() == PackedStringArray(["F1", "Shift+F9"]), "the bubbles follow what is on screen: %s" % [hints.texts()])
	alt_up()
	step(hints, 0.01)
	check(not hints.shown and hints.texts().is_empty(), "letting Alt go takes them away")
	# Alt with another key is the ghost's step, not a question.
	alt_down(hints)
	step(hints, 2.0)
	held.down(key_event(KEY_W, true, true), InputBindings.PLAY)
	step(hints, 5.0)
	check(not hints.shown, "Alt with a walking key shows nothing, however long it is held")
	alt_up()
	alt_down(hints)
	step(hints, 3.1)
	check(hints.shown, "and the next hold of Alt alone shows them again")
	for hold: HeldKeys.Hold in held.take_all():
		hold.finish(true)
	step(hints, 0.01)
	check(not hints.shown, "a window that loses the keyboard loses the hold")
	# The setting.
	hints.hold_seconds = 1.0
	alt_down(hints)
	step(hints, 1.05)
	check(hints.shown, "a shorter hold is a setting")
	alt_up()
	hints.hold_seconds = 0.0
	step(hints, 0.01)
	check(hints.shown, "0 shows them always")
	hints.hold_seconds = -1.0
	alt_down(hints)
	step(hints, 10.0)
	check(not hints.shown, "and below 0 never")
	check(KeyHints.hold_name(3.0) == "Hold Alt for 3 s" and KeyHints.hold_name(0.0) == "Always shown" and KeyHints.hold_name(-1.0) == "Never"
		and KeyHints.HOLDS.has(KeyHints.DEFAULT_HOLD), "the menu's words for the holds")
	hints.queue_free()
	box.queue_free()
	await process_frame

func corner() -> void:
	var stats := StatsBar.new()
	root.add_child(stats)
	await process_frame
	# One row since the status line (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"), now the lower right's bottom row: the figures, the mood, the effort, the alertness.
	stats.refresh()
	var row: PackedStringArray = []
	for node: Node in stats.find_children("*", "Button", true, false):
		if (node as Button).visible:
			var figure: String = node.name.to_lower()
			row.append(stats.figure_text(figure) if stats.figure_cells.has(figure) else (node as Button).text)
	check(" · ".join(row) == "OB — · DB — · PB — · Mood — · Cast — · Alert —", "the corner is one row, in the user's order: %s" % " · ".join(row))
	check(stats.tooltip_text.is_empty() and stats.badges.labelled and not stats.badges.show_wimpy and not stats.badges.wimpy.visible,
		"no tooltip, the names before the words, no wimpy pill")
	check(stats.badges.get_children().find(stats.badges.dot) == stats.badges.mood.get_index() + 1
		and stats.effort.get_index() == stats.badges.dot.get_index() + 1 and stats.badges.alertness.get_index() == stats.effort.get_index() + 2,
		"a dot stands after the mood, then the effort, a dot and the alertness")
	# What each word's click does is its hint, not a label.
	check(KeyHints.hint_of(stats.effort) == "swap · twice: all" and KeyHints.hint_of(stats.badges.alertness) == "click changes"
		and KeyHints.hint_of(stats.badges.mood) == ModeBadges.PICK_MOOD and KeyHints.hint_of(stats.figure_cells["ob"]) == "stat", "what a click does is each word's hint")
	await clicks(stats)
	var words: PackedStringArray = []
	for node: Node in stats.find_children("*", "Label", true, false) + stats.find_children("*", "Button", true, false):
		words.append(str(node.get("text")))
	var all: String = " ".join(words)
	check(not all.contains("Click") and not all.contains("click") and not all.contains("twice"),
		"and no word on the row explains it: '%s'" % all)
	check(stats.get_combined_minimum_size().y <= Hud.STATUS_HEIGHT, "the row is one line high: %s" % stats.get_combined_minimum_size())
	stats.queue_free()
	await process_frame

## A left press on a button, as the pointer makes it; `twice` for the second press of a double click.
func press_on(button: Button, twice: bool = false, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = true
	event.double_click = twice
	button.gui_input.emit(event)

## One click swaps between two, after the double-click window; two open the whole list at once and send
## nothing by themselves (the user, 2026-10-01).
func clicks(stats: StatsBar) -> void:
	var sent: Array[String] = []
	var modes := CharModes.new()
	var vitals := CharVitals.new()
	stats.bind(null, vitals, modes, func(command: String) -> bool:
		sent.append(command)
		return true, SessionGate.playing_when(func() -> bool: return true))
	vitals.receive("Char.Vitals", {"mood": "normal", "spell-effort": "normal"})
	modes.receive("Char.Vitals", {"mood": "normal", "spell-effort": "normal"})
	stats.refresh()
	var mood: Button = stats.badges.mood
	check(mood.text == "Mood normal" and stats.effort.text == "Cast normal" and stats.effort.visible, "the mood and the effort as MUME says them: %s, %s" % [mood.text, stats.effort.text])
	# FEAT.413: one click opens every mood at once, no swap and no wait for a second click.
	press_on(mood)
	check(stats.badges.mood_menu.visible and stats.badges.mood_menu.item_count == CharModes.MOODS.size(), "one click opens every mood, at once")
	stats.badges.mood_menu.hide()
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent.is_empty(), "and sends nothing of its own: %s" % [sent])
	stats.badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("brave"))
	check(sent == ["change mood brave"], "a choice there sends it: %s" % [sent])
	stats.badges.pending.clear()
	stats.refresh()
	sent.clear()
	press_on(mood, false, MOUSE_BUTTON_RIGHT)
	check(stats.badges.mood_menu.visible and sent.is_empty(), "a right click opens the list too")
	stats.badges.mood_menu.hide()
	# The effort: quick and normal.
	press_on(stats.effort)
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent == ["change spellcasting quick"], "one click on the effort goes to quick: %s" % [sent])
	stats.pending.clear()
	modes.receive("Char.Vitals", {"spell-effort": "quick"})
	stats.refresh()
	sent.clear()
	press_on(stats.effort)
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent == ["change spellcasting normal"], "and from quick back to normal: %s" % [sent])
	stats.pending.clear()
	stats.refresh()
	sent.clear()
	press_on(stats.effort)
	press_on(stats.effort, true)
	check(stats.menu.visible, "two clicks open every effort, at once")
	stats.menu.hide()
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent.is_empty(), "and send nothing: %s" % [sent])
	vitals.free()
	modes.free()

func in_the_hud() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	check(hud.hints != null and hud.hints.scope == hud and hud.hints_layer.layer > hud.top.layer and hud.hints.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the HUD has the hints on a layer over everything, taking no pointer")
	check(not hud.hints.shown, "hidden by default")
	var seen: PackedStringArray = []
	for node: Node in hud.find_children("*", "Button", true, false):
		var button := node as Button
		if RegEx.create_from_string("\\b(F\\d+|KP_\\d|Space|Ctrl\\+|Alt\\+)").search(button.text) != null:
			seen.append(button.text)
	check(seen.is_empty(), "no button of the HUD carries a key in its words: %s" % [seen])
	hud.hints.hold_seconds = 0.0
	hud.hints._process(0.01)
	check(hud.hints.shown, "with the setting at always, the HUD's hints are shown")
	# The bottom window's grip joins the tree only with the transcript (Hud.attach()), which a bare Hud never gets.
	hud.grip.free()
	hud.queue_free()
	await process_frame
