# tier: fast
extends "res://tests/test_support.gd"

# The group's frames beside the player's frame, across the top (GroupFrames, TODO 8.1 phase 2; HUD v1 with
# `across`, docs/specs/hud-v1.md §5), synthetic: a bare Hud
# in the tree and a GroupState fed GMCP Group packages by hand, no map. That the player ("you") is
# not in the band; that as many members as fit the band's width get cards side by side (the race's head,
# the name, hit points' figures or MUME's word over a hatched estimate, health alone shown), and more a
# roster of lines in columns (tests/hud_top_band_smoke.gd holds the cards' and the roster's finer geometry;
# the old column's full / compact / list tiers are gone from the HUD); that a member out of the player's room
# is dimmed, by the "you" member's `mapid` or else MMapper's position, and a dead one greyed; that
# an update eases a bar in the same frame rather than making a new one; that a right-click on a
# frame opens a small menu whose Pinned brings the member to the top and whose Hidden takes them
# out, and a right-click on the player's frame shows a hidden member again; that the choices are
# kept in the profile and come back when it is loaded again; that the cards give way to the roster
# where the width is short and the roster counts the rest where there is no room; that nothing in it has a
# tooltip; and that the player's own frame is the hero frame.
#
#   ./run.sh --headless --script tests/group_frames_smoke.gd
#
# Everything is written under a throwaway root in user://, removed again at the end.

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Prefs = preload("res://src/runtime/profile/profile_group_frames.gd")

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

## The player at room 100 and `count` others, all in room 100 with figures, except as `extra` says
## by index.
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

## The kinds of the members shown, in order.
static func kinds(column: GroupFrames) -> Array[int]:
	var result: Array[int] = []
	for id: int in column.shown:
		result.append(column.kind_of(id))
	return result

