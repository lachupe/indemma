# tier: fast
extends "res://tests/test_support.gd"

# The followers' block of the group's column (GroupFrames, TODO 12.0), synthetic: a HUD alone under the root, the
# group and the room fed by hand as GMCP Group and Room.Chars packages, and a send that records what would have
# gone to MUME. No map, no link.
#
#   - the group's creatures (`type` "npc") are not among the members' frames: they stand under them in a block
#     called Followers, one line each whatever their number;
#   - a line: the name without its article with the label after it ("Mother eagle · one"), MUME's word for the hit
#     points over a thin bar, the position word when it is not standing; dimmed out of the room, greyed when dead;
#   - the label is the group's own, else Room.Chars' where one creature of the name is in the room, and never a
#     guess between two of a name;
#   - the mount the player rides is left out, and comes back when it is led;
#   - a click picks the follower's figure and makes it the one orders go to; a click on it again, or on the block
#     beside the lines, goes back to all; a double click sends nothing; the right click opens nothing;
#   - twenty updates make no new nodes; a follower that leaves is gone, and is no longer the one;
#   - short of room the block counts what it cannot show;
#   - the state on the line, from FollowersState: without MMapper's followers package a follower in another room is
#     dimmed and, after a moment, "lost"; nothing else is new and nothing runs by the clock. With the package: a
#     follower that is not in the group has a line with a hollow pip and "not grouped", can be the one, and keeps
#     its line and the pick when it is grouped; one that refuses says "refused" in the warning colour and flashes,
#     then keeps the count of its refusals; "lost" in the warm colour; all lost in the block's title; one that
#     died fades out and is gone.
#
#   ./run.sh --headless --script tests/follower_frames_smoke.gd

var failed: bool = false
var sent: Array[String] = []
var picks: Array[int] = []
## The followers' clock, in the test's hand.
var time: float = 500.0

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var column: GroupFrames

func _initialize() -> void:
	call_deferred("run")

static func near(value: float, wanted: float, tolerance: float = 0.02) -> bool:
	return absf(value - wanted) <= tolerance

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)

