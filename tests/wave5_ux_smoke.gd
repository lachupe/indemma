# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

class PaintedRegion extends ZoneBook:
	var picture: Texture2D

	func painting(key: String) -> Texture2D:
		return picture if key == "green-hills" else null

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1400, 900)
	var app := load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)

	await touchpad_and_middle_checks(app)
	await minimap_and_compass_checks(app)
	await world_hover_and_door_checks(app, link)
	await room_info_and_log_checks(app, link)
	await place_art_checks(app)

	app.hud.info.place_art.clear_cache()
	app.hud.minimap.show_map(null, null)
	app.catalogue = null
	app.queue_free()
	await settle(3)
	if not failed:
		print("PASS: wave5 UX & UI checks passed")
	end_test(1 if failed else 0)

func touchpad_and_middle_checks(app: MapExplorer) -> void:
	var rig: OrbitRig = app.rig
	var middle_points: Array[Vector2] = []
	rig.middle_clicked.connect(func(p: Vector2) -> void: middle_points.append(p))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	press.position = Vector2(500.0, 400.0)
	rig.handle_event(press)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_MIDDLE
	rel.pressed = false
	rel.position = Vector2(500.0, 400.0)
	rig.handle_event(rel)
	check(middle_points.size() == 1, "bare middle click emits middle_clicked: %s" % [middle_points])

	var focus_before: Vector3 = rig.focus
	rig.handle_event(press)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	drag.position = Vector2(560.0, 440.0)
	drag.relative = Vector2(60.0, 40.0)
	rig.handle_event(drag)
	var rel2 := InputEventMouseButton.new()
	rel2.button_index = MOUSE_BUTTON_MIDDLE
	rel2.pressed = false
	rel2.position = Vector2(560.0, 440.0)
	rig.handle_event(rel2)
	check(middle_points.size() == 1 and rig.focus.distance_to(focus_before) > 0.01,
		"middle drag pans instead of emitting middle_clicked")

	var zoom_before: float = rig.camera.size
	var mag := InputEventMagnifyGesture.new()
	mag.factor = 0.85
	rig.handle_event(mag)
	check(rig.zoom_target() != zoom_before, "pinch gesture adjusts camera zoom")

	var page := InputSettingsPage.new()
	var written: Dictionary = {}
	page.bind(
		func() -> Dictionary: return {"touchpad_gestures": true, "alt_left_orbit": false},
		func(k: StringName, v: Variant) -> void: written[k] = v,
		func() -> void: pass)
	root.add_child(page)
	await settle(2)
	check(page.ticks[&"touchpad_gestures"].button_pressed and not page.ticks[&"alt_left_orbit"].button_pressed,
		"InputSettingsPage displays touchpad settings")
	check(page.find_children("*", "Control", true, false).any(func(part: Node) -> bool:
		return "forward looks down" in ((part as Label).text if part is Label else "") + (part as Control).tooltip_text),
		"the inverted look says what it does when ticked")
	page.ticks[&"alt_left_orbit"].toggled.emit(true)
	check(written.get(&"alt_left_orbit", false) == true, "toggling alt_left_orbit writes back cleanly")
	page.queue_free()
	await settle(1)

