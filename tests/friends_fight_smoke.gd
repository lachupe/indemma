# tier: fast
extends "res://tests/test_support.gd"

# Friends in a fight (TODO 12.3; powwow ideas 11-12), synthetic: a HUD alone under the root with its real bindings
# (a key is answered by the resolver and its command done by tests/hud_keys_support.gd) and a command line, the room's crowd on a floor of one cell (RoomOccupants), the fight (CombatDirector) and the
# group (GroupState, GroupFrames, GroupCalls) wired as SessionController wires them, GMCP and MMapper's packages fed
# by hand, a clock the test steps, and a send that records what would have gone to MUME. No map, no link.
#
#   - tints: whose blow a blow is (GroupState.blow_side()) and its colour (CombatBlows.blow_colour()) for a
#     friend dealing, a friend taking, the player's own and strangers', a defence, and none where the name could
#     be a wild creature's; the words floated and the wash on the one struck, through on_blow();
#   - the dying mark: the edge on the frame and the ring on the figure at "bad", "awful" and "dying", pulsing from
#     "awful", cleared when the member recovers; on a follower's line; never on a figure that is not certainly theirs;
#   - Save: who it names in several setups (worst first, a player before a follower, the buffer, the group's order,
#     held a moment), exactly `rescue <word>` once per click and per key, hidden and deaf with nobody;
#   - fled: "fled east" after a flee attempt and the line, in either order with the Remove, "left north" for one
#     who walked and only after a moment, the group's word of the new room where no line came, the arrow at the
#     exit, their expiry by the clock, nothing for a stranger;
#   - calls: each call's exact command per click in the list, the call with a direction saying nothing until the way
#     is given by a click, a key bound to a call's line shown on its button;
#   - heard: the leader's call on the banner with the right words and its expiry, a member's as the smaller line,
#     nothing for talk, a stranger, a narrate, a question or the player's own; one heard both ways shown once;
#   - nothing is ever sent without a press.
#
#   ./run.sh --headless --script tests/friends_fight_smoke.gd

const Answers = preload("res://tests/command_answer_support.gd")
const Keys = preload("res://tests/hud_keys_support.gd")

var failed: bool = false
var failures: int = 0
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 100.0

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var occupants: RoomOccupants
var keys: InputBindings
var bar: TargetBar
var frames: GroupFrames
var calls: GroupCalls

const VIEWER := Vector3(0.0, 0.0, 3.0)
const FACING := Vector3(0.0, 0.0, -1.0)
const FLOOR := Rect2(-8.0, -8.0, 16.0, 16.0)

const GANDALF: int = 21
const SAM: int = 22
const WOLF: int = 44
const EAGLE: int = 41
const ORC: int = 51
const ORC2: int = 52
const DWARF: int = 55
## The group's ids.
const M_GANDALF: int = 2
const M_SAM: int = 3
const M_WOLF: int = 31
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
	sent.append(text)
	Answers.enrol(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()

func answered() -> void:
	Answers.answer(bar)
	bar.refresh()

## A chord pressed: the command it is bound to, done; what it sent.
func key(chord: String) -> Array[String]:
	sent.clear()
	Keys.press(hud, chord)
	await settle(1)
	return sent.duplicate()

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	return sent.duplicate()

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

func leaves(who: String, direction: String) -> void:
	RoomOccupantsHints.movement_seen(occupants, {"tag": "move_out", "category": "movement", "text": "%s leaves %s." % [who, direction],
		"direction": direction, "children": [{"tag": "character", "category": "entity", "text": who}]})

func heard_say(text: String, tag: String = "say") -> void:
	calls.speech({"tag": tag, "category": "communication", "text": text})

func the_group() -> void:
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"},
		{"id": M_GANDALF, "name": "Gandalf", "type": "ally", "mapid": 100, "leader": true, "hp-string": "fine"},
		{"id": M_SAM, "name": "Sam", "type": "ally", "mapid": 100, "hp-string": "fine"},
		npc(M_EAGLE, "a mother eagle", {"label": "one"}),
		npc(M_WOLF, "a black wolf"),
	])

