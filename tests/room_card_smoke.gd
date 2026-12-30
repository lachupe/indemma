# tier: fast
extends "res://tests/test_support.gd"

# The room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog", landing A), synthetic: the world scene on a small catalogue made
# here, a link that says it is attached and driving and records what would have been sent, fed Room.Chars, the
# group and MMapper.Room.Contents by hand.
#
# That a figure has one row: its bare name in its side's colour (hostile warm, a keeper gold, a friend green,
# anyone else plain), one state by the design's order (fighting you in the danger colour, fighting someone, its
# position where not standing, riding or ridden, its role, your mount), and at the row's end the word its verbs
# will use; that alike creatures are separate rows, in MUME's order, the player left out and the group's members
# and the own mount in; that MUME's sentence stands where no name can be made. That twelve people and six things
# take a row each at 1280 and at 1422 logical, nothing wraps, the lists scroll and the card does not grow; that
# in a narrow list the word at the end goes first, then the state takes the ellipsis, then the name. That alike
# things are one row with their count, a container never, with what is known of it, and that the things' list is
# there only while the room has things. That the row under the pointer lights; that a click on a person's row
# picks the figure exactly as a click on it in the scene does, marks the row and sends nothing; that a pick made
# elsewhere marks the row too; that a thing's row lights, says it was clicked and picks nothing (the cards these
# clicks open are tests/thing_card_smoke.gd's); that with the
# body elsewhere and in the dark the lists say so and take no click. That in Discovery mode a keeper's role is
# written only where MUME answered him or the room's own line says it. That the description takes the lists'
# place; that the ids, the place column and the raw exit flags are there only with the developer options on; that
# the same rows again draw nothing anew; and that the card's least height is no more than the room panel's was.
#
#   ./run.sh --headless --script tests/room_card_smoke.gd

## The room panel's least height as it was before the card, measured on 2026-10-02 (4d976bb2) in a panel 480
## wide: the name, "City · sunlit" and two plain exits; with a door named; with a door and a raw flag.
const OLD_PLAIN: float = 96.0
const OLD_DOOR: float = 96.0
const OLD_DOOR_FLAGS: float = 109.0
const OLD_DOOR_NOTICE: float = 109.0

var failed: bool = false
var app: Node3D
var link: OfflineLink
var clicks: Array = []

class CountedDatabase extends MobDatabase:
	var asked: int = 0

	func described(_key: String) -> bool:
		asked += 1
		return false

## The room card's text without FEAT.125's mark of an unexamined creature, which follows the shipped mob database
## (checked by itself where the rows are first read).
static func present(info: InfoBar) -> String:
	return info.present_text().replace(" " + Nameplate.MARK_GLYPH, "")

## Every field row of the Details window (FEAT.27; the user's 2026-10-14 screenshot: labels wrapped one letter a line):
## no label narrower than its text or on more than one line, and each value starting on its label's line, or on the
## line under it where the column is too narrow for both side by side.
func details_label_checks(details: RoomDetailsWindow, where: String) -> void:
	await settle(3)
	var rows: Array[Node] = details.find_children("*", "Container", true, false).filter(
		func(node: Node) -> bool: return node is RoomDetailsWindow.FieldRow)
	var whole: bool = not rows.is_empty()
	var placed: bool = true
	var stacked: int = 0
	var bad: PackedStringArray = []
	for node: Node in rows:
		var row: RoomDetailsWindow.FieldRow = node
		if not row.is_visible_in_tree():
			continue
		var named: Label = row.label()
		var value: Label = row.get_child(1) as Label
		var font: Font = named.get_theme_font("font")
		var needed: float = font.get_string_size(named.text, HORIZONTAL_ALIGNMENT_LEFT, -1, named.get_theme_font_size("font_size")).x
		var one_line: float = font.get_height(named.get_theme_font_size("font_size"))
		if named.size.x + 0.5 < needed or named.size.y > one_line * 1.5 or named.autowrap_mode != TextServer.AUTOWRAP_OFF:
			whole = false
			bad.append("%s %.0f<%.0f" % [named.text, named.size.x, needed])
		if row.stacked:
			stacked += 1
			placed = placed and value.position.y >= named.size.y - 0.5 and absf(value.position.x) < 0.5
		else:
			placed = placed and absf(value.position.y - named.position.y) < 0.5 and value.position.x >= named.size.x
	check(whole, "Details %s: every label on one line, never narrower than its text (%d rows): %s" % [where, rows.size(), bad])
	check(placed, "Details %s: each value starts on its label's line, or under it where the column is too narrow (%d under)" % [where, stacked])

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String, exits: Dictionary = {}) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": exits})

## The pointer at a point of the canvas.
func pointer(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle(2)

## A left press and release at a point of the canvas, as the mouse gives it.
func click_at(at: Vector2) -> void:
	await pointer(at)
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

## Alt held or let go, as the keyboard gives it: held, a ghost stays out.
func alt(held: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ALT
	key.physical_keycode = KEY_ALT
	key.alt_pressed = held
	key.pressed = held
	Input.parse_input_event(key)
	await settle(2)

## One notch of the wheel at a point of the canvas.
func wheel_at(at: Vector2, down: bool) -> void:
	var turn := InputEventMouseButton.new()
	turn.position = root.get_final_transform() * at
	turn.global_position = turn.position
	turn.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	turn.pressed = true
	Input.parse_input_event(turn)
	await settle(2)

## The middle of row `index` of a list, on the canvas.
func row_point(list: RoomList, index: int) -> Vector2:
	return list.get_global_rect().position + list.row_rect(index).get_center()

## Clicks on a figure of the room, at its chest.
## Waits first for the figure and the camera to stand still (up to two seconds): one still walking to its place, or
## a camera still coming round, moved more than a click's reach between the aim and the press, and the click missed
## now and then (1 run in 3 on origin/main, 2026-10-10).
func click_figure(id: int) -> void:
	var view: EntityView = app.occupants.view_of(id)
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var aim: Vector2 = camera.unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0))
	for frame: int in range(120):
		await process_frame
		var now: Vector2 = camera.unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0))
		if now.distance_to(aim) < 0.5:
			break
		aim = now
	await click_at(camera.unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0)))

## What a pick leaves behind: the fight's target, whether it was the player's own, and whom the group's frames
## have as picked.
func picked_state() -> Array:
	var hud: Hud = app.hud
	return [app.combat.targets.shown, hud.group.picked]

## An object as MMapper.Room.Contents lists it.
static func thing(index: int, line: String, name: Variant = null, count: int = 1, keyword: Variant = null, state: Dictionary = {},
		target: Variant = null) -> Dictionary:
	var full: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	full.merge(state, true)
	return {"index": index, "line": line, "name": name, "count": count, "container": keyword != null, "keyword": keyword,
		"target": target if target != null else keyword, "state": full}

## Sends MMapper.Room.Contents for the body's room, as MMapper writes it.
func contents(objects: Array, seen: bool = true) -> void:
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 700 + int(app.body_view.body_room), "seen": seen,
		"entered": true, "objects": objects}]])

func row(mob: Dictionary) -> Dictionary:
	return InfoBar.person_row(mob)

func run() -> void:
	rows_alone()
	await lists_alone()
	await least_height()
	await in_the_game()
	await place_mark_alone()
	place_words()
	end_test(1 if failed else 0)

## The place mark left of Details (the user, 2026-10-18): an instance's or a miniature's, none in the world.
func place_mark_alone() -> void:
	var info := InfoBar.new()
	root.add_child(info)
	info.size = Vector2(520.0, 200.0)
	info.show_room("Mine Entrance", "A dark hole.", "109551")
	for case: Array in [["Instance", true], ["Miniature", true], ["Legend home", true], ["World", false], ["Hidden", false]]:
		info.show_place(str(case[0]), Vector3i(439, -59, 0), Vector3i(439, -59, 0))
		await settle(2)
		var mark: TextureRect = info.place_mark
		var shown: bool = mark.visible and mark.texture != null
		var between: bool = not shown or (mark.position.x >= info.copy_id.position.x + info.copy_id.size.x
			and mark.position.x + mark.size.x <= info.details_button.position.x)
		if str(case[0]) == "Legend home":
			check(shown and mark.texture.resource_path.ends_with("legend_home.svg") and mark.tooltip_text == "In a legend's home",
				"a legend's home has its own mark, a door under a star: %s" % (mark.texture.resource_path if mark.texture != null else "none"))
		check(shown == bool(case[1]) and between, "%s: the place mark %s, between copy and Details (mark x %.0f, details x %.0f)"
			% [case[0], "shown" if case[1] else "hidden", mark.position.x, info.details_button.position.x])
	info.queue_free()

