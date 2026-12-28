# tier: fast
extends "res://tests/test_support.gd"


const Store = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var roots: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

static func near(value: float, wanted: float, tolerance: float = 0.02) -> bool:
	return absf(value - wanted) <= tolerance

func throwaway(label: String) -> String:
	var path: String = "user://group-frames-smoke-%s-%d" % [label, OS.get_process_id()]
	remove_tree(path)
	roots.append(path)
	return path

static func remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.include_hidden = true
	for sub: String in directory.get_directories():
		remove_tree(path.path_join(sub))
	for file: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

const NAMES: PackedStringArray = ["Frodo", "Sam", "Merry", "Pippin", "Bilbo", "Gandalf", "Strider", "Boromir"]

static func members(count: int, extra: Dictionary = {}) -> Array:
	var list: Array = [{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 50, "maxhp": 100}]
	for index: int in range(count):
		var member: Dictionary = {"id": 10 + index, "name": NAMES[index], "type": "ally", "mapid": 100, "room": "The Road",
			"hp": 90 - index * 10, "maxhp": 100, "mana": 40, "maxmana": 80, "mp": 70, "maxmp": 100, "position": "standing"}
		if extra.has(index):
			member.merge(extra[index], true)
		list.append(member)
	return list

static func right_click(at: Vector2 = Vector2(20, 20)) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = at
	click.global_position = at
	return click

static func tiers_of(column: GroupFrames) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: int in column.shown:
		result.append(column.tier_of(id))
	return result

static func all_of(list: Array[StringName], tier: StringName) -> bool:
	for value: StringName in list:
		if value != tier:
			return false
	return not list.is_empty()

func six_fit_the_least_window(hud: Hud, group: GroupState) -> void:
	root.size = Vector2i(1280, 720)
	hud.layout(Vector2(1280, 720))
	group.receive("Group.Set", members(6))
	var column: GroupFrames = hud.group
	var screen := Rect2(0.0, 0.0, 1280.0, 720.0)
	var taken: Array[Rect2] = [hud.frame.get_global_rect(), hud.map_corner]
	var clear: bool = column.shown.size() == 6 and column.left_out == 0
	for id: int in column.shown:
		var card: Rect2 = column.item_of(id).get_global_rect()
		clear = clear and screen.encloses(card)
		for other: Rect2 in taken:
			clear = clear and not other.intersects(card)
		taken.append(card)
	check(clear, "six members' cards fit at 1280x720, clear of the player's frame, the minimap and each other: %d left out, %s" % [column.left_out, taken])
	root.size = Vector2i(1920, 1080)

func partial_pool_updates(group: GroupState, card: GroupFrames.CoreCard) -> void:
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "mp": 100, "mp-string": "unwearied"})
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "mapid": 101})
	check(card.moves.estimated and card.moves.figures.is_empty() and "last moves report" in KeyHints.hint_of(card), "walking ages even a full count and labels the last report")
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "hp-string": "bad", "mp-string": "tired", "mana-string": "cold"})
	check(card.moves.estimated and card.moves.target < 0.5 and card.moves.word == "Tired" and card.moves.figures.is_empty(), "a tired report supersedes the last full count")
	check(card.hp.estimated and card.hp.target < 0.2 and card.hp.danger and card.mana.estimated and card.mana.target < 0.3, "new health and mana words replace older figures")
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "hp": 90, "mp": 70, "mana": 40, "mapid": 100})
	check(card.hp.figures == "90/100" and not card.hp.danger and card.hp.word == "Fine" and card.mana.figures == "40/80" and card.mana.word == "Hot", "new counts replace old words")
	check(card.moves.figures == "70/100" and not card.moves.estimated and near(card.moves.target, 0.7) and card.moves.word == "Steadfast", "counts sent with movement stay exact")
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "mapid": 101})
	check(card.moves.estimated and card.moves.word == "Steadfast" and near(card.moves.target, 0.85), "the estimate comes from the condition, not the old exact quantity")
	group.receive(Protocol.GROUP_UPDATE, {"id": 10, "mp": 70, "mapid": 100})
	check(not card.moves.estimated and card.moves.figures == "70/100" and KeyHints.hint_of(card) == "Frodo · fine", "the same count again clears the stale flag and hint")

