# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
const RESTLESS_CALLS: int = 24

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

var held := HeldKeys.new()
var peeks := Peeks.new()

func alt_down(hints: KeyHints) -> void:
	if not peeks.rows.has("keys"):
		peeks.add(hints.peek())
	check(peeks.watch("reveal", held.down(key_event(KEY_ALT, true, true), InputBindings.PLAY)).is_empty(), "Alt's reveal is asked for")

func step(hints: KeyHints, delta: float) -> void:
	peeks.tick(delta)
	hints._process(delta)

func finish(hints: KeyHints) -> void:
	while hints.busy():
		hints.lay_out()

func look(hints: KeyHints) -> void:
	check(hints.shown, "the hints are up before they are read")
	hints.settle()

func slices(hints: KeyHints, about: String) -> int:
	var count: int = 0
	while hints.busy():
		check(hints.texts().is_empty(), "%s: no bubble is seen before all have their place" % about)
		hints.process_frame_work(0.0)
		check(hints.tests <= KeyHints.TESTS_A_FRAME, "%s: a frame's work has its limit: %d of %d" % [about, hints.tests, KeyHints.TESTS_A_FRAME])
		count += 1
	return count

func alt_up() -> void:
	for hold: HeldKeys.Hold in held.up(key_event(KEY_ALT, false)):
		hold.finish(false)

func run() -> void:
	await holding()
	await corner()
	await crowded()
	await in_slices()
	await in_the_hud()
	await in_a_fight()
	if not failed:
		print("PASS: hints are hidden until Alt alone has been held for the hold time and gone when it is let go, another key with Alt asks for nothing, the setting makes them always or never; only visible controls with a hint get a bubble, over the control and inside the window; a crowded screen is laid out in bounded pieces over several frames and shown whole, letting go, another window size or a panel ends a layout midway, a screen that changes at every look still gets its hints, seconds that run move none, and a second hold shows the finished one again unless something changed; the stats corner is three bare lines whose words keep their clicks and say what a click does only as hints; in a fight, at every size and scale, every hint has its place, none covers another, a control's words or the log's newest lines, what comes and goes moves no hint that is clear of it, and every icon at the lower right shows its name and its key of now, while a button that shows its key has no hint that says it again")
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
	alt_down(hints)
	step(hints, 1.0)
	check(not hints.shown, "after a second of Alt nothing shows")
	step(hints, 1.9)
	check(not hints.shown, "nor just under three")
	step(hints, 0.2)
	finish(hints)
	check(hints.shown and hints.texts() == PackedStringArray(["F1", "F4 · assist"]), "after three the hints of the visible controls show, and no other: %s" % [hints.texts()])
	var over: Rect2 = hints.rects()[0]
	check(over.end.y <= hit.get_global_rect().position.y and absf(over.get_center().x - hit.get_global_rect().get_center().x) < 1.0
		and over.size.y < 20.0, "a bubble is small, over its control and centred on it: %s over %s" % [over, hit.get_global_rect()])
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
	look(hints)
	var stood: Array[Rect2] = hints.rects()
	var clear: bool = stood.size() == 6
	for i: int in range(stood.size()):
		for j: int in range(i + 1, stood.size()):
			clear = clear and not stood[i].intersects(stood[j])
	check(clear, "bubbles of controls that stand close are clear of one another: %s" % [stood])
	letters.queue_free()
	await process_frame
	hints.scope = box
	look(hints)
	box.position = Vector2(-10.0, 0.0)
	await process_frame
	look(hints)
	var kept: Rect2 = hints.rects()[0]
	check(kept.position.x >= 0.0 and kept.position.y >= hit.get_global_rect().end.y, "at the window's edge it stays inside, and goes under a control at the top: %s" % kept)
	box.position = Vector2(300.0, 400.0)
	KeyHints.set_hint(assist, "")
	hidden.visible = true
	step(hints, KeyHints.LOOKUP_SECONDS + 0.01)
	finish(hints)
	check(hints.texts() == PackedStringArray(["F1", "Shift+F9"]), "the bubbles follow what is on screen: %s" % [hints.texts()])
	alt_up()
	step(hints, 0.01)
	check(not hints.shown and hints.texts().is_empty(), "letting Alt go takes them away")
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

