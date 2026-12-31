# tier: fast
extends "res://tests/test_support.gd"

# FEAT.33, the examine card (src/runtime/hud/examine_popup.gd), synthetic: the world scene on a two-room catalogue, a link
# that says it is attached and records what would have been sent, fed Room.Chars by hand and, for `exa melrandir`,
# what MMapper sends in the user's capture of 2026-10-14 (captures/live/all-2026-10-14-230826.log, 23:38:06; the shape
# of MMapper's TestLogRules examineEquipmentTest): MUME's condition line, "Melrandir is using:" and the 21 worn lines,
# MMapper.Char.Equipment {"owner": "Melrandir", 21 items}, then the prompt.
#
# That Examine on the figure's card (the room menu's entry takes the same verb) and a typed `exa melrandir` bring up
# the card with the name, the room line, the condition line and every item in MUME's order with its slot; that
# nothing in it holds or takes the focus, so the command line keeps it; that it goes at a click outside, at its close
# button, when the body changes room and after its time; that the player's own equipment is untouched; and that an
# examine the client sends itself -- the collector's look (its capture of descriptions) or a quiet read -- and a
# reply of "You do not see that here." bring up nothing. Escape closes the dialogs top-most first (FIX.233): the
# examine card over the figure's card it was examined from, then that card; the Gag editor over the room details window.
# FEAT.58 decision 8: the Doll button shows the equipment on the view-only doll (every item in a slot or still listed,
# the item card on hover, no drag, no focus) and goes back to the list; decision 9: a mount by the mob database has
# Lead and Ride in the column, a creature that is none has not.
#
#   ./run.sh --headless --script tests/examine_popup_smoke.gd

const MEL: int = 21
const ORC: int = 22
const WOLF: int = 24
const PONY: int = 25
## A rules folder of the test's own: #bind writes the profile.
var ROOT: String = "user://examine_popup_smoke_rules-%d" % OS.get_process_id()
const PROMPT: String = "!# CW>"
## The capture's items: label, slot, name, condition, flags.
const WORN: Array = [
	["wielded", "wielded", "an engraved warhammer", null, []],
	["used as shield", "shield", "a bejewelled oak staff", null, ["it has a soft glowing aura"]],
	["worn on head", "head", "a great helm", "flawless", []],
	["worn on body", "body", "a fine metal breastplate", "flawless", []],
	["worn about body", "about", "a fine grey cloak", "flawless", []],
	["worn on arms", "arms", "a fine pair of metal vambraces", "flawless", []],
	["worn on hands", "hands", "a fine pair of metal gauntlets", "flawless", []],
	["worn on legs", "legs", "a fine pair of metal greaves", "flawless", []],
	["worn on feet", "feet", "a fine pair of metal boots", "flawless", []],
	["worn around neck", "neck", "a plain scarf", "satisfactory", []],
	["worn around neck", "neck", "a rough wooden horn", null, []],
	["worn on wrist", "wrist", "a keyring with a key and a set of lock picks", null, []],
	["worn on finger", "finger", "a ring", null, []],
	["worn on finger", "finger", "an ancient ruby ring", null, []],
	["worn on back", "back", "a leather backpack", null, []],
	["worn as belt", "belt", "a broad silver belt", null, []],
	["worn on belt", "belt", "a gem-inlaid knife", "flawless", []],
	["worn on belt", "belt", "a water skin", null, []],
	["worn on belt", "belt", "a stone", null, []],
	["worn on belt", "belt", "an enhanced herbal kit", null, []],
	["worn on belt", "belt", "a red ruby", null, ["it has a soft glowing aura"]],
]

var failed: bool = false
var app: Node3D
var link: OfflineLink
var popup: ExaminePopup

func left_click(at: Vector2) -> bool:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	return app.commands.mouse(press)

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String, exits: Dictionary = {}) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": exits})

## A chunk of MUME's text, as MMapper relays it.
func mud(text: String, go_ahead: bool = false) -> void:
	link.feed([[Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": text, "source": "mud", "goAhead": go_ahead}]])

## MMapper.Char.Equipment as MMapper sent it for `exa melrandir`.
func equipment_payload() -> Dictionary:
	var items: Array = []
	var lines: PackedStringArray = []
	for index: int in range(WORN.size()):
		var row: Array = WORN[index]
		var said: String = "<%s> %s" % [row[0], row[2]]
		if row[3] != null:
			said += " (%s)" % row[3]
		for flag: String in row[4]:
			said += "; " + flag
		lines.append(said)
		items.append({"condition": row[3], "count": 1.0, "flags": row[4], "handle": "test:%d" % index, "index": float(index), "label": row[0],
			"name": row[2], "selector": null, "slot": row[1], "text": said})
	return {"owner": "Melrandir", "items": items, "snapshotId": "test", "text": "Melrandir is using:\n" + "\n".join(lines)}

func melrandir_reply(quiet: bool = false) -> void:
	var lines: PackedStringArray = ["\u001b[1mMelrandir\u001b[0m is in an excellent condition.", "\u001b[1mMelrandir\u001b[0m is using:"]
	for row: Array in WORN:
		var said: String = ("<%s>" % row[0]).rpad(21) + str(row[2])
		if row[3] != null:
			said += " (%s)" % row[3]
		for flag: String in row[4]:
			said += "; " + flag
		lines.append(said)
	if quiet:
		link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, equipment_payload()]])
		await quiet_reply(AnsiText.strip("\n".join(lines)))
		return
	mud("\r\n".join(lines) + "\r\n\r\n")
	link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, equipment_payload()]])
	mud(PROMPT, true)
	link.feed([["MMapper.Log.Line", {"about": "other", "plain": "Melrandir is in an excellent condition.", "priority": 2.0, "route": "log",
		"rule": null, "seq": 2827.0, "tags": ["text"], "text": "\u001b[1mMelrandir\u001b[0m is in an excellent condition.\r\n"}]])
	await settle(3)

