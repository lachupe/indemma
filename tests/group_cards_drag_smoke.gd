# tier: fast
extends "res://tests/test_support.gd"

const NAMES: PackedStringArray = ["Frodo", "Sam", "Merry", "Pippin", "Bilbo", "Gandalf"]
const SCREEN := Vector2(1920, 1080)
const RESET_WORDS: String = "Reset place and order"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func pointer(point: Vector2, held: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event)
	await settle(2)

func button(point: Vector2, pressed: bool, which: MouseButton = MOUSE_BUTTON_LEFT, twice: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	event.button_index = which
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and which == MOUSE_BUTTON_LEFT else 0
	event.pressed = pressed
	event.double_click = twice
	Input.parse_input_event(event)
	await settle(2)

func lift(from: Vector2, to: Vector2) -> void:
	await pointer(from)
	await button(from, true)
	await pointer(from.lerp(to, 0.5), true)
	await pointer(to, true)

func drag(from: Vector2, to: Vector2) -> void:
	await lift(from, to)
	await button(to, false)

func members(count: int) -> Array:
	var list: Array = [{"id": 1, "name": "Tester", "type": "you", "mapid": 100}]
	for index: int in range(count):
		list.append({"id": 10 + index, "name": NAMES[index], "type": "ally", "mapid": 100, "hp": 90, "maxhp": 100,
			"mana": 40, "maxmana": 80, "mp": 70, "maxmp": 100, "position": "standing"})
	return list

func middle(cards: GroupFrames, id: int) -> Vector2:
	return cards.item_of(id).get_global_rect().get_center()

func tiers(cards: GroupFrames) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: int in cards.shown:
		out.append(cards.tier_of(id))
	return out

func stands(cards: GroupFrames, at: Vector2) -> bool:
	return cards.global_position.distance_to(at) <= 1.0

func reset_entry(cards: GroupFrames) -> int:
	for index: int in range(cards.menu.item_count):
		if cards.menu.get_item_text(index) == RESET_WORDS:
			return cards.menu.get_item_id(index)
	return -1

func inside(cards: GroupFrames, screen: Vector2) -> bool:
	for id: int in cards.shown:
		if not Rect2(Vector2.ZERO, screen).grow(0.5).encloses(cards.item_of(id).get_global_rect()):
			return false
	return true

func board(group: GroupState, profile: Dictionary) -> Hud:
	var hud := Hud.new()
	root.add_child(hud)
	await settle()
	hud.layout(SCREEN)
	hud.group.open_profile(null, profile)
	hud.group.watch(group)
	await settle()
	return hud

func drag_towards_room_info(hud: Hud) -> void:
	var cards: GroupFrames = hud.group
	var lead: float = GroupButton.ROOM
	var edge: float = hud.room_panel_rect().end.x + lead
	var grab: Vector2 = middle(cards, 10)
	var target := Vector2(20.0, grab.y + 300.0)
	await lift(grab, target)
	check(edge > lead and absf(cards.global_position.x - edge) <= 1.0 and cards.group_button.get_global_rect().position.x >= hud.room_panel_rect().end.x - 1.0,
		"dragged towards Room Info, the block and its Group button stop at its edge: %s, edge %s" % [cards.global_position, edge])
	await button(target, false)
	check(absf(cards.global_position.x - edge) <= 1.0, "and stands there when let go: %s" % cards.global_position)
	var place: Vector2 = cards.global_position
	hud.resize_room(Vector2(edge + 80.0, 0.0), Vector2(1.0, 0.0))
	await settle()
	var wider: float = hud.room_panel_rect().end.x + lead
	check(wider > edge + 40.0 and absf(cards.global_position.x - wider) <= 1.0 and absf(cards.global_position.y - place.y) <= 1.0,
		"a wider Room Info moves the block to its new edge, at the same height: %s, edge %s" % [cards.global_position, wider])
	hud.resize_room(Vector2(edge - lead, 0.0), Vector2(1.0, 0.0))
	await settle()
	check(stands(cards, place), "and a narrow one again gives it its place back: %s, was %s" % [cards.global_position, place])

func kept_under_hidden_room_info(hud: Hud, file: Dictionary) -> void:
	var cards: GroupFrames = hud.group
	var under := Vector2(100.0, 500.0)
	var kept: Dictionary = file.duplicate(true)
	kept["windows"] = {WindowFrame.key_of(cards): [under.x, under.y, cards.size.x, cards.size.y]}
	kept["transcript_full"] = true
	hud.restore_settings(kept)
	for time: int in range(2):
		hud.set_view_mode("transcript")
		hud.layout(SCREEN)
		await settle()
		check(not hud.room_panel_rect().has_area() and stands(cards, under), "with Room Info hidden the block stands where it was left: %s" % cards.global_position)
		var at_avatar: Vector2 = cards.inside(Vector2(under.x, hud.frame.position.y))
		check(at_avatar.x - GroupButton.ROOM >= hud.frame.get_rect().end.x - 1.0, "the block and Group button still avoid the avatar at its height")
		check(WindowFrame.rect_of(cards).position == under, "temporary obstructions never replace the saved place")
		hud.set_view_mode("log")
		hud.layout(SCREEN)
		await settle()
		var edge: float = hud.room_panel_rect().end.x + GroupButton.ROOM
		check(edge > under.x and stands(cards, Vector2(edge, under.y)) and inside(cards, SCREEN),
			"Room Info shown again only moves it aside, whole and at the same height: %s, edge %s" % [cards.global_position, edge])

func run() -> void:
	root.size = Vector2i(SCREEN)
	var group := GroupState.new()
	root.add_child(group)
	var profile: Dictionary = {}
	var hud: Hud = await board(group, profile)
	var cards: GroupFrames = hud.group
	WindowFrame.keep(cards, Rect2(SCREEN, cards.size))
	hud.layout(SCREEN)
	await settle()
	check(cards.shown.is_empty() and Rect2(Vector2.ZERO, SCREEN).encloses(cards.group_button.get_global_rect()),
		"with no members, a saved place near the bottom keeps the whole Group button on screen")
	cards.put_back()
	await settle()
	var chars := RoomChars.new()
	root.add_child(chars)
	var targets := TargetState.new()
	targets.chars = chars
	cards.bind_fight(targets)
	var saves: Array[int] = [0]
	hud.windows_resized.connect(func() -> void: saves[0] += 1)
	group.receive("Group.Set", members(6))
	chars.receive("Room.Chars.Set", [{"id": 21, "name": "Frodo", "type": "ally"}, {"id": 22, "name": "Sam", "type": "ally"}])
	await settle()
	var cores: int = tiers(cards).count(GroupView.CORE)
	check(cards.shown == [10, 11, 12, 13, 14, 15] and cores >= 2 and cores < 6,
		"six members in the group's own order, some cards, some small bars: %s %s" % [cards.shown, tiers(cards)])
	var home: Vector2 = cards.global_position
	var windows_top: float = hud.window_top()

	await pointer(middle(cards, 11))
	await button(middle(cards, 11), true)
	await button(middle(cards, 11), false)
	check(targets.selected == 22 and stands(cards, home), "a plain click on Sam's card picks Sam and moves nothing: %d" % targets.selected)
	var assists: Array[String] = []
	cards.assist_requested.connect(func(word: String) -> void: assists.append(word))
	await button(middle(cards, 10), true, MOUSE_BUTTON_LEFT, true)
	await button(middle(cards, 10), false)
	check(targets.selected == 21 and assists.size() == 1, "a double click on Frodo's card picks and assists Frodo: %s" % [assists])
	var grab: Vector2 = middle(cards, 11)
	await drag(grab, grab + Vector2(2.0, 1.0))
	check(targets.selected == 22 and stands(cards, home), "a hand that shakes a little still clicks")

	var by := Vector2(60.0, 420.0)
	grab = middle(cards, 10)
	await lift(grab, grab + by)
	check(stands(cards, home + by), "the block follows the pointer while it is dragged: %s" % cards.global_position)
	await button(grab + by, false)
	check(stands(cards, home + by) and cards.shown == [10, 11, 12, 13, 14, 15],
		"dropped off the cards, the block stands where it was let go, in the same order: %s" % cards.global_position)
	check(targets.selected == 22, "a drag picks nobody")
	check(saves[0] >= 1, "the new place is saved")
	hud.layout(SCREEN)
	group.receive("Group.Update", {"id": 10, "hp": 20})
	await settle()
	check(stands(cards, home + by), "a new layout and the group's news leave it there")
	check(hud.window_top() < windows_top, "windows no longer keep clear of the band the cards left: %s, was %s" % [hud.window_top(), windows_top])

	await drag(middle(cards, 10), middle(cards, 12))
	check(cards.shown == [11, 12, 10, 13, 14, 15] and stands(cards, home + by),
		"Frodo dropped on Merry's card takes that place, the block stays: %s" % [cards.shown])
	await drag(middle(cards, 13), middle(cards, 11))
	check(cards.shown == [13, 11, 12, 10, 14, 15], "Pippin dropped on the first card comes first: %s" % [cards.shown])
	await drag(middle(cards, 15), middle(cards, 11))
	check(cards.shown == [13, 15, 11, 12, 10, 14] and cards.tier_of(15) == GroupView.CORE and tiers(cards).count(GroupView.CORE) == cores,
		"a small bar dropped on a card's place becomes a card, the last card a small bar: %s %s" % [cards.shown, tiers(cards)])
	await drag(middle(cards, 13), middle(cards, 14))
	check(cards.shown.back() == 13 and cards.tier_of(13) == GroupView.SMALL and tiers(cards).count(GroupView.CORE) == cores,
		"and a card dropped on the last small bar becomes the last small bar: %s" % [cards.shown])
	var order: Array[int] = cards.shown.duplicate()

	var from: Vector2 = middle(cards, 15)
	var stood: Vector2 = cards.item_of(15).global_position
	await lift(from, middle(cards, 12))
	check(not cards.item_of(15).global_position.is_equal_approx(stood), "the dragged card is lifted over the others")
	await button(middle(cards, 12), true, MOUSE_BUTTON_RIGHT)
	await button(from, false)
	check(cards.shown == order and cards.item_of(15).global_position.is_equal_approx(stood) and not cards.menu.visible,
		"a right click puts a dragged card back and changes nothing")

	await lift(from, middle(cards, 12))
	group.receive("Group.Remove", 15)
	await settle()
	await button(from, false)
	order.erase(15)
	check(cards.shown == order and stands(cards, home + by), "a member who leaves while dragged ends the drag: %s" % [cards.shown])
	group.receive("Group.Set", members(6))
	await settle()
	check(cards.shown.find(15) == 0, "and comes back to the place kept for them: %s" % [cards.shown])
	order = cards.shown.duplicate()

	var file: Dictionary = JSON.parse_string(JSON.stringify(hud.settings()))
	var kept_profile: Dictionary = JSON.parse_string(JSON.stringify(profile))
	var place: Vector2 = cards.global_position
	hud.queue_free()
	await settle()
	hud = await board(group, kept_profile)
	cards = hud.group
	var unmoved: Dictionary = file.duplicate(true)
	unmoved["windows"] = {}
	hud.restore_settings(unmoved)
	hud.layout(SCREEN)
	await settle()
	home = cards.global_position
	windows_top = hud.window_top()
	hud.restore_settings(file)
	hud.layout(SCREEN)
	await settle()
	check(stands(cards, place) and cards.shown == order,
		"the next start has the place and the order: %s %s" % [cards.global_position, cards.shown])

	var small := Vector2(1280, 800)
	root.size = Vector2i(small)
	hud.layout(small)
	await settle()
	check(inside(cards, small), "on a smaller screen the block is brought inside it: %s" % cards.get_global_rect())
	root.size = Vector2i(SCREEN)
	hud.layout(SCREEN)
	await settle()
	check(stands(cards, place), "and stands where it was left on the larger one")

	await button(middle(cards, 11), true, MOUSE_BUTTON_RIGHT)
	var entry: int = reset_entry(cards)
	check(entry >= 0, "a card's menu offers to reset the place and the order")
	cards.menu.id_pressed.emit(entry)
	cards.menu.hide()
	hud.layout(SCREEN)
	await settle()
	check(stands(cards, home) and cards.shown == [10, 11, 12, 13, 14, 15],
		"which puts the block and the order back: %s %s" % [cards.global_position, cards.shown])
	check(is_equal_approx(hud.window_top(), windows_top), "and windows keep clear of the cards again: %s, was %s" % [hud.window_top(), windows_top])
	cards.open_menu(11, Vector2(20, 20))
	check(reset_entry(cards) < 0, "with nothing moved the menu has no such entry")
	cards.menu.hide()

	await drag_towards_room_info(hud)
	await kept_under_hidden_room_info(hud, file)

	hud.queue_free()
	await settle()
	end_test(1 if failed else 0)