func minimap_and_compass_checks(app: MapExplorer) -> void:
	var mm: Minimap = app.hud.minimap
	var map := MapCatalogue.new()
	for idx: int in range(3):
		map.index_room({"room_id": str(idx), "server_id": str(100 + idx), "name": "Hall " + str(idx),
			"map_position_enu": [idx, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {}})
	map.room_table.set_exit("0", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]})
	map.room_table.set_exit("1", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["0"]})
	map.room_table.set_exit("1", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["2"]})
	map.room_table.set_exit("2", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]})
	bake_made_up(map)
	mm.show_map(map, null)
	mm.centre_on("1", "1")
	await settle(2)

	var r2_center: Vector2 = mm.square("2").get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = r2_center
	mm.feed_event(motion)
	check(mm.hovered_room() == "2" and mm.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND,
		"hovering a minimap room sets hovered_room and pointing hand")
	var tip: String = mm.tip_at(r2_center)
	check("Hall 2" in tip and "#" in tip, "minimap tooltip identifies hovered room: %s" % tip)

	var travels: Array[String] = []
	mm.room_travel_requested.connect(func(id: String) -> void: travels.append(id))
	var dclick := InputEventMouseButton.new()
	dclick.button_index = MOUSE_BUTTON_LEFT
	dclick.pressed = true
	dclick.double_click = true
	dclick.position = r2_center
	mm.feed_event(dclick)
	check(travels.size() == 1 and not mm.is_dragging(), "double-clicking another room emits travel without arming drag: %s" % [travels])

	var compass_clicks: Array[int] = [0]
	mm.compass_clicked.connect(func() -> void: compass_clicks[0] += 1)
	var cp := InputEventMouseButton.new()
	cp.button_index = MOUSE_BUTTON_LEFT
	cp.pressed = true
	cp.position = Vector2(10.0, 10.0)
	app.hud.compass.feed_event(cp)
	check(compass_clicks[0] == 1, "clicking CompassIndicator emits compass_clicked")

	var mid_p := InputEventMouseButton.new()
	mid_p.button_index = MOUSE_BUTTON_MIDDLE
	mid_p.pressed = true
	mid_p.position = r2_center
	mm.feed_event(mid_p)
	mm.pan = Vector2(2.0, 0.0)
	var mid_r := InputEventMouseButton.new()
	mid_r.button_index = MOUSE_BUTTON_MIDDLE
	mid_r.pressed = false
	mid_r.position = r2_center
	mm.feed_event(mid_r)
	check(mm.pan == Vector2.ZERO, "bare middle-click on minimap recentres")

	app.catalogue = map
	app.room_menu.show_minimap_context("2", Vector2(700, 120))
	var menu_labels: Array[String] = []
	var has_view_sub: bool = false
	for i: int in app.room_context.item_count:
		var lbl: String = app.room_context.get_item_text(i)
		menu_labels.append(lbl)
		if lbl == "View" and app.room_context.get_item_submenu_node(i) != null:
			has_view_sub = true
	check("Go to this room" in menu_labels and "Walk to this room" in menu_labels and "Room details" in menu_labels and has_view_sub,
		"minimap room menu has Go, Walk, Room details and collapsed View submenu: %s" % [menu_labels])
	app.room_context.hide()

func world_hover_and_door_checks(app: MapExplorer, link: OfflineLink) -> void:
	check(app.commands.mouse_binding("Double Left on door") == [true, "#way toggle $dir"]
		and app.commands.mouse_binding("Right on door") == [true, "#way menu $dir"],
		"Double Left and Right on door are bound in shipped keys")
	var wh: WorldHover = app.world_hover
	var cube := MeshInstance3D.new()
	cube.mesh = BoxMesh.new()
	root.add_child(cube)
	wh.attach(app.hud)
	var hovered := ThingOutlines.Thing.new()
	hovered.meshes.append(cube)
	hovered.colour = Color.GOLD
	wh.outlines.hover(hovered, false)
	check(cube.material_overlay == WorldHover.rim(Color.GOLD, ThingOutlines.HOVER_STRENGTH, ThingOutlines.THING_FILL), "WorldHover attaches Option B rim material")
	wh.clear()
	check(cube.material_overlay == null and not wh.pill.visible, "WorldHover.clear restores mesh overlay and hides pill")
	cube.queue_free()

	var soft_btn := Button.new()
	HudStyle.framed_button(soft_btn, "Act")
	check(soft_btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "HudStyle buttons use pointing hand cursor")
	soft_btn.free()

	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	link.sent.clear()
	app.commands.run_bound("#way toggle north", {"dir": "north", "door": "gate"})
	check(not link.sent.is_empty() and link.sent.back() == "open gate north", "#way toggle sends open/close: %s" % [link.sent])
	app.commands.run_bound("#way menu north", {"dir": "north", "door": "gate", "point": Vector2(300.0, 300.0)})
	var dm: PopupMenu = app.commands.door_menu()
	check(dm != null and dm.visible and dm.item_count >= 5, "#way menu opens contextual door menu")
	if dm != null:
		dm.hide()

