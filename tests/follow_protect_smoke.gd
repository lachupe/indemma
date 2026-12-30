# tier: fast
extends "res://tests/test_support.gd"

# The leader, Follow and Protect (TODO 12.9), synthetic: a HUD alone under the root with its real bindings, the
# room's crowd on a floor of one cell, the fight and the group wired as SessionController wires them, GMCP and
# MMapper's followers package fed by hand, a clock the test steps, and a send that records what would have gone to
# MUME. No map, no link.
#
#   - with no word from MMapper (the package never comes, or comes without the new fields): nobody leads but by the
#     group's own `leader`, no frame says anything, the entries exist all the same (Follow and Stop following both),
#     nothing crashes;
#   - the package's `following`, `leader`, `players` and `protect`: who leads (a member, the player, the group's own
#     flag as the second source), the frames' words, the minimap's larger dot for the leader alone;
#   - each entry's exact command, from a frame's menu and for a figure in the room; none for a creature, a follower,
#     the player, or one the player is fighting; Protect for members of the group only;
#   - one command a click; the wait, with the entry disabled and nothing more sent, ended by what MMapper says of
#     that command and by nothing else, however long it takes; no wait where nothing went;
#   - nothing is ever sent without a click.
#
#   ./run.sh --headless --script tests/follow_protect_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")

var failed: bool = false
var failures: int = 0
var sent: Array[String] = []
var sending: bool = true
var playing: bool = true
var clock_now: float = 100.0

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var state: FollowersState
var feed: CombatFeed
var director: CombatDirector
var occupants: RoomOccupants
var frames: GroupFrames
var calls: GroupCalls

const VIEWER := Vector3(0.0, 0.0, 3.0)
const FACING := Vector3(0.0, 0.0, -1.0)
const FLOOR := Rect2(-8.0, -8.0, 16.0, 16.0)

## Room.Chars' ids.
const LONG_NAME := "Gandalfthegreywizard"
const GANDALF: int = 21
const SAM: int = 22
const BOROMIR: int = 23
const EAGLE: int = 41
const ORC: int = 51
## The group's ids.
const YOU: int = 1
const M_GANDALF: int = 2
const M_SAM: int = 3
const M_EAGLE: int = 30

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		failures += 1
		push_error(message)
	else:
		print("ok: ", message)

func record(text: String) -> bool:
	if sending:
		sent.append(text)
		Answers.enrol(text)
	return sending

func answer(kind: String, name: String, to: String = CommandLine.DONE, said: String = "") -> void:
	var press: CommandPress = state.press_of(kind, name)
	press.lines[0].take({"state": to, "ground": "words", "answer": [said] if not said.is_empty() else []})
	press.changed.emit()

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)

func package(fields: Dictionary) -> void:
	var payload: Dictionary = {"followers": []}
	payload.merge(fields, true)
	say(Protocol.MMAPPER_CHAR_FOLLOWERS, payload)

static func of(offers: Array[Dictionary], field: String) -> Array[String]:
	var found: Array[String] = []
	for offer: Dictionary in offers:
		found.append(str(offer[field]))
	return found

func offer(offers: Array[Dictionary], kind: String) -> Dictionary:
	for one: Dictionary in offers:
		if one["kind"] == kind:
			return one
	return {}

## Takes an offer as a click would; what it sent.
func take(one: Dictionary) -> Array[String]:
	sent.clear()
	frames.do_offer(one)
	return sent.duplicate()

