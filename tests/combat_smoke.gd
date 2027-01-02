# tier: fast
extends "res://tests/test_support.gd"

# Checks the fight: MMapper's combat events decoded, the words floated beside a blow, targets
# counted the way MUME counts them, look-alikes laid out left to right and in place after a Set,
# the dead left where they fell and out of the count with nobody stood on them -- nor anyone in the
# next room kept off the place over one left behind -- the fallen walked to their place once up, a
# Meshy body given the animation library's clips, reactions queued rather than stacked, the
# engaged state, poses from Char.Vitals and Room.Chars over the text's -- a wrongly bashed
# look-alike included -- the player's own words in sight from their eyes, just above where they
# look, and the camera handed back to the character after a fight.
#
# What checks wall-clock time closely -- the camera's shake, jolt and delay, the swing's shape and its hit-stop, the
# recoil -- is in tests/combat_timing_smoke.gd, which runs alone (tests/tiers.txt `serial`); this one runs beside the
# other tests.

const SideBySide = preload("res://tests/side_by_side.gd")
const CrosshairMark = preload("res://src/runtime/hud/crosshair.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Every failure is reported (until 2026-10-08 the first one ended the test, and what else was wrong stayed unseen).
## Checks of a clip a figure plays no longer pass where its body lacks the clip (`or not X.has_action(...)`): the
## body is checked for the clip first, at each place.
func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)

## Waits until a frame has been processed through, not merely begun.
func settle_scene() -> void:
	await process_frame
	await process_frame

func run() -> void:
	feed_checks()
	feed_reason_checks()
	fix16_step2_feed_checks()
	fix16_step3_feed_checks()
	fix16_rest_feed_checks()
	word_checks()
	target_checks()
	weight_word_checks()
	await SideBySide.play(self, [short_checks, beast_bash_checks, bash_checks, own_blow_checks, exchange_checks, fix16_checks, fix16_step2_checks,
		fix16_step3_checks, fix16_rest_checks] as Array[Callable])
	await director_checks()
	await ring_view_checks()
	await camera_checks()
	print("combat smoke OK")
	end_test(0)

func short_checks() -> void:
	await layout_checks()
	await crowd_checks()
	await body_checks()
	await state_checks()
	await cast_checks()
	await ring_checks()
	await flee_checks()
	await death_checks()
	await unarmed_checks()
	await dead_figure_checks()
	await bash_line_checks()

func feed_checks() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var blows: Array = []
	var flights: Array = []
	feed.blow.connect(func(event: Dictionary) -> void: blows.append(event))
	feed.flee.connect(func(event: Dictionary) -> void: flights.append(event))
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","actor":"you",' +
		'"target":"the one-eyed orc","verb":"pound","part":"left arm","severity":"extremely hard",' +
		'"effect":"shatter"}')
	link.receive('MMapper.Combat.Event {"kind":"flee","phase":"failed","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"somethingnew"}')
	check(blows.size() == 1 and str(blows[0]["target"]) == "the one-eyed orc", "a blow is decoded")
	check(flights.size() == 1 and str(flights[0]["phase"]) == "failed", "a failed flee is decoded")
	check(CombatFeed.is_you("You") and not CombatFeed.is_you("a youth"), "'you' is the player")
	check(feed.unrouted == 1, "an unknown kind is counted")
	# FIX.16: every match counts its fall-through. An unknown blow outcome or phase and an unknown
	# refusal reason are counted and still sent; an unknown flight, cast or own phase, or condition,
	# is counted and not sent.
	var selves: Array = []
	var casts: Array = []
	var conditions: Array = []
	var refusals: Array = []
	feed.self_changed.connect(func(event: Dictionary) -> void: selves.append(event))
	feed.cast.connect(func(event: Dictionary) -> void: casts.append(event))
	feed.condition.connect(func(event: Dictionary) -> void: conditions.append(event))
	feed.move_refused.connect(func(reason: String, _o: String, _e: Dictionary) -> void: refusals.append(reason))
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"somethingnew","actor":"you","target":"x"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","phase":"somethingnew","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"flee","phase":"somethingnew","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"cast","phase":"somethingnew","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"self","phase":"somethingnew"}')
	link.receive('MMapper.Combat.Event {"kind":"condition","detail":"somethingnew","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","detail":"somethingnew","actor":"you"}')
	check(feed.unrouted == 8, "each unknown variant is counted: %d" % feed.unrouted)
	check(blows.size() == 3 and refusals == ["somethingnew"], "blows and refusals still go on")
	check(flights.size() == 1 and casts.is_empty() and selves.is_empty() and conditions.is_empty(),
		"the unknown phases do not")
	link.receive('MMapper.Combat.Event {"kind":"self","phase":"stood"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","detail":"door-closed","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"miss","phase":"attempt","actor":"you"}')
	check(feed.unrouted == 8 and selves.size() == 1, "known ones are not counted")
	feed.free()
	link.free()

# -- MMapper's reasons, phases and the player's own cast and death (feed level only) --------
# Added with MMapper's refused reasons, bash variants, own-cast completion, own death and own
# conditions. Only CombatFeed's routing is checked here, with the frames MMapper's
# TestCombatLines and TestFrontend produce; what the director draws for them is not.

func feed_reason_checks() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var got: Dictionary = {}
	var note := func(key: String, value: Variant) -> void:
		if not got.has(key):
			got[key] = []
		got[key].append(value)
	feed.refused.connect(func(e: Dictionary) -> void: note.call("refused", e))
	feed.bash.connect(func(e: Dictionary) -> void: note.call("bash", e))
	feed.cast.connect(func(e: Dictionary) -> void: note.call("cast", e))
	feed.death.connect(func(e: Dictionary) -> void: note.call("death", e))
	feed.condition.connect(func(e: Dictionary) -> void: note.call("condition", e))
	feed.move_refused.connect(func(reason: String, obstacle: String, _e: Dictionary) -> void:
		note.call("move_refused", [reason, obstacle]))
	feed.bash_dodged.connect(func(attacker: String, target: String, _e: Dictionary) -> void:
		note.call("bash_dodged", [attacker, target]))
	feed.bash_recovered.connect(func(who: String, _e: Dictionary) -> void:
		note.call("bash_recovered", who))
	feed.own_cast.connect(func(phase: String, spell: String, _e: Dictionary) -> void:
		note.call("own_cast", [phase, spell]))
	feed.cast_refused.connect(func(reason: String, _e: Dictionary) -> void:
		note.call("cast_refused", reason))
	feed.you_died.connect(func(_e: Dictionary) -> void: note.call("you_died", true))
	feed.condition_changed.connect(func(who: String, state: String, _e: Dictionary) -> void:
		note.call("condition_changed", [who, state]))

	# A closed door is refused with its reason and door, and is not the engaged refusal.
	link.receive('MMapper.Combat.Event {"actor":"you","detail":"door-closed","kind":"refused",' +
		'"target":"door","text":"The door seems to be closed."}')
	check(got.get("move_refused", []) == [["door-closed", "door"]], "a closed door reaches move_refused")
	check(not got.has("refused"), "a closed door is not the engaged refusal")
	link.receive('MMapper.Combat.Event {"actor":"you","detail":"fighting","kind":"refused",' +
		'"text":"No way! You are fighting for your life!"}')
	link.receive('MMapper.Combat.Event {"actor":"you","kind":"refused",' +
		'"text":"No way! You are fighting for your life!"}')
	check(got.get("refused", []).size() == 2, "the engaged refusal, with or without a reason, stays on refused")
	check(got["move_refused"].size() == 3 and got["move_refused"][1] == ["fighting", ""],
		"every refusal reaches move_refused")
	check(CombatFeed.refusal_words("sitting") == "Get up first" and CombatFeed.refusal_words("x").is_empty(),
		"refusal words by reason")

	link.receive('MMapper.Combat.Event {"actor":"an ugly forest troll","kind":"bash","phase":"dodged",' +
		'"target":"you","text":"You dodge a bash from an ugly forest troll who loses his balance."}')
	link.receive('MMapper.Combat.Event {"kind":"bash","phase":"recovered","target":"you",' +
		'"text":"Your head stops stinging."}')
	link.receive('MMapper.Combat.Event {"actor":"The cave-worm","kind":"bash","target":"Beat",' +
		'"text":"The cave-worm whips its tail around, sending Beat sprawling!"}')
	link.receive('MMapper.Combat.Event {"kind":"bash","phase":"somethingnew"}')
	check(got.get("bash_dodged", []) == [["an ugly forest troll", "you"]], "a dodged bash is decoded")
	check(got.get("bash_recovered", []) == ["you"], "getting over a bash is decoded")
	check(got.get("bash", []).size() == 1 and str(got["bash"][0]["target"]) == "Beat",
		"only a bash that landed reaches bash")
	check(feed.unrouted == 1, "an unknown bash phase is counted, not routed")

	# The player's own cast: started with the spell named, done without text, refused apart.
	link.receive('MMapper.Combat.Event {"actor":"you","detail":"burning hands","kind":"cast",' +
		'"phase":"started","quality":"quickly","text":"You start casting burning hands [quickly]."}')
	link.receive('MMapper.Combat.Event {"actor":"you","kind":"cast","phase":"done","text":""}')
	link.receive('MMapper.Combat.Event {"actor":"Pampa","detail":"cure light","kind":"cast",' +
		'"phase":"done","text":"Pampa (P) utters the words \'cure light\'"}')
	link.receive('MMapper.Combat.Event {"actor":"you","detail":"resting","kind":"cast",' +
		'"phase":"refused","text":"You can\'t concentrate enough while resting."}')
	check(got.get("own_cast", []) == [["started", "burning hands"], ["done", ""]],
		"the player's own cast start and completion are decoded")
	check(got.get("cast", []).size() == 3, "the director's cast signal still gets starts and completions")
	check(got.get("cast_refused", []) == ["resting"], "a refused cast is decoded apart from cast")

	# The player's own death and condition.
	link.receive('MMapper.Combat.Event {"actor":"you","kind":"death","text":"You are dead! Sorry..."}')
	link.receive('MMapper.Combat.Event {"actor":"A renegade uruk","kind":"death",' +
		'"text":"A renegade uruk is dead! R.I.P."}')
	link.receive('MMapper.Combat.Event {"actor":"you","detail":"incapacitated","kind":"condition",' +
		'"text":"You are incapacitated and will slowly die, if not aided."}')
	check(got.get("you_died", []).size() == 1 and got.get("death", []).size() == 2,
		"the player's death is decoded, and still reaches death")
	check(got.get("condition_changed", []) == [["you", "incapacitated"]] and got.get("condition", []).size() == 1,
		"the player's own condition is decoded")
	feed.free()
	link.free()

func word_checks() -> void:
	# The suggestion was "Extremely hard and shatters it!" beside the blow.
	check(CombatBlows.blow_words({"outcome": "hit", "severity": "extremely hard",
		"effect": "shatter"}) == "Extremely hard and shatters it!", "severity and effect")
	check(CombatBlows.blow_words({"outcome": "hit", "quality": "barely", "effect": "tickle"})
		== "Barely and tickles it!", "a weak blow says how weak")
	check(CombatBlows.blow_words({"outcome": "hit", "verb": "slash"}) == "Slash",
		"a bare blow says what it was")
	check(CombatBlows.blow_words({"outcome": "parry"}) == "Parry", "a parry")
	check(CombatBlows.blow_words({"outcome": "dodge"}) == "Dodge", "a dodge")
	check(CombatBlows.blow_words({"outcome": "parry", "detail": "block"}) == "Block", "a block")
	check(CombatBlows.blow_words({"outcome": "parry", "detail": "intercept"}) == "Intercept",
		"a blow somebody stepped in to take")
	check(CombatBlows.blow_words({"outcome": "hit", "verb": "strike", "detail": "magic missile"})
		== "Magic missile", "a spell with nothing more to say names the spell")
	check(CombatBlows.third_person("scratch") == "scratches", "sibilants take -es")

func room_of(names: Array) -> RoomChars:
	var chars := RoomChars.new()
	var entries: Array = []
	for index: int in range(names.size()):
		entries.append({"id": index + 10, "name": names[index], "position": "standing"})
	chars.apply_set(entries)
	return chars

func target_checks() -> void:
	var chars: RoomChars = room_of(["a renegade uruk", "a hunting warg", "a dirty uruk",
		"a renegade uruk", "*Kazadoe*"])
	check(RoomChars.keyword({"name": "a renegade uruk"}) == "uruk", "the keyword is the noun")
	# MUME counts every uruk along the room's order, whatever adjective each carries.
	check(chars.target_for(10) == "1.uruk", "the first uruk")
	check(chars.target_for(12) == "2.uruk", "the second uruk, though a different kind")
	check(chars.target_for(13) == "3.uruk", "the third")
	check(chars.target_for(11) == "warg", "an only warg needs no number")
	check(chars.target_for(14) == "kazadoe", "a player by name")
	# Someone leaving renumbers everyone after them, as MUME does.
	chars.apply_remove(10)
	check(chars.target_for(12) == "1.uruk", "numbers close up when one leaves")
	chars.apply_add({"id": 20, "name": "a lithe uruk"})
	check(chars.target_for(20) == ("1.uruk" if RoomChars.ARRIVALS_FIRST else "3.uruk"),
		"an arrival takes its place at the chosen end")
	chars.free()

