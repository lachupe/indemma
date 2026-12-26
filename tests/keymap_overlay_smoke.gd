# tier: fast
extends "res://tests/test_support.gd"

# The keymap overlay (W2.3; ADR 0148, every input is a binding to a command): the keyboard, the number pad and the
# mouse drawn from the one resolver, so what the overlay shows is what a press runs, synthetic, no map.
#   - every key the resolver binds, that the drawing has a key for, is lit; a key nothing binds is not;
#   - hovering a key says its binding, its command and the layer that holds it; a key with none says so;
#   - the legend lists every binding once, in one of four columns, and a click on a line lights its key;
#   - the filter narrows the legend and dims the keys it does not match, clearing it brings them back;
#   - Edit bindings… asks for the settings page and closes; Escape (the dialog stack) closes it.
#
#   ./run.sh --headless --script tests/keymap_overlay_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func cap_of(overlay: KeymapOverlay, id: String) -> KeymapOverlay.Cap:
	var found: Array = overlay.cap_by_id.get(id, [])
	return found[0] if not found.is_empty() else null

func legend_lines(overlay: KeymapOverlay) -> int:
	var count: int = 0
	for category: StringName in KeymapOverlay.CATEGORIES:
		for child: Node in overlay.columns[category].get_children():
			if child is Button:
				count += 1
	return count

