# tier: fast
extends "res://tests/test_support.gd"

# The group in hard sync with GMCP (TODO 12.6), synthetic: the rig of friends_fight_smoke (a HUD alone under the
# root, the room's crowd on a floor of one cell, the fight and the group wired as SessionController wires them, GMCP
# fed by hand, a clock the test steps, a send that records). No map, no link.
#
#   - drift: a member who left without a Remove, "fled east" for one who is back, a follower "lost" who is back, a
#     picked follower who is gone, a danger mark and stale hit points, a rescue waited for on one who is gone;
#   - one Group.Set: GroupState, FollowersState.list(), the frames and lines with their notes, the pick, the danger
#     marks on frames and figures, the party's figures and whom Rescue names all match the snapshot exactly, with
#     member_left for everyone gone;
#   - the same snapshot again changes nothing and emits nothing;
#   - Add, Update and Remove on top of it; a snapshot in another order; an empty one; clear();
#   - the overlays' rule: a line's note stands for SETTLE_SECONDS against a group that still has the member here, is
#     confirmed by a group that has them elsewhere, and is dropped when the group has them back.
#
#   ./run.sh --headless --script tests/group_sync_smoke.gd

var failed: bool = false
var failures: int = 0
var sent: Array[String] = []
var clock_now: float = 100.0
## Every signal of the group, the followers and the frames' pick, as it came.
var heard: Array[String] = []

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var occupants: RoomOccupants
var bar: TargetBar
var frames: GroupFrames

const VIEWER := Vector3(0.0, 0.0, 3.0)
const FACING := Vector3(0.0, 0.0, -1.0)
const FLOOR := Rect2(-8.0, -8.0, 16.0, 16.0)

## Room.Chars ids.
const GANDALF: int = 21
const SAM: int = 22
const PIPPIN: int = 23
const EAGLE: int = 41
const WOLF: int = 44
const ORC: int = 51
const ORC2: int = 52
## The group's ids.
const YOU: int = 1
const M_GANDALF: int = 2
const M_SAM: int = 3
const M_PIPPIN: int = 4
const M_MERRY: int = 5
const M_EAGLE: int = 30
const M_WOLF: int = 31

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
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()

func leaves(who: String, direction: String) -> void:
	RoomOccupantsHints.movement_seen(occupants, {"tag": "move_out", "category": "movement", "text": "%s leaves %s." % [who, direction],
		"direction": direction, "children": [{"tag": "character", "category": "entity", "text": who}]})

func flees(who: String, direction: String) -> void:
	say("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": who})
	leaves(who, direction)

static func you(extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": YOU, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"}
	member.merge(extra, true)
	return member

static func ally(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "ally", "mapid": 100, "hp-string": "fine"}
	member.merge(extra, true)
	return member

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

func ids() -> Array[int]:
	var all: Array[int] = []
	all.assign(group.members.keys())
	return all

func follower_ids() -> Array[int]:
	var all: Array[int] = []
	for entry: Dictionary in group.following.list():
		all.append(int(entry["id"]))
	return all