func console_link_checks() -> void:
	var plain: String = "Gandalf crosses the Brandywine. Éowyn waits. ".repeat(128)
	var tagged: String = "[b]" + plain + "[/b][lb]quiet[rb]"
	for unchanged: String in [plain, tagged, "[url=board]Justice[/url] Justice", "FAQ2 pre-FAQ FAQ's", "[b]FA[/b]Q", "[unclosed FAQ", "*an Elf* *smile* *123* *abcdefghijklmnopqrstu*"]:
		check(ConsolePanel.linkify_bbcode(unchanged) == unchanged, "non-links, tags and existing URLs remain intact")
	var faq: String = "[url=reader:faq]FAQ[/url]"
	check(ConsolePanel.linkify_bbcode(plain + "FAQ " + plain) == plain + faq + " " + plain, "long text before and after a link survives")
	check(ConsolePanel.linkify_bbcode("News of Arda") == "[url=reader:news]News of Arda[/url]", "news title by itself")
	check(ConsolePanel.linkify_bbcode("· viewed: A tale") == "[url=reader:viewed:A tale]· viewed: A tale[/url]", "viewed line by itself")
	var longest: String = "Abcdefghijklmnopqrst"
	check(ConsolePanel.linkify_bbcode("*%s*" % longest) == "[url=tell:%s]*%s*[/url]" % [longest, longest], "a 20-letter speaker is linkable")
	check(ConsolePanel.linkify_bbcode("[URL=old]FAQ[/URL] [b]FAQ[/b]") == "[URL=old]FAQ[/URL] [b]" + faq + "[/b]", "only link outside URLs")
	check(ConsolePanel.linkify_bbcode("Unread [b]Justice[/b] Justice's") == "Unread [b][url=reader:justice]Justice[/url][/b] Justice's", "Justice needs board context and word boundaries")
	check(ConsolePanel.linkify_bbcode("· viewed: FAQ\nFAQ") == "[url=reader:viewed:FAQ]· viewed: FAQ[/url]\n" + faq, "viewed links stop at the next newline")
	check(ConsolePanel.linkify_bbcode("*smile* *Kili**smile* FAQ *") == "*smile* [url=tell:Kili]*Kili*[/url]*smile* " + faq + " *", "emotes retain their marks beside speakers and links")