func the_room() -> void:
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": EAGLE, "name": "a mother eagle", "type": "npc", "labels": ["one"], "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": ORC2, "name": "a snaga", "type": "npc", "position": "standing"},
		{"id": DWARF, "name": "a dwarf", "type": "npc", "position": "standing"},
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
	feed = CombatFeed.new()
	director = CombatDirector.new()
	occupants = RoomOccupants.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, occupants]:
		hud.add_child(node)
	group.following.clock = func() -> float: return clock_now
	occupants.bind(chars)
	director.bind(feed, vitals, chars, occupants, null)
	CombatGroup.bind_group(director, group)
	keys = hud.bindings
	bar = hud.target
	frames = hud.group
	frames.watch(group)
	# As SessionController.setup_link() wires them.
	var in_game: Callable = func() -> bool: return playing
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(in_game))
	calls = hud.group_calls()
	calls.bind(keys, group, record, SessionGate.playing_when(in_game))
	calls.clock = func() -> float: return clock_now
	occupants.party = frames.party_figures
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: RoomOccupantsParty.party_changed(occupants))
	group.group_reset.connect(RoomOccupantsParty.party_changed.bind(occupants))
	occupants.doors = {"north": Vector3(0, 0, -7.4), "south": Vector3(0, 0, 7.4), "east": Vector3(7.4, 0, 0), "west": Vector3(-7.4, 0, 0)}
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90})
	the_group()
	the_room()
	occupants.set_viewer(VIEWER, FACING, true, FLOOR, [], FACING, false)
	await settle(6)

