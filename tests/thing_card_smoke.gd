# tier: fast
extends "res://tests/test_support.gd"

# The thing card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog", landing B), synthetic: the world scene on a small catalogue
# made here, a link that says it is attached and records what would have been sent, fed Room.Chars, the group and
# MMapper.Room.Contents by hand.
#
# The one list of verbs (SubjectVerbs) for each kind of subject: a creature, a keeper (a creature with his role's
# verbs first: tests/keeper_card_smoke.gd), a player, a member of the group, a plain thing with and without a sure
# word, a container by what is known
# of it, a corpse; and that the right-click room menu's entries are that list, word for word and in its order, for
# a figure and for a container. That a click on a figure in the scene and a click on its row select it and open its
# card when calm, and only pick it in a fight, while a thing's row and a click on a container open a card in a
# fight too; that no card opens with the pointer taken, with Space or Shift held, or under the large map; that a
# second click on the subject, a click elsewhere, Escape, the camera moving, the subject leaving, the room
# changing and a fight starting put it away, and a click on another subject moves it; that the card stands in the
# world's part of the screen, beside its subject and never over it or over the player's figure, and keeps the
# hover card down. That Examine sends `examine 2.orc` once the action model was asked, and nothing where the model
# says no; that Ask, Say and Tell put their words on the command line with the caret after them and send nothing;
# that Follow and Protect send what the menu's entries send; that a mark marks and sends nothing; that Unlock,
# Look in and Get send the container menu's commands; that everything that sends or types is off while this
# client observes; that opening a card sends nothing; that the card's lines follow the subject's state. And, of the
# room card: the word at a row's end is left out where it only repeats the name, and a click on a row takes the
# keys from the command line.
#
#   ./run.sh --headless --script tests/thing_card_smoke.gd

const ContainerView = preload("res://src/runtime/features/container_view.gd")

## A link that says it is attached, drives or only observes, and records what would have been sent.
const ORC: int = 11
const ORC2: int = 12
const KEEPER: int = 13
const GANDALF: int = 14
const BOROMIR: int = 15
## The room's things, by their index in its contents.
const TORCH: int = 0
const CHEST: int = 1
const CORPSE: int = 2
const SWORD: int = 3

const MARKS: PackedStringArray = ["Mark as friend", "Do not anger", "(Clear mark)"]

var failed: bool = false
var app: Node3D
var link: OfflineLink
var card: ThingCard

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

## A press and release at a point of the canvas, as the mouse gives it.
func click_at(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, double: bool = false) -> void:
	await pointer(at)
	var point: Vector2 = root.get_final_transform() * at
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	down.pressed = true
	down.double_click = double
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## A key pressed or let go, as the keyboard gives it.
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = code == KEY_SHIFT and pressed
	Input.parse_input_event(event)
	await settle(2)

func card_on(id: int) -> void:
	app.examine_popup.close()
	app.combat.targets.show(id)
	card.click_figure(id)
	await settle(2)

func labels_sent() -> PackedStringArray:
	return PackedStringArray(link.sent.filter(func(line: String) -> bool: return line.begins_with("label ")))

func attacks_sent() -> Array:
	return link.sent.filter(func(line: String) -> bool: return line.begins_with("kill ") or line.begins_with("hit "))

func the_clicks(at: Vector2, what: String) -> void:
	var targets: TargetState = app.combat.targets
	var quiet: QuietRead = app.session_controller.quiet
	quiet.on_session_state({"role": "driving", "upstream": "connected", "game": "playing", "quiet": 1})
	var waiting: int = app.examine_popup.waiting()
	var selected: int = targets.selected
	app.examine_popup.close()
	targets.show(-1)
	link.sent.clear()
	await click_at(at)
	check(app.examine_popup.up() and app.examine_popup.figure == ORC2 and targets.shown == ORC2 and targets.selected == selected and not card.up()
		and quiet.out.get("text", "") == "examine 2.orc" and app.examine_popup.waiting() == waiting + 1 and link.sent.is_empty(),
		"a left click %s examines the figure, opens its dialog and selects it, and sets no target: %s" % [what, link.sent])
	await click_at(at, MOUSE_BUTTON_LEFT, true)
	var first: PackedStringArray = labels_sent()
	check(first.size() == 1 and Array(first) == Array(link.sent) and str(first[0]).begins_with("label 2.orc ") and str(first[0]).get_slice(" ", 2) in targets.label_words
		and app.examine_popup.up() and app.examine_popup.waiting() == waiting + 1 and targets.selected == selected,
		"the second click of a double %s sends one label, keeps the dialog and examines no more: %s" % [what, link.sent])
	app.examine_popup.close()
	link.sent.clear()
	await click_at(at)
	await click_at(at, MOUSE_BUTTON_LEFT, true)
	check(labels_sent().is_empty(), "a double %s while a label is pending sends no label: %s" % [what, link.sent])
	targets.label_pending = {}
	app.examine_popup.close()
	link.sent.clear()
	await click_at(at)
	await click_at(at, MOUSE_BUTTON_LEFT, true)
	var second: PackedStringArray = labels_sent()
	check(second.size() == 1 and second[0] != first[0], "another double %s gives another word: %s, %s" % [what, first, second])
	targets.label_pending = {}
	app.examine_popup.close()
	link.sent.clear()
	await click_at(at, MOUSE_BUTTON_RIGHT)
	check(targets.selected == ORC2 and link.sent.is_empty() and not app.examine_popup.up() and not card.up(),
		"a right click %s targets the figure and sends nothing: %s %s" % [what, targets.selected, link.sent])
	var marks: BodyMarks = app.occupants.view_of(ORC2).marks
	check(marks.target_ring != null and marks.target_ring.visible, "and the figure wears the target's ring")
	check(attacks_sent().is_empty(), "no click attacks: %s" % [link.sent])
	targets.select(selected)
	targets.label_pending = {}
	quiet.stop()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)

func press_row_twice(people: RoomList, first: int, between: Array) -> void:
	app.examine_popup.close()
	app.combat.targets.label_pending = {}
	link.sent.clear()
	var at: Vector2 = row_point(people, first)
	await click_at(at)
	link.feed(between)
	await settle(2)
	await click_at(at, MOUSE_BUTTON_LEFT, true)

func restore_street(street: Array) -> void:
	app.combat.targets.label_pending = {}
	app.examine_popup.close()
	link.feed([ProtocolFrames.room_chars_set(street)])
	await figures_still([ORC, ORC2, KEEPER, GANDALF, BOROMIR], "the street stands as it was")
	link.sent.clear()

func rows_that_move(street: Array, people: RoomList) -> void:
	var under: Vector2 = row_point(people, GANDALF)
	await press_row_twice(people, GANDALF, [[Protocol.ROOM_CHARS_REMOVE, KEEPER]])
	check(people.rows[people.row_at(under - people.get_global_rect().position)]["key"] == BOROMIR, "the rows moved up under the pointer")
	var sent: PackedStringArray = labels_sent()
	check(sent.size() == 1 and str(sent[0]).begins_with("label gandalf "), "a double click on rows that moved labels the figure of its first press: %s" % [link.sent])
	await restore_street(street)
	await press_row_twice(people, GANDALF, [[Protocol.ROOM_CHARS_REMOVE, GANDALF]])
	check(labels_sent().is_empty(), "the first press's figure gone, a double click labels nobody: %s" % [link.sent])
	await restore_street(street)