func line_ids() -> Array[int]:
	var all: Array[int] = []
	all.assign(frames.follower_items.keys())
	return all

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [])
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
	bar = hud.target
	frames = hud.group
	frames.watch(group)
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return true))
	occupants.party = frames.party_figures
	# As SessionController wires the room's crowd to the group.
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: RoomOccupantsParty.party_changed(occupants))
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: RoomOccupantsParty.party_changed(occupants))
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: RoomOccupantsParty.party_changed(occupants))
	group.group_reset.connect(RoomOccupantsParty.party_changed.bind(occupants))
	group.following.changed.connect(RoomOccupantsParty.party_changed.bind(occupants))
	occupants.doors = {"north": Vector3(0, 0, -7.4), "south": Vector3(0, 0, 7.4), "east": Vector3(7.4, 0, 0), "west": Vector3(-7.4, 0, 0)}
	# What the test hears.
	group.member_joined.connect(func(id: int, _member: Dictionary) -> void: heard.append("joined %d" % id))
	group.member_left.connect(func(id: int, _member: Dictionary) -> void: heard.append("left %d" % id))
	group.member_updated.connect(func(id: int, _member: Dictionary, changed: PackedStringArray) -> void: heard.append("updated %d %s" % [id, ",".join(changed)]))
	group.group_reset.connect(func() -> void: heard.append("reset"))
	group.event.connect(func(text: String, _kind: String) -> void: heard.append("event " + text))
	group.departure_changed.connect(func(id: int) -> void: heard.append("departure %d" % id))
	group.following.changed.connect(func() -> void: heard.append("followers"))
	frames.follower_picked.connect(func(id: int) -> void: heard.append("picked %d" % id))
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90})
	say("Group.Set", [you(), ally(M_GANDALF, "Gandalf", {"leader": true}), ally(M_SAM, "Sam"), ally(M_PIPPIN, "Pippin"),
		npc(M_EAGLE, "a mother eagle", {"label": "one"}), npc(M_WOLF, "a black wolf")])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": PIPPIN, "name": "*Pippin*", "type": "ally", "position": "standing"},
		{"id": EAGLE, "name": "a mother eagle", "type": "npc", "labels": ["one"], "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": ORC2, "name": "a snaga", "type": "npc", "position": "standing"},
	])
	occupants.set_viewer(VIEWER, FACING, true, FLOOR, [], FACING, false)
	await settle(6)