func place_words() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "A Gate", {})
	add_room(map, "2", Vector3i(1, 0, 0), "A Street", {})
	add_room(map, "3", Vector3i(1, 0, -1), "A Cellar", {})
	add_room(map, "4", Vector3i(5, 0, 0), "A Road", {})
	var layout: MapLayout = map.layout
	layout.frames.spaces[&"space:test"] = {"name": "Bree", "display": "portal", "members": ["1", "2", "3"]}
	for id: String in ["1", "2", "3"]:
		layout.frames.frame_of[id] = &"space:test"
	var been: Dictionary[String, bool] = {"1": true, "2": true}
	var none: Dictionary[String, bool] = {}
	check_eq(DrawnPlace.about(layout, "1", been, false), PackedStringArray(["Bree", "3 rooms on 2 storeys", "You have been in 2 of them"]), "an instance by name, its rooms, storeys and visits")
	check_eq(DrawnPlace.about(layout, "1", none, false), PackedStringArray(["Bree", "3 rooms on 2 storeys"]), "no visit recorded, none told")
	check_eq(DrawnPlace.about(layout, "1", been, true), PackedStringArray(["Bree", "You have been in 2 of its rooms"]), "while discovering no total is given away")
	been["3"] = true
	check_eq(DrawnPlace.about(layout, "1", been, true), PackedStringArray(["Bree", "You have been in 3 of its rooms, on 2 storeys"]), "only the storeys found are counted")
	check_eq(DrawnPlace.about(layout, "4", been, false), PackedStringArray(), "the world is no place to tell of")
	var info := InfoBar.new()
	root.add_child(info)
	info.show_place("Instance", Vector3i.ZERO, Vector3i.ZERO, "", "", func() -> PackedStringArray: return DrawnPlace.about(layout, "1", none, false))
	check_eq(info.place_mark.get_tooltip(Vector2.ZERO), "In an instance: Bree\n3 rooms on 2 storeys", "the mark's tooltip")
	check(info.place_mark.has_method(&"_make_custom_tooltip"), "laid out as the app's help cards are")
	layout.frames.spaces[&"space:test"]["name"] = "space:test"
	check_eq(info.place_mark.get_tooltip(Vector2.ZERO), "In an instance\n3 rooms on 2 storeys", "a place without a name keeps the plain words, never its key")
	info.free()

## A figure's row from its record alone: the name, the colour, the one state, the word.
func rows_alone() -> void:
	var orc: Dictionary = {"id": 5, "name": "a big orc", "type": "npc", "target": "2.orc"}
	var plain: Dictionary = row(orc)
	check(plain["name"] == "big orc" and plain["state"] == "" and plain["word"] == "2.orc" and plain["key"] == 5
		and plain["kind"] == InfoBar.PERSON and plain["colour"] == HudStyle.ink(null, &"text"),
		"a creature nothing is known of: its bare name, plain, no state, its word at the end: %s" % [plain])
	check(RoomList.row_text(plain) == "big orc · 2.orc", "a row reads name, state, word: %s" % RoomList.row_text(plain))
	check(row({"id": 6, "name": "Gandalf", "type": "ally", "target": "gandalf"})["word"] == "" and row({"id": 6, "name": "Gandalf", "type": "ally", "target": "g"})["word"] == "g"
		and row({"id": 7, "name": "a big orc", "type": "npc", "target": "orc"})["word"] == "orc",
		"the word is left out where it is the name over again, and stays where it differs (a label, a shorter word)")
	# The sides.
	var sides: Dictionary = {
		"fighting you": [{"name": "a big orc", "type": "npc", "fighting": "you"}, InfoBar.HOSTILE],
		"of the other side by the mob database": [{"name": "a hungry warg", "type": "npc", "verdict": {"verdict": "", "reason": "other side"}}, InfoBar.HOSTILE],
		"of the other side by its name": [{"name": "a big orc", "type": "npc", "verdict": {"verdict": "", "reason": ""}, "other_side": true}, InfoBar.HOSTILE],
		"an enemy's player": [{"name": "*Stolb*", "type": "enemy", "verdict": {"verdict": "", "reason": "enemy"}}, InfoBar.HOSTILE],
		"a player in asterisks MUME gave no type": [{"name": "*Stolb*"}, InfoBar.HOSTILE],
		"marked a foe by hand": [{"name": "a tall man", "type": "npc", "verdict": {"verdict": "", "reason": "marked"}}, InfoBar.HOSTILE],
		"a group member": [{"name": "Gandalf", "type": "ally", "verdict": {"verdict": "friend", "reason": "group"}}, InfoBar.FRIEND],
		"an ally, no verdict given": [{"name": "Gandalf", "type": "ally"}, InfoBar.NEUTRAL],
		"one of the player's side, not his own (the townsfolk, an allied player)": [{"name": "a Bree-lander", "type": "npc", "verdict": {"verdict": "friend", "reason": "your side"}}, InfoBar.NEUTRAL],
		"a follower": [{"name": "a black wolf", "type": "npc", "verdict": {"verdict": "friend", "reason": "follower"}}, InfoBar.FRIEND],
		"the own mount": [{"name": "a pony", "type": "npc", "verdict": {"verdict": "friend", "reason": "your mount"}}, InfoBar.FRIEND],
		"marked a friend by hand, though an enemy": [{"name": "*Stolb*", "type": "enemy", "verdict": {"verdict": "friend", "reason": "marked"}}, InfoBar.FRIEND],
		"a keeper": [{"name": "Barliman Butterbur", "type": "npc", "role": "innkeeper", "verdict": {"verdict": "anger", "reason": "innkeeper"}}, InfoBar.KEEPER],
		"a keeper of the player's side": [{"name": "an elven innkeeper", "type": "npc", "role": "innkeeper", "verdict": {"verdict": "friend", "reason": "your side"}}, InfoBar.KEEPER],
		"a keeper fighting you": [{"name": "Barliman Butterbur", "type": "npc", "role": "innkeeper", "fighting": "you"}, InfoBar.HOSTILE],
		"a guard not to be angered": [{"name": "a watchman", "type": "npc", "verdict": {"verdict": "anger", "reason": "guard"}}, InfoBar.NEUTRAL],
		"a neutral player": [{"name": "Radagast", "type": "neutral", "verdict": {"verdict": "anger", "reason": "neutral player"}}, InfoBar.NEUTRAL],
		"of the other side by name, the database saying it is not": [{"name": "an orc", "type": "npc", "verdict": {"verdict": "friend", "reason": "your side"}, "other_side": true}, InfoBar.NEUTRAL],
	}
	for said: String in sides:
		var mob: Dictionary = sides[said][0]
		# One fighting the player has the whole line in the danger colour (FEAT.25 decision 13); its side stays hostile.
		var shade: Color = HudStyle.ink(null, &"danger" if RoomChars.fights_you(mob) else InfoBar.SIDE_TOKENS[sides[said][1]])
		check(InfoBar.person_side(mob) == sides[said][1] and row(mob)["colour"] == shade,
			"%s is %s: %s" % [said, sides[said][1], InfoBar.person_side(mob)])
	var colours: Array = InfoBar.SIDE_TOKENS.values().map(func(token: StringName) -> Color: return HudStyle.ink(null, token))
	var apart: bool = true
	for i: int in range(colours.size()):
		for j: int in range(i + 1, colours.size()):
			apart = apart and not (colours[i] as Color).is_equal_approx(colours[j])
	check(apart and InfoBar.SIDE_TOKENS[InfoBar.HOSTILE] == &"warning" and InfoBar.SIDE_TOKENS[InfoBar.KEEPER] == &"title"
		and InfoBar.SIDE_TOKENS[InfoBar.FRIEND] == &"good" and InfoBar.SIDE_TOKENS[InfoBar.NEUTRAL] == &"text",
		"four colours: hostile the warning's warm, a keeper the title's gold, a friend the status line's green, the rest plain")
	# The one state, the first that holds; each case adds what the one before it was missing.
	var all: Dictionary = {"name": "a hungry warg", "type": "npc", "fighting": "you", "position": "resting", "mount_name": "pony",
		"rider_name": "Stolb", "role": "innkeeper"}
	var states: Array = [
		[{}, "fighting you", HudStyle.ink(null, &"danger")],
		[{"fighting": "a black wolf"}, "fighting black wolf", InfoBar.state_colour_of()],
		[{"fighting": 7, "fighting_name": "big orc"}, "fighting big orc", InfoBar.state_colour_of()],
		[{"fighting": 7}, "fighting", InfoBar.state_colour_of()],
		[{"fighting": null}, "resting", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "sleeping"}, "sleeping", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "sitting"}, "sitting", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "fighting"}, "fighting", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing"}, "riding pony", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "riding", "mount_name": ""}, "riding", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing", "mount_name": ""}, "innkeeper", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing", "mount_name": "", "rider_name": ""}, "innkeeper", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing", "mount_name": "", "rider_name": "you"}, "innkeeper", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing", "mount_name": "", "rider_name": "you", "role": ""}, "your mount", InfoBar.state_colour_of()],
		[{"fighting": null, "position": "standing", "mount_name": "", "rider_name": "", "role": ""}, "", InfoBar.state_colour_of()],
	]
	for case: Array in states:
		var mob: Dictionary = all.duplicate()
		mob.merge(case[0], true)
		var state: Array = InfoBar.person_state(mob)
		check(state[0] == case[1] and (state[1] as Color).is_equal_approx(case[2]) and row(mob)["state"] == case[1],
			"with %s the one state is \"%s\": %s" % [case[0], case[1], state])
	check(not HudStyle.ink(null, &"danger").is_equal_approx(InfoBar.state_colour_of()) and InfoBar.state_colour_of().is_equal_approx(HudStyle.ink(null, &"text_dim")),
		"\"fighting you\" alone has the danger colour; every other state is dim")
	# No bare name: MUME's sentence.
	var nameless: Dictionary = row({"id": 9, "name": "", "desc": "Someone is standing here, wrapped in a cloak."})
	check(nameless["name"] == "Someone is standing here, wrapped in a cloak." and InfoBar.person_name({"id": 9}).is_empty(),
		"a figure no name can be made for has MUME's sentence, and one with neither has no row: %s" % [nameless["name"]])
	# Things.
	var objects: Array[Dictionary] = [
		thing(0, "A torch lies here.", null, 2),
		thing(1, "A wooden chest stands in the corner.", null, 1, "chest", {"open": false, "locked": true}),
		thing(2, "A torch lies here."),
		thing(3, "A long sword has been left here.", "a long sword"),
		thing(4, "A large stone chest is here.", null, 1, "chest", {"open": true, "empty": true}, "2.chest"),
		thing(5, "The corpse of a big orc is lying here.", null, 1, "corpse"),
		thing(6, "A wooden chest stands in the corner.", null, 1, "chest", {}, "3.chest"),
		{"name": "a long sword"},
	]
	var things: Array[Dictionary] = InfoBar.thing_rows(objects)
	var read: PackedStringArray = []
	for one: Dictionary in things:
		read.append(RoomList.row_text(one))
	check(read == PackedStringArray(["A torch lies here ×3", "chest · locked", "long sword ×2", "chest · open, empty · 2.chest", "corpse",
		"chest · 3.chest"]),
		"alike things are one row with their count, a container never, with what is known of it and its word where it has one: %s" % [read])
	check(things[0]["key"] == 0 and things[0]["tail"] == " ×3" and things[2]["key"] == 3 and things[3]["key"] == 4 and things[5]["key"] == 6
		and things[0]["kind"] == InfoBar.THING, "a merged row stands for the first of its things, a container for itself")
	var dim: bool = true
	for one: Dictionary in things:
		dim = dim and one["colour"] == HudStyle.ink(null, &"text_dim") and (one["state_colour"] as Color).a < 1.0
	check(dim, "the things are dim")