func label_while_stirred(street: Array, people: RoomList) -> void:
	var chars: RoomChars = app.room_chars
	var clock: Callable = chars.clock
	var now: float = clock.call()
	chars.clock = func() -> float: return now
	await press_row_twice(people, ORC2, [[Protocol.ROOM_CHARS_ADD, {"id": 90, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here."}]])
	check(labels_sent().is_empty(), "a double click just after another orc arrived sends no label: %s" % [link.sent])
	chars.clock = clock
	await restore_street(street)

## The middle of the row of a list whose key is `wanted`, on the canvas.
func row_point(list: RoomList, wanted: int) -> Vector2:
	for index: int in range(list.rows.size()):
		if list.rows[index]["key"] == wanted:
			return list.get_global_rect().position + list.row_rect(index).get_center()
	check(false, "no row for %d in %s" % [wanted, list.text()])
	return Vector2.ZERO

## Where a figure of the room is on screen, at its chest.
func figure_point(id: int) -> Vector2:
	var view: EntityView = app.occupants.view_of(id)
	return app.get_viewport().get_camera_3d().unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0))

func own_point() -> Vector2:
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var found: PackedStringArray = []
	for tenth: int in range(1, 19):
		for aside: float in [0.0, -12.0, 12.0]:
			var at: Vector2 = camera.unproject_position(app.actor.global_position + Vector3(0.0, tenth * 0.1, 0.0)) + Vector2(aside, 0.0)
			var context: Dictionary = {}
			var kind: String = app.commands.object_at(at, false, context)
			if kind == CommandRunner.OWN_FIGURE:
				return at
			found.append("%s %s %s" % [at.round(), kind, context.get("figure", "")])
	check(false, "some point of the player's own figure is free to click (shown %s): %s" % [app.actor.is_visible_in_tree(), found])
	return Vector2(-1.0, -1.0)

## Waits, by the clock (10 s at the most, then the test fails), until none of `ids` has moved for ten frames.
func figures_still(ids: Array[int], what: String) -> void:
	var state: Dictionary = {"at": [], "still": 0}
	await await_until(func() -> bool:
		var at: Array[Vector3] = []
		for id: int in ids:
			at.append(app.occupants.view_of(id).global_position)
		var same: bool = at.size() == state["at"].size()
		if same:
			for index: int in range(at.size()):
				same = same and at[index].distance_to(state["at"][index]) < 0.0001
		state["still"] = state["still"] + 1 if same else 0
		state["at"] = at
		return state["still"] >= 10, 10.0, what)

## Where a container of the room is on screen: the middle of what stands for it.
func container_point(index: int) -> Vector2:
	return (card.containers.screen_rect_of(index, app.get_viewport().get_camera_3d()) as Rect2).get_center()

## Where a container of the room is in sight: the middle of the part of what stands for it inside the world's part
## of the screen, clear of the HUD (empty where none of it is). Since HUD v1 slice 1 (b7e5aa4ba; 084640365 keeps the
## action block at rest out of free_rect) the cells stand in the bottom middle, over the room's front edge, where the
## chest of this scene stands half under the fight line.
func container_seen(index: int) -> Vector2:
	var seen: Rect2 = (card.containers.screen_rect_of(index, app.get_viewport().get_camera_3d()) as Rect2).intersection(card.world_rect())
	return seen.get_center() if seen.has_area() else Vector2(-1.0, -1.0)

## The HUD's controls drawn at `point` that would take a click there.
func pointer_takers(point: Vector2) -> Array[String]:
	var found: Array[String] = []
	var stack: Array[Node] = [app.hud]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var control := node as Control
		if control != null and control.is_visible_in_tree() and control.mouse_filter != Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(point):
			found.append(str(control.name))
	return found

## A point of the world with no figure and no container under it.
func empty_point() -> Vector2:
	var hud: Hud = app.hud
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	for share: Vector2 in [Vector2(0.5, 0.12), Vector2(0.3, 0.12), Vector2(0.7, 0.12), Vector2(0.5, 0.3), Vector2(0.2, 0.5)]:
		var at: Vector2 = hud.free_rect.position + hud.free_rect.size * share
		if app.occupants.figure_at(at, camera) < 0 and card.container_at(at) < 0:
			return at
	check(false, "no empty point of the world found")
	return hud.free_rect.position + Vector2(4.0, 4.0)

## An object as MMapper.Room.Contents lists it.
static func thing(index: int, line: String, name: Variant = null, count: int = 1, keyword: Variant = null, state: Dictionary = {},
		target: Variant = null) -> Dictionary:
	var full: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	full.merge(state, true)
	return {"index": index, "line": line, "name": name, "count": count, "container": keyword != null, "keyword": keyword,
		"target": target if target != null else keyword, "state": full}

## Sends MMapper.Room.Contents for the body's room, as MMapper writes it.
func contents(objects: Array) -> void:
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 700 + int(app.body_view.body_room), "seen": true,
		"entered": true, "objects": objects}]])

## FEAT.58: a right-click on a figure opens the details dialog instead of a menu. Its buttons, as SubjectVerbs.read()
## writes a list ("(Open)" for a disabled one), with Examine, which opened the dialog, put back before Ask or Tell.
func dialog_words() -> PackedStringArray:
	var words: PackedStringArray = []
	# The verbs by the subject, then the marks in the foot row (FEAT.437).
	for button: Node in app.examine_popup.actions.get_children() + app.examine_popup.foot.get_children():
		# Consider and Give are the dialog's own buttons, not figure verbs (FEAT.58 step 2).
		if button is Button and not str(button.name) in ["consider", "give"]:
			words.append("(%s)" % (button as Button).text if (button as Button).disabled else (button as Button).text)
	var at: int = -1
	for word: String in ["Ask", "(Ask)", "Tell", "(Tell)"]:
		if at < 0:
			at = words.find(word)
	words.insert(maxi(at, 0), "Examine" if app.examine_popup.examine_allowed else "(Examine)")
	return words

## A button of the open dialog pressed, by its text.
func press_dialog(text: String) -> bool:
	for button: Node in app.examine_popup.actions.get_children() + app.examine_popup.foot.get_children():
		if button is Button and (button as Button).text == text:
			(button as Button).pressed.emit()
			return true
	return false

## The room card's text without FEAT.125's mark of an unexamined creature, which follows the shipped mob database
## (checked by itself where the rows are first read).
static func present(info: InfoBar) -> String:
	return info.present_text().replace(" " + Nameplate.MARK_GLYPH, "")

## The room menu's entries under the heading `named`, down to the next heading or the menu's end, as
## SubjectVerbs.read() writes a list: "Examine", "(Open)" for a disabled one. The first line with no words under
## the heading is the one over the marks and is left out; a second begins another group (a provider's).
func menu_words(named: String) -> PackedStringArray:
	if app.examine_popup.up():
		return dialog_words()
	var menu: PopupMenu = app.room_context
	var words: PackedStringArray = []
	var inside: bool = false
	var lines: int = 0
	for index: int in range(menu.item_count):
		if menu.is_item_separator(index):
			if menu.get_item_text(index) == named:
				inside = true
				lines = 0
			elif not menu.get_item_text(index).is_empty():
				inside = false
			else:
				lines += 1
				inside = inside and lines < 2
			continue
		if inside:
			words.append("(%s)" % menu.get_item_text(index) if menu.is_item_disabled(index) else menu.get_item_text(index))
	return words

## The room menu's id for the entry that reads `text`, or -1.
func menu_id(text: String) -> int:
	var menu: PopupMenu = app.room_context
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == text and not menu.is_item_separator(index):
			return menu.get_item_id(index)
	return -1

## The card of a figure (its row in `list`) or a thing, up: put away first, so that the click is no second click.
func show_card(list: RoomList, wanted: int) -> void:
	card.close()
	await click_at(row_point(list, wanted))

## The room menu opened by a right click's way in at `at`, and what it has under `named`.
## The room menu at `at`. FEAT.125 made a right click on a chest or a corpse its examine (Right on item); a player who
## unbinds Right on item gets the room menu there, and that is the menu read here.
func menu_at(at: Vector2, named: String) -> PackedStringArray:
	app.examine_popup.close()
	link.sent.clear()
	app.room_context.clear()
	var figure: int = app.occupants.figure_at(at, app.get_viewport().get_camera_3d())
	if figure >= 0:
		card.examine_dialog(figure)
		return menu_words(named)
	var key: String = InputBindings.PLAY + "|Right on item"
	var bound: Dictionary = app.commands.bindings()._bound
	var was: Variant = bound.get(key)
	bound.erase(key)
	app.room_menu.show_room_context(at)
	if was != null:
		bound[key] = was
	return menu_words(named)

func read(verbs: Array[Dictionary]) -> PackedStringArray:
	return SubjectVerbs.read(verbs)

func verb_of(verbs: Array[Dictionary], id: StringName) -> Dictionary:
	for one: Dictionary in verbs:
		if one["id"] == id:
			return one
	return {}

func read_buttons(own: OwnCard) -> PackedStringArray:
	var words: PackedStringArray = []
	for button: Button in own.buttons:
		words.append(button.text)
	return words

func run() -> void:
	lists_alone()
	await in_the_game()
	end_test(1 if failed else 0)