func crowded() -> void:
	var page := Control.new()
	root.add_child(page)
	var walls: Array[Rect2] = [Rect2(100.0, 0.0, 220.0, 299.0), Rect2(100.0, 321.0, 220.0, 3000.0),
		Rect2(100.0, 299.0, 99.0, 22.0), Rect2(221.0, 299.0, 99.0, 22.0)]
	var of := Rect2(200.0, 300.0, 20.0, 20.0)
	for rect: Rect2 in [of] + walls:
		var button := Button.new()
		page.add_child(button)
		button.position = rect.position
		button.size = rect.size
		if rect == of:
			KeyHints.set_hint(button, "F1")
	var hints := KeyHints.new()
	hints.scope = page
	root.add_child(hints)
	await process_frame
	hints.set_shown(true)
	finish(hints)
	var stood: Array[Rect2] = hints.rects()
	check(stood.size() == 1 and hints.get_viewport_rect().encloses(stood[0]) and not (walls + [of]).any(func(wall: Rect2) -> bool: return wall.intersects(stood[0])),
		"a control with no room over, beside or under it still has its bubble, in the nearest free place: %s" % [stood])
	hints.queue_free()
	var tabs := TabBar.new()
	tabs.add_tab("Goods")
	var pages := TabContainer.new()
	var first := Control.new()
	first.name = "Rules"
	pages.add_child(first)
	var scrolled := RichTextLabel.new()
	scrolled.size = Vector2(200.0, 40.0)
	scrolled.text = "one\ntwo\nthree\nfour\nfive"
	for control: Control in [tabs, pages, MenuBar.new(), scrolled]:
		page.add_child(control)
		check(not KeyHints.words_at(control).is_empty(), "a %s has words to keep clear" % control.get_class())
	page.queue_free()
	await process_frame

func hint_crowd(page: Control) -> Array[Button]:
	var hinted: Array[Button] = []
	for index: int in range(60):
		var button := Button.new()
		page.add_child(button)
		button.position = Vector2(100.0 + 40.0 * (index % 20), 300.0 + 20.0 * floorf(index / 20.0))
		button.size = Vector2(40.0, 20.0)
		KeyHints.set_hint(button, "Shift+F%d" % index)
		hinted.append(button)
	for index: int in range(120):
		var label := Label.new()
		label.text = "x"
		page.add_child(label)
		label.position = Vector2(600.0 + 40.0 * (index % 12), 4.0 + 24.0 * floorf(index / 12.0))
	return hinted

func crowd_is_clear(hints: KeyHints, page: Control, about: String) -> void:
	var stood: Array[Rect2] = hints.rects()
	var texts: PackedStringArray = hints.texts()
	var view: Rect2 = hints.get_viewport_rect()
	var wrong: PackedStringArray = []
	for index: int in range(stood.size()):
		if not view.encloses(stood[index]):
			wrong.append("%s leaves the screen" % texts[index])
		for other: int in range(index + 1, stood.size()):
			if stood[index].intersects(stood[other]):
				wrong.append("%s over %s" % [texts[index], texts[other]])
		for child: Node in page.get_children():
			if (child as Control).get_global_rect().intersects(stood[index]):
				wrong.append("%s over %s" % [texts[index], child.name])
	check(stood.size() == 60 and wrong.is_empty(), "%s: all 60 bubbles stand, clear of all: %d, %s" % [about, stood.size(), wrong])

