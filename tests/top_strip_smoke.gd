# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(2560, 1440)]

var failed: bool = false
var presses: Array[int] = [0]
var sound_path: String = test_path("top_strip_sound.cfg")

func lone_mark(label: String, wide: float) -> Label:
	var mark := Label.new()
	mark.name = label
	mark.text = label
	mark.custom_minimum_size.x = wide
	return mark

func click_on(link: LinkStatus) -> void:
	link.press()

func order_holds(rects: Array[Rect2]) -> bool:
	for index: int in range(rects.size() - 1):
		if rects[index].end.x > rects[index + 1].position.x + 0.5:
			return false
	return true

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	hud.bind_sound(SoundSettings.new(sound_path, false))
	var clock := WorldClock.new()
	hud.add_child(clock)
	hud.bind_clock(clock)
	var examine: Label = lone_mark("Examine", 90.0)
	var fps: Label = lone_mark("FPS", 100.0)
	hud.attach_capture_mark(examine, TopStrip.Mark.EXAMINE)
	hud.attach_capture_mark(fps, TopStrip.Mark.FPS)
	var stats: FrameStats = FrameStats.attach(hud)
	stats.visible = false
	hud.transcript_chip.text = "Transcript"
	hud.transcript_chip.visible = true
	hud.minimap.visible = true
	for size: Vector2i in SIZES:
		root.size = size
		await settle(3)
		hud.layout(Vector2(size))
		await settle(2)
		var said: String = "%dx%d" % [size.x, size.y]
		var screen := Vector2(size)
		var strip: Rect2 = hud.top_strip.get_rect()
		var gear: Rect2 = hud.menu.menu_button.get_global_rect()
		var rects: Array[Rect2] = []
		var strip_row: TopStrip = hud.top_strip
		for part: Control in [hud.transcript_chip, hud.sound_strip, strip_row.sound_rule, examine, strip_row.marks_rule, fps, strip_row.fps_rule,
				hud.ping_field, hud.link, strip_row.link_rule, hud.menu.report_button, hud.menu.menu_button]:
			check(part.is_visible_in_tree(), "%s: %s is shown" % [said, part.name])
			rects.append(part.get_global_rect())
		check(order_holds(rects),
			"%s: transcript chip outside the strip; then music, a line, examine, a line, FPS, a line, ping and link mark, a line, report flag and gear: %s" % [said, rects])
		check(hud.transcript_chip.get_global_rect().end.x <= strip.position.x, "%s: the transcript chip stands outside the strip" % said)
		check(absf(strip.end.x - (screen.x - Hud.EDGE_PAD)) < 0.5 and absf(gear.end.x - strip.end.x) < 0.5 and absf(strip.position.y - TopStrip.TOP) < 0.5,
			"%s: the strip on the window's right and top edge, the gear in its corner: %s, %s" % [said, strip, gear])
		check(not strip.has_point(Vector2(screen.x * 0.5, strip.get_center().y)) and strip.position.x > screen.x * 0.4,
			"%s: nothing of the strip stands at the top centre: %s" % [said, strip])
		var frame: Rect2 = hud.frame.get_global_rect()
		var map: Rect2 = hud.map_corner
		var notices: Rect2 = hud.highlight_notice.get_global_rect()
		var group: Rect2 = hud.group_rect()
		check(not strip.intersects(frame) and not strip.intersects(map) and not strip.intersects(hud.info.get_global_rect())
			and not strip.intersects(notices) and not strip.intersects(group) and not strip.intersects(hud.status_corner.words_rect()),
			"%s: the strip overlaps no frame, minimap, room card, notice, group or status corner: %s" % [said, strip])
		check(strip.position.x >= frame.end.x + Hud.EDGE_PAD - 0.5 and strip.end.y <= map.position.y,
			"%s: the strip clears the player's frame and stands above the minimap" % said)
		for tip_owner: Control in [hud.menu.menu_button, hud.menu.report_button, hud.menu.search_button, hud.menu.grid_button, hud.link, hud.ping_field]:
			check(not tip_owner.tooltip_text.is_empty(), "%s: %s names itself in a tooltip" % [said, tip_owner.name])

		var before: Array[float] = []
		var held: Array[Control] = [hud.ping_field, hud.link, hud.menu.report_button, hud.menu.menu_button]
		for part: Control in held:
			before.append(part.get_global_rect().position.x)
		var fps_before: float = fps.get_global_rect().position.x
		fps.custom_minimum_size.x += 48.0
		await settle(3)
		hud.layout(screen)
		await settle(2)
		var moved: PackedStringArray = []
		for index: int in held.size():
			if absf(held[index].get_global_rect().position.x - before[index]) > 0.5:
				moved.append(str(held[index].name))
		check(moved.is_empty() and fps.get_global_rect().position.x < fps_before - 40.0,
			"%s: the ping and the buttons keep their place when the FPS part grows, which grows to the left: %s" % [said, moved])
		fps.custom_minimum_size.x -= 48.0
		await settle(3)
		hud.layout(screen)
		await settle(2)
		strip = hud.top_strip.get_rect()
		hud.layout(screen)
		await settle(2)
		check(is_equal_approx(hud.under_map(), hud.map_clock.get_global_rect().end.y), "%s: with only the clock under the minimap no room is kept for more" % said)
		hud.info.art_thumb.visible = true
		hud.layout(screen)
		await settle(2)
		var picture: Rect2 = hud.art_corner.get_global_rect()
		var find: Rect2 = hud.menu.search_button.get_global_rect()
		var grid: Rect2 = hud.menu.grid_button.get_global_rect()
		map = hud.map_corner
		var row: Rect2 = hud.map_row.get_global_rect()
		check(absf(picture.end.x - map.end.x) < 0.5 and absf(row.position.y - (hud.map_clock.get_global_rect().end.y + Hud.MARGIN)) < 0.5 and absf(picture.position.y - row.position.y) < 0.5,
			"%s: the place picture under the clock at the minimap's right edge: %s %s" % [said, picture, map])
		check(map.encloses(find) and map.encloses(grid) and absf(find.get_center().x - hud.menu.menu_button.get_global_rect().get_center().x + hud.strip_reserve()) < 0.5
			and absf(find.position.y - map.position.y) < 0.5 and grid.end.x <= find.position.x + 0.5 and not hud.map_tools.get_global_rect().intersects(hud.compass.get_global_rect()),
			"%s: Find right below the gear with the room grid beside it, in the minimap's upper right corner, clear of the compass: %s %s %s" % [said, grid, find, map])
		check(not row.intersects(map) and not row.intersects(hud.status_corner.words_rect()) and not row.intersects(strip),
			"%s: the row overlaps no minimap, status corner or strip" % said)
		hud.grounds.refresh()
		var beside := Vector2(map.position.x - HudCorners.MAP_TAIL.x - 4.0, map.get_center().y)
		check(hud.grounds.alpha_at(beside) == 0.0 and hud.grounds.alpha_at(map.get_center()) > 0.0,
			"%s: beside the minimap there is no dark ground, over it there is" % said)
		var time: Rect2 = hud.map_clock.get_global_rect()
		check(hud.map_clock.is_visible_in_tree() and not map.intersects(time) and absf(time.position.y - map.end.y - HudStyle.GAP_ROW) < 0.5,
			"%s: the clock right under the minimap, clear of the map: %s, %s" % [said, time, map])
		hud.info.art_thumb.visible = false
		hud.minimap.visible = false
		hud.layout(screen)
		await settle(2)
		check(not hud.menu.search_button.is_visible_in_tree() and not hud.menu.grid_button.is_visible_in_tree(),
			"%s: Find and the room grid go with the minimap" % said)
		check(clock_under_strip(hud), "%s: with no minimap the clock stands under the strip at the right edge" % said)
		hud.minimap.visible = true
		hud.set_map_large(true)
		await settle(2)
		check(not hud.menu.search_button.is_visible_in_tree() and not hud.menu.grid_button.is_visible_in_tree(),
			"%s: and under the large map" % said)
		check(clock_under_strip(hud), "%s: with the large map the clock stands under the strip at the right edge" % said)
		hud.set_map_large(false)
		await settle(2)
		check(hud.menu.search_button.is_visible_in_tree() and hud.menu.grid_button.is_visible_in_tree(), "%s: and are back with the minimap" % said)
	await link_clicks(hud)
	hud.queue_free()
	await settle()
	await real_strip()
	if not failed:
		print("PASS: one strip along the top right edge with two steady explained fields" \
			+ ", the clock under the minimap, the room grid and Find in the minimap's upper right corner, a link mark that never drops the link by itself")
	end_test(1 if failed else 0)