func button_changes_row() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	var group := GroupState.new()
	root.add_child(group)
	await settle()
	hud.layout(Vector2(1920, 1080))
	var column: GroupFrames = hud.group
	column.watch(group)
	await settle()
	check(column.view.across() and column.button_in_top_row(), "with no group across the top the Group button stands in the top row")
	var moves: Array[int] = [0]
	column.block_moved.connect(func() -> void: moves[0] += 1)
	group.receive("Group.Set", [{"id": 30, "name": "a brown horse", "type": "npc", "hp": 100, "hp-string": "fine"}])
	check(column.shown.is_empty() and column.follower_shown == [30] and moves[0] == 1 and not column.button_in_top_row(),
		"a first follower brings the button down once and asks for a new layout: %d" % moves[0])
	await settle()
	check(moves[0] == 1 and hud.window_top() >= column.group_button.get_global_rect().end.y,
		"that layout moves it no further, and windows start below it")
	group.clear()
	await settle()
	check(moves[0] == 2 and column.button_in_top_row(), "without the follower it goes back up: %d" % moves[0])
	hud.queue_free()
	group.queue_free()
	await settle()

func run() -> void:
	root.size = Vector2i(1920, 1080)
	await button_changes_row()
	var hud := Hud.new()
	root.add_child(hud)
	var group := GroupState.new()
	root.add_child(group)
	await settle()
	hud.layout(Vector2(1920, 1080))
	var column: GroupFrames = hud.group
	var frame: UnitFrame = hud.frame

	var reference := UnitFrame.new()
	reference.hero = true
	reference.with_xp = false
	reference.layout_for(Hud.hero_portrait(1080.0), Hud.hero_bars(1080.0))
	check(frame.hero and frame.size.x == reference.size.x and frame.size.y >= reference.size.y and frame.hp.size.y == UnitFrame.HERO_HP
		and not frame.xp.visible and frame.effects_rect() == reference.effects_rect(),
		"the player keeps its hero frame with the effects' row under the bars: %s" % frame.size)
	reference.free()
	check(column.get_parent() == hud.base and column.get_index() == frame.get_index() + 1,
		"the column is on the HUD's layer, right after the player's frame")

	column.watch(group)
	check(column.view.across() and column.shown.is_empty() and column.size.y == 0.0, "the group across the top; no group, nothing in it")
	var opener: Button = column.group_button
	var opener_at: Rect2 = opener.get_global_rect()
	check(opener.is_visible_in_tree() and opener.icon != null and opener.size.is_equal_approx(Vector2.ONE * SystemButtons.SIDE)
		and opener_at.position.x >= maxf(frame.get_rect().end.x, hud.room_panel_rect().end.x) + Hud.REGION_GAP - 0.5
		and opener_at.end.x <= column.global_position.x and hud.window_top() >= opener_at.end.y and hud.window_top() <= column.global_position.y,
		"with no group the Group button stands by the player's frame, clear of it, and takes no height from the windows: %s, frame %s, windows from %s" % [opener_at, frame.get_rect(), hud.window_top()])

	group.receive("Group.Set", members(2, {1: {"hp": null, "maxhp": null, "hp-string": "wounded", "race": "dwarf"}}))
	check(column.shown == [10, 11] and all_of(tiers_of(column), GroupView.CORE), "two members, two core cards: %s" % str(tiers_of(column)))
	var first: GroupFrames.CoreCard = column.item_of(10)
	check(first.who == "Frodo" and first.hp.figures == "90/100" and first.hp.word == "Fine" and not first.hp.estimated
		and first.mana.figures == "40/80" and first.mana.visible and first.moves.visible and first.hp.size.y == GroupFrames.THIN_HP,
		"a core card: the name, hit points, mana and moves as thin bars: %s %s" % [first.hp.figures, first.hp.word])
	check(first.portrait.get_parent() == first and first.portrait.get_rect().end.x < first.hp.position.x and first.moves.get_rect().end.y <= first.size.y,
		"its small avatar on the left, the bars inside it: %s %s" % [first.portrait.get_rect(), first.moves.get_rect()])
	var worded: GroupFrames.CoreCard = column.item_of(11)
	check(worded.hp.estimated and worded.hp.word == "Wounded" and worded.hp.figures.is_empty() and worded.portrait.race == "dwarf",
		"MUME's word alone over a hatched estimate, and the race's head where it is known")
	check(first.state.is_empty() and worded.state.is_empty(), "beside a health bar no health word is badged: %s %s" % [first.state, worded.state])
	check(KeyHints.hint_of(first) == "Frodo · fine" and KeyHints.hint_of(worded) == "Sam · wounded",
		"the word stays in the card's key hint: %s, %s" % [KeyHints.hint_of(first), KeyHints.hint_of(worded)])
	var group_end: float = hud.map_corner.position.x - Hud.REGION_GAP
	check(near(column.position.y, hud.top_strip.get_rect().end.y + Hud.EDGE_PAD, 0.5)
		and near(column.position.x, maxf(frame.get_rect().end.x, hud.room_panel_rect().end.x) + Hud.REGION_GAP + GroupButton.ROOM, 0.5)
		and near(column.column_width, group_end - column.position.x, 0.5)
		and worded.get_global_rect().end.x <= group_end + 1.0
		and not first.get_global_rect().intersects(frame.get_rect()),
		"right of the player's frame, under the top status row, short of the minimap: %s, %s" % [column.get_rect(), first.get_global_rect()])
	opener_at = opener.get_global_rect()
	check(opener.is_visible_in_tree() and not opener_at.intersects(first.get_global_rect()) and not opener_at.intersects(worded.get_global_rect())
		and not opener_at.intersects(frame.get_rect()) and not opener_at.intersects(hud.room_panel_rect()) and opener_at.end.x <= first.get_global_rect().position.x,
		"with a group the Group button stands left of the cards and covers none: %s, card %s" % [opener_at, first.get_global_rect()])
	check(near(first.position.y, worded.position.y, 0.5) and first.get_rect().end.x + GroupFrames.CARD_GAP <= worded.position.x + 0.5, "side by side")
	var tips: bool = false
	for item: Control in [first, worded, first.hp, first.mana, first.moves]:
		tips = tips or not item.tooltip_text.is_empty()
	check(not tips, "no tooltips on the cards")
	var timers_sheet := CharSheet.new()
	timers_sheet.timers.group = group
	timers_sheet.timers.clock = SessionClock.frozen_at(100)
	column.timer_sheet = timers_sheet
	group.receive("Group.Update", {"id": 10, "sanctuary": true})
	check(column.is_processing() and first.sanctuary == "S", "a healthy group's sanctuary can start with just a flag")
	timers_sheet.timers.on_affect("Frodo", "sanctuary", "up", {})
	timers_sheet.timers.clock.advance(15.0)
	column.process_frame_work(0.5)
	check(first.sanctuary == "S~4:15", "the group clock advances without another group packet")
	group.receive("Group.Update", {"id": 10, "sanctuary": false})
	check(first.sanctuary.is_empty(), "the flag ends the badge")
	column.timer_sheet = null
	timers_sheet.free()
	partial_pool_updates(group, first)

	group.receive("Group.Update", {"id": 10, "hp": 30, "hp-string": "wounded"})
	check(column.item_of(10) == first and first.hp.level > first.hp.target + 0.3 and first.hp.is_processing(),
		"a blow eases the member's bar, in the same frame")
	group.receive("Group.Update", {"id": 10, "hp": 10, "hp-string": "bad"})
	check(first.hp.danger, "and turns it red at bad, as the player's")
	check(not first.hp.levels and first.hp.fill_colour().is_equal_approx(HudStyle.ink(first.hp, &"danger").darkened(0.2)) and not first.hp.pulsing(),
		"the member's bar keeps the old look at bad: the darker danger red, no pulse, no level scale")
	group.receive("Group.Update", {"id": 10, "hp": 30, "hp-string": "wounded"})
	check(first.hp.fill_colour().is_equal_approx(HudStyle.ink(first.hp, &"hp")), "and the plain red at wounded")
	group.receive("Group.Update", {"id": 10, "hp": 10, "hp-string": "bad"})

	group.receive("Group.Set", members(7, {3: {"mapid": 200}, 4: {"position": "dead", "hp": 0, "hp-string": "dying"}}))
	var cores: int = mini(int(column.view.settings()["core_places"]), column.view.fit_cards)
	check(tiers_of(column).count(GroupView.CORE) == cores and tiers_of(column).count(GroupView.SMALL) == 7 - cores,
		"seven members: %d core cards, the rest small bars: %s" % [cores, str(tiers_of(column))])
	var small: GroupFrames.SmallLine = column.item_of(10 + cores)
	check(small.hp.visible and small.mana.visible and small.moves.visible and small.hp.size.y == GroupFrames.SMALL_LINE
		and small.mana.position.y > small.hp.position.y and small.moves.position.y > small.mana.position.y,
		"a small one: the name and three thin lines, hp, mana and moves")
	group.receive(Protocol.GROUP_UPDATE, {"id": 10 + cores, "mp-string": "slow"})
	check(small.moves.estimated and small.moves.word == "Slow" and near(small.moves.target, 0.225), "the small card also follows the new condition")
	var unaffected: GroupFrames.CoreCard = column.item_of(10)
	check(not unaffected.moves.estimated and unaffected.moves.figures == "70/100", "another member keeps its own count")
	check(near(column.item_of(13).modulate.a, GroupFrames.AWAY_ALPHA) and near(column.item_of(10).modulate.a, 1.0),
		"Pippin, in room 200 while the player is in 100, is dimmed; Frodo is not")
	check(column.item_of(14).modulate.r < 0.7 and near(column.item_of(14).modulate.a, 1.0), "the dead one is greyed")
	check(column.view.shown_as(13) == column.tier_of(13) and column.tier_of(13) != GroupView.NONE, "out of the room keeps its tier and place")
	group.receive("Group.Update", {"id": 1, "mapid": 200})
	check(near(column.item_of(13).modulate.a, 1.0) and near(column.item_of(10).modulate.a, GroupFrames.AWAY_ALPHA),
		"the player walks to 200: Pippin is in the room, Frodo out of it")
	group.receive("Group.Set", members(2, {1: {"mapid": 300}}))
	for member: Dictionary in group.members.values():
		if member.get("type") == "you":
			member.erase("mapid")
	column.set_player_room(300)
	check(near(column.item_of(11).modulate.a, 1.0) and near(column.item_of(10).modulate.a, GroupFrames.AWAY_ALPHA),
		"without the player's own mapid, MMapper's position says where the player is")
	column.set_player_room(0)

	var at: String = throwaway("kept")
	var store := Store.new(at, true)
	var profile: Dictionary = store.create({"name": "Testa"})
	var slug: String = str(profile.get("slug", ""))
	check(not slug.is_empty(), "a profile to keep the choices in: %s" % store.error)
	profile["group_frames"] = {"Sam": "pinned"}
	column.open_profile(store, profile)
	group.receive("Group.Set", members(3))
	var sam: Control = column.item_of(11)
	sam.gui_input.emit(right_click())
	check(column.menu.visible and column.menu_for == 11 and column.menu.get_item_index(GroupFrames.MENU_WINDOW) == 1
		and column.menu.is_item_checked(column.menu.get_item_index(GroupFrames.MENU_SHOWN)),
		"a right-click on Sam's card: Group…, then Auto (checked), Core, Small, Hidden")
	var opened: Array[int] = []
	column.manage_requested.connect(func(id: int) -> void: opened.append(id))
	column.menu.id_pressed.emit(GroupFrames.MENU_WINDOW)
	check(opened == [11], "Group… asks for the window at Sam")
	column.menu.id_pressed.emit(GroupFrames.MENU_SHOWN + GroupView.CHOICES.find(GroupView.SMALL))
	column.menu.hide()
	check(column.tier_of(11) == GroupView.SMALL and column.shown == [10, 12, 11], "Small: Sam is a small bar after the cards: %s" % str(column.shown))
	column.item_of(12).gui_input.emit(right_click())
	column.menu.id_pressed.emit(GroupFrames.MENU_SHOWN + GroupView.CHOICES.find(GroupView.HIDDEN))
	column.menu.hide()
	check(column.item_of(12) == null and not 12 in column.shown, "hidden, Merry has no card: %s" % str(column.shown))
	check(store.pending() and store.load_profile(slug).get(GroupView.FIELD) == null, "not written at once")
	check(column.view.flush() == OK and not store.pending(), "written through the profile's save")
	var kept: Dictionary = store.load_profile(slug).get(GroupView.FIELD, {})
	check(kept.get("members") == [{"name": "Sam", "as": "small"}, {"name": "Merry", "as": "hidden"}], "profile.json keeps them by name: %s" % str(kept))
	check(profile.get("name") == "Testa" and not profile.has("group_frames"), "in the very profile the game saves; no old field")

	var again := Hud.new()
	root.add_child(again)
	await settle()
	again.layout(Vector2(1920, 1080))
	again.group.open_profile(store, store.load_profile(slug))
	again.group.watch(group)
	check(again.group.tier_of(11) == GroupView.SMALL and again.group.item_of(12) == null,
		"loaded again, Sam is still small and Merry still hidden: %s" % str(again.group.shown))
	again.frame.gui_input.emit(right_click())
	var menu: PopupMenu = again.group.menu
	check(menu.visible and again.group.menu_for == 0 and again.group.menu_names == PackedStringArray(["Frodo", "Sam", "Merry"])
		and not menu.is_item_checked(menu.get_item_index(GroupFrames.MENU_TOGGLE + 2))
		and menu.is_item_checked(menu.get_item_index(GroupFrames.MENU_TOGGLE)),
		"a right-click on the player's frame: Group… and every member, Merry unchecked")
	menu.id_pressed.emit(GroupFrames.MENU_TOGGLE + 2)
	menu.hide()
	check(again.group.item_of(12) != null, "and shows Merry again: %s" % str(again.group.shown))
	again.queue_free()

	column.open_profile(null, {})
	group.receive("Group.Set", members(8))
	column.view.set_value("most_shown", 5)
	check(column.shown.size() == 5 and column.left_out == 3 and column.more != null and column.more.words == "+3",
		"never more shown than most shown; the rest counted on a +N chip: %s" % (column.more.words if column.more else ""))
	var joiner: Array = members(8)
	joiner.append({"id": 40, "name": "Eowyn", "type": "ally"})
	var before: Array[int] = column.shown.duplicate()
	group.receive("Group.Set", joiner)
	check(column.shown == before and column.more.words == "+4", "a joiner beyond capacity does not grow the block: %s" % column.more.words)
	column.more.gui_input.emit(right_click())
	check(opened.back() == 0, "the chip opens the window")
	column.view.set_value("most_shown", 11)
	column.view.set_value("new_members", GroupView.NEW_ASK)
	check(column.shown.is_empty() and column.waiting_chips.size() == GroupFrames.WAITING_MOST and column.more != null,
		"waiting to be enabled: no card, a chip each for the first three, the rest counted")
	var chip: GroupFrames.Chip = column.waiting_chips[0]
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	chip.gui_input.emit(left_click)
	check(column.shown == [10], "a click on the chip enables that member")
	column.view.reset()
	group.clear()
	var login: Array = members(8)
	for index: int in range(3):
		login.append({"id": 60 + index, "name": ["Elrond", "Arwen", "Eomer"][index], "type": "ally"})
	group.receive("Group.Set", login)
	var crossed: Array[int] = []
	for id: int in group.members:
		if column.hide_button_of(id) != null:
			crossed.append(id)
	check(column.view.players().size() == 11 and crossed.is_empty(), "a group of 11 at login: no hide button on any card: %s" % [crossed])
	group.receive("Group.Set", members(2))
	group.receive("Group.Add", {"id": 50, "name": "Glorfindel", "type": "ally", "hp": 50, "maxhp": 50})
	var hide: Button = column.hide_button_of(50)
	check(hide != null and column.item_of(50) != null, "a new member's card carries a hide button for a while")
	hide.pressed.emit()
	check(column.item_of(50) == null and column.hide_button_of(50) == null and column.view.choice_of("Glorfindel") == GroupView.HIDDEN,
		"which hides that member at once")
	column.view.reset()
	column.view.set_value("stands", GroupView.STAND_LEFT)
	group.receive("Group.Set", members(6))
	var top_one: Control = column.item_of(10)
	var next_one: Control = column.item_of(11)
	check(near(top_one.position.x, next_one.position.x, 0.5) and next_one.position.y > top_one.get_rect().end.y - 0.5,
		"Down the side: the cards stand one under the other")
	column.view.set_value("size", "large")
	check(column.item_of(10).size.x > GroupFrames.CARD_WIDTH, "Large cards are wider: %s" % column.item_of(10).size)
	column.view.reset()

	six_fit_the_least_window(hud, group)

	hud.layout(Vector2(1920, 1080))
	group.receive("Group.Set", members(2))
	group.receive("Group.Remove", 10)
	check(column.shown == [11] and column.item_of(10) == null, "a member who leaves is gone from the band")
	group.clear()
	check(column.shown.is_empty() and column.size.y == 0.0, "and with the group gone, the column is empty")

	var editor := PanelContainer.new()
	editor.custom_minimum_size = Vector2(300, 200)
	hud.add_left_panel(editor)
	hud.layout(Vector2(1920, 1080))
	check(not frame.visible and not column.visible, "hidden with the player's frame while a left panel is open")

	await process_frame
	for path: String in roots:
		remove_tree(path)
	if failed:
		end_test(1)
		return
	print("PASS: the group's frames: as GroupView arranges them, chosen by right-click and kept per profile, the player's frame unchanged")
	end_test(0)