func run() -> void:
	root.size = Vector2i(1366, 768)
	await build()
	the_table()
	await tints()
	await dying()
	await saving()
	await fled()
	await calling()
	await hearing()
	await group_channel()
	await nothing_by_itself()
	hud.queue_free()
	await settle(2)
	print("friends fight smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

# -- The table -----------------------------------------------------------------------------------

func the_table() -> void:
	var ids: PackedStringArray = []
	for call: Dictionary in calls.calls:
		ids.append(str(call["id"]))
	check(ids == PackedStringArray(["flee", "rescue", "disengage", "go", "wait", "ride"]), "the calls are the file's six: %s" % ids)

# -- Tints ---------------------------------------------------------------------------------------

func words(text: String) -> FloatingText:
	for child: Node in director.get_children():
		if child is FloatingText and not child.is_queued_for_deletion() and (child as FloatingText).label.text == text:
			return child
	return null

func blow(actor: String, target: String, severity: String, outcome: String = "hit") -> void:
	CombatBlows.on_blow(director, {"kind": "blow", "outcome": outcome, "actor": actor, "target": target, "severity": severity})
	for i: int in range(4):
		CombatBlows.flush(director)
	await settle(1)

func tints() -> void:
	# Whose blow it is: the one place.
	check(group.blow_side(chars, GANDALF, ORC) == GroupState.SIDE_DEALS, "a member striking a stranger: the group deals")
	check(group.blow_side(chars, ORC, SAM) == GroupState.SIDE_TAKES, "a stranger striking a member: the group takes")
	check(group.blow_side(chars, WOLF, ORC) == GroupState.SIDE_DEALS and group.blow_side(chars, ORC, EAGLE) == GroupState.SIDE_TAKES,
		"the followers are the group's too")
	check(group.blow_side(chars, ORC, DWARF) == "", "strangers' blows are nobody's")
	check(group.blow_side(chars, GANDALF, SAM) == GroupState.SIDE_TAKES, "one of the group struck comes before one striking")
	check(group.blow_side(chars, -1, ORC, true) == "" and group.blow_side(chars, ORC, -1, true) == "" and group.blow_side(chars, GANDALF, -1, true) == "",
		"the player's own blows, dealt and taken, are never the group's")
	# The colours.
	var hit: Dictionary = {"outcome": "hit", "actor": "Gandalf", "target": "an orc"}
	check(CombatBlows.blow_colour(director, hit, GroupState.SIDE_DEALS) == CombatDirector.FRIEND_DEALS, "a friend's blow has its own tint")
	check(CombatBlows.blow_colour(director, hit, GroupState.SIDE_TAKES) == CombatDirector.FRIEND_TAKES, "a blow on a friend has another")
	check(CombatBlows.blow_colour(director, hit, "") == CombatDirector.BYSTANDER, "a stranger's blow is a bystander's")
	check(CombatBlows.blow_colour(director, {"outcome": "hit", "actor": "you", "target": "an orc"}, GroupState.SIDE_DEALS) == CombatDirector.OUTGOING
		and CombatBlows.blow_colour(director, {"outcome": "hit", "actor": "an orc", "target": "you"}, GroupState.SIDE_TAKES) == CombatDirector.INCOMING,
		"the player's own stay as they were")
	check(CombatBlows.blow_colour(director, {"outcome": "parry", "actor": "an orc", "target": "Sam"}, GroupState.SIDE_TAKES) == CombatDirector.DEFENCE,
		"a defence stays a defence, whoever's")
	var tones: Array[Color] = [CombatDirector.FRIEND_DEALS, CombatDirector.FRIEND_TAKES, CombatDirector.INCOMING, CombatDirector.OUTGOING,
		CombatDirector.BYSTANDER, CombatDirector.DEFENCE]
	var nearest: float = INF
	for a: int in range(tones.size()):
		for b: int in range(a + 1, tones.size()):
			nearest = minf(nearest, Vector3(tones[a].r - tones[b].r, tones[a].g - tones[b].g, tones[a].b - tones[b].b).length())
	check(nearest > 0.12, "the six colours of a blow are apart: the nearest two %.2f" % nearest)
	# Through the fight: the words over the one struck, and the wash.
	await blow("an orc", "Sam", "hard")
	var on_sam: FloatingText = words("Hard!")
	check(on_sam != null and on_sam._colour == CombatDirector.FRIEND_TAKES, "a blow on Sam floats in the friend-takes tint: %s" % [on_sam._colour if on_sam != null else Color.BLACK])
	check(occupants.views[SAM].marks.pulsing(), "and Sam is washed in it for a moment")
	await blow("Gandalf", "an orc", "strongly")
	var by_gandalf: FloatingText = words("Strongly!")
	check(by_gandalf != null and by_gandalf._colour == CombatDirector.FRIEND_DEALS, "Gandalf's blow floats in the friend-deals tint")
	check(occupants.views[ORC].marks.pulsing(), "and the orc he struck is washed in it")
	await blow("a black wolf", "a snaga", "lightly")
	check(words("Lightly!") != null and words("Lightly!")._colour == CombatDirector.FRIEND_DEALS, "a follower's blow is tinted as a member's")
	await blow("a snaga", "a dwarf", "barely")
	check(words("Barely!") != null and words("Barely!")._colour == CombatDirector.BYSTANDER and not occupants.views[DWARF].marks.pulsing(),
		"strangers' blows are grey, and wash nobody")
	await blow("an orc", "Sam", "", "miss")
	check(words("Miss") != null and words("Miss")._colour == CombatDirector.FRIEND_TAKES, "a miss at a friend is tinted too")
	# A wild wolf comes in: which wolf struck is not known, and nothing is tinted.
	say("Room.Chars.Add", {"id": 45, "name": "a black wolf", "type": "npc", "position": "standing"})
	await settle(3)
	check(bool(group.figure_of(chars, M_WOLF)["ambiguous"]), "with a wild wolf in the room the follower's figure is ambiguous")
	await blow("a black wolf", "a snaga", "very hard")
	check(words("Very hard!") != null and words("Very hard!")._colour == CombatDirector.BYSTANDER, "an ambiguous match is not tinted: %s" % [words("Very hard!")._colour if words("Very hard!") != null else Color.BLACK])
	# Labelled, the player's wolf is known again; but "a black wolf" may still be the wild one.
	say("Group.Update", {"id": M_WOLF, "label": "two"})
	say("Room.Chars.Update", {"id": WOLF, "labels": ["two"]})
	check(group.blow_side(chars, WOLF, ORC2) == GroupState.SIDE_DEALS, "by its label the wolf is the group's again")
	await blow("a black wolf", "a snaga", "extremely hard")
	check(words("Extremely hard!") != null and words("Extremely hard!")._colour == CombatDirector.BYSTANDER,
		"but a name a wild creature answers to as well is not tinted")
	say("Room.Chars.Remove", 45)
	await settle(3)

# -- The dying mark ------------------------------------------------------------------------------

func dying() -> void:
	var sam_view: EntityView = occupants.views[SAM]
	check(not sam_view.peril and frames.item_of(M_SAM) != null and int(frames.item_of(M_SAM).get("peril")) == 0, "nobody is marked while all are well")
	var tiers: Dictionary = {"bad": 1, "awful": 2, "dying": 3}
	for said: String in tiers:
		say("Group.Update", {"id": M_SAM, "hp-string": said})
		CombatGroup.mark_group(director)
		check(GroupState.danger_rank(group.members[M_SAM]) == tiers[said] and int(frames.item_of(M_SAM).get("peril")) == tiers[said],
			"at \"%s\" Sam's frame has the danger edge (%d)" % [said, tiers[said]])
		check(sam_view.peril and sam_view.marks.bond_colour() == EntityView.PERIL_COLOUR and sam_view.marks.bond_ring != null and sam_view.marks.bond_ring.visible,
			"and the ring of his figure is in the danger colour")
		check(frames.is_processing() == (int(tiers[said]) >= 2), "the edge pulses from \"awful\" on: %s at %s" % [frames.is_processing(), said])
	check(not occupants.views[GANDALF].peril and int(frames.item_of(M_GANDALF).get("peril")) == 0, "Gandalf, who is well, is not marked")
	say("Group.Update", {"id": M_SAM, "hp-string": "hurt"})
	CombatGroup.mark_group(director)
	check(not sam_view.peril and sam_view.marks.bond_colour() == EntityView.BOND_COLOURS[EntityView.Bond.GROUP] and int(frames.item_of(M_SAM).get("peril")) == 0,
		"recovered, the edge is gone and the ring is the group's green again")
	# No hit points left is dying, whatever the word; one dead is in no danger any more.
	check(GroupState.danger_rank({"hp": 0, "maxhp": 100}) == 3 and GroupState.danger_rank({"hp": -3, "maxhp": 100, "position": "dead"}) == 0
		and GroupState.danger_rank({"hp-string": "fine"}) == 0, "no hit points left is dying; a dead member is not in danger")
	# A follower: its line.
	say("Group.Update", {"id": M_EAGLE, "hp-string": "awful"})
	CombatGroup.mark_group(director)
	check(frames.follower_items.has(M_EAGLE) and frames.follower_items[M_EAGLE].peril == 2 and occupants.views[EAGLE].peril,
		"a follower close to death is marked on its line and its figure")
	say("Group.Update", {"id": M_EAGLE, "hp-string": "fine"})
	# One whose figure is not certainly theirs is marked on the line only.
	say("Group.Update", {"id": M_WOLF, "label": ""})
	say("Room.Chars.Update", {"id": WOLF, "labels": []})
	say("Room.Chars.Add", {"id": 45, "name": "a black wolf", "type": "npc", "position": "standing"})
	say("Group.Update", {"id": M_WOLF, "hp-string": "bad"})
	await settle(3)
	CombatGroup.mark_group(director)
	check(frames.follower_items[M_WOLF].peril == 1 and not occupants.views[WOLF].peril and not occupants.views[45].peril,
		"a follower that cannot be told from a wild creature has the edge on its line, and no figure is marked")
	say("Room.Chars.Remove", 45)
	say("Group.Update", {"id": M_WOLF, "hp-string": "fine"})
	CombatGroup.mark_group(director)
	await settle(3)

# -- Save ----------------------------------------------------------------------------------------

func saving() -> void:
	bar.refresh()
	check(not bar.save.visible and not bar.visible, "with nobody in danger there is no Save, and no band for it")
	check((await key("Shift+F9")).is_empty(), "and the key does nothing")
	# In danger, but nobody fights him: the mark, no Save.
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	check(not bar.save.visible and group.most_endangered(chars).is_empty(), "one in danger whom nobody fights is not for a rescue")
	check((await key("Shift+F9")).is_empty(), "and the key still does nothing")
	# An orc is on him.
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	check(bar.save.visible and bar.save.text == "Rescue Sam" and KeyHints.hint_of(bar.save) == keys.hint("#rescue worst") and bar.visible,
		"fought and at \"bad\": \"%s\", and the band stands for it" % bar.save.text)
	check(hud.fight_row.is_ancestor_of(bar) and bar.row.get_children().find(bar.save) == bar.row.get_children().find(bar.flee) + 1,
		"Save stands beside Flee")
	check(click(bar.save) == ["rescue sam"], "a click sends exactly `rescue sam`: %s" % [sent])
	check(bar.save.disabled and click(bar.save).is_empty() and (await key("Shift+F9")).is_empty(), "and waits for MUME's answer: no second command meanwhile")
	answered()
	check((await key("Shift+F9")) == ["rescue sam"], "the key sends the same, once: %s" % [sent])
	answered()
	# Someone worse off: at once, never mind the hold.
	say("Group.Update", {"id": M_GANDALF, "hp-string": "awful"})
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	check(bar.save.text == "Rescue Gandalf" and click(bar.save) == ["rescue gandalf"], "one worse off comes first, at once: %s" % bar.save.text)
	answered()
	# Equals: the name is held a moment, then the group's order decides.
	say("Group.Update", {"id": M_SAM, "hp-string": "dying"})
	check(bar.save.text == "Rescue Sam", "Sam dying comes before Gandalf at awful")
	say("Group.Update", {"id": M_GANDALF, "hp-string": "dying"})
	check(bar.save.text == "Rescue Sam", "an equal does not take the name from under the finger: %s" % bar.save.text)
	bar._saving_since = -100.0
	bar.refresh()
	check(bar.save.text == "Rescue Gandalf", "after the hold the first in the group's order has it: %s" % bar.save.text)
	# The one the player's own opponent is on comes first among equals.
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "hurt", "buffer": "Sam", "buffer-hits": "dying"})
	bar._saving_since = -100.0
	bar.refresh()
	check(bar.save.text == "Rescue Sam", "among equals the one the player's opponent is on: %s" % bar.save.text)
	say("Char.Vitals", {"opponent": null, "opponent-hits": null, "buffer": null, "buffer-hits": null})
	# A follower worse off than the players comes first; among equals a player does.
	say("Group.Update", {"id": M_GANDALF, "hp-string": "bad"})
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	say("Group.Update", {"id": M_EAGLE, "hp-string": "awful"})
	say("Room.Chars.Update", {"id": DWARF, "fighting": EAGLE})
	bar._saving_since = -100.0
	bar.refresh()
	check(bar.save.text == "Rescue Mother eagle" and click(bar.save) == ["rescue eagle"], "a follower worse off is saved first: %s, %s" % [bar.save.text, sent])
	answered()
	say("Group.Update", {"id": M_EAGLE, "hp-string": "bad"})
	bar._saving_since = -100.0
	bar.refresh()
	check(bar.save.text == "Rescue Gandalf", "among equals a player before a follower: %s" % bar.save.text)
	# Not in the room: nobody to rescue here.
	say("Group.Update", {"id": M_GANDALF, "mapid": 200})
	say("Group.Update", {"id": M_EAGLE, "hp-string": "fine"})
	bar._saving_since = -100.0
	bar.refresh()
	check(bar.save.text == "Rescue Sam", "a member in another room is not for a rescue: %s" % bar.save.text)
	say("Group.Update", {"id": M_GANDALF, "mapid": 100, "hp-string": "fine"})
	# The player is never the one.
	say("Group.Update", {"id": 1, "hp-string": "dying"})
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": ORC, "fighting": "you"})
	bar.refresh()
	check(not bar.save.visible and (await key("Shift+F9")).is_empty(), "the player's own danger is no Save, and the key sends nothing")
	say("Group.Update", {"id": 1, "hp-string": "fine"})
	# A rebinding shows on the button.
	say("Group.Update", {"id": M_SAM, "hp-string": "awful"})
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	var own := InputProfile.new()
	own.bindings["play|Alt+Y"] = "#rescue worst"
	own.bindings["play|Shift+F9"] = ""
	keys.lay([own])
	bar.refresh()
	check(bar.save.text == "Rescue Sam" and KeyHints.hint_of(bar.save) == "Alt+Y" and (await key("Alt+Y")) == ["rescue sam"],
		"a rebinding shows in the button's hint and works: %s" % KeyHints.hint_of(bar.save))
	answered()
	keys.lay([])
	# Out of the game nothing goes.
	playing = false
	check((await key("Shift+F9")).is_empty() and click(bar.save).is_empty(), "out of the game Save sends nothing")
	playing = true
	for id: int in [ORC, ORC2, DWARF]:
		say("Room.Chars.Update", {"id": id, "fighting": null})
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	bar.refresh()
	check(not bar.save.visible, "everyone well again: no Save")

