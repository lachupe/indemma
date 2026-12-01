# tier: fast
extends "res://tests/test_support.gd"

# FIX.149: real GUI routing on a map-free HUD. Invisible resize decoration must
# keep its hit area; Details blocks covered controls across canvas layers, while
# leaving the rest of the HUD usable. Escape dismisses only Details.
#   ./run.sh --headless --script tests/room_window_interaction_smoke.gd

var failed: bool = false

func pointer(point: Vector2, held: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event)
	await settle(2)

func button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	Input.parse_input_event(event)
	await settle(2)

func click(point: Vector2) -> void:
	await pointer(point)
	await button(point, true)
	await button(point, false)

func escape(echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	await settle(2)
	event = event.duplicate()
	event.pressed = false
	event.echo = false
	Input.parse_input_event(event)
	await settle(2)

func canvas_layer(item: Node) -> CanvasLayer:
	var ancestor: Node = item.get_parent()
	while ancestor != null:
		if ancestor is CanvasLayer:
			return ancestor as CanvasLayer
		ancestor = ancestor.get_parent()
	return null

func probe(parent: Node, at: Vector2, counts: Array[int], index: int) -> Button:
	var control := Button.new()
	control.text = "Covered control" if index < 2 else "Outside control"
	control.position = at
	control.size = Vector2(140, 30)
	control.focus_mode = Control.FOCUS_NONE
	control.pressed.connect(func() -> void: counts[index] += 1)
	parent.add_child(control)
	return control

func dossier(named: String) -> Dictionary:
	var rows: Array = []
	for index: int in range(45):
		rows.append({"label": "Note %d" % index, "value": "Room information %d" % index})
	return {"name": named, "key": "mume:123", "sections": [
		{"title": "Room", "rows": rows},
		{"title": "Coordinates", "developer": true, "rows": [{"label": "Frame", "value": "developer frame"}]}]}

func run() -> void:
	root.size = Vector2i(1280, 800)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	hud.info.dossier_source = func() -> Dictionary: return dossier("A Dusty Trail")
	hud.info.open_details()
	await settle()
	var details: RoomDetailsWindow = hud.info.details
	var all_grips: Array[DockGrip] = [hud.grip]
	all_grips.append_array(hud.room_grips)
	all_grips.append_array(hud.log_grips)
	all_grips.append_array(details.grips)
	await pointer(Vector2(1200, 700))
	for grip: DockGrip in all_grips:
		check(grip.visible and not grip.lit(), "an untouched %s handle has no decoration but keeps its hit area" % grip.axes)
	# The corner is invisible until entered. Pressing it captures the mouse even
	# when the cursor leaves the moving window, and release persists the new size.
	# The aim is a point inside the grip and the viewport: at the card's prose
	# width the window is wider (FEAT.27), so its corner can sit on the screen's edge.
	var corner: DockGrip = details.grips.back()
	var start: Vector2 = corner.get_global_rect().position + Vector2(6.0, 6.0)
	await pointer(start)
	check(corner.hovered and corner.lit(), "entering the invisible Details corner reveals its decoration")
	await button(start, true)
	await pointer(start + Vector2(35, 25), true)
	check(corner.dragging and corner.lit() and details.chosen_size != Vector2.ZERO,
		"a captured corner drag stays lit and changes the remembered Details size")
	await button(start + Vector2(35, 25), false)
	await pointer(Vector2(1200, 700))
	check(not corner.dragging and not corner.lit(), "release followed by leaving hides the corner again")
	var remembered: Vector2 = details.chosen_size
	await pointer(corner.get_global_rect().get_center())
	hud.info.hide()
	await settle()
	var hidden_cleanly: bool = not details.is_visible_in_tree() and not hud.info.details_layer.visible
	for grip: DockGrip in details.grips:
		hidden_cleanly = hidden_cleanly and not grip.is_visible_in_tree() and not grip.lit() and not grip.dragging
	check(hidden_cleanly, "hiding the room card hides its foreground Details canvas and resets every Details grip")
	await pointer(Vector2(1200, 700))
	hud.info.show()
	await settle()
	check(details.is_visible_in_tree() and hud.info.details_layer.visible
		and details.chosen_size.is_equal_approx(remembered) and details.size.is_equal_approx(remembered),
		"showing the room card restores its open Details window at the remembered resize")
	# A hidden handle must forget the hover/drag state, rather than flashing on
	# the next open. This fixture isolates hide-during-capture from window layout.
	# Its place is one the open Details window does not cover: at the card's prose
	# width (FEAT.27) the window reaches the screen's right edge.
	var isolated := DockGrip.new()
	isolated.configure(Vector2(1, 1))
	isolated.position = Vector2(640, 650)
	isolated.size = Vector2(16, 16)
	hud.base.add_child(isolated)
	start = isolated.get_global_rect().get_center()
	await pointer(start)
	await button(start, true)
	check(isolated.dragging and isolated.lit(), "an invisible room/log-style corner still accepts a press")
	isolated.hide()
	await settle()
	check(not isolated.dragging and not isolated.hovered and not isolated.lit(), "hiding resets captured and hovered grip state")
	await button(start, false)
	isolated.queue_free()
	# Position over the transcript and its top-level resize edge. add_overlay()
	# runs after Details opens, proving later-added popup controls stay behind it.
	details.global_position = Vector2(100, console.position.y - 70)
	details.size = Vector2(600, 300)
	details.place_grips()
	await settle()
	var counts: Array[int] = [0, 0, 0]
	var underneath: Button = probe(hud.base, details.global_position + Vector2(30, 95), counts, 0)
	var late := Control.new()
	late.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_overlay(late)
	var late_button: Button = probe(late, details.global_position + Vector2(220, 95), counts, 1)
	var outside: Button = probe(late, Vector2(1000, 600), counts, 2)
	await settle()
	var layer: CanvasLayer = canvas_layer(details)
	check(layer != null and layer.layer == RoomDetailsWindow.FOREGROUND_LAYER and layer.layer > hud.popup_layer.layer,
		"Details and its child grips draw above ordinary HUD and later-added popup layers")
	var backdrop := details.get_theme_stylebox("panel") as StyleBoxFlat
	# Every window stands on the window ground, `surface_window` (FEAT.232, docs/current/ui-style.md): near opaque, so
	# that nothing it covers reads through it.
	check(backdrop != null and backdrop.bg_color.is_equal_approx(HudStyle.ink(details, &"surface_window")) and backdrop.bg_color.a >= 0.95,
		"Details stands on the near-opaque window ground over covered window contents: %s" % [backdrop.bg_color if backdrop != null else null])
	await click(underneath.get_global_rect().get_center())
	await click(late_button.get_global_rect().get_center())
	check(counts[0] == 0 and counts[1] == 0, "Details blocks pointer presses to both HUD controls and later popup controls beneath it")
	start = Vector2(300, console.position.y)
	check(details.get_global_rect().has_point(start) and hud.grip.get_global_rect().has_point(start),
		"the overlap fixture covers the transcript resize strip")
	var log_before: Rect2 = console.get_rect()
	await pointer(start)
	await button(start, true)
	await pointer(start + Vector2(0, -25), true)
	await button(start + Vector2(0, -25), false)
	check(console.get_rect().is_equal_approx(log_before) and not hud.grip.dragging,
		"Details blocks capture and resizing through the covered transcript grip")
	await click(outside.get_global_rect().get_center())
	check(counts[2] == 1 and details.visible, "a control outside Details stays usable without dismissing the floating window")
	var closes: Array[int] = [0]
	details.closed.connect(func() -> void: closes[0] += 1)
	console.focus_input()
	console.input.text = "say keep this line"
	await settle()
	await escape(true)
	check(details.visible and closes[0] == 0, "an echoed Escape does not dismiss Details")
	console.focus_input()
	await escape()
	check(not details.visible and closes[0] == 1, "Escape closes Details exactly once")
	check(console.input.text == "say keep this line" and console.is_typing() and console.input.has_focus(),
		"the consumed dismissal preserves command text, focus and edit mode")
	await escape(true)
	check(closes[0] == 1 and console.is_typing() and console.input.has_focus() and console.input.text == "say keep this line",
		"an Escape repeat after dismissal preserves command focus and text without another close")
	check(console.visible and outside.is_visible_in_tree(), "Escape leaves unrelated windows visible")
	check(not details.dismiss() and closes[0] == 1, "dismissing an already hidden Details window emits no extra close")
	# Reopen, pin/follow, developer filtering, copies and scrolling survive the
	# layer and dismissal changes; buttons use the same real pointer route.
	hud.info.open_details()
	await settle()
	await click(details.pin_button.get_global_rect().get_center())
	check(details.visible and details.pinned, "Details reopens and its Pin button remains clickable")
	details.show_dossier(dossier("Another room"))
	check(str(details.dossier["name"]) == "A Dusty Trail", "a pinned reopened window keeps its room")
	# A field's help comes up as a help card: small type, wrapped at HelpBox width, not one long line.
	var boxes: Array[Node] = details.find_children("*", "VBoxContainer", true, false).filter(
		func(node: Node) -> bool: return node is RoomDetailsWindow.HelpBox)
	var long_help: String = "The way out to the north: where it goes, and what is known of it. ".repeat(4)
	var card: Label = (boxes[0]._make_custom_tooltip(long_help) as Label) if not boxes.is_empty() else null
	check(card != null and card.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART
		and is_equal_approx(card.custom_minimum_size.x, HudStyle.HELP_WIDTH) and card.get_theme_font_size("font_size") == HudStyle.SMALL_SIZE,
		"a field's tooltip is a wrapped help card in small type (%d boxes)" % boxes.size())
	if card != null:
		card.free()
	hud.info.set_developer(true)
	await settle()
	check("developer frame" in details.copy(false) and "developer frame" in details.copy(true),
		"text and JSON copies retain visible developer sections")
	hud.info.set_developer(false)
	await settle()
	check(not "developer frame" in details.copy(false) and not "developer frame" in details.copy(true),
		"turning Developer off filters both copies")
	details.scroll.scroll_vertical = 200
	await settle()
	check(details.scroll.scroll_vertical > 0, "long Details content still scrolls")
	await click(details.pin_button.get_global_rect().get_center())
	details.show_dossier(dossier("Another room"))
	check(not details.pinned and str(details.dossier["name"]) == "Another room", "unpinning restores room following")
	await click(details.close_button.get_global_rect().get_center())
	check(not details.visible and closes[0] == 2, "the close button uses the same dismissal and close notification")
	hud.info.toggle_details()
	hud.info.toggle_details()
	check(not details.visible and closes[0] == 3, "the room Details toggle also dismisses through the shared path")
	hud.queue_free()
	await settle()
	end_test(1 if failed else 0)