static func all_of(list: Array[int], kind: int) -> bool:
	for value: int in list:
		if value != kind:
			return false
	return not list.is_empty()

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var group := GroupState.new()
	root.add_child(group)
	await settle()
	hud.layout(Vector2(1920, 1080))
	var column: GroupFrames = hud.group
	var frame: UnitFrame = hud.frame

	# The player's own frame is HUD v1's hero frame: its size, its long hit-point track, its experience line and the
	# effects' row under the bars.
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
	check(column.across and column.shown.is_empty() and column.size.y == 0.0, "the group across the top; no group, nothing in it")

	# Two members: cards, the player not among them.
	group.receive("Group.Set", members(2, {1: {"hp": null, "maxhp": null, "hp-string": "wounded", "race": "dwarf"}}))
	check(column.shown == [10, 11] and all_of(kinds(column), GroupFrames.Kind.CARD), "two members, two cards: %s" % str(kinds(column)))
	var first: GroupFrames.CardFrame = column.item_of(10)
	check(first.who == "Frodo" and first.hp.figures == "90/100" and first.hp.word == "Fine" and not first.hp.estimated
		and first.mana.figures == "40/80" and not first.mana.visible and not first.moves.visible and first.hp.size.y == GroupFrames.THIN_HP,
		"a card: the name, hit points' figures and word, mana and moves kept but not drawn: %s %s" % [first.hp.figures, first.hp.word])
	check(first.portrait.get_parent() == first and first.hp.get_parent() == first and first.moves.get_parent() == first
		and first.portrait.get_rect().end.x < first.hp.position.x and first.moves.get_rect().end.y <= first.size.y,
		"its portrait and bars stand in it, the portrait on the left: %s %s" % [first.portrait.get_rect(), first.hp.get_rect()])
	var worded: GroupFrames.CardFrame = column.item_of(11)
	check(worded.hp.estimated and worded.hp.word == "Wounded" and worded.hp.figures.is_empty() and worded.portrait.race == "dwarf",
		"MUME's word alone over a hatched estimate, and the race's head where it is known")
	check(first.portrait.race.is_empty(), "and the plain head where it is not")
	# HUD v1 (docs/specs/hud-v1.md §2): the group stands across the top, from the player's frame's right to the
	# minimap's left, the cards side by side. Since b8b3b0b05 (docs/current/hud-and-input.md, "HUD regions") the group begins below the
	# top status row (capture and MMapper's link) and leaves room for the compass that stands left of the minimap.
	var group_end: float = hud.compass.position.x - Hud.REGION_GAP
	check(near(column.position.y, hud.top_status.get_rect().end.y + Hud.EDGE_PAD, 0.5)
		and near(column.position.x, frame.get_rect().end.x + Hud.REGION_GAP, 0.5)
		and near(column.column_width, group_end - column.position.x, 0.5)
		and hud.compass.position.x < hud.map_corner.position.x
		and worded.get_global_rect().end.x <= group_end + 1.0
		and not first.get_global_rect().intersects(frame.get_rect()) and not first.get_global_rect().intersects(hud.compass.get_global_rect())
		and near(first.size.x, GroupFrames.CARD_WIDTH, 0.5),
		"right of the player's frame, under the top status row, a region's gap from it, short of the compass and the minimap: %s, %s"
		% [column.get_rect(), first.get_global_rect()])
	check(near(first.position.y, worded.position.y, 0.5) and first.get_rect().end.x + GroupFrames.CARD_GAP <= worded.position.x + 0.5, "side by side")
	var tips: bool = false
	for item: Control in [first, worded, first.hp, first.mana, first.moves]:
		tips = tips or not item.tooltip_text.is_empty()
	check(not tips, "no tooltips on the cards")

	# An update eases the bar in the same frame.
	group.receive("Group.Update", {"id": 10, "hp": 30, "hp-string": "wounded"})
	check(column.item_of(10) == first and first.hp.level > first.hp.target + 0.3 and first.hp.is_processing(),
		"a blow eases the member's bar, in the same frame")
	group.receive("Group.Update", {"id": 10, "hp": 10, "hp-string": "bad"})
	check(first.hp.danger, "and turns it red at bad, as the player's")

	# As many as fit the band's width: cards. One more: the roster. Seven: the roster, nobody left out.
	var fit: int = column.cards_fit()
	check(fit >= 3 and fit <= 6, "at 1080p three to six cards fit the band: %d" % fit)
	group.receive("Group.Set", members(fit, {2: {"mp": null, "maxmp": null, "mp-string": "tired"}}))
	check(column.shown.size() == fit and all_of(kinds(column), GroupFrames.Kind.CARD), "%d members, cards" % fit)
	var tired: GroupFrames.CardFrame = column.item_of(12)
	check(tired.who == "Merry" and not tired.hp.show_text and tired.moves.estimated,
		"a card: the name over a bar without figures, and a pool hatched where only the word came")
	group.receive("Group.Set", members(fit + 1))
	check(column.shown.size() == fit + 1 and all_of(kinds(column), GroupFrames.Kind.ROSTER), "%d members, the roster: %s" % [fit + 1, str(kinds(column))])
	group.receive("Group.Set", members(7, {3: {"mapid": 200}, 4: {"position": "dead", "hp": 0, "hp-string": "dying"}}))
	check(column.shown.size() == 7 and all_of(kinds(column), GroupFrames.Kind.ROSTER) and column.left_out == 0,
		"seven members, the roster: %s" % str(kinds(column)))
	var grid: Vector2i = column.roster_grid(7)
	check(near(column.size.y, GroupFrames.ROSTER_HEAD + grid.y * GroupFrames.ROSTER_HEIGHT, 0.5), "a line each, in columns under the head: %f" % column.size.y)
	var line: GroupFrames.MemberLine = column.item_of(10)
	check(line.who == "Frodo" and line.hp.word == "Fine", "a line: the name and the word")

	# Out of the room: dimmed; dead: greyed.
	check(near(column.item_of(13).modulate.a, GroupFrames.AWAY_ALPHA) and near(column.item_of(10).modulate.a, 1.0),
		"Pippin, in room 200 while the player is in 100, is dimmed; Frodo is not")
	check(column.item_of(14).modulate.r < 0.7 and near(column.item_of(14).modulate.a, 1.0), "the dead one is greyed")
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
	check(near(column.item_of(10).modulate.a, 1.0), "and where nothing says, nobody is dimmed")

	# Pin and hide by the right-click menu, kept in the profile.
	var at: String = throwaway("kept")
	var store := Store.new(at, true)
	var profile: Dictionary = store.create({"name": "Testa"})
	var slug: String = str(profile.get("slug", ""))
	check(not slug.is_empty(), "a profile to keep the choices in: %s" % store.error)
	column.open_profile(store, profile)
	group.receive("Group.Set", members(3))
	var sam: Control = column.item_of(11)
	sam.gui_input.emit(right_click())
	# Under the three choices a player's frame offers Follow, Stop following and Protect (TODO 12.9; with no word from
	# MMapper of whom the player follows both of the first two): tests/follow_protect_smoke.gd holds those.
	check(column.menu.visible and column.menu_for == 11 and column.menu.get_item_index(GroupFrames.MENU_BOND) == 5
		and column.menu.item_count == 5 + column.menu_offers.size()
		and column.menu.is_item_checked(column.menu.get_item_index(1)), "a right-click on Sam's frame: Pinned, Auto (checked), Hidden")
	column.menu.id_pressed.emit(0)
	column.menu.hide()
	check(column.shown == [11, 10, 12] and column.item_of(11).get("pinned"), "pinned, Sam comes first, marked: %s" % str(column.shown))
	column.item_of(12).gui_input.emit(right_click())
	column.menu.id_pressed.emit(2)
	column.menu.hide()
	check(column.shown == [11, 10] and column.item_of(12) == null, "hidden, Merry is out of the column: %s" % str(column.shown))
	check(store.pending() and store.load_profile(slug).get(Prefs.FIELD) == null, "not written at once")
	check(column.prefs.flush() == OK and not store.pending(), "written through the profile's save")
	var kept: Dictionary = store.load_profile(slug).get(Prefs.FIELD, {})
	check(kept == {"Sam": "pinned", "Merry": "hidden"}, "profile.json keeps them by name: %s" % str(kept))
	check(profile.get("name") == "Testa", "in the very profile the game saves")

	# A reload of the profile, in a new run: the choices come back.
	var again := Hud.new()
	root.add_child(again)
	await settle()
	again.layout(Vector2(1920, 1080))
	again.group.open_profile(store, store.load_profile(slug))
	again.group.watch(group)
	check(again.group.shown == [11, 10] and again.group.item_of(11).get("pinned"),
		"loaded again, Sam is still pinned and Merry still hidden: %s" % str(again.group.shown))

	# The player's frame shows a hidden member again.
	again.frame.gui_input.emit(right_click())
	var menu: PopupMenu = again.group.menu
	check(menu.visible and again.group.menu_for == 0 and again.group.menu_names == PackedStringArray(["Frodo", "Sam", "Merry"])
		and not menu.is_item_checked(menu.get_item_index(GroupFrames.MENU_TOGGLE + 2))
		and menu.is_item_checked(menu.get_item_index(GroupFrames.MENU_TOGGLE)),
		"a right-click on the player's frame lists every member, Merry unchecked")
	menu.id_pressed.emit(GroupFrames.MENU_TOGGLE + 2)
	menu.hide()
	check(again.group.shown == [11, 10, 12], "and shows Merry again: %s" % str(again.group.shown))
	again.group.item_of(11).gui_input.emit(right_click())
	menu.id_pressed.emit(1)
	menu.hide()
	check(again.group.shown == [10, 11, 12] and not again.group.item_of(11).get("pinned"), "Auto puts Sam back in the group's order")
	again.group.prefs.flush()
	check(store.load_profile(slug).get(Prefs.FIELD, {}) == {}, "and nothing is kept for them any more")
	again.queue_free()

	# Short of room: the roster where the cards do not fit the width, then the rest counted. No profile: nobody
	# pinned or hidden.
	column.open_profile(null, {})
	group.receive("Group.Set", members(3))
	column.place(column.position, GroupFrames.CARD_WIDTH * 2.0 + GroupFrames.CARD_GAP, column.position.y + 200.0, frame.portrait_side)
	check(all_of(kinds(column), GroupFrames.Kind.ROSTER) and column.size.x <= GroupFrames.CARD_WIDTH * 2.0 + GroupFrames.CARD_GAP + 0.5,
		"three cards that do not fit the width become the roster: %s" % str(kinds(column)))
	group.receive("Group.Set", members(8))
	var short: float = GroupFrames.ROSTER_HEAD + 4.0 * GroupFrames.ROSTER_HEIGHT
	column.place(column.position, GroupFrames.ROSTER_WIDTH, column.position.y + short, frame.portrait_side)
	check(column.shown.size() == 3 and column.left_out == 5 and column.more != null and column.more.who == "… and 5 more"
		and column.size.y <= short + 0.5, "past the roster's room, the rest counted: %s" % (column.more.who if column.more else ""))

	# Leaving and the link gone.
	hud.layout(Vector2(1920, 1080))
	group.receive("Group.Set", members(2))
	group.receive("Group.Remove", 10)
	check(column.shown == [11] and column.item_of(10) == null, "a member who leaves is gone from the band")
	group.clear()
	check(column.shown.is_empty() and column.size.y == 0.0, "and with the group gone, the column is empty")

	# A left panel (the editor) hides the column with the player's frame.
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
	print("PASS: the group's frames: cards across the top while they fit, a roster past that, dimmed out of the room, pinned and hidden by right-click and kept per profile, the player's frame unchanged")
	end_test(0)