func run() -> void:
	root.size = Vector2i(1366, 768)
	await build()
	await drift_and_snapshot()
	await the_same_again()
	await partial_on_top()
	await reordered()
	await overlays()
	await disbanded()
	hud.queue_free()
	await settle(2)
	print("group sync smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

## The snapshot the drifted state is held against: Pippin and the eagle gone, Sam before Gandalf, Sam at "bad" and
## here, Gandalf well and no longer poisoned, the wolf here and labelled.
func snapshot() -> Array:
	return [you(), ally(M_SAM, "Sam", {"hp-string": "bad"}), ally(M_GANDALF, "Gandalf", {"leader": true}),
		npc(M_WOLF, "a black wolf", {"label": "two"})]

func drift_and_snapshot() -> void:
	check(group.snapshots == 1 and ids() == [YOU, M_GANDALF, M_SAM, M_PIPPIN, M_EAGLE, M_WOLF], "the first snapshot is the group: %s" % [ids()])
	# -- The drift. Stale hit points and a field no later message took back.
	say("Group.Update", {"id": M_GANDALF, "hp": 10, "maxhp": 100, "hp-string": "awful", "poison": true})
	say("Room.Chars.Update", {"id": ORC2, "fighting": SAM})
	# Pippin is dying and fought: Rescue names him, and is pressed.
	say("Group.Update", {"id": M_PIPPIN, "hp-string": "dying"})
	say("Room.Chars.Update", {"id": ORC, "fighting": PIPPIN})
	check(int(bar.save_candidate().get("id", 0)) == M_PIPPIN, "before: Rescue names Pippin, the worst off")
	sent.clear()
	bar.save.pressed.emit()
	check(sent == ["rescue pippin"] and bar.waiting("rescue"), "a rescue of Pippin is sent and waited for: %s" % [sent])
	# Sam "fled east" by a line; the group never said he moved, and his figure never left.
	flees("Sam", "east")
	check(frames.note_of(M_SAM) == "fled east" and group.departures[M_SAM]["origin"] == GroupState.ORIGIN_LINE
		and not bool(group.departures[M_SAM]["confirmed"]), "before: Sam's frame says \"fled east\", a line's word the group has not borne out")
	# The wolf is in another room, and lost after a moment; the eagle is the one orders go to.
	say("Group.Update", {"id": M_WOLF, "mapid": 200})
	frames.set_picked(M_EAGLE)
	clock_now += 2.0
	frames.refresh()
	CombatGroup.mark_group(director)
	await settle(3)
	check(group.following.state_of(M_WOLF) == FollowersState.LOST and frames.follower_items[M_WOLF].status == FollowersState.LOST,
		"before: the wolf is lost, and its line says so: %s" % frames.follower_items[M_WOLF].status)
	check(frames.picked == M_EAGLE and int(frames.party_figures()["picked"]) == EAGLE, "before: the eagle is picked, its figure too")
	check(int(frames.item_of(M_GANDALF).get("peril")) == 2 and occupants.views[GANDALF].peril and occupants.views[PIPPIN].peril,
		"before: Gandalf and Pippin carry the danger mark on frame and figure")
	check(frames.note_of(M_SAM) == "fled east", "before: two seconds on Sam's note still stands")
	# -- The snapshot.
	heard.clear()
	say("Group.Set", snapshot())
	CombatGroup.mark_group(director)
	await settle(3)
	var wanted: Array = snapshot()
	var same: bool = group.members.size() == wanted.size()
	for index: int in range(mini(wanted.size(), ids().size())):
		same = same and ids()[index] == int(wanted[index]["id"]) and group.members[ids()[index]] == wanted[index]
	check(same and group.snapshots == 2, "GroupState is the snapshot, member for member and in its order: %s" % [ids()])
	check(not group.members[M_GANDALF].has("poison") and not group.members[M_GANDALF].has("hp") and GroupState.pool_word(group.members[M_GANDALF], "hp") == "fine",
		"fields the snapshot does not carry are absent, not kept: %s" % [group.members[M_GANDALF]])
	check(heard.has("left %d" % M_PIPPIN) and heard.has("left %d" % M_EAGLE) and heard.count("reset") == 1 and not heard.has("joined %d" % M_SAM),
		"member_left is said for each one gone, and one reset for the list: %s" % [heard])
	var gandalf_said: PackedStringArray = []
	for line: String in heard:
		if line.begins_with("updated %d " % M_GANDALF):
			gandalf_said = line.get_slice(" ", 2).split(",")
	check("poison" in gandalf_said and "hp-string" in gandalf_said and "hp" in gandalf_said, "member_updated names what changed, a field gone included: %s" % [gandalf_said])
	check(heard.any(func(line: String) -> bool: return line.begins_with("event The group: Tester (you), Sam, Gandalf")),
		"the Group tab lists the group anew: %s" % [heard.filter(func(line: String) -> bool: return line.begins_with("event"))])
	# The followers.
	var list: Array[Dictionary] = group.following.list()
	check(follower_ids() == [M_WOLF] and list[0]["state"] == FollowersState.FOLLOWING and bool(list[0]["here"]) and list[0]["label"] == "two",
		"FollowersState lists the wolf alone, following, here, labelled two: %s" % [list])
	check(line_ids() == [M_WOLF] and frames.follower_items[M_WOLF].status != FollowersState.LOST and not frames.follower_items[M_WOLF].away,
		"the followers' block has its one line, no longer lost: \"%s\"" % frames.follower_items[M_WOLF].status)
	check(frames.picked == 0 and heard.has("picked 0") and int(frames.party_figures()["picked"]) == -1, "the picked follower who is gone is picked no more")
	# The frames.
	check(frames.shown == [M_SAM, M_GANDALF] and frames.item_of(M_PIPPIN) == null and frames.items.size() == 2,
		"the frames are the snapshot's players in its order: %s" % [frames.shown])
	check(frames.note_of(M_SAM).is_empty() and group.departures.is_empty() and frames.notes.is_empty(),
		"Sam, in the player's room by the snapshot, has lost \"fled east\"")
	check(int(frames.item_of(M_SAM).get("peril")) == 1 and int(frames.item_of(M_GANDALF).get("peril")) == 0 and frames.follower_items[M_WOLF].peril == 0,
		"the danger edge is on Sam's frame alone")
	check(occupants.views[SAM].peril and not occupants.views[GANDALF].peril and not occupants.views[PIPPIN].peril and not occupants.views[EAGLE].peril,
		"and the danger ring on Sam's figure alone")
	var party: Dictionary = frames.party_figures()
	var players: Array = party["players"]
	var creatures: Array = party["followers"]
	players.sort()
	check(players == [GANDALF, SAM] and creatures == [WOLF], "the party's figures are Gandalf, Sam and the wolf: %s %s" % [players, creatures])
	check(group.whose_figure(chars, PIPPIN) == 0 and group.whose_figure(chars, EAGLE) == 0 and group.blow_side(chars, ORC, PIPPIN).is_empty(),
		"Pippin's and the eagle's figures are nobody's of the group: a blow on Pippin is a stranger's")
	# Rescue.
	check(int(group.most_endangered(chars).get("id", 0)) == M_SAM and int(bar.save_candidate().get("id", 0)) == M_SAM,
		"Rescue names Sam, the one the snapshot has in danger and fought: %s" % [bar.save_candidate()])
	check(group.member_of(M_PIPPIN).is_empty() and group.leader_id() == M_GANDALF, "Pippin is nobody to the group; Gandalf leads")
	# The wait on Pippin's rescue is TargetBar's: member_left(4) above is what releases it there (docs/current/session-and-protocol.md, "One source: the group in hard sync").
	check(not bar.waiting("rescue"), "the rescue wait is released when the snapshot drops the member rescued")
	bar.pending.clear()

func the_same_again() -> void:
	var before: Dictionary = group.members
	heard.clear()
	say("Group.Set", snapshot())
	await settle(3)
	check(heard.is_empty() and is_same(group.members, before) and group.snapshots == 3,
		"the same snapshot again changes nothing and emits nothing: %s" % [heard])
	check(frames.shown == [M_SAM, M_GANDALF] and line_ids() == [M_WOLF] and frames.picked == 0, "and the frames stand as they stood")

func partial_on_top() -> void:
	heard.clear()
	say("Group.Update", {"id": M_SAM, "hp-string": "hurt"})
	CombatGroup.mark_group(director)
	check(group.members[M_SAM]["hp-string"] == "hurt" and group.members[M_SAM]["name"] == "Sam" and int(frames.item_of(M_SAM).get("peril")) == 0
		and not occupants.views[SAM].peril and bar.save_candidate().is_empty(),
		"an Update on top changes its fields and keeps the rest: Sam is out of danger, Rescue names nobody")
	say("Group.Add", ally(M_MERRY, "Merry"))
	check(ids() == [YOU, M_SAM, M_GANDALF, M_WOLF, M_MERRY] and frames.shown == [M_SAM, M_GANDALF, M_MERRY] and heard.has("joined %d" % M_MERRY),
		"an Add on top joins at the end: %s" % [ids()])
	frames.set_picked(M_WOLF)
	say("Group.Remove", M_WOLF)
	await settle(2)
	check(ids() == [YOU, M_SAM, M_GANDALF, M_MERRY] and follower_ids().is_empty() and line_ids().is_empty() and frames.picked == 0
		and heard.has("left %d" % M_WOLF), "a Remove on top takes the wolf, its line and the pick: %s" % [ids()])
	check(not heard.has("reset"), "and none of the three is a reset: %s" % [heard])

func reordered() -> void:
	heard.clear()
	say("Group.Set", [you(), ally(M_MERRY, "Merry"), ally(M_GANDALF, "Gandalf", {"leader": true}), ally(M_SAM, "Sam", {"hp-string": "hurt"})])
	await settle(2)
	check(ids() == [YOU, M_MERRY, M_GANDALF, M_SAM] and frames.shown == [M_MERRY, M_GANDALF, M_SAM], "a snapshot in another order: the group and the frames follow it: %s" % [frames.shown])
	# The followers' list is read again at a reset (FollowersState.changed), as before.
	check(heard.filter(func(line: String) -> bool: return line != "followers") == ["reset"], "which is one reset, nobody joining, leaving or changing: %s" % [heard])

func overlays() -> void:
	# A fresh line against a snapshot that still has the member here: the line comes first, so it stands.
	flees("Gandalf", "west")
	check(frames.note_of(M_GANDALF) == "fled west", "Gandalf flees west by a line")
	say("Group.Set", [you(), ally(M_MERRY, "Merry"), ally(M_GANDALF, "Gandalf", {"leader": true, "hp-string": "hurt"}), ally(M_SAM, "Sam", {"hp-string": "hurt"})])
	await settle(2)
	check(frames.note_of(M_GANDALF) == "fled west" and not bool(group.departures[M_GANDALF]["confirmed"]),
		"a snapshot a moment later that still has him here does not take the note: his new room comes after the line")
	# The group bears it out.
	say("Group.Set", [you(), ally(M_MERRY, "Merry"), ally(M_GANDALF, "Gandalf", {"leader": true, "hp-string": "hurt", "mapid": 99}), ally(M_SAM, "Sam", {"hp-string": "hurt"})])
	await settle(2)
	check(frames.note_of(M_GANDALF) == "fled west" and bool(group.departures[M_GANDALF]["confirmed"]) and frames.item_of(M_GANDALF).modulate.a < 1.0,
		"a snapshot that has him in another room confirms it, and dims his frame")
	# And has him back.
	say("Group.Set", [you(), ally(M_MERRY, "Merry"), ally(M_GANDALF, "Gandalf", {"leader": true, "hp-string": "hurt"}), ally(M_SAM, "Sam", {"hp-string": "hurt"})])
	await settle(2)
	check(frames.note_of(M_GANDALF).is_empty() and group.departures.is_empty() and frames.item_of(M_GANDALF).modulate.a == 1.0,
		"a snapshot that has him back in the player's room takes the note at once")
	# A note of one who is gone from the group goes with them.
	flees("Sam", "east")
	check(frames.note_of(M_SAM) == "fled east", "Sam flees east by a line")
	say("Group.Set", [you(), ally(M_MERRY, "Merry"), ally(M_GANDALF, "Gandalf", {"leader": true, "hp-string": "hurt"})])
	await settle(2)
	check(group.departures.is_empty() and frames.notes.is_empty() and group.departure_words(M_SAM).is_empty(), "a note of one the snapshot no longer has is dropped with them")
	CombatGroup.clear_ways(director)

func disbanded() -> void:
	say("Group.Set", [you(), ally(M_MERRY, "Merry", {"hp-string": "awful"}), ally(M_GANDALF, "Gandalf", {"leader": true}), npc(M_EAGLE, "a mother eagle", {"label": "one", "hp-string": "bad"})])
	say("Room.Chars.Update", {"id": ORC, "fighting": GANDALF})
	frames.set_picked(M_EAGLE)
	flees("Gandalf", "north")
	CombatGroup.mark_group(director)
	await settle(2)
	check(frames.picked == M_EAGLE and occupants.views[EAGLE].peril and not frames.note_of(M_GANDALF).is_empty(), "a group again, with a pick, a mark and a note")
	heard.clear()
	say("Group.Set", [])
	CombatGroup.mark_group(director)
	await settle(3)
	check(group.members.is_empty() and follower_ids().is_empty() and group.departures.is_empty() and group.leader_id() == 0,
		"an empty snapshot: nobody, no followers, no notes, no leader")
	check(heard.has("left %d" % YOU) and heard.has("left %d" % M_MERRY) and heard.has("left %d" % M_GANDALF) and heard.has("left %d" % M_EAGLE)
		and heard.count("reset") == 1 and heard.has("event No group."), "everyone is said to have left, once: %s" % [heard])
	check(frames.shown.is_empty() and frames.items.is_empty() and line_ids().is_empty() and frames.notes.is_empty() and frames.picked == 0
		and not frames.followers_block.visible, "the frames, the lines, the notes and the pick are gone")
	var marked: bool = false
	for id: int in occupants.views:
		marked = marked or occupants.views[id].peril
	var party: Dictionary = frames.party_figures()
	check(not marked and (party["players"] as Array).is_empty() and (party["followers"] as Array).is_empty() and bar.save_candidate().is_empty()
		and group.endangered(chars).is_empty() and group.own_figures(chars).is_empty(), "no figure is marked or the group's, and Rescue names nobody")
	# The link going is the same, and forgets the count of snapshots.
	say("Group.Set", [you(), ally(M_GANDALF, "Gandalf")])
	heard.clear()
	group.clear()
	await settle(2)
	check(group.members.is_empty() and group.snapshots == 0 and heard.has("left %d" % M_GANDALF) and heard.count("reset") == 1 and frames.shown.is_empty(),
		"clear() says who left and resets once: %s" % [heard])