# -- Where a member went --------------------------------------------------------------------------

func fled() -> void:
	# A flee: the attempt, the line, then the figure goes.
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "Sam"})
	check(frames.note_of(M_SAM).is_empty(), "a flee attempt alone says nothing: he may fail")
	leaves("Sam", "east")
	check(frames.note_of(M_SAM) == "fled east" and group.departure_words(M_SAM) == "fled east", "Sam's frame says \"fled east\": %s" % frames.note_of(M_SAM))
	check(CombatGroup.ways_shown(director) == PackedStringArray(["east"]), "and an arrow lies at the east exit: %s" % [CombatGroup.ways_shown(director)])
	say("Room.Chars.Remove", SAM)
	say("Group.Update", {"id": M_SAM, "mapid": 101})
	CombatGroup.member_moved(director, M_SAM, "north")
	check(frames.note_of(M_SAM) == "fled east", "the group's word of his new room does not change what the line said")
	clock_now += 5.5
	await settle(3)
	check(frames.note_of(M_SAM) == "fled east" and frames.notes[M_SAM].modulate.a == 1.0 and frames.item_of(M_SAM).modulate.a < 1.0,
		"5.5 s on it still stands, undimmed over the dimmed frame")
	clock_now += 1.0
	# The frame's words and the arrow are cleared on their own ticks: wait for them, not for a count of frames.
	await await_until(func() -> bool: return frames.note_of(M_SAM).is_empty() and CombatGroup.ways_shown(director).is_empty(), 5.0,
		"the fled words and the arrow clearing")
	check(frames.note_of(M_SAM).is_empty() and group.departure_words(M_SAM).is_empty() and CombatGroup.ways_shown(director).is_empty(),
		"after six seconds the words and the arrow are gone: \"%s\" %s" % [frames.note_of(M_SAM), CombatGroup.ways_shown(director)])
	# One who walks out, in no fight: "left", and only after a moment (a group on the road leaves at every step).
	leaves("Gandalf", "north")
	check(frames.note_of(M_GANDALF).is_empty(), "one who only walked out is not said at once")
	clock_now += 0.6
	await settle(3)
	check(frames.note_of(M_GANDALF) == "left north", "but a moment later: \"%s\"" % frames.note_of(M_GANDALF))
	# The player follows: nothing of the last room is said any more.
	director.body_moved(true)
	await settle(2)
	check(frames.note_of(M_GANDALF).is_empty() and CombatGroup.ways_shown(director).is_empty(), "the player in another room: the words and the arrows are gone")
	# The other order: the figure goes first, the line comes after.
	the_room()
	say("Group.Update", {"id": M_SAM, "mapid": 100})
	await settle(4)
	CombatGroup.mark_group(director)
	say("Room.Chars.Update", {"id": ORC, "fighting": GANDALF})
	say("Room.Chars.Update", {"id": GANDALF, "fighting": ORC})
	say("Room.Chars.Remove", GANDALF)
	leaves("Gandalf", "west")
	check(frames.note_of(M_GANDALF) == "fled west", "removed first and then told: one who was fighting fled: \"%s\"" % frames.note_of(M_GANDALF))
	director.body_moved(true)
	# No line at all: the group's word of the new room.
	the_room()
	await settle(4)
	CombatGroup.mark_group(director)
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "Sam"})
	say("Room.Chars.Remove", SAM)
	CombatGroup.member_moved(director, M_SAM, "south")
	check(frames.note_of(M_SAM) == "fled south" and CombatGroup.ways_shown(director) == PackedStringArray(["south"]), "no line, but the group says where he is: \"%s\"" % frames.note_of(M_SAM))
	director.body_moved(true)
	the_room()
	await settle(4)
	CombatGroup.mark_group(director)
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "Sam"})
	say("Room.Chars.Remove", SAM)
	CombatGroup.member_moved(director, M_SAM, "")
	check(frames.note_of(M_SAM) == "fled" and CombatGroup.ways_shown(director).is_empty(), "a room that is no neighbour: \"fled\" alone, and no guessed way: \"%s\"" % frames.note_of(M_SAM))
	director.body_moved(true)
	# A follower: its line says it.
	the_room()
	await settle(4)
	CombatGroup.mark_group(director)
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "a mother eagle"})
	leaves("A mother eagle", "south")
	check(frames.follower_items[M_EAGLE].status == "fled south", "a follower's line says where it fled: \"%s\"" % frames.follower_items[M_EAGLE].status)
	# A stranger leaving is nobody's.
	var before: Dictionary = group.departures.duplicate()
	leaves("An orc", "east")
	leaves("Boromir", "east")
	check(group.departures.size() == before.size() and not CombatGroup.ways_shown(director).has("east"), "a stranger leaving says nothing")
	director.body_moved(true)
	the_room()
	await settle(4)
	CombatGroup.mark_group(director)