## The list control by itself: rows of HudStyle.ROW (FIX.452), nothing wrapped, what gives way in a narrow one, the scroll, the
## pointer, the click, and that the same rows again are not drawn anew.
func lists_alone() -> void:
	var list := RoomList.new()
	root.add_child(list)
	list.position = Vector2(20.0, 20.0)
	list.size = Vector2(320.0, RoomList.ROW * 4.0)
	list.row_clicked.connect(func(kind: StringName, key: Variant) -> void: clicks.append([kind, key]))
	var people: Array[Dictionary] = []
	for index: int in range(6):
		people.append(row({"id": 30 + index, "name": "a renegade uruk", "type": "npc", "position": "resting", "target": "%d.uruk" % (index + 1)}))
	list.set_rows(people)
	await settle(2)
	check(is_equal_approx(RoomList.ROW, HudStyle.ROW) and list.rows.size() == 6 and list.row_rect(1).position.y == RoomList.ROW
		and list.row_rect(1).size.y == RoomList.ROW and list.rows_in_sight() == 4, "a row per figure, HudStyle.ROW high: four of six in sight")
	var whole: Dictionary = list.laid(2)
	check(whole == {"name": "renegade uruk", "state": "resting", "word": "3.uruk"}, "in a wide list a row is drawn whole: %s" % [whole])
	check(list.font().get_height(HudStyle.SMALL_SIZE) <= RoomList.ROW, "the small type fits its row")
	# Narrower and narrower: the word, then the state's ellipsis, then the state, then the name's.
	var full: float = list.width_of("renegade uruk") + list.width_of(RoomList.DOT + "resting")
	list.size.x = full + RoomList.PAD * 2.0 + RoomList.BAR + 2.0 + 6.0
	var narrow: Dictionary = list.laid(2)
	check(narrow == {"name": "renegade uruk", "state": "resting", "word": ""}, "too narrow for all three, the word at the end goes first: %s" % [narrow])
	list.size.x = list.width_of("renegade uruk") + list.width_of(RoomList.DOT) + RoomList.LEAST_STATE + 3.0 + RoomList.PAD * 2.0 + RoomList.BAR + 2.0
	narrow = list.laid(2)
	check(narrow["name"] == "renegade uruk" and str(narrow["state"]).ends_with("…") and str(narrow["state"]).begins_with("re") and narrow["word"] == ""
		and list.width_of("resting") > RoomList.LEAST_STATE + 3.0,
		"narrower, the state takes the ellipsis and the name stays whole: %s" % [narrow])
	list.size.x = list.width_of("renegade uruk") + RoomList.PAD * 2.0 + RoomList.BAR + 2.0 + 8.0
	narrow = list.laid(2)
	check(narrow == {"name": "renegade uruk", "state": "", "word": ""}, "with no room worth an ellipsis the state goes: %s" % [narrow])
	list.size.x = 70.0
	narrow = list.laid(2)
	check(str(narrow["name"]).ends_with("…") and str(narrow["name"]).begins_with("ren") and narrow["state"] == "" and narrow["word"] == ""
		and list.width_of(str(narrow["name"])) <= list.row_width(), "narrower still, the name takes it: %s" % [narrow])
	var counted := RoomList.new()
	root.add_child(counted)
	counted.size = Vector2(90.0, 32.0)
	var torches: Array[Dictionary] = InfoBar.thing_rows([thing(0, "A large torch lies here among the dust.", null, 3)] as Array[Dictionary])
	counted.set_rows(torches)
	var cut: Dictionary = counted.laid(0)
	# HUD v1 §4: a thing's row is MUME's own sentence for it, cut at its end.
	var cut_words: String = str(cut.get("sentence", cut["name"]))
	check(cut_words.ends_with("…") and counted.width_of(cut_words) + counted.width_of(" ×3") <= counted.row_width(),
		"a long thing is cut and its count kept whole: %s ×3" % [cut_words])
	counted.free()
	list.size = Vector2(320.0, RoomList.ROW * 4.0)
	await settle(2)
	# The scroll.
	check(is_equal_approx(list.max_scroll(), RoomList.ROW * 2.0) and is_equal_approx(list.scroll, 0.0), "six rows in four rows' height scroll by two")
	var at: Vector2 = list.get_global_rect().position + Vector2(60.0, 24.0)
	await wheel_at(at, true)
	check(is_equal_approx(list.scroll, RoomList.ROW * 2.0) and list.row_at(Vector2(60.0, 24.0)) == 3, "the wheel scrolls it: row 3 under the point row 1 was at")
	await wheel_at(at, true)
	check(is_equal_approx(list.scroll, RoomList.ROW * 2.0), "and no further than its end")
	# The pointer and the click.
	await pointer(at)
	check(list.hovered == 3, "the row under the pointer lights: %d" % list.hovered)
	await click_at(at)
	check(clicks == [[InfoBar.PERSON, 33]], "a click on a row says which figure it is: %s" % [clicks])
	await wheel_at(at, false)
	check(is_equal_approx(list.scroll, 0.0) and list.hovered == 1, "scrolled back under a still pointer, the row under it is another: %d" % list.hovered)
	await pointer(Vector2(600.0, 400.0))
	check(list.hovered == -1, "and none once the pointer has left")
	# Drawn again only for a change.
	var drawn: int = list.redraws
	var same: Array[Dictionary] = []
	for index: int in range(6):
		same.append(row({"id": 30 + index, "name": "a renegade uruk", "type": "npc", "position": "resting", "target": "%d.uruk" % (index + 1)}))
	list.set_rows(same)
	list.set_picked(null)
	check(list.redraws == drawn, "the same rows again are not drawn anew")
	list.set_picked(33)
	check(list.redraws == drawn + 1 and list.picked == 33, "a pick is: once")
	list.set_picked(33)
	same[0] = row({"id": 30, "name": "a renegade uruk", "type": "npc", "position": "sleeping", "target": "1.uruk"})
	list.set_rows(same)
	check(list.redraws == drawn + 2 and is_equal_approx(list.scroll, 0.0), "and a row that changed is, once")
	# One line in the rows' place.
	clicks.clear()
	list.set_rows([] as Array[Dictionary], InfoBar.NOT_OBSERVED)
	await click_at(at)
	check(list.text() == InfoBar.NOT_OBSERVED and list.row_at(Vector2(60.0, 8.0)) == -1 and list.hovered == -1 and clicks.is_empty(),
		"a list that says one line has no row to light or to click")
	list.free()