func lists_alone() -> void:
	var none: Array[Dictionary] = []
	var orc: Array[Dictionary] = SubjectVerbs.figure({"name": "a big orc", "type": "npc"}, "2.orc", none, "", "")
	check(read(orc) == PackedStringArray(["Examine", "Ask", "Say", "Nod", "Group", "Track"]) + MARKS, "a creature: Examine, Ask, Say, Nod, Group, Track, then the marks: %s" % [read(orc)])
	check(not "Hit" in read(orc) and not "Assist" in read(orc) and not "Look" in read(orc), "no Hit, no Assist and no Look on a card")
	var examine: Dictionary = verb_of(orc, &"examine")
	check(examine["kind"] == SubjectVerbs.SEND and examine["command"] == "examine 2.orc" and examine["action"] == &"look" and examine["hint"] == "examine 2.orc",
		"Examine sends `examine 2.orc`, asked of the model as a look, and says so in its hint: %s" % [examine])
	check(verb_of(orc, &"ask")["kind"] == SubjectVerbs.LINE and verb_of(orc, &"ask")["command"] == "ask 2.orc "
		and verb_of(orc, &"say")["kind"] == SubjectVerbs.LINE and verb_of(orc, &"say")["command"] == "say ",
		"Ask and Say are for the command line: `ask 2.orc ` and `say `")
	var mob_group: Dictionary = verb_of(orc, &"group")
	check(mob_group["kind"] == SubjectVerbs.SEND and mob_group["command"] == "group 2.orc" and mob_group["action"] == &"group"
		and mob_group["hint"] == "group 2.orc" and bool(mob_group["enabled"]),
		"Group on a creature sends `group 2.orc`, asked of the model as group: %s" % [mob_group])
	var nameless_mob: Array[Dictionary] = SubjectVerbs.figure({"name": "a big orc", "type": "npc"}, "", none, "", "")
	check(not bool(verb_of(nameless_mob, &"group")["enabled"]) and verb_of(nameless_mob, &"group")["hint"] == SubjectVerbs.NO_WORD,
		"Group is disabled with NO_WORD when no target is known")
	check(verb_of(orc, &"track")["kind"] == SubjectVerbs.SEND and verb_of(orc, &"track")["command"] == "track orc" and verb_of(orc, &"track")["action"] == &"track"
		and bool(verb_of(orc, &"track")["enabled"]),
		"Track on 2.orc sends `track orc`, asked of the model as track: %s" % [verb_of(orc, &"track")])
	check(verb_of(orc, &"mark.friend")["kind"] == SubjectVerbs.MARK and verb_of(orc, &"mark.friend")["mark"] == FriendRules.FRIEND
		and verb_of(orc, &"mark.anger")["mark"] == FriendRules.ANGER and verb_of(orc, &"mark.clear")["mark"] == SubjectVerbs.CLEAR
		and verb_of(orc, &"mark.friend")["command"] == "", "the marks carry their word and no command")
	var keeper: Array[Dictionary] = SubjectVerbs.figure({"name": "Barliman Butterbur", "type": "npc"}, "butterbur", none, "", "anger")
	check(read(keeper) == PackedStringArray(["Examine", "Ask", "Say", "Nod", "Group", "Track", "Mark as friend", "Do not anger", "Not a friend"]),
		"a keeper with no role's verbs handed in has a creature's list; one the rules speak for can be overruled: %s" % [read(keeper)])
	var state := FollowersState.new()
	var stranger: Array[Dictionary] = SubjectVerbs.figure({"name": "Boromir", "type": "ally"}, "boromir", state.bond_offers("Boromir", false), "", "")
	check(read(stranger) == PackedStringArray(["Examine", "Tell", "Whois", "Say", "Nod", "Follow Boromir", "Stop following", "Group", "Track"]) + MARKS,
		"a player: Examine, Tell, Whois, Say, Nod, Follow, Stop following, Group, then the marks: %s" % [read(stranger)])
	check(verb_of(stranger, &"tell")["command"] == "tell Boromir " and verb_of(stranger, &"tell")["kind"] == SubjectVerbs.LINE
		and verb_of(stranger, &"examine")["command"] == "examine boromir" and verb_of(stranger, &"ask").is_empty(),
		"Tell is for the command line, `tell Boromir `; a player is examined by his name and has no Ask")
	check(verb_of(stranger, &"follow")["command"] == "follow boromir" and verb_of(stranger, &"follow")["action"] == &"follow"
		and verb_of(stranger, &"follow")["kind"] == SubjectVerbs.SEND and verb_of(stranger, &"follow").has("offer"),
		"Follow sends the offer's own command, asked of the model as a follow")
	check(verb_of(stranger, &"whois")["command"] == "whois Boromir" and verb_of(orc, &"whois").is_empty(), "Whois asks about a player by name, never a creature")
	var hidden: Array[Dictionary] = SubjectVerbs.figure({"name": "*an Elf*", "type": "enemy"}, "elf", none, "", "")
	check(verb_of(hidden, &"whois").is_empty(), "a player whose name is not known has no Whois: %s" % [read(hidden)])
	var player_group: Dictionary = verb_of(stranger, &"group")
	check(player_group["kind"] == SubjectVerbs.SEND and player_group["command"] == "group boromir" and player_group["action"] == &"group"
		and player_group["hint"] == "group boromir" and bool(player_group["enabled"]),
		"Group on a player sends `group boromir`, asked of the model as group: %s" % [player_group])
	var member: Array[Dictionary] = SubjectVerbs.figure({"name": "Gandalf", "type": "ally"}, "gandalf", state.bond_offers("Gandalf", true), "", "friend")
	check(read(member) == PackedStringArray(["Examine", "Tell", "Whois", "Say", "Nod", "Follow Gandalf", "Stop following", "Protect Gandalf", "Group", "Track", "Mark as friend",
		"Do not anger", "Not a friend"]), "a member of the group has Protect, Group and Track too: %s" % [read(member)])
	check(verb_of(member, &"protect")["command"] == "protect gandalf" and verb_of(member, &"protect")["action"] == &"protect",
		"Protect sends `protect gandalf`, asked of the model as a protect")
	check(verb_of(member, &"abandon").is_empty(), "a player who does not follow has no Abandon")
	var bonds := FollowersState.new()
	bonds.take_bonds({"players": ["Gandalf"]})
	var trailing: Array[Dictionary] = SubjectVerbs.figure({"name": "Gandalf", "type": "ally"}, "gandalf", bonds.bond_offers("Gandalf", true), "", "")
	var drop: Dictionary = verb_of(trailing, &"abandon")
	check(drop.get("text", "") == "Abandon Gandalf" and drop.get("command", "") == "drop gandalf" and drop.get("action", &"") == &"abandon"
		and drop.has("offer") and verb_of(SubjectVerbs.figure({"name": "Boromir", "type": "ally"}, "boromir", bonds.bond_offers("Boromir", true), "", ""), &"abandon").is_empty(),
		"a player who follows has Abandon, `drop gandalf`, never asked as an item drop; Boromir does not: %s" % [drop])
	check(bonds.waiting(FollowersState.ABANDON, "Gandalf") == false, "no wait before it is asked")
	bonds.asked(FollowersState.ABANDON, "Gandalf")
	check(bonds.waiting(FollowersState.ABANDON, "Gandalf"), "asked, it waits")
	bonds.take_bonds({"players": []})
	check(not bonds.waiting(FollowersState.ABANDON, "Gandalf") and bonds.bond_offers("Gandalf", true).size() == 2,
		"its wait ends when the name leaves the players: %s" % [bonds.bond_offers("Gandalf", true).size()])
	var marked: Array[Dictionary] = SubjectVerbs.figure({"name": "a big orc", "type": "npc"}, "orc", none, FriendRules.FRIEND, "")
	check(read(marked).slice(-MARKS.size()) == PackedStringArray(["(Mark as friend)", "Do not anger", "Clear mark"]),
		"the mark in force is off, and Clear mark takes it away: %s" % [read(marked)])
	var watched: Array[Dictionary] = SubjectVerbs.figure({"name": "Gandalf", "type": "ally"}, "gandalf", state.bond_offers("Gandalf", true), "", "")
	watched = SubjectVerbs.figure({"name": "Gandalf", "type": "ally"}, "gandalf", state.bond_offers("Gandalf", true), "", "", false)
	check(read(watched) == PackedStringArray(["(Examine)", "(Tell)", "(Whois)", "(Say)", "(Nod)", "(Follow Gandalf)", "(Stop following)", "(Protect Gandalf)", "(Group)", "(Track)"]) + MARKS,
		"while this client observes, everything that sends or types is off; the marks stay: %s" % [read(watched)])
	var parts: Array = SubjectVerbs.parted(member)
	check(read(parts[0]) == read(member).slice(0, -MARKS.size()) and read(parts[1]) == read(member).slice(-MARKS.size()), "the marks are the list's second part")
	# Things.
	var classifier: RefCounted = SessionReaders.new().classifier()
	var sword: Array[Dictionary] = SubjectVerbs.thing("sword")
	check(read(sword) == PackedStringArray(["Examine", "Get"]) and sword[0]["command"] == "examine sword" and sword[1]["command"] == "get sword"
		and sword[0]["kind"] == SubjectVerbs.SEND and sword[1]["kind"] == SubjectVerbs.SEND and sword[0]["action"] == &"look" and sword[1]["action"] == &"get",
		"a plain thing: Examine and Get, sent by its word: %s" % [sword])
	var nameless: Array[Dictionary] = SubjectVerbs.thing("")
	check(read(nameless) == PackedStringArray(["Examine", "Get"]) and nameless[0]["kind"] == SubjectVerbs.LINE and nameless[0]["command"] == "examine "
		and nameless[1]["kind"] == SubjectVerbs.LINE and nameless[1]["command"] == "get " and SubjectVerbs.NO_WORD in str(nameless[1]["hint"]),
		"a thing with no sure word sends nothing: its verbs go to the command line to be finished")
	check(read(SubjectVerbs.thing("sword", false)) == PackedStringArray(["(Examine)", "(Get)"]) and read(SubjectVerbs.thing("", false)) == PackedStringArray(["(Examine)", "(Get)"]),
		"and both are off while observing")
	var lying: Array[Dictionary] = [thing(0, "A torch lies here.", null, 2), thing(1, "A long sword has been left here.", "a long sword"),
		thing(2, "A long sword has been left here.", "a long sword"), thing(3, "A wooden chest stands in the corner.", null, 1, "chest"),
		thing(4, "A pile of copper coins glitters here.", "a pile of coins")]
	check(LootRows.plain_target(lying, 1, classifier) == "sword" and LootRows.plain_target(lying, 2, classifier) == "2.sword"
		and LootRows.plain_target(lying, 0, classifier).is_empty(),
		"a thing is named by the head word of MUME's name for it, numbered among its namesakes as MUME counts (FIX.29); one MMapper gave no name has no word: %s" % [LootRows.plain_target(lying, 2, classifier)])
	lying.append(thing(5, "A short sword lies here.", "a short sword"))
	check(LootRows.plain_target(lying, 1, classifier) == "sword" and LootRows.plain_target(lying, 5, classifier) == "3.sword"
		and LootRows.plain_target(lying, 4, classifier) == "coins",
		"another thing answering to the same word is counted in MUME's order: the short sword is 3.sword, the coins keep theirs: %s" % [LootRows.plain_target(lying, 5, classifier)])
	var told: Dictionary = thing(6, "A long sword has been left here.", "a long sword")
	told["target"] = "4.sword"
	lying.append(told)
	check(LootRows.plain_target(lying, 6, classifier) == "4.sword", "MMapper's own target is taken where it gave one")
	var swords: Array[Dictionary] = SubjectVerbs.thing(LootRows.plain_target(lying, 2, classifier))
	check(swords[0]["command"] == "examine 2.sword" and swords[1]["command"] == "get 2.sword",
		"the second sword's verbs name the second sword: %s" % [swords.map(func(one: Dictionary) -> String: return one["command"])])
	# Containers, and that the room menu's entries are the same list.
	var cases: Dictionary = {
		"a chest nothing is known of": [thing(0, "A wooden chest stands in the corner.", null, 1, "chest"), {},
			["Look in", "Examine", "Open", "Close", "Unlock", "Pick the lock", "Lock", "Get everything"]],
		"a chest known locked": [thing(0, "A wooden chest stands in the corner.", null, 1, "chest", {"open": false, "locked": true}), {},
			["(Look in)", "Examine", "(Open)", "(Close)", "Unlock", "Pick the lock", "(Lock)", "(Get everything)"]],
		"an open, empty chest": [thing(0, "A wooden chest stands in the corner.", null, 1, "chest", {"open": true, "empty": true}), {},
			["Look in", "Examine", "(Open)", "Close", "(Unlock)", "(Pick the lock)", "(Lock)", "(Get everything)"]],
		"a locked chest no pick opens": [thing(0, "A wooden chest stands in the corner.", null, 1, "chest", {"locked": true, "pickproof": true}), {},
			["Look in", "Examine", "(Open)", "Close", "Unlock", "(Pick the lock)", "(Lock)", "Get everything"]],
		"a corpse": [thing(0, "The corpse of a big orc is lying here.", null, 1, "corpse"), {}, ["Look in", "Examine", "Butcher", "Get everything", "Drag", "Bury"]],
		"a corpse looked into": [thing(0, "The corpse of a big orc is lying here.", null, 1, "corpse"),
			{"listingMode": "grouped", "items": [{"name": "a long sword", "count": 1, "text": "a long sword"},
				{"name": "azure scrolls", "count": 2, "text": "two azure scrolls"}, {"name": "a short sword", "count": 1, "text": "a short sword"}]},
			["Look in", "Examine", "Butcher", "Get everything", "(Get a long sword)", "Get two azure scrolls", "(Get a short sword)", "Drag", "Bury"]],
	}
	for said: String in cases:
		var object: Dictionary = cases[said][0]
		var verbs: Array[Dictionary] = SubjectVerbs.container(object, cases[said][1], str(object["target"]), classifier)
		check(read(verbs) == PackedStringArray(cases[said][2]), "%s: %s" % [said, read(verbs)])
		var entries: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), object, cases[said][1])
		var menu: PackedStringArray = []
		for entry: Array in entries.slice(1).filter(func(one: Array) -> bool: return str(one[0]) != "-"):
			menu.append("(%s)" % entry[0] if bool(entry[2]) else str(entry[0]))
		check(menu == read(verbs) and str(entries[0][0]) == "-", "and the room menu's entries for it are that list, in its order: %s" % [menu])
	var chest: Array[Dictionary] = SubjectVerbs.container(cases["a chest nothing is known of"][0], {}, "2.chest", classifier)
	var commands: Array = chest.map(func(one: Dictionary) -> String: return one["command"])
	check(commands == ["look in 2.chest", "examine 2.chest", "open 2.chest", "close 2.chest", "unlock 2.chest", "pick 2.chest", "lock 2.chest",
		"get all 2.chest"], "each sends the container menu's command to the container's target: %s" % [commands])
	var looked: Array[Dictionary] = SubjectVerbs.container(cases["a corpse looked into"][0], cases["a corpse looked into"][1], "2.corpse", classifier)
	check(looked[5]["command"] == "get scroll 2.corpse" and looked[5]["item"] == 1 and ContainerView.menu_id(looked[5]) == ContainerView.ID_ITEMS + 1
		and ContainerView.menu_id(looked[0]) == ContainerView.ID_LOOK, "a Get for one thing names it and the container, and keeps the menu's id: %s" % [looked[5]])
	check(looked[2]["id"] == &"butcher" and looked[2]["command"] == "butcher 2.corpse" and looked[2]["action"] == &"butcher"
		and ContainerView.menu_id(looked[2]) == ContainerView.ID_BUTCHER,
		"a corpse's Butcher names that corpse, as MUME counts it (FIX.29): %s" % [looked[2]])
	check(not read(SubjectVerbs.container(cases["a chest nothing is known of"][0], {}, "chest", classifier)).has("Butcher"), "a chest has no Butcher")
	check(read(SubjectVerbs.container(cases["a corpse"][0], {}, "corpse", classifier, false)) == PackedStringArray(["(Look in)", "(Examine)", "(Butcher)", "(Get everything)", "(Drag)", "(Bury)"]),
		"and all of a container's are off while observing")
	# Where a card stands.
	var bounds := Rect2(0.0, 0.0, 1000.0, 600.0)
	var extent := Vector2(200.0, 120.0)
	var subject := Rect2(600.0, 250.0, 40.0, 100.0)
	var player := Rect2(480.0, 250.0, 40.0, 100.0)
	var at: Vector2 = ThingCard.beside(extent, subject, player, bounds)
	check(at.x >= subject.end.x and absf(at.y + extent.y * 0.5 - subject.get_center().y) < 0.5, "a subject right of the player has its card on its right, at its middle's height: %s" % at)
	at = ThingCard.beside(extent, Rect2(300.0, 250.0, 40.0, 100.0), player, bounds)
	check(at.x + extent.x <= 300.0, "one left of the player, on its left: %s" % at)
	at = ThingCard.beside(extent, Rect2(940.0, 250.0, 40.0, 100.0), player, bounds)
	var taken := Rect2(at, extent)
	check(bounds.encloses(taken) and not taken.intersects(Rect2(940.0, 250.0, 40.0, 100.0)) and not taken.has_point(player.get_center()),
		"one at the screen's right edge has its card inside the screen, over neither it nor the player: %s" % taken)
	at = ThingCard.beside(extent, Rect2(540.0, 250.0, 40.0, 100.0), player, Rect2(400.0, 0.0, 260.0, 600.0))
	taken = Rect2(at, extent)
	check(not taken.has_point(Rect2(540.0, 250.0, 40.0, 100.0).get_center()) and not taken.has_point(player.get_center()),
		"with no room on either side it goes over or under: %s" % taken)
	at = ThingCard.beside(extent, Rect2(), player, bounds)
	check(Rect2(at, extent).end.is_equal_approx(bounds.end - Vector2(ThingCard.EDGE, ThingCard.EDGE)), "a thing with no place in the scene has its card in the lower right corner, over the room card: %s" % at)