func clock_under_strip(hud: Hud) -> bool:
	var time: Rect2 = hud.map_clock.get_global_rect()
	return hud.map_clock.is_visible_in_tree() and time.position.y >= hud.top_strip.get_rect().end.y \
		and absf(time.end.x - (hud.right_edge(hud.screen))) < 0.5

func press_at(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)

func real_strip() -> void:
	var screen := Vector2i(1920, 1080)
	root.size = screen
	var hud := Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [] as Array[Control])
	hud.bind_sound(SoundSettings.new(sound_path, false))
	hud.attach_capture_mark(MarkButton.new(&"eye"), TopStrip.Mark.EXAMINE)
	var stats: FrameStats = FrameStats.attach(hud)
	stats.visible = true
	stats.set_process(false)
	var quality: LinkQuality = hud.link.quality
	quality.set_process(false)
	hud.link.show_state("connected", "connected", "driving")
	await settle(3)
	hud.layout(Vector2(screen))
	await settle(2)
	var ping: PingField = hud.ping_field
	var widths := Vector3(stats.size.x, ping.size.x, hud.top_strip.size.x)
	check(hud.top_strip.size.x <= Minimap.default_side(screen.y), "at 1080 the strip is no wider than the default minimap: %.1f of %.1f"
		% [hud.top_strip.size.x, Minimap.default_side(screen.y)])
	check(hud.top_strip.size.x <= Minimap.default_side(720.0), "at 720 the strip is no wider than the default minimap: %.1f of %.1f"
		% [hud.top_strip.size.x, Minimap.default_side(720.0)])
	check(stats.card_layer.layer > hud.top.layer and ping.card_layer.layer > hud.top.layer,
		"explanation panels draw above the minimap and compass")

	var steady: Array[Vector2] = []
	for index: int in 100:
		steady.append(Vector2(index, 50.0 if index >= 98 else 10.0))
	stats.show_frames(steady, {})
	check(stats.rows == PackedStringArray(["93 fps", "50 ms"]), "average FPS, and the time 99 of 100 frames stay under: %s" % stats.rows)
	var delays: DelayField = stats.delay_field
	check(delays.visible and delays.get_index() == stats.get_index() + 1, "the delays stand right of the FPS")
	var delay_width: float = delays.size.x
	var meter := DelayMeter.new()
	delays.show_delays(meter, 0)
	check(delays.rows == PackedStringArray(["↑—", "↓—"]), "nothing measured: dashes: %s" % delays.rows)
	meter.add(DelayMeter.SEND, 12000, 1000)
	meter.add(DelayMeter.TEXT, 5000000, 1000)
	delays.show_delays(meter, 2000)
	await settle(2)
	check(delays.rows == PackedStringArray(["↑12", "↓999"]) and is_equal_approx(delays.size.x, delay_width),
		"key to sent over text to drawn, capped, in one width: %s" % delays.rows)
	stats.toggle()
	check(not delays.visible, "the delays hide with the FPS")
	stats.toggle()
	check(delays.visible, "and come back with it")
	await settle(2)
	var quick: Array[Vector2] = [Vector2(0.0, 0.001)]
	var stuck: Array[Vector2] = [Vector2(0.0, 5000.0)]
	for frames: Array[Vector2] in [quick, stuck]:
		stats.show_frames(frames, {})
		await settle(2)
		check(Vector3(stats.size.x, ping.size.x, hud.top_strip.size.x).is_equal_approx(widths), "the FPS field keeps its width: %s" % stats.rows)
	check(stats.rows[1] == "999 ms" and stats.inks[1] == &"warning", "an absurd frame time is capped, in the warning colour: %s" % stats.rows)

	quality.take(45.0)
	check(ping.rows == PackedStringArray(["45 ms", "0%"]), "ping and loss: %s" % ping.rows)
	quality.take(99999.0)
	await settle(2)
	check(ping.rows[0] == "999 ms" and Vector3(stats.size.x, ping.size.x, hud.top_strip.size.x).is_equal_approx(widths),
		"the ping field is capped and keeps its width: %s" % ping.rows)
	for lost: int in range(LinkQuality.SILENT_AFTER):
		quality.take(LinkQuality.BLOCKED)
	await settle(2)
	check(ping.rows == PackedStringArray(["no", "reply"]) and ping.inks[0] == &"danger" and ping.tooltip_text.contains("may be lost")
		and Vector3(stats.size.x, ping.size.x, hud.top_strip.size.x).is_equal_approx(widths),
		"nothing answers any more: said in red in the same width: %s" % ping.rows)
	hud.link.show_state("disconnected")
	await settle(2)
	check(ping.rows == PackedStringArray(["— ms", "— %"]) and Vector3(stats.size.x, ping.size.x, hud.top_strip.size.x).is_equal_approx(widths),
		"offline: dashes in the same width: %s" % ping.rows)

	stats.show_frames(steady, {})
	check(stats.tooltip_text.contains("99% 50.0") and stats.tooltip_text.contains("median 10.0") and stats.tooltip_text.contains("Key or click → sent"),
		"hovering explains the frame times: %s" % stats.tooltip_text)
	press_at(stats.get_global_rect().get_center())
	await settle(2)
	check(stats.card.visible and stats.card_words.text == stats.tooltip_text, "a click opens the same words as a panel")
	stats.show_frames(quick, {})
	check(stats.card.visible and stats.card_words.text.contains("max 0.0"), "the open panel keeps updating: %s" % stats.card_words.text)
	press_at(stats.get_global_rect().get_center())
	await settle(2)
	check(not stats.card.visible, "a second click closes it")
	for card: PinnedCard in [stats.card_layer, hud.map_clock.card]:
		card.toggle()
		await settle(2)
		check(card.panel.visible and DialogStack.close_top(root.get_tree()) and not card.panel.visible,
			"Close dialog closes the card beside %s" % card.anchor.name)
	press_at(ping.get_global_rect().get_center())
	await settle(2)
	check(ping.card.visible and ping.card_words.text == ping.tooltip_text, "a click on the ping field opens the same figures")
	press_at(Vector2(screen) * 0.5)
	await settle(2)
	check(not ping.card.visible, "a click elsewhere closes it")
	hud.queue_free()
	await settle()