func room_info_and_log_checks(app: MapExplorer, link: OfflineLink) -> void:
	var info: InfoBar = app.hud.info
	check(not info.modern_mode and info.exits.visible and not info.modern_exits.visible,
		"Room info defaults to Classical mode")
	var sample_exits: Array[Dictionary] = [
		{"direction": "north", "door": true, "door_name": "gate", "open": false, "flags": PackedStringArray(["door"])},
		{"direction": "east", "door": false, "door_name": "", "open": true, "flags": PackedStringArray([])},
	]
	info.show_exits(sample_exits)
	await settle(2)
	var clicked_exits: Array = []
	info.exit_clicked.connect(func(d: String, dn: String, is_d: bool, is_o: bool, btn: int) -> void:
		clicked_exits.append([d, dn, is_d, is_o, btn]))
	info.exits.meta_clicked.emit("exit:north")
	check(clicked_exits.size() == 1 and clicked_exits[0][0] == "north" and clicked_exits[0][2],
		"Classical exit link emits exit_clicked cleanly")

	check(info.settings_button.visible and info.name_line.get_node_or_null("RoomViewMode") == null,
		"the gear remains without a room mode button")
	info.settings_button.pressed.emit()
	await settle(1)
	check(info.modern_box.is_visible_in_tree(), "the gear opens the room mode setting")
	info.modern_box.button_pressed = true
	info.settings_popup.hide()
	await settle(2)
	check(info.modern_mode and info.is_modern_active() and not info.exits.visible and info.modern_exits.visible
		and info.modern_exits.get_child_count() == 2,
		"Modern mode shows graphical exit pills")
	link.sent.clear()
	var kp5_binding: String = InputBindings.normal(app.hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord("Keypad 5").event()))
	check(kp5_binding == "#peek exits", "Keypad 5 is bound to #peek exits: %s" % kp5_binding)
	app.commands.run_bound("#peek exits")
	await settle(1)
	check(info.classical_peek and info.peek_badge.visible and info.exits.visible and not info.modern_exits.visible
		and not link.sent.is_empty() and link.sent.back() == "exits",
		"Hold KP5 peeks Classical view with badge while Modern is active")
	app.hud.peeks.tick(7.0)
	info.set_classical_peek(false)
	info.set_modern_mode(false)

	var console: ConsolePanel = app.console
	console_link_checks()
	var linked_hits: Array = []
	console.link_clicked.connect(func(k: String, p: String) -> void: linked_hits.append([k, p]))
	var linked_line: String = ConsolePanel.linkify_bbcode("*Kili* whispers: check News of Arda and FAQ today")
	check("[url=tell:Kili]*Kili*[/url]" in linked_line and "[url=reader:news]News of Arda[/url]" in linked_line
		and "[url=reader:faq]FAQ[/url]" in linked_line,
		"ConsolePanel.linkify_bbcode wraps tell, News of Arda and FAQ: %s" % linked_line)
	console.transcript.meta_clicked.emit("tell:Kili")
	check(linked_hits.size() == 1 and linked_hits[0] == ["tell", "Kili"], "clicking link emits link_clicked")

	console.use_log(true)
	var e0 := {"seq": 9, "plain": "A gull cries overhead.", "text": "A gull cries overhead.", "source": "mud", "priority": 2, "route": "log"}
	var e1 := {"seq": 10, "plain": "An orc arrives from the east.", "text": "An orc arrives from the east.", "source": "mud", "priority": 2, "route": "log"}
	console.write_log("A gull cries overhead.", e0)
	console.write_log("An orc arrives from the east.", e1)
	await settle(2)
	console.write_log("An orc arrives from the east.", e1.duplicate())
	console.write_log("An orc arrives from the east.", e1.duplicate())
	await settle(2)
	var log_lines: PackedStringArray = console.lines_of("log")
	var rendered: String = console.transcript.get_parsed_text()
	check(not log_lines.is_empty() and "×3" in log_lines[log_lines.size() - 1],
		"repeated Log lines collapse subtly with ×N badge: %s" % [log_lines[log_lines.size() - 1] if not log_lines.is_empty() else ""])
	check(console.transcript.get_paragraph_count() == log_lines.size(),
		"collapsed Log keeps exact paragraph count: %d vs %d" % [console.transcript.get_paragraph_count(), log_lines.size()])
	check("A gull cries overhead." in rendered and "×3" in rendered,
		"collapsed Log keeps earlier line and ×3 badge: %s" % [rendered])
	check(console.edited_of("log"),
		"collapsed Log repeat updates incrementally via render_new")

	var usual_scrollback: int = console.scrollback_lines
	var short_scrollback: int = 8
	var last_seq: int = 100 + short_scrollback + ConsoleLines.SPARE + 5
	console.scrollback_lines = short_scrollback
	for seq: int in range(100, last_seq + 1):
		var words: String = "Line %d of a long log." % seq
		console.write_log(words, {"seq": seq, "plain": words, "text": words, "source": "mud", "priority": 2, "route": "log"})
	var capped: PackedStringArray = console.lines_of("log")
	var entries: int = console.log_entries.size()
	check(capped.size() == short_scrollback and ("Line %d of" % last_seq) in capped[capped.size() - 1]
		and entries >= short_scrollback and entries <= short_scrollback + ConsoleLines.SPARE
		and int(console.log_entries[entries - 1]["seq"]) == last_seq,
		"at the scrollback's cap the last entry is the last line's and the spare entries stay bounded: %d lines, %d entries" % [capped.size(), entries])
	console.scrollback_lines = usual_scrollback
	await settle(2)

	console.use_log(false)
	console.write("Galadriel arrives from the west.\n")
	await settle(2)
	var main_entry: Dictionary = console.main_entry_at(Vector2(10.0, 10.0), console.transcript)
	check(not main_entry.is_empty(), "Transcript line lookup resolves entry for LogMenu")

	var lm: LogMenu = app.session_controller.log_menu
	lm.fill({"plain": "Unread posts on News of Arda", "text": "Unread posts on News of Arda"})
	check(lm.get_item_index(LogMenu.CONTEXT_ACTION) >= 0 and lm.get_item_text(lm.get_item_index(LogMenu.CONTEXT_ACTION)) == "Open News of Arda",
		"LogMenu exposes contextual reader action")