static func click(button: MouseButton = MOUSE_BUTTON_LEFT, double: bool = false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double
	event.position = Vector2(20, 8)
	event.global_position = Vector2(40, 400)
	return event

func line(id: int) -> GroupFrames.FollowerLine:
	return column.follower_items.get(id)

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "room": "The Road", "hp": 100,
		"hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

const PLAYERS: Array = [
	{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100},
	{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100},
	{"id": 3, "name": "Sam", "type": "ally", "mapid": 100, "hp": 60, "maxhp": 90},
]

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	column = hud.group
	column.view.set_value("stands", GroupView.STAND_LEFT)

func run() -> void:
	root.size = Vector2i(1920, 1080)
	build()
	await settle()
	hud.layout(Vector2(1920, 1080))
	column.watch(group)
	group.following.clock = func() -> float: return time
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return true))
	column.follower_picked.connect(func(id: int) -> void: picks.append(id))
	column.assist_requested.connect(func(word: String) -> void: sent.append("assist-requested " + word))
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing"})
	await settle()

	check(not column.followers_block.visible and column.follower_shown.is_empty() and column.orderable().is_empty(),
		"no group: no followers' block")
	check(GroupState.is_npc({"type": "npc"}) and GroupState.is_npc({"type": "NPC"}) and not GroupState.is_npc({"type": "ally"})
		and not GroupState.is_npc({}) and GroupState.label_word({"label": " One "}) == "one" and GroupState.label_word({"label": null}) == "",
		"GroupState says who is a creature, and a member's label")

	# Two players, two charmies and a led horse.
	say("Group.Set", PLAYERS + [
		npc(30, "a mother eagle", {"label": "one", "hp": 62, "hp-string": "hurt"}),
		npc(31, "a black wolf", {"mapid": 200, "position": "resting"}),
		npc(32, "a trained horse", {"label": "my", "hp": 35, "hp-string": "wounded"}),
	])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 22, "name": "*Sam*", "type": "ally"},
		{"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]},
		{"id": 43, "name": "a trained horse", "type": "npc", "labels": ["my"]},
		{"id": 7, "name": "a big orc", "type": "npc"},
	])
	await settle()
	check(group.followers().size() == 3 and column.shown == [2, 3] and column.tier_of(2) == GroupView.CORE,
		"the creatures are not among the members' frames: %s" % [column.shown])
	check(column.follower_shown == [30, 31, 32] and column.followers_block.visible and column.followers_block.title == "Followers",
		"they stand in a block called Followers, in the group's order: %s" % [column.follower_shown])
	check(column.party_figures()["players"].has(22) and column.view.map_marks().any(func(mark: Dictionary) -> bool: return int(mark["id"]) == 3),
		"Sam's figure is marked as the group's and Sam is on the minimap")
	column.view.choose("Sam", GroupView.HIDDEN)
	check(not column.party_figures()["players"].has(22) and column.party_figures()["players"].has(21)
		and not column.view.map_marks().any(func(mark: Dictionary) -> bool: return int(mark["id"]) == 3) and column.item_of(3) == null,
		"hidden, Sam has no card, no minimap mark and no group mark on his figure")
	column.view.choose("Sam", GroupView.AUTO)
	check(column.party_figures()["players"].has(22) and column.view.map_marks().any(func(mark: Dictionary) -> bool: return int(mark["id"]) == 3),
		"shown again, both marks come back")
	var sam: Control = column.item_of(3)
	check(column.followers_block.position.y >= sam.get_rect().end.y + GroupFrames.GAP
		and near(column.size.y, column.followers_block.get_rect().end.y, 0.5),
		"under the players' frames, and the column ends with it: %s under %s" % [column.followers_block.get_rect(), sam.get_rect()])
	var eagle: GroupFrames.FollowerLine = line(30)
	var wolf: GroupFrames.FollowerLine = line(31)
	var horse: GroupFrames.FollowerLine = line(32)
	check(eagle.text() == "Mother eagle · one" and eagle.who == "Mother eagle" and eagle.label == "one",
		"a line names the follower without its article, the label after it: %s" % eagle.text())
	check(eagle.hp.word == "Hurt" and near(eagle.hp.target, 0.62) and not eagle.hp.show_text and eagle.hp.size.y == GroupFrames.FOLLOWER_BAR
		and eagle.stance.is_empty(), "MUME's word for its hit points, over a thin bar at the percentage: %s %.2f" % [eagle.hp.word, eagle.hp.target])
	check(wolf.text() == "Black wolf" and wolf.stance == "resting" and wolf.hp.word == "Fine",
		"no label, no mark after the name; the position word when it is not standing: %s / %s" % [wolf.text(), wolf.stance])
	check(wolf.away and not eagle.away and near(wolf.hp.modulate.a, GroupFrames.AWAY_ALPHA) and near(wolf.modulate.a, 1.0) and wolf.status.is_empty()
		and column.is_processing(), "the one in another room is dimmed, and not called lost at once")
	time += FollowersState.LOST_AFTER + 0.1
	column._process(0.0)
	check(wolf.status == "lost" and wolf.state == "lost" and wolf.state_colour() == HudStyle.ink(null, GroupFrames.LOST_TOKEN) and wolf.away and eagle.status.is_empty()
		and eagle.state == "following" and eagle.state_colour() == HudStyle.ink(null, GroupFrames.FOLLOWING_TOKEN) and column.followers_block.warning.is_empty(),
		"after a moment it says lost, in the warm colour; the eagle follows: %s" % wolf.status)
	check(not column.is_processing() and eagle.note.is_empty() and eagle.grouped and not eagle.flashing and not group.following.has_package,
		"without the package nothing else is said, and nothing more runs by the clock")
	check(horse.text() == "Trained horse · my" and horse.hp.danger == false and horse.hp.word == "Wounded",
		"a led mount is in the block as any follower: %s" % horse.text())
	var one_line: bool = true
	for item: GroupFrames.FollowerLine in [eagle, wolf, horse]:
		one_line = one_line and item.size == Vector2(minf(column.column_width, GroupFrames.FOLLOWERS_WIDTH), GroupFrames.FOLLOWER_HEIGHT) and item.tooltip_text.is_empty()
	check(one_line and wolf.position.y - eagle.position.y == GroupFrames.FOLLOWER_HEIGHT + GroupFrames.FOLLOWER_GAP,
		"one line each, no tooltips: %s" % eagle.size)

	# Dead: greyed. Bad: the word in the danger colour.
	say("Group.Update", {"id": 30, "hp": 8, "hp-string": "awful"})
	check(line(30) == eagle and eagle.hp.danger and eagle.hp.word == "Awful", "at awful the word warns, in the same line")
	check(not eagle.hp.levels and eagle.hp.fill_colour().is_equal_approx(HudStyle.ink(eagle.hp, &"danger").darkened(0.2)) and not eagle.hp.pulsing(),
		"a follower's bar keeps the old look at awful: the darker danger red, no pulse")
	check(horse.hp.fill_colour().is_equal_approx(HudStyle.ink(horse.hp, &"hp")), "and the plain red while wounded")
	say("Group.Update", {"id": 30, "position": "dead", "hp": 0, "hp-string": "dying"})
	check(eagle.modulate.r < 0.7 and near(eagle.modulate.a, 1.0) and eagle.stance == "dead", "a dead one is greyed: %s" % eagle.stance)
	say("Group.Update", {"id": 30, "position": "standing", "hp": 62, "hp-string": "hurt"})
	say("Group.Update", {"id": 31, "mapid": 100, "position": "sleeping"})
	check(not wolf.away and wolf.status.is_empty() and near(wolf.hp.modulate.a, 1.0) and wolf.stance == "sleeping",
		"the wolf comes into the room, asleep: lit, no longer lost, and it says so")

	# The label: the group's own, else Room.Chars' for the only creature of that name here.
	check(column.follower_label(group.members[31]).is_empty(), "no label anywhere: none")
	say("Room.Chars.Add", {"id": 44, "name": "a black wolf", "type": "npc", "labels": ["two"]})
	check(column.follower_label(group.members[31]) == "two" and wolf.text() == "Black wolf · two" and column.follower_occupant(group.members[31]) == 44,
		"Room.Chars' label for the only wolf in the room is the follower's: %s" % wolf.text())
	say("Room.Chars.Add", {"id": 45, "name": "a black wolf", "type": "npc"})
	check(column.follower_label(group.members[31]).is_empty() and wolf.text() == "Black wolf",
		"with a second wolf in the room it is not known whose label that is: none, no guess")
	say("Group.Update", {"id": 31, "label": "two"})
	check(wolf.text() == "Black wolf · two" and column.follower_occupant(group.members[31]) == 44,
		"the group's own label settles it, and finds the figure carrying it")
	say("Room.Chars.Remove", 45)

	# Riding the horse: it is the R letter's, not a line; led again, it is back.
	check(column.ridden_member() == 0 and column.orderable().size() == 3, "nothing ridden: three to order")
	say("Room.Chars.Update", {"id": 43, "riding": "you"})
	check(chars.own_mount() == 43 and column.ridden_member() == 32 and column.follower_shown == [30, 31] and line(32) == null
		and column.orderable().size() == 2, "the horse the player rides is not listed: %s" % [column.follower_shown])
	say("Room.Chars.Update", {"id": 43, "riding": null})
	check(column.ridden_member() == 0 and column.follower_shown == [30, 31, 32] and line(32) != null, "led again, it has its line back")
	horse = line(32)

	# Picking: the figure, and the one orders go to.
	sent.clear()
	check(column.picked == 0 and not eagle.picked, "to begin with orders go to all")
	eagle.gui_input.emit(click())
	check(column.picked == 30 and eagle.picked and not wolf.picked and director.targets.selected == 41 and picks == [30]
		and column.picked_member().get("name") == "a mother eagle", "a click picks the eagle's figure and makes it the one: %s" % [picks])
	eagle.gui_input.emit(click(MOUSE_BUTTON_LEFT, true))
	check(column.picked == 30 and sent.is_empty(), "a double click sends nothing, and changes nothing: %s" % [sent])
	eagle.gui_input.emit(click())
	check(column.picked == 0 and not eagle.picked and picks == [30, 0], "a click on it again goes back to all")
	wolf.gui_input.emit(click())
	horse.gui_input.emit(click())
	check(column.picked == 32 and horse.picked and not wolf.picked and director.targets.selected == 43, "another line clicked is the one instead")
	column.followers_block.gui_input.emit(click())
	check(column.picked == 0 and not horse.picked and picks.back() == 0, "a click on the block beside the lines goes back to all")
	say("Group.Update", {"id": 30, "mapid": 300})
	director.targets.select(-1)
	eagle.gui_input.emit(click())
	check(column.picked == 30 and director.targets.selected == -1 and eagle.away,
		"one in another room can be the one, with no figure to pick")
	say("Group.Update", {"id": 30, "mapid": 100})
	eagle.gui_input.emit(click(MOUSE_BUTTON_RIGHT))
	check(not column.menu.visible and column.picked == 30, "the right click picks nothing; a follower has no shown-as menu (FEAT.492: outside the Group window)")
	column.menu.hide()
	check(sent.is_empty(), "no click on a follower's line sent anything: %s" % [sent])
	column.next_follower()
	check(column.picked == 31, "the next follower after the eagle is the wolf")
	column.next_follower()
	column.next_follower()
	check(column.picked == 0, "and after the last, all")
	column.next_follower()
	check(column.picked == 30, "from all, the first")

	# An ally's frame is as it was: a double click asks for the assist.
	column.item_of(2).gui_input.emit(click(MOUSE_BUTTON_LEFT, true))
	check(sent == ["assist gandalf"] or sent == ["assist-requested gandalf", "assist gandalf"] or sent == ["assist gandalf", "assist-requested gandalf"],
		"a double click on a player's frame still asks for the assist: %s" % [sent])
	check(column.picked == 30, "and leaves the one as it was")

	# Twenty updates: the same nodes.
	await settle()
	var block_children: int = column.followers_block.get_child_count()
	var column_children: int = column.get_child_count()
	for i: int in range(20):
		say("Group.Update", {"id": 30, "hp": 40 + i, "hp-string": "hurt" if i % 2 == 0 else "wounded"})
		say("Room.Chars.Update", {"id": 41, "position": "resting" if i % 2 == 0 else "standing"})
		say("Group.Update", {"id": 31, "position": "resting" if i % 2 == 0 else "standing"})
	await settle()
	check(column.followers_block.get_child_count() == block_children and block_children == 3 and column.get_child_count() == column_children
		and line(30) == eagle and line(31) == wolf, "twenty updates make no new nodes: %d lines" % block_children)

	# Leaving: gone, and no longer the one.
	say("Group.Remove", 30)
	await settle()
	check(line(30) == null and column.follower_shown == [31, 32] and column.picked == 0 and picks.back() == 0
		and column.followers_block.get_child_count() == 2, "a follower that leaves is gone from the block, and orders go to all again")

	# Only followers, no other player: the block right under the player's frame's room.
	group.clear()
	await settle()
	check(column.button_in_top_row(), "alone, the Group button stands in the top row")
	var moves: Array[int] = [0]
	column.block_moved.connect(func() -> void: moves[0] += 1)
	say("Group.Set", [PLAYERS[0], npc(30, "a mother eagle", {"label": "one"})])
	await settle()
	check(moves[0] == 1 and not column.button_in_top_row() and hud.window_top() >= column.group_button.get_global_rect().end.y,
		"a first follower brings the button down once, and the windows are placed again below it: %d moves" % moves[0])
	check(column.shown.is_empty() and column.follower_shown == [30] and near(column.followers_block.position.y, 0.0, 0.5)
		and line(30).size.y == GroupFrames.FOLLOWER_HEIGHT, "alone with a follower: the block is the column, a line as before")

	# Many, and short of room: the players step down, the block counts what it cannot show.
	var many: Array = PLAYERS.duplicate()
	for index: int in range(6):
		many.append(npc(50 + index, "a grey wolf", {"label": ["one", "two", "three", "pet", "", ""][index]}))
	say("Group.Set", many)
	await settle()
	check(column.follower_shown.size() == 6 and column.followers_left_out == 0 and column.shown == [2, 3], "six followers, six lines")
	var all_lines: bool = true
	for id: int in column.follower_shown:
		all_lines = all_lines and line(id).size.y == GroupFrames.FOLLOWER_HEIGHT
	check(all_lines, "still one line each")
	column.place(column.position, hud.frame.size.x, column.position.y + GroupFrames.block_height(4) + 1.0, column.position.y)
	check(column.follower_shown.size() == 4 and column.followers_left_out == 2 and column.followers_block.title == "Followers · 2 more"
		and column.shown.is_empty() and column.left_out == 2 and column.size.y <= GroupFrames.block_height(4) + GroupFrames.CHIP_HEIGHT + GroupFrames.GAP * 2.0 + 1.0,
		"short of room: four lines, the title counts the rest: %s (%s players shown, %d left out)" % [column.followers_block.title, column.shown, column.left_out])
	hud.layout(Vector2(1920, 1080))
	group.clear()
	await settle()
	check(not column.followers_block.visible and column.followers_block.get_child_count() == 0 and column.size.y == 0.0,
		"with the group gone the block is gone")

	await with_the_package()

	hud.queue_free()
	await settle()
	if failed:
		end_test(1)
		return
	print("PASS: the followers' block: one line each with label, hit points' word and position, dimmed and greyed, the ridden mount left out, picking and going back to all, no new nodes; with the package: not grouped, refused, lost, fading")
	end_test(0)