func the_group(extra: Dictionary = {}) -> void:
	var sam: Dictionary = {"id": M_SAM, "name": "Sam", "type": "ally", "mapid": 100, "hp-string": "fine"}
	sam.merge(extra, true)
	say("Group.Set", [
		{"id": YOU, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"},
		{"id": M_GANDALF, "name": "Gandalf", "type": "ally", "mapid": 100, "hp-string": "fine"},
		sam,
		{"id": M_EAGLE, "name": "a mother eagle", "type": "npc", "label": "one", "mapid": 100, "hp-string": "fine", "position": "standing"},
	])

func the_room() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": BOROMIR, "name": "*Boromir*", "type": "neutral", "position": "standing"},
		{"id": EAGLE, "name": "a mother eagle", "type": "npc", "labels": ["one"], "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
	])

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	console = ConsolePanel.new()
	hud.attach(console, [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	state = group.following
	feed = CombatFeed.new()
	director = CombatDirector.new()
	occupants = RoomOccupants.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, occupants]:
		hud.add_child(node)
	state.clock = func() -> float: return clock_now
	occupants.bind(chars)
	director.bind(feed, vitals, chars, occupants, null)
	CombatGroup.bind_group(director, group)
	frames = hud.group
	frames.watch(group)
	# As SessionController.setup_link() wires them.
	frames.send = record
	var in_game: Callable = func() -> bool: return playing
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(in_game))
	calls = hud.group_calls()
	calls.bind(hud.bindings, group, record, SessionGate.playing_when(in_game))
	calls.clock = func() -> float: return clock_now
	occupants.party = frames.party_figures
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90})
	the_group()
	the_room()
	occupants.set_viewer(VIEWER, FACING, true, FLOOR, [], FACING, false)
	await settle(6)