# -- The calls -----------------------------------------------------------------------------------

func calling() -> void:
	bar.refresh()
	say("Room.Chars.Update", {"id": ORC, "fighting": "you"})
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "hurt"})
	check(bar.visible and bar.has_company(), "in a fight with company the list of calls can be opened")
	await settle(3)
	var band: float = hud.bars.size.x
	var needed: float = hud.fight_row.get_combined_minimum_size().x
	check(needed < band or is_equal_approx(needed, band), "the fight row fits its band at 1366: %.0f of %.0f" % [hud.fight_row.get_combined_minimum_size().x, band])
	var expected: Dictionary = {"flee": "emote says : FLEE", "rescue": "emote says : RESCUE", "disengage": "emote says : DISENGAGE",
		"wait": "emote says : wait", "ride": "emote says : ride"}
	# By the list.
	check(not calls.is_open(), "the list is closed")
	calls.toggle(bar)
	await settle(2)
	check(calls.is_open() and calls.list.visible and not calls.ways.visible and calls.buttons.size() == 6, "a click on Calls opens the list of the six, without the ways")
	check(calls.list.get_global_rect().end.y <= bar.get_global_rect().position.y, "over the button: %s above %s" % [calls.list.get_global_rect(), bar.get_global_rect()])
	calls.toggle(bar)
	check(not calls.is_open(), "a second click closes it")
	for id: String in expected:
		calls.toggle(bar)
		check(click(calls.buttons[id]) == [expected[id]], "the list's %s sends exactly \"%s\": %s" % [id, expected[id], sent])
		check(not calls.is_open(), "and closes the list")
	# The call with a direction: nothing until the way is given.
	calls.toggle(bar)
	check(click(calls.buttons["go"]).is_empty() and calls.is_open() and calls.ways.visible and calls.armed == "go", "\"all …\" says nothing yet: the ways show")
	check(click(calls.way_buttons["west"]) == ["emote says : all west"] and not calls.is_open() and calls.armed.is_empty(), "a click on a way says it, once: %s" % [sent])
	check(click(calls.way_buttons["west"]).is_empty(), "a way with no call waiting says nothing")
	# A key bound to a call's line shows on its button.
	var own := InputProfile.new()
	own.bindings["play|Alt+1"] = expected["flee"]
	own.bindings["play|Alt+5"] = expected["wait"]
	keys.lay([own])
	# The key hints stand in the list.
	calls.toggle(bar)
	await settle(2)
	check(calls.buttons["flee"].text == "Alt+1: FLEE" and calls.buttons["wait"].text == "Alt+5: WAIT", "the list shows each call's key: %s" % calls.buttons["flee"].text)
	calls.close()
	# Out of the game nothing goes.
	playing = false
	check(click(calls.buttons["flee"]).is_empty(), "out of the game a call sends nothing")
	playing = true
	keys.lay([])
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	say("Char.Vitals", {"opponent": null, "opponent-hits": null})