func in_slices() -> void:
	var page := Control.new()
	root.add_child(page)
	var hinted: Array[Button] = hint_crowd(page)
	var hints := KeyHints.new()
	hints.scope = page
	root.add_child(hints)
	await process_frame
	hints.peek_shown(true)
	hints.process_frame_work(0.0)
	check(hints.busy() and hints.tests == 0, "the frame that looks at the screen lays nothing out")
	var frames: int = slices(hints, "the first hold")
	check(frames > 1, "a crowded screen is laid out over several frames: %d" % frames)
	crowd_is_clear(hints, page, "the first hold")
	var texts: PackedStringArray = hints.texts()
	var stood: Array[Rect2] = hints.rects()
	hints.peek_shown(false)
	check(hints.texts().is_empty(), "letting go takes the bubbles away")
	hints.peek_shown(true)
	check(not hints.busy() and hints.texts() == texts and hints.rects() == stood, "a second hold with nothing changed shows the same layout at once")
	hints.peek_shown(false)
	KeyHints.set_hint(hinted[0], "Ctrl+Q")
	hints.peek_shown(true)
	check(hints.busy() and hints.texts().is_empty(), "a changed key is laid out anew")
	slices(hints, "after a changed key")
	check("Ctrl+Q" in hints.texts() and not "Shift+F0" in hints.texts(), "and shows the key of now: %s" % [hints.texts()])
	crowd_is_clear(hints, page, "after a changed key")
	hints.peek_shown(false)
	KeyHints.set_hint(hinted[0], "Ctrl+Shift+E")
	hints.peek_shown(true)
	hints.process_frame_work(0.0)
	hints.process_frame_work(0.0)
	check(hints.busy() and hints.tests > 0, "the layout is under way")
	hints.peek_shown(false)
	hints.process_frame_work(0.0)
	check(not hints.busy() and hints.tests == 0 and hints.texts().is_empty(), "letting go midway ends the work, and nothing shows")
	hints.peek_shown(true)
	hints.process_frame_work(0.0)
	hints.process_frame_work(0.0)
	var panel := Button.new()
	page.add_child(panel)
	panel.position = Vector2(100.0, 200.0)
	panel.size = Vector2(400.0, 98.0)
	hints.process_frame_work(KeyHints.LOOKUP_SECONDS)
	check(hints.busy() and hints.tests == 0 and hints.texts().is_empty(), "a panel that opens midway is seen before anything shows")
	slices(hints, "with a panel opened midway")
	crowd_is_clear(hints, page, "with a panel opened midway")
	var before: Rect2 = hints.get_viewport_rect()
	var pixels: Vector2i = root.size
	root.size = Vector2i(1500, 700)
	check(hints.get_viewport_rect() != before, "the window has another size: %s" % hints.get_viewport_rect())
	hints.process_frame_work(0.0)
	check(hints.busy() and hints.texts().is_empty(), "a window of another size takes the old places away at once")
	hints.process_frame_work(0.0)
	root.size = pixels
	hints.process_frame_work(0.0)
	check(not hints.busy() and hints.get_viewport_rect() == before and hints.texts().size() == 60,
		"and back at its first size midway, the finished layout stands again: %d" % hints.texts().size())
	ticking(hints, page, hinted)
	restless(hints, page, hinted)
	hints.queue_free()
	page.queue_free()
	await process_frame

func ticking(hints: KeyHints, page: Control, hinted: Array[Button]) -> void:
	KeyHints.set_hint(hinted[0], "armour · on 12 s")
	hints.peek_shown(false)
	hints.peek_shown(true)
	slices(hints, "with an effect's seconds")
	var stood: Array[Rect2] = hints.rects()
	KeyHints.set_hint(hinted[0], "armour · on 13 s")
	hints.process_frame_work(KeyHints.LOOKUP_SECONDS)
	check(not hints.busy() and hints.rects() == stood and "armour · on 13 s" in hints.texts() and not "armour · on 12 s" in hints.texts(),
		"seconds that run are said in the same place, with no new layout: %s" % [hints.texts()])
	hints.peek_shown(false)
	KeyHints.set_hint(hinted[1], "bless · on 3 s")
	hints.peek_shown(true)
	hints.process_frame_work(0.0)
	hints.process_frame_work(0.0)
	var under_way: KeyHints.Layout = hints.layout
	KeyHints.set_hint(hinted[1], "bless · on 4 s")
	hints.process_frame_work(KeyHints.LOOKUP_SECONDS)
	check(under_way != null and hints.layout == under_way, "seconds that run midway begin no layout again")
	slices(hints, "with seconds that ran midway")
	check("bless · on 4 s" in hints.texts(), "and the bubble says the seconds of now: %s" % [hints.texts()])
	crowd_is_clear(hints, page, "with seconds that ran midway")

