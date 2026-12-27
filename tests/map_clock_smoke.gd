# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(2560, 1440)]
const FRAME: String = "res://tests/fixtures/protocol_frames/MMapper.Time.State.json"

var failed: bool = false
var reached_map: Array[int] = [0]

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	var hud := Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [] as Array[Control])
	var clock := WorldClock.new()
	clock.set_process(false)
	hud.add_child(clock)
	hud.bind_clock(clock)
	hud.minimap.visible = true
	for part: Node in [hud.minimap] + hud.minimap.find_children("*", "Control", true, false):
		(part as Control).gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton:
				reached_map[0] += 1)
	for screen: Vector2i in SIZES:
		await stands_clear(hud, screen)
	says_what_is_unknown(hud, clock)
	says_what_is_known(hud, clock)
	hud.queue_free()
	await settle()
	if not failed:
		print("PASS: the clock stands clear of the minimap, takes the mouse itself, and its card says the date, the light, the months and the moon")
	end_test(1 if failed else 0)

func card_of(hud: Hud) -> Control:
	return hud.find_child("ClockCard", true, false) as Control

func stands_clear(hud: Hud, screen: Vector2i) -> void:
	var said: String = "%dx%d" % [screen.x, screen.y]
	root.size = screen
	await settle(3)
	for picture: bool in [true, false]:
		hud.info.art_thumb.visible = picture
		hud.layout(Vector2(screen))
		await settle(2)
		var time: Rect2 = hud.map_clock.get_global_rect()
		check(hud.map_clock.is_visible_in_tree() and not time.intersects(hud.map_corner), "%s: the clock stands outside the map: %s, %s" % [said, time, hud.map_corner])
		check(absf(time.position.y - hud.map_corner.end.y) <= HudStyle.GAP and time.end.x <= screen.x and time.position.x >= hud.map_corner.position.x,
			"%s: and right beside it: %s, %s" % [said, time, hud.map_corner])
		check(not time.intersects(hud.status_corner.words_rect()) and (not picture or not time.intersects(hud.art_corner.get_global_rect())),
			"%s: over neither the place picture nor the status corner: %s" % [said, time])
	var middle: Vector2 = hud.map_clock.get_global_rect().get_center()
	move_to(middle)
	await settle(2)
	check(root.gui_get_hovered_control() == hud.map_clock, "%s: the pointer finds the clock, not what is behind it: %s" % [said, root.gui_get_hovered_control()])
	check(not hud.map_clock.get_tooltip(Vector2.ZERO).is_empty(), "%s: hovering it gives a tooltip" % said)
	reached_map[0] = 0
	press_at(middle)
	await settle(2)
	check(reached_map[0] == 0, "%s: a click on the clock never reaches the map: %d" % [said, reached_map[0]])
	var card: Control = card_of(hud)
	check(card != null and card.is_visible_in_tree(), "%s: a click opens the card" % said)
	if card == null:
		return
	var rect: Rect2 = card.get_global_rect()
	check(Rect2(Vector2.ZERO, Vector2(screen)).encloses(rect), "%s: the whole card is on the screen: %s" % [said, rect])
	check(not rect.intersects(hud.info.get_global_rect()) and not rect.intersects(hud.map_corner) and not rect.intersects(hud.map_clock.get_global_rect()),
		"%s: it covers no room panel, map or clock: %s, %s, %s" % [said, rect, hud.info.get_global_rect(), hud.map_corner])
	check(hud.map_clock.get_tooltip(Vector2.ZERO).is_empty(), "%s: no tooltip over the open card" % said)
	press_at(rect.get_center())
	await settle(2)
	check(card.visible and reached_map[0] == 0, "%s: a click on the card keeps it open and stays in it" % said)
	press_at(middle)
	await settle(2)
	check(not card.visible, "%s: a second click closes it" % said)
	press_at(middle)
	await settle(2)
	press_at(Vector2(screen) * 0.5)
	await settle(2)
	check(not card.visible, "%s: and so does a click elsewhere" % said)

func says_what_is_unknown(hud: Hud, clock: WorldClock) -> void:
	var card: Control = card_of(hud)
	if card == null:
		return
	clock.clear()
	check(fact(card, "Date") == "Not known yet" and fact(card, "Time") == "Time unknown", "with no clock neither date nor time is claimed: %s" % words(card))
	for named: String in ["Dawn", "Dusk", "Moon", "Moon rises", "Moon sets"]:
		check(fact(card, named) == "Not known yet", "with no clock %s is not known: %s" % [named, fact(card, named)])
	clock.on_sun("rise")
	check(fact(card, "Time").begins_with("about ") and fact(card, "Dawn") == "Not known yet", "the sun alone gives an hour about, and no month's dawn: %s" % words(card))
	var guess: Dictionary = payload()
	guess["precision"] = "unset"
	clock.on_time(guess)
	check(fact(card, "Date") == "Not known yet" and fact(card, "Moon rises") == "Not known yet", "MMapper's unset clock is a guess and is not told as a date: %s" % words(card))

func says_what_is_known(hud: Hud, clock: WorldClock) -> void:
	var card: Control = card_of(hud)
	if card == null:
		return
	clock.on_time(payload())
	check(fact(card, "Date") == "18 Halimath 3030, summer", "the date: %s" % fact(card, "Date"))
	check(fact(card, "Time") == "15:12 · Day", "the time: %s" % fact(card, "Time"))
	check(fact(card, "Dawn") == "5am, light from 6am" and fact(card, "Dusk") == "9pm, dark from 10pm", "this month's light: %s, %s" % [fact(card, "Dawn"), fact(card, "Dusk")])
	check(fact(card, "Moon") == "Waning gibbous, light 11 of 12, below the horizon", "the moon: %s" % fact(card, "Moon"))
	check(fact(card, "Moon rises") == "About 7pm" and fact(card, "Moon sets") == "About 8am", "six hours either side of its zenith at 1:28am, which comes later each day: %s, %s"
		% [fact(card, "Moon rises"), fact(card, "Moon sets")])
	var shown: PackedStringArray = words(card)
	for month: String in ["Afteryule", "Solmath", "Rethe", "Astron", "Thrimidge", "Forelithe", "Afterlithe", "Wedmath", "Halimath", "Winterfilth", "Blotmath", "Foreyule"]:
		check(month in shown, "the table has %s" % month)

func payload() -> Dictionary:
	var frame: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FRAME))
	return (frame["payload"] as Dictionary).duplicate(true)

func words(card: Control) -> PackedStringArray:
	var found := PackedStringArray()
	for label: Node in card.find_children("*", "Label", true, false):
		found.append((label as Label).text)
	return found

func fact(card: Control, named: String) -> String:
	var shown: PackedStringArray = words(card)
	var at: int = shown.find(named)
	return shown[at + 1] if at >= 0 and at + 1 < shown.size() else ""

func move_to(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	root.push_input(event, true)

func press_at(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)