func layout_checks() -> void:
	var chars: RoomChars = room_of(["an orc", "a warg", "an orc", "an orc", "a warg"])
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	await process_frame
	# Facing north, the player's right is +X: left to right is increasing x.
	var orcs: Array[float] = []
	for id: int in [10, 12, 13]:
		orcs.append(occupants.stand_point(id, occupants.mob_of(id)).x)
	# Look-alikes together, in MUME's order, left to right. Three orcs fill the front row.
	check(orcs[0] < orcs[1] and orcs[1] < orcs[2], "1.orc, 2.orc, 3.orc run left to right")
	# The wargs are a group of their own, apart from the orcs, not the row behind them.
	var orc_middle: Vector3 = middle_of(occupants, [10, 12, 13])
	var warg_middle: Vector3 = middle_of(occupants, [11, 14])
	check(Vector2(orc_middle.x - warg_middle.x, orc_middle.z - warg_middle.z).length() > 2.5,
		"the wargs gather apart from the orcs: %s and %s" % [warg_middle, orc_middle])
	# The first orc leaves: nobody else moves, and the two left still run left to right, as their numbers do.
	var kept: Dictionary = {}
	for id: int in [11, 12, 13, 14]:
		kept[id] = occupants.stand_point(id, occupants.mob_of(id))
	chars.apply_remove(10)
	await process_frame
	for id: int in [11, 12, 13, 14]:
		check(occupants.stand_point(id, occupants.mob_of(id)).distance_to(kept[id]) < 0.01,
			"%d keeps its place when the first orc goes" % id)
	check(occupants.stand_point(12, occupants.mob_of(12)).x < occupants.stand_point(13, occupants.mob_of(13)).x,
		"and the new 1.orc is still left of the new 2.orc")
	occupants.queue_free()
	chars.free()

	# MUME counts every uruk, whatever its adjective, so they are one line: the dirty uruk between
	# the two renegades is 2.uruk, and stands second from the left.
	chars = room_of(["a renegade uruk", "a dirty uruk", "a renegade uruk"])
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	await process_frame
	var across: Array[float] = []
	for id: int in [10, 11, 12]:
		across.append(occupants.stand_point(id, occupants.mob_of(id)).x)
	check(across[0] < across[1] and across[1] < across[2], "the uruks run left to right in MUME's order")
	check(chars.target_for(11) == "2.uruk" and chars.target_for(12) == "3.uruk",
		"so the second from the left is 2.uruk and the third 3.uruk")
	occupants.queue_free()
	chars.free()

	# A Set is the room as it already was: everyone stands in their final place at once, not where
	# they were put while the room was still being filled in, when the dirty uruk had yet to come
	# between the renegade and the warg.
	chars = RoomChars.new()
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	chars.apply_set([{"id": 10, "name": "a renegade uruk", "position": "standing"},
		{"id": 11, "name": "a hunting warg", "position": "standing"},
		{"id": 12, "name": "a dirty uruk", "position": "standing"}])
	for id: int in [10, 11, 12]:
		var off: float = occupants.views[id].position.distance_to(occupants.stand_point(id, occupants.mob_of(id)))
		check(off < 0.01, "after a Set, %d stands in its place: %.2f away" % [id, off])
	check(occupants.views[10].position.x < occupants.views[12].position.x,
		"the uruks side by side in MUME's order")
	check(occupants.views[11].position.distance_to(occupants.views[10].position) > 1.0
		and occupants.views[11].position.distance_to(occupants.views[12].position) > 1.0, "the warg stands apart from them")
	occupants.queue_free()
	chars.free()

	# The dead stay where they fell, and are out of MUME's count from their R.I.P. on: the living
	# close up without them, and nobody is stood on a corpse.
	chars = room_of(["an orc", "an orc", "an orc", "an orc"])
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	await process_frame
	var corpse: EntityView = occupants.views[11]
	occupants.mark_dead(11)
	corpse.set_pose("dead")
	var fell: Vector3 = corpse.position
	chars.apply_remove(10)
	check(not corpse.moving() and corpse.position == fell, "a corpse is not walked to a new place")
	check(occupants.stand_point(12, occupants.mob_of(12)).x < occupants.stand_point(13, occupants.mob_of(13)).x
		and clear_of(occupants, fell), "the two left alive keep their order, and neither stands on the corpse")
	chars.apply_remove(13)
	check(clear_of(occupants, fell), "a place where a corpse lies is left empty")
	chars.apply_update({"id": 11, "fighting": "you"})
	check(corpse.is_down(), "and what Room.Chars still says of it does not stand it up")
	# Its Remove leaves the body a moment longer, and nobody takes its place until it has gone.
	chars.apply_remove(11)
	check(clear_of(occupants, fell), "nor while the corpse lingers after its Remove")
	corpse.move_to(fell + Vector3(2.0, 0.0, 0.0), 0.5)
	check(not corpse.moving(), "a figure that is down does not walk, whoever asks")
	# It fades where it lies rather than vanishing (FIX.26), and goes then -- once MUME lists the room's objects
	# without it; until then it lies on.
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + 0.2).timeout
	check(is_instance_valid(corpse) and not corpse.is_queued_for_deletion() and is_zero_approx(corpse.fade),
		"with no listing of the room's objects, the corpse lies on past its moment")
	occupants.corpses.listed([], true)
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(not is_instance_valid(corpse) or corpse.is_queued_for_deletion(), "then the corpse goes")
	check(not occupants.views[12].moving(), "and the last orc keeps its place when it goes")
	occupants.queue_free()
	chars.free()

	# A corpse lingering in the room left behind keeps nobody off a place in the next one, though
	# the room straight above shares its x and z; nor does its going move anyone there.
	chars = room_of(["an orc", "an orc", "an orc"])
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	await process_frame
	var left_behind: EntityView = occupants.views[11]
	occupants.mark_dead(11)
	left_behind.set_pose("dead")
	chars.apply_remove(11)
	occupants.set_viewer(Vector3(0.0, 4.6, 0.0), Vector3(0.0, 0.0, -1.0), true, Rect2())
	chars.apply_set([{"id": 20, "name": "a warg", "position": "standing"},
		{"id": 21, "name": "a warg", "position": "standing"},
		{"id": 22, "name": "a warg", "position": "standing"}])
	check(occupants.slots[20] == 0 and occupants.slots[21] == 1 and occupants.slots[22] == 2,
		"upstairs, the place over the corpse below is not left empty: %s" % str(occupants.slots))
	var upstairs: Dictionary = {}
	for id: int in [20, 21, 22]:
		upstairs[id] = occupants.views[id].position
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(not is_instance_valid(left_behind) or left_behind.is_queued_for_deletion(), "the corpse below still goes")
	for id: int in [20, 21, 22]:
		check(not occupants.views[id].moving() and occupants.views[id].position == upstairs[id],
			"and nobody upstairs moves when it does: %d" % id)
	occupants.queue_free()
	chars.free()

	# Down but alive -- incapacitated -- a figure is not walked when the others move up, and walks to
	# its place once it is up again.
	chars = room_of(["an orc", "an orc", "an orc"])
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	await process_frame
	var downed: EntityView = occupants.views[11]
	chars.apply_update({"id": 11, "position": "incapacitated"})
	var lay: Vector3 = downed.position
	chars.apply_remove(10)
	# The room laid out again for the other view gives everyone new places, the one lying down too.
	lay_for_view(occupants, Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	check(occupants.views[12].moving(), "the others walk to their places for the new view")
	check(downed.is_down() and downed.position == lay, "someone lying incapacitated is not walked to a new place")
	chars.apply_update({"id": 11, "position": "standing"})
	var spot: Vector3 = occupants.stand_point(11, occupants.mob_of(11))
	check(spot.distance_to(lay) > 0.05 and downed.moving() and downed.target_position.distance_to(spot) < 0.01,
		"and walks to its place once it gets up")
	occupants.queue_free()
	chars.free()

func lay_for_view(occupants: RoomOccupants, facing: Vector3, look: Vector3) -> void:
	occupants.change_view(facing, look, true)
	FiguresProbe.lay_anew(occupants)

## The middle of where `ids` stand, flat.
func middle_of(occupants: RoomOccupants, ids: Array) -> Vector3:
	var sum := Vector3.ZERO
	for id: Variant in ids:
		sum += occupants.stand_point(int(id), occupants.mob_of(int(id)))
	return sum / float(ids.size())

## The crowd spread over the floor the player sees, not one clump in front of them (the user, 2026-09-30), in the
## map view and from the eyes; those fighting by the one they fight; a small room still laid out.
func crowd_checks() -> void:
	var names: Array = ["an orc", "an orc", "an orc", "an orc", "a warg", "a warg", "a warg", "a soldier",
		"a soldier", "a dwarf", "a hobbit", "a crebain"]
	var chars: RoomChars = room_of(names)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	# A room of sixteen, the player three in from its south side, facing north; the map camera behind them.
	var viewer := Vector3(0.0, 0.0, 5.0)
	var north := Vector3(0.0, 0.0, -1.0)
	var rect := Rect2(-8.0, -8.0, 16.0, 16.0)
	occupants.set_viewer(viewer, north, true, rect, [], north, false)
	occupants.rebuild()
	await process_frame
	crowd_spread(occupants, "on the map")
	for id: int in occupants.views:
		var towards: Vector3 = occupants.stand_point(id, occupants.mob_of(id)) - viewer
		towards.y = 0.0
		check(towards.dot(north) >= RoomOccupants.MAP_AHEAD - 0.01 and towards.angle_to(north) <= RoomOccupants.MAP_LIMIT + 0.01,
			"on the map %d is ahead of the player: %s" % [id, towards])
		check(absf(towards.x) <= 7.01 and towards.z + viewer.z >= -7.01, "%d is inside the room: %s" % [id, towards])
	# The map camera turned to look south, at the player's face: nobody stands between it and the player.
	occupants.set_viewer(viewer, north, true, rect, [], -north, false)
	for id: int in occupants.views:
		var towards: Vector3 = occupants.stand_point(id, occupants.mob_of(id)) - viewer
		towards.y = 0.0
		check(towards.length() >= RoomOccupants.CAMERA_SHADOW_REACH or towards.angle_to(north) >= RoomOccupants.CAMERA_SHADOW,
			"%d does not hide the player from the camera: %s" % [id, towards])
	# From the eyes, looking north-east: everyone within the view, and still spread.
	var eyes := Vector3(1.0, 0.0, -1.0).normalized()
	occupants.set_viewer(viewer, north, true, rect, [], north, false)
	lay_for_view(occupants, eyes, eyes)
	var walking: int = 0
	for id: int in occupants.views:
		walking += 1 if occupants.views[id].moving() else 0
	check(walking > 0, "going into the eyes, the crowd walks to its new places")
	for id: int in occupants.views:
		var towards: Vector3 = occupants.stand_point(id, occupants.mob_of(id)) - viewer
		towards.y = 0.0
		check(towards.angle_to(eyes) <= RoomOccupants.EYES_LIMIT and towards.length() >= RoomSpots.KEEPER_NEAREST - 0.01,
			"from the eyes %d is in view: %.2f rad off, %.1f away" % [id, towards.angle_to(eyes), towards.length()])
	crowd_spread(occupants, "from the eyes", 5.0, 5.0)
	var orcs: Array[float] = []
	for id: int in [10, 11, 12, 13]:
		orcs.append(RoomOccupantsFloor.bearing_of(occupants, occupants.stand_point(id, occupants.mob_of(id))))
	check(orcs[0] < orcs[1] and orcs[1] < orcs[2] and orcs[2] < orcs[3], "from the eyes the orcs still run left to right: %s" % str(orcs))

	chars.apply_update({"id": 17, "fighting": 10})
	chars.apply_update({"id": 10, "fighting": 17})
	chars.apply_update({"id": 11, "fighting": "you"})
	var soldier: Vector3 = occupants.stand_point(17, occupants.mob_of(17))
	var orc: Vector3 = occupants.stand_point(10, occupants.mob_of(10))
	check(soldier.distance_to(orc) <= 1.6 and soldier.distance_to(orc) >= 1.0, "the two fighting stand by each other: %.2f" % soldier.distance_to(orc))
	var attacker: Vector3 = occupants.stand_point(11, occupants.mob_of(11)) - viewer
	attacker.y = 0.0
	check(attacker.length() > (orc - viewer).dot(eyes) and attacker.length() <= 5.0 and attacker.angle_to(eyes) <= 0.5,
		"the orc whom nobody hits stands behind the one who is hit, in view: %.2f away, %.2f rad off" % [attacker.length(), attacker.angle_to(eyes)])
	await create_timer(RoomOccupants.WALK_MOST + 0.3).timeout
	var soldier_view: EntityView = occupants.views[17]
	var facing := Vector3(sin(soldier_view.rotation.y), 0.0, cos(soldier_view.rotation.y))
	var towards_orc: Vector3 = occupants.views[10].position - soldier_view.position
	towards_orc.y = 0.0
	check(facing.dot(towards_orc.normalized()) > 0.9, "the soldier faces the orc it fights: %.2f" % facing.dot(towards_orc.normalized()))
	chars.apply_update({"id": 17, "fighting": null})
	chars.apply_update({"id": 10, "fighting": null})
	chars.apply_update({"id": 11, "fighting": null})
	after_the_hold(occupants)
	crowd_spread(occupants, "after the fight", 5.0, 5.0)
	RoomOccupantsFight.hint_engaged(occupants, 15, 19)
	check(occupants.stand_point(15, occupants.mob_of(15)).distance_to(occupants.stand_point(19, occupants.mob_of(19))) <= 1.6,
		"a warg the text says bites the dwarf goes to it")
	RoomOccupantsFight.clear_engaged(occupants, 15)
	after_the_hold(occupants)
	check(not occupants._fight_at.has(15) and occupants._spot_of.has(15), "and back to a place of its own once it has disengaged")
	occupants.queue_free()
	chars.free()

	# A small room -- a miniature's, at a third of the size -- still has everyone ahead, from the eyes.
	chars = room_of(names)
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_room_scale(0.35)
	var small := Rect2(-2.8, -2.8, 5.6, 5.6)
	var inside := Vector3(0.0, 0.0, 1.75)
	occupants.set_viewer(inside, north, true, small, [], north, true)
	occupants.rebuild()
	for id: int in occupants.views:
		var towards: Vector3 = occupants.stand_point(id, occupants.mob_of(id)) - inside
		towards.y = 0.0
		check(towards.dot(north) > 0.0 and towards.angle_to(north) <= RoomOccupants.EYES_LIMIT,
			"in a small room %d is still ahead, in view: %s" % [id, towards])
	occupants.queue_free()
	chars.free()

## Checks the crowd in `occupants` is spread over the floor, across more than `width` and deeper than `depth`, and
## nobody nearer anyone else than a person's room.
func crowd_spread(occupants: RoomOccupants, where: String, width: float = 8.0, depth: float = 4.5) -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var points: Array[Vector3] = []
	for id: int in occupants.views:
		var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		points.append(at)
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	check(high.x - low.x > width and high.y - low.y > depth,
		"%s the crowd is spread over the floor, %.1f across and %.1f deep" % [where, high.x - low.x, high.y - low.y])
	var nearest: float = INF
	for a: int in range(points.size()):
		for b: int in range(a + 1, points.size()):
			nearest = minf(nearest, Vector2(points[a].x - points[b].x, points[a].z - points[b].z).length())
	check(nearest >= occupants.person_room() - 0.01, "%s nobody stands on anyone else: %.2f apart at the nearest" % [where, nearest])
	print("combat: crowd %s %.1f across, %.1f deep, %.2f apart at the nearest" % [where, high.x - low.x, high.y - low.y, nearest])

## Whether every living figure's place is clear of the corpse lying at `corpse`.
func clear_of(occupants: RoomOccupants, corpse: Vector3) -> bool:
	for id: int in occupants.views:
		if not occupants._dead.has(id) \
				and occupants.stand_point(id, occupants.mob_of(id)).distance_to(corpse) < RoomOccupants.CORPSE_CLEARANCE:
			return false
	return true

func body_checks() -> void:
	# A Meshy body ships no clips of its own; it borrows the animation library's.
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb",
		"height": 1.8, "tint": Color.WHITE}, "Knight")
	await process_frame
	for action: String in ["attack", "hit_head", "hit_body", "parry", "dodge", "die", "fidget",
			"cast_start", "sit_down"]:
		check(view.has_action(action), "the borrowed body can " + action)
	check(view.actions.act("attack"), "an attack plays")
	check(view.actions.acting == "attack", "and is what the figure is doing")
	# A reaction arriving mid-swing waits its turn instead of cutting the swing off.
	view.actions.act("hit_body")
	check(view.actions.acting == "attack" and view.actions.queue.size() == 1, "a reaction queues behind it")
	view.actions.act("hit_head")
	view.actions.act("hit_body")
	check(view.actions.queue.size() <= 2, "and no more than two wait")
	# A swing is never dropped as stale, and cuts a reaction it finds playing short.
	view.actions.queue.clear()
	view.actions.act("attack")
	for entry: Dictionary in view.actions.queue:
		entry["at"] = float(entry["at"]) - 10.0
	view.actions.act("hit_body")
	view.actions.act("hit_head")
	view.actions.act("dodge")
	check(view.actions.queue.any(func(next: Dictionary) -> bool: return str(next["action"]) == "attack"),
		"a waiting swing is kept however many reactions come after it")
	view.actions._next()
	check(view.actions.acting == "attack", "and is played however long it waited: %s" % view.actions.acting)
	view.actions.queue.clear()
	view.actions.start("hit_body")
	check(view.actions.act("attack") and view.actions.acting == "attack", "the figure's own swing cuts its flinch short")
	view.set_engaged(true)
	check(view.engaged, "a figure can be put on guard")
	view.queue_free()

	# A body with its own clips keeps them.
	var monster := EntityView.new()
	root.add_child(monster)
	# A wolf's look on a Quaternius animal: its pack's own clips, named for EntityView by the
	# archetype's "clips", since Quaternius calls its bite "Attack" and its flinch "Idle_HitReact1".
	# The Quaternius husky, by path (the pack's wolf is a clip source only since FEAT.399, the same clips).
	var wolf: Dictionary = CreatureCatalogue.load_default().appearance_of("wolf", "a wolf")
	wolf["model"] = "res://assets/creatures/quaternius/animals/Husky.gltf"
	check(ResourceLoader.exists(str(wolf["model"])), "the husky is installed")
	monster.configure_creature(wolf, "Wolf")
	await process_frame
	check(monster.has_action("attack") and monster.has_action("hit_body"),
		"a Quaternius creature uses its own clips")
	monster.queue_free()