## The card in the game: the clicks, the placing, what closes it, the verbs' presses, observing.
func in_the_game() -> void:
	root.size = Vector2i(1280, 960)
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
	var actions: ActionModel = app.session_controller.actions
	var console: ConsolePanel = app.console
	card = app.thing_card
	check(card != null and card.get_parent() == hud.popup_layer and not card.visible and not card.up() and card.containers != null,
		"the card stands on the HUD's popup layer, down to begin with, and knows the container view")
	var hover: HoverCard = null
	for child: Node in hud.popup_layer.get_children():
		if child is HoverCard:
			hover = child
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "race": "Man"})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	await settle(2)
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed([ProtocolFrames.group_set([{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}])])
	var street: Array = [
		{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"},
		{"id": ORC2, "name": "a big orc", "type": "npc", "desc": "A big orc is resting here.", "position": "resting"},
		{"id": KEEPER, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
			"position": "standing"},
		{"id": GANDALF, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is standing here.", "position": "standing"},
		{"id": BOROMIR, "name": "Boromir", "type": "ally", "desc": "Boromir, son of Denethor, is standing here.", "position": "standing"},
	]
	link.feed([ProtocolFrames.room_chars_set(street)])
	var lying: Array = [thing(TORCH, "A torch lies here.", null, 2), thing(CHEST, "A wooden chest stands in the corner.", null, 1, "chest",
		{"open": false, "locked": true, "known": 1790000000}), thing(CORPSE, "The corpse of a big orc is lying here.", null, 1, "corpse"),
		thing(SWORD, "A long sword has been left here.", "a long sword")]
	contents(lying)
	# Until everyone has walked to their place and the camera has come round.
	await settle(120)
	check(chars.exact_for(ORC2) == "2.orc" and chars.exact_for(GANDALF) == "gandalf" and not card.ctx.session.gate.in_fight_self(), "five stand in the street, nobody fighting")

	# -- The room card's rows: the end word only where it says more than the name --
	check(present(info).split("\n").slice(0, 5) == PackedStringArray(["big orc · 1.orc", "big orc · resting · 2.orc", "Barliman Butterbur · innkeeper · butterbur",
		"Gandalf", "Boromir"]),
		"the word at a row's end is left out where it only repeats the name (Gandalf, Boromir) and stays where it differs (1.orc, 2.orc, butterbur): %s" % [present(info).split("\n")])
	check(InfoBar.person_row({"id": 1, "name": "a Bree-lander", "target": "bree-lander"})["word"] == ""
		and InfoBar.person_row({"id": 1, "name": "a Bree-lander", "target": "b"})["word"] == "b"
		and InfoBar.person_row({"id": 1, "name": "a stray dog", "target": "dog"})["word"] == "dog", "so a Bree-lander has none, a label and \"dog\" stay")

	await the_clicks(figure_point(ORC2), "in the scene")
	await the_clicks(row_point(people, ORC2), "on a row")
	await rows_that_move(street, people)
	await label_while_stirred(street, people)
	app.combat.targets.label_words = PackedStringArray(["orc", "gandalf", "quince"])
	check(app.combat.targets.fresh_word() == "quince" and app.combat.targets.fresh_word() == "", "a word someone in the room answers to is never chosen, nor the last one again")
	app.combat.targets.label_words = PackedStringArray(JSON.parse_string(FileAccess.get_file_as_string(TargetState.LABEL_WORDS_PATH)))

	link.sent.clear()
	var changes: Array = []
	card.changed.connect(func(kind: StringName, which: int) -> void: changes.append([kind, which]))
	await card_on(ORC2)
	check(app.combat.targets.shown == ORC2 and card.up() and card.kind == ThingCard.FIGURE and card.key == ORC2 and card.visible and people.picked == ORC2,
		"the figure's card goes up beside it: %s" % [changes])
	check(link.sent.is_empty(), "opening a card sends nothing: %s" % [link.sent])
	var orc_words: PackedStringArray = PackedStringArray(["Examine", "Ask", "Say", "Nod", "Follow Big orc", "Group", "Track"]) + MARKS
	check(card.text().split("\n").slice(0, 2) == PackedStringArray(["A big orc", "Resting"]) and card.text().ends_with("A big orc is resting here.")
		and read(card.verbs) == orc_words,
		"it reads as the hover card does, MUME's sentence last, and has the creature's verbs: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	var mob: Dictionary = chars.occupants[ORC2]
	var hovered: Array[Dictionary] = HoverCard.describe(mob, app.occupants.database.entry(MobDatabase.key_of("a big orc")), {}, "", true)
	var hover_lines: PackedStringArray = []
	for line: Dictionary in hovered:
		hover_lines.append(line["text"])
	var card_lines: PackedStringArray = card.text().split("\n")
	card_lines.remove_at(card_lines.size() - 1)
	check(card_lines == hover_lines, "less that sentence, last (FEAT.437: identity and condition first), its lines are the hover card's: %s"
		% [hover_lines])
	check(card.buttons.size() == card.verbs.size() and card.button_of(&"examine").text == "Examine" and card.button_of(&"examine").tooltip_text.is_empty()
		and KeyHints.hint_of(card.button_of(&"examine")) == "examine 2.orc" and KeyHints.hint_of(card.button_of(&"ask")) == "types: ask 2.orc"
		and KeyHints.hint_of(card.button_of(&"group")) == "group 2.orc"
		and KeyHints.hint_of(card.button_of(&"mark.friend")) == SubjectVerbs.MARK_HINT and KeyHints.hint_of(card.button_of(&"mark.anger")).is_empty()
		and card.button_of(&"mark.clear").disabled and not card.button_of(&"examine").disabled and card.button_of(&"examine").focus_mode == Control.FOCUS_NONE,
		"a button per verb: words only, what a press does in its Alt hint, no tooltip, never the keyboard's")
	var rows: Array = []
	for index: int in range(card.buttons.size()):
		rows.append(roundi(card.buttons[index].get_global_rect().position.y))
	var verb_rows: Array = rows.slice(0, rows.size() - MARKS.size())
	var mark_rows: Array = rows.slice(verb_rows.size())
	var flowed: Array = verb_rows.duplicate()
	flowed.sort()
	check(verb_rows == flowed and verb_rows[0] == verb_rows[1] and mark_rows.min() == mark_rows.max() and mark_rows[0] > verb_rows[-1],
		"Examine first in a row with the other verbs, no row forced for it (FIX.776 T1), the marks in a row under them: %s" % [rows])
	check(card.lead_verb() == -1 and card.button_of(&"examine").get_meta(HudStyle.ROLE, &"") != &"primary",
		"a card whose first verb is Examine lights none")
	check(card.buttons[verb_rows.size()].get_theme_color("font_color") == HudStyle.ink(null, ThingCard.MARK_TOKEN) and card.buttons[0].get_theme_color("font_color") == HudStyle.ink(null, &"text"),
		"and the marks' row is the dimmer")
	var taken: Rect2 = card.card.get_global_rect()
	var subject: Rect2 = card.subject_rect()
	var player: Rect2 = card.player_rect()
	check(subject.has_area() and player.has_area() and subject.has_point(figure_point(ORC2)), "the orc and the player's figure are both on screen: %s, %s" % [subject, player])
	check(not taken.intersects(subject) and not taken.has_point(figure_point(ORC2)) and not taken.has_point(player.get_center()) and not taken.intersects(player),
		"the card covers neither its subject nor the player's figure: %s" % taken)
	# The room card stands in the top-left column since HUD v1 slice 1 (b7e5aa4ba, b8b3b0b05): the card keeps off it.
	check(card.world_rect().encloses(taken) and not taken.intersects(info.get_global_rect()) and not taken.intersects(hud.map_corner),
		"and stands in the world's part of the screen: %s in %s" % [taken, card.world_rect()])
	check((taken.get_center().x > subject.get_center().x) == (subject.get_center().x >= player.get_center().x) or taken.position.y >= subject.end.y or taken.end.y <= subject.position.y,
		"on the side away from the player's figure")
	check(hover != null and hover.window_open(app.get_viewport()), "while it is up the hover card stays down")

	var orc_at: Vector2 = figure_point(ORC2)
	var in_menu: PackedStringArray = menu_at(orc_at, "big orc")
	check(app.examine_popup.up() and in_menu == read(card.figure_verbs(ORC2)) and in_menu == orc_words,
		"the right-click menu on the orc has the card's verbs, in the card's order: %s" % [in_menu])
	link.sent.clear()
	press_dialog("Group")
	check(link.sent == ["group 2.orc"],
		"the mob menu's Group sends `group 2.orc`: %s" % [link.sent])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)

	# -- A second click, another subject, a click elsewhere, Escape --
	card.close()
	await card_on(ORC2)
	var first_place: Vector2 = card.card.position
	check(card.up() and card.key == ORC2, "it opens again")
	check(not card.click_figure(ORC2) and not card.up() and not card.visible and app.combat.targets.shown == ORC2,
		"asked again for the same figure it closes, and the figure stays selected")
	await settle(2)
	check(hover != null and not hover.window_open(app.get_viewport()), "and the hover card may come again")
	await card_on(ORC2)
	check(card.up() and card.key == ORC2 and card.card.position.is_equal_approx(first_place), "and opens in the same place: %s" % card.card.position)
	await card_on(BOROMIR)
	check(card.up() and card.key == BOROMIR and app.combat.targets.shown == BOROMIR and not card.card.position.is_equal_approx(first_place),
		"another subject moves the card to it: %s" % [card.key])
	taken = card.card.get_global_rect()
	check(not taken.intersects(card.subject_rect()) and not taken.has_point(card.player_rect().get_center()) and card.world_rect().encloses(taken),
		"where it again covers neither him nor the player: %s" % taken)
	await click_at(empty_point())
	check(not card.up() and app.combat.targets.shown == BOROMIR, "a click elsewhere closes it")
	await card_on(ORC2)
	var before_escape: Transform3D = app.get_viewport().get_camera_3d().global_transform
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	check(not card.up() and app.get_viewport().get_camera_3d().global_transform.is_equal_approx(before_escape), "Escape closes it, and does nothing else that press")
	await card_on(ORC2)
	await click_at(card.card.get_global_rect().get_center())
	check(card.up(), "a click on the card itself leaves it up")

	# -- The lines follow the subject's state --
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": ORC2, "position": "sleeping", "desc": "A big orc is sleeping here."}]])
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(card.up() and card.text().split("\n").slice(0, 2) == PackedStringArray(["A big orc", "Sleeping"]) and card.text().ends_with("A big orc is sleeping here."),
		"the card's lines follow what the figure does: %s" % card.text().replace("\n", " / "))

	var quiet: QuietRead = app.session_controller.quiet
	quiet.on_session_state({"role": "driving", "upstream": "connected", "game": "playing", "quiet": 1})
	link.sent.clear()
	card.button_of(&"examine").pressed.emit()
	check(link.sent.is_empty() and quiet.out.get("text", "") == "examine 2.orc" and actions._last_press.get("action") == &"look"
		and card.up(), "Examine sends a quiet request once the model was asked; the card stays")
	var frames_before: int = link.frames.size()
	var asked: Array = []
	var real_press: Callable = app.contexts.commands._press
	app.contexts.commands._press = func(action: StringName, about: Dictionary) -> bool:
		asked.append([action, about.get("kind", "")])
		return false
	card.button_of(&"examine").pressed.emit()
	check(link.frames.size() == frames_before and asked == [[&"look", "creature"]], "where the model says no, nothing is sent: %s" % [asked])
	app.contexts.commands._press = real_press
	quiet.stop()
	link.sent.clear()
	card.button_of(&"mark.friend").pressed.emit()
	check(friends.mark_of("a big orc") == FriendRules.FRIEND and link.sent.is_empty() and card.up(), "Mark as friend marks, and sends nothing")
	check(card.button_of(&"mark.friend").disabled and not card.button_of(&"mark.clear").disabled and card.button_of(&"mark.clear").text == "Clear mark",
		"the card shows it at once: the mark in force is off, Clear mark is on")
	check("Friend (your mark): an attack by button or key takes a second press" in card.text(), "and says in words what the mark does: %s" % card.text().replace("\n", " / "))
	check(menu_at(orc_at, "big orc") == read(card.verbs), "and the menu follows: %s" % [menu_words("big orc")])
	link.sent.clear()
	press_dialog("Clear mark")
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(friends.mark_of("a big orc").is_empty() and link.sent.is_empty(), "the menu's Clear mark takes it away again, and sends nothing")
	await settle(2)
	check(card.up() and card.key == ORC2 and card.button_of(&"mark.clear").disabled and not card.button_of(&"mark.friend").disabled, "and the card says so")
	console.input.text = ""
	card.button_of(&"ask").pressed.emit()
	await settle(2)
	check(console.input.text == "ask 2.orc " and console.input.caret_column == 10 and console.is_typing() and link.sent.is_empty() and not card.up(),
		"Ask puts `ask 2.orc ` on the command line, the caret after it, sends nothing, and the card goes: \"%s\"" % console.input.text)
	# A click on a row takes the keys from the command line, as a click on the world does.
	await click_at(row_point(people, ORC2))
	check(not console.is_typing() and app.examine_popup.up(), "a click on a row takes the keys from the command line")
	await card_on(ORC2)
	link.sent.clear()
	card.button_of(&"say").pressed.emit()
	await settle(2)
	check(console.input.text == "say " and console.is_typing() and link.sent.is_empty(), "Say puts `say ` there: \"%s\"" % console.input.text)
	await card_on(KEEPER)
	check(card.up() and card.key == KEEPER and read(card.verbs).slice(0, 5) == PackedStringArray(["(Rent)", "Examine", "Ask", "Say", "Nod"]) and read(card.verbs)[5].begins_with("Follow Barliman") and read(card.verbs)[6] == "Group" and read(card.verbs)[7] == "Track" and card.verbs.size() == 11
		and "Barliman Butterbur" in card.text() and link.sent.is_empty(),
		"a keeper has a creature's card with his role's verb first (off: this MMapper never said it trades; tests/keeper_card_smoke.gd has the rest): %s" % [read(card.verbs)])
	check(menu_at(figure_point(KEEPER), "Barliman Butterbur") == read(card.verbs), "and the menu on him the same: %s" % [menu_words("Barliman Butterbur")])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)

	await card_on(BOROMIR)
	var boromir: PackedStringArray = read(card.verbs)
	check(card.key == BOROMIR and boromir.slice(0, 6) == PackedStringArray(["Examine", "Tell", "Whois", "Say", "Nod", "Follow Boromir"]) and "Group" in boromir and not "Protect Boromir" in boromir
		and "Player, an ally" in card.text() and "Boromir, son of Denethor, is standing here." in card.text(),
		"a player who is not in the group: Examine, Tell, Say, Follow, Group, the marks: %s | %s" % [boromir, card.text().replace("\n", " / ")])
	var at_boromir: Vector2 = figure_point(BOROMIR)
	check(menu_at(at_boromir, "Boromir") == boromir, "the right-click menu on him has the same: %s" % [menu_words("Boromir")])
	link.sent.clear()
	press_dialog("Group")
	check(link.sent == ["group boromir"],
		"the player menu's Group sends `group boromir`: %s" % [link.sent])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)
	check(card.up() and card.key == BOROMIR, "his card is still up")
	console.input.text = ""
	card.button_of(&"tell").pressed.emit()
	await settle(2)
	check(console.input.text == "tell Boromir " and console.input.caret_column == 13 and console.is_typing() and link.sent.is_empty(),
		"Tell puts `tell Boromir ` on the command line and sends nothing: \"%s\"" % console.input.text)
	await card_on(GANDALF)
	var gandalf: PackedStringArray = read(card.verbs)
	check(card.key == GANDALF and "Protect Gandalf" in gandalf and gandalf.find("Protect Gandalf") > gandalf.find("Follow Gandalf")
		and gandalf.find("Follow Gandalf") > gandalf.find("Say") and "In your group" in card.text(),
		"a member of the group has Protect after Follow: %s" % [gandalf])
	var at_gandalf: Vector2 = figure_point(GANDALF)
	var gandalf_menu: PackedStringArray = menu_at(at_gandalf, "Gandalf")
	check(gandalf_menu == gandalf, "and the menu on him the same: %s" % [gandalf_menu])
	print("the right-click menu on a group member: %d lines with its headings and Go to this room" % app.room_context.item_count)
	link.sent.clear()
	press_dialog("Protect Gandalf")
	check(link.sent == ["protect gandalf"] and actions._last_press.get("action") == &"protect", "the menu's Protect sends `protect gandalf`, once the model was asked: %s" % [link.sent])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(card.up() and card.button_of(&"protect").disabled, "and the card's Protect waits for MUME's word meanwhile, as the menu's does")
	link.sent.clear()
	card.button_of(&"nod").pressed.emit()
	check(link.sent == ["nod gandalf"], "the card's Nod sends `nod gandalf`: %s" % [link.sent])
	link.sent.clear()
	card.button_of(&"follow").pressed.emit()
	check(link.sent == ["follow gandalf"] and link.sent[0] == str(hud.group.figure_offers(GANDALF)[0]["command"]) and actions._last_press.get("action") == &"follow",
		"the card's Follow sends what the menu's entry sends, `follow gandalf`: %s" % [link.sent])
	check(card.button_of(&"follow").disabled, "and waits in its turn")
	link.sent.clear()

	# -- Things: a row, a container in the scene --
	var target_before: int = app.combat.targets.selected
	await click_at(row_point(things, SWORD))
	check(card.up() and card.kind == ThingCard.THING and card.key == SWORD and card.text().split("\n") == PackedStringArray(["Long sword", "A long sword has been left here."])
		and read(card.verbs) == PackedStringArray(["Examine", "Get"]) and link.sent.is_empty() and app.combat.targets.selected == target_before,
		"a plain thing's row opens its card, picks nobody and sends nothing: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	check(card.world_rect().encloses(card.card.get_global_rect()), "inside the world's part of the screen: %s" % card.card.get_global_rect())
	check(KeyHints.hint_of(card.button_of(&"get")) == "get sword", "Get's hint says what it sends")
	card.button_of(&"get").pressed.emit()
	check(link.sent == ["get sword"] and actions._last_press.get("action") == &"get", "Get sends `get sword`, once the model was asked: %s" % [link.sent])
	link.sent.clear()
	await click_at(row_point(things, TORCH))
	check(card.key == TORCH and card.text().split("\n") == PackedStringArray(["A torch lies here", "2 of them"]) and read(card.verbs) == PackedStringArray(["Examine", "Get"])
		and card.verbs[1]["kind"] == SubjectVerbs.LINE, "a thing MMapper gave no name: its line, how many, and verbs for the command line: %s" % card.text().replace("\n", " / "))
	console.input.text = ""
	card.button_of(&"get").pressed.emit()
	await settle(2)
	check(console.input.text == "get " and console.is_typing() and link.sent.is_empty(), "its Get puts `get ` on the command line and sends nothing")
	await click_at(row_point(things, CHEST))
	var chest_words: PackedStringArray = ["(Look in)", "Examine", "(Open)", "(Close)", "Unlock", "Pick the lock", "(Lock)", "(Get everything)"]
	check(card.key == CHEST and card.text().split("\n") == PackedStringArray(["Chest", "A wooden chest stands in the corner.", "Locked"]) and read(card.verbs) == chest_words,
		"a locked chest's row: what is known of it, and its verbs by that: %s | %s" % [card.text().replace("\n", " / "), read(card.verbs)])
	taken = card.card.get_global_rect()
	check(card.subject_rect().has_area() and not taken.intersects(card.subject_rect()) and not taken.has_point(card.player_rect().get_center())
		and card.world_rect().encloses(taken), "its card beside the chest in the scene, over neither it nor the player: %s by %s" % [taken, card.subject_rect()])
	var chest_at: Vector2 = container_point(CHEST)
	# FEAT.125: the shipped right click on the chest examines it, as the player's own command, and opens no menu.
	link.sent.clear()
	app.room_context.clear()
	app.room_menu.show_room_context(chest_at)
	check(link.sent == ["examine chest"] and app.room_context.item_count == 0, "a right click on the chest sends `examine chest` and no menu: %s" % [link.sent])
	check(menu_at(chest_at, "A wooden chest stands in the corner") == chest_words, "the right-click menu on the chest has the same: %s" % [menu_words("A wooden chest stands in the corner")])
	var reaches: int = card.containers.reaches
	app.room_menu.on_context_item(ContainerView.ID_UNLOCK)
	app.room_context.hide()
	app.examine_popup.close()
	await settle(2)
	card.button_of(&"unlock").pressed.emit()
	check(link.sent == ["unlock chest", "unlock chest"] and card.containers.reaches == reaches + 2 and actions._last_press.get("action") == &"unlock",
		"Unlock on the card sends what the menu's Unlock sends, and the figure reaches for the chest: %s" % [link.sent])
	link.sent.clear()
	card.button_of(&"open").pressed.emit()
	check(link.sent.is_empty(), "a verb that is off sends nothing")
	card.close()
	await click_at(chest_at)
	check(card.up() and card.kind == ThingCard.THING and card.key == CHEST, "a left click on the chest in the scene opens its card too")
	await click_at(chest_at)
	check(not card.up(), "and a second closes it")
	await click_at(container_point(CORPSE))
	check(card.up() and card.key == CORPSE and read(card.verbs) == PackedStringArray(["Look in", "Examine", "Butcher", "Get everything", "Drag", "Bury"]) and card.text().begins_with("Corpse"),
		"a click on the corpse opens the corpse's: %s" % [read(card.verbs)])
	card.button_of(&"look_in").pressed.emit()
	check(link.sent == ["look in corpse"], "Look in sends `look in corpse`: %s" % [link.sent])
	link.feed([[Protocol.MMAPPER_ROOM_CONTAINER, {"index": CORPSE, "target": "corpse", "action": "look", "result": "contents",
		"items": [{"name": "a rusty dagger", "count": 1, "text": "a rusty dagger"}]}]])
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	check(read(card.verbs) == PackedStringArray(["Look in", "Examine", "Butcher", "Get everything", "Get a rusty dagger", "Drag", "Bury"]) and "Holds: a rusty dagger" in card.text(),
		"once looked into, the card lists what it held and has a Get for it: %s" % [read(card.verbs)])
	check(menu_at(container_point(CORPSE), "The corpse of a big orc is lying here") == read(card.containers.verbs_at(CORPSE)), "as the menu has")
	link.sent.clear()
	card.button_of(&"butcher").pressed.emit()
	check(link.sent == ["butcher corpse"], "Butcher sends `butcher` with the corpse's target (FIX.29): %s" % [link.sent])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)
	link.sent.clear()

	# -- What puts it away: the camera, the subject leaving, the room --
	await card_on(ORC2)
	check(card.up(), "the orc's card, to be put away")
	app.rig.yaw += 0.3
	await settle(4)
	check(not card.up(), "the camera moving closes it")
	await settle(60)
	await card_on(ORC2)
	check(card.up(), "up again once the view is still")
	link.feed([[Protocol.ROOM_CHARS_REMOVE, ORC2]])
	await settle(3)
	check(not card.up(), "the subject leaving closes it")
	await click_at(row_point(things, CORPSE))
	check(card.up() and card.key == CORPSE, "the corpse's card")
	contents([lying[0], lying[1]])
	await settle(3)
	check(not card.up(), "a thing that is gone closes its card")
	contents(lying)
	link.feed([ProtocolFrames.room_chars_set(street)])
	await settle(90)
	await card_on(ORC2)
	check(card.up(), "up again")
	app.navigator.confirm_room("2", true)
	await settle(3)
	check(not card.up(), "the room changing closes it")
	app.navigator.confirm_room("1", true)
	link.feed([ProtocolFrames.room_chars_set(street)])
	contents(lying)
	await settle(120)

	# -- No card: Shift, Space, the large map, the pointer taken --
	app.combat.targets.show(-1)
	await key(KEY_SHIFT, true)
	await click_at(row_point(people, ORC2))
	check(not card.up() and app.combat.targets.shown == ORC2, "with Shift held a row's click selects and opens no card")
	app.examine_popup.close()
	await click_at(row_point(things, CHEST))
	check(not card.up(), "nor a thing's")
	await key(KEY_SHIFT, false)
	app.input_controller._aiming = true
	await click_at(row_point(people, ORC))
	check(not card.up() and app.combat.targets.shown == ORC, "with Space held, none either")
	app.examine_popup.close()
	await click_at(own_point())
	check(not app.own_card.up(), "nor the player's own card at a click on the own figure")
	app.input_controller._aiming = false
	await click_at(row_point(things, CHEST))
	check(card.up(), "let go, a click on a thing opens one")
	app.camera_controller.set_large_map(true)
	await settle(3)
	check(not card.up(), "the large map opening closes it")
	await click_at(row_point(people, ORC))
	app.examine_popup.close()
	await click_at(row_point(things, CHEST))
	check(not card.up() and hud.map_large, "and under the large map no card opens")
	app.camera_controller.set_large_map(false)
	await settle(3)
	app.camera_controller.set_first_person(true)
	app.camera_controller.look.set_looking(true)
	await settle(6)
	check(app.first_person and app.camera_controller.look.looking and card.pointer_taken(), "looking out of the character's eyes, the pointer is taken")
	await click_at(row_point(things, CHEST))
	check(not card.up() and not card.may_open(ThingCard.THING) and not card.click_figure(ORC2), "and no card opens")
	app.camera_controller.look.set_looking(false)
	app.camera_controller.set_first_person(false)
	await settle(90)

	var own_card: OwnCard = app.own_card
	link.feed([ProtocolFrames.char_vitals({"position": "standing"})])
	await settle(3)
	var own_at: Vector2 = own_point()
	link.sent.clear()
	app.commands.own_card.press(own_at)
	own_card.release(own_at + Vector2(40.0, 0.0))
	check(not own_card.up(), "a drag that begins on the own figure opens no card")
	await click_at(own_at)
	check(own_card.up() and not card.up() and read_buttons(own_card) == PackedStringArray(["Sleep", "Rest"]) and link.sent.is_empty(),
		"a left click on the own figure opens the own card, standing: Sleep and Rest, nothing sent: %s" % [read_buttons(own_card)])
	check(own_card.card.get_global_rect().intersects(card.player_rect()) == false, "the own card stands beside the player's figure")
	link.feed([ProtocolFrames.char_vitals({"position": "resting"})])
	await settle(30)
	check(own_card.up() and read_buttons(own_card) == PackedStringArray(["Sleep", "Stand"]), "resting, the buttons change while it is up: %s" % [read_buttons(own_card)])
	link.feed([ProtocolFrames.char_vitals({"position": "sleeping"})])
	await settle(30)
	check(own_card.up() and read_buttons(own_card) == PackedStringArray(["Wake", "Stand"]), "asleep: Wake and Stand: %s" % [read_buttons(own_card)])
	link.sent.clear()
	own_card.button_of("Stand").pressed.emit()
	await settle(3)
	check(link.sent == ["wake", "stand"], "Stand from sleep sends wake, then stand: %s" % [link.sent])
	link.feed([ProtocolFrames.char_vitals({"position": "standing"})])
	await settle(30)
	link.sent.clear()
	own_card.button_of("Rest").pressed.emit()
	await settle(3)
	check(link.sent == ["rest"], "Rest sends rest: %s" % [link.sent])
	await click_at(own_at)
	check(not own_card.up(), "a second click on the own figure puts it away")
	await click_at(own_at)
	check(own_card.up(), "and another opens it")
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	check(not own_card.up(), "Escape puts it away")
	await click_at(own_at)
	await click_at(figure_point(ORC2))
	check(not own_card.up() and app.examine_popup.up() and app.examine_popup.figure == ORC2, "a click on another figure closes it and opens that one's dialog")
	app.examine_popup.close()

	# -- A fight --
	await card_on(ORC2)
	check(card.up() and card.key == ORC2, "calm again, the orc's card")
	# The fight's framing is held off, so that the scene stays where the clicks find it.
	app.combat_camera.delay = 3600.0
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": ORC, "fighting": "you", "position": "fighting"}]])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "position": "fighting"})])
	await settle(4)
	check(card.ctx.session.gate.in_fight_self() and not card.up(), "a fight starting closes a figure's card")
	# The fight sends the figures to their places, walked over a second or so (the other orc some 8 m): a click aimed
	# at a figure while it walks lands where it was a few frames before, and under load (a long frame between the aim
	# and the click) beside it or nearer the other orc (TODO T.15). The clicks below wait until the room stands still.
	await figures_still([ORC, ORC2], "the fight's figures in their places")
	app.combat.targets.show(-1)
	link.sent.clear()
	await the_clicks(row_point(people, ORC2), "on a row, in a fight")
	await the_clicks(figure_point(ORC2), "in the scene, in a fight")
	app.combat.targets.show(ORC2)
	link.sent.clear()
	await click_at(row_point(things, CORPSE))
	check(card.up() and card.kind == ThingCard.THING and card.key == CORPSE and app.combat.targets.shown == ORC2, "a thing's row opens its card in a fight too")
	card.close()
	# The chest stands at the room's front edge; at 1280x800 in a fight the fight line and the cells (HUD v1 slice 1,
	# b7e5aa4ba) cover its lower half and the quick actions' strip over them its upper. The strip is switched off
	# (View › Quick actions) for the clicks on the scene below, so that a part of the chest is in sight.
	hud.set_quick_actions_shown(false)
	await settle(2)
	var eyes: Camera3D = app.get_viewport().get_camera_3d()
	var chest_seen: Vector2 = container_seen(CHEST)
	check(card.world_rect().has_point(chest_seen) and card.container_at(chest_seen) == CHEST and app.occupants.figure_at(chest_seen, eyes) < 0
		and pointer_takers(chest_seen).is_empty(),
		"the chest is in sight, with no figure and no HUD control in front of it: %s of %s %s" % [chest_seen, container_point(CHEST), pointer_takers(chest_seen)])
	await click_at(chest_seen)
	check(card.up() and card.key == CHEST and card.kind == ThingCard.THING, "and so does a click on a container in the scene")
	# The fight moves the view by itself: a hard blow's jolt leaves the card, the framing closing in takes it away.
	var stood: Vector2 = container_point(CHEST)
	app.combat_camera.jolt(1.0)
	await settle(3)
	var jolted: float = container_point(CHEST).distance_to(stood)
	check(card.up() and jolted > 0.0 and jolted <= ThingCard.DRIFT, "a hard blow's jolt moves the view %.1f px and leaves the card up" % jolted)
	await settle(40)
	app.combat_camera.delay = 0.0
	var began: int = Time.get_ticks_msec()
	while card.up() and Time.get_ticks_msec() - began < 4000:
		await process_frame
	check(not card.up() and container_point(CHEST).distance_to(stood) > ThingCard.DRIFT,
		"once the fight's framing has taken the chest %.1f px from where the card was put beside it, the card goes" % container_point(CHEST).distance_to(stood))
	hud.set_quick_actions_shown(true)
	check(link.sent.is_empty(), "nothing was sent by any of the clicks: %s" % [link.sent])
	check(not menu_at(figure_point(ORC2), "big orc").is_empty() and menu_words("big orc") == read(card.figure_verbs(ORC2)),
		"the right-click menu on a figure is there in a fight as before, with the same list")
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": ORC, "fighting": null, "position": "standing"}]])
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "position": "standing"})])
	link.feed([[Protocol.MMAPPER_ROOM_SOCIAL, {"actor": "a big orc", "social": "beckon", "form": "you", "target": "you"}]])
	check(app.hud.group.followers.beckoned_by == "a big orc", "MMapper's beckon at the player reaches the follow state: \"%s\"" % app.hud.group.followers.beckoned_by)
	await settle(120)

	# -- Observing: everything that sends or types is off --
	await card_on(GANDALF)
	check(card.up() and not card.button_of(&"examine").disabled, "driving, a member's card has its verbs on")
	link.driving = false
	card.step(ThingCard.REFRESH_SECONDS + 0.01)
	var off: bool = true
	for index: int in range(card.verbs.size()):
		off = off and card.buttons[index].disabled == (card.verbs[index]["kind"] != SubjectVerbs.MARK)
	check(off and card.verbs.size() >= 8, "while this client observes every verb that sends or types is off, on the card that is up: %s" % [read(card.verbs)])
	link.sent.clear()
	console.input.text = ""
	card.press(0)
	card.press(1)
	card.take_figure(GANDALF, card.verbs[0])
	check(link.sent.is_empty() and console.input.text.is_empty(), "and a press on one does nothing")
	check(menu_at(figure_point(GANDALF), "Gandalf") == read(card.verbs), "the menu's entries are off as the card's are: %s" % [menu_words("Gandalf")])
	app.room_context.hide()
	app.examine_popup.close()
	link.sent.clear()
	await settle(2)
	await click_at(row_point(things, CHEST))
	check(card.up() and read(card.verbs) == PackedStringArray(["(Look in)", "(Examine)", "(Open)", "(Close)", "(Unlock)", "(Pick the lock)", "(Lock)", "(Get everything)"]),
		"a chest's too: %s" % [read(card.verbs)])
	card.press(1)
	check(link.sent.is_empty(), "nothing is sent")
	link.driving = true
	card.close()
	await read_the_sign()