func link_clicks(hud: Hud) -> void:
	var link: LinkStatus = hud.link
	presses[0] = 0
	link.pressed.connect(func() -> void: presses[0] += 1)
	link.show_state("disconnected")
	click_on(link)
	check(presses[0] == 1 and not link.menu.visible, "disconnected: a click connects at once")
	var held: Array[bool] = [false]
	link.waiting = func() -> bool: return held[0]
	var hold := func() -> void: held[0] = true
	link.pressed.connect(hold)
	click_on(link)
	link.pressed.disconnect(hold)
	check(presses[0] == 2 and link.tooltip_text.ends_with(LinkStatus.CANCEL_WORDS), "a click that starts a waiting connection says at once that a click cancels it")
	presses[0] = 1
	link.waiting = func() -> bool: return true
	click_on(link)
	check(presses[0] == 2 and not link.menu.visible, "waiting for a held connection: a click cancels it at once")
	link.show_state("connecting")
	click_on(link)
	check(presses[0] == 3 and not link.menu.visible, "a connection waiting to open is cancelled at once, too")
	link.waiting = Callable()
	link.show_state("connecting")
	await offers_disconnect(link, "connecting")
	link.show_state("connected", "connected", "driving")
	await offers_disconnect(link, "connected")
	await settle(2)
	click_on(link)
	await settle(2)
	var before_drop: int = presses[0]
	check(link.menu.visible, "the offer is open")
	link.show_state("disconnected")
	check(not link.menu.visible and presses[0] == before_drop, "the link ends while the offer is open: the offer goes, so it can't connect")
	check(link.tooltip_text.begins_with(link.words()) and link.tooltip_text.ends_with(LinkStatus.CLICK_WORDS),
		"the tooltip says the words, then what a click does: %s" % link.tooltip_text)

func offers_disconnect(link: LinkStatus, state: String) -> void:
	link.menu.hide()
	await settle(2)
	var before: int = presses[0]
	click_on(link)
	await settle(2)
	check(presses[0] == before and link.menu.visible and link.tooltip_text.ends_with(LinkStatus.OFFER_WORDS),
		"%s: a click only offers Disconnect and does not drop the link" % state)
	link.menu.id_pressed.emit(0)
	check(presses[0] == before + 1, "%s: Disconnect is what runs it" % state)
	link.menu.hide()
