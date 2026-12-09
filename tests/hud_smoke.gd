# tier: map
extends "res://tests/test_support.gd"

# What is drawn over the world, and where (HUD v1, docs/specs/hud-v1.md §2): the room panel in the top
# left with the player's frame beside it and the group across the top to the minimap in the top right
# above everything; the transcript and command line in the bottom left, standing on the bottom inset,
# dragged taller by its top border and opened up as far as the room's first lines; the bottom bars in
# the middle and the figures in the lower right over the system buttons and the modes, nothing overlapping; the menu that comes down from the
# top edge. Also that the room panel says what kind
# of place the room is, hides its description until asked and writes doors as MUME players know
# them, that the frame's bars and experience line read MUME's own reports, that the
# transcript sorts speech and blows into their tabs, and that the view is framed in the part of
# the window the panels leave free. And the large map: M opens the minimap up over the world,
# with larger squares, and M or Escape puts it back; a left drag on the minimap
# pans it without moving the camera, a right click on a room opens the room menu for it, and the
# wheel zooms it.
#
#   ./run.sh --headless --script tests/hud_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

static func near(value: float, wanted: float, tolerance: float = 0.02) -> bool:
	return absf(value - wanted) <= tolerance

func pointer(canvas_point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * canvas_point
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle(2)

## A left press and release at a point given in canvas coordinates.
func click(canvas_point: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.position = root.get_final_transform() * canvas_point
	down.global_position = down.position
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## A left drag from one point to another, in canvas coordinates, in a few steps.
func drag(from: Vector2, to: Vector2) -> void:
	var transform: Transform2D = root.get_final_transform()
	var down := InputEventMouseButton.new()
	down.position = transform * from
	down.global_position = down.position
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	for step: int in range(1, 5):
		var motion := InputEventMouseMotion.new()
		motion.position = transform * from.lerp(to, step / 4.0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
		await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.position = transform * to
	up.global_position = up.position
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## A key pressed and let go; with `ctrl`, inside Ctrl's own press and release, as a keyboard sends it (a `#cycle` on a
## Ctrl chord commits on Ctrl's release, FEAT.478).
func key(code: Key, ctrl: bool = false) -> void:
	var modifier := InputEventKey.new()
	modifier.keycode = KEY_CTRL
	modifier.physical_keycode = KEY_CTRL
	modifier.ctrl_pressed = true
	modifier.pressed = true
	if ctrl:
		Input.parse_input_event(modifier)
		await settle(1)
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.ctrl_pressed = ctrl
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)
	if ctrl:
		var let_go: InputEventKey = modifier.duplicate()
		let_go.pressed = false
		let_go.ctrl_pressed = false
		Input.parse_input_event(let_go)
		await settle(1)

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	# The explorer's own link was never added to the tree; it is replaced before it is.
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "the map loads")
		end_test(1)
		return
	app.navigator.confirm_room("1", true)
	await settle(5)
	var hud: Hud = app.hud
	var screen: Vector2 = root.get_visible_rect().size

	settings_checks(hud)
	layout_checks(hud, screen)
	await dock_checks(hud, screen)
	await room_panel_checks(hud)
	await room_id_checks(hud)
	await menu_checks(hud)
	vitals_checks(hud, link)
	await transcript_checks(hud, screen)
	minimap_checks(hud)
	await minimap_pointer_checks(hud)
	await large_map_checks(hud, screen, link)
	await framing_checks(hud, screen)
	examine_checks(link)
	await offline_checks(hud, screen, link)

	if failed:
		end_test(1)
		return
	print("PASS: the heads-up display's layout, room panel, edge menu, player's frame, experience, transcript tabs, minimap, framing and the transcript hidden offline")
	end_test(0)

func settings_checks(hud: Hud) -> void:
	var original: Dictionary = app.settings.saved()
	hud.room_width_share = 0.35
	hud.log_width_share = 0.33
	hud.room_height_share = 0.29
	hud.dock_share = 0.31
	var saved: Dictionary = app.settings.saved()
	hud.room_width_share = 0
	hud.log_width_share = 0
	hud.room_height_share = Hud.ROOM_HEIGHT
	hud.dock_share = Hud.DOCK_HEIGHT
	app.settings.restore_one(&"hud", saved)
	check(is_equal_approx(hud.room_width_share, 0.35) and is_equal_approx(hud.log_width_share, 0.33)
		and is_equal_approx(hud.room_height_share, 0.29) and is_equal_approx(hud.dock_share, 0.31),
		"both windows' independent dimensions survive a settings save and restore")
	app.settings.restore_one(&"hud", {})
	check(hud.room_width_share == 0 and hud.log_width_share == 0 and hud.room_height_share == Hud.ROOM_HEIGHT,
		"older settings use the balanced defaults for new dimensions")
	app.settings.restore_one(&"hud", original)
	hud.layout()

func layout_checks(hud: Hud, screen: Vector2) -> void:
	for feature: Node in app.features:
		if feature is LiveCapture:
			check((feature as LiveCapture).mark.get_parent() == hud.top_status,
				"live capture button is attached beside MMapper status in the shared top row")
	var console: ConsolePanel = app.console
	var log_width: float = clampf(screen.x * Hud.LOG_SHARE, Hud.LOG_MIN, Hud.LOG_MAX)
	check(near(console.position.x, Hud.INSET, 0.5) and near(console.size.x, log_width, 0.5),
		"the transcript stands in the bottom left, %d%% of the width within its bounds: %s of %s" % [roundi(Hud.LOG_SHARE * 100.0), console.get_rect(), screen])
	check(near(console.get_rect().end.y, screen.y, 0.5) and near(console.get_rect().end.y, hud.dock_bottom(), 0.5),
		"on the bottom edge, with nothing under it: %f" % console.get_rect().end.y)
	check(near(console.size.y / screen.y, Hud.DOCK_HEIGHT, 0.01), "and takes 27%% of the height to begin with: %f" % (console.size.y / screen.y))
	var room_width: float = hud.room_card_width()
	check(hud.info.visible and hud.info.position == Vector2(Hud.INSET, hud.frame.get_rect().end.y + Hud.EDGE_PAD) and near(hud.info.size.x, room_width, 0.5),
		"the room panel stands below the avatar, as wide as the 80 characters of prose it fits (FEAT.27): %s" % hud.info.get_rect())
	# HUD v1 §4 Autoresize: as tall as it holds, growing downward, short of the transcript's top.
	check(hud.info.size.y >= hud.info.get_combined_minimum_size().y - 0.5 and hud.info.get_rect().end.y <= console.position.y + 0.5,
		"as tall as it holds, short of the transcript's top: %s over %f" % [hud.info.get_rect(), console.position.y])
	var frame: UnitFrame = hud.frame
	check(frame.visible and frame.position == Vector2(hud.frame_left(), Hud.EDGE_PAD)
		and near(frame.portrait.size.x, Hud.hero_portrait(screen.y), 0.5),
		"the player's frame stands at the top left, its portrait %d%% of the height wide: %s" % [roundi(UnitFrame.PORTRAIT_SHARE * 100.0), frame.get_rect()])
	check(frame.get_rect().end.x < hud.map_corner.position.x
		and not frame.get_rect().intersects(console.get_rect()) and not hud.info.cover.has_area()
		and not frame.get_rect().intersects(hud.info.get_rect()),
		"avatar clear of the minimap, transcript and room")
	check(frame.hp.get_parent() == frame and frame.mana.get_parent() == frame and frame.moves.get_parent() == frame
		and not frame.with_xp and not frame.xp.visible and frame.portrait.get_rect().end.x < frame.hp.position.x,
		"with the portrait on the left, hit points, mana and moves beside it, and no experience line (round 4)")
	# FEAT.219: the transcript has a layer of its own (Hud.log_layer, which MapGate holds back apart from the HUD's), drawn over the frame's.
	check(frame.get_parent() == hud.base and console.get_parent() == hud.log_layer
		and (hud.log_layer.layer > hud.base.layer or (hud.log_layer.layer == hud.base.layer and hud.log_layer.get_index() > hud.base.get_index())),
		"drawn under the transcript, whose layer is drawn over the frame's")
	var group: GroupFrames = hud.group
	# Where the room and the hero frame take the width (1280 wide and tall) the group's place may be empty.
	check(group.position == Vector2(frame.get_rect().end.x + Hud.REGION_GAP, hud.top_status.get_rect().end.y + Hud.EDGE_PAD)
		and near(group.column_width, maxf(hud.map_corner.position.x - 56.0 - Hud.REGION_GAP - group.position.x, 0.0), 0.5),
		"the group's place runs across the top from the frame's right to the minimap's left: %s, %f wide" % [group.position, group.column_width])
	check(hud.bars.position.x >= console.get_rect().end.x and near(hud.bars.get_rect().end.y, screen.y - Hud.BOTTOM_INSET, 0.5)
		and not hud.bars.get_rect().intersects(console.get_rect()) and hud.stats.visible and hud.skill_buttons.visible and not hud.target.visible,
		"with the bottom bars' place right of the transcript on the bottom inset; the cells and the figures stand before MUME names a character, as in the game (HUD v1, second round), no target")
	# HUD v1 slice 4: the lower right, bottom up, is the system buttons, the modes, then the figures (OB DB PB).
	check(near(hud.stats.get_rect().end.x, screen.x - Hud.EDGE_PAD, 0.5) and hud.stats.get_rect().end.y <= hud.system.position.y + 0.5
		and (not hud.mode_row.visible or hud.stats.get_rect().end.y <= hud.mode_row.position.y + 0.5)
		and hud.bars.get_rect().end.x <= hud.stats.position.x,
		"the figures' place right-aligned in the lower right corner, over the system buttons and the modes, right of the bars: %s" % hud.stats.get_rect())
	check(near(hud.minimap.get_rect().end.x, screen.x - Hud.INSET, 0.5) and near(hud.minimap.position.y, Hud.GAME_TIME_HEIGHT + 4.0, 0.5)
		and hud.minimap.position.x > screen.x * 0.5, "the minimap in the top right")
	check(hud.minimap.get_parent() == hud.top and hud.top.layer > hud.base.layer and hud.top.layer > hud.menu_layer.layer,
		"on the highest layer, above the transcript and the menu")
	check(hud.free_rect.end.y <= (hud.bars.position.y if hud.bars.visible else hud.dock_bottom()) - Hud.MARGIN + 0.5
		and near(hud.free_rect.position.y, maxf(frame.get_rect().end.y, hud.map_corner.end.y), 0.5),
		"the world is seen between the top regions and the bottom bars' place: %s" % hud.free_rect)
	check(not hud.crosshair.visible, "no crosshair over the map view")
	# The same proportions on a larger window, within the regions' bounds.
	hud.layout(Vector2(1920, 1080))
	check(near(console.size.x, Hud.LOG_MAX, 0.5) and near(console.size.y, 1080.0 * Hud.DOCK_HEIGHT, 0.5)
		and near(hud.info.size.x, hud.room_card_width(), 0.5),
		"proportions hold on a larger window, the transcript at its widest and the room at its prose width: %s, %s" % [console.size, hud.info.size])
	check(near(hud.frame.portrait.size.x, Hud.hero_portrait(1080.0), 0.5) and near(hud.frame.portrait.size.x, roundf(roundf(1080.0 * UnitFrame.PORTRAIT_SHARE) * Hud.HERO_SCALE), 0.5),
		"and the frame's portrait follows the height: %f" % hud.frame.portrait.size.x)
	hud.layout()

## The transcript's top border drags it taller or shorter; the room panel above keeps its top and stays clear.
func dock_checks(hud: Hud, screen: Vector2) -> void:
	var console: ConsolePanel = app.console
	var top_edge: float = console.position.y
	var room_top: Vector2 = hud.info.position
	var at: float = console.position.x + console.size.x * 0.5
	var remembered: Array[float] = []
	hud.dock_resized.connect(func(share: float) -> void: remembered.append(share))
	check(hud.grip.get_rect().has_point(Vector2(at, top_edge)) and not hud.grip.get_rect().intersects(hud.info.get_rect()),
		"the top border can be caught, over the transcript only: %s" % hud.grip.get_rect())
	await drag(Vector2(at, top_edge), Vector2(at, top_edge - 90.0))
	check(near(console.position.y, top_edge - 90.0, 1.5) and near(console.get_rect().end.y, hud.dock_bottom(), 0.5),
		"dragging it up makes it taller, still standing on the bottom inset: %f from %f" % [console.position.y, top_edge])
	check(hud.info.position == room_top and hud.info.get_rect().end.y <= console.position.y, "the room panel keeps its top, above it")
	check(hud.frame.visible and not hud.frame.get_rect().intersects(console.get_rect()), "and the player's frame stays clear of it")
	check(remembered.size() == 1 and near(remembered[0], console.size.y / screen.y, 0.002),
		"the height is handed over to be kept when the drag ends: %s" % str(remembered))
	await drag(Vector2(at, console.position.y), Vector2(at, screen.y - 2.0))
	check(console.size.y >= console.get_combined_minimum_size().y - 0.5 and hud.info.size.y >= hud.info.get_combined_minimum_size().y - 0.5,
		"dragged right down it stops short of cutting the command line or the room panel: %f" % console.size.y)
	# Not to the very top: the pointer there would bring the menu down.
	await drag(Vector2(at, console.position.y), Vector2(at, 40.0))
	check(near(console.position.y, hud.dock_bottom() - hud.dock_limits().y, 1.0) and console.position.y >= Hud.EDGE_PAD + 120.0 - 1.0
		and hud.info.position == room_top and hud.info.get_rect().end.y <= console.position.y,
		"and dragged right up it stops under the room panel's first lines, the room giving way: %f" % console.position.y)
	hud.dock_share = Hud.DOCK_HEIGHT
	hud.layout()

func room_panel_checks(hud: Hud) -> void:
	var room: Dictionary = app.catalogue.rooms["1"]
	check(hud.info.title.text == str(room["name"]), "the room panel names the room")
	check(hud.info.flag_words() == PackedStringArray(["City", "lit"]) and hud.info.flags.text == "⌂ ☼" and hud.info.flags.tooltip_text == "City · lit",
		"says beside the name what kind of place it is, in symbols, the words on hover: %s" % hud.info.flags.text)
	check(not hud.info.description.visible and not hud.info.description_shown(), "keeps its words hidden to begin with")
	# FIX.625: the flow shows all the words, MUME's lines joined into paragraphs and wrapped; the whole of them are also
	# the name's tooltip and the details window's.
	var words: String = app.catalogue.field("1", "description").strip_edges()
	check(hud.info.title.tooltip_text == words and hud.info.description.text == InfoBar.reflow(words),
		"keeps its words whole as the name's tooltip, the flow showing all of them: '%s'" % hud.info.description.text)
	hud.info.toggle.button_pressed = true
	check(hud.info.description.visible, "and the button beside the name shows them")
	hud.info.toggle.button_pressed = false
	check(not hud.info.description.visible, "and hides them again")
	var shown: String = hud.info.exits_text()
	check(shown.begins_with("Exits:") and "east" in shown and "up" in shown, "and it gives the exits: %s" % shown)
	check("[north]" in shown.get_slice("\n", 0) and "n: door" in shown and not "hidden:n" in shown and not hud.info.exit_flags.visible,
		"a shut secret door is on the exits line as [north] (round 4), named under it; the map's raw flags are a developer's and not shown: %s" % shown)
	check(shown.find("east") < shown.find("up"), "in compass order")
	# The raw flags of the ways out: with the Developer menu on (docs/current/hud-and-input.md, "Room card, thing card and examine dialog").
	hud.menu.registry.set_developer(true)
	shown = hud.info.exits_text()
	check("n: door" in shown and "hidden:n" in shown, "with the Developer menu on a secret one is flagged hidden: %s" % shown)
	hud.info.show_exits([{"direction": "north"}, {"direction": "east", "door": true, "door_name": "gate"},
		{"direction": "west", "door": true, "door_name": "stone", "flags": PackedStringArray(["hidden", "nobreak"])},
		{"direction": "south", "flags": PackedStringArray(["climb"])},
		{"direction": "down", "flags": PackedStringArray(["climb", "oneway", "deathtrap"])}])
	check(hud.info.exits_text() == "Exits: north, [east], [west], south, down\nw: stone\n"
		+ "Flags: deathtrap:d · oneway:d · climb:s,d · hidden:w · nobreak:w",
		"the exits, then the secret doors by name (FEAT.27: the ordinary gate is only [east]), then the flags with their ways, dangers first: %s" % hud.info.exits_text())
	check("[color=#%s]down" % HudStyle.ink(null, &"danger").to_html(false) in hud.info.exits.text, "a way into a deathtrap in the danger colour")
	hud.info.show_exits([{"direction": "east", "door": true, "door_name": "gate", "open": true}])
	check(hud.info.exits_text() == "Exits: (east)" and not hud.info.doors.visible, "an open door in parentheses, no doors' or flags line: %s" % hud.info.exits_text())
	hud.info.show_exits([{"direction": "west"}])
	check(hud.info.exits_text() == "Exits: west" and not hud.info.doors.visible and not hud.info.exit_flags.visible,
		"and nothing under an ordinary way out: %s" % hud.info.exits_text())
	hud.menu.registry.set_developer(false)
	app.update_room_details()
	# FEAT.125: a creature nobody has examined carries a dot after its name in the room panel; the uruk is examined here,
	# so that the rows read are the names and words (the dot is examine_marks_smoke's).
	app.mob_db.record_examined("renegade uruk", "examine uruk", "uruk", "A renegade uruk stands here, scowling.")
	app.link.feed([["Room.Chars.Set", [
		{"id": 7, "name": "a renegade uruk", "type": "npc"},
		{"id": 8, "name": "a renegade uruk", "type": "npc"},
		{"id": 9, "name": "*Gandalf*", "type": "ally"},
	]]])
	check(hud.info.present_text() == "renegade uruk · 1.uruk\nrenegade uruk · 2.uruk\nGandalf" and hud.info.present_shown()
		and not hud.info.things_list.visible,
		"and who is here, a row each with the word its verbs take where that is not the name over again, alike ones apart: %s" % hud.info.present_text())
	app.link.feed([["MMapper.Xml.Element", {"tag": "object", "category": "entity", "text": "a long sword"}]])
	check(hud.info.present_text() == "renegade uruk · 1.uruk\nrenegade uruk · 2.uruk\nGandalf\nlong sword" and hud.info.things_list.visible,
		"and what is lying about, a row of its own in the things' list, read after the people: %s" % hud.info.present_text())
	await present_checks(hud)
	check(app.actor.plate.label.text.is_empty() and not app.actor.plate.visible, "no name floats over the player's head")
	# Room 1 has every way out but down.
	app.navigator.request_direction("down")
	check(app.body_view.current == "1" and "No mapped exit down" in hud.info.notice.text and hud.info.notice.visible,
		"a refused step is said under the exits: %s" % hud.info.notice.text)

## Who and what is here (tests/room_card_smoke.gd has the rows themselves): a row per figure in MUME's order and,
## beside them, a row per kind of thing, alike things counted and a container with what is known of it, in lists
## under the exits that scroll rather than growing the panel. Put back as it was after.
func present_checks(hud: Hud) -> void:
	var info: InfoBar = hud.info
	var before: String = info.present_text()
	await settle(2)
	var lowest: float = info.get_combined_minimum_size().y
	var people: Array[Dictionary] = [
		{"id": 1, "name": "a big orc", "desc": "A big orc is standing here."},
		{"id": 2, "name": "*Gandalf*", "desc": "Gandalf the Grey is resting here."},
		{"id": 3, "name": "a big orc", "desc": "A big orc is standing here."},
		{"id": 4, "name": "*Radagast*"},
	]
	var objects: Array[Dictionary] = [
		{"index": 0, "line": "A torch lies here.", "name": null, "count": 2},
		{"index": 1, "line": "A wooden chest stands in the corner.", "name": null, "count": 1, "container": true,
			"state": {"open": false, "locked": true}},
		{"index": 2, "line": "A torch lies here.", "name": null, "count": 1},
		{"index": 3, "line": null, "name": "a long sword", "count": null},
	]
	info.show_present_entries(people, objects)
	var shown: PackedStringArray = info.present_text().split("\n")
	check(shown == PackedStringArray(["big orc", "Gandalf", "big orc", "Radagast", "A torch lies here ×3",
		"A wooden chest stands in the corner · locked", "long sword"]),
		"a row each: the people in MUME's order by their bare names, alike ones apart; then the things, alike ones counted, the container with what is known, the name where the line is missing: %s" % [shown])
	check(info.people_list.rows[0]["colour"] == HudStyle.ink(null, &"text") and info.things_list.rows[0]["colour"] == HudStyle.ink(null, &"text_dim"),
		"a creature nothing is known of in the text colour, the things dim")
	await settle(2)
	var people_box: Rect2 = info.people_list.get_global_rect()
	var box: Rect2 = info.things_list.get_global_rect()
	# HUD v1 §4: one flow, the things under the people, the exits under them.
	check(info.present_shown() and box.position.y >= people_box.end.y - 0.5 and info.exits.get_global_rect().position.y >= box.end.y - 0.5
		and box.end.x <= info.get_global_rect().end.x and is_equal_approx(box.size.x, people_box.size.x),
		"the people, then the things under them, as wide, then the exits: %s under %s" % [box, people_box])
	var crowd: Array[Dictionary] = []
	# Eighty: Autoresize grows the card down to the log's top, which holds forty at 1080 high.
	for index: int in range(80):
		crowd.append({"id": 100 + index, "name": "a rat %d" % index, "desc": "A rat number %d scurries about here." % index})
	info.show_present_entries(crowd, [])
	await settle(2)
	check(info.present_text().split("\n").size() == 80 and info.get_combined_minimum_size().y <= lowest + InfoBar.LINE_GAP * 2.0 + 0.5
		and info.people_list.max_scroll() > 0.0 and info.people_list.rows.size() * RoomList.ROW > info.people_list.size.y,
		"a crowd scrolls inside the list and the panel's least height does not grow: %d rows, %f against %f" % [info.present_text().split("\n").size(),
		info.get_combined_minimum_size().y, lowest])
	info.show_present_entries([], [])
	check(not info.present_shown() and not info.people_list.visible and info.present_text().is_empty(), "an empty room hides the lists")
	info.show_present_entries(people, objects, false)
	check(info.present_text() == "Nothing observed here: your body is elsewhere." and info.present_shown() and not info.things_list.visible,
		"a room the body is not in says no one is seen there")
	var merged: Array[Dictionary] = InfoBar.thing_rows([{"name": "A", "count": 1}, {"name": "B", "count": 2}, {"name": "A", "count": 3}, {"name": ""}] as Array[Dictionary])
	check(merged.size() == 2 and RoomList.row_text(merged[0]) == "A ×4" and RoomList.row_text(merged[1]) == "B ×2",
		"counting adds what each thing already stands for and drops an empty one")
	app.refresh_present()
	check(info.present_text() == before, "and the room's own go back")

## Room id check (HUD v1 §4, the mockup's "#3769  Copy  Details"; FEAT.27): the map's own number stands on the name's
## line with the copy icon before the Details icon, small and dim; where the room stands and MUME's own number are a
## developer's, in the Details window. The number follows the room on a move and the ghost when it is out, and a long
## name gives way on its own line without moving it.
func room_id_checks(hud: Hud) -> void:
	var info: InfoBar = hud.info
	var id_label: Label = info.room_id_label
	check(id_label.visible and id_label.text == "#1" and not info.place_column.visible,
		"the room's number is on the card in play; where it stands is a developer's: %s" % id_label.text)
	check(id_label.get_global_rect().position.y < info.exits.get_global_rect().position.y - 0.5
		and info.name_line.is_ancestor_of(id_label)
		and info.copy_id.get_global_rect().position.x >= id_label.get_global_rect().end.x
		and info.copy_id.icon != null and info.copy_id.tooltip_text == "Copy the map room number",
		"on the name's line, the copy icon after it (FEAT.27)")
	check(id_label.get_theme_font_size("font_size") < info.title.get_theme_font_size("font_size"), "in smaller type than the name")
	var dim: Color = id_label.get_theme_color("font_color")
	var name_colour: Color = info.title.get_theme_color("font_color")
	# The palette's parchment tones share one hue and saturation (HudStyle): dimmer is darker and fainter, never more vivid.
	check(dim.v * dim.a < name_colour.v * name_colour.a and dim.s <= name_colour.s + 0.005, "and dimmer: %s against %s" % [dim, name_colour])
	hud.menu.registry.set_developer(true)
	await settle(2)
	check(info.place_column.visible and info.place_text().begins_with("Type  ") and not info.place_column.is_inside_tree(),
		"with the Developer menu on the place column is the details window's, not the card's: %s" % info.place_text())
	app.navigator.confirm_room("38", true)
	await settle(3)
	check(id_label.text == "#38", "a move shows the new room's number: %s" % id_label.text)
	var server: String = str(app.catalogue.rooms["38"]["server_id"])
	info.open_details()
	await settle(2)
	check(server.is_empty() or server in info.details.text(),
		"MUME's own number in the details window for a developer: %s" % info.details.text().left(400))
	info.details.hide()
	var line: Control = info.name_line
	info.show_room("A very long room name that goes on and on past any panel width there is, and on", "", "38", "16076004")
	check(id_label.text == "#38" and info.title.size.x <= line.size.x + 0.5,
		"a long name is cut short on its own line, the number kept: %s, %.1f in %.1f" % [id_label.text, info.title.size.x, line.size.x])
	check(info.details_button.visible and info.title.position.x + info.title.size.x <= info.details_button.position.x + 0.5
		and info.details_button.position.x + info.details_button.size.x <= line.size.x + 0.5,
		"and the Details icon stays at the line's end, the name short of it (FEAT.26): name to %.1f, icon at %.1f in %.1f"
		% [info.title.position.x + info.title.size.x, info.details_button.position.x, line.size.x])
	app.navigator.confirm_room("1", true)
	await settle(3)
	check(id_label.text == "#1", "and back again: %s" % id_label.text)
	var east: String = app.navigator.step_target("1", "east")
	if not east.is_empty():
		# Checked at once: with no Alt held, the next frame brings the ghost back by itself.
		app.navigator.ghost_step("east")
		check(id_label.text == "#" + east, "a ghost sent ahead shows its own room's number: %s for %s" % [id_label.text, east])
		app.navigator.end_peek()
		await settle(2)
		check(app.body_view.current == "1" and id_label.text == "#1", "and the body's again when it comes back: %s" % id_label.text)
	hud.menu.registry.set_developer(false)
	await settle(2)

## FEAT.59: no menu bar. The game menu's button and the magnifier stand in the top-right corner, on the game
## time's row over the minimap, always shown; neither covers the minimap, the room panel or the player's frame. The
## button opens the Game menu under it. FEAT.266 (the user, 2026-11-12: "yes" to the clock moving): the game clock
## takes the very corner, the buttons stand left of it.
func menu_checks(hud: Hud) -> void:
	var corner: Rect2 = hud.menu.get_rect()
	var clock: Rect2 = hud.game_clock.get_rect()
	var screen: Vector2 = hud.get_viewport().get_visible_rect().size
	check(hud.menu.visible and hud.menu.menu_button.visible and hud.menu.search_button.visible, "the corner buttons are shown")
	check(near(clock.end.x, screen.x - Hud.EDGE_PAD, 1.0) and clock.position.y < 4.0,
		"the game clock in the very top-right corner: %s" % clock)
	check(near(corner.end.x, clock.position.x - Hud.EDGE_PAD, 1.0) and corner.position.y < 4.0
		and corner.end.y <= hud.map_corner.position.y,
		"the buttons left of it on its row, over the minimap: %s" % corner)
	check(hud.menu.search_button.get_global_rect().end.x <= hud.menu.menu_button.get_global_rect().position.x + 0.5,
		"the magnifier left of the game menu's button")
	check(not corner.intersects(hud.info.get_rect()) and not corner.intersects(hud.frame.get_rect())
		and not corner.intersects(hud.game_clock.get_rect()), "covering neither the room panel, the frame nor the game time")
	hud.set_panels_shown(false)
	await settle(2)
	check(hud.menu.visible, "and shown with the HUD panels off")
	hud.set_panels_shown(true)
	await settle(2)
	hud.menu.menu_button.pressed.emit()
	await settle(2)
	var game: PopupMenu = hud.menu.popup_of("Game")
	check(game != null and game.visible, "the button opens the Game menu")
	if game != null:
		game.hide()
	var exits: PopupMenu = hud.menu.popup_of("Minimap/Map/Go through")
	var wanted: int = 0
	for direction: String in app.catalogue.rooms["1"]["exits"]:
		wanted += ExitRule.of_room(app.catalogue.rooms, "1", direction).size()
	check(exits.item_count == wanted, "the minimap's Go through lists every way out of the room: %d of %d" % [exits.item_count, wanted])

func vitals_checks(hud: Hud, link: OfflineLink) -> void:
	var frame: UnitFrame = hud.frame
	check(not frame.hp.known and frame.hp.word == "—", "a bar says nothing until MUME reports")
	link.feed([["Char.Vitals", {"hp": 50, "maxhp": 100, "hp-string": "hurt", "mana": 30, "maxmana": 60,
		"mp": 20, "maxmp": 120, "xp": 1500}]])
	check(frame.hp.known and near(frame.hp.target, 0.5) and frame.hp.word == "Hurt", "hit points take MUME's word: %s" % frame.hp.word)
	check(frame.hp.figures == "50/100" and not frame.hp.estimated, "and its figures, written in the bar: %s" % frame.hp.figures)
	check(near(frame.hp.level, 0.5), "and a first report fills the bar at once rather than draining it")
	check(frame.mana.word == "Hot" and near(frame.mana.target, 0.5), "mana without a word gets the prompt's: %s" % frame.mana.word)
	check(frame.moves.word == "Slow", "moves are worded by points, as MUME does: %s" % frame.moves.word)
	check("50 / 100" in frame.hp.tooltip_text, "the figures are in the tooltip too: %s" % frame.hp.tooltip_text)
	link.feed([["Char.StatusVars", {"level": 10, "next-level-xp": 500, "name": "Tester"}]])
	check(frame.shown_name() == "Tester" and frame.level_text() == "10", "the name and the level: %s %s" % [frame.shown_name(), frame.level_text()])
	check(near(frame.xp.progress, 0.0) and "since first seen this session" in app.vitals.describe_xp() and frame.tooltip_text.is_empty(),
		"experience starts from where it was first seen, and says so (no tooltip on the frame): %s" % app.vitals.describe_xp())
	link.feed([["Char.Vitals", {"xp": 1750}]])
	link.feed([["Char.StatusVars", {"next-level-xp": 250}]])
	check(near(frame.xp.progress, 0.5), "half way to the next level: %f" % frame.xp.progress)
	check("250 xp to the next level" in app.vitals.describe_xp(), "and says how much is left: %s" % app.vitals.describe_xp())
	link.feed([["Char.Vitals", {"xp": 2000}]])
	link.feed([["Char.StatusVars", {"level": 11, "next-level-xp": 3000}]])
	check(near(frame.xp.progress, 0.0) and "this level began" in app.vitals.describe_xp(),
		"a level gained while watching starts the line again, exactly: %s" % app.vitals.describe_xp())
	link.feed([["Char.Vitals", {"hp": 10, "hp-string": "bad"}]])
	check(frame.hp.word == "Bad" and near(frame.hp.target, 0.1) and frame.hp.danger, "a blow drains the bar, to danger")
	check(frame.hp.level > frame.hp.target, "gradually")

func transcript_checks(hud: Hud, screen: Vector2) -> void:
	var console: ConsolePanel = app.console
	check(console.tabs.tab_count == ConsolePanel.CHANNELS.size() and console.tabs.get_tab_title(1).begins_with("Comms")
		and console.tabs.get_tab_title(3).begins_with("Group"), "the transcript has its tabs")
	# The group, from GMCP: who joins and leaves, and what changes that matters.
	app.link.feed([["Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Frodo", "hp": 28, "maxhp": 30}]]])
	check("The group: Tester (you), Frodo" in console.lines_of("group")[-1], "the group is listed: %s" % console.lines_of("group")[-1])
	app.link.feed([["Group.Add", {"id": 3, "name": "Sam"}]])
	check("Sam joins the group" in console.lines_of("group")[-1], "someone joining is said")
	var said: int = console.lines_of("group").size()
	app.link.feed([["Group.Update", {"id": 2, "hp": 27}]])
	check(console.lines_of("group").size() == said, "a figure that moves within the same word is not news")
	app.link.feed([["Group.Update", {"id": 2, "hp": 12, "position": "resting", "poison": true}]])
	check("Frodo: health wounded, resting, now poisoned" in console.lines_of("group")[-1],
		"a change of word, of position or of an ailment is: %s" % console.lines_of("group")[-1])
	app.link.feed([["Group.Remove", 3]])
	check("Sam leaves the group" in console.lines_of("group")[-1], "and someone leaving")
	check(console.tabs.get_tab_title(3).ends_with("•"), "the Group tab is marked unread")
	app.link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": "Gandalf tells you 'fly'"}]])
	check("Gandalf tells you" in console.lines_of("comms")[-1], "speech is copied to Comms")
	check(console.tabs.get_tab_title(1).ends_with("•"), "which is marked unread")
	app.link.feed([["MMapper.Xml.Element", {"tag": "hit", "category": "combat", "text": "You slash a renegade uruk."}]])
	check("You slash" in console.lines_of("combat")[-1], "blows go to Combat")
	# MUME's colours reach the sorted tabs too, from the escapes inside the element's text (FIX.7).
	var escape: String = AnsiText.ESCAPE
	app.link.feed([["MMapper.Xml.Element", {"tag": "narrate", "category": "communication",
		"text": escape + "[33mGandalf narrates 'hear me'" + escape + "[0m"}]])
	check(console.lines_of("comms")[-1] == "[color=#c4a000]Gandalf narrates 'hear me'[/color]",
		"a narration keeps its colour on Comms: %s" % console.lines_of("comms")[-1])
	app.link.feed([["MMapper.Xml.Element", {"tag": "damage", "category": "combat",
		"text": escape + "[31mA renegade uruk slashes you." + escape + "[0m\n"}]])
	check(console.lines_of("combat")[-1] == "[color=#cc0000]A renegade uruk slashes you.[/color]",
		"and a blow on Combat: %s" % console.lines_of("combat")[-1])
	app.link.feed([["MMapper.Terminal.Output", {"text": "MMapper: path found.\n", "source": "mmapper", "goAhead": false}]])
	check("path found" in console.lines_of("info")[-1], "MMapper's own words go to Info")
	console.show_channel("comms")
	check("Gandalf tells you" in console.transcript.get_parsed_text() and not console.tabs.get_tab_title(1).ends_with("•"),
		"reading a tab shows its lines and clears the mark")
	console.show_channel("main")
	check("path found" in console.transcript.get_parsed_text(), "Main still has everything")
	var height: float = console.size.y
	await key(KEY_T, true)
	await settle(2)
	# Under the minimap, and under the quick actions' place while those are switched on (as shipped).
	var highest: float = hud.dock_bottom() - hud.dock_limits().y
	check(console.expanded and near(console.position.y, highest, 1.0) and hud.info.position == Vector2(Hud.INSET, hud.frame.get_rect().end.y + Hud.EDGE_PAD)
		and hud.info.get_rect().end.y <= console.position.y,
		"Ctrl+T opens the window up as far as just under the room panel's first lines: %s" % console.get_rect())
	# Round 3: the expand button is not shown any more (Ctrl+T only).
	check(not console.expand_button.is_visible_in_tree()
		and not hud.minimap.get_rect().intersects(hud.info.get_rect()) and not hud.minimap.get_rect().intersects(console.get_rect()),
		"so the minimap covers neither it nor the room panel, and no expand button is drawn")
	check(hud.frame.visible and not hud.frame.get_rect().intersects(console.get_rect()), "the player's frame stays, clear of it")
	await key(KEY_T, true)
	await settle(2)
	check(not console.expanded and near(console.size.y, height, 0.5) and hud.frame.visible, "and Ctrl+T closes it again, to the height it had")