func restless(hints: KeyHints, page: Control, hinted: Array[Button]) -> void:
	hints.peek_shown(false)
	KeyHints.set_hint(hinted[1], "Shift+F1")
	KeyHints.set_hint(hinted[0], "step")
	hints.peek_shown(true)
	var fresh: int = calls_until(hints, hinted[0], "Shift+F1")
	check(fresh <= RESTLESS_CALLS, "a screen that changes at every look still gets its hints: %d calls" % fresh)
	crowd_is_clear(hints, page, "on a restless screen")
	KeyHints.set_hint(hinted[1], "Ctrl+Shift+Alt+End")
	var standing: int = calls_until(hints, hinted[0], "Ctrl+Shift+Alt+End")
	check(standing <= RESTLESS_CALLS, "and hints that are up follow it: %d calls" % standing)
	crowd_is_clear(hints, page, "after a change on a restless screen")

func calls_until(hints: KeyHints, moving: Button, wanted: String) -> int:
	var calls: int = 0
	while calls <= RESTLESS_CALLS and not wanted in hints.texts():
		calls += 1
		KeyHints.set_hint(moving, "step".repeat(calls % 5 + 1))
		hints.process_frame_work(KeyHints.LOOKUP_SECONDS)
		check(hints.tests <= KeyHints.TESTS_A_FRAME, "a restless screen's frame has its limit too: %d" % hints.tests)
	return calls

func corner() -> void:
	var stats := StatsBar.new()
	root.add_child(stats)
	await process_frame
	stats.refresh()
	var row: PackedStringArray = []
	for node: Node in stats.find_children("*", "Button", true, false):
		if (node as Button).visible:
			var figure: String = node.name.to_lower()
			row.append(stats.figure_text(figure) if stats.figure_cells.has(figure) else (node as Button).text)
	check(" · ".join(row) == "OB — · DB — · PB — · Arm — · Mood — · Cast — · Alert —", "the corner is one row, in the user's order: %s" % " · ".join(row))
	check(stats.tooltip_text.is_empty() and stats.badges.labelled and not stats.badges.show_wimpy and not stats.badges.wimpy.visible,
		"no tooltip, the names before the words, no wimpy pill")
	check(stats.badges.get_children().find(stats.badges.dot) == stats.badges.mood.get_index() + 1
		and stats.effort.get_index() == stats.badges.dot.get_index() + 1 and stats.badges.alertness.get_index() == stats.effort.get_index() + 2,
		"a dot stands after the mood, then the effort, a dot and the alertness")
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

func press_on(button: Button, twice: bool = false, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = true
	event.double_click = twice
	button.gui_input.emit(event)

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
	press_on(mood)
	check(stats.badges.mood_menu.visible and stats.badges.mood_menu.item_count == CharModes.MOODS.size(), "one click opens every mood, at once")
	stats.badges.mood_menu.hide()
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent.is_empty(), "and sends nothing of its own: %s" % [sent])
	stats.badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("brave"))
	check(sent == ["change mood brave"], "a choice there sends it: %s" % [sent])
	Answers.answer(stats.badges)
	stats.refresh()
	sent.clear()
	press_on(mood, false, MOUSE_BUTTON_RIGHT)
	check(stats.badges.mood_menu.visible and sent.is_empty(), "a right click opens the list too")
	stats.badges.mood_menu.hide()
	press_on(stats.effort)
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent == ["change spellcasting quick"], "one click on the effort goes to quick: %s" % [sent])
	Answers.answer(stats)
	modes.receive("Char.Vitals", {"spell-effort": "quick"})
	stats.refresh()
	sent.clear()
	press_on(stats.effort)
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent == ["change spellcasting normal"], "and from quick back to normal: %s" % [sent])
	Answers.answer(stats)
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
	hud.grip.free()
	hud.queue_free()
	await process_frame