func director_checks() -> void:
	var chars: RoomChars = room_of(["the one-eyed orc", "a burly orc"])
	chars.occupants[10]["fighting"] = "you"
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "You")
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	await process_frame

	# Char.Vitals says who the player is fighting; that is what "engaged" is.
	var foe_view: EntityView = occupants.views[10]
	var to_foe: Vector3 = foe_view.global_position - actor.global_position
	actor.rotation.y = wrapf(atan2(to_foe.x, to_foe.z) + PI, -PI, PI)
	foe_view.rotation.y = wrapf(atan2(-to_foe.x, -to_foe.z) + PI, -PI, PI)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc", "opponent-hits": "hurt"})
	check(actor.engaged, "the player's figure goes on guard")
	check(director.targets.selected == 10, "the opponent becomes the target")
	await create_timer(EntityView.TURN_SECONDS + 0.1).timeout
	check(absf(wrapf(actor.rotation.y - atan2(to_foe.x, to_foe.z), -PI, PI)) < 0.1,
		"the player turns to face the opponent on engagement")
	check(absf(wrapf(foe_view.rotation.y - atan2(-to_foe.x, -to_foe.z), -PI, PI)) < 0.1,
		"the opponent turns to face the player on engagement")
	# `== "kill orc" or begins_with("kill ")` until 2026-10-08: the first was never so (the word is counted, "1.orc"),
	# and the second held for a kill aimed at anything.
	check(director.targets.command("kill") == "kill 1.orc", "a kill is aimed at it: %s" % director.targets.command("kill"))
	check(director.targets.target_word() == "1.orc", "counted as MUME counts: " + director.targets.target_word())
	check(director.summary().begins_with("Fighting the one-eyed orc — hurt"), director.summary())
	await process_frame
	check(director._tether.visible, "a tether runs to the opponent")

	# A blow on the player: the named orc swings, the player's figure takes it.
	feed.blow.emit({"kind": "blow", "outcome": "hit", "actor": "The one-eyed orc", "target": "you",
		"part": "head", "severity": "very hard"})
	await impact(director)
	check(director.get_children().any(func(n: Node) -> bool: return n is FloatingText),
		"words float beside the blow")

	# The player selects the other orc by cycling, and a bash is aimed at it.
	director.targets.cycle()
	check(director.targets.selected == 11, "cycling moves to the next in MUME's order")
	check(director.targets.command("bash") == "bash 2.orc", director.targets.command("bash"))

	var told: Array = []
	director.notice.connect(func(text: String, _kind: String) -> void: told.append(text))
	feed.flee.emit({"kind": "flee", "phase": "failed", "actor": "you"})
	feed.refused.emit({"kind": "refused", "actor": "you"})
	check(told.size() == 2, "a failed flee and a refused move are both said")

	# A bash puts a figure on the floor at once; Room.Chars has the last word on anyone else, and
	# the next it says about that figure stands it up again if it never agreed.
	feed.bash.emit({"kind": "bash", "actor": "you", "target": "a burly orc"})
	check(occupants.views[11].target() == "bashed", "a bashed orc goes down on the ground")
	chars.apply_update({"id": 11, "fighting": "you"})
	check(occupants.views[11].target() == "bashed",
		"and a word that still calls it standing, straight after the bash, leaves it there")
	occupants._knocked[11] = Time.get_ticks_msec() - int(RoomOccupants.BASH_HOLD_SECONDS * 1000.0) - 1
	chars.apply_update({"id": 11, "fighting": null})
	check(occupants.views[11]._pose == "idle", "and gets up at Room.Chars' next word about it after that")
	# A bash that opens a fight goes to the first of two look-alikes, since neither is fighting yet.
	# When it was the other, Room.Chars' word about that one stands the bystander up again.
	chars.apply_add({"id": 20, "name": "a burly orc", "position": "standing"})
	feed.bash.emit({"kind": "bash", "actor": "you", "target": "a burly orc"})
	var seated: int = 11 if occupants.views[11].target() == "bashed" else 20
	var bashed: int = 20 if seated == 11 else 11
	check(occupants.views[seated].target() == "bashed" and occupants.views[bashed]._pose == "idle",
		"a bash on one of two look-alikes floors one of them")
	chars.apply_update({"id": bashed, "fighting": "you", "position": "sitting"})
	check(occupants.views[bashed]._pose == "sit" and occupants.views[seated]._pose == "idle",
		"and when Room.Chars says it was the other, the bystander wrongly seated stands again")

	# The player's own words are in front of their eyes while they look out of them.
	var eyes := Camera3D.new()
	root.add_child(eyes)
	eyes.global_position = actor.global_position + Vector3.UP * FirstPersonView.EYE
	eyes.current = true
	actor.set_first_person(true)
	feed.refused.emit({"kind": "refused", "actor": "you"})
	var seen: Array[Node] = eyes.get_children().filter(func(n: Node) -> bool: return n is FloatingText)
	check(seen.size() == 1, "from the player's eyes the words go in front of the camera")
	if seen.size() == 1:
		var at: Vector3 = (seen[0] as Node3D).global_position
		var screen: Vector2 = eyes.unproject_position(at)
		check(not eyes.is_position_behind(at) and eyes.get_viewport().get_visible_rect().has_point(screen),
			"where they can be seen: %s" % str(screen))
		# Above where the player looks, the whole line of text clear of the crosshair there: below it,
		# the bottom window covers them once it is dragged up.
		var middle: float = eyes.get_viewport().get_visible_rect().size.y * 0.5
		check(screen.y + Nameplate.TARGET_PIXELS * 0.5 < middle - CrosshairMark.SIZE * 0.5,
			"just above where the player looks, clear of the crosshair: %.0f, the middle %.0f" % [screen.y, middle])
	actor.set_first_person(false)
	eyes.queue_free()

	vitals.receive("Char.Vitals", {"opponent": null})
	await process_frame
	check(not actor.engaged, "the fight ending takes the guard down")
	check(not director._tether.visible, "and the tether away")

	# Char.Vitals says how the player stands, and the figure follows it when MUME's word changes --
	# not on every message, which would undo a bash the text reported a moment before.
	vitals.receive("Char.Vitals", {"position": "resting"})
	check(actor.target() == "rest", "resting sits the player's figure down")
	vitals.receive("Char.Vitals", {"position": "standing"})
	check(actor._pose == "idle", "and standing gets it up")
	feed.bash.emit({"kind": "bash", "actor": "the one-eyed orc", "target": "you"})
	check(actor.target() == "bashed", "a bash puts the player on the ground")
	vitals.receive("Char.Vitals", {"hp": 40.0})
	check(actor.target() == "bashed", "and a message that does not say otherwise leaves them there")
	vitals.receive("Char.Vitals", {"position": "sitting"})
	check(actor.target() == "bashed", "MUME's sitting, its word for bashed, keeps them down")
	vitals.receive("Char.Vitals", {"position": "standing"})
	check(actor._pose == "idle", "until MUME says they are up")
	vitals.receive("Char.Vitals", {"position": "sleeping"})
	vitals.clear()
	check(actor._pose == "idle", "and with nothing known any more, the figure stands")

	# The dead stay down, whatever Room.Chars still says of them.
	feed.death.emit({"kind": "death", "actor": "The one-eyed orc"})
	check(occupants.views[10].is_down(), "a creature MUME says is dead goes down")
	chars.apply_update({"id": 10, "fighting": null})
	check(occupants.views[10].is_down(), "and stays down")

	director.queue_free()
	actor.queue_free()
	occupants.queue_free()
	feed.free()
	vitals.free()
	chars.free()

# -- MUME's basic states on the figures (FIGHT, phase 2b) ---------------------------------------

## A room with the player's figure, the director and the crowd, for the checks below: the named
## characters stand in it as ids 10, 11, ..., the first of them fighting the player.
func fight_room(names: Array) -> Dictionary:
	var chars: RoomChars = room_of(names)
	chars.occupants[10]["fighting"] = "you"
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "You")
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	await process_frame
	return {"chars": chars, "occupants": occupants, "actor": actor, "vitals": vitals, "feed": feed,
		"director": director}

func end_fight(room: Dictionary) -> void:
	for key: String in ["director", "actor", "occupants"]:
		(room[key] as Node).queue_free()
	for key: String in ["feed", "vitals", "chars"]:
		(room[key] as Node).free()
	await process_frame

## Until the figure has finished its one-shot or transition, for at most `seconds`.
func until_idle(view: EntityView, seconds: float = 4.0) -> void:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < limit and is_instance_valid(view) and (not view.actions.acting.is_empty() or view.moving()):
		await process_frame
	await process_frame

## The words floating over figures in the director's care just now.
func words_of(director: CombatDirector) -> PackedStringArray:
	var said := PackedStringArray()
	for child: Node in director.get_children():
		if child is FloatingText and not child.is_queued_for_deletion():
			said.append((child as FloatingText).label.text)
	return said

const POSE_OF: Dictionary = {"standing": "idle", "fighting": "idle", "sitting": "sit", "resting": "rest",
	"sleeping": "sleep", "stunned": "down", "incapacitated": "down", "mortally wounded": "down",
	"dying": "down", "dead": "die"}

func state_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	# Each of MUME's position words, for the player from Char.Vitals and for a figure in the crowd
	# from Room.Chars, in turn and in both directions.
	for word: String in ["sitting", "standing", "resting", "sleeping", "fighting", "stunned", "sitting",
			"incapacitated", "resting", "mortally wounded", "standing", "dying", "sleeping", "dead"]:
		vitals.receive("Char.Vitals", {"position": word})
		check(actor.target() == POSE_OF[word], "the player %s shows %s, not %s" % [word, POSE_OF[word], actor.target()])
		chars.apply_update({"id": 10, "position": word})
		check(orc.target() == POSE_OF[word], "a crowd figure %s shows %s, not %s" % [word, POSE_OF[word], orc.target()])
	check(actor.target() == "die" and actor.is_down(), "dead is held down")
	vitals.receive("Char.Vitals", {"position": "standing"})
	check(actor.target() == "idle", "and a later word gets the figure up again")
	# Riding with no mount in the room stands; Char.Vitals' ride flag says riding all the same.
	vitals.receive("Char.Vitals", {"position": "riding"})
	check(actor.target() == "idle", "riding with nothing to ride stands")
	vitals.receive("Char.Vitals", {"position": "standing", "ride": true})
	check(director.pose_word() == "riding" and director.state_words() == "Riding",
		"Char.Vitals' ride flag is a second word for riding: %s" % director.state_words())
	vitals.receive("Char.Vitals", {"ride": false})
	# Stunned from the text is lying down, dazed, not a stagger.
	await until_idle(actor)
	feed.condition.emit({"kind": "condition", "actor": "you", "detail": "stunned"})
	check(actor.target() == "down" and actor.actions.acting != "stumble", "a stunned player lies down rather than staggering")
	vitals.receive("Char.Vitals", {"position": "stunned"})
	vitals.receive("Char.Vitals", {"position": "standing"})
	feed.self_changed.emit({"kind": "self", "phase": "stunned"})
	check(actor.target() == "down", "and so does the text's own stunned line")
	vitals.receive("Char.Vitals", {"position": "stunned"})
	vitals.receive("Char.Vitals", {"position": "standing"})
	feed.condition.emit({"kind": "condition", "actor": "a burly orc", "detail": "mortally wounded"})
	check(orc.target() == "down", "someone mortally wounded goes down, not dead")
	# The fight line's few words.
	vitals.receive("Char.Vitals", {"position": "resting"})
	check(director.state_words() == "Resting", "the fight line says resting: " + director.state_words())
	vitals.receive("Char.Vitals", {"position": "sleeping"})
	check(director.state_words() == "Asleep", director.state_words())
	vitals.receive("Char.Vitals", {"position": "standing"})
	check(director.state_words().is_empty(), "and nothing while the player stands")
	actor.set_casting(true)
	check(director.state_words() == "Casting", director.state_words())
	actor.set_casting(false)
	await end_fight(room)

func bash_line_checks() -> void:
	for dodged: bool in [false, true]:
		var room := await fight_room(["a burly orc", "a tall man", "a lean elf"])
		var occupants: RoomOccupants = room["occupants"]
		var feed: CombatFeed = room["feed"]
		var what: String = "a bash that misses" if dodged else "a bash that lands"
		check(not occupants.line.is_hit(12), "%s: the elf is not in front before it" % what)
		var event := {"kind": "bash", "actor": "a tall man", "target": "a lean elf"}
		if dodged:
			event["phase"] = "dodged"
		feed.receive("MMapper.Combat.Event", event)
		check(occupants.line.is_hit(12), "%s counts as a blow on the one it was aimed at: he stands in front" % what)
		check(not occupants.line.is_hit(11), "%s gives the one who bashes no line" % what)
		await end_fight(room)

func beast_bash_checks() -> void:
	var room: Dictionary = await fight_room(["a grey wolf"])
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var view: EntityView = occupants.view_of(10)
	await until_idle(view)
	room["feed"].receive("MMapper.Combat.Event", {"kind": "bash", "actor": "you", "target": "a grey wolf"})
	var word: FloatingText = text_of(director, "Bashed!")
	check(word != null and is_equal_approx(word.size, FloatingText.LARGE), "the player's own bash is said large")
	await until_idle(view)
	check(not view.fall_clip.is_empty() and not view.fader.toppled(), "a beast with no clip to lie by falls by its own death clip, not stiffly: %s" % view.shown)
	check(view.shown == "bashed" and fallen_still(view), "and lies at the end of it while bashed: %s" % view.shown)
	room["feed"].receive("MMapper.Combat.Event", {"kind": "bash", "phase": "recovered", "target": "a grey wolf"})
	await until_idle(view)
	view.set_pose("incapacitated")
	view.actions.resume()
	check(view.actions.acting == "transition", "incapacitated, it goes down by that fall")
	await until_idle(view)
	check(view.target() == "down" and fallen_still(view), "and lies there, not on its feet: %s" % view.shown)
	view.set_pose("standing")
	await until_idle(view)
	check(view.shown == "idle" and view.animator.current_animation != view.fall_clip, "well again, it is on its feet: %s" % view.shown)
	view.set_pose("incapacitated")
	await create_timer(0.3).timeout
	var fallen: float = view.animator.current_animation_position
	view.set_pose("dead")
	check(view.actions.acting == "transition" and fallen > 0.0 and view.animator.current_animation_position >= fallen - 0.01,
		"dying halfway down, it falls on rather than starting over: %.2f to %.2f" % [fallen, view.animator.current_animation_position])
	await until_idle(view)
	check(view.dead and fallen_still(view), "and lies dead at the end of the fall: %s" % view.shown)
	await process_frame
	var lowest: float = view.fader.measured_lows(skinned_parts(view))[BodyFade.FALL_STEPS] * view.model.scale.y + view.model.position.y
	check(view.fader.lift > 0.05 and absf(lowest) < 0.02, "its body lies on the ground, not in it: lowest %.3f m, lifted %.3f m" % [lowest, view.fader.lift])
	check(fallen_still(view), "and measuring it leaves it lying")
	await end_fight(room)
	await bird_fall_checks()
	await pack_fall_checks()

func bird_fall_checks() -> void:
	var bird := EntityView.new()
	root.add_child(bird)
	bird.configure_creature(CreatureCatalogue.load_default().resolve("a falcon"), "a falcon")
	bird.set_pose("incapacitated")
	await until_idle(bird)
	check(bird.clips.has("fly") and fallen_still(bird) and is_zero_approx(bird.fader.lift), "a fallen bird is not propped up on its wing: %.3f" % bird.fader.lift)
	bird.free()

func pack_fall_checks() -> void:
	var look: Dictionary = CreatureCatalogue.load_default().resolve("a grey wolf")
	var pack: Array[EntityView] = [EntityView.new(), EntityView.new()]
	for wolf: EntityView in pack:
		root.add_child(wolf)
		wolf.configure_creature(look, "a grey wolf")
	await process_frame
	await process_frame
	pack[0].rebody(look, "a grey wolf")
	var began: int = Time.get_ticks_usec()
	pack[0].fader.measured_lows(skinned_parts(pack[0]))
	print("one wolf's fall measured in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	for wolf: EntityView in pack:
		wolf.set_pose("incapacitated")
	for wolf: EntityView in pack:
		await until_idle(wolf)
	check(pack[0].fader.lift > 0.05 and is_equal_approx(pack[0].fader.lift, pack[1].fader.lift),
		"a wolf given its body anew leaves the pack lying on the ground: %.3f and %.3f" % [pack[0].fader.lift, pack[1].fader.lift])
	for wolf: EntityView in pack:
		wolf.free()

func skinned_parts(view: EntityView) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	parts.assign(view.skeleton.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return (node as MeshInstance3D).skin != null))
	return parts

func fallen_still(view: EntityView) -> bool:
	return view.animator.assigned_animation == view.fall_clip and not view.animator.is_playing() \
		and is_equal_approx(view.animator.current_animation_position, view.animator.get_animation(view.fall_clip).length)

func bash_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	check(actor.has_action("knockdown") and actor.has_action("stumble"), "the player's body can fall and stumble")
	vitals.receive("Char.Vitals", {"position": "standing", "opponent": "a burly orc"})
	await until_idle(actor)

	# Bashed: the knockback, then down on the ground, held there.
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "a burly orc", "target": "you"})
	check(actor.actions.acting == "knockdown", "a bash knocks the player over")
	await until_idle(actor)
	check(actor.target() == "bashed" and EntityView.base(actor.shown) == "bashed",
		"and it ends down on the ground: %s" % actor.shown)
	check(director.state_words() == "Bashed", director.state_words())
	vitals.receive("Char.Vitals", {"hp": 30.0})
	check(actor.target() == "bashed", "a message that says nothing of it leaves the player down")
	# Getting up on the next standing or fighting word, through the get-up.
	vitals.receive("Char.Vitals", {"position": "fighting"})
	check(actor.target() == "idle" and actor.actions.acting == "transition", "fighting gets the player up, through the get-up")
	await until_idle(actor)
	check(actor.shown == "idle", "and on their feet: %s" % actor.shown)

	# "Your head stops stinging." gets the player up though Char.Vitals never changed its word.
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "a burly orc", "target": "you"})
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "phase": "recovered", "target": "you"})
	check(actor.target() == "idle", "the bash wearing off gets the player up")
	await until_idle(actor)

	# Char.Vitals' own bashed flag, as a second word.
	vitals.receive("Char.Vitals", {"bashed": true})
	check(actor.target() == "bashed", "Char.Vitals' bashed flag puts the player down")
	await until_idle(actor)
	vitals.receive("Char.Vitals", {"bashed": false})
	check(actor.target() == "idle", "and its going back to no gets them up")
	await until_idle(actor)

	# With none of that, a standing word after BASH_HOLD_SECONDS does.
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "a burly orc", "target": "you"})
	vitals.receive("Char.Vitals", {"hp": 29.0})
	check(actor.target() == "bashed", "held down straight after the bash")
	director._knocked_at -= CombatDirector.BASH_HOLD_SECONDS + 1.0
	vitals.receive("Char.Vitals", {"hp": 28.0})
	check(actor.target() == "idle", "and up once the hold is past and MUME still says fighting")
	await until_idle(actor)

	var orc: EntityView = occupants.views[10]
	await until_idle(orc)
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "phase": "dodged", "actor": "a burly orc", "target": "you"})
	check(orc.has_action("lunge") and orc.has_action("stagger"), "the body of `orc` has the clips lunge and stagger")
	check(orc.actions.acting == "lunge", "an orc whose bash misses lunges: %s" % orc.actions.acting)
	await create_timer(0.55).timeout
	check(orc.actions.acting == "stagger", "and loses its balance a moment later: %s" % orc.actions.acting)
	check(orc.target() != "bashed", "and stays on its feet: %s" % orc.target())
	check(actor.target() == "idle", "and the player stays up")
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "phase": "dodged", "actor": "you", "target": "a burly orc"})
	check(actor.actions.acting == "lunge", "the player whose bash misses lunges: %s" % actor.actions.acting)
	await create_timer(0.55).timeout
	check(actor.actions.acting == "stagger", "the player staggers after their own missed bash: %s" % actor.actions.acting)
	check(actor.target() == "idle", "and neither falls nor sits: %s" % actor.target())
	check("Off balance" in words_of(director), "and says so: %s" % str(words_of(director)))
	await until_idle(actor)

	# A flight attempt panics and a refused move balks -- never a hit clip, never the knockback
	# (FIX.16).
	var hits: Array = [actor.action_clips.get("hit_body"), actor.action_clips.get("hit_head"), actor.action_clips.get("knockdown")]
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "you"})
	check(actor.actions.acting == "panic", "a flight attempt panics: %s" % actor.actions.acting)
	check(not actor.action_clips.get("panic") in hits, "with no hit clip: %s" % str(actor.action_clips.get("panic")))
	check(actor.actions.acting_until - Time.get_ticks_msec() / 1000.0 < 1.0, "and is over within a second")
	await until_idle(actor)
	var lines: Array[String] = []
	director.step_refused.connect(func(words: String) -> void: lines.append(words))
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "door-closed", "target": "door"})
	check(actor.actions.acting == "stumble" and lines == ["The door is closed"], "a closed door balks and gives the line its words")
	check(not actor.action_clips.get("stumble") in hits, "with no hit clip: %s" % str(actor.action_clips.get("stumble")))
	check("Closed" in words_of(director), "which also float beside the player")
	await until_idle(actor)
	vitals.receive("Char.Vitals", {"position": "sleeping"})
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "sleeping"})
	check(actor.actions.acting != "stumble" and lines.back() == "Wake up first", "asleep, the figure does not jump up to stagger")
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "fighting"})
	check(lines.back() == "Engaged — flee to leave", "the engaged refusal gives the line its word too")
	await end_fight(room)