## The card's least height against the room panel's, in the same panel and the same room.
func least_height() -> void:
	var info := InfoBar.new()
	root.add_child(info)
	info.size = Vector2(480.0, 200.0)
	await settle(3)
	info.show_room("Old East Road", "Words.", "117089", "5825144")
	info.show_flags(PackedStringArray(["City", "sunlit"]))
	info.show_place("World", Vector3i(1, 2, 3), Vector3i(1, 2, 3), "")
	var crowd: Array[Dictionary] = []
	for index: int in range(12):
		crowd.append({"id": 40 + index, "name": "a rat", "position": "resting"})
	info.show_present_entries(crowd, [thing(0, "A torch lies here.")] as Array[Dictionary])
	var plain: Array[Dictionary] = [{"direction": "east"}, {"direction": "west"}]
	# Only a secret door is named on the doors' line (FEAT.27, 2026-10-15): the gate is a hidden one here.
	var door: Array[Dictionary] = [{"direction": "east", "door": true, "door_name": "gate", "flags": PackedStringArray(["hidden"])}]
	var flagged: Array[Dictionary] = [{"direction": "east", "door": true, "door_name": "gate", "flags": PackedStringArray(["climb"])}]
	info.show_exits(plain)
	await settle(3)
	var lowest: float = info.get_combined_minimum_size().y
	check(lowest <= OLD_PLAIN, "with twelve people and a thing the card's least height is no more than the room panel's was: %.1f against %.1f" % [lowest, OLD_PLAIN])
	var steed: Dictionary = {"id": 71, "name": "a hungry warg", "type": "npc", "position": "standing", "rider_name": "Stolb"}
	var rider: Dictionary = {"id": 72, "name": "Stolb", "type": "player", "position": "riding", "mount_name": "hungry warg"}
	var own: Dictionary = {"id": 73, "name": "a pony", "type": "npc", "position": "standing", "rider_name": "you"}
	info.show_present_entries([steed, rider, own] as Array[Dictionary], [] as Array[Dictionary])
	var listed: Array = info.people_list.rows.map(func(one: Dictionary) -> int: return one["key"])
	check(listed == [72, 73], "a mount another rides has no row of its own, its rider and your own mount have: %s" % str(listed))
	steed["fighting"] = "you"
	info.show_present_entries([steed, rider] as Array[Dictionary], [] as Array[Dictionary])
	check(info.people_list.rows.any(func(one: Dictionary) -> bool: return one["key"] == 71), "but one that fights you is listed")
	info.show_present_entries([] as Array[Dictionary], [] as Array[Dictionary])
	await settle(2)
	# Within the gaps between the lines (InfoBar.LINE_GAP): the lists themselves have no least height, they scroll.
	check(absf(info.get_combined_minimum_size().y - lowest) <= InfoBar.LINE_GAP * 2.0 + 0.5, "the lists add nothing to it: the same with nobody here")
	info.show_exits(door)
	await settle(3)
	check(info.get_combined_minimum_size().y <= OLD_DOOR and info.doors.visible, "nor with a door named: %.1f against %.1f" % [info.get_combined_minimum_size().y, OLD_DOOR])
	info.show_notice("No mapped exit down.", 100.0)
	await settle(3)
	check(info.get_combined_minimum_size().y <= OLD_DOOR_NOTICE, "nor with a notice under it: %.1f against %.1f" % [info.get_combined_minimum_size().y, OLD_DOOR_NOTICE])
	info.show_notice("", 0.0)
	info.show_exits(flagged)
	info.set_developer(true)
	await settle(3)
	check(info.get_combined_minimum_size().y <= OLD_DOOR_FLAGS and info.exit_flags.visible and info.place_column.visible,
		"nor with the developer options on, the place column and the raw flags back: %.1f against %.1f" % [info.get_combined_minimum_size().y, OLD_DOOR_FLAGS])
	info.free()