func feed_fight(link: OfflineLink) -> void:
	var rows: Array[Dictionary] = []
	for skill: String in ["Bash", "Kick", "Rescue", "Escape", "Charge", "Disengage"]:
		rows.append({"name": skill, "knowledge": "Good", "class": "Warrior"})
	for spell: String in ["Magic missile", "Chill touch", "Burning hands", "Cure light", "Armour", "Shield"]:
		rows.append({"name": spell, "knowledge": "Good", "class": "Magic User", "mana": 10, "casting": "Very short"})
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": true, "paged": false, "rows": rows}]])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.group_set([
		{"id": 1, "name": "Tester", "type": "you", "hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90},
		{"id": 2, "name": "Gandalf", "type": "ally", "hp": 60, "maxhp": 120}, {"id": 3, "name": "Sam", "type": "ally", "hp": 40, "maxhp": 80}])])
	link.feed([ProtocolFrames.room_chars_set([ProtocolFrames.room_char(8, "a big orc", "npc", "fighting", {"fighting": "you"}),
		ProtocolFrames.room_char(9, "a black wolf"), ProtocolFrames.room_char(21, "*Gandalf*", "ally")])])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "armour": 66, "wimpy": 20, "mood": "normal", "affects": [], "wounds": []})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "ride": true,
		"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf", "buffer-hits": "wounded"})])

func words_on(node: Node, seen: Rect2) -> Dictionary[String, Rect2]:
	var words: Dictionary[String, Rect2] = {}
	for child: Node in node.get_children():
		if child is Viewport or child is KeyHints:
			continue
		var part: Rect2 = seen
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var at: Rect2 = control.get_global_rect().intersection(seen)
			if at.has_area() and control.is_visible_in_tree() and has_words(control):
				words[str(control.get_path())] = at
			if control.clip_contents:
				part = at
		words.merge(words_on(child, part))
	return words

func has_words(control: Control) -> bool:
	if control is Label:
		return not (control as Label).text.is_empty()
	return control is Button or control is VitalBar or control is LineEdit

func hinted_on(node: Node, seen: Rect2) -> PackedStringArray:
	var texts: PackedStringArray = []
	for child: Node in node.get_children():
		if child is Viewport or child is KeyHints:
			continue
		var part: Rect2 = seen
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var at: Rect2 = control.get_global_rect().intersection(seen)
			if at.has_area() and control.is_visible_in_tree() and not KeyHints.hint_of(control).is_empty():
				texts.append(KeyHints.hint_of(control))
			if control.clip_contents:
				part = at
		texts.append_array(hinted_on(child, part))
	return texts

func newest_lines(hud: Hud) -> Rect2:
	var log_label: RichTextLabel = hud.console.transcript
	var area: Rect2 = log_label.get_global_rect()
	var row: float = float(log_label.get_content_height()) / float(log_label.get_line_count())
	var foot: float = area.end.y - log_label.get_theme_stylebox(&"normal").get_margin(SIDE_BOTTOM)
	return Rect2(area.position.x, foot - row * 3.0, area.size.x, row * 3.0).intersection(area)

func all_words(hud: Hud) -> Dictionary[String, Rect2]:
	var words: Dictionary[String, Rect2] = words_on(hud, hud.hints.get_viewport_rect())
	for line: Node in hud.messages.get_children():
		if line is RichTextLabel:
			words[str(line.get_path())] = (line as RichTextLabel).get_global_rect()
	var notices: EffectNotices = hud.status_corner.notices
	for index: int in range(notices.lines.size()):
		words["notice %d" % index] = notices.get_global_transform() * notices.line_rect(index)
	words["the log's newest lines"] = newest_lines(hud)
	return words