static func follower(name: String, label: String = "", state_word: String = "following", extra: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"name": name, "label": label, "kind": "charmie", "here": state_word != "lost", "state": state_word, "since": 1000}
	entry.merge(extra, true)
	return entry

func package(followers: Array, reply: Dictionary = {}) -> void:
	var payload: Dictionary = {"followers": followers}
	if not reply.is_empty():
		payload["reply"] = reply
	say(Protocol.MMAPPER_CHAR_FOLLOWERS, payload)

## MMapper's followers package arrives (TODO 12.0 step 4).
func with_the_package() -> void:
	say("Group.Set", PLAYERS + [npc(30, "a mother eagle", {"label": "one", "hp": 62, "hp-string": "hurt"}), npc(31, "a black wolf", {"label": "two", "mapid": null})])
	say("Room.Chars.Set", [
		{"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]},
		{"id": 44, "name": "a black wolf", "type": "npc", "labels": ["two"]},
		{"id": 46, "name": "a hairy spider", "type": "npc"},
	])
	package([follower("a mother eagle", "one"), follower("a black wolf", "two"), follower("a hairy spider")])
	await settle()
	var spider_id: int = column.follower_shown.back()
	var eagle: GroupFrames.FollowerLine = line(30)
	var wolf: GroupFrames.FollowerLine = line(31)
	var spider: GroupFrames.FollowerLine = line(spider_id)
	check(column.follower_shown == [30, 31, spider_id] and spider_id < 0 and column.followers_block.title == "Followers",
		"a follower that is not in the group has a line too, after the grouped ones: %s" % [column.follower_shown])
	check(spider.text() == "Hairy spider" and spider.note == "not grouped" and not spider.grouped and not spider.hp.known and spider.status.is_empty()
		and eagle.note.is_empty() and eagle.grouped and eagle.hp.word == "Hurt", "it says not grouped, and nothing of its hit points: %s / %s" % [spider.text(), spider.note])
	check(column.orderable().size() == 3 and column.follower_occupant(column.state.member_of(spider_id)) == 46 and column.certain_occupant(column.state.member_of(spider_id)) == 46,
		"it is one to order, and its figure is the one spider here")
	spider.gui_input.emit(click())
	check(column.picked == spider_id and spider.picked and director.targets.selected == 46 and column.picked_member().get("name") == "a hairy spider",
		"a click makes it the one, and picks its figure")
	spider.gui_input.emit(click(MOUSE_BUTTON_RIGHT))
	check(not column.menu.visible and column.picked == spider_id, "the right click opens no menu on a follower and keeps the pick")
	column.menu.hide()
	# Grouped: the member's id; the same line, still the one.
	say("Group.Add", npc(33, "a hairy spider"))
	check(line(33) == spider and line(spider_id) == null and column.picked == 33 and spider.picked and spider.grouped and spider.note.is_empty()
		and spider.hp.word == "Fine" and column.followers_block.get_child_count() == 3, "taken into the group it keeps its line, and is still the one")
	column.set_picked(0)

	# A refusal: the word in the warning colour, a flash, then the count.
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "ride donk"}), follower("a black wolf", "two"), follower("a hairy spider")],
		{"failed": ["a mother eagle"], "order": "ride donk", "result": "failed", "who": "followers"})
	check(eagle.status == "refused" and eagle.state == "refusing" and eagle.state_colour() == HudStyle.ink(null, &"warning") and eagle.flashing and not wolf.flashing
		and wolf.status.is_empty() and column.is_processing(), "the eagle refused: it says so in the warning colour, and its line flashes")
	time += 0.5
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "sleep"}), follower("a black wolf", "two"), follower("a hairy spider")],
		{"failed": ["a mother eagle"], "order": "sleep", "result": "failed", "who": "one"})
	check(eagle.status == "refused ×2" and eagle.flashing, "again: refused ×2")
	time += GroupFrames.FLASH_SECONDS + 0.1
	column._process(0.0)
	check(not eagle.flashing and eagle.status == "refused ×2", "the flash is short")
	time += FollowersState.REFUSED_SECONDS
	column._process(0.0)
	check(eagle.status == "×2" and eagle.state == "refusing" and eagle.state_colour() == HudStyle.ink(null, &"warning"), "after a few seconds the count alone stays: %s" % eagle.status)
	package([follower("a mother eagle", "one", "following", {"lastOrder": "assist"}), follower("a black wolf", "two"), follower("a hairy spider")],
		{"failed": [], "order": "assist", "result": "ok", "who": "followers"})
	check(eagle.status == "×2" and eagle.state == "following" and eagle.state_colour() == HudStyle.ink(null, &"warning") and not eagle.flashing,
		"it takes an order again: following, the count of its refusals kept as the charm's age")

	# Lost, by the package (the group tells no room for the wolf).
	package([follower("a mother eagle", "one"), follower("a black wolf", "two", "lost"), follower("a hairy spider")])
	check(wolf.status == "lost" and wolf.away and wolf.state_colour() == HudStyle.ink(null, GroupFrames.LOST_TOKEN) and near(wolf.modulate.a, 1.0) and column.followers_block.warning.is_empty()
		and column.orderable().size() == 3, "ACK! the wolf is lost: at once, in the warm colour, on a dimmed line")
	package([follower("a mother eagle", "one", "lost"), follower("a black wolf", "two", "lost"), follower("a hairy spider", "", "lost")])
	say("Group.Update", {"id": 30, "mapid": 300})
	say("Group.Update", {"id": 33, "mapid": 300})
	time += FollowersState.LOST_AFTER + 0.1
	column._process(0.0)
	check(column.followers_block.warning == "all lost" and column.followers_block.title == "Followers" and eagle.status == "lost" and spider.status == "lost",
		"every follower lost: the block's title says so: %s · %s" % [column.followers_block.title, column.followers_block.warning])
	say("Group.Update", {"id": 30, "mapid": 100})
	say("Group.Update", {"id": 33, "mapid": 100})
	package([follower("a mother eagle", "one"), follower("a black wolf", "two"), follower("a hairy spider")])
	check(column.followers_block.warning.is_empty() and wolf.status.is_empty() and not wolf.away and eagle.status == "×2", "back: nobody is lost")

	# Dead: the line fades and is gone; it is nobody to order meanwhile.
	column.click_follower(30)
	check(column.picked == 30, "the eagle is the one")
	package([follower("a mother eagle", "one", "dead"), follower("a black wolf", "two"), follower("a hairy spider")])
	say("Group.Remove", 30)
	check(line(30) == eagle and eagle.status == "dead" and eagle.state == "dead" and near(eagle.modulate.a, 1.0) and eagle.modulate.r < 0.7
		and column.picked == 0 and column.orderable().size() == 2 and column.is_processing(), "dead: its line says so, greyed, and it is no longer the one")
	eagle.gui_input.emit(click())
	check(column.picked == 0, "a click on it picks nothing")
	time += FollowersState.FADE_SECONDS * 0.5
	column._process(0.0)
	check(near(eagle.modulate.a, 0.5, 0.05) and line(30) == eagle, "half way it has half faded: %.2f" % eagle.modulate.a)
	time += FollowersState.FADE_SECONDS
	column._process(0.0)
	await settle()
	check(line(30) == null and column.follower_shown == [31, 33] and column.followers_block.get_child_count() == 2, "then it is gone: %s" % [column.follower_shown])
	time += FollowersState.REFUSALS_SECONDS
	column._process(0.0)
	check(not column.is_processing(), "and nothing more is due")
	# The mount mounted goes `left` in the package: no fading line.
	package([follower("a black wolf", "two"), follower("a hairy spider"), follower("a trained horse", "my", "following", {"kind": "mount"})])
	var horse_id: int = column.follower_shown.back()
	check(line(horse_id).text() == "Trained horse · my" and line(horse_id).note == "not grouped", "a led mount out of the group is a follower: %s" % line(horse_id).text())
	package([follower("a black wolf", "two"), follower("a hairy spider"), follower("a trained horse", "my", "left", {"kind": "mount"})])
	await settle()
	check(line(horse_id) == null and column.follower_shown == [31, 33] and not column.is_processing(), "mounted, it is gone at once: no loss shown")
	# Leaving the game.
	group.clear()
	await settle()
	check(not column.followers_block.visible and not group.following.has_package and not column.is_processing(), "the group cleared: the block and the package's followers are gone")