# -- Hearing a call ------------------------------------------------------------------------------

func hearing() -> void:
	check(group.leader_id() == M_GANDALF, "Gandalf leads, by MUME's own word")
	heard_say("Gandalf says 'flee east'")
	await settle(2)
	check(calls.banner_text() == "Gandalf: FLEE east" and calls.banner.visible and calls.line_text().is_empty(), "the leader's call is on the banner: \"%s\"" % calls.banner_text())
	check(calls.banner.get_theme_color("font_color") == HudStyle.ink(null, &"warning") and calls.banner.get_theme_font_size("font_size") > calls.line.get_theme_font_size("font_size"),
		"in the warning colour, larger than a member's line")
	check(calls.shown.get_global_rect().end.y <= calls.band_top(), "above the fight band: %s over %.0f" % [calls.shown.get_global_rect(), calls.band_top()])
	clock_now += 3.8
	await settle(2)
	check(calls.banner_text() == "Gandalf: FLEE east" and calls.banner.visible, "3.8 s on it still shows")
	clock_now += 0.3
	await settle(2)
	check(calls.banner_text().is_empty() and not calls.banner.visible, "after four seconds it is gone")
	# A member who does not lead: the smaller line.
	heard_say("Sam says 'RESCUE'")
	await settle(2)
	check(calls.line_text() == "Sam: RESCUE" and calls.line.visible and calls.banner_text().is_empty() and not calls.banner.visible, "a member's call is the smaller line: \"%s\"" % calls.line_text())
	clock_now += 4.1
	await settle(2)
	check(calls.line_text().is_empty() and not calls.line.visible, "and goes as the banner does")
	# The forms a call comes in.
	var forms: Dictionary = {
		"Gandalf tells you 'Group: wait'": "Gandalf: WAIT",
		"*Gandalf the Grey* says 'all s' in Westron.": "Gandalf: GO south",
		"Gandalf (G) hallucinates:  DISENGAGE": "Gandalf: DISENGAGE",
		"Gandalf says :  all out": "Gandalf: OUT",
		"Gandalf says 'resc'": "Gandalf: RESCUE",
		"Gandalf yells 'FLEE!!'": "Gandalf: FLEE",
		"Gandalf says 'ride'": "Gandalf: RIDE",
		"Gandalf says 'e'": "Gandalf: GO east",
	}
	for text: String in forms:
		clock_now += 5.0
		heard_say(text, "emote" if text.contains(":  ") else ("tell" if text.contains("tells") else "say"))
		check(calls.banner_text() == forms[text], "\"%s\" is \"%s\": \"%s\"" % [text, forms[text], calls.banner_text()])
	# What is no call.
	clock_now += 5.0
	for text: String in ["Gandalf says 'wait for me'", "Gandalf says 'go on then'", "Gandalf says 'flee?'", "Gandalf says 'out of moves'",
			"Boromir says 'flee east'", "Boromir tells you 'flee'", "You say 'flee'", "You tell the group 'flee east'",
			"Gandalf says 'i had to flee from the troll at the ford yesterday'", "Sam says 'e'", "Gandalf smiles happily."]:
		heard_say(text, "tell" if text.contains("tell") else "say")
		check(calls.banner_text().is_empty() and calls.line_text().is_empty(), "\"%s\" shows nothing" % text)
	heard_say("Gandalf narrates 'flee'", "narrate")
	calls.channel_text({"channel": "narrates", "talker": "Gandalf", "text": "Gandalf narrates 'flee'"})
	check(calls.banner_text().is_empty(), "a narrate is not read")
	# GMCP's copy: read too, and one heard both ways is shown once.
	var shown: Array[String] = []
	var count: Callable = func() -> void: shown.append(calls.banner.text)
	calls.banner.draw.connect(count)
	calls.channel_text({"channel": "tells", "talker": "Gandalf", "text": "Gandalf tells you 'flee n'"})
	check(calls.banner_text() == "Gandalf: FLEE north", "Comm.Channel.Text is read: \"%s\"" % calls.banner_text())
	var until: float = calls.banner_until
	clock_now += 1.0
	heard_say("Gandalf tells you 'flee n'", "tell")
	check(calls.banner_until == until, "the same call heard a second way inside a moment is not shown again")
	clock_now += 2.0
	heard_say("Gandalf tells you 'flee n'", "tell")
	check(calls.banner_until > until, "said again later, it is")
	calls.banner.draw.disconnect(count)
	calls.channel_text({"channel": "says", "talker": "Sam", "text": "wait"})
	check(calls.line_text() == "Sam: WAIT", "a text that is what was said alone goes by its talker: \"%s\"" % calls.line_text())
	# No leader known: everyone's call is the smaller line.
	clock_now += 10.0
	say("Group.Update", {"id": M_GANDALF, "leader": false})
	heard_say("Gandalf says 'flee west'")
	check(group.leader_id() == 0 and calls.banner_text().is_empty() and calls.line_text() == "Gandalf: FLEE west", "with no leader known a call is the smaller line: \"%s\"" % calls.line_text())
	# The player leads: nobody's call is the banner.
	clock_now += 10.0
	say("Group.Update", {"id": 1, "leader": true})
	heard_say("Sam says 'flee'")
	check(calls.banner_text().is_empty() and calls.line_text() == "Sam: FLEE", "where the player leads, a member's call is a line")
	say("Group.Update", {"id": 1, "leader": false})
	say("Group.Update", {"id": M_GANDALF, "leader": true})
	clock_now += 10.0
	await settle(2)