## The card in the game: the feed from Room.Chars and the room's contents, the sizes, the clicks, the body
## elsewhere, the dark, Discovery mode, the description and the developer's data.
func in_the_game() -> void:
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
	var hud: Hud = app.hud
	var info: InfoBar = hud.info
	var people: RoomList = info.people_list
	var things: RoomList = info.things_list
	var chars: RoomChars = app.room_chars
	var friends: FriendRules = app.session_controller.friends
	# A Man: of the free peoples, to whom an orc is of the other side.
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "race": "Man"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90}]])
	await settle(2)
	check(friends.side == "free" and chars.own_name == "Tester", "the character is a Man, of the free peoples: %s" % friends.side)
	app.navigator.confirm_room("1", true)
	await settle(3)
	check(not info.present_shown() and not people.visible and not things.visible and present(info).is_empty(),
		"a room with nobody and nothing in it has no lists")
	check(not hud.menu.registry.developer and not info.developer, "the developer options are off to begin with")

	# -- The street: who is who --
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": 11, "name": "a big orc", "type": "npc", "desc": "A big orc is here, fighting YOU.", "fighting": "you", "position": "fighting"},
		{"id": 12, "name": "a big orc", "type": "npc", "desc": "A big orc is resting here.", "position": "resting"},
		{"id": 13, "name": "a Bree-lander", "type": "npc", "desc": "A Bree-lander walks down the street.", "position": "standing"},
		{"id": 14, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is here, fighting a big orc.", "fighting": 11, "position": "fighting"},
		{"id": 15, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
			"position": "standing"},
		{"id": 16, "name": "a pony", "type": "npc", "desc": "A pony stands here.", "position": "standing", "riding": "you"},
		{"id": 17, "name": "Tester", "type": "ally"},
		{"id": 18, "name": "a stray dog", "type": "npc", "desc": "A stray dog sniffs about here.", "position": "standing"},
	]]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "position": "fighting"}]])
	# Until everyone has walked to their place and the camera has come round.
	await settle(90)
	# The word at a row's end is left out where it only repeats the name (landing B: Bree-lander, Gandalf, pony).
	var wanted: PackedStringArray = ["big orc · fighting you · 1.orc", "big orc · resting · 2.orc", "Bree-lander",
		"Gandalf · fighting big orc", "Barliman Butterbur · innkeeper · " + chars.exact_for(15), "pony · your mount",
		"stray dog · dog"]
	check(chars.exact_for(13) == "bree-lander" and chars.exact_for(14) == "gandalf" and chars.exact_for(16) == "pony" and chars.exact_for(15) != "barliman butterbur",
		"the words left out are the names over again: %s, %s, %s" % [chars.exact_for(13), chars.exact_for(14), chars.exact_for(16)])
	check(present(info).split("\n") == wanted and people.visible and not things.visible,
		"a row per figure in MUME's order, the group's member and the own mount among them and the player not: %s" % [present(info).split("\n")])
	var keys: Array = people.rows.map(func(one: Dictionary) -> int: return one["key"])
	check(keys == [11, 12, 13, 14, 15, 16, 18], "each row carries its figure's id: %s" % [keys])
	# FEAT.125: a row ends in the muted mark exactly where the mob database has no description of the creature.
	var marks: Array = people.rows.map(func(one: Dictionary) -> bool: return str(one["tail"]) == " " + Nameplate.MARK_GLYPH)
	var unexamined: Array = people.rows.map(func(one: Dictionary) -> bool: return app.occupants.unexamined(chars.occupants[one["key"]]))
	check(marks == unexamined and marks.has(true), "an unexamined creature's row carries the mark, the others not: %s" % [marks])
	var shades: Array = people.rows.map(func(one: Dictionary) -> Color: return one["colour"])
	check(shades == [HudStyle.ink(null, &"danger"), HudStyle.ink(null, &"warning"), HudStyle.ink(null, &"text"), ModeLetters.colour(null, "on"), HudStyle.ink(null, &"title"), ModeLetters.colour(null, "on"), HudStyle.ink(null, &"text")],
		"the orc fighting you red, the other warm (of the other side by its name); the Bree-lander plain (the player's side by the friend rules, but not his own); the group's member and the mount green; the innkeeper gold; the dog plain: %s" % [shades])
	check(people.rows[0]["state_colour"] == HudStyle.ink(null, &"danger") and (people.rows[1]["state_colour"] as Color).is_equal_approx(HudStyle.ink(null, &"text_dim")),
		"\"fighting you\" in the danger colour, \"resting\" dim")
	# Round 4: lines that start beside the player's frame stop short of it (InfoBar.set_cover()); the others take the
	# whole width.
	var full: float = info.column.size.x
	var beside: float = info.cover.position.x - info.column.position.x
	var starts_beside: bool = info.cover.has_area() and people.position.y + info.column.position.y < info.cover.end.y
	# A box container gives its children whole pixels (376 of a column 376.8 wide).
	check(absf(people.size.x - (beside if starts_beside else full)) < 1.0, "the people take the width left of the frame or the whole width: %.1f of %.1f (beside %.1f, starts beside %s, people at %.1f, cover %s)"
		% [people.size.x, full, beside, starts_beside, people.position.y + info.column.position.y, info.cover])
	# HUD v1 §4: the row is MUME's own sentence, the name in it in the side's colour.
	check(str(people.laid(0).get("sentence", "")).begins_with("A big orc is here, fightin") and str(people.laid(2).get("sentence", "")).begins_with("A Bree-lander walks"),
		"a row draws MUME's own sentence (cut beside the frame, round 4): %s" % [people.laid(0)])

	# -- The things --
	contents([thing(0, "A torch lies here.", null, 2), thing(1, "A wooden chest stands in the corner.", null, 1, "chest",
		{"open": false, "locked": true, "known": 1790000000})])
	await settle(3)
	check(things.visible and things.text() == "A torch lies here ×2\nchest · locked" and present(info).split("\n").size() == 9
		and present(info).begins_with(wanted[0]) and present(info).ends_with("chest · locked"),
		"the things stand under the people, and read after them: %s" % things.text())
	# HUD v1 §4: one flow, the things under the people, both the card's width, the exits under them.
	var things_beside: bool = info.cover.has_area() and things.position.y + info.column.position.y < info.cover.end.y
	check(things.get_global_rect().position.y >= people.get_global_rect().end.y - 0.5
		and (is_equal_approx(people.size.x, things.size.x) or starts_beside != things_beside),
		"the two stacked, as wide as one another where both stand beside the frame or both under it: %.1f and %.1f" % [people.size.x, things.size.x])
	check(info.exits.get_global_rect().position.y >= things.get_global_rect().end.y - 0.5, "the exits under them, MUME's order")

	# -- A click on a row, and a click on the figure --
	link.sent.clear()
	check(app.combat.targets.selected == 11 and people.picked == null, "the one the player fights is the target unasked; the row marks the selection, which is nobody: %s" % [people.picked])
	# Out of the fight, so that nothing is picked but by a click.
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "position": "standing"}]])
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 11, "fighting": null, "position": "standing"}]])
	app.combat.targets.select(-1)
	app.combat.targets.show(-1)
	await settle(3)
	check(app.combat.targets.selected < 0 and people.picked == null, "with nobody selected no row is marked")
	var clicked: Array[int] = []
	app.occupants.figure_clicked.connect(func(id: int) -> void: clicked.append(id))
	await click_figure(12)
	var by_scene: Array = picked_state()
	await settle(2)
	check(app.combat.targets.shown == 12 and app.combat.targets.selected < 0 and clicked == [12] and people.picked == 12,
		"a click on a figure in the scene selects it (the target stays), and its row is marked: %s" % [people.picked])
	app.combat.targets.show(-1)
	await settle(2)
	check(people.picked == null, "let go of, no row is marked")
	await pointer(row_point(people, 1))
	check(people.hovered == 1, "the row under the pointer lights")
	await click_at(row_point(people, 1))
	check(picked_state() == by_scene and app.combat.targets.shown == 12 and clicked == [12, 12],
		"a click on its row leaves what the click in the scene left, and says the figure was clicked as that does: %s against %s" % [picked_state(), by_scene])
	check(people.picked == 12, "and the row stays marked")
	await click_at(row_point(people, 3))
	var by_row: Array = picked_state()
	app.combat.targets.show(-1)
	app.thing_card.close()
	app.examine_popup.close()
	var quiet: QuietRead = app.session_controller.quiet
	quiet.on_session_state({"role": "driving", "upstream": "connected", "game": "playing", "quiet": 1})
	link.sent.clear()
	await click_figure(14)
	check(picked_state() == by_row and by_row[0] == 14 and clicked == [12, 12, 14, 14],
		"a group member's row picks his figure, as a click on him does: %s against %s" % [by_row, picked_state()])
	check(app.examine_popup.up() and str(quiet.out.get("text", "")).begins_with("examine ") and link.sent.is_empty(),
		"a left click on a figure examines it quietly and opens its dialog, and sends nothing else: %s %s" % [quiet.out.get("text", ""), link.sent])
	app.examine_popup.close()
	quiet.stop()
	# Tab, by the key's own action, steps on from the group's member to the innkeeper (the user, 2026-10-03: "let tab
	# iterate everyone, for now"). He is picked and his row marked, and that is all: a card is a click's, and nothing
	# is asked of him.
	app.thing_card.close()
	link.sent.clear()
	app.combat.targets.select(14)
	app.commands.run_bound("#target next")
	await settle(2)
	check(app.combat.targets.selected == 15 and app.combat.targets.shown == 14, "a pick by Tab lands on the keeper too, and the selection stays: %d" % app.combat.targets.shown)
	check(not app.thing_card.up() and link.sent.is_empty(), "and it opens no card and sends nothing: %s" % [link.sent])
	var before: Array = picked_state()
	await pointer(row_point(things, 1))
	check(things.hovered == 1 and people.hovered == -1, "a thing's row lights under the pointer")
	var said: Array = []
	var listen: Callable = func(kind: StringName, key: Variant) -> void: said.append([kind, key])
	info.row_clicked.connect(listen)
	await click_at(row_point(things, 1))
	check(said == [[InfoBar.THING, 1]] and picked_state() == before and link.sent.is_empty(),
		"a click on it is said, for its card, and picks nothing and sends nothing: %s" % [said])
	info.row_clicked.disconnect(listen)
	app.combat.targets.select(-1)

	# -- Twelve people and six things, at 1280 and at 1422 logical --
	var crowd: Array = []
	var kinds: Array = [["a big orc", "resting"], ["a snaga", "sleeping"], ["a watchman of the Bree guard", "standing"], ["a stray dog", "sitting"]]
	for index: int in range(12):
		crowd.append({"id": 50 + index, "name": kinds[index % 4][0], "type": "npc", "position": kinds[index % 4][1],
			"desc": "%s is %s here, and this line is long enough to wrap in any list." % [str(kinds[index % 4][0]).capitalize(), kinds[index % 4][1]]})
	var six: Array = [thing(0, "A torch lies here.", null, 3), thing(1, "A wooden chest stands in the corner.", null, 1, "chest", {"open": false, "locked": true}),
		thing(2, "The corpse of a big orc is lying here.", null, 1, "corpse"), thing(3, "A long sword has been left here.", "a long sword"),
		thing(4, "A large stone chest is here.", null, 1, "chest", {"open": true, "empty": true}, "2.chest"),
		thing(5, "A pile of copper coins glitters here.", "a pile of coins"), thing(6, "A leather water skin lies here.", "a water skin", 2)]
	for width: int in [1280, 1422]:
		root.size = Vector2i(width, 800)
		await settle(6)
		hud.room_width_share = info.prose_card_width() / float(width)
		hud.layout()
		await settle(3)
		link.feed([[Protocol.ROOM_CHARS_SET, []]])
		contents([])
		await settle(3)
		var lowest: float = info.get_combined_minimum_size().y
		var height: float = info.size.y
		link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
		contents(six)
		await settle(6)
		check(is_equal_approx(hud.screen.x, float(width)) and people.rows.size() == 12 and things.rows.size() == 7,
			"at %d logical: a row for each of twelve people and each of seven kinds of thing" % width)
		var one_each: bool = true
		var below: float = 0.0
		for index: int in range(12):
			one_each = one_each and is_equal_approx(people.row_rect(index).size.y, people.line_height()) \
				and is_equal_approx(people.row_rect(index).position.y + people.scroll, below)
			below += people.row_rect(index).size.y
		check(one_each, "each figure one row, one line high, the rows one under the other (people %.1f wide)" % people.size.x)
		check(not people.laid(0).has("lines") and not things.laid(0).has("lines"),
			"and nothing wraps on a card 80 characters wide: no row has lines of its own")
		var log_top: float = app.console.get_global_rect().position.y if app.console.visible else hud.screen.y
		if width == 1280:
			check(info.size.y > height and info.get_global_rect().end.y <= log_top + 0.5
				and (people.rows_in_sight() == 12 or info.get_global_rect().end.y >= log_top - InfoBar.LINE_GAP - 12.0),
				"Autoresize: the card grows downward to hold the crowd, short of the log: %.1f high (was %.1f), log at %.1f" % [info.size.y, height, log_top])
			info.set_autoresize(false)
			hud.layout()
			await settle(3)
		check(not info.autoresize and is_equal_approx(info.size.y, hud.screen.y * Hud.ROOM_HEIGHT) or info.size.y <= info.get_combined_minimum_size().y + 0.5,
			"Autoresize off: the card keeps its normal height: %.1f high, least %.1f" % [info.size.y, info.get_combined_minimum_size().y])
		check(people.max_scroll() > 0.0 and people.rows_in_sight() < 12,
			"and the people scroll: %d of 12 rows in sight in %.1f" % [people.rows_in_sight(), people.size.y])
		print("rows in sight at %d logical: people %d of 12, things %d of 7, lists %.1f high, card %s" % [width, people.rows_in_sight(),
			things.rows_in_sight(), people.size.y, info.size])
		# One notch is WHEEL_ROWS rows, as far as the list's end: the HUD v1 card is taller (ROOM_HEIGHT of the window),
		# so twelve people may overflow it by fewer rows than a notch.
		var notch: float = minf(RoomList.ROW * RoomList.WHEEL_ROWS, people.max_scroll())
		await wheel_at(row_point(people, 2), true)
		check(notch > 0.0 and is_equal_approx(people.scroll, notch) and is_equal_approx(things.scroll, 0.0),
			"the wheel over the people scrolls them, and not the things: %.1f of %.1f" % [people.scroll, notch])
		link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 50, "position": "standing"}]])
		await settle(2)
		check(is_equal_approx(people.scroll, notch) and people.rows[0]["state"] == "",
			"a figure that changes leaves the list scrolled where it was")
	root.size = Vector2i(1280, 800)
	info.set_autoresize(true)
	await settle(6)

	# -- The prose's fallback: a narrow card wraps again --
	# FEAT.27: the card fits 80 monospace characters by default; where the user drags it narrower than that, the
	hud.room_width_share = 0.2
	hud.layout()
	await settle(8)
	check(people.wrap and things.wrap and info.description.autowrap_mode != TextServer.AUTOWRAP_OFF
		and people.row_rect(0).size.y > people.line_height() and wrapped_whole(people, 0),
		"a card dragged narrower than 80 characters wraps its rows again: %.1f wide, row %.1f high" % [people.size.x, people.row_rect(0).size.y])
	hud.room_width_share = info.prose_card_width() / hud.screen.x
	hud.layout()
	await settle(8)
	check(not people.wrap and is_equal_approx(people.row_rect(0).size.y, people.line_height())
		and info.description.autowrap_mode != TextServer.AUTOWRAP_OFF,
		"and back at 80 characters wide the rows are one line each, the description still wrapped")

	# -- The body elsewhere, and the dark --
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 61, "name": "a big orc", "type": "npc", "position": "resting"}]]])
	contents([thing(0, "A torch lies here.")])
	await settle(3)
	await alt(true)
	app.navigator.ghost_step("east")
	await settle(2)
	check(app.body_view.current == "2" and app.body_view.body_room == "1" and present(info) == InfoBar.NOT_OBSERVED and people.visible and not things.visible,
		"a ghost in another room: the list says nothing is observed there: %s" % present(info))
	before = picked_state()
	said.clear()
	info.row_clicked.connect(listen)
	await click_at(people.get_global_rect().position + Vector2(40.0, 8.0))
	check(said.is_empty() and picked_state() == before and people.hovered == -1, "and takes no click")
	await alt(false)
	await settle(3)
	check(app.body_view.current == "1" and not app.body_view.peeking, "the ghost comes back")
	check(present(info) == "big orc · resting · orc\nA torch lies here", "back in the body, the room's own are back: %s" % present(info))
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	contents([], false)
	await settle(3)
	check(present(info) == InfoBar.TOO_DARK and people.visible and not things.visible,
		"a room MUME could not show, with nobody named: the list says it is too dark: %s" % present(info))
	await click_at(people.get_global_rect().position + Vector2(40.0, 8.0))
	check(said.is_empty() and picked_state() == before, "and takes no click")
	info.row_clicked.disconnect(listen)
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 61, "name": "a big orc", "type": "npc", "position": "resting"}]]])
	await settle(3)
	check(present(info) == "big orc · resting · orc", "whom Room.Chars names in the dark has his row all the same: %s" % present(info))
	contents([])

	# -- Discovery mode: a keeper's role only where it was seen in play --
	var keeper: Array = [{"id": 71, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn."},
		{"id": 72, "name": "a fat merchant", "type": "npc", "desc": "A fat merchant is here, waiting to buy or sell some goods."}]
	link.feed([[Protocol.ROOM_CHARS_SET, keeper]])
	await settle(3)
	check(people.rows[0]["state"] == "innkeeper" and people.rows[0]["colour"] == HudStyle.ink(null, &"title") and people.rows[1]["state"] == "shopkeeper",
		"with Discovery mode off a keeper has his role from whatever knows it: %s" % present(info))
	app.profile = {"mode": "explorer"}
	app.refresh_present()
	check(app.discovery.discovery_enabled() and people.rows[0]["state"] == "" and people.rows[0]["colour"] != HudStyle.ink(null, &"title"),
		"in Discovery mode an innkeeper known only from the mob database is nobody in particular: %s" % present(info))
	check(people.rows[1]["state"] == "shopkeeper" and people.rows[1]["colour"] == HudStyle.ink(null, &"title"),
		"one the room's own line says is a shopkeeper has his role")
	app.trade_windows.state.keeper_answered.emit("Barliman Butterbur", "innkeeper", false, "")
	await settle(3)
	check(people.rows[0]["state"] == "innkeeper" and people.rows[0]["colour"] == HudStyle.ink(null, &"title"),
		"and the innkeeper has his once MUME has answered him: %s" % present(info))
	app.profile = {}
	app.refresh_present()

	# -- The description: the name's tooltip, and in the flow under the name when asked for --
	contents([thing(0, "A torch lies here.")])
	await settle(3)
	check(people.visible and things.visible and not info.description.visible, "the lists stand, the description out of the flow, to begin with")
	check(info.title.tooltip_text == "Cobbles, and a lamp post.", "the description is the name's tooltip: '%s'" % info.title.tooltip_text)
	info.toggle.button_pressed = true
	await settle(3)
	var words: Rect2 = info.description.get_global_rect()
	check(info.description.visible and people.visible and things.visible and info.description.text == "Cobbles, and a lamp post."
		and words.position.y >= info.name_line.get_global_rect().end.y - 0.5 and words.end.y <= people.get_global_rect().position.y + 0.5,
		"Description in the room puts the words in the flow under the name, over the lists, which stay: %s" % [words])
	check(present(info).begins_with("Barliman Butterbur"), "what the lists read is kept")
	info.toggle.button_pressed = false
	await settle(3)
	check(not info.description.visible and people.visible and things.visible, "and unticked they go")

	# -- The developer's data --
	var exits: Array[Dictionary] = [{"direction": "east", "door": true, "door_name": "gate", "flags": PackedStringArray(["climb"])}]
	info.show_exits(exits)
	await settle(3)
	# HUD v1 §4: the room's number, the copy icon and Details stand on the name's line (FEAT.27); what only a
	# developer reads is in the Details window, never on the card.
	check(info.room_id_label.visible and info.room_id_label.text == "#1" and not info.place_column.visible and info.place_text().is_empty()
		and not info.exit_flags.visible and info.exits_text() == "Exits: [east]" and not info.doors.visible,
		"without the developer options: the number, no place column, no raw flags; the exits, and no doors' line for an ordinary door (FEAT.27): %s" % info.exits_text())
	check(info.room_id_label.get_global_rect().position.y < info.exits.get_global_rect().position.y - 0.5
		and info.details_button.visible and info.copy_id.visible
		and info.name_line.is_ancestor_of(info.room_id_label) and info.name_line.is_ancestor_of(info.copy_id)
		and info.name_line.is_ancestor_of(info.details_button)
		and info.copy_id.get_global_rect().end.x <= info.details_button.get_global_rect().position.x + 0.5
		and info.room_id_label.get_global_rect().end.x <= info.copy_id.get_global_rect().position.x + 0.5,
		"the number, the copy icon and Details on the name's line, in that order (FEAT.27)")
	# The user, 2026-10-15: they follow the name and its symbols, not pushed to the line's right end.
	var name_end: float = info.flags.get_global_rect().end.x if info.flags.visible else info.title.get_global_rect().end.x
	check(info.room_id_label.get_global_rect().position.x <= name_end + InfoBar.ID_GAP + 0.5
		and info.details_button.get_global_rect().end.x < info.name_line.get_global_rect().end.x - 40.0,
		"the number right after the name's symbols, Details right after the copy icon, the rest of the line empty: %s, %s, %s"
		% [name_end, info.room_id_label.get_global_rect(), info.details_button.get_global_rect()])
	# A long name is cut before the number and the icons, which stay whole on the line.
	var short_name: String = info.title.text
	info.title.text = "A Very Long Room Name That Goes On And On Past Any Card Width Whatsoever, Truly"
	info._place_name_line()
	check(info.details_button.get_global_rect().end.x <= info.name_line.get_global_rect().end.x + 0.5
		and info.title.get_global_rect().end.x <= info.room_id_label.get_global_rect().position.x + 0.5,
		"a long name gives way; the number and both icons stay on the line: %s, %s" % [info.title.get_global_rect(), info.details_button.get_global_rect()])
	info.title.text = short_name
	info._place_name_line()
	hud.menu.registry.set_developer(true)
	await settle(3)
	check(info.developer and info.room_id_label.text == "#1" and info.place_column.visible
		and info.place_text().begins_with("Type  ") and "X  0" in info.place_text(),
		"with it on: the place column: %s, %s" % [info.room_id_label.text, info.place_text()])
	check(info.exit_flags.visible and info.exits_text() == "Exits: [east]\nFlags: climb:e", "and the raw flags: %s" % info.exits_text())
	check(not info.place_column.is_inside_tree() and not info.exit_flags.is_inside_tree() and not info.details.visible,
		"neither on the card: both are the details window's, which is closed")
	await copy_id_checks(info)
	info.open_details()
	await settle(2)
	check(info.details.visible and "for developers" in info.details.text(), "Details opens the window, with its developer sections: %s"
		% info.details.text().left(400))
	var card: Rect2 = info.get_global_rect()
	# FEAT.27 asks for a window about twice as wide (880 px): beside the card where the screen has room for it, and
	# kept on the screen over the card where it has not (it is the foreground window, FIX.149).
	check(info.details.global_position.x + info.details.size.x <= hud.screen.x + 0.5
		and info.details.get_global_rect().end.y <= hud.screen.y + 0.5
		and (info.details.global_position.x >= card.end.x - 0.5
			or info.details.size.x >= hud.screen.x - card.end.x - RoomDetailsWindow.GAP * 2.0 - 0.5),
		"beside the card where the screen allows, kept on screen where it does not: %s and %s" % [info.details.get_global_rect(), card])
	await details_label_checks(info.details, "at its default width")
	# The narrowest the window may be dragged to: labels still whole, a value too squeezed beside its label goes under it.
	var wide_size: Vector2 = info.details.size
	info.details.size = Vector2(RoomDetailsWindow.LEAST.x, info.details.size.y)
	await details_label_checks(info.details, "at the narrowest width")
	info.details.size = wide_size
	await settle(2)
	info.details_button.pressed.emit()
	await settle(1)
	check(not info.details.visible, "the icon again puts it away")
	info.details.hide()
	hud.menu.registry.set_developer(false)
	await settle(3)
	check(info.room_id_label.visible and not info.place_column.visible and not info.exit_flags.visible and info.place_text().is_empty(),
		"and off again the developer's go, the number stays")
	check(info.copy_id.visible, "with its Copy button")
	check(info.people_list.tooltip_text.is_empty() and info.things_list.tooltip_text.is_empty()
		and people.mouse_filter == Control.MOUSE_FILTER_STOP, "the rows carry words only: no tooltip of their own, nor the card's")
	await undrawn_checks(info)
	await sighting_checks(app as MapExplorer, info)
	position_checks(app as MapExplorer, info)

func sighting_checks(world: MapExplorer, info: InfoBar) -> void:
	contents([])
	var herd: Array[Dictionary] = []
	for id: int in range(301, 306):
		herd.append({"id": id, "name": "a counted beast %s" % String.chr(id - 301 + 97), "type": "npc", "position": "standing"})
	link.feed([[Protocol.ROOM_CHARS_SET, herd]])
	await settle(3)
	var ui: Contexts.UiContext = world.contexts.ui
	var lists: Array[int] = [0]
	var rebuild: Callable = ui.host_refresh_present
	ui.host_refresh_present = func() -> void:
		lists[0] += 1
		rebuild.call()
	var counted := CountedDatabase.new()
	counted.persist = false
	world.occupants.database = counted
	world.occupants.mark_all()
	var marks: int = counted.asked
	check(marks == herd.size(), "a figure's mark asks the database once: %d" % marks)
	counted.asked = 0
	var recorded: Array[String] = []
	var note: Callable = func(key: String) -> void: recorded.append(key)
	world.mob_db.changed.connect(note)
	var seen: Array = []
	for beast: Dictionary in herd:
		seen.append([Protocol.ROOM_CHARS_UPDATE, {"id": beast["id"], "desc": "%s is grazing here." % beast["name"]}])
	link.feed(seen)
	print("Five sightings in one delivery: %d lists, %d database questions" % [lists[0], counted.asked])
	check(recorded.size() == herd.size(), "each of the five is a sighting: %s" % [recorded])
	check(lists[0] == 1, "five sightings in one delivery make one list: %d" % lists[0])
	check(counted.asked == 3 * herd.size(), "each changed figure's own mark, then every mark and every row once: %d" % counted.asked)
	check_current_rows(world, info)
	check(info.people_list.rows.map(func(row: Dictionary) -> int: return row["key"]) == world.room_chars.order, "the list keeps the room's order")
	lists[0] = 0
	world.mob_db.changed.emit("a counted beast a")
	check(lists[0] == 1, "a change outside a delivery shows at once: %d" % lists[0])
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": 303, "fighting": "you"}],
		[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "blow", "actor": "a counted beast c", "target": "you", "outcome": "hit"}]])
	check(info.people_list.pulses.has(303), "a blow finds the row of the attacker named just before it: %s" % [info.people_list.pulses])
	world.mob_db.changed.disconnect(note)
	world.occupants.database = world.mob_db
	ui.host_refresh_present = rebuild
	counted.free()
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	await settle(3)