func hints_are_clear(hud: Hud, about: String) -> void:
	look(hud.hints)
	var texts: PackedStringArray = hud.hints.texts()
	var stood: Array[Rect2] = hud.hints.rects()
	var screen: Rect2 = hud.hints.get_viewport_rect()
	var words: Dictionary[String, Rect2] = all_words(hud)
	var wrong: PackedStringArray = []
	for i: int in range(stood.size()):
		if not screen.encloses(stood[i]):
			wrong.append("%s leaves the screen" % texts[i])
		for j: int in range(i + 1, stood.size()):
			if stood[i].intersects(stood[j]):
				wrong.append("%s over %s" % [texts[i], texts[j]])
		for path: String in words:
			if stood[i].intersects(words[path]):
				wrong.append("%s over %s" % [texts[i], path])
	for piece: Control in [hud.target, hud.group, hud.strip, hud.system, hud.modes, hud.console.transcript]:
		check(piece.is_visible_in_tree(), "%s: %s is up in the fight" % [about, piece.name])
	var wanted: PackedStringArray = hinted_on(hud, screen)
	var placed: PackedStringArray = texts.duplicate()
	wanted.sort()
	placed.sort()
	check(placed == wanted, "%s: every hint on the screen has its bubble: %s of %s" % [about, placed, wanted])
	check(not stood.is_empty() and wrong.is_empty(),
		"%s: %d hints clear of one another and of %d controls' words: %s" % [about, stood.size(), words.size(), wrong])
	var unnamed: PackedStringArray = []
	for pair: Array in SystemButtons.ENTRIES:
		var called: String = str(pair[0])
		var button: Button = hud.system.get_node(called)
		var entry: MenuRegistry.Entry = hud.menu.registry.find(pair[1])
		var key: String = hud.bindings.hint(entry.key) if entry != null and not entry.key.is_empty() else ""
		if button.is_visible_in_tree() and not KeyHints.worded(key, called) in texts:
			unnamed.append(called)
	for group: Array in SideColumn.GROUPS:
		for pair: Array in group:
			var column_button: Button = hud.toolbox.get_node(str(pair[0]))
			var column_entry: MenuRegistry.Entry = hud.menu.registry.find(pair[1])
			var column_key: String = hud.bindings.hint(column_entry.key) if column_entry != null and not column_entry.key.is_empty() else ""
			var column_name: String = hud.toolbox.words_of(column_button)
			if column_button.is_visible_in_tree() and not KeyHints.worded(column_key, column_name) in texts:
				unnamed.append(column_name)
	no_key_twice(hud, about)
	check(unnamed.is_empty(), "%s: every icon at the lower right shows its name and its key: missing %s in %s" % [about, unnamed, texts])

func no_key_twice(hud: Hud, about: String) -> void:
	var twice: PackedStringArray = []
	var keyed: int = 0
	for row: ActionButtons in [hud.skill_buttons, hud.spell_buttons, hud.extra_buttons]:
		for place: int in row.buttons:
			var face: ActionButtons.Face = row.faces[place]
			var cell: Button = row.buttons[place]
			var hint: String = KeyHints.hint_of(cell)
			if face.corner and not face.hint.is_empty():
				keyed += 1
				if hint.begins_with(face.hint + " · "):
					twice.append(hint)
	for index: int in range(hud.quick.buttons.size()):
		var key: String = hud.quick.key_of(hud.quick.standing()[index])
		var button: Button = hud.quick.buttons[index]
		if not key.is_empty():
			keyed += 1
			if not button.text.begins_with(key) or KeyHints.hint_of(button).begins_with(key):
				twice.append("%s on %s" % [KeyHints.hint_of(button), button.text])
	check(keyed > 0 and twice.is_empty(), "%s: no hint says a key again that its button shows, of %d: %s" % [about, keyed, twice])

func steady(hud: Hud, what: String, change: Callable) -> void:
	var texts: PackedStringArray = hud.hints.texts()
	var before: Array[Rect2] = hud.hints.rects()
	change.call()
	look(hud.hints)
	var after: Array[Rect2] = hud.hints.rects()
	check(hud.hints.texts() == texts, "%s: the same hints stand: %s, before %s" % [what, hud.hints.texts(), texts])
	var words: Dictionary[String, Rect2] = all_words(hud)
	var moved: PackedStringArray = []
	for index: int in range(mini(before.size(), after.size())):
		var was: Rect2 = before[index]
		if after[index] != was and not words.values().any(func(taken: Rect2) -> bool: return taken.intersects(was)):
			moved.append("%s from %s to %s" % [texts[index], was, after[index]])
	check(moved.is_empty(), "%s: no hint that is still clear moves: %s" % [what, moved])