func run() -> void:
	root.size = Vector2i(1280, 800)
	var bindings: InputBindings = InputBindings.as_shipped()
	var mine := InputProfile.new()
	mine.name = "character:Test"
	mine.bindings["play|F5"] = "kill $target"
	mine.bindings["play|Ctrl+F7"] = "#slot 7"
	bindings.lay_one(mine)
	var overlay := KeymapOverlay.new()
	overlay.bindings = bindings
	root.add_child(overlay)
	await settle(2)
	overlay.open()
	await settle(2)
	check(overlay.visible, "the overlay opens")
	check(overlay.rows.size() > 20, "it lists the shipped bindings: %d" % overlay.rows.size())

	for row: Dictionary in overlay.rows:
		for id: String in row["ids"]:
			var cap: KeymapOverlay.Cap = cap_of(overlay, id)
			if cap != null:
				check(cap.bound if bool(row["plain"]) else cap.bound or cap.held, "%s is bound (%s) and lit on the keyboard" % [id, row["shown"]])
	var bound_ids: Dictionary = {}
	for row: Dictionary in overlay.rows:
		for id: String in row["ids"]:
			bound_ids[id] = true
	for cap: KeymapOverlay.Cap in overlay.caps:
		if not bound_ids.has(cap.id):
			check(not cap.bound and not cap.held, "%s binds nothing and stays dim" % cap.id)

	var f5: KeymapOverlay.Cap = cap_of(overlay, "F5")
	check(f5 != null and f5.bound and f5.token == KeymapOverlay.TOKENS[&"combat"], "F5, kill, is a combat key")
	check(f5.custom, "a key the character's file binds is marked")
	overlay.hover(f5)
	var said: String = overlay.bar_label.text
	check(said.begins_with("Hovering F5:") and said.contains("kill $target") and said.contains("character:Test"),
		"hovering F5 says its binding, its command and its layer: %s" % said)
	overlay.hover(null)
	check(overlay.bar_label.text == KeymapOverlay.IDLE, "with nothing hovered the bar says what to do")
	var meant: Dictionary[String, String] = {"T": "tell", "R": "reply", "G": "gtell", "N": "narr", "Y": "tgt", "X": "door",
		"F": "look"}
	for id: String in meant:
		var cap: KeymapOverlay.Cap = cap_of(overlay, id)
		check_eq(cap.short if cap != null else "", meant[id], "the %s key says what it is for" % id)
	check(not overlay.rows_of_cap("Space").is_empty(), "Space is bound")
	check_eq(KeymapOverlay.short_of("#prompt wimpy: wimpy $0"), "wimpy", "Ctrl+W's prompt says wimpy")
	for cap: KeymapOverlay.Cap in overlay.caps:
		check(cap.short != "ask", "no key says ask: %s" % cap.id)
	check(overlay.rows_of_cap("L").all(func(row: Dictionary) -> bool: return not bool(row["plain"])), "L alone binds nothing")
	check_eq(KeymapOverlay.short_of("#prompt -value=$x whisper: whisper $0"), "whisp", "a player's own prompt says its label")
	var empty_id: String = ""
	for cap: KeymapOverlay.Cap in overlay.caps:
		if not cap.bound and not cap.held and cap.id.length() == 1 and cap.id != "Z":
			empty_id = cap.id
			break
	if not empty_id.is_empty():
		overlay.hover(cap_of(overlay, empty_id))
		check(overlay.bar_label.text.ends_with("not bound"), "a free key says so: %s" % overlay.bar_label.text)
		overlay.hover(null)
	var mouse: KeymapOverlay.Cap = cap_of(overlay, "Mouse Right")
	check(mouse != null and mouse.bound, "the right button is on the mouse, from what the client does with it")
	var pad: KeymapOverlay.Cap = cap_of(overlay, "Keypad 8")
	check(pad != null and pad.bound, "Keypad 8 is a key of the pad and is bound")

	var in_columns: int = 0
	for row: Dictionary in overlay.rows:
		check(row["category"] in KeymapOverlay.CATEGORIES, "%s sits in one of the four columns" % row["shown"])
		in_columns += 1
	check_eq(legend_lines(overlay), in_columns, "the legend holds every binding once")
	check_eq(KeymapOverlay.category_of("#slot 3"), &"slots", "#slot is an action slot")
	check_eq(KeymapOverlay.category_of("kill $target"), &"combat", "kill is combat")
	check_eq(KeymapOverlay.category_of("#walk forward"), &"move", "#walk is movement")
	check_eq(KeymapOverlay.category_of("#window inventory"), &"dialogs", "#window is a dialog")

	var first_line: int = overlay.rows.find_custom(func(row: Dictionary) -> bool: return "F5" in (row["ids"] as PackedStringArray))
	overlay.pick_row(first_line)
	await settle(2)
	check(f5.lit, "a click on a legend line lights its key")
	overlay.pick_row(first_line)
	check(not f5.lit, "a second click lets it go")
	overlay.pick_cap(f5)
	check(f5.lit and overlay.bar_label.text.contains("kill $target"), "a click on a key keeps it lit and its words in the bar")
	overlay.pick_cap(f5)

	var before: int = legend_lines(overlay)
	overlay.filter.text = "kill"
	overlay.filter.text_changed.emit("kill")
	await settle(2)
	var after: int = legend_lines(overlay)
	check(after > 0 and after < before, "the filter narrows the legend: %d of %d" % [after, before])
	check(not f5.dim, "a key the filter matches stays")
	var other: KeymapOverlay.Cap = cap_of(overlay, "Keypad 8")
	check(other.dim, "a key it does not match is dimmed")
	overlay.filter.text = ""
	overlay.filter.text_changed.emit("")
	await settle(2)
	check(legend_lines(overlay) == before and not other.dim, "clearing the filter brings everything back")

	var f9: KeymapOverlay.Cap = cap_of(overlay, "F9")
	check(f9.bound and f9.short == "#9", "F9 ships bound to slot 9: '%s'" % f9.short)
	var one: KeymapOverlay.Cap = cap_of(overlay, "1")
	check(not one.bound and one.held and one.short.is_empty(), "Alt+1 does not make 1 look bound: '%s'" % one.short)
	var later := InputProfile.new()
	later.name = "core"
	later.bindings["play|1"] = "#slot 9"
	later.bindings["play|F1"] = ""
	bindings.lay_one(later)
	await settle(2)
	check(one.bound and one.short == "#9", "a key bound while the window is open shows at once: '%s'" % one.short)
	check(not cap_of(overlay, "F1").bound, "and one unbound goes dark")

	var asked: Array = [0]
	overlay.edit_requested.connect(func() -> void: asked[0] += 1)
	overlay.edit_button.pressed.emit()
	check(asked[0] == 1 and not overlay.visible, "Edit bindings… asks for the settings page and closes")
	overlay.open()
	await settle(2)
	DialogStack.join(overlay, overlay.close)
	check(DialogStack.close_top(root.get_tree()) and not overlay.visible, "the close-dialog command closes it")

	var shipped: InputBindings = InputBindings.as_shipped()
	var keymap_key: InputEventKey = InputBindings.parse_chord("Shift+Slash").event()
	check(shipped.command_for(InputBindings.PLAY, keymap_key) == "#window keymap", "Shift+Slash opens the overlay in the shipped keys")
	if not failed:
		print("PASS: the keymap overlay is drawn from the bindings")
	end_test(1 if failed else 0)