func cast_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var start: Dictionary = {"kind": "cast", "phase": "started", "actor": "you", "text": "You start to concentrate..."}
	var key: int = actor.get_instance_id()
	# The own cast starts, holds and ends on MMapper's completion, well before the timeout.
	feed.receive("MMapper.Combat.Event", start)
	check(actor.casting and director._casts.has(key), "the player's own cast starts")
	await process_frame
	check(actor.casting, "and holds")
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you", "text": ""})
	check(not actor.casting and not director._casts.has(key), "and ends on its completion")
	# Loss of concentration.
	feed.receive("MMapper.Combat.Event", start)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "broken", "actor": "you",
		"text": "You lost your concentration."})
	check(not actor.casting and "Interrupted" in words_of(director), "and is broken by losing concentration")
	# Refused while resting: nothing starts, and a word says why.
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "refused", "actor": "you", "detail": "resting",
		"text": "You can't concentrate enough while resting."})
	check(not actor.casting and "Resting" in words_of(director), "a cast refused while resting says so")
	# Char.Vitals' waiting flag, where MUME sends it: holds past the timeout while yes, ends on no.
	feed.receive("MMapper.Combat.Event", start)
	vitals.receive("Char.Vitals", {"waiting": true})
	check(float(director._casts[key][1]) >= Time.get_ticks_msec() / 1000.0 + CastRing.CAST_TIMEOUT - 0.5,
		"MUME saying the delayed action goes on keeps the cast held")
	vitals.receive("Char.Vitals", {"waiting": false})
	check(not actor.casting, "and its going back to no ends it")
	# The timeout is only the fallback.
	feed.receive("MMapper.Combat.Event", start)
	director._casts[key][1] = 0.0
	await process_frame
	check(not actor.casting, "nobody saying anything lets the cast go after the timeout")
	# A caster freed before its cast times out (it walked out, died or was drawn again): the entry goes at the
	# timeout with no error, rather than failing every frame (seen in the demo studio, 2026-10-06).
	var ghost := EntityView.new()
	director.add_child(ghost)
	director._casts[ghost.get_instance_id()] = [ghost, 0.0]
	ghost.free()
	director.process_frame_work(0.016)
	check(not director._casts.has(key) and director._casts.is_empty(), "a freed caster's cast is dropped at its timeout")
	await end_fight(room)

# -- The delayed-action ring (TODO 8.3) -------------------------------------------------------
# A ring beside the caster's name from the start of a delayed action: indeterminate while MMapper
# reports no spinner, one arc per `step` where it does, a flash as the action goes off, red shards as
# it is broken, one per caster, others' incantations included, and gone with a figure that leaves.

## The rings in the director's care, ending ones included, not yet freed.
func rings_of(director: CombatDirector) -> Array[CastRing]:
	var found: Array[CastRing] = []
	for child: Node in director.get_children():
		if child is CastRing and not child.is_queued_for_deletion():
			found.append(child)
	return found

func cast_event(phase: String, who: String, extra: Dictionary = {}) -> Dictionary:
	var event: Dictionary = {"kind": "cast", "phase": phase, "actor": who}
	event.merge(extra)
	return event

func freed(ring: Variant) -> bool:
	return not is_instance_valid(ring) or (ring as Node).is_queued_for_deletion()

func ring_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]

	# Start, spinner steps, completion: the ring starts on the start, moves on one notch per step
	# toward full (it never learns how many steps there are) and flashes full on MMapper's
	# completion, then frees itself.
	feed.receive("MMapper.Combat.Event", cast_event("started", "you", {"text": "You start to concentrate..."}))
	var ring: CastRing = director.ring_of(actor)
	check(ring != null and ring.state == "holding" and ring.view == actor, "the player's cast raises a ring")
	check(ring.steps == 0, "indeterminate while no step came")
	var own_steps: Array[String] = []
	feed.own_cast.connect(func(phase: String, _spell: String, _event: Dictionary) -> void: own_steps.append(phase))
	var shown: Array[float] = []
	for spinner: String in ["\\", "|", "/"]:
		feed.receive("MMapper.Combat.Event", cast_event("step", "you", {"text": spinner}))
		shown.append(ring.progress())
	check(feed.unrouted == 0, "a spinner step is routed, not counted as unknown")
	check(own_steps == ["step", "step", "step"], "and goes out as the player's own cast: %s" % str(own_steps))
	check(ring.steps == 3 and is_equal_approx(ring.progress(), CastRing.stepped(3))
		and shown[0] < shown[1] and shown[1] < shown[2], "each spinner step moves the ring on: %s" % str(shown))
	var still: float = ring.progress()
	await create_timer(0.3).timeout
	check(is_equal_approx(ring.progress(), still), "a stepped ring moves with MUME only, not by the clock")
	check(is_equal_approx(float(ring.parameter("progress")), still), "and draws what it says")
	for i: int in range(6):
		ring.step()
	check(absf(ring.progress() - CastRing.MEDIAN_SHARE) < 0.01,
		"three quarters full after the median cast's nine steps: %.2f" % ring.progress())
	for i: int in range(60):
		ring.step()
	check(ring.progress() <= CastRing.MOST and ring.progress() > 0.9, "a long cast nears full and never gets there alone, nor starts over")
	# A late first step does not empty what the clock had filled.
	var late := CastRing.new()
	late.age = 1.5
	late.step()
	check(is_equal_approx(late.progress(), CastRing.indeterminate(1.5)), "a late first step keeps what the clock had filled")
	late.free()
	feed.receive("MMapper.Combat.Event", cast_event("done", "you", {"text": ""}))
	check(director.ring_of(actor) == null and ring.state == "done", "the completion ends the ring")
	check(float(ring.parameter("progress")) == 1.0 and float(ring.parameter("flash")) > 0.9, "with a flash, full")
	await create_timer(CastRing.FLASH_SECONDS + 0.2).timeout
	check(freed(ring), "and the flash is brief")

	# Start, broken: the ring shatters red ("You were not able to keep your concentration while moving.").
	feed.receive("MMapper.Combat.Event", cast_event("started", "you", {"text": "You start to concentrate..."}))
	ring = director.ring_of(actor)
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you",
		{"text": "You were not able to keep your concentration while moving."}))
	check(ring != null and ring.state == "broken" and director.ring_of(actor) == null, "a broken cast breaks the ring")
	check((ring.parameter("arc") as Color).is_equal_approx(CastRing.BROKEN) and float(ring.parameter("shatter")) > 0.0,
		"into red shards")
	var burst: float = float(ring.parameter("shatter"))
	await create_timer(0.2).timeout
	check(float(ring.parameter("shatter")) > burst, "which fly apart: %.2f" % float(ring.parameter("shatter")))
	await create_timer(CastRing.SHATTER_SECONDS).timeout
	check(freed(ring), "and are gone soon after")
	# The older "Aye! You cannot concentrate any more..." is the same broken phase.
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	feed.receive("MMapper.Combat.Event", cast_event("broken", "you", {"text": "Aye! You cannot concentrate any more..."}))
	check(rings_of(director).size() == 1 and rings_of(director)[0].state == "broken", "cannot concentrate breaks it too")
	await create_timer(CastRing.SHATTER_SECONDS + 0.2).timeout

	# Indeterminate: it fills along a curve that reads as a couple of seconds and never fills alone.
	check(absf(CastRing.indeterminate(CastRing.MEDIAN_CAST) - CastRing.MEDIAN_SHARE) < 0.01,
		"three quarters full at the median cast: %.2f" % CastRing.indeterminate(CastRing.MEDIAN_CAST))
	check(CastRing.indeterminate(0.5) < CastRing.indeterminate(1.0) and CastRing.indeterminate(60.0) < 1.0,
		"filling steadily, never full before the action goes off")
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	ring = director.ring_of(actor)
	var first: float = ring.progress()
	await create_timer(0.3).timeout
	check(ring.progress() > first and ring.progress() < 0.5, "an indeterminate ring moves on by itself: %.2f" % ring.progress())
	check(is_equal_approx(float(ring.parameter("progress")), ring.progress()), "and draws what it says")

	# Someone else's incantations: a ring of their own, one per caster, beside the player's.
	feed.receive("MMapper.Combat.Event", cast_event("started", "a burly orc",
		{"text": "A burly orc begins some strange incantations..."}))
	var orc_ring: CastRing = director.ring_of(orc)
	check(orc_ring != null and orc_ring.view == orc and director.ring_of(actor) == ring,
		"another's incantations raise their own ring beside the player's")
	feed.receive("MMapper.Combat.Event", cast_event("started", "a burly orc"))
	check(director.ring_of(orc) != orc_ring and freed(orc_ring), "a second start replaces the ring rather than stacking one")
	var holding: int = 0
	for each: CastRing in rings_of(director):
		if each.state == "holding":
			holding += 1
	check(holding == 2, "one ring per caster: %d" % holding)
	orc_ring = director.ring_of(orc)
	feed.receive("MMapper.Combat.Event", cast_event("done", "a burly orc", {"detail": "lightning bolt",
		"text": "A burly orc utters the words 'diesilla barh'."}))
	check(orc_ring.state == "done" and director.ring_of(actor) == ring, "their words flash their ring, not the player's")
	# Given up on after the timeout: it fades.
	director._casts[actor.get_instance_id()][1] = 0.0
	await settle_scene()
	check(ring.state == "fading" and not actor.casting, "a cast nobody reported the end of fades away")

	# Cleared when the figure leaves: the man's ring goes the moment he is off the room's list.
	feed.receive("MMapper.Combat.Event", cast_event("started", "a tall man"))
	var gone: CastRing = director.ring_of(man)
	check(gone != null and gone.view == man, "the man casts")
	chars.apply_remove(11)
	await settle_scene()
	check(director.ring_of(man) == null and freed(gone), "and his ring goes with him as he leaves")
	# And with the link: nothing is observed any more.
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	director.forget()
	await process_frame
	check(rings_of(director).is_empty(), "forgetting the link clears every ring")
	# Death ends the ring too.
	feed.receive("MMapper.Combat.Event", cast_event("started", "a burly orc"))
	orc_ring = director.ring_of(orc)
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "a burly orc"})
	check(orc_ring.state == "fading" and director.ring_of(orc) == null, "a caster's death fades the ring")
	await end_fight(room)

## Where the ring stands: beside the name, level with it and on screen from the orbit camera, at one
## size on screen; round the crosshair, clear of it and below the player's own words, from the eyes.
func ring_view_checks() -> void:
	var room: Dictionary = await fight_room(["the one-eyed orc"])
	var actor: EntityView = room["actor"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var occupants: RoomOccupants = room["occupants"]
	var orc: EntityView = occupants.views[10]
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.follow(actor, true)
	rig.camera.current = true
	await settle_scene()
	feed.receive("MMapper.Combat.Event", cast_event("started", "the one-eyed orc"))
	var ring: CastRing = director.ring_of(orc)
	await settle_scene()
	var camera: Camera3D = rig.camera
	var at: Vector2 = camera.unproject_position(ring.global_position)
	var plate: Vector2 = camera.unproject_position(orc.plate.global_position)
	var screen: Rect2 = camera.get_viewport().get_visible_rect()
	check(screen.has_point(at) and not camera.is_position_behind(ring.global_position), "the ring is on screen: %s" % str(at))
	var name_pixels: float = CastRing.name_width(orc.plate) / LabelKinds.world_per_pixel(camera,
		orc.plate.global_position)
	check(name_pixels > 20.0 and absf(at.y - plate.y) < 2.0 and at.x < plate.x - name_pixels * 0.5,
		"level with the name and left of it: ring %s, name %s, %.0f px wide" % [str(at), str(plate), name_pixels])
	var edge: Vector2 = camera.unproject_position(ring.global_position + camera.global_transform.basis.x
		* ring.global_basis.get_scale().x / CastRing.SPAN * 2.0)
	var across: float = absf(edge.x - at.x)
	check(absf(across - CastRing.RING_PIXELS) < 1.5, "the ring is its size on screen: %.1f px" % across)
	# The player's own, from the eyes.
	feed.receive("MMapper.Combat.Event", cast_event("started", "you"))
	var own: CastRing = director.ring_of(actor)
	var eyes := Camera3D.new()
	root.add_child(eyes)
	eyes.fov = 72.0
	eyes.global_position = actor.global_position + Vector3.UP * FirstPersonView.EYE
	eyes.current = true
	actor.set_first_person(true)
	await settle_scene()
	check(own.visible, "the player's ring shows in first person, though the figure is hidden")
	var seen: Vector2 = eyes.unproject_position(own.global_position)
	var middle: float = eyes.get_viewport().get_visible_rect().size.y * 0.5
	check(not eyes.is_position_behind(own.global_position) and absf(seen.x - screen.size.x * 0.5) < 1.0
		and absf(seen.y - middle) < 1.0, "in front of the eyes, round the crosshair: %s" % str(seen))
	var rim: Vector2 = eyes.unproject_position(own.global_position + eyes.global_transform.basis.x
		* own.global_basis.get_scale().x / CastRing.SPAN)
	var radius: float = absf(rim.x - seen.x)
	check(radius > CrosshairMark.SIZE * 0.5 + 2.0 and absf(radius - CastRing.EYE_RING_PIXELS * 0.5) < 1.0,
		"clear of the crosshair's arms: %.1f px out" % radius)
	var words_at: float = eyes.unproject_position(eyes.global_position
		- eyes.global_transform.basis.z * CombatDirector.EYE_WORDS_AHEAD
		+ eyes.global_transform.basis.y * CombatDirector.EYE_WORDS_ABOVE).y
	check(seen.y - radius > words_at + Nameplate.TARGET_PIXELS * 0.5,
		"and below the player's own words: ring top %.0f, words %.0f" % [seen.y - radius, words_at])
	check(director.ring_of(orc).visible, "and the orc's ring still shows from the eyes")
	actor.set_first_person(false)
	eyes.queue_free()
	rig.queue_free()
	await end_fight(room)

func flee_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	await until_idle(actor)
	# An ordinary step jogs at the ground speed's gait.
	actor.move_to(Vector3(0.0, 0.0, -16.0), MovementTiming.STEP_SECONDS)
	check(actor._gait == "jog", "an ordinary room step jogs: %s" % actor._gait)
	await until_idle(actor)
	# Fleeing: the escape run sprints.
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "escaped", "actor": "you", "detail": "north"})
	check(actor.hurry and CombatStates.fleeing(director) and "Fleeing" in director.state_words(), "the escape run hurries")
	actor.move_to(Vector3(0.0, 0.0, 0.0), MovementTiming.STEP_SECONDS)
	check(actor._gait == "run", "and its step out of the room sprints: %s" % actor._gait)
	director.body_moved(true)
	await until_idle(actor)
	await process_frame
	check(not actor.hurry and not CombatStates.fleeing(director), "the sprint ends once the step is walked")
	actor.move_to(Vector3(0.0, 0.0, -16.0), MovementTiming.STEP_SECONDS)
	check(actor._gait == "jog", "and the next step jogs again")
	await until_idle(actor)
	# Somebody else fleeing sprints out through the door when they go.
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "escaped", "actor": "a burly orc"})
	check(occupants.views[10].hurry, "another's escape run hurries too")
	# FIX.13: MUME tells nobody else which way someone fled. Their flee is "X panics, and attempts to
	# flee." alone, and the ordinary "X leaves north." follows: paired like any other departure, and run.
	var north := Vector3(0.0, 0.0, -7.4)
	occupants.doors = {"north": north, "south": -north}
	var man: EntityView = occupants.views[11]
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "attempt", "actor": "A tall man (buh)"})
	check(RoomOccupantsHints.fleeing(occupants, "tall man") and not man.hurry, "another's flee attempt is kept for their departure, group label off")
	RoomOccupantsHints.movement_seen(occupants, {"tag": "move_out", "category": "movement", "text": "A tall man leaves north.",
		"direction": "north", "children": [{"tag": "character", "category": "entity", "text": "A tall man"}]})
	(room["chars"] as RoomChars).apply_remove(11)
	check(is_instance_valid(man) and man.target_position.distance_to(north) < 0.01,
		"the leave line after a flee attempt sends the figure out by its side")
	check(is_instance_valid(man) and man.hurry and man._gait == "run", "and it runs out: %s" % [man._gait if is_instance_valid(man) else "gone"])
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "failed", "actor": "a burly orc"})
	check(not RoomOccupantsHints.fleeing(occupants, "burly orc"), "a failed flee is no longer a flight")
	await end_fight(room)