func position_checks(world: MapExplorer, info: InfoBar) -> void:
	contents([])
	var ui: Contexts.UiContext = world.contexts.ui
	var session: SessionController = world.session_controller
	session.on_remote_position(position_at(world.catalogue, "1"))
	var rebuilt: Array[String] = []
	var rebuild: Callable = ui.host_refresh_present
	ui.host_refresh_present = func() -> void:
		rebuilt.append(world.body_view.current)
		rebuild.call()
	session.on_remote_position(position_at(world.catalogue, "2"))
	print("Room card rebuilds per mapped move: %d" % rebuilt.size())
	check(rebuilt == ["2"] and world.body_view.body_room == "2", "one list for the destination before movement returns: %s" % [rebuilt])
	check_current_rows(world, info)
	rebuilt.clear()
	session.on_remote_position(position_at(world.catalogue, "2"))
	print("Room card rebuilds on reconfirmation: %d" % rebuilt.size())
	check(rebuilt == ["2"], "a same-room confirmation refreshes immediately: %s" % [rebuilt])
	check_current_rows(world, info)
	var told: Array[String] = []
	var hear: Callable = func(words: String, _colour: String) -> void: told.append(words)
	ui.status.told.connect(hear)
	for room: String in ["1", "2"]:
		session.on_remote_position({"sync": {"how": MapMatch.TRACKED, "room": room, "count": 1}})
		session.on_remote_position(position_at(world.catalogue, room))
	ui.status.told.disconnect(hear)
	check(world.body_view.body_room == "2" and told.filter(func(words: String) -> bool: return words.contains("MMapper")).is_empty(),
		"a position going between tracked and confirmed says nothing: %s" % [told])
	rebuilt.clear()
	session.on_remote_position({"sync": {"how": MapMatch.SEARCHING}})
	check(rebuilt == ["2"], "a search updates the list before returning: %s" % [rebuilt])
	check_current_rows(world, info)
	rebuilt.clear()
	session.on_remote_position(position_at(world.catalogue, "1"))
	check(rebuilt == ["1"], "a recovered position updates the list once: %s" % [rebuilt])
	check_current_rows(world, info)
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 61, "name": "a big orc", "type": "npc", "position": "resting"}]]])
	check(present(info) == "big orc · resting · orc", "a later people change remains immediate: %s" % present(info))
	world.navigator.ghost_step("east")
	check(world.body_view.peeking and present(info) == InfoBar.NOT_OBSERVED, "the ghost has no room list away from the body")
	rebuilt.clear()
	session.on_remote_position(position_at(world.catalogue, "2"))
	print("Room card rebuilds during peek: %d" % rebuilt.size())
	check(rebuilt == ["2"], "one list when the body reaches the ghost")
	ui.host_refresh_present = rebuild
	check(world.body_view.peeking and world.body_view.body_room == "2", "the body moves while peeking")
	check_current_rows(world, info)
	world.navigator.end_peek()
	check_current_rows(world, info)

