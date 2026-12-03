# tier: fast
extends "res://tests/test_support.gd"

# The avatar's state as the first item of each status row (FEAT.477; facts.json `avatar.state`, owner AvatarState),
# synthetic: a bare Hud in the tree, CharVitals and GroupState fed GMCP by hand, a clock the test moves. Rules, not
# pixels: MUME's position words give the seven states (standing, fighting, riding, resting, sleeping, incap, dead); a
# fight with no "fighting" word still reads fighting; a mount (Char.Vitals `ride`, a member's Room.Chars mount link)
# reads riding, below a fight; the player's frame and two members' frames hold the state their row draws
# first, fighting in the palette's danger token; a death is held DEAD_HOLD_SECONDS whatever MUME says meanwhile, then
# gives way to MUME's word.
#
#   ./run.sh --headless --script tests/avatar_state_smoke.gd

var failed: bool = false
var clock := SessionClock.frozen_at(1000.0)

func _initialize() -> void:
	call_deferred("run")

func member(id: int, named: String, position: String) -> Dictionary:
	return {"id": id, "name": named, "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "position": position}

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var vitals := CharVitals.new()
	root.add_child(vitals)
	var group := GroupState.new()
	root.add_child(group)
	var chars := RoomChars.new()
	root.add_child(chars)
	var avatar := AvatarState.new()
	avatar.clock = clock
	root.add_child(avatar)
	await settle()
	hud.layout(Vector2(1920, 1080))
	hud.group.watch(group)
	avatar.watch(vitals, group, chars)
	hud.bind_avatar(avatar)
	var frame: UnitFrame = hud.frame

	# The mapping: every word MUME and MMapper use, and the fight.
	var words: Dictionary = {"standing": "standing", "riding": "riding", "fighting": "fighting", "sitting": "resting",
		"resting": "resting", "sleeping": "sleeping", "stunned": "incap", "incapacitated": "incap", "dying": "incap",
		"dead": "dead", "": "", "Fighting": "fighting"}
	for word: String in words:
		check_eq(AvatarState.of_word(word, false), words[word], "MUME's %s" % word)
	check_eq(AvatarState.of_word("standing", true), "fighting", "standing with an opponent is fighting")
	check_eq(AvatarState.of_word("sleeping", true), "fighting", "attacked asleep reads as fighting")
	check_eq(AvatarState.of_word("incapacitated", true), "incap", "helpless beats the fight")
	check_eq(AvatarState.of_word("standing", false, true), "riding", "on a mount: riding")
	check_eq(AvatarState.of_word("standing", true, true), "fighting", "mounted fighting is fighting")
	check_eq(AvatarState.of_word("dead", false, true), "dead", "dead beats the mount")
	check_eq(UnitFrame.state_token("riding"), UnitFrame.state_token("standing"), "riding is calm, like standing")
	for state: String in AvatarState.STATES:
		check(UnitFrame.STATE_TOKENS.has(state), "a colour for %s" % state)
	check_eq(UnitFrame.state_token("fighting"), &"danger", "fighting is the palette's danger red")
	check(UnitFrame.state_token("standing") != &"danger" and UnitFrame.state_token("resting") != &"danger"
		and UnitFrame.state_token("sleeping") != &"danger", "the calm states are not red")
	check(UnitFrame.state_token("incap") in [&"warning", &"off"] and UnitFrame.state_token("dead") in [&"warning", &"off"],
		"incap and dead warned or dim")

	# The player.
	check_eq(frame.state, "", "nothing said, nothing shown")
	vitals.receive("Char.Vitals", {"position": "standing", "hp": 100, "maxhp": 100})
	check_eq(frame.state, "standing", "the player's row starts with standing")
	check(frame.effects != null and frame.effects.position.x > frame.effects_rect().position.x,
		"the effects follow the state word in the player's row: %s" % frame.effects.position)
	vitals.receive("Char.Vitals", {"opponent": "a troll"})
	check_eq(frame.state, "fighting", "an opponent and no fighting word: fighting")
	vitals.receive("Char.Vitals", {"position": "fighting"})
	check_eq(frame.state, "fighting", "MUME's fighting")
	vitals.receive("Char.Vitals", {"position": "standing", "opponent": null, "ride": true})
	check_eq(frame.state, "riding", "Char.Vitals ride: riding")
	vitals.receive("Char.Vitals", {"opponent": "a troll"})
	check_eq(frame.state, "fighting", "mounted and fighting: fighting")
	vitals.receive("Char.Vitals", {"position": "resting", "opponent": null, "ride": false})
	check_eq(frame.state, "resting", "resting")

	# Two members.
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "mapid": 100},
		member(10, "Frodo", "sleeping"), member(11, "Sam", "fighting")])
	var frodo: Control = hud.group.item_of(10)
	var sam: Control = hud.group.item_of(11)
	check_eq(str(frodo.get("state")), "sleeping", "a member's frame holds its state")
	check_eq(str(sam.get("state")), "fighting", "the other's")
	check_eq(UnitFrame.state_token(str(sam.get("state"))), &"danger", "drawn in danger red")
	# A member riding in the player's room: Room.Chars' mount link (RoomChars.mount_of()), which Group.* does not carry.
	chars.apply_add({"id": 50, "name": "Sam", "type": "neutral", "position": "riding", "riding": 51})
	chars.apply_add({"id": 51, "name": "a pony", "type": "npc", "position": "standing"})
	group.receive("Group.Update", {"id": 11, "position": "standing"})
	check_eq(str(hud.group.item_of(11).get("state")), "riding", "a member on a mount in the room: riding")
	chars.apply_update({"id": 50, "riding": null, "position": "standing"})
	hud.group.refresh()
	check_eq(str(hud.group.item_of(11).get("state")), "standing", "off the mount: MUME's word")
	group.receive("Group.Update", {"id": 10, "position": "incapacitated"})
	check_eq(str(hud.group.item_of(10).get("state")), "incap", "incapacitated is incap")

	# Death: held, then MUME's word.
	group.receive("Group.Update", {"id": 11, "position": "dead"})
	check_eq(str(hud.group.item_of(11).get("state")), "dead", "a member's death")
	vitals.receive("Char.Vitals", {"position": "dead"})
	check_eq(frame.state, "dead", "the player's death")
	clock.advance(10.0)
	group.receive("Group.Update", {"id": 11, "position": "standing"})
	vitals.receive("Char.Vitals", {"position": "standing"})
	check_eq(str(hud.group.item_of(11).get("state")), "dead", "a member stays dead while held, whatever MUME says")
	check_eq(frame.state, "dead", "the player stays dead while held")
	clock.advance(AvatarState.DEAD_HOLD_SECONDS - 11.0)
	avatar.expire()
	check_eq(frame.state, "dead", "still dead just short of the hold")
	clock.advance(2.0)
	avatar.expire()
	check_eq(frame.state, "standing", "after the hold, MUME's word again")
	check_eq(str(hud.group.item_of(11).get("state")), "standing", "the member's too")
	# The death line alone, with no word.
	avatar.receive("MMapper.Combat.Event", {"kind": "death", "actor": "Frodo"})
	check_eq(str(hud.group.item_of(10).get("state")), "dead", "a death line naming a member")
	avatar.receive("MMapper.Combat.Event", {"kind": "death", "actor": "you"})
	check_eq(frame.state, "dead", "the player's death line")
	clock.advance(AvatarState.DEAD_HOLD_SECONDS + 1.0)
	avatar.expire()
	check_eq(frame.state, "standing", "and released")
	check_eq(str(hud.group.item_of(10).get("state")), "incap", "the member back to MUME's word")

	await settle()
	if failed:
		end_test(1)
		return
	print("PASS: the avatar's state leads each status row: seven states from MUME's words, the fight and the mount, fighting red, dead held then released")
	end_test(0)