func death_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	vitals.receive("Char.Vitals", {"position": "fighting", "opponent": "a burly orc"})
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "you", "text": "You are dead! Sorry..."})
	check(actor.target() == "die" and director.own_dead() and director.state_words() == "Dead", "the player dies")
	vitals.receive("Char.Vitals", {"position": "resting", "opponent": null})
	check(actor.target() == "die" and not actor.engaged, "and lies dead whatever Char.Vitals says meanwhile")
	director.body_moved(true)
	check(actor.target() == "die", "a walk is not the relocation")
	director.body_moved(false)
	check(not director.own_dead() and actor.target() == "rest",
		"after the relocation to the death hall the pose is Char.Vitals' again: %s" % actor.target())
	vitals.receive("Char.Vitals", {"position": "standing"})
	check(actor.target() == "idle", "and follows it from there")
	await end_fight(room)

func dead_figure_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var view: EntityView = occupants.views[10]
	director.on_picked(-1, 10)
	director.on_shown(-1, 10)
	check(view.marks.target_ring.visible and view.marks.chosen_ring.visible, "the living target wears its rings")
	room["feed"].receive("MMapper.Combat.Event", {"kind": "death", "actor": "a burly orc", "text": "A burly orc is dead! R.I.P."})
	check(view.plate.title == "corpse of %s" % RoomChars.plate_title(chars.occupants[10]), "the dead are named a corpse: %s" % view.plate.title)
	check(not view.marks.target_ring.visible and not view.marks.chosen_ring.visible, "and lose the rings at once")
	director.on_figure_drawn(10)
	director.on_shown(-1, 10)
	chars.apply_update({"id": 10, "labels": ["a"]})
	await process_frame
	check(not view.marks.target_ring.visible and not view.marks.chosen_ring.visible, "which do not come back")
	check(view.plate.title.begins_with("corpse of "), "nor does the living name: %s" % view.plate.title)
	await end_fight(room)

func unarmed_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var chars: RoomChars = room["chars"]
	var occupants: RoomOccupants = room["occupants"]
	var feed: CombatFeed = room["feed"]
	chars.apply_update({"id": 10, "weapon": false})
	chars.apply_update({"id": 11, "weapon": "a longsword", "fighting": "you"})
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	await until_idle(orc)
	await until_idle(man)
	check(orc.has_action("attack_unarmed"), "the orc's body has an unarmed attack")
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "miss", "actor": "a burly orc", "target": "you"})
	check(orc.actions.acting == "attack_unarmed", "a figure Room.Chars says holds no weapon attacks unarmed: %s" % orc.actions.acting)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "miss", "actor": "a tall man", "target": "you"})
	check(man.actions.acting == "attack_slash", "and one holding a weapon swings it: %s" % man.actions.acting)
	await end_fight(room)

# -- The player's own blows (FIX.3) --------------------------------------------------------------
# Every blow of the player's plays, whether or not its target's name finds a figure, and a miss,
# a block and an intercept make the one they were aimed at react.

func own_blow_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	check(orc.has_action("hit_body") and orc.has_action("dodge") and orc.has_action("parry"),
		"the orc's body reacts to blows")
	vitals.receive("Char.Vitals", {"opponent": "a burly orc"})
	await until_idle(actor)
	await until_idle(orc)
	await until_idle(man)
	# A target named in a way that finds nobody in the room: the blow is at the opponent.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
		"target": "the burly orc warrior", "verb": "pound", "part": "left hindleg",
		"severity": "extremely hard", "effect": "shatter"})
	check(actor.has_action("attack"), "the body of `actor` has the clip attack")
	check(actor.actions.acting.begins_with("attack"),
		"the player's figure swings: %s" % actor.actions.acting)
	# A shattering blow reels (FIX.16; the heaviest weight, CombatBlows.REEL_FROM), at the swing's impact.
	check(not doing(orc, "reel"), "not before the blow lands: %s" % orc.actions.acting)
	await impact(director)
	check(orc.actions.acting == "reel", "a target named otherwise is taken for the opponent: %s" % orc.actions.acting)
	check(man.actions.acting != "hit_body" and man.actions.acting != "reel", "and nobody else takes it")
	check("Extremely hard and shatters it!" in words_of(director), "its words float: %s" % str(words_of(director)))
	await until_idle(actor)
	await until_idle(orc)
	# A miss is the attacker's: the swing carried through, "Miss" over the one who missed, and the one it was
	# aimed at does not dodge.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "miss", "actor": "you",
		"target": "a burly orc", "verb": "pound"})
	await impact(director)
	check(not doing(orc, "dodge"), "a miss is not the target's dodge: %s" % orc.actions.acting)
	var missed: FloatingText = text_of(director, "Miss")
	check(missed != null and Vector2(missed.global_position.x - actor.global_position.x,
		missed.global_position.z - actor.global_position.z).length() < 0.05, "and says Miss beside the one who missed")
	await until_idle(actor)
	await until_idle(orc)
	# A block, and somebody stepping in to take a blow: the one it met parries.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "parry", "actor": "you",
		"target": "a burly orc", "detail": "block"})
	check(not doing(orc, "parry"), "the parry waits for the swing: %s" % orc.actions.acting)
	await impact(director)
	check(orc.actions.acting == "parry", "a blocked blow is parried: %s" % orc.actions.acting)
	check("Block" in words_of(director), "and says it was a block")
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "parry", "actor": "a burly orc",
		"target": "a tall man", "detail": "intercept"})
	await impact(director)
	check(man.actions.acting == "parry", "whoever intercepts a blow parries it: %s" % man.actions.acting)
	await until_idle(actor)
	await until_idle(orc)
	await until_idle(man)
	# The swing that opens a fight is a swing only: nobody is hit by it yet.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt",
		"actor": "you", "target": "a tall man", "verb": "pound"})
	check(actor.has_action("attack"), "the body of `actor` has the clip attack")
	check(actor.actions.acting.begins_with("attack"), "the approach swings")
	check(man.actions.acting != "hit_body" and orc.actions.acting != "hit_body", "and hits nobody")
	await until_idle(actor)
	# No opponent and a name that finds nobody: the player still swings, and the words float by them.
	vitals.receive("Char.Vitals", {"opponent": null})
	for child: Node in director.get_children():
		if child is FloatingText:
			child.queue_free()
	await process_frame
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
		"target": "a clump of roots", "verb": "pound", "part": "tip", "severity": "hard"})
	check(actor.has_action("attack"), "the body of `actor` has the clip attack")
	check(actor.actions.acting.begins_with("attack"), "the player swings at nobody found")
	await impact(director)
	check("Hard!" in words_of(director), "and the blow's words still float: %s" % str(words_of(director)))
	await end_fight(room)

# -- FIX.16 step 1: what MMapper already parses, animated -----------------------------------------
# A spell hit released rather than swung; a tickle a flinch and a shatter a stagger with larger
# words; bash and backstab facing and lunging, the player's own bash at the opponent when its target
# finds nobody; a balk, a fall off a climb and a throw from the saddle; "Dead" and a notice; words
# beside an attacker whose defender is unknown, and a look-alike for a line whose two names find one
# figure. The routing counts are in feed_checks().

## Whether the figure is playing `action` now or has it waiting.
func doing(view: EntityView, action: String) -> bool:
	return view.actions.acting == action or view.actions.queue.any(func(next: Dictionary) -> bool: return str(next["action"]) == action)

## The blow's timing and who is who (docs/current/session-and-protocol.md, "The blow's timing"): fighters turn to each other when
## Room.Chars says they fight; of two look-alikes the one `fighting` links is the one meant; and two blows in
## one packet, "A slashes B" and "B slashes A", play as an exchange -- A swings, B takes it at the impact, B
## swings cutting its flinch short, A takes it.
func exchange_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man", "a burly orc"])
	var chars: RoomChars = room["chars"]
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	var twin: EntityView = occupants.views[12]
	var everyone: Array = [actor, orc, man, twin]
	await all_idle(everyone)

	chars.apply_update({"id": 11, "fighting": 12})
	chars.apply_update({"id": 12, "fighting": "a tall man"})
	await all_idle(everyone)
	await create_timer(EntityView.TURN_SECONDS + 0.1).timeout
	check(facing(man, twin) > 0.95 and facing(twin, man) > 0.95,
		"fighters face each other once engaged: %.2f, %.2f" % [facing(man, twin), facing(twin, man)])
	# A relayout walking them elsewhere leaves them facing their opponent, not the player.
	occupants.walk_to(twin, twin.position + Vector3(0.6, 0.0, 0.0))
	await create_timer(RoomOccupants.WALK_SECONDS + EntityView.TURN_SECONDS + 0.15).timeout
	check(facing(twin, man) > 0.95, "and after walking to a new place: %.2f" % facing(twin, man))

	# Two blows in one frame. Of the two burly orcs, the one the man fights is meant both times.
	var seen: Array[String] = []
	var was: Dictionary = {}
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man",
		"target": "a burly orc", "verb": "slash", "part": "body", "severity": "hard"})
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a burly orc",
		"target": "a tall man", "verb": "pierce", "part": "body", "severity": "hard"})
	var names: Dictionary = {"man": man, "twin": twin, "orc": orc}
	var limit: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < limit:
		for who: String in names:
			var acting: String = (names[who] as EntityView).actions.acting
			if acting != str(was.get(who, "")):
				was[who] = acting
				if not acting.is_empty():
					seen.append("%s %s" % [who, "swing" if acting.begins_with("attack") else acting])
		if not CombatBlows.pending(director) and "man hit_body" in seen:
			break
		await process_frame
	var order: Array[int] = []
	for step: String in ["man swing", "twin hit_body", "twin swing", "man hit_body"]:
		order.append(seen.find(step))
	check(not -1 in order and order[0] < order[1] and order[1] < order[2] and order[2] < order[3],
		"an exchange in one packet plays in order -- swing, hit, swing, hit: %s" % str(seen))
	check(not seen.any(func(step: String) -> bool: return step.begins_with("orc")),
		"and the look-alike nobody fights takes no part: %s" % str(seen))
	await all_idle(everyone)
	await impact(director)

	# Two same-named orcs, the second attacking the player: the second swings.
	chars.apply_update({"id": 10, "fighting": null})
	chars.apply_update({"id": 11, "fighting": null})
	chars.apply_update({"id": 12, "fighting": "you"})
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "A burly orc",
		"target": "you", "verb": "pierce", "part": "body", "severity": "hard"})
	check(twin.actions.acting.begins_with("attack") and not orc.actions.acting.begins_with("attack"),
		"of two look-alikes, the one fighting the player swings: %s / %s" % [twin.actions.acting, orc.actions.acting])
	await impact(director)
	check(actor.has_action("hit_body"), "the body of `actor` has the clip hit_body")
	check(doing(actor, "hit_body"), "and the player takes it")
	await all_idle(everyone)

	# Held in a swing past impact_seconds(): the reaction of a queued swing's blow waits for it too.
	check(man.actions.impact_seconds("attack") > 0.1 and man.actions.impact_seconds("nothing") == EntityView.IMPACT_FALLBACK,
		"impact_seconds() is a share of the swing, a fallback without one")
	await end_fight(room)

## The blow's weight by MUME's words (CombatBlows.blow_weight()) and the reaction it calls for.
func weight_word_checks() -> void:
	var cases: Array = [[{"quality": "barely", "effect": "tickle"}, 0.1, "flinch"], [{}, 0.4, "hit_body"],
		[{"severity": "hard"}, 0.55, "hit_body"], [{"severity": "very hard"}, 0.7, "stagger"],
		[{"severity": "extremely hard"}, 0.85, "stagger"], [{"quality": "savagely"}, 0.85, "stagger"],
		[{"severity": "incredibly hard"}, 0.95, "reel"], [{"severity": "extremely hard", "effect": "shatter"}, 1.0, "reel"],
		[{"quality": "lightly", "part": "head"}, 0.25, "hit_head"]]
	for case: Array in cases:
		var event: Dictionary = {"kind": "blow", "outcome": "hit", "part": "body"}
		event.merge(case[0], true)
		check(is_equal_approx(CombatBlows.blow_weight(event), float(case[1])),
			"%s weighs %.2f: %.2f" % [str(case[0]), case[1], CombatBlows.blow_weight(event)])
		check(CombatBlows.hit_reaction(event) == str(case[2]),
			"%s calls for %s: %s" % [str(case[0]), case[2], CombatBlows.hit_reaction(event)])

## Until what waits of the blows -- the defender's answer at the swing's impact, a blow staggered behind
## another (CombatBlows.later()) -- has played, for at most `seconds`.
func impact(director: CombatDirector, seconds: float = 3.0) -> void:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while CombatBlows.pending(director) and Time.get_ticks_msec() < limit:
		await process_frame
	await process_frame

## How squarely `view` faces `other`: 1 straight at it.
func facing(view: EntityView, other: EntityView) -> float:
	var towards: Vector3 = other.global_position - view.global_position
	towards.y = 0.0
	var ahead: Vector3 = view.global_transform.basis.z
	ahead.y = 0.0
	return ahead.normalized().dot(towards.normalized())

## The floating words in the director's care saying exactly `words`, or null.
func text_of(director: CombatDirector, words: String) -> FloatingText:
	for child: Node in director.get_children():
		if child is FloatingText and not child.is_queued_for_deletion() and (child as FloatingText).label.text == words:
			return child
	return null

func clear_words(director: CombatDirector) -> void:
	for child: Node in director.get_children():
		if child is FloatingText:
			child.queue_free()
	await process_frame

func until_acting(view: EntityView, action: String, seconds: float = 3.0) -> void:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < limit and view.actions.acting != action:
		await process_frame

func cast_end_checks(feed: CombatFeed, actor: EntityView, man: EntityView) -> void:
	check(Spells.aim_of("armour") == Spells.SELF and Spells.aim_of("fireball") == Spells.TARGET
		and Spells.aim_of("earthquake") == Spells.AREA, "the spell table says what each spell is thrown at")
	await create_timer(CombatBlows.RELEASE_WINDOW).timeout
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "a tall man"})
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "a tall man", "detail": "armour"})
	check(doing(man, "cast_break") and not doing(man, "cast_release"),
		"a self spell is not thrown: the cast pose goes straight to the exit: %s" % man.actions.acting)
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "shield"})
	check(doing(actor, "cast_break") and not doing(actor, "cast_release") and not actor.casting,
		"the player's own self spell is let go at its effect, without a throw: %s" % actor.actions.acting)
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "a tall man"})
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "broken", "actor": "a tall man"})
	check(doing(man, "cast_lost"), "lost concentration shakes the head: %s" % man.actions.acting)
	await until_acting(man, "cast_break")
	check(man.actions.acting == "cast_break", "then lets the cast go: %s" % man.actions.acting)
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "a tall man"})
	await until_idle(man)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "broken", "actor": "a tall man", "detail": "backfire"})
	check(doing(man, "cast_struck"), "a backfire strikes the chest: %s" % man.actions.acting)
	await until_acting(man, "cast_break")
	check(man.actions.acting == "cast_break", "then lets the cast go: %s" % man.actions.acting)
	await until_idle(man)

func all_idle(views: Array) -> void:
	for view: EntityView in views:
		await until_idle(view)