func minimap_checks(hud: Hud) -> void:
	var map: Minimap = hud.minimap
	check(map.centre == "1" and map.body == "1", "the minimap follows the room")
	check(map.square("1").get_center().distance_to(map.size * 0.5) < map.cell_size(), "which is in its middle")
	check(map.square("5").position.x > map.square("1").position.x, "east is to the right")
	check(map.square("3").position.y < map.square("1").position.y, "and north is up")
	var shop: String = ""
	for id: String in app.catalogue.rooms:
		if "SHOP" in app.catalogue.rooms[id]["fields"].get("mobflag", []):
			shop = id
			break
	check(not shop.is_empty() and map.look(shop)["shop"], "shops are marked")

## A notch of the wheel at a point given in canvas coordinates.
func wheel(canvas_point: Vector2, index: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = root.get_final_transform() * canvas_point
		event.global_position = event.position
		event.button_index = index
		event.pressed = pressed
		Input.parse_input_event(event)
		await settle(1)

## A right press and release at a point given in canvas coordinates.
func right_click(canvas_point: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.position = root.get_final_transform() * canvas_point
	down.global_position = down.position
	down.button_index = MOUSE_BUTTON_RIGHT
	down.button_mask = MOUSE_BUTTON_MASK_RIGHT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## A left drag on the minimap pans it, and leaves the camera alone; a move of the view brings it back.
## A right click on a room opens the room menu for it, as on the map, and goes nowhere by itself. Go to
## this room goes there as a spirit while a session is attached, as the map's menu does, and keeps
## the view as it was; the map's menu then takes the view to the room.
func minimap_pointer_checks(hud: Hud) -> void:
	var map: Minimap = hud.minimap
	var start: String = app.body_view.current
	var yaw: float = app.rig.yaw
	var focus: Vector3 = app.rig.focus
	var step: float = map.cell_size()
	var middle: Vector2 = map.get_global_rect().get_center()
	await drag(middle, middle + Vector2(-3.0 * step, 0.0))
	check(map.pan.x > 2.5 and absf(map.pan.y) < 0.5, "a left drag on the minimap pans it: %s" % map.pan)
	check(is_equal_approx(app.rig.yaw, yaw) and app.rig.focus.is_equal_approx(focus) and app.body_view.current == start,
		"and moves neither the camera nor the view")
	# The room two squares east of the middle, on the map as it is now.
	var point: Vector2 = middle + Vector2(2.0 * step, 0.0)
	var target: String = map.room_at(point - map.get_global_rect().position)
	check(not target.is_empty() and target != start, "there is a room there to go to")
	if target.is_empty():
		return
	# MMapper says where the player is, so the body is solid until the explorer moves it.
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle(2)
	check(not app.actor.spirit and app.body_view.body_confirmed, "with the position reported the body is solid")
	var size_before: float = app.rig.camera.size
	await right_click(point)
	var menu: PopupMenu = app.room_context
	check(menu.visible and menu.get_item_text(0) == str(app.catalogue.rooms[target]["name"]).left(70)
		and menu.get_item_text(1) == "Go to this room", "a right click on it opens the room menu, as on the map: %s" %
		[[menu.get_item_text(0), menu.get_item_text(1)] if menu.item_count > 1 else []])
	check(app.body_view.current == start, "and goes nowhere by itself")
	menu.id_pressed.emit(0)
	await settle(3)
	check(app.body_view.current == target and app.body_view.body_room == target, "Go to this room goes there: %s, wanted %s" % [app.body_view.current, target])
	check(app.actor.spirit and not app.body_view.body_confirmed, "as a spirit while a session is attached, until MMapper next reports")
	check(not menu.visible and is_equal_approx(app.rig.camera.size, size_before), "keeping the zoom, and the view, as they were")
	check(map.pan == Vector2.ZERO and map.centre == target, "and the map follows, back on the room looked at")
	# The map's own room menu goes as a spirit as well, and takes the view to the room.
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle(2)
	app.rig.camera.size = 40.0
	app.room_menu.show_minimap_context(target, point)
	app.room_menu.context_from_minimap = false
	menu.id_pressed.emit(0)
	await settle(3)
	check(app.body_view.body_room == target and app.actor.spirit and is_equal_approx(app.rig.camera.size, 21.0),
		"the map's menu goes there as a spirit too, and to the room view: %f" % app.rig.camera.size)
	app.rig.camera.size = size_before
	app.navigator.request_room(start, true)
	await settle(3)
	# The wheel over the minimap zooms it, as the wheel over the world zooms the camera, and only it.
	var camera_size: float = app.rig.camera.size
	await wheel(middle, MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(map.corner_zoom, 1.0 / Minimap.ZOOM_STEP) and is_equal_approx(app.rig.camera.size, camera_size),
		"the wheel over the minimap zooms it in, and not the camera: %f, %f" % [map.corner_zoom, app.rig.camera.size])
	await wheel(middle, MOUSE_BUTTON_WHEEL_DOWN)
	await wheel(middle, MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(map.corner_zoom, Minimap.ZOOM_STEP), "and down, out: %f" % map.corner_zoom)
	await create_timer(Minimap.ZOOM_SETTLE + 0.2).timeout
	var fresh: bool = true
	for place: Vector3i in map.tiles():
		for part: Node2D in map.tiles()[place]:
			fresh = fresh and (not part.visible or part.scale.is_equal_approx(Vector2.ONE))
	check(fresh, "drawn afresh at its new size once the wheel is still")
	map.corner_zoom = 1.0
	map.settle_zoom()

## A letter pressed with nothing focused, as a keyboard sends it: with its character.
func letter(code: Key, character: String) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.unicode = character.unicode_at(0)
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## M opens the minimap up over the world, centred at 85% of the window, under the menu, with squares half as large again and many more rooms; nothing else moves
## and the movement keys still play. M again, Escape or Map > Large map put it back in its corner.
func large_map_checks(hud: Hud, screen: Vector2, link: OfflineLink) -> void:
	var console: ConsolePanel = app.console
	var map: Minimap = hud.minimap
	root.gui_release_focus()
	var corner: Rect2 = map.get_rect()
	var small_cell: float = map.cell_size()
	var dock: Rect2 = console.get_rect()
	var menu_width: float = hud.menu.size.x
	await letter(KEY_M, "m")
	var big: Rect2 = map.get_rect()
	check(hud.map_large and map.large, "M opens the large map")
	check(big.size.is_equal_approx(screen * 0.85) and big.get_center().is_equal_approx(screen * 0.5),
		"the expanded map occupies 85%% of both screen dimensions, centred: %s" % big)

	check(near(map.cell_size(), small_cell * Minimap.LARGE_SCALE, 0.01),
		"with squares half as large again: %f from %f" % [map.cell_size(), small_cell])
	check(map.reach().x > Minimap.RADIUS * 2 and map.reach().y > Minimap.RADIUS,
		"and many more rooms each way: %s" % map.reach())
	check(map.square(map.centre).get_center().distance_to(map.size * 0.5) < map.cell_size(),
		"the room being looked at in the middle")
	check(hud.menu_layer.layer > hud.top.layer and (hud.popup_layer == null or hud.popup_layer.layer > hud.top.layer),
		"under the menu, which comes down over it as over the world")
	var large_limits: Vector2 = hud.dock_limits()
	hud.set_map_large(false)
	var corner_limits: Vector2 = hud.dock_limits()
	hud.set_map_large(true)
	check(console.get_rect() == dock and large_limits == corner_limits and near(hud.menu.size.x, menu_width, 0.5)
		and hud.map_corner == corner, "and nothing else moves: the bottom window %s from %s, its limits %s, in the corner %s, the menu %f from %f, the corner %s from %s"
		% [console.get_rect(), dock, large_limits, corner_limits, hud.menu.size.x, menu_width, hud.map_corner, corner])
	var sent: int = link.sent.size()
	await letter(KEY_D, "d")
	check(link.sent.size() == sent + 1 and link.sent.back() == "east", "the movement keys still play: %s" % str(link.sent.slice(sent)))
	await letter(KEY_M, "m")
	check(not hud.map_large and not map.large and map.get_rect() == corner and hud.top.layer > hud.menu_layer.layer,
		"M again puts it back in its corner, above the menu: %s" % map.get_rect())
	check(near(map.cell_size(), small_cell, 0.01), "with its own squares")
	await letter(KEY_M, "m")
	await key(KEY_ESCAPE)
	check(not hud.map_large and map.get_rect() == corner, "Escape puts it back too")
	# Opened up past the middle of the screen, the bottom window is covered at its top rather than
	# the large map squeezed into a strip.
	await key(KEY_T, true)
	await letter(KEY_M, "m")
	check(console.expanded and map.size.y >= screen.y * Hud.LARGE_MAP_SHARE - 0.5,
		"85%% tall even with the expanded transcript: %s with the transcript at %s" % [map.get_rect(), console.get_rect()])
	await letter(KEY_M, "m")
	await key(KEY_T, true)
	check(not console.expanded and console.get_rect() == dock, "and the transcript closes as it was")
	# An open side panel keeps its place, and the large map stops short of it.
	app.mob_panel.toggle()
	await settle(2)
	var panel: Control = app.mob_panel
	hud.set_map_large(true)
	check(panel.visible and map.size.is_equal_approx(screen * 0.85),
		"an open side panel does not shrink the map: %s beside %s" % [map.get_rect(), panel.get_rect()])
	hud.set_map_large(false)
	app.mob_panel.toggle()
	await settle(2)
	# The Settings window's Interface tab has it, with its key (FEAT.59).
	var settings: SettingsWindow = app.main_menu.settings
	settings.open(SettingsWindow.INTERFACE)
	await settle(2)
	var box: CheckBox = settings.controls.get(&"view.large_map") as CheckBox
	# The words and the key stand in the check's row, not on the box (the settings rows of the UI package, 2026-12-03).
	var large_row: SettingsWindow.Row = SettingsWindow.row_of(box) if box != null else null
	var large_words: String = (large_row.words.text + " " + (large_row.key.text if large_row.key != null else "")) if large_row != null else ""
	check(box != null and large_words.begins_with("Large map") and large_words.contains("M"), "Settings › Interface › Large map, with its key: %s" % large_words)
	if box != null:
		box.toggled.emit(true)
		await settle(2)
		check(hud.map_large and box.button_pressed, "and opens it")
		box.toggled.emit(false)
		await settle(2)
		check(not hud.map_large, "and closes it")
	settings.close()

func framing_checks(hud: Hud, screen: Vector2) -> void:
	app.camera_controller.focus_room()
	await settle(6)
	# The camera looks at the character; where that point lands is the framing.
	var point: Vector2 = app.rig.camera.unproject_position(app.rig.focus)
	check(absf(point.y - hud.free_rect.get_center().y) < 3.0 and absf(point.x - screen.x * 0.5) < 3.0,
		"the character is framed in the middle of the band the panels leave free: %s, band %s" % [point, hud.free_rect])
	var unlifted: float = absf(screen.y * 0.5 - hud.free_rect.get_center().y)
	check(unlifted > 3.0, "which is not simply the middle of the window: %f" % unlifted)

## A look at a creature standing here, typed and sent, comes back as its description.
func examine_checks(link: OfflineLink) -> void:
	# MUME answers every command with a prompt, and a look's reply begins after those of the
	# commands sent before it (ExamineCapture): the checks above sent some that nothing answered.
	for i: int in range(app.collector.capture.prompts_awaited()):
		link.feed([["MMapper.Terminal.Output", {"text": "* HP:Fine> ", "source": "mud", "goAhead": true}]])
	app.console.submit("look uruk")
	check(link.sent.back() == "look uruk", "the look is sent")
	check(app.mob_db.examining(), "and the database waits for the reply")
	link.feed([["MMapper.Terminal.Output", {"text": "A tall, scarred orc.\r\n", "source": "mud", "goAhead": false}]])
	link.feed([["MMapper.Terminal.Output", {"text": "It is in excellent condition.\n* HP:Fine> ", "source": "mud", "goAhead": true}]])
	var record: Dictionary = app.mob_db.entry("renegade uruk")
	check(str(record.get("description", "")) == "A tall, scarred orc.\nIt is in excellent condition.",
		"the reply up to the prompt becomes the description: %s" % str(record.get("description", "")))
	check("uruk" in record.get("keywords", []), "and the word it answered to is a keyword")

## "Hide telnet window offline" (the user, 2026-09-30), since 2026-10-10 View › HUD panels' work: offline the log
## stands as in the game; with the panels unticked the transcript and command line are hidden and the room panel keeps its place; Enter brings the command line up for as
## long as it is typed into; a notice shows the transcript for Hud.NOTICE_SECONDS; a session attaching
## shows it for good.
func offline_checks(hud: Hud, screen: Vector2, link: OfflineLink) -> void:
	var console: ConsolePanel = app.console
	var room_rect: Rect2 = hud.info.get_rect()
	if console.input.has_focus():
		console.input.release_focus()
	hud.notice_left = 0.0
	link.attached = false
	await settle(2)
	# HUD v1's second round (the user, 2026-10-10: "default is as in the game"): offline the log stands, as in the
	# game; View › HUD panels unticked hides it, and the rest of these checks are that switch's.
	check(console.visible, "offline the transcript and command line stand, as in the game")
	hud.set_panels_shown(false)
	await settle(2)
	check(not console.visible, "with View › HUD panels off they are hidden")
	check(hud.info.visible and hud.info.get_rect().is_equal_approx(room_rect),
		"and the room panel keeps its place and width: %s, was %s" % [hud.info.get_rect(), room_rect])
	check(not hud.grip.get_rect().intersects(hud.info.get_rect()) and hud.grip.get_rect().end.x <= screen.x,
		"the top border is never caught over the room panel: %s" % hud.grip.get_rect())
	check(hud.free_rect.end.y <= hud.dock_bottom() and not hud.bars.get_rect().intersects(hud.info.get_rect()),
		"the world is seen under the top regions, the bars clear of the room: %s" % hud.free_rect)
	await key(KEY_ENTER)
	await settle(2)
	check(console.visible and console.input.has_focus(), "Enter brings the command line up offline, to type a step or a command")
	await key(KEY_ESCAPE)
	await settle(2)
	check(not console.visible, "and Escape puts it away again")
	console.write_notice("A notice written offline.")
	check(console.visible and "A notice written offline." in console.lines_of("main")[-1],
		"a notice written offline shows the transcript at once")
	await create_timer(Hud.NOTICE_SECONDS + 0.5).timeout
	await settle(2)
	check(not console.visible, "for %.0f seconds, then it goes again" % Hud.NOTICE_SECONDS)
	link.attached = true
	hud.set_panels_shown(true)
	await settle(2)
	check(console.visible and near(console.position.x, Hud.INSET, 0.5) and near(console.get_rect().end.y, hud.dock_bottom(), 0.5)
		and console.position.y >= hud.info.get_rect().end.y,
		"a session attaching shows it in the bottom left, under the room panel: %s" % console.get_rect())
	check(near(hud.grip.get_rect().position.x, console.position.x, 0.5) and near(hud.grip.get_rect().size.x, console.size.x, 0.5),
		"and the top border spans it")