func place_art_checks(app: MapExplorer) -> void:
	var pa: PlaceArt = app.hud.info.place_art
	var all_rooms: Dictionary = pa.all_curated_rooms()
	check(not all_rooms.is_empty(), "room artwork is available")
	if all_rooms.is_empty():
		return
	var room_id: String = all_rooms.keys()[0]
	var room_art := pa.for_room(room_id)
	var painting: Texture2D = pa.load_texture(room_art)
	check(painting != null, "PlaceArt resolves and loads the room painting")
	var info: InfoBar = app.hud.info
	info.show_place_art(room_art)
	await settle(2)
	var thumb: Rect2 = info.art_thumb.get_global_rect()
	var corner: Rect2 = app.hud.minimap.get_global_rect()
	var clock: Rect2 = app.hud.map_clock.get_global_rect()
	check(info.art_thumb.is_visible_in_tree() and is_equal_approx(thumb.end.x, corner.end.x)
		and clock.position.y >= corner.end.y and is_equal_approx(thumb.position.y, clock.end.y + Hud.MARGIN),
		"artwork stands at the right edge, under the clock, which is under the minimap: %s, %s, %s" % [thumb, clock, corner])
	info.show_art_preview()
	check(info.art_preview.visible, "hovering art_thumb displays floating preview card")
	info.hide_art_preview()
	info.art_thumb.pressed.emit()
	await settle(2)
	check(info.details.lightbox_visible(), "the artwork shortcut opens the lightbox")
	info.details.dismiss()
	info.show_place_art({})
	check(not info.art_thumb.visible, "rooms without artwork have no thumbnail")

	var dossier: Dictionary = info.basic_dossier()
	dossier["art"] = room_art
	info.open_details_for(dossier)
	await settle(2)
	var hero: Node = info.details.groups.find_child("PlaceArtHero", true, false)
	check(hero != null, "RoomDetailsWindow renders Hero Banner when room artwork exists")
	info.details.open_art_lightbox(TypedRead.dict(info.details.dossier, "art"))
	await settle(2)
	check(info.details.lightbox_visible(), "RoomDetailsWindow opens Place Art Lightbox")
	check(info.details.dismiss() and not info.details.lightbox_visible(), "Escape/dismiss closes Lightbox before details window")
	info.details.dismiss()
	info.show_place_art({})

	var map := MapCatalogue.new()
	map.index_room({"room_id": room_id, "server_id": "801234", "name": "Hall",
		"map_position_enu": [0, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	map.index_room({"room_id": "9999999", "server_id": "801236", "name": "Hillside",
		"map_position_enu": [1, 0, 0], "fields": {"terrain": ["FIELD"], "area": ["Green Hills"]}, "exits": {}})
	bake_made_up(map)
	app.catalogue = map
	app.window.catalogue = map
	app.window.exit_lines.use_map(map, app.overlay)
	var region := PaintedRegion.new()
	region.picture = painting
	app.zones.book = region
	var book := PlaceBook.new()
	book.register({"slug": "inn", "name": "The Inn", "rooms": [RoomKey.server("801234")], "image": "res://inn.webp", "text": ["A warm fire."]})
	book.register({"slug": "court", "name": "The Court", "rooms": [RoomKey.server("801235")], "image": "res://court.webp", "text": ["An open sky."]})
	var waiting: Array[Callable] = []
	book.loader = func(_path: String, callback: Callable) -> void: waiting.append(callback)
	app.zones.places = book
	app.body_view.view(room_id)
	app.body_view.stand(room_id)
	app.body_view.confirm_body(true)
	app.update_room_details()
	check(app.hud.place_slug == "inn" and not info.art_thumb.visible and not waiting.is_empty(),
		"mapped place requests its own painting even in a room with artwork")
	if waiting.is_empty():
		return
	waiting[0].call(painting)
	check(info.art_thumb.visible and info.art_thumb_tex.texture == painting and info.art_preview_title.text == "The Inn",
		"the place painting and title appear together")
	info.art_thumb.pressed.emit()
	check(app.zones.place_card.visible and app.zones.place_card.zone == "inn" and not info.details.lightbox_visible(),
		"the current painting opens Place lore")
	app.zones.place_card.dismiss()
	info.open_details()
	check(TypedRead.text(TypedRead.dict(info.details.dossier, "art"), "image") == TypedRead.text(room_art, "image"),
		"room details retain the dedicated room artwork")
	info.details.dismiss()
	info.show_art_preview()
	app.show_mume_room({"id": 801235, "name": "Courtyard"})
	check(app.hud.place_slug == "court" and not info.art_thumb.visible and not info.art_preview.visible and info.art_thumb_tex.texture == null,
		"a live room clears the old painting while awaiting the new one")
	app.show_mume_room({"name": "Unknown"})
	check(waiting.size() == 2, "the live place resolves by server id")
	if waiting.size() == 2:
		waiting[1].call(painting)
	check(app.hud.place_slug.is_empty() and not app.hud.place_button.visible and not info.art_thumb.visible and info.art_thumb_tex.texture == null,
		"late place artwork cannot restore the thumbnail in an unidentified live room")
	app.show_mume_room({"id": 801235, "name": "Courtyard"})
	check(info.art_thumb.visible and info.art_preview_title.text == "The Court",
		"the live place reuses its own completed painting")
	waiting.clear()
	app.body_view.view("9999999")
	app.body_view.stand("9999999")
	app.update_room_details()
	check(app.hud.place_slug.is_empty() and not app.hud.place_button.visible and info.art_thumb.visible
		and info.art_preview_title.text == "Green hills" and info.art_thumb_tex.texture == painting,
		"leaving a place restores the current region's painting")
	app.show_card("", "")
	check(app.hud.place_slug.is_empty() and not info.art_thumb.visible, "leaving the map clears the current place")