func check_current_rows(world: MapExplorer, info: InfoBar) -> void:
	var rows: String = present(info)
	var people: bool = info.people_list.visible
	var things: bool = info.things_list.visible
	world.refresh_present()
	check(rows == present(info) and people == info.people_list.visible and things == info.things_list.visible,
		"immediate room text and visibility match a fresh rebuild in " + world.body_view.current)

func undrawn_checks(info: InfoBar) -> void:
	var people: Array[Dictionary] = []
	for id: int in range(101, 101 + RoomOccupants.DRAWN_MOST + 8):
		people.append({"id": id, "name": "an orc", "type": "npc", "position": "standing"})
	link.feed([[Protocol.ROOM_CHARS_SET, people]])
	await settle(3)
	check(info.undrawn_label.is_visible_in_tree() and info.undrawn_label.text == "+8 more" and RoomOccupantsDrawn.undrawn(app.occupants) == 8,
		"eight without a figure are said: %s" % info.undrawn_label.text)
	check(info.words_rect().encloses(info.undrawn_label.get_global_rect().intersection(info.words_rect()))
		and info.undrawn_label.global_position.y >= info.people_list.get_global_rect().end.y, "under the people")
	link.feed([[Protocol.ROOM_CHARS_REMOVE, 101]])
	check(info.undrawn_label.text == "+7 more", "one leaves and one fewer is missing: %s" % info.undrawn_label.text)
	for id: int in range(102, 109):
		link.feed([[Protocol.ROOM_CHARS_REMOVE, id]])
	check(not info.undrawn_label.visible and RoomOccupantsDrawn.undrawn(app.occupants) == 0, "all drawn, nothing said")