func run() -> void:
	root.size = Vector2i(1366, 768)
	await build()
	sent.clear()
	unknown()
	fields()
	on_the_minimap()
	await clicks()
	refusals()
	fighting()
	await nothing_by_itself()
	forgotten()
	hud.queue_free()
	await settle(2)
	print("follow protect smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

func words_have_room(id: int) -> void:
	var tag: Label = frames.tags.get(id)
	var item: Control = frames.item_of(id)
	if tag == null or item == null:
		check(false, "a card with words for %d" % id)
		return
	var words := Rect2(tag.position, tag.size)
	var named: Rect2 = item.call("name_row")
	var taken: Array[Rect2] = [Rect2(item.position + named.position, named.size)]
	for bar: String in ["hp", "mana", "moves"]:
		var line: VitalBar = item.get(bar)
		taken.append(Rect2(item.position + line.position, line.size))
	var clear: bool = Rect2(item.position, item.size).encloses(words)
	for other: Rect2 in taken:
		clear = clear and not other.intersects(words)
	check(clear and words.size.x > 0.0, "on a %s card the words have their own room, off the name and the bars: %s, name row %s, card %s"
		% [frames.tier_of(id), words, taken[0], Rect2(item.position, item.size)])

func long_name_has_room() -> void:
	say("Group.Update", {"id": M_GANDALF, "name": LONG_NAME})
	for card_size: String in GroupView.SIZES:
		frames.view.set_value("size", card_size)
		for tier: StringName in [GroupView.CORE, GroupView.SMALL]:
			frames.view.choose(LONG_NAME, tier)
			package({"following": LONG_NAME, "leader": {"name": LONG_NAME, "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
			check(frames.tier_of(M_GANDALF) == tier and frames.tag_of(M_GANDALF) == "leads · following" and frames.item_of(M_GANDALF).get("who") == LONG_NAME,
				"a long name, %s %s card: %s" % [card_size, tier, frames.tag_of(M_GANDALF)])
			words_have_room(M_GANDALF)
	frames.view.choose(LONG_NAME, GroupView.AUTO)
	frames.view.set_value("size", "normal")
	say("Group.Update", {"id": M_GANDALF, "name": "Gandalf"})

# -- Nothing from MMapper ------------------------------------------------------------------------

func unknown() -> void:
	check(not state.bonds_known and state.followed.is_empty() and state.leader.is_empty() and not state.protect_known,
		"before any package nothing is known of following")
	check(group.leader_id() == 0, "and nobody leads")
	check(frames.tag_of(M_GANDALF).is_empty() and frames.tag_of(M_SAM).is_empty(), "no frame says anything")
	var gandalf: Array[Dictionary] = frames.member_offers(M_GANDALF)
	check(of(gandalf, "label") == ["Follow Gandalf", "Stop following", "Protect Gandalf"],
		"a member's frame offers Follow, Stop following (whom the player follows is not known) and Protect: %s" % [of(gandalf, "label")])
	check(of(gandalf, "command") == ["follow gandalf", "follow self", "protect gandalf"], "with their commands: %s" % [of(gandalf, "command")])
	var boromir: Array[Dictionary] = frames.figure_offers(BOROMIR)
	check(of(boromir, "command") == ["follow boromir", "follow self"], "a player who is not of the group: no Protect: %s" % [of(boromir, "label")])
	check(of(frames.figure_offers(GANDALF), "command") == ["follow gandalf", "follow self", "protect gandalf"],
		"a member's figure offers what their frame does")
	check(of(frames.figure_offers(ORC), "command") == ["follow orc"] and of(frames.figure_offers(ORC), "label") == ["Follow Orc"],
		"a creature: Follow by its target word: %s" % [frames.figure_offers(ORC)])
	check(frames.figure_offers(EAGLE).is_empty() and frames.figure_offers(999).is_empty(), "nothing for the player's own follower or nobody")
	check(frames.member_offers(M_EAGLE).is_empty() and frames.member_offers(YOU).is_empty() and frames.member_offers(77).is_empty(),
		"nothing on a follower's line, for the player, or for no member")
	# The old package: followers alone.
	package({})
	check(state.has_package and not state.bonds_known and group.leader_id() == 0 and frames.tag_of(M_GANDALF).is_empty(),
		"a package without the new fields says nothing of following either")
	check(of(frames.member_offers(M_GANDALF), "kind") == ["follow", "unfollow", "protect"], "and the entries stay as they were")
	# The group's own word is the second source.
	say("Group.Update", {"id": M_SAM, "leader": true})
	check(group.leader_id() == M_SAM and frames.tag_of(M_SAM) == "leads", "a member carrying MUME's `leader` leads: %s" % frames.tag_of(M_SAM))
	say("Group.Update", {"id": M_SAM, "leader": false})
	check(group.leader_id() == 0 and frames.tag_of(M_SAM).is_empty(), "and no longer without it")
	check(sent.is_empty(), "nothing was sent by any of that: %s" % [sent])

# -- The package's fields -------------------------------------------------------------------------

func fields() -> void:
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
	check(state.bonds_known and state.followed == "Gandalf" and state.players == PackedStringArray(["Budrin"])
		and state.protect_known and state.protecting == PackedStringArray(["Sam"]), "the four fields are read: %s %s %s" % [state.followed, state.players, state.protecting])
	check(group.leader_id() == M_GANDALF, "the one followed leads: %d" % group.leader_id())
	check(state.follows("*Gandalf*") and not state.follows("Sam") and state.protects("sam") and not state.protects("Gandalf"),
		"follows() and protects() by the bare name")
	check(frames.tier_of(M_GANDALF) == GroupView.CORE and frames.tag_of(M_GANDALF) == "leads · following",
		"the leader's card says leads and following: %s (%s)" % [frames.tag_of(M_GANDALF).c_escape(), frames.tier_of(M_GANDALF)])
	check(frames.tag_of(M_SAM) == "protected", "the protected one's says protected: %s" % frames.tag_of(M_SAM))
	var tag: Label = frames.tags[M_GANDALF]
	var frame: Control = frames.item_of(M_GANDALF)
	check(Rect2(frame.position, frame.size).grow(1.0).encloses(Rect2(tag.position, tag.size)) and tag.tooltip_text.is_empty()
		and is_equal_approx(tag.modulate.a, 1.0), "the words stand inside the frame, undimmed, with no tooltip: %s in %s" % [Rect2(tag.position, tag.size), Rect2(frame.position, frame.size)])
	words_have_room(M_GANDALF)
	for size_word: StringName in GroupView.CHOICES:
		if size_word == GroupView.HIDDEN:
			continue
		frames.view.choose("Gandalf", size_word)
		package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam", "Gandalf"]}})
		words_have_room(M_GANDALF)
	frames.view.choose("Gandalf", GroupView.AUTO)
	long_name_has_room()
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
	tag = frames.tags[M_GANDALF]
	check(of(frames.member_offers(M_GANDALF), "label") == ["Stop following", "Protect Gandalf"],
		"the one followed offers Stop following: %s" % [of(frames.member_offers(M_GANDALF), "label")])
	check(of(frames.member_offers(M_SAM), "label") == ["Follow Sam", "Stop protecting Sam"]
		and of(frames.member_offers(M_SAM), "command") == ["follow sam", "protect sam"],
		"the protected one offers Follow and Stop protecting, which is `protect sam` again: %s" % [of(frames.member_offers(M_SAM), "command")])
	check(of(frames.figure_offers(BOROMIR), "label") == ["Follow Boromir"], "a stranger only Follow, now that the one followed is known")
	# The group's flag gives way to MMapper's word.
	say("Group.Update", {"id": M_SAM, "leader": true})
	check(group.leader_id() == M_GANDALF, "the package comes before the group's flag")
	# The player leads.
	package({"leader": {"you": true}, "players": ["Budrin"], "protect": {"protecting": []}})
	check(group.leader_id() == YOU and state.followed.is_empty() and state.protecting.is_empty(), "leader.you: the player leads, follows nobody")
	check(frames.tag_of(M_GANDALF).is_empty() and frames.tag_of(M_SAM).is_empty(), "and no member's frame says leads, following or protected")
	# Nobody known to lead: the group's flag again.
	package({"players": []})
	check(group.leader_id() == M_SAM and frames.tag_of(M_SAM) == "leads", "with no `leader` in the package the group's flag is the second source")
	# One followed who is not of the group.
	package({"following": "Grayelf", "leader": {"name": "Grayelf", "you": false}, "players": []})
	check(state.followed == "Grayelf" and group.leader_id() == M_SAM, "a leader who is nobody of the group leaves the group's flag")
	say("Group.Update", {"id": M_SAM, "leader": false})
	check(group.leader_id() == 0, "and nobody without it")
	package({"following": "Sam", "leader": {"name": "Sam", "you": false}, "players": [],
		"groupLeader": {"grouped": true, "name": "Gandalf", "you": false}})
	check(state.group_leader.get("name") == "Gandalf" and group.leader_id() == M_GANDALF,
		"MUME's group sentence names the leader, ahead of whom the player follows (FEAT.681): %d" % group.leader_id())
	package({"following": "Sam", "leader": {"name": "Sam", "you": false}, "players": [],
		"groupLeader": {"grouped": true, "you": true}})
	check(group.leader_id() == YOU, "leadership transferred to the player: the player leads")
	package({"following": "Sam", "leader": {"name": "Sam", "you": false}, "players": [],
		"groupLeader": {"grouped": false, "you": false}})
	say("Group.Update", {"id": M_SAM, "leader": true})
	check(group.leader_id() == 0, "after a disband or leave nobody leads, whatever the follow bond or the group's flag")
	say("Group.Update", {"id": M_SAM, "leader": false})
	package({"players": []})
	check(state.group_leader.is_empty() and group.leader_id() == 0, "a package without groupLeader says nothing of it")
	check(sent.is_empty(), "nothing was sent by any of that: %s" % [sent])

# -- The minimap ----------------------------------------------------------------------------------

static func place(mapid: int) -> Dictionary:
	return {"cell": Vector3i(mapid - 100, 0, 0), "known": true} if mapid >= 100 and mapid < 110 else {}

func on_the_minimap() -> void:
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": []})
	say("Group.Update", {"id": M_GANDALF, "mapid": 102})
	say("Group.Update", {"id": M_SAM, "mapid": 103})
	var marks: Array[Dictionary] = group.map_marks()
	var leading: Array[int] = []
	for mark: Dictionary in marks:
		if bool(mark.get("leader", false)):
			leading.append(int(mark["id"]))
	check(leading == [M_GANDALF], "the group's data for the minimap marks the leader alone: %s" % [leading])
	var view: Dictionary = {"size": Vector2(255, 255), "step": 20.0, "middle": Vector2(0, 0), "level": 0, "own": 100}
	var radius: Dictionary[int, float] = {}
	var ringed: Array[int] = []
	for mark: Dictionary in Minimap.group_marks_for(marks, view, place):
		for dot: Dictionary in mark.get("dots", []):
			radius[int(dot["id"])] = float(dot["radius"])
			if bool(dot["leader"]):
				ringed.append(int(dot["id"]))
	check(ringed == [M_GANDALF] and radius.has(M_SAM) and is_equal_approx(radius[M_GANDALF], radius[M_SAM] * Minimap.GROUP_LEADER)
		and Minimap.GROUP_LEADER > 1.0 and Minimap.GROUP_LEADER <= 1.3,
		"the leader's dot is slightly larger and carries the ring: %s" % [radius])
	package({"players": []})
	check(group.map_marks().all(func(mark: Dictionary) -> bool: return not mark.has("leader")), "with nobody leading no mark is the leader's")
	say("Group.Update", {"id": M_GANDALF, "mapid": 100})
	say("Group.Update", {"id": M_SAM, "mapid": 100})

# -- Clicks ---------------------------------------------------------------------------------------

func clicks() -> void:
	package({"players": [], "protect": {"protecting": []}})
	await settle(2)
	sent.clear()
	# The frame's menu.
	check(frames.open_menu(M_SAM, Vector2(40, 40)), "the frame's menu opens")
	var labels: Array[String] = []
	for index: int in range(frames.menu.item_count):
		if frames.menu.get_item_id(index) >= GroupFrames.MENU_BOND:
			labels.append(frames.menu.get_item_text(index))
	check(labels == ["Follow Sam", "Protect Sam", "Remove from group", "Make leader"] and not frames.menu.is_item_disabled(frames.menu.get_item_index(GroupFrames.MENU_BOND)),
		"with Follow Sam and Protect Sam under the shown-as choices, then the group's own: %s" % [labels])
	check(sent.is_empty(), "opening it sends nothing")
	frames.menu.id_pressed.emit(GroupFrames.MENU_BOND)
	check(sent == ["follow sam"], "a click on Follow Sam sends exactly `follow sam`: %s" % [sent])
	check(state.waiting(FollowersState.FOLLOW, "Sam") and frames.tag_of(M_SAM) == "follow…", "and waits, said on the frame: %s" % frames.tag_of(M_SAM))
	frames.menu.hide()
	frames.open_menu(M_SAM, Vector2(40, 40))
	check(frames.menu.is_item_disabled(frames.menu.get_item_index(GroupFrames.MENU_BOND))
		and not frames.menu.is_item_disabled(frames.menu.get_item_index(GroupFrames.MENU_BOND + 1)), "the entry is disabled meanwhile, Protect is not")
	sent.clear()
	frames.menu.id_pressed.emit(GroupFrames.MENU_BOND)
	check(sent.is_empty() and take(offer(frames.member_offers(M_SAM), "follow")).is_empty(), "a second click sends nothing while it waits")
	check(take(offer(frames.figure_offers(BOROMIR), "follow")).is_empty(), "nor does Follow on somebody else: one wait for following")
	frames.menu.hide()
	# A package that says nothing new of following leaves the wait.
	package({"players": ["Budrin"], "protect": {"protecting": []}})
	check(state.waiting(FollowersState.FOLLOW, "Sam"), "a package in which `following` did not change leaves it waiting")
	package({"following": "Sam", "leader": {"name": "Sam", "you": false}, "players": ["Budrin"], "protect": {"protecting": []}})
	check(state.waiting(FollowersState.FOLLOW, "Sam"), "`following` arriving is not the command's own end")
	answer(FollowersState.FOLLOW, "Sam")
	check(not state.waiting(FollowersState.FOLLOW, "Sam") and frames.tag_of(M_SAM) == "leads · following",
		"its answer ends the wait: %s" % frames.tag_of(M_SAM).c_escape())
	var stop: Dictionary = offer(frames.member_offers(M_SAM), "unfollow")
	check(take(stop) == ["follow self"], "Stop following sends exactly `follow self`")
	check(state.waiting(FollowersState.UNFOLLOW, "Sam") and frames.tag_of(M_SAM) == "leads · following", "and waits; the frame says what is still so")
	clock_now += 60.0
	check(state.waiting(FollowersState.UNFOLLOW, "Sam") and take(offer(frames.member_offers(M_SAM), "unfollow")).is_empty(), "still waiting after a minute, nothing more sent")
	answer(FollowersState.UNFOLLOW, "Sam", CommandLine.UNCLEAR)
	check(not state.waiting(FollowersState.UNFOLLOW, "Sam"), "over when MMapper has no clear answer")
	await settle(3)
	check(not frames.is_processing() or state.next_change_at() == INF, "and the frames have nothing left to wait for")
	check(take(offer(frames.member_offers(M_SAM), "unfollow")) == ["follow self"], "the entry can be clicked again")
	answer(FollowersState.UNFOLLOW, "Sam")
	package({"players": ["Budrin"], "protect": {"protecting": []}})
	check(not state.waiting(FollowersState.UNFOLLOW, "Sam") and frames.tag_of(M_SAM).is_empty() and group.leader_id() == 0,
		"that wait is over, and Sam leads no more")
	# Protect, its switch, and the figure's entries.
	check(take(offer(frames.figure_offers(GANDALF), "protect")) == ["protect gandalf"], "Protect on a member's figure sends exactly `protect gandalf`")
	check(frames.tag_of(M_GANDALF) == "protect…" and state.waiting(FollowersState.PROTECT, "Gandalf") and not state.waiting(FollowersState.PROTECT, "Sam"),
		"and waits for Gandalf alone: %s" % frames.tag_of(M_GANDALF))
	check(take(offer(frames.member_offers(M_SAM), "protect")) == ["protect sam"], "Protect Sam goes meanwhile: a wait each")
	package({"players": ["Budrin"], "protect": {"protecting": ["Gandalf"]}})
	answer(FollowersState.PROTECT, "Gandalf")
	check(not state.waiting(FollowersState.PROTECT, "Gandalf") and state.waiting(FollowersState.PROTECT, "Sam")
		and frames.tag_of(M_GANDALF) == "protected" and frames.tag_of(M_SAM) == "protect…", "the answer about Gandalf ends his wait, not Sam's")
	package({"players": ["Budrin"], "protect": {"protecting": ["Gandalf", "Sam"]}})
	answer(FollowersState.PROTECT, "Sam")
	check(not state.waiting(FollowersState.PROTECT, "Sam") and frames.tag_of(M_SAM) == "protected", "several can be protected at once")
	var unprotect: Dictionary = offer(frames.member_offers(M_GANDALF), "unprotect")
	check(str(unprotect.get("label", "")) == "Stop protecting Gandalf" and take(unprotect) == ["protect gandalf"],
		"Stop protecting Gandalf sends `protect gandalf` again (MUME's switch)")
	check(frames.tag_of(M_GANDALF) == "protected", "the frame says protected until MUME says otherwise")
	package({"players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
	answer(FollowersState.UNPROTECT, "Gandalf")
	check(not state.waiting(FollowersState.UNPROTECT, "Gandalf") and frames.tag_of(M_GANDALF).is_empty(), "and no longer once he is out of `protecting`")
	# Nothing went: no wait.
	sending = false
	check(take(offer(frames.figure_offers(BOROMIR), "follow")).is_empty() and not state.waiting(FollowersState.FOLLOW, "Boromir"),
		"a command that could not be sent (not driving) leaves no wait")
	sending = true
	check(take(offer(frames.figure_offers(BOROMIR), "follow")) == ["follow boromir"], "Follow on a stranger's figure sends exactly `follow boromir`")
	package({"following": "Boromir", "leader": {"name": "Boromir", "you": false}, "players": [], "protect": {"protecting": ["Sam"]}})
	answer(FollowersState.FOLLOW, "Boromir")
	check(of(frames.figure_offers(BOROMIR), "label") == ["Stop following"], "whose figure then offers Stop following")
	package({"players": [], "protect": {"protecting": []}})

# -- MUME's refusals ------------------------------------------------------------------------------

func refusals() -> void:
	for said: String in ["Gandalf doesn't want you to follow him!", "Sorry, but following in 'loops' is not allowed."]:
		check(take(offer(frames.member_offers(M_GANDALF), "follow")) == ["follow gandalf"] and state.waiting(FollowersState.FOLLOW, "Gandalf"), "asked, waiting")
		answer(FollowersState.FOLLOW, "Gandalf", CommandLine.REFUSED, said)
		check(not state.waiting(FollowersState.FOLLOW, "Gandalf") and frames.tag_of(M_GANDALF).is_empty(), "refused, the wait is over: %s" % said)
	check(take(offer(frames.member_offers(M_GANDALF), "follow")) == ["follow gandalf"], "following asked again")
	check(take(offer(frames.member_offers(M_GANDALF), "protect")) == ["protect gandalf"], "protect asked beside it")
	answer(FollowersState.FOLLOW, "Gandalf", CommandLine.REFUSED)
	check(state.waiting(FollowersState.PROTECT, "Gandalf"), "a refusal of following is not one of protecting")
	answer(FollowersState.PROTECT, "Gandalf", CommandLine.REFUSED, "You can only protect those in your group.")
	check(not state.waiting(FollowersState.PROTECT, "Gandalf"), "a refused protect ends its own wait")

# -- Not on the one fought ------------------------------------------------------------------------

func fighting() -> void:
	say("Room.Chars.Update", {"id": BOROMIR, "fighting": "you"})
	check(frames.figure_offers(BOROMIR).is_empty(), "nothing is offered on a player who is fighting the player")
	say("Room.Chars.Update", {"id": GANDALF, "fighting": "you"})
	check(frames.member_offers(M_GANDALF).is_empty() and frames.figure_offers(GANDALF).is_empty(), "nor on a member who is, on the frame or the figure")
	say("Room.Chars.Update", {"id": BOROMIR, "fighting": null})
	say("Room.Chars.Update", {"id": GANDALF, "fighting": null})
	say("Room.Chars.Update", {"id": SAM, "fighting": "an orc"})
	check(not frames.figure_offers(BOROMIR).is_empty() and not frames.member_offers(M_SAM).is_empty(), "one fighting somebody else is offered as ever")
	say("Room.Chars.Update", {"id": SAM, "fighting": null})
	say("Room.Chars.Update", {"id": ORC, "fighting": "you"})
	check(frames.figure_offers(ORC).is_empty(), "nor on a creature that is fighting the player")
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	package({"following": "an orc"})
	check(of(frames.figure_offers(ORC), "label") == ["Stop following"], "a followed creature: Stop following: %s" % [frames.figure_offers(ORC)])
	package({"following": null})

# -- Nothing by itself ----------------------------------------------------------------------------

func nothing_by_itself() -> void:
	sent.clear()
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
	the_room()
	the_group()
	director.targets.select(GANDALF)
	frames.pick_member(M_SAM)
	frames.open_menu(M_GANDALF, Vector2(40, 40))
	frames.menu.hide()
	calls.speech({"tag": "say", "category": "communication", "text": "Gandalf says 'FLEE'"})
	check(calls.banner_text() == "Gandalf: FLEE", "the one followed is the leader for the calls: his call is the banner: %s" % calls.banner_text())
	package({"players": [], "protect": {"protecting": []}})
	clock_now += 30.0
	await settle(4)
	check(sent.is_empty(), "packages, a look, the group, picks, an open menu, a call heard and time send nothing: %s" % [sent])

# -- Forgotten with the link ----------------------------------------------------------------------

func forgotten() -> void:
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": ["Budrin"], "protect": {"protecting": ["Sam"]}})
	take(offer(frames.member_offers(M_SAM), "follow"))
	group.clear()
	check(not state.bonds_known and state.followed.is_empty() and state.leader.is_empty() and state.players.is_empty()
		and state.protecting.is_empty() and not state.waiting(FollowersState.FOLLOW, "Sam") and group.leader_id() == 0,
		"with the link gone nothing is known of following, and nothing waits")
	the_group()
	check(of(frames.member_offers(M_GANDALF), "kind") == ["follow", "unfollow", "protect"] and frames.tag_of(M_GANDALF).is_empty(),
		"and the entries are those of not knowing again")