func hints_stay(hud: Hud) -> void:
	var notices: EffectNotices = hud.status_corner.notices
	notices.clear_notices()
	look(hud.hints)
	steady(hud, "an effect notice comes", func() -> void: notices.add("armour", "lost"))
	steady(hud, "a second one drifts in", func() -> void: notices.add("bless", "gained"))
	steady(hud, "it has drifted", func() -> void: notices.advance(EffectNotices.DRIFT_SECONDS))
	steady(hud, "the notices go", notices.clear_notices)
	steady(hud, "a bar moves", func() -> void: hud.target.health.position.x += 6.0)
	var icon: int = hud.hints.texts().find(KeyHints.hint_of(hud.system.get_node("Skills") as Control))
	var under: Rect2 = hud.hints.rects()[icon]
	steady(hud, "the marker crosses a hint", func() -> void:
		hud.marker.visible = true
		hud.marker.position = under.position - Vector2(10.0, 10.0))
	check(hud.hints.rects()[icon] == under, "the opponent's marker pushes no hint away: %s, before %s" % [hud.hints.rects()[icon], under])

func in_a_fight() -> void:
	root.size = Vector2i(1920, 1080)
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.set(&"auto_load", false)
	app.set(&"persist_settings", false)
	var link := OfflineLink.new()
	var shipped: Node = app.get(&"link")
	shipped.free()
	app.set(&"link", link)
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.get(&"hud")
	hud.bindings.lay([fixture_layer("input/fight_keys.txt")])
	feed_fight(link)
	for index: int in range(12):
		hud.console.write("A big orc hits you, line %d.\n" % index)
	for _frame: int in range(120):
		if hud.strip.visible:
			break
		await process_frame
	hud.hints.hold_seconds = 0.0
	for shape: Array in [[Vector2i(1920, 1080), UiScale.DEFAULT], [Vector2i(1280, 720), UiScale.DEFAULT], [Vector2i(1920, 1200), &"150"]]:
		var pixels: Vector2i = shape[0]
		var scale: StringName = shape[1]
		root.size = pixels
		UiScale.apply(root, scale)
		await settle(5)
		hud.layout()
		hud.messages.add("Sam tells you 'hold the bridge'")
		hud.system.refresh()
		await settle(3)
		hud.status_corner.notices.clear_notices()
		for effect: String in ["armour", "bless", "strength", "shield"]:
			hud.status_corner.notices.add(effect, "lost")
		hints_are_clear(hud, "%s at %s" % [pixels, scale])
	hints_stay(hud)
	var before: String = KeyHints.worded(hud.bindings.hint("#window inventory"), "Inventory")
	var own := InputProfile.new()
	for key: String in hud.bindings.hints("#window inventory"):
		own.bindings["play|" + key] = ""
	own.bindings["play|Alt+Y"] = "#window inventory"
	own.bindings["play|Alt+T"] = "#slot 1"
	hud.quick.put("Wake Sam", "wake sam")
	own.bindings["play|Alt+Q"] = QuickButtons.number_command(hud.quick.entry_of("Wake Sam").number)
	hud.bindings.lay([own])
	await settle(3)
	hud.system.refresh()
	look(hud.hints)
	var after: PackedStringArray = hud.hints.texts()
	check(before != "Inventory" and "Alt+Y · Inventory" in after and not before in after,
		"after a rebind the icon shows the new key and not '%s': %s" % [before, after])
	var waking: Button = hud.quick.buttons[hud.quick.labels().find("Wake Sam")]
	check(waking.text == "Alt+Q · Wake Sam" and KeyHints.hint_of(waking) == "wake sam",
		"a quick action button shows its key of now, and its hint only the command: %s, %s" % [waking.text, KeyHints.hint_of(waking)])
	no_key_twice(hud, "after a rebind")
	UiScale.apply(root, UiScale.DEFAULT)
	app.queue_free()
	await settle(3)