func read_the_sign() -> void:
	card.close()
	link.driving = true
	app.remote_echo = true
	contents([thing(0, "A wooden direction sign is here.", "a wooden direction sign")])
	await settle(5)
	const WORDS: String = "A board points north to Westhill."
	app.session_controller.run_line("read sign")
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"seq": 1, "about": "other", "priority": 2.0, "route": "log",
		"plain": WORDS, "text": WORDS, "tags": ["text"], "rule": null}]])
	await settle(1)
	check("\n".join(app.console.lines_of("log")).contains(WORDS), "a sign's line stands in the Log before the sign's card has it")
	link.feed([ProtocolFrames.terminal_output(WORDS + "\r\no HP:Fine>", "mud", true)])
	await settle(3)
	check(not "\n".join(app.console.lines_of("log")).contains(WORDS), "the card has the sign's reading and the line leaves the Log: %s"
		% "\n".join(app.console.lines_of("log")))
	check("\n".join(app.console.lines_of("main")).contains(WORDS), "and stays in the Transcript")
	var reading := card.card.find_child("Reading", true, false) as Label
	var dialogs: TextDialogs = null
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature
	check(card.up() and card.kind == ThingCard.THING and reading != null and reading.text == "A board points north to Westhill."
		and dialogs != null and not dialogs.is_reader_open() and app.readers.text_reader.docs_for("room", "sign").size() == 1,
		"a sign's reading stands on a card by the sign, the Room Reader stays shut and keeps it: %s" % card.text())
	card.close()
	contents([thing(0, "A wooden direction sign is here.", "a wooden direction sign"), thing(1, "A small sign hangs here.", "a small sign")])
	await settle(5)
	check(card.open(ThingCard.THING, 1), "the second sign's card is up")
	app.session_controller.run_line("read sign")
	link.feed([ProtocolFrames.terminal_output("Mind the step.\r\no HP:Fine>", "mud", true)])
	await settle(3)
	var second := card.card.find_child("Reading", true, false) as Label
	check(card.up() and card.key == 1 and second != null and second.text == "Mind the step.",
		"with two signs in the room the reading stands on the sign whose card is up: %d %s" % [card.key, card.text()])
	card.close()