# -- Nothing by itself ---------------------------------------------------------------------------

func group_channel() -> void:
	var shown: Callable = func() -> String: return calls.banner_text() + calls.line_text()
	clock_now += 10.0
	calls.forget()
	heard_say("Gandalf tells the group 'FLEE east'", "tell")
	var from_text: String = shown.call()
	clock_now += 10.0
	calls.forget()
	var link := OfflineLink.new()
	calls.listen(PackageRouter.of(link))
	link.channel_text.connect(calls.channel_text)
	var coloured: String = "\u001b[32;1mGandalf\u001b[0;32m"
	link.feed([ProtocolFrames.comm_group(coloured, "FLEE east")])
	var from_package: String = shown.call()
	check(from_package == "Gandalf: FLEE east", "the Comm.Group package is a call, its speaker coloured as MUME writes him: \"%s\"" % from_package)
	clock_now += 10.0
	calls.forget()
	link.feed([[Protocol.COMM_CHANNEL_TEXT, {"channel": "says", "talker": coloured, "text": "\u001b[1mFLEE east\u001b[0m"}]])
	check(shown.call() == "Gandalf: FLEE east", "so is a coloured channel text: \"%s\"" % shown.call())
	check(from_text.is_empty(), "the text form is ignored: \"%s\"" % from_text)
	clock_now += 10.0
	calls.forget()
	link.feed([ProtocolFrames.comm_group("you", "FLEE east")])
	check(shown.call().is_empty(), "the player's own group tell is no call")
	link.free()