func fix16_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man", "a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	var twin: EntityView = occupants.views[12]
	var everyone: Array = [actor, orc, man, twin]
	vitals.receive("Char.Vitals", {"opponent": "a burly orc"})
	await all_idle(everyone)

	# A spell that hits is released, not swung, and released once though the cast's own end follows.
	check(actor.has_action("cast_release"), "the player's body can release a spell")
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	await until_idle(actor)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
		"target": "a burly orc", "verb": "strike", "detail": "magic missile"})
	check(doing(actor, "cast_release") and not doing(actor, "attack") and not actor.casting,
		"the player's magic missile is released, not swung: %s" % actor.actions.acting)
	await impact(director)
	check(doing(orc, "hit_body"), "and its target is hit: %s" % orc.actions.acting)
	check("Magic missile" in words_of(director), "and the spell is named: %s" % str(words_of(director)))
	var waiting: int = actor.actions.queue.size()
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "you", "text": ""})
	check(actor.actions.queue.size() == waiting and not director._casts.has(actor.get_instance_id()),
		"and the cast's own end straight after does not release it again")
	await all_idle(everyone)
	# Burning hands, which MMapper reads with no detail: somebody else's, on the player.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man",
		"target": "you", "verb": "burn"})
	await impact(director)
	check(man.has_action("cast_release"), "the body of `man` has the clip cast_release")
	check(doing(man, "cast_release"),
		"burning hands is released too: %s" % man.actions.acting)
	check(not doing(man, "attack") and not doing(man, "attack_unarmed"), "and not swung")
	check("Burning hands" in words_of(director), "and named: %s" % str(words_of(director)))
	await until_acting(man, "cast_break")
	check(man.actions.acting == "cast_break", "the release ends in the cast's exit: %s" % man.actions.acting)
	await all_idle(everyone)
	await cast_end_checks(feed, actor, man)
	await all_idle(everyone)

	# A tickle is a short flinch, in smaller words; a shatter a stagger, in larger ones, and short too.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
		"target": "a burly orc", "verb": "pound", "part": "body", "quality": "barely", "effect": "tickle"})
	await impact(director)
	check(orc.has_action("flinch"), "the body of `orc` has the clip flinch")
	check(doing(orc, "flinch"), "a tickle flinches: %s" % orc.actions.acting)
	check(orc.actions.acting_until - Time.get_ticks_msec() / 1000.0 < 0.4, "briefly")
	var small: FloatingText = text_of(director, "Barely and tickles it!")
	check(small != null and small.size < 1.0, "in smaller words")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you",
		"target": "a burly orc", "verb": "pound", "part": "left arm", "severity": "extremely hard",
		"effect": "shatter"})
	await impact(director)
	check(orc.has_action("reel"), "the body of `orc` has the clip reel")
	check(doing(orc, "reel"), "a shatter reels: %s" % orc.actions.acting)
	check(orc.actions.acting != "knockdown" and orc.target() == "idle", "on its feet, not knocked down")
	check(orc.actions.acting_until - Time.get_ticks_msec() / 1000.0 < 0.9,
		"and short, so the blows behind it do not go stale: %.2f" % (orc.actions.acting_until - Time.get_ticks_msec() / 1000.0))
	var large: FloatingText = text_of(director, "Extremely hard and shatters it!")
	check(large != null and large.size > 1.0, "in larger words")
	await all_idle(everyone)

	# Somebody else's blow at somebody not in the room: the words float beside the attacker.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man",
		"target": "*Nobody Here*", "verb": "slash", "severity": "hard"})
	await impact(director)
	var beside: FloatingText = text_of(director, "Hard!")
	check(beside != null, "another's blow at an unknown defender still says its words")
	if beside != null:
		var off: Vector2 = Vector2(beside.global_position.x - man.global_position.x,
			beside.global_position.z - man.global_position.z)
		check(off.length() < 0.05, "beside the attacker: %s" % str(off))
	await all_idle(everyone)
	# Two names finding one figure: the one struck is the other look-alike, not the attacker.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a burly orc",
		"target": "a burly orc", "verb": "pierce", "part": "body"})
	await impact(director)
	check(doing(twin, "hit_body"), "the second of two look-alikes takes the blow: %s" % twin.actions.acting)
	check(not doing(orc, "hit_body"), "and the first does not hit itself: %s" % orc.actions.acting)
	await all_idle(everyone)

	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "actor": "a tall man", "target": "you"})
	check(man.has_action("stab"), "the body of `man` has the clip stab")
	await create_timer(SkillActs.RUSH_SECONDS + 0.1).timeout
	check(doing(man, "stab"), "a backstab lunges: %s" % man.actions.acting)
	await impact(director)
	await create_timer(EntityView.TURN_SECONDS + 0.05).timeout
	check(facing(man, actor) > 0.9 and facing(actor, man) > 0.9,
		"and the two face each other: %.2f, %.2f" % [facing(man, actor), facing(actor, man)])
	await all_idle(everyone)

	# A failed flight panics, with no hit clip.
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "failed", "actor": "you"})
	check(actor.actions.acting == "panic", "a failed flight panics: %s" % actor.actions.acting)
	await all_idle(everyone)

	# A failed climb falls, and gets up again without a word from MUME.
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "climb-failed"})
	check(actor.target() == "bashed", "a failed climb falls: %s" % actor.target())
	await create_timer(CombatDirector.CLIMB_FALL_SECONDS + 0.3).timeout
	check(actor.target() == "idle", "and gets up again: %s" % actor.target())
	await all_idle(everyone)

	# Thrown by the mount: out of the saddle and on the ground.
	actor.saddle.set_mounted(man)
	check(actor.target() == "ride", "the player rides")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "thrown", "target": "a tall man"})
	check(actor.saddle.mount == null and actor.target() == "bashed",
		"thrown, the rider is unseated onto the ground: %s" % actor.target())
	# The user, 2026-12-04: "Char does not stand up after zblam. Stands up after some 15 seconds probably, while you can
	# move much much earlier": up on its own, with no further Char.Vitals message.
	await create_timer(CombatDirector.CLIMB_FALL_SECONDS + 0.3).timeout
	check(actor.target() == "idle", "and gets up again soon, with no word from Char.Vitals: %s" % actor.target())
	await all_idle(everyone)
	# A bash's knockdown too ends on its own after BASH_HOLD_SECONDS, unless Char.Vitals says bashed.
	director.knock_down_actor()
	await create_timer(CombatDirector.BASH_HOLD_SECONDS + 0.3).timeout
	check(actor.target() == "idle", "a knockdown ends on its own while MUME calls the player standing: %s" % actor.target())
	await all_idle(everyone)

	# The player's own bash at a name that finds nobody is at the opponent: face, lunge, floor.
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "you", "target": "the burly orc warrior"})
	check(doing(actor, "lunge"), "the player's bash lunges: %s" % actor.actions.acting)
	check(orc.target() == "bashed" and twin.target() != "bashed", "and floors the opponent, not a look-alike")
	await create_timer(EntityView.TURN_SECONDS + 0.15).timeout
	check(facing(actor, orc) > 0.9 and facing(orc, actor) > 0.9,
		"and the two face each other: %.2f, %.2f" % [facing(actor, orc), facing(orc, actor)])
	await all_idle(everyone)

	# Death: "Dead" over the figure, larger, and a notice; the player's own too.
	var told: Array[String] = []
	director.notice.connect(func(text: String, _kind: String) -> void: told.append(text))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "a tall man"})
	var dead: FloatingText = text_of(director, "Dead")
	check(dead != null and dead.size > 1.0, "a death says Dead, large")
	check(told.has("A tall man is dead."), "and tells the transcript: %s" % str(told))
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "you"})
	check(told.has("You are dead."), "the player's own death too: %s" % str(told))
	# A death cry heard from the next room names nobody: said, and no figure here goes down.
	var standing: int = 0
	for view: EntityView in (room["occupants"] as RoomOccupants).views.values():
		standing += 0 if view.is_down() else 1
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "", "detail": "south", "text": "You hear a death cry from the south."})
	var still: int = 0
	for view: EntityView in (room["occupants"] as RoomOccupants).views.values():
		still += 0 if view.is_down() else 1
	check(told.has("A death cry from the south.") and still == standing, "a death cry from the south is said, and fells nobody here: %s" % str(told))
	await end_fight(room)

# -- FIX.16 step 2: the events MMapper added -------------------------------------------------------
# The tunic's shimmer, the spells with no caster or no target and the earthquake's shake, the
# openings (keep-at-bay, armour-gap, fumble), somebody else's failed flight and recovery from a bash,
# the player falling and dazed, the affects washing a figure and kept on it, and the harmful states'
# lasting tint, drips and hold. The feed's routing and its count of what it does not route first.

func fix16_step2_feed_checks() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var affects: Array = []
	var harms: Array = []
	var selves: Array = []
	var downs: Array = []
	var blows: Array = []
	feed.affect.connect(func(who: String, effect: String, phase: String, _e: Dictionary) -> void:
		affects.append([who, effect, phase]))
	feed.afflicted.connect(func(who: String, state: String, _e: Dictionary) -> void: harms.append([who, state]))
	feed.self_changed.connect(func(e: Dictionary) -> void: selves.append(str(e["phase"])))
	feed.condition.connect(func(e: Dictionary) -> void: downs.append(e))
	feed.blow.connect(func(e: Dictionary) -> void: blows.append(e))
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"up","actor":"you","detail":"armour"}')
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"up","actor":"a tall man","detail":"heal"}')
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"refresh","actor":"you","detail":"bless"}')
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"down","detail":"blind"}')
	link.receive('MMapper.Combat.Event {"kind":"condition","actor":"a burly orc","detail":"poisoned"}')
	link.receive('MMapper.Combat.Event {"kind":"condition","detail":"entangled"}')
	link.receive('MMapper.Combat.Event {"kind":"self","phase":"fell","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"dodge","actor":"a mother eagle","target":"you","detail":"shimmer","effect":"ebony tunic"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"parry","phase":"attempt","actor":"you","target":"x","detail":"keep-at-bay"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","phase":"attempt","actor":"x","target":"you","detail":"armour-gap"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","verb":"hit","actor":"x","target":"x","detail":"fumble"}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","detail":"earthquake"}')
	check(feed.unrouted == 0, "the new events are all routed: %d unrouted" % feed.unrouted)
	check(affects == [["you", "armour", "up"], ["a tall man", "heal", "up"], ["you", "bless", "refresh"],
		["you", "blind", "down"]], "affects are decoded, 'you' where the line names nobody: %s" % str(affects))
	check(harms == [["a burly orc", "poisoned"], ["you", "entangled"]] and downs.is_empty(),
		"a harmful state is afflicted, not a condition that puts the figure down: %s" % str(harms))
	check(selves == ["fell"], "the player falling is routed: %s" % str(selves))
	check(blows.size() == 5, "the new blows go on as blows: %d" % blows.size())
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"somethingnew","actor":"you","detail":"armour"}')
	check(feed.unrouted == 1 and affects.size() == 4, "an unknown affect phase is counted and not sent")
	link.receive('MMapper.Combat.Event {"kind":"affect","phase":"up","actor":"you","detail":"somethingnew"}')
	check(feed.unrouted == 2 and affects.size() == 5, "an unknown effect is counted and still sent")
	feed.free()
	link.free()

## Each mesh of the figure's body with the overlay it has now.
func overlays_of(view: EntityView) -> Array:
	var kept: Array = []
	for node: Node in view.model.find_children("*", "MeshInstance3D", true, false):
		kept.append([node, (node as MeshInstance3D).material_overlay])
	return kept

func overlays_back(kept: Array) -> bool:
	for entry: Array in kept:
		if (entry[0] as MeshInstance3D).material_overlay != entry[1]:
			return false
	return true

func fix16_step2_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man", "a burly orc"])
	var actor: EntityView = room["actor"]
	var vitals: CharVitals = room["vitals"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	var twin: EntityView = occupants.views[12]
	var everyone: Array = [actor, orc, man, twin]
	var quakes: Array[float] = []
	director.quake.connect(func(strength: float) -> void: quakes.append(strength))
	var told: Array[String] = []
	director.notice.connect(func(text: String, _kind: String) -> void: told.append(text))
	vitals.receive("Char.Vitals", {"opponent": "a burly orc"})
	await all_idle(everyone)
	var own_overlays: Array = overlays_of(actor)
	check(not own_overlays.is_empty(), "the player's body has meshes to wash")

	# The tunic: the one it saved dodges, washes silver briefly, and "Shimmer" floats; all put back after.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "dodge", "actor": "a burly orc",
		"target": "you", "detail": "shimmer", "effect": "ebony tunic"})
	await impact(director)
	check(doing(actor, "dodge"), "a shimmering tunic dodges: %s" % actor.actions.acting)
	check("Shimmer" in words_of(director), "and says Shimmer: %s" % str(words_of(director)))
	await create_timer(0.08).timeout
	check(actor.marks.pulsing() and actor.marks.overlaid(), "and washes the figure")
	check(actor.marks.overlay_colour().a <= 0.35, "restrained: %.2f" % actor.marks.overlay_colour().a)
	await create_timer(0.6).timeout
	check(not actor.marks.overlaid() and overlays_back(own_overlays), "then the body is exactly as it was")
	await all_idle(everyone)
	# Somebody else's, turning aside the swing that opens a fight: "engage", phase attempt.
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "dodge", "phase": "attempt",
		"actor": "a burly orc", "target": "a tall man", "verb": "engage", "detail": "shimmer", "effect": "tunic"})
	await impact(director)
	check(doing(man, "dodge") and man.marks.pulsing(), "an opening turned aside by a tunic dodges too: %s" % man.actions.acting)
	await all_idle(everyone)

	# The new spells are spells; a spell with no caster makes only its target react.
	for spell: String in ["smother", "dispel evil", "harm", "shocking grasp", "chill touch"]:
		check(spell in CombatDirector.SPELLS, "%s is a spell" % spell)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "target": "you", "detail": "earthquake",
		"text": "Some debris falls on you from above."})
	await impact(director)
	check(doing(actor, "hit_body"), "debris hits the player: %s" % actor.actions.acting)
	for view: EntityView in [orc, man, twin]:
		check(view.actions.acting.is_empty(), "and nobody else moves: %s" % view.actions.acting)
	check(quakes.is_empty(), "a spell that struck somebody does not shake the view")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man", "target": "you",
		"detail": "smother"})
	check(man.has_action("cast_release"), "the body of `man` has the clip cast_release")
	check(doing(man, "cast_release"), "smother is released: %s" % man.actions.acting)
	check(not doing(man, "attack") and not doing(man, "attack_unarmed"), "and not swung")
	await all_idle(everyone)

	# The earthquake: the view shakes and everyone standing totters, the caster excepted.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man",
		"detail": "earthquake"})
	check(quakes == [CombatDirector.QUAKE], "an earthquake here shakes the view: %s" % str(quakes))
	for view: EntityView in [actor, orc, twin]:
		check(doing(view, "totter"), "everyone standing totters: %s" % view.actions.acting)
	check(not doing(man, "totter"), "but not the caster: %s" % man.actions.acting)
	check("Earthquake" in words_of(director), "and it is named")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "detail": "earthquake",
		"text": "The earth trembles and shivers."})
	check(quakes == [CombatDirector.QUAKE, CombatDirector.QUAKE_FAR] and CombatDirector.QUAKE_FAR < CombatDirector.QUAKE,
		"one felt from nearby shakes it faintly: %s" % str(quakes))
	for view: EntityView in everyone:
		check(view.actions.acting.is_empty(), "and nobody totters: %s" % view.actions.acting)
	await all_idle(everyone)

	# Openings: held off, got through, a gap in the armour, a fumble.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "parry", "phase": "attempt", "actor": "you",
		"target": "a burly orc", "detail": "keep-at-bay"})
	check(doing(actor, "stumble") and doing(orc, "parry"), "kept at bay: the player balks, the orc parries: %s, %s"
		% [actor.actions.acting, orc.actions.acting])
	check("Kept at bay" in words_of(director), "and says so")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt", "actor": "a burly orc",
		"target": "you", "detail": "keep-at-bay"})
	check(doing(orc, "attack") or doing(orc, "attack_unarmed"), "getting through swings: %s" % orc.actions.acting)
	check(actor.has_action("flinch"), "the body of `actor` has the clip flinch")
	check(doing(actor, "flinch"), "and the one who tried flinches: %s" % actor.actions.acting)
	check("Got through" in words_of(director), "and says so")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt", "actor": "a tall man",
		"target": "you", "detail": "armour-gap"})
	check(doing(man, "attack") or doing(man, "attack_unarmed"), "a called shot swings: %s" % man.actions.acting)
	check(not doing(actor, "hit_body") and not doing(actor, "hit_head"), "and hits nobody yet")
	check("Armour gap!" in words_of(director), "and says what it was")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "verb": "hit", "actor": "a tall man",
		"target": "a tall man", "detail": "fumble"})
	check(man.has_action("flinch"), "the body of `man` has the clip flinch")
	check(doing(man, "flinch"), "a fumble flinches at itself: %s" % man.actions.acting)
	for view: EntityView in [actor, orc, twin]:
		check(not doing(view, "hit_body") and not doing(view, "hit_head"), "and hits nobody else")
	check("Fumble!" in words_of(director), "and says Fumble")
	await all_idle(everyone)

	# Somebody else failing to flee panics, without telling the transcript the player is stuck.
	told.clear()
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "failed", "actor": "a tall man"})
	check(man.actions.acting == "panic", "another's failed flight panics: %s" % man.actions.acting)
	check(told.is_empty() and not "PANIC!" in words_of(director), "and is not the player's: %s" % str(told))
	await all_idle(everyone)

	# Somebody else getting over a bash gets up.
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "you", "target": "a tall man"})
	check(man.target() == "bashed", "the man is bashed")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "bash", "phase": "recovered", "target": "a tall man"})
	check(man.target() == "idle", "and gets up once he has recovered: %s" % man.target())
	await all_idle(everyone)

	# The player falls, and gets up on their own; stunned, dazed on the ground a while, then up.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "self", "phase": "fell", "actor": "you"})
	check(actor.target() == "bashed" and "Fell" in words_of(director), "the player falls: %s" % actor.target())
	await create_timer(CombatDirector.CLIMB_FALL_SECONDS + 0.3).timeout
	check(actor.target() == "idle", "and gets up again: %s" % actor.target())
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "self", "phase": "stunned", "actor": "you"})
	check(actor.target() == "down", "stunned lies dazed: %s" % actor.target())
	await create_timer(CombatDirector.STUN_SECONDS + 0.3).timeout
	check(actor.target() == "idle", "and gets up after a while: %s" % actor.target())
	await all_idle(everyone)

	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "armour"})
	check(actor.has_affect("armour") and actor.marks.pulsing(), "armour is kept on the player and washes it")
	check(words_of(director).is_empty(), "and not named: %s" % str(words_of(director)))
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "refresh", "actor": "a burly orc", "detail": "bless"})
	check(orc.has_affect("bless") and orc.marks.pulsing() and words_of(director).is_empty(),
		"a renewed bless on the orc, unworded: %s" % str(words_of(director)))
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "a tall man", "detail": "heal"})
	check(not man.has_affect("heal") and man.marks.pulsing(), "a heal washes the one healed and is not kept")
	var bless: Color = CombatStates.affect_colour("bless")
	var armour: Color = CombatStates.affect_colour("armour")
	check(bless.r > bless.b and armour.b > armour.r and CombatStates.affect_colour("strength").r > 0.7
		and CombatStates.affect_colour("heal").g > 0.7, "gold bless, blue-white armour, red strength, green heal")
	for effect: String in CombatFeed.AFFECTS:
		check(CombatStates.affect_colour(effect).a <= 0.35, "%s is restrained" % effect)
	await create_timer(0.7).timeout
	check(actor.marks.overlaid() and actor.marks.layer() == actor.marks.shell_material(),
		"the wash passes and leaves only armour's shell on the body")
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "down", "actor": "you", "detail": "armour"})
	check(not actor.has_affect("armour") and actor.marks.pulsing() and "Armour fades" in words_of(director),
		"armour wearing off is forgotten, and fades: %s" % str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "up", "actor": "you", "detail": "bless"})
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "down", "actor": "you", "detail": "bless"})
	check(words_of(director).is_empty(), "a bless wearing off says nothing: %s" % str(words_of(director)))
	await create_timer(CombatDirector.AFFECT_FADE_SECONDS + 0.3).timeout
	check(not actor.marks.overlaid() and overlays_back(own_overlays), "and leaves the body as it was")

	# Harmful states: a lasting tint until MUME says they ended, drips, a hold.
	feed.receive("MMapper.Combat.Event", {"kind": "condition", "actor": "you", "detail": "blind"})
	await create_timer(1.0).timeout
	var dark: Color = actor.marks.overlay_colour()
	check(actor.has_affect("blind") and actor.marks.overlaid(), "blind stays on the player")
	check(dark.v < 0.2 and dark.a > 0.1 and dark.a <= 0.3, "a slight darkening: %s" % str(dark))
	feed.receive("MMapper.Combat.Event", {"kind": "condition", "actor": "a burly orc", "detail": "poisoned"})
	var green: Color = orc.marks.overlay_colour()
	check(orc.marks.overlaid() and green.g > green.r and green.g > green.b and green.a <= 0.3, "poison tints green: %s" % str(green))
	feed.receive("MMapper.Combat.Event", {"kind": "condition", "actor": "a tall man", "detail": "bleeding"})
	check(man.has_affect("bleeding") and not man.marks.overlaid(), "bleeding has no tint")
	man.marks.bleed_at = 0.001
	await settle_scene()
	var drip: Node = man.find_child("Drip", false, false)
	check(drip != null, "but drips")
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "down", "actor": "a tall man", "detail": "bleeding"})
	await create_timer(1.2).timeout
	check(not is_instance_valid(drip) or drip.is_queued_for_deletion(), "a drop is gone once it has fallen")
	check(man.find_child("Drip", false, false) == null, "and no more fall once it stopped")
	feed.receive("MMapper.Combat.Event", {"kind": "condition", "actor": "you", "detail": "entangled"})
	check(not actor.actions.act("attack") and not actor.actions.act("dodge"), "entangled, the player neither swings nor dodges")
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc",
		"verb": "pound", "part": "body"})
	check(not doing(actor, "attack") and not doing(actor, "attack_unarmed"), "not even on a blow's line")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "down", "actor": "you", "detail": "entangled"})
	check(not actor.has_affect("entangled") and actor.actions.act("attack"), "free, the player swings again")
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "affect", "phase": "down", "actor": "you", "detail": "blind"})
	check(not actor.has_affect("blind") and not actor.marks.overlaid() and overlays_back(own_overlays),
		"sight back, the player's body is exactly as it was")
	# A death takes everything off.
	feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "a burly orc"})
	check(orc.affects.is_empty() and not orc.marks.overlaid(), "nothing lasts past death")
	check(feed.unrouted == 0, "nothing here fell through: %d" % feed.unrouted)
	await end_fight(room)