func orc_reply(quiet: bool = true) -> void:
	var text: String = "A big, ugly orc with yellow teeth.\nThe big orc is in an excellent condition."
	if quiet:
		await quiet_reply(text)
		return
	mud(text.replace("\n", "\r\n") + "\r\n\r\n")
	mud(PROMPT, true)
	await settle(3)

func quiet_reply(text: String) -> void:
	var request: Dictionary = app.session_controller.quiet.out
	check(str(request.get("text", "")).begins_with("examine "), "a figure's Examine sent a quiet request")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": request.get("id", ""), "text": request.get("text", ""),
		"status": "done", "reason": "", "lines": Array(text.split("\n")), "paged": false, "complete": true}]])
	await settle(3)

func quiet_command() -> String:
	var request: Dictionary = app.session_controller.quiet.out
	return str(request.get("text", ""))

func controls_of(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		stack.append_array(at.get_children())
		if at is Control:
			found.append(at)
	return found

func item_lines() -> PackedStringArray:
	var said: PackedStringArray = []
	for row: Node in popup.gear.get_children():
		if row is HBoxContainer:
			var words: PackedStringArray = []
			for part: Node in row.get_children():
				if part is Label:
					words.append((part as Label).text)
			said.append(" | ".join(words))
	return said

func click(at: Vector2) -> void:
	var point: Vector2 = root.get_final_transform() * at
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## Escape pressed and let go, as a keyboard gives it.
func press_escape() -> void:
	var down: InputEventKey = InputBindings.parse_chord("Escape").event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func verb_of(verbs: Array[Dictionary], id: StringName) -> Dictionary:
	for one: Dictionary in verbs:
		if one["id"] == id:
			return one
	return {}

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "Old East Road", {"east": {"flags": ["EXIT"], "outgoing": ["2"]}})
	add_room(map, "2", Vector3i(1, 0, 0), "A Quiet Lane", {"west": {"flags": ["EXIT"], "outgoing": ["1"]}})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	popup = app.examine_popup
	settle_reads_at_once(app.session_controller.quiet)
	app.session_controller.quiet.on_session_state({"role": "driving", "upstream": "connected", "game": "playing", "quiet": 1})
	var hud: Hud = app.hud
	check(popup != null and popup.get_parent() == hud.popup_layer and not popup.visible, "the examine card stands on the HUD's popup layer, down")
	check(not app.collector.active(), "the collector is off in a test run, so nothing else looks")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"}]])
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": MEL, "name": "Melrandir", "type": "neutral", "desc": "Melrandir the Hobbit is standing here.", "position": "standing"},
		{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "desc": "A black wolf is standing here.", "position": "standing"},
	]]])
	await settle(3)
	var own: Dictionary = {"owner": "you", "items": [{"label": "wielded", "slot": "wielded", "name": "a short sword", "count": 1, "flags": []}]}
	link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, own]])
	await settle(1)

	var console: ConsolePanel = app.console
	console.input.grab_focus()
	await settle(1)
	var examine: Dictionary = verb_of(app.thing_card.figure_verbs(MEL), &"examine")
	check(examine.get("command", "") == "examine melrandir", "the card's Examine is `examine melrandir`: %s" % [examine])
	link.sent.clear()
	check(app.thing_card.take_figure(MEL, examine) and link.sent.is_empty() and quiet_command() == "examine melrandir",
		"Examine sends a quiet `examine melrandir`")
	check(not popup.up() and popup.waiting() == 1, "nothing shows before MUME answers; the examine waits")
	await melrandir_reply(true)
	check(popup.up() and popup.visible, "MUME's reply brings the card up")
	check(popup.title.text == "Melrandir" and popup.condition_line.text == "Melrandir is in an excellent condition.",
		"name and condition line: %s / %s" % [popup.title.text, popup.condition_line.text])
	check(popup.card.find_children("*", "Label", true, false).all(func(label: Node) -> bool: return (label as Label).text != "Melrandir the Hobbit is standing here."),
		"the room's line stands on the room card only, not again on the dialog")
	var said: PackedStringArray = item_lines()
	check(said.size() == WORN.size(), "every item MMapper listed, one line each: %d" % said.size())
	check(said.size() == WORN.size() and said[0] == "wielded | an engraved warhammer" and said[2] == "worn on head | a great helm (flawless)"
		and said[20] == "worn on belt | a red ruby", "in MUME's order, with slot and condition: %s" % [said.slice(0, 3)])
	var inventory: Node = null
	for feature: Node in app.features:
		if feature.get("char_items") != null:
			inventory = feature
	var mine: Array = inventory.get("char_items").equipment if inventory != null else []
	check(mine.size() == 1 and str(mine[0]["name"]) == "a short sword", "the player's own equipment is untouched: %s" % [mine])
	# No focus: nothing in it can take it, the command line keeps it.
	var focusable: Array[String] = []
	for control: Control in controls_of(popup):
		if control.focus_mode != Control.FOCUS_NONE:
			focusable.append(str(control.name))
	check(focusable.is_empty(), "nothing in the card can take the focus: %s" % [focusable])
	check(app.get_viewport().gui_get_focus_owner() == console.input, "the command line keeps the focus: %s" % [app.get_viewport().gui_get_focus_owner()])
	var blocking: Array[String] = []
	for control: Control in controls_of(popup):
		if control.mouse_filter == Control.MOUSE_FILTER_STOP and control != popup.card and control != popup.close_button and not control is Button and not control is HSeparator:
			blocking.append(str(control.name))
	check(popup.mouse_filter == Control.MOUSE_FILTER_IGNORE and blocking.is_empty(),
		"only its ground and its close button take clicks; the rest of the screen is the world's: %s" % [blocking])
	var card_rect: Rect2 = popup.card.get_global_rect()
	check(hud.full_dialog_region().grow(2.0).encloses(card_rect), "the dialog stands in the full dialog region: %s in %s" % [card_rect, hud.full_dialog_region()])
	# FIX.236: considerably bigger -- every one of the 21 rows shows without scrolling when the region is tall enough.
	var gear_tall: float = popup.gear.get_combined_minimum_size().y
	var room_for_gear: float = hud.full_dialog_region().size.y - (card_rect.size.y - popup.scroll.size.y)
	check(popup.scroll.size.y >= gear_tall - 1.0 or popup.scroll.size.y >= room_for_gear - 2.0 * ExaminePopup.MARGIN - 1.0,
		"the equipment list is as tall as its rows, or as the region allows: %.0f of %.0f (region %s)" % [popup.scroll.size.y, gear_tall, hud.full_dialog_region()])
	check(popup.scroll.size.y >= 10.0 * 14.0, "far more than two or three rows show: %.0f px" % popup.scroll.size.y)
	# FEAT.58: it stays at a click outside (it was opened on purpose); only its close button, Escape or leaving the room close it.
	link.sent.clear()
	await click(Vector2(hud.free_rect.end.x - 30.0, minf(hud.free_rect.end.y, hud.status_corner.top()) - 30.0))
	check(popup.up(), "a click outside does not put it away")
	var region: Rect2 = hud.full_dialog_region()
	check(not popup.card.get_global_rect().intersects(hud.frame.get_global_rect()) and popup.card.get_global_rect().position.x >= region.position.x - 1.0,
		"it stands in the window area, never over the player's frame (ADR 0235): %s / %s" % [popup.card.get_global_rect(), hud.frame.get_global_rect()])
	var rows: Array[Control] = []
	for row: Node in popup.gear.get_children():
		if row is ExaminePopup.TipRow:
			rows.append(row)
	var tip: Object = (rows[0] as ExaminePopup.TipRow)._make_custom_tooltip("") if not rows.is_empty() else null
	check(rows.size() == WORN.size() and tip is PanelContainer and not (rows[0] as Control).tooltip_text.is_empty(),
		"every equipment row has the inventory's item hover card: %d rows, %s" % [rows.size(), tip])
	# FIX.234: the same card as the inventory's, with what players wrote down of the item (the warhammer: OB 20).
	var tip_words: PackedStringArray = PackedStringArray()
	if tip is Node:
		for label: Node in (tip as Node).find_children("*", "Label", true, false):
			tip_words.append((label as Label).text)
	check(" ".join(tip_words).contains("OB") and " ".join(tip_words).contains("20"), "the equipment row's card shows the item's stats: %s" % [tip_words])
	if tip is Node:
		(tip as Node).free()
	var names: PackedStringArray = PackedStringArray()
	for button: Node in popup.actions.get_children():
		if button is Button:
			names.append((button as Button).text)
	check("Ask" in names or "Tell" in names, "the action column carries the figure's verbs: %s" % [names])
	check(not "Examine" in names and "Say" in names, "without Examine itself: %s" % [names])
	var health_bar: float = popup.health.value
	check(popup.health.visible and is_equal_approx(health_bar, 1.0), "an excellent condition fills the health bar: %s" % health_bar)
	check(ExaminePopup.condition_fraction("X has some big nasty wounds and scratches.") == 0.45 and ExaminePopup.condition_fraction("nothing") < 0.0,
		"the condition words map to a fraction")

	# FEAT.58 decision 8: the list is the default; the Doll button shows the figure as the view-only doll, and back.
	check(not popup.as_doll and popup.doll_button.visible and popup.doll_button.text == "Doll" and popup.gear_title.text == "Melrandir is using:",
		"the list is the default, with a Doll button over it: %s / %s" % [popup.doll_button.text, popup.gear_title.text])
	popup.doll_button.pressed.emit()
	await settle(2)
	var doll: EquipmentDoll = popup.doll
	check(popup.as_doll and doll != null and doll.visible and doll.view_only and popup.doll_button.text == "List",
		"the button shows the doll, view only, and now reads List")
	var on_doll: Dictionary = {}
	for key: String in doll.arrangement.get("cells", {}):
		on_doll[int(doll.arrangement["cells"][key])] = true
	var others: Array = doll.arrangement.get("other", [])
	check(on_doll.size() + others.size() == WORN.size() and item_lines().size() == others.size(),
		"every item is on the doll or still listed under it: %d on it, %d listed" % [on_doll.size(), item_lines().size()])
	check(str(doll.cell("head").item.get("name", "")) == "a great helm" and str(doll.hand("right").item.get("name", "")) == "an engraved warhammer",
		"the items stand in their slots: %s / %s" % [doll.cell("head").item.get("name"), doll.hand("right").item.get("name")])
	var doll_tip: Object = doll.hand("right")._make_custom_tooltip("")
	var doll_words: PackedStringArray = PackedStringArray()
	if doll_tip is Node:
		for label: Node in (doll_tip as Node).find_children("*", "Label", true, false):
			doll_words.append((label as Label).text)
		(doll_tip as Node).free()
	check(" ".join(doll_words).contains("OB") and " ".join(doll_words).contains("20"), "a doll slot has the same item card, with stats: %s" % [doll_words])
	check(doll.hand("right")._get_drag_data(Vector2.ZERO) == null and not doll.can_drop(doll.cell("head"), {"kind": "mume_item"}),
		"nothing is dragged out of the doll or dropped on it")
	var doll_focus: Array[String] = []
	for control: Control in controls_of(popup):
		if control.focus_mode != Control.FOCUS_NONE:
			doll_focus.append(str(control.name))
	check(doll_focus.is_empty(), "nothing on the doll takes the focus: %s" % [doll_focus])
	check(hud.full_dialog_region().grow(2.0).encloses(popup.card.get_global_rect()) and doll.size.y >= 240.0,
		"the dialog with the doll stays in the region: %s, doll %s" % [popup.card.get_global_rect(), doll.size])
	popup.doll_button.pressed.emit()
	await settle(1)
	check(not popup.as_doll and not doll.visible and item_lines().size() == WORN.size() and popup.doll_button.text == "Doll",
		"pressed again, the list is back: %d rows" % item_lines().size())
	popup.doll_button.pressed.emit()
	await settle(1)

	# Typed: `exa melrandir` on the command line.
	link.sent.clear()
	app.session_controller.run_line("exa melrandir")
	check(link.sent == ["exa melrandir"], "a typed examine goes to MUME as typed: %s" % [link.sent])
	await melrandir_reply()
	check(popup.up() and popup.title.text == "Melrandir" and item_lines().size() < WORN.size() and popup.as_doll,
		"a typed `exa melrandir` brings the card up too; the same figure again keeps the doll")
	popup.close_button.pressed.emit()
	check(not popup.up(), "its close button puts it away")

	# A creature, by its card: description, condition, no gear.
	app.thing_card.take_figure(ORC, verb_of(app.thing_card.figure_verbs(ORC), &"examine"))
	await orc_reply()
	check(not popup.as_doll and not popup.doll.visible and not popup.gear_head.visible, "another figure opens on the list again; no gear, no Doll button")
	check(popup.up() and popup.title.text == "A big orc" and popup.condition_line.text == "The big orc is in an excellent condition." and popup.description_line.text == "A big, ugly orc with yellow teeth."
		and item_lines().is_empty(), "a creature's card: its name, its condition line, no gear: %s / %s" % [popup.title.text, popup.condition_line.text])
	# No timer: it stays however long the pointer is away.
	popup.step(1000.0)
	check(popup.up(), "it does not go by itself")
	popup.close()

	# FEAT.58: the right-click path sends one examine, opens the dialog at once, shows a peek, and a button does its verb.
	link.sent.clear()
	var at: Vector2 = app.get_viewport().get_camera_3d().unproject_position(app.occupants.view_of(ORC).global_position + Vector3(0.0, 1.0, 0.0))
	app.room_context.clear()
	app.input_controller.select_figure(ORC)
	check(link.sent.is_empty() and quiet_command().begins_with("examine "), "selecting the figure sends a quiet Examine")
	check(popup.up() and popup.title.text == "A big orc" and not app.room_context.visible and app.room_context.item_count == 0,
		"and opens the dialog at once, with no room menu: %s" % popup.title.text)
	popup.close()
	await orc_reply()
	check(not popup.up() and popup.waiting() == 0, "a late Examine cannot reopen the closed card")
	app.input_controller.select_figure(ORC)
	await orc_reply()
	check(popup.up() and popup.condition_line.text == "The big orc is in an excellent condition.", "the reply fills it")
	link.feed([[Protocol.MMAPPER_CHAR_INVENTORY, {"peek": true, "owner": "orc", "items": [{"name": "a rusty key", "count": 1, "flags": []}]}]])
	await settle(1)
	check(popup.peek_box.get_child_count() == 2, "a peek package shows its lines under the equipment: %d" % popup.peek_box.get_child_count())
	var ask: Button = popup.actions.get_node_or_null("ask") as Button
	link.sent.clear()
	check(ask != null, "Ask is among the buttons")
	var say: Button = popup.actions.get_node_or_null("say") as Button
	check(say != null and not say.disabled, "Say is a button")
	check(popup.actions.get_node_or_null("mark_friend") == null, "no friend mark is offered")
	check(popup.condition_line.get_parent() == popup.column and popup.stats_box.get_parent() == popup.info
		and popup.stats_box.get_index() < popup.description_line.get_index(),
		"the condition on the left, the facts then the prose in the info bar")
	popup.stack(true)
	check(popup.stacked and popup.info.get_parent() == popup.column and popup.actions.get_parent() == popup.info
		and popup.info.get_index() == popup.health.get_index() + 1,
		"narrow, the info bar with the actions stands right under the condition lines (FIX.776 E1)")
	popup.stack(false)
	check(not popup.stacked and popup.actions.get_parent() == popup.info and popup.info.get_parent() == popup.body
		and popup.info.size_flags_horizontal == Control.SIZE_EXPAND_FILL and popup.info.get_index() > popup.column.get_index(),
		"and beside it again where there is room, the info bar taking the width the card gains")
	# FEAT.58 step 2, Consider: a button only, never sent by itself; MUME's verdict stands under the health.
	var order: PackedStringArray = []
	for child: Node in popup.actions.get_children():
		order.append(str(child.name))
	check(order.find("consider") >= 0 and order.find("consider") < order.find("ask") and order.find("ask") < order.find("give")
		and order.find("give") < order.find("say"), "the column: Consider, Ask, Give, then Say: %s" % [order])
	check(not link.sent.any(func(command: String) -> bool: return command.begins_with("consider")) and not popup.consider_line.visible,
		"no consider was sent by itself, and none is shown")
	var consider: Button = popup.actions.get_node_or_null("consider") as Button
	check(consider != null and not consider.disabled, "Consider is a button")
	link.sent.clear()
	consider.pressed.emit()
	check(link.sent.size() == 1 and link.sent[0].begins_with("consider "), "its press sends consider <figure>: %s" % [link.sent])
	check(popup.consider_line.visible and popup.consider_line.text == "Consider: …", "and waits for the verdict")
	link.feed([[Protocol.MMAPPER_CHAR_CONSIDER, {"verdict": "even", "grade": 4.0, "text": "The perfect match!", "target": "orc"}]])
	check(popup.consider_line.text == "Consider: The perfect match!", "MMapper.Char.Consider's verdict stands under the health: %s" % popup.consider_line.text)
	# Every command sent is one more prompt to come (ExamineCapture): MUME's prompts answer the three considers below.
	mud(PROMPT, true)
	link.feed([[Protocol.MMAPPER_CHAR_CONSIDER, {"verdict": "easy", "grade": 2.0, "text": "Easy.", "target": "orc"}]])
	check(popup.consider_line.text == "Consider: The perfect match!", "a verdict nobody asked for is not shown")
	# ARCH.8 slice 4: MMapper.Char.Consider is the only source; the terminal text is not read for the verdict.
	consider.pressed.emit()
	mud("You would need some luck!\r\n")
	mud(PROMPT, true)
	await settle(1)
	check(popup.consider_line.text == "Consider: …", "the verdict line in the text is not read: %s" % popup.consider_line.text)
	link.feed([ProtocolFrames.char_consider("some-luck", 5, "You would need some luck!", {"target": "orc"})])
	check(popup.consider_line.text == "Consider: You would need some luck!", "the package brings the verdict: %s" % popup.consider_line.text)
	consider.pressed.emit()
	mud("It is a longsword (used, new).\r\n")
	mud(PROMPT, true)
	await settle(1)
	check(popup.consider_line.text == "Consider: …", "an object's text is no verdict")
	var asked: CommandPress = popup.considering
	asked.lines[0].state = CommandLine.REFUSED
	asked.lines[0].answer = ["They aren't here."]
	asked.changed.emit()
	check(popup.consider_line.text == "Consider: They aren't here.", "a refused Consider ends with MUME's words: %s" % popup.consider_line.text)
	consider.pressed.emit()
	asked = popup.considering
	asked.lines[0].state = CommandLine.UNCLEAR
	asked.changed.emit()
	check(popup.consider_line.text.contains("No clear answer"), "and one without a clear answer says so: %s" % popup.consider_line.text)
	consider.pressed.emit()
	asked = popup.considering
	asked.lines[0].state = CommandLine.DONE
	asked.lines[0].ground = CommandLine.BY_ORDER
	asked.changed.emit()
	link.feed([ProtocolFrames.char_consider("some-luck", 5, "You would need some luck!", {"target": "orc"})])
	check(popup.consider_line.text == "Consider: You would need some luck!", "a verdict just after its command's end is shown: %s" % popup.consider_line.text)
	consider.pressed.emit()
	asked = popup.considering
	asked.lines[0].state = CommandLine.DONE
	asked.lines[0].ground = CommandLine.BY_ORDER
	asked.changed.emit()
	link.feed([ProtocolFrames.char_consider("easy", 1, "A troll is easy.", {"target": "troll"})])
	check(not popup.consider_line.text.contains("troll"), "a typed consider of another figure is not shown here: %s" % popup.consider_line.text)
	consider.pressed.emit()
	mud(PROMPT, true)
	mud(PROMPT, true)
	mud(PROMPT, true)
	popup.close()
	check(popup.consider_line.text == "Consider: …" and not popup.up(), "(closed while waiting)")

	# Known stats from the mob database on the left (the hover card's lines), none for a player.
	var stats_path: String = "user://examine_popup_smoke_mobs_%d.json" % OS.get_process_id()
	var stats_file := FileAccess.open(stats_path, FileAccess.WRITE)
	stats_file.store_string(JSON.stringify({"about": "test", "schema": 2, "mobs": {"black wolf": {"names": ["A black wolf"],
		"sources": {"wiki": [{"kind": "animal", "level": "6", "ob": "GO", "alignment": "Neutral"}]}},
		"pony": {"names": ["A pony"], "race": "horse", "mount": true, "sources": {"sides": {"race": "name", "mount": "hand"}}}}}))
	stats_file.close()
	var mobs := MobDatabase.new()
	mobs.persist = false
	check(mobs.load_file(stats_path), "the test's own mob database is read")
	app.add_child(mobs)
	var shipped_db: MobDatabase = app.occupants.database
	app.occupants.database = mobs
	app.thing_card.examine_dialog(WOLF)
	await quiet_reply("A black wolf with a grey muzzle.\nThe black wolf is in an excellent condition.")
	check(popup.up() and popup.title.text == "A black wolf" and popup.stats_box.visible, "a known creature shows its stats in the info bar")
	var stat_words: PackedStringArray = []
	for label: Node in popup.stats_box.find_children("*", "Label", true, false):
		stat_words.append((label as Label).text)
	check("Level" in stat_words and "6" in stat_words and "Animal" in stat_words and "Neutral" in stat_words and "GO" not in stat_words
		and "good" in stat_words and popup.stats_box.get_node_or_null("Ratings/TileOB") != null,
		"its level, kind, alignment and OB from the database, as a table and tiles: %s" % [stat_words])
	var fact_grid: GridContainer = popup.stats_box.get_node_or_null("FactRows") as GridContainer
	check(fact_grid != null and fact_grid.get_child_count() >= 6, "the stats table has key/value pairs")
	if fact_grid != null:
		var fact_cells: Array[Node] = fact_grid.get_children()
		for index: int in range(fact_cells.size()):
			var cell := fact_cells[index] as Label
			if index % 2 == 0:
				check(cell.autowrap_mode == TextServer.AUTOWRAP_OFF and cell.get_line_count() == 1 and cell.size.x >= 24.0,
					"fact key '%s' stays horizontal on one line: wrap=%d lines=%d size=%s" % [cell.text, cell.autowrap_mode, cell.get_line_count(), cell.size])
			else:
				check(cell.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and cell.size.x >= 180.0 and cell.custom_minimum_size.x >= 180.0,
					"fact value '%s' wraps across a wide column: wrap=%d min_x=%.0f size=%s" % [cell.text, cell.autowrap_mode, cell.custom_minimum_size.x, cell.size])
	var wolf: Dictionary = app.room_chars.occupants[WOLF]
	wolf["weapon"] = "a club"
	popup.fill_stats()
	check(holds_said(popup), "with no equipment listed, what it holds is a fact of the table")
	popup.shown["items"] = [{"name": "a club", "label": "wielded"}]
	popup.fill_stats()
	check(not holds_said(popup), "with its equipment listed, the weapon is not said again")
	wolf.erase("weapon")
	popup.shown["items"] = []
	popup.fill_stats()
	var wolf_buttons: PackedStringArray = []
	for child: Node in popup.actions.get_children():
		wolf_buttons.append(str(child.name))
	check(not "lead" in wolf_buttons and not "ride" in wolf_buttons and not mobs.is_mount("black wolf"), "a wolf is no mount: %s" % [wolf_buttons])
	link.feed([[Protocol.ROOM_CHARS_ADD, {"id": PONY, "name": "a pony", "type": "npc", "desc": "A domesticated pony, beast of burden to many, stands here.", "position": "standing"}]])
	await settle(2)
	check(mobs.is_mount("pony") and verb_of(app.thing_card.figure_verbs(PONY), &"lead").get("command", "") == "lead pony"
		and verb_of(app.thing_card.figure_verbs(PONY), &"ride").get("command", "") == "ride pony", "a mount's verbs: lead pony, ride pony")
	app.thing_card.examine_dialog(PONY)
	await quiet_reply("A domesticated pony.\nThe pony is in an excellent condition.")
	var pony_buttons: PackedStringArray = []
	for child: Node in popup.actions.get_children():
		pony_buttons.append(str(child.name))
	check(pony_buttons.find("lead") == 0 and pony_buttons.find("ride") == 1 and pony_buttons.find("consider") == 2,
		"the pony's column starts with Lead and Ride, before Consider: %s" % [pony_buttons])
	link.sent.clear()
	(popup.actions.get_node("ride") as Button).pressed.emit()
	check(link.sent == ["ride pony"], "Ride sends `ride pony`: %s" % [link.sent])
	check(verb_of(app.thing_card.figure_verbs(PONY), &"abandon").is_empty(), "a mount that does not follow has no Abandon")
	link.feed([[Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [{"name": "a pony", "label": "", "kind": "mount", "here": true, "state": "following", "since": 1000}]}]])
	await settle(2)
	var led: Dictionary = verb_of(app.thing_card.figure_verbs(PONY), &"abandon")
	check(app.thing_card.is_led_mount(PONY) and led.get("command", "") == "abandon" and led.get("action", &"") == &"abandon" and bool(led.get("enabled", false)),
		"the mount the player leads has Abandon, which sends `abandon`: %s" % [led])
	link.feed([[Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [{"name": "a pony", "label": "", "kind": "charmie", "here": true, "state": "following", "since": 1000}]}]])
	await settle(2)
	check(verb_of(app.thing_card.figure_verbs(PONY), &"abandon").is_empty(), "a follower that is no mount has no Abandon")
	mud(PROMPT, true)
	var keeper_first: Array[Dictionary] = SubjectVerbs.keeper(["shopkeeper"] as Array[String])
	keeper_first.append_array(SubjectVerbs.mount("pony"))
	var ordered: Array[Dictionary] = SubjectVerbs.figure({"name": "a pony"}, "pony", [], true, keeper_first)
	check(ordered[0]["id"] == &"trade" and ordered[1]["id"] == &"lead" and ordered[2]["id"] == &"ride", "after a keeper's verbs: %s" % [ordered.map(func(v: Dictionary) -> String: return str(v["id"]))])
	check(not bool(SubjectVerbs.mount("pony", false)[0]["enabled"]) and not bool(SubjectVerbs.mount("")[1]["enabled"]),
		"off while observing, or with no sure word")
	link.feed([[Protocol.ROOM_CHARS_REMOVE, PONY]])
	await settle(1)
	app.thing_card.examine_dialog(MEL)
	await melrandir_reply(true)
	check(popup.up() and not popup.stats_box.visible, "a player has no stats block")
	app.occupants.database = shipped_db
	mobs.queue_free()
	DirAccess.remove_absolute(stats_path)
	popup.close()

	# Give: the button opens the inventory window in give mode, pressed again leaves it.
	var inventory_feature: Node = popup.inventory_feature()
	check(inventory_feature != null, "the dialog finds the inventory feature")
	app.thing_card.examine_dialog(ORC)
	await orc_reply()
	var give: Button = popup.actions.get_node_or_null("give") as Button
	check(give != null and not give.disabled, "Give is a button")
	give.pressed.emit()
	check(inventory_feature.give_active() == ORC and inventory_feature.window.title.text == "Give to A big orc" and inventory_feature.window.visible,
		"Give opens the inventory in give mode, titled with the name: %s" % inventory_feature.window.title.text)
	give.pressed.emit()
	check(inventory_feature.give_active() == -1, "pressed again, it leaves give mode")
	inventory_feature.close()
	popup.close()
	mud(PROMPT, true)
	check(quiet_command() == "inventory", "opening the inventory reads it quietly: %s" % quiet_command())
	link.feed([[Protocol.MMAPPER_CHAR_INVENTORY, {"owner": "you", "peek": false, "complete": true, "items": []}],
		[Protocol.MMAPPER_INPUT_REPLY, {"id": app.session_controller.quiet.out.get("id", ""), "text": "inventory", "status": "done",
			"reason": "", "lines": [], "paged": false, "complete": true}]])
	await settle(3)

	# FEAT.58 step 2, the mouse buttons as bindings: a right click on a figure runs its binding, the details dialog.
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	var orc_at: Vector2 = app.get_viewport().get_camera_3d().unproject_position(app.occupants.view_of(ORC).global_position + Vector3(0.0, 1.0, 0.0))
	var mel_at: Vector2 = app.get_viewport().get_camera_3d().unproject_position(app.occupants.view_of(MEL).global_position + Vector3(0.0, 1.0, 0.0))
	link.sent.clear()
	check(left_click(mel_at) and popup.up() and popup.title.text == "Melrandir" and link.sent.is_empty()
		and quiet_command() == "examine melrandir", "a left click on a player opens the dialog and sends a quiet Examine")
	await melrandir_reply(true)
	popup.close()
	check(left_click(orc_at) and popup.title.text == "A big orc", "and on a mob")
	await orc_reply()
	popup.close()
	# FIX.239: the same mouse on a figure in every view and on its row of the room info panel. Room view (the camera
	# preset): the figure is large on screen, and a left click anywhere on its body opens the dialog.
	app.camera_controller.focus_room()
	app.rig.follow_enabled = false
	app.rig.camera.size = 5.0 * app.camera_controller.view_scale()
	app.rig.update_camera()
	await settle(4)
	var room_camera: Camera3D = app.get_viewport().get_camera_3d()
	var orc_view: Node3D = app.occupants.view_of(ORC)
	var orc_foot: Vector2 = room_camera.unproject_position(orc_view.global_position)
	var orc_head: Vector2 = room_camera.unproject_position(orc_view.global_position + Vector3.UP * FigurePick.drawn_height(orc_view) * orc_view.global_transform.basis.get_scale().y)
	var tall_px: float = orc_foot.distance_to(orc_head)
	check(tall_px > 150.0, "the orc stands large on screen in Room view: %.0f px tall" % tall_px)
	# Across the body from its middle line, between the heights the old pick measured from: more than 42 px from each.
	var across: Vector2 = (orc_head - orc_foot).orthogonal().normalized()
	var on_body: Array[Vector2] = [orc_foot.lerp(orc_head, 0.72) + across * tall_px * 0.12, orc_foot.lerp(orc_head, 0.92),
		orc_foot.lerp(orc_head, 0.4) - across * tall_px * 0.12]
	for spot: Vector2 in on_body:
		popup.close()
		link.sent.clear()
		check(app.occupants.figure_at(spot, room_camera) == ORC and left_click(spot) and popup.up() and popup.title.text == "A big orc",
			"Room view: a left click on the orc's body at %s (%.0f px tall) opens its dialog: %s" % [spot - orc_foot, tall_px, link.sent])
		await orc_reply()
	popup.close()
	# The room info panel's figure rows: each button does what it does on the figure in the world.
	var row_press := InputEventMouseButton.new()
	row_press.button_index = MOUSE_BUTTON_RIGHT
	row_press.pressed = true
	link.sent.clear()
	var was_target: int = app.combat.targets.selected
	hud.info.people_list.row_pressed.emit(InfoBar.PERSON, ORC, row_press)
	check(app.combat.targets.selected == ORC and not popup.up() and link.sent.is_empty(),
		"a right click on the orc's row makes it the target and sends nothing, as in the world: %s" % [link.sent])
	app.combat.targets.select(was_target)
	var row_left := InputEventMouseButton.new()
	row_left.button_index = MOUSE_BUTTON_LEFT
	row_left.pressed = true
	hud.info.people_list.row_pressed.emit(InfoBar.PERSON, ORC, row_left)
	check(app.combat.targets.shown == ORC and app.combat.targets.selected == was_target and popup.up() and popup.title.text == "A big orc"
		and quiet_command().begins_with("examine "), "a left click on a row selects and examines the figure, as Left on mob in the world")
	await orc_reply()
	popup.close()
	app.commands.run("#bind Middle on mob=#examine $mob")
	var row_middle := InputEventMouseButton.new()
	row_middle.button_index = MOUSE_BUTTON_MIDDLE
	row_middle.pressed = true
	hud.info.people_list.row_pressed.emit(InfoBar.PERSON, ORC, row_middle)
	check(popup.up() and popup.title.text == "A big orc", "a player's own Middle on mob works on the row too")
	await orc_reply()
	popup.close()
	app.commands.run("#unbind Middle on mob")
	# Still in Room view: the orc's place on screen there for the rest.
	orc_at = room_camera.unproject_position(orc_view.global_position + Vector3(0.0, 1.0, 0.0))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = orc_at
	check(not app.commands.mouse(press), "the shipped Right waits for the button to go up, so holding it still orbits the camera")
	app.commands.run("#bind Left on mob=#examine $mob")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	left.position = orc_at
	check(app.commands.mouse(left) and popup.up() and popup.title.text == "A big orc", "Left on mob rebound to #examine: a left click opens the dialog")
	await orc_reply()
	popup.close()
	app.commands.run("#unbind Left on mob")
	app.commands.run("#bind Right on mob=#send rebound")
	link.sent.clear()
	check(app.commands.mouse(press) and link.sent == ["rebound"] and not popup.up(), "Right on mob rebound runs its own Command at the press: %s" % [link.sent])
	mud(PROMPT, true)
	app.commands.run("#unbind Right on mob")
	app.commands.run("#examine orc")
	check(popup.up() and popup.title.text == "A big orc", "#examine WORD opens a figure's dialog without a click")
	await orc_reply()
	popup.close()

	for left_over: String in DirAccess.get_files_at(ROOT):
		DirAccess.remove_absolute(ROOT.path_join(left_over))
	DirAccess.remove_absolute(ROOT)

	# Not for what the client sends itself: the collector's look goes out by send_to_mume() (Collector.ask()), and a
	# quiet read is typed without its echo.
	app.session_controller.sink.send("examine melrandir")
	await melrandir_reply()
	check(not popup.up() and popup.waiting() == 0, "the collector's look (the capture of descriptions) brings up nothing")
	app.session_controller.sink.send("examine 2.orc", false)
	await orc_reply(false)
	check(not popup.up(), "an unprompted look brings up nothing")
	# Nor a look that found nothing.
	app.session_controller.run_line("exa gandalf")
	check(popup.waiting() == 0, "a typed examine of no figure here is not the card's")
	mud("You do not see that here.\r\n")
	mud(PROMPT, true)
	await settle(2)
	check(not popup.up(), "\"You do not see that here.\" brings up nothing")

	# Escape is Close dialog's, top-most first (FIX.233, the user 2026-10-16: "escape first closes the last open
	# dialog, then the previous open dialog. If you examine the mob ... two dialogs open"): the figure's card, then
	# Examine on it, then the reply's examine card; the first Escape takes the examine card only, the next the figure's.
	check(app.thing_card.open(ThingCard.FIGURE, MEL), "the figure's card is up")
	app.thing_card.press(app.thing_card.verbs.find(verb_of(app.thing_card.verbs, &"examine")))
	await melrandir_reply(true)
	check(popup.up() and app.thing_card.up() and DialogStack.top(app.get_tree()) == popup,
		"two dialogs: the figure's card and, over it, the examine card: %s" % [DialogStack.top(app.get_tree())])
	await press_escape()
	check(not popup.up() and app.thing_card.up(), "the first Escape closes the examine card only")
	await press_escape()
	check(not app.thing_card.up() and DialogStack.top(app.get_tree()) == null, "the next closes the figure's card")
	# The examine card already up when the figure's card opens, then a new examine replacing it: on top again.
	app.session_controller.run_line("exa melrandir")
	await melrandir_reply()
	app.thing_card.open(ThingCard.FIGURE, ORC)
	check(DialogStack.top(app.get_tree()) == app.thing_card, "the card opened after the examine card is on top")
	app.thing_card.take_figure(ORC, verb_of(app.thing_card.figure_verbs(ORC), &"examine"))
	await orc_reply()
	check(DialogStack.top(app.get_tree()) == popup and popup.title.text == "A big orc", "a new examine in the card still up puts it on top")
	await press_escape()
	check(not popup.up() and app.thing_card.up(), "Escape closes it first")
	await press_escape()
	check(not app.thing_card.up(), "then the figure's card")
	# Another pair: the room details window, then the Gag editor over it.
	var details: RoomDetailsWindow = hud.info.details
	details.open_beside(hud.info.get_global_rect())
	await settle(1)
	var gags: LineFateDialog = app.session_controller.fate_dialog
	gags.open_for("A big orc is standing here.")
	await settle(1)
	check(details.is_visible_in_tree() and gags.visible and DialogStack.top(app.get_tree()) == gags, "the details window and, over it, the Edit Line Fate dialog")
	await press_escape()
	check(not gags.visible and details.is_visible_in_tree(), "Escape closes the Edit Line Fate dialog only")
	await press_escape()
	check(not details.visible, "the next the details window")

	popup.close()
	app.thing_card.close()
	app.input_controller.select_figure(ORC)
	await settle(2)
	check(popup.up() and not app.thing_card.up(), "selecting a mob opens only its details dialog, not both cards at once")
	await orc_reply()
	popup.close()

	app.session_controller.run_line("examine melrandir")
	await melrandir_reply()
	check(popup.up(), "up again")
	app.navigator.confirm_room("2", true)
	await settle(3)
	check(not popup.up(), "it goes when the body changes room")
	end_test(1 if failed else 0)

static func holds_said(popup: ExaminePopup) -> bool:
	return popup.stats_box.find_children("*", "Label", true, false).any(func(label: Node) -> bool: return (label as Label).text == "Holds a club")