## The id's copy icon, with the developer options on (FEAT.27): right after the number on the name's line and short of
## the Description button; a click on it copies the map's number as plain digits and the notice under the exits says
## so. A headless display has no clipboard (ConsolePanel.has_clipboard()), so there the number is read through
## InfoBar.room_id_copied(), the string the press hands to DisplayServer.clipboard_set().
func copy_id_checks(info: InfoBar) -> void:
	# Autoresize may still be easing the card back to its height (Hud.step_room()): the button is measured once still.
	var hud: Hud = app.hud
	for frame: int in range(240):
		if is_equal_approx(hud.room_height_now, hud.room_target()):
			break
		await process_frame
	await settle(2)
	var button: Button = info.copy_id
	var id_rect: Rect2 = info.room_id_label.get_global_rect()
	var rect: Rect2 = button.get_global_rect()
	check(button.visible and button.icon != null and button.tooltip_text == "Copy the map room number"
		and rect.position.x >= id_rect.end.x and rect.position.x - id_rect.end.x <= InfoBar.ID_GAP + 1.0,
		"a copy icon right after the number, its word as its name: %s after %s" % [rect, id_rect])
	var number: String = info.room_id_label.text.trim_prefix("#").get_slice(" ", 0)
	check(number.is_valid_int() and info.room_id_copied() == number, "what it copies is the map's number, digits only: '%s' for %s"
		% [info.room_id_copied(), info.room_id_label.text])
	info.show_notice("")
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set("not the number")
	await click_at(rect.get_center())
	await settle(2)
	check(info.notice.visible and info.notice.text == "Copied room number " + number, "a click on it says so in the notice: '%s'" % info.notice.text)
	if ConsolePanel.has_clipboard():
		check(DisplayServer.clipboard_get() == number, "and the number is on the clipboard: '%s'" % DisplayServer.clipboard_get())
	else:
		print("copy_id_checks: no clipboard on this display; the copied string was read through room_id_copied()")
	info.show_notice("")

## Whether row `index` of `list` reads whole over its wrapped lines (RoomList.wrap): the lines' words together are the
## row's sentence (or name, state and word) with its tail, and no line is wider than the rows' width.
func wrapped_whole(list: RoomList, index: int) -> bool:
	var shown: Dictionary = list.laid(index)
	var joined: String = ""
	for runs: Array in shown.get("lines", []):
		var line: String = ""
		for run: Array in runs:
			line += str(run[0])
		if list.width_of(line) > list.row_width() + 0.5:
			return false
		joined += line + " "
	var row: Dictionary = list.rows[index]
	var wanted: String = ""
	for run: Array in list.row_runs(row):
		wanted += str(run[0])
	return joined.replace(" ", "") == wanted.replace(" ", "") and not joined.strip_edges().is_empty() \
		and is_equal_approx(list.row_rect(index).size.y, list.line_height() * maxf((shown.get("lines", []) as Array).size(), 1.0))