# -- FIX.16 step 3: attack refusals, disengage, the backstab set, rescue, assist, spell words ------
# The frames MMapper's TestCombatLines (killRefusedTest, rescueTest, assistTest, backstabSetTest,
# spellWordsTest) produce, routed here; none of them has been seen from a live MMapper yet.

func fix16_step3_feed_checks() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var attacks: Array = []
	var moves: Array = []
	var engaged: Array = []
	var flights: Array = []
	var disengaged: Array = []
	var stabs: Array = []
	var setups: Array = []
	var rescues: Array = []
	var assists: Array = []
	var casts: Array = []
	var selves: Array = []
	feed.attack_refused.connect(func(reason: String, wanted: String, _e: Dictionary) -> void:
		attacks.append([reason, wanted]))
	feed.move_refused.connect(func(reason: String, _o: String, _e: Dictionary) -> void: moves.append(reason))
	feed.refused.connect(func(e: Dictionary) -> void: engaged.append(e))
	feed.flee.connect(func(e: Dictionary) -> void: flights.append(e))
	feed.disengaged.connect(func(who: String, _e: Dictionary) -> void: disengaged.append(who))
	feed.backstab.connect(func(e: Dictionary) -> void: stabs.append(e))
	feed.backstab_setup.connect(func(phase: String, attacker: String, target: String, e: Dictionary) -> void:
		setups.append([phase, attacker, target, str(e.get("detail", ""))]))
	feed.rescue.connect(func(phase: String, rescuer: String, rescued: String, _e: Dictionary) -> void:
		rescues.append([phase, rescuer, rescued]))
	feed.assist.connect(func(phase: String, helper: String, ally: String, _e: Dictionary) -> void:
		assists.append([phase, helper, ally]))
	feed.cast.connect(func(e: Dictionary) -> void: casts.append(str(e.get("detail", ""))))
	feed.self_changed.connect(func(e: Dictionary) -> void: selves.append(str(e.get("detail", ""))))

	# The refusals of kill and hit: never a move, never the engaged refusal.
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"no-target","text":"Nobody here by that name."}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"no-target","target":"*orc*","text":"You don\'t see any *orc* here."}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"no-line-of-sight","text":"Alas! There was no clear line of sight to him!"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"no-space","text":"Alas! There is no fighting space left to reach him!"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"already-fighting","text":"You\'re already fighting!"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"melee","text":"Alas! You failed to reach him through the melee."}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"victim-gone","text":"Your victim has disappeared!"}')
	check(attacks == [["no-target", ""], ["no-target", "*orc*"], ["no-line-of-sight", ""], ["no-space", ""],
		["already-fighting", ""], ["melee", ""], ["victim-gone", ""]], "attack refusals are decoded: %s" % str(attacks))
	check(moves.is_empty() and engaged.is_empty(), "and are neither moves nor the engaged refusal")
	for reason: String in CombatFeed.ATTACK_REFUSALS:
		check(CombatFeed.refusal_words(reason).is_empty(), "%s has no move words" % reason)
	check(CombatFeed.attack_refusal_words("already-fighting").is_empty()
		and CombatFeed.attack_refusal_words("no-target") == "No one there", "attack refusal words")

	# Disengage: its own signal, not a flight.
	link.receive('MMapper.Combat.Event {"kind":"flee","phase":"disengaged","actor":"*an Orc*","text":"*an Orc* seems to avoid the fight."}')
	check(disengaged == ["*an Orc*"] and flights.is_empty(), "disengage is decoded apart from flee")

	# The backstab set: a landing stays on backstab, the rest goes to backstab_setup.
	link.receive('MMapper.Combat.Event {"kind":"backstab","actor":"you","target":"A hillman-warrior"}')
	link.receive('MMapper.Combat.Event {"kind":"backstab","phase":"attempt","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"backstab","phase":"attempt","actor":"An assassin","target":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"backstab","phase":"failed","actor":"you","detail":"sensed"}')
	link.receive('MMapper.Combat.Event {"kind":"backstab","phase":"refused","actor":"you","detail":"no-target"}')
	check(stabs.size() == 1 and str(stabs[0]["target"]) == "A hillman-warrior", "a landed backstab stays on backstab")
	check(setups == [["attempt", "you", "", ""], ["attempt", "An assassin", "you", ""], ["failed", "you", "", "sensed"],
		["refused", "you", "", "no-target"]], "the rest of the set is decoded: %s" % str(setups))

	# Rescue and assist.
	link.receive('MMapper.Combat.Event {"kind":"rescue","actor":"Kohrn","target":"Malantur"}')
	link.receive('MMapper.Combat.Event {"kind":"rescue","actor":"Glorizmaeg","target":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"rescue","phase":"failed","actor":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"rescue","phase":"refused","actor":"you","detail":"not-fighting"}')
	link.receive('MMapper.Combat.Event {"kind":"assist","actor":"A mother eagle","target":"you"}')
	link.receive('MMapper.Combat.Event {"kind":"assist","actor":"Tâcö","target":"Ugúlukk"}')
	link.receive('MMapper.Combat.Event {"kind":"assist","phase":"refused","actor":"you","detail":"no-target"}')
	check(rescues == [["", "Kohrn", "Malantur"], ["", "Glorizmaeg", "you"], ["failed", "you", ""], ["refused", "you", ""]],
		"rescues are decoded: %s" % str(rescues))
	check(assists == [["", "A mother eagle", "you"], ["", "Tâcö", "Ugúlukk"], ["refused", "you", ""]],
		"assists are decoded: %s" % str(assists))

	# A cast heard as gibberish arrives named; the earthquake's fall carries its cause.
	link.receive('MMapper.Combat.Event {"kind":"cast","phase":"done","actor":"*an Elf*","detail":"lightning bolt",' +
		'"text":"*an Elf* utters the words \'diesilla barh\'"}')
	link.receive('MMapper.Combat.Event {"kind":"self","phase":"fell","actor":"you","detail":"earthquake"}')
	check(casts == ["lightning bolt"] and selves == ["earthquake"], "a named cast and the quake's fall pass through")
	check(feed.unrouted == 0, "every new event is routed: %d unrouted" % feed.unrouted)
	link.receive('MMapper.Combat.Event {"kind":"rescue","phase":"somethingnew"}')
	link.receive('MMapper.Combat.Event {"kind":"assist","phase":"somethingnew"}')
	link.receive('MMapper.Combat.Event {"kind":"backstab","phase":"somethingnew"}')
	check(feed.unrouted == 3 and stabs.size() == 1, "unknown phases of the new kinds are counted, not routed")
	feed.free()
	link.free()

func fix16_step3_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	var everyone: Array = [actor, orc, man]
	var panel: Array[String] = []
	director.step_refused.connect(func(words: String) -> void: panel.append(words))
	await all_idle(everyone)

	# An attack refused: a few words, no stumble, nothing on the room panel's line.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "no-line-of-sight"})
	check(not doing(actor, "stumble"), "an attack refused does not stumble: %s" % actor.actions.acting)
	check("No line of sight" in words_of(director) and panel.is_empty(), "and says why beside the player only: %s"
		% str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "already-fighting"})
	check(words_of(director).is_empty(), "a second kill in a fight shows nothing: %s" % str(words_of(director)))
	# The victim gone ends a cast held at them.
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "started", "actor": "you"})
	check(director._casts.has(actor.get_instance_id()), "the cast is held")
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "victim-gone"})
	check(not director._casts.has(actor.get_instance_id()), "and ends when the victim has gone")
	await all_idle(everyone)

	# Disengage lowers the guard, and says nothing.
	await clear_words(director)
	orc.set_engaged(true)
	feed.receive("MMapper.Combat.Event", {"kind": "flee", "phase": "disengaged", "actor": "a burly orc"})
	check(not orc.engaged and words_of(director).is_empty(), "disengage lowers the guard quietly")

	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "phase": "attempt", "actor": "a tall man", "target": "you"})
	check("Sneaks" in words_of(director) and director.acts.skill_of(man) == SkillActs.BACKSTAB, "sneaking behind is a word and a stalk: %s"
		% str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "phase": "attempt", "actor": "you"})
	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "phase": "refused", "actor": "you", "detail": "weapon"})
	check(words_of(director).is_empty(), "the player's own start and a refusal show nothing")
	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "phase": "failed", "actor": "you", "detail": "caught"})
	check("Caught" in words_of(director), "a noticed backstab says so")
	await all_idle(everyone)

	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "rescue", "actor": "a tall man", "target": "you"})
	check(actor.has_action("dodge"), "the body of `actor` has the clip dodge")
	check(doing(actor, "dodge"), "the rescued steps back: %s" % actor.actions.acting)
	check("Rescue" in words_of(director), "and the rescuer is named")
	check(occupants.line.is_hit(11) and not occupants.line.is_hit(RoomChars.PLAYER), "the rescuer takes the front, the rescued player is behind")
	var from_orc: Vector3 = occupants.stand_point(10, occupants.mob_of(10))
	check(occupants.stand_point(11, occupants.mob_of(11)).distance_to(from_orc) < occupants.viewer.distance_to(from_orc),
		"the rescuer stands between the player and the orc")
	await all_idle(everyone)
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "rescue", "phase": "failed", "actor": "you"})
	check("Rescue failed" in words_of(director), "a failed rescue says so")

	# Assist: named only when somebody joins the player's own fight.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "assist", "actor": "a tall man", "target": "a burly orc"})
	check(words_of(director).is_empty(), "somebody else's assist shows nothing")
	feed.receive("MMapper.Combat.Event", {"kind": "assist", "actor": "a tall man", "target": "you"})
	check("Assists" in words_of(director), "joining the player's fight is named")

	# A cast heard as gibberish floats its spell's name.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "a burly orc", "detail": "lightning bolt"})
	check("'lightning bolt'" in words_of(director), "the named cast floats: %s" % str(words_of(director)))
	check(feed.unrouted == 0, "nothing here fell through: %d" % feed.unrouted)
	await all_idle(everyone)
	await end_fight(room)