func nothing_by_itself() -> void:
	sent.clear()
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Char.Vitals", {"opponent": "a snaga", "opponent-hits": "hurt", "buffer": "you"})
	for said: String in ["hurt", "wounded", "bad", "awful", "dying"]:
		say("Group.Update", {"id": M_SAM, "hp-string": said})
		await blow("an orc", "Sam", "hard")
		await blow("Gandalf", "an orc", "hard")
		await settle(2)
	heard_say("Gandalf says 'flee east'")
	heard_say("Gandalf tells the group 'rescue'", "tell")
	heard_say("Sam says 'RESCUE'")
	calls.channel_text({"channel": "tells", "talker": "Gandalf", "text": "Gandalf tells you 'DISENGAGE and go WEST'"})
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "Gandalf"})
	leaves("Gandalf", "east")
	say("Room.Chars.Remove", GANDALF)
	say("Group.Update", {"id": M_GANDALF, "mapid": 101})
	CombatGroup.member_moved(director, M_GANDALF, "east")
	clock_now += 3.0
	await settle(20)
	check(bar.save.visible and bar.save.text.ends_with("Rescue Sam") and calls.banner_text().begins_with("Gandalf:") and frames.note_of(M_GANDALF) == "fled east",
		"a whole fight: Save is offered, the call is shown, the flight is told (%s / %s / %s)" % [bar.save.text, calls.banner_text(), frames.note_of(M_GANDALF)])
	check(sent.is_empty(), "and nothing at all was sent without a press: %s" % [sent])
