# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(2560, 1440)]
const SOUND_PATH: String = "user://top_strip_sound_test.cfg"

var failed: bool = false
var presses: Array[int] = [0]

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
	hud.bind_sound(SoundSettings.new(SOUND_PATH, false))
	var clock := WorldClock.new()
	hud.add_child(clock)
	hud.bind_clock(clock)
	var examine: Label = lone_mark("Examine", 90.0)
	var capture: Label = lone_mark("Capture", 70.0)
	var fps: Label = lone_mark("FPS", 100.0)
	hud.attach_capture_mark(examine, TopStrip.Mark.EXAMINE)
	hud.attach_capture_mark(capture, TopStrip.Mark.CAPTURE)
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
		for part: Control in [hud.sound_strip, hud.transcript_chip, capture, fps, examine, hud.game_clock, hud.link, hud.menu.report_button, hud.menu.menu_button]:
			rects.append(part.get_global_rect())
		check(order_holds(rects), "%s: music, transcript chip, capture, FPS, examine, time, link mark, report flag, gear, left to right: %s" % [said, rects])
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
		for tip_owner: Control in [hud.menu.menu_button, hud.menu.report_button, hud.menu.search_button, hud.menu.grid_button, hud.link]:
			check(not tip_owner.tooltip_text.is_empty(), "%s: %s names itself in a tooltip" % [said, tip_owner.name])

		var before: Array[float] = []
		var held: Array[Control] = [hud.game_clock, hud.link, hud.menu.report_button, hud.menu.menu_button]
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
			"%s: the time and the buttons keep their place when the FPS text grows, which grows to the left: %s" % [said, moved])
		fps.custom_minimum_size.x -= 48.0
		await settle(3)
		hud.layout(screen)
		await settle(2)
		strip = hud.top_strip.get_rect()
		check(stats.fits("60 fps") and not stats.fits("W".repeat(size.x)),
			"%s: the FPS text is held back where it would run into the player's frame" % said)
		check(hud.top_strip.has_room(strip.position.x - hud.top_strip.left_limit - 1.0) and not hud.top_strip.has_room(screen.x),
			"%s: the strip knows how much room it has to the left" % said)

		hud.layout(screen)
		await settle(2)
		check(is_equal_approx(hud.under_map(), map.end.y), "%s: with nothing under the minimap no room is kept for its row" % said)
		hud.info.art_thumb.visible = true
		hud.layout(screen)
		await settle(2)
		var picture: Rect2 = hud.art_corner.get_global_rect()
		var find: Rect2 = hud.menu.search_button.get_global_rect()
		var grid: Rect2 = hud.menu.grid_button.get_global_rect()
		map = hud.map_corner
		var row: Rect2 = hud.map_row.get_global_rect()
		check(absf(picture.end.x - map.end.x) < 0.5 and absf(row.position.y - (map.end.y + Hud.MARGIN)) < 0.5 and absf(picture.position.y - row.position.y) < 0.5,
			"%s: the place picture under the minimap's right corner: %s %s" % [said, picture, map])
		check(map.encloses(find) and map.encloses(grid) and absf(find.get_center().x - hud.menu.menu_button.get_global_rect().get_center().x) < 0.5
			and absf(find.position.y - map.position.y) < 0.5 and grid.end.x <= find.position.x + 0.5 and not hud.map_tools.get_global_rect().intersects(hud.compass.get_global_rect()),
			"%s: Find right below the gear with the room grid beside it, in the minimap's upper right corner, clear of the compass: %s %s %s" % [said, grid, find, map])
		check(not row.intersects(map) and not row.intersects(hud.status_corner.words_rect()) and not row.intersects(strip),
			"%s: the row overlaps no minimap, status corner or strip" % said)
		hud.grounds.refresh()
		var beside := Vector2(map.position.x - HudCorners.MAP_TAIL.x - 4.0, map.get_center().y)
		check(strip.position.x < beside.x and hud.grounds.alpha_at(beside) == 0.0 and hud.grounds.alpha_at(map.get_center()) > 0.0,
			"%s: the dark ground is as wide as the strip only behind the strip, below it as wide as the minimap" % said)
		hud.info.art_thumb.visible = false
		hud.minimap.visible = false
		hud.layout(screen)
		await settle(2)
		check(not hud.menu.search_button.is_visible_in_tree() and not hud.menu.grid_button.is_visible_in_tree(),
			"%s: Find and the room grid go with the minimap" % said)
		hud.minimap.visible = true
		hud.set_map_large(true)
		await settle(2)
		check(not hud.menu.search_button.is_visible_in_tree() and not hud.menu.grid_button.is_visible_in_tree(),
			"%s: and under the large map" % said)
		hud.set_map_large(false)
		await settle(2)
		check(hud.menu.search_button.is_visible_in_tree() and hud.menu.grid_button.is_visible_in_tree(), "%s: and are back with the minimap" % said)
	await link_clicks(hud)
	hud.queue_free()
	await settle()
	if not failed:
		print("PASS: one strip along the top right edge, the room grid and Find in the minimap's upper right corner, a link mark that never drops the link by itself")
	end_test(1 if failed else 0)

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