## FIX.16's rest of step 3 and step 5: what a fight rules out, disengage's and cast's refusals, and a
## missile weapon made ready, as MMapper sends them (spec, MMapper.Combat.Event).
func fix16_rest_feed_checks() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var attacks: Array = []
	var disengages: Array = []
	var moves: Array = []
	var engaged: Array = []
	var casts: Array = []
	var cast_refusals: Array = []
	var readied: Array = []
	var blows: Array = []
	feed.attack_refused.connect(func(reason: String, wanted: String, _e: Dictionary) -> void:
		attacks.append([reason, wanted]))
	feed.disengage_refused.connect(func(reason: String, _e: Dictionary) -> void: disengages.append(reason))
	feed.move_refused.connect(func(reason: String, _o: String, _e: Dictionary) -> void: moves.append(reason))
	feed.refused.connect(func(e: Dictionary) -> void: engaged.append(e))
	feed.cast.connect(func(e: Dictionary) -> void: casts.append(e))
	feed.cast_refused.connect(func(reason: String, _e: Dictionary) -> void: cast_refusals.append(reason))
	feed.ranged_ready.connect(func(how: String, shooter: String, target: String, weapon: String, _e: Dictionary) -> void:
		readied.append([how, shooter, target, weapon]))
	feed.blow.connect(func(e: Dictionary) -> void: blows.append(e))

	# What a fight rules out, and a loaded crossbow: attack refusals, never a move.
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"while-fighting","text":"You can\'t do that while fighting."}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"already-standing","text":"Do you not consider fighting as standing?"}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"already-loaded","target":"crossbow","text":"But your crossbow is already loaded!"}')
	check(attacks == [["while-fighting", ""], ["already-standing", ""], ["already-loaded", "crossbow"]],
		"fight refusals are decoded: %s" % str(attacks))
	# Disengage's refusals: their own signal.
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"not-fighting","text":"You are not fighting."}')
	link.receive('MMapper.Combat.Event {"kind":"refused","actor":"you","detail":"nobody-fighting-you","text":"Nobody was fighting you."}')
	check(disengages == ["not-fighting", "nobody-fighting-you"], "disengage refusals are decoded: %s" % str(disengages))
	check(moves.is_empty() and engaged.is_empty(), "and none is a move or the engaged refusal")
	for reason: String in CombatFeed.DISENGAGE_REFUSALS:
		check(CombatFeed.refusal_words(reason).is_empty(), "%s has no move words" % reason)
	check(CombatFeed.attack_refusal_words("already-standing").is_empty()
		and CombatFeed.attack_refusal_words("already-loaded") == "Already loaded", "the new attack refusal words")

	# The framing refusals of cast go to cast_refused, not cast.
	link.receive('MMapper.Combat.Event {"kind":"cast","phase":"refused","actor":"you","detail":"no-target","text":"What should the spell be cast upon?"}')
	link.receive('MMapper.Combat.Event {"kind":"cast","phase":"refused","actor":"you","detail":"no-spells","text":"Try learning some spells first!"}')
	check(cast_refusals == ["no-target", "no-spells"] and casts.is_empty(), "cast refusals are decoded: %s" % str(cast_refusals))

	# A missile weapon made ready goes to ranged_ready, not blow; the shot stays a blow.
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","phase":"attempt","actor":"A dark orkish archer",' +
		'"target":"you","verb":"shoot","effect":"vicious bow","detail":"aim","text":"A dark orkish archer is aiming a vicious bow at you."}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","phase":"attempt","actor":"*Buford the Orc*",' +
		'"verb":"shoot","effect":"black horn shortbow","detail":"nock","text":"*Buford the Orc* nocks a missile in a black horn shortbow."}')
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","phase":"attempt","actor":"you",' +
		'"verb":"shoot","effect":"crossbow","detail":"load","text":"You load a metal-cased bolt into your crossbow."}')
	check(readied == [["aim", "A dark orkish archer", "you", "vicious bow"], ["nock", "*Buford the Orc*", "", "black horn shortbow"],
		["load", "you", "", "crossbow"]], "readied weapons are decoded: %s" % str(readied))
	check(blows.is_empty(), "and none is sent on blow")
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"hit","actor":"you","target":"the sage","verb":"shoot",' +
		'"part":"body","quality":"strongly","effect":"tickle","text":"You strongly shoot the sage (k)\'s body and tickle it."}')
	check(blows.size() == 1 and readied.size() == 3, "the shot itself is a blow")
	check(feed.unrouted == 0, "every new event is routed: %d unrouted" % feed.unrouted)
	feed.free()
	link.free()

func fix16_rest_checks() -> void:
	var room: Dictionary = await fight_room(["a dark orkish archer", "a tall man"])
	var actor: EntityView = room["actor"]
	var occupants: RoomOccupants = room["occupants"]
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var archer: EntityView = occupants.views[10]
	var man: EntityView = occupants.views[11]
	var everyone: Array = [actor, archer, man]
	var panel: Array[String] = []
	director.step_refused.connect(func(words: String) -> void: panel.append(words))
	await all_idle(everyone)

	# What a fight rules out: a word, no stumble, nothing on the room panel; "stand" in a fight nothing.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "while-fighting"})
	check(not doing(actor, "stumble") and panel.is_empty(), "while fighting does not stumble: %s" % actor.actions.acting)
	check("Not while fighting" in words_of(director), "and says so: %s" % str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "already-standing"})
	check(words_of(director).is_empty(), "stand typed in a fight shows nothing: %s" % str(words_of(director)))

	# Disengage refused: "Not fighting" for no fight; the ambiguous one shows nothing.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "nobody-fighting-you"})
	check(words_of(director).is_empty(), "nobody fighting you is a quiet stub: %s" % str(words_of(director)))
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "not-fighting"})
	check("Not fighting" in words_of(director) and panel.is_empty() and not doing(actor, "stumble"),
		"not fighting says so, beside the player only: %s" % str(words_of(director)))

	# Cast refused: the break, and the reason in words.
	await all_idle(everyone)
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "refused", "actor": "you", "detail": "no-target"})
	check("Cast at whom?" in words_of(director), "a cast with no target says so: %s" % str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "refused", "actor": "you", "detail": "no-spells"})
	check("No spells" in words_of(director), "a character without spells is told so: %s" % str(words_of(director)))
	await all_idle(everyone)

	# Aimed at: the archer turns to the player with "Aims" over them, and swings at nobody.
	await clear_words(director)
	archer.face_towards(Vector3(archer.global_position.z - actor.global_position.z, 0.0,
		actor.global_position.x - archer.global_position.x), 0.0)
	await create_timer(EntityView.TURN_SECONDS + 0.15).timeout
	check(facing(archer, actor) < 0.5, "the archer starts turned away: %.2f" % facing(archer, actor))
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt",
		"actor": "a dark orkish archer", "target": "you", "verb": "shoot", "effect": "vicious bow", "detail": "aim"})
	check("Aims" in words_of(director), "an archer aiming is named: %s" % str(words_of(director)))
	check(not doing(archer, "attack") and not doing(actor, "hit_body") and not doing(actor, "flinch"),
		"aiming is not a swing or a hit: %s / %s" % [archer.actions.acting, actor.actions.acting])
	await create_timer(EntityView.TURN_SECONDS + 0.15).timeout
	check(facing(archer, actor) > 0.9, "the archer faces the player: %.2f" % facing(archer, actor))

	# With the bow in hand (Room.Chars' weapon), the aim draws it and the shot draws and looses it, with
	# KayKit's bow clips where the body has them (every body on the library), the crossbow's otherwise.
	await all_idle(everyone)
	archer.weapons.set_weapon("a vicious bow")
	var bowed: bool = archer.has_action("aim_bow") and archer.has_action("shoot_bow")
	print("the archer's body has the bow's clips: %s" % bowed)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt",
		"actor": "a dark orkish archer", "target": "you", "verb": "shoot", "effect": "vicious bow", "detail": "aim"})
	check(archer.has_action("aim_bow" if bowed else "aim") and archer.has_action("shoot_bow" if bowed else "shoot"),
		"the archer's body has the clips it is to play")
	check(doing(archer, "aim_bow" if bowed else "aim"),
		"an archer aiming draws the bow: %s" % archer.actions.acting)
	await all_idle(everyone)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a dark orkish archer",
		"target": "you", "verb": "shoot", "part": "body", "effect": "vicious bow"})
	check(doing(archer, "shoot_bow" if bowed else "shoot"),
		"and its shot draws and looses it: %s" % archer.actions.acting)
	await all_idle(everyone)

	# Nocked from the room, and the player's own crossbow loaded; loaded again is refused.
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt",
		"actor": "a tall man", "verb": "shoot", "effect": "orkish shortbow", "detail": "nock"})
	check("Nocks" in words_of(director) and not doing(man, "attack"), "a bow nocked is a word: %s" % str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "phase": "attempt",
		"actor": "you", "verb": "shoot", "effect": "crossbow", "detail": "load"})
	check("Loaded" in words_of(director) and not doing(actor, "attack"), "the player's load is a word: %s"
		% str(words_of(director)))
	await clear_words(director)
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "already-loaded", "target": "crossbow"})
	check("Already loaded" in words_of(director) and not doing(actor, "stumble") and panel.is_empty(),
		"loading a loaded crossbow is refused in words: %s" % str(words_of(director)))
	check(feed.unrouted == 0, "nothing here fell through: %d" % feed.unrouted)
	await all_idle(everyone)
	await end_fight(room)

## The camera's fight: a room with an orc fighting the player, the orbit camera at 21 following the player, the director
## and the combat camera, closing in at once (its delay is checked in combat_timing_smoke's camera_delay_checks()). For
## camera_checks() and combat_timing_smoke's camera_timing_checks(); end_camera_fight() takes it down.
func camera_fight() -> Dictionary:
	var chars: RoomChars = room_of(["the one-eyed orc"])
	chars.occupants[10]["fighting"] = "you"
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	var actor := EntityView.new()
	root.add_child(actor)
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.follow(actor, true)
	rig.camera.size = 21.0
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	var in_fps: Array[bool] = [false]
	var camera := CombatCamera.new()
	root.add_child(camera)
	camera.bind(rig, director, actor, func() -> bool: return in_fps[0])
	# Camera delay: the checks below are about the framing itself, so it closes in at once here;
	# the wait before it does is checked at the end, in camera_delay_checks().
	camera.delay = 0.0
	await process_frame
	return {"chars": chars, "occupants": occupants, "actor": actor, "rig": rig, "vitals": vitals, "feed": feed,
		"director": director, "camera": camera, "in_fps": in_fps}

func end_camera_fight(fight: Dictionary) -> void:
	for key: String in ["camera", "director", "rig", "actor", "occupants"]:
		(fight[key] as Node).queue_free()
	for key: String in ["feed", "vitals", "chars"]:
		(fight[key] as Object).free()

## The camera closes in on a fight and hands the view back after it, keeps the player's own zoom and pan, goes back to a
## ghost, and leaves the first-person view alone (its shake, jolt and delay: combat_timing_smoke).
func camera_checks() -> void:
	var fight: Dictionary = await camera_fight()
	var actor: EntityView = fight["actor"]
	var rig: OrbitRig = fight["rig"]
	var vitals: CharVitals = fight["vitals"]
	var camera: CombatCamera = fight["camera"]
	var in_fps: Array[bool] = fight["in_fps"]

	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	check(camera.framing, "a fight starting closes the camera in")
	check(rig.follow_target != actor, "and follows the middle of the fight, not the player")
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	check(rig.camera.size < 21.0 and rig.camera.size >= CombatCamera.MIN_SIZE,
		"framed tighter than the explorer's close view: %.1f" % rig.camera.size)

	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(not camera.framing, "the fight ending lets go")
	check(rig.follow_target == actor, "and follows the player again")
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	check(is_equal_approx(rig.camera.size, 21.0), "back where it was: %.1f" % rig.camera.size)

	# Already closer than a fight's framing: a fight never zooms out.
	rig.camera.size = 9.0
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	check(rig.camera.size <= 9.0 + 0.01, "a close camera is not pulled back: %.1f" % rig.camera.size)
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout

	# The player zooming during a fight takes the camera; it is not snapped back afterwards.
	rig.camera.size = 21.0
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	rig.camera.size = 40.0
	await settle_scene()
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
	check(is_equal_approx(rig.camera.size, 40.0), "the player's own zoom is kept: %.1f" % rig.camera.size)
	check(rig.follow_target == actor and rig.follow_enabled,
		"and the camera follows the player again, not the spot where the fight was")

	# A pan during the fight: the view stays where the player took it, and the next step brings
	# the camera back to the player rather than to the fight's old middle.
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	rig.follow_enabled = false
	await settle_scene()
	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(rig.follow_target == actor and not rig.follow_enabled, "a pan is left where the player put it")
	rig.resume_follow()
	check(rig.follow_target == actor and rig.follow_enabled, "and walking on follows the player")

	# A fight begun while a ghost is out goes back to the ghost; one begun or ended during the fight
	# keeps the camera it took.
	var ghost := Node3D.new()
	root.add_child(ghost)
	rig.follow(ghost, true)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(rig.follow_target == ghost, "a fight seen from a ghost goes back to the ghost")
	rig.follow(actor, true)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	rig.follow(ghost)
	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(rig.follow_target == ghost, "a ghost sent out during the fight keeps the camera")
	# Hidden during the fight, with nothing retargeting the camera, the ghost is not gone back to.
	rig.follow(ghost, true)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	ghost.visible = false
	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(rig.follow_target == actor, "a ghost hidden during the fight leaves the camera to the player")
	ghost.visible = true
	# Brought back during the fight, the ghost has handed the camera to the player already.
	rig.follow(ghost, true)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	rig.follow(actor)
	vitals.receive("Char.Vitals", {"opponent": null})
	await settle_scene()
	check(rig.follow_target == actor, "a ghost brought back during the fight leaves the camera with the player")
	rig.follow(actor, true)
	ghost.queue_free()
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout

	# First person: the camera is the player's eyes, and is left alone.
	in_fps[0] = true
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await settle_scene()
	check(not camera.framing, "no framing in the first-person view")
	vitals.receive("Char.Vitals", {"opponent": null})
	in_fps[0] = false
	await settle_scene()
	await crowd_camera_checks(rig, vitals, camera)
	end_camera_fight(fight)
	await field_camera_checks()

const CROWDED: float = 0.6
const FIELD_EACH: int = 13

func on_screen(camera: CombatCamera, rig: OrbitRig) -> Rect2:
	var points: Array[Vector3] = camera.extents()
	var box := Rect2(rig.camera.unproject_position(points[0]), Vector2.ZERO)
	for point: Vector3 in points:
		box = box.expand(rig.camera.unproject_position(point))
	return box

func field_camera_checks() -> void:
	var fight := await camera_fight()
	var rig: OrbitRig = fight["rig"]
	var camera: CombatCamera = fight["camera"]
	var chars: RoomChars = fight["chars"]
	var occupants: RoomOccupants = fight["occupants"]
	occupants.line.sides = func(id: int) -> FightSides.Whose: return FightSides.Whose.ENEMYS if id >= 200 else FightSides.Whose.OURS
	rig.camera.h_offset = 0.0
	rig.camera.size = 40.0
	var sizes: Dictionary[int, float] = {}
	for each: int in [1, FIELD_EACH]:
		var people: Array[Dictionary] = []
		for index: int in range(each):
			people.append({"id": 100 + index, "name": "a soldier", "type": "npc", "position": "standing", "fighting": 200 + index % 2})
			people.append({"id": 200 + index, "name": "an orc", "type": "npc", "position": "standing", "fighting": 100 + index % 2})
		chars.apply_set(people)
		await create_timer(CombatCamera.EASE_SECONDS * 2.0 + 1.0).timeout
		check(camera.framing, "%d against %d: the lines are framed though the player hits nobody" % [each, each])
		var screen: Vector2 = root.get_visible_rect().size
		var box: Rect2 = on_screen(camera, rig)
		check(root.get_visible_rect().encloses(box), "%d against %d: nobody is cut off: %s of %s" % [each, each, box, screen])
		sizes[each] = rig.camera.size
		if each == FIELD_EACH:
			var share: float = maxf(box.size.x / screen.x, box.size.y / screen.y)
			check(share > 0.5, "%d against %d: the fight fills the picture: %s of %s" % [each, each, box.size, screen])
	check(sizes[1] < sizes[FIELD_EACH] * 0.9, "a duel is seen from nearer than a battle: %.1f, %.1f" % [sizes[1], sizes[FIELD_EACH]])
	for turn: int in range(3):
		chars.apply_add({"id": 150, "name": "a soldier", "type": "npc", "position": "standing", "fighting": 200})
		await create_timer(CombatCamera.EASE_SECONDS).timeout
		chars.apply_remove(150)
		await create_timer(CombatCamera.EASE_SECONDS).timeout
		check(absf(rig.camera.size - sizes[FIELD_EACH]) <= sizes[FIELD_EACH] * 0.1, "one who comes and goes leaves the camera be: %.1f, was %.1f" % [rig.camera.size, sizes[FIELD_EACH]])
	rig.camera.size = 25.0
	await create_timer(CombatCamera.EASE_SECONDS + 0.5).timeout
	check(is_equal_approx(rig.camera.size, 25.0), "the player's own zoom wins over the framing: %.1f" % rig.camera.size)
	end_camera_fight(fight)

func crowd_camera_checks(rig: OrbitRig, vitals: CharVitals, camera: CombatCamera) -> void:
	var ease: float = CombatCamera.EASE_SECONDS + 0.2
	rig.room_scale = 1.0
	rig.camera.size = 21.0
	camera.release()
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(ease).timeout
	var framed: float = rig.camera.size
	check(framed < 21.0, "a fight closes in: %.1f" % framed)
	await crowd_scales(rig, CROWDED)
	check(rig.camera.size < framed and rig.camera.size >= framed * CROWDED - 0.05, "the crowd shrinking brings the fight's view closer: %.2f of %.2f" % [rig.camera.size, framed])
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(ease).timeout
	check(absf(rig.camera.size - 21.0 * CROWDED) < 0.05, "the fight over, the camera rests at the player's zoom as the crowd shows it: %.2f" % rig.camera.size)
	await crowd_scales(rig, 1.0)
	check(absf(rig.camera.size - 21.0) < 0.05, "and goes back out as the crowd grows again: %.2f" % rig.camera.size)
	vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(ease).timeout
	rig.camera.size = 30.0
	await settle_scene()
	await crowd_scales(rig, CROWDED)
	check(absf(rig.camera.size - 30.0 * CROWDED) < 0.05, "the player's own zoom in a fight stays theirs, at the crowd's size: %.2f" % rig.camera.size)
	vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(ease).timeout
	check(absf(rig.camera.size - 30.0 * CROWDED) < 0.05, "and is kept after it: %.2f" % rig.camera.size)
	rig.room_scale = 1.0
	camera.release()
	await settle_scene()

func crowd_scales(rig: OrbitRig, to: float) -> void:
	var from: float = rig.room_scale
	for step: int in range(1, 21):
		rig.room_scale = lerpf(from, to, float(step) / 20.0)
		await process_frame
	await create_timer(CombatCamera.EASE_SECONDS + 0.2).timeout
