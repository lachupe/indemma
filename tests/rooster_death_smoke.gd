# tier: fast
extends "res://tests/test_support.gd"

# A rooster's death (TODO FIX.28), in the order the live test of 2026-10-03 had it (archive: tasks/live-test-2026-10-03 (git tag docs-archive-2026-10-21),
# 11:13:10-11:13:51): two roosters in the Cockfighting Grounds, the one fighting the player incapacitated, then
# `Room.Chars.Remove 3` and only 3 ms later "A rooster is dead! R.I.P."; the second rooster later dying as the room
# emptied, MUME sending `Room.Chars.Set []` rather than a Remove, again just before its death line.
#
#   ./run.sh --headless --script tests/rooster_death_smoke.gd
#
# Before: the first death was pinned on the rooster still standing (it was the only "rooster" left in the room),
# the dying one walked off and vanished, and the second vanished with the Set; and a body with no clips (a
# silhouette, as the rooster's was) did not fall either way. Headless: the state of the figures, not how they look.

var failed: bool = false

func run() -> void:
	# A corpse's timer outlived the room's figures and called into the freed node (an engine error at the signal,
	# which passed): fixed in RoomCorpses.remove(), and held here.
	fail_on_signal_errors = true
	await fallback_checks()
	await death_order_checks()
	await twin_checks()
	print("rooster death smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## A body with no clip to lie down or die by falls over on its side, and gets up again.
func fallback_checks() -> void:
	var appearance: Dictionary = {"model": CreatureCatalogue.SILHOUETTE_PREFIX + "fowl"}
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature(appearance, "Rooster")
	check(view.model != null and not view.fader.can_lie("die") and not view.fader.can_lie("down"),
		"which has no clip to die or lie down by")
	view.set_pose("incapacitated")
	await create_timer(BodyFade.TOPPLE_SECONDS + 0.15).timeout
	check(absf(view.model.rotation.z) > 1.2, "incapacitated, it falls over onto its side: %.2f" % view.model.rotation.z)
	view.set_pose("dead")
	await create_timer(0.1).timeout
	check(view.dead and absf(view.model.rotation.z) > 1.2, "dead, it stays there, and is dead")
	view.set_pose("standing")
	await create_timer(BodyFade.TOPPLE_SECONDS + 0.15).timeout
	check(not view.dead and absf(view.model.rotation.z) < 0.01, "stood up again, it is on its feet")

	# A body with its clips falls by them, not over.
	var knight := EntityView.new()
	root.add_child(knight)
	knight.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb", "height": 1.7}, "")
	if knight.fader.can_lie("die"):
		knight.set_pose("dead")
		await create_timer(BodyFade.TOPPLE_SECONDS + 0.15).timeout
		check(knight.model != null and absf(knight.model.rotation.z) < 0.01, "a body with a death clip is not rolled over")
	view.queue_free()
	knight.queue_free()
	await process_frame

func twin_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var feed := CombatFeed.new()
	feed.listen(link)
	var vitals := CharVitals.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var actor := EntityView.new()
	root.add_child(actor)
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 4), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	link.receive('Room.Info {"area":"the Old East Road","name":"Plateau on the Plains","id":16291270}')
	link.receive('Room.Chars.Set [{"id":5,"name":"black wolf","fighting":"you","flags":["opponent"],"position":"fighting","type":"npc"},' +
		'{"id":3,"name":"black wolf","fighting":"you","position":"fighting","type":"npc"},' +
		'{"id":2,"name":"black wolf","fighting":"you","position":"fighting","type":"npc"}]')
	var deaths: Array[String] = []
	feed.death.connect(func(event: Dictionary) -> void: deaths.append(str(event["text"])))
	var dying: EntityView = occupants.views[5]
	var living: EntityView = occupants.views[3]
	link.receive("Room.Chars.Remove 5")
	link.receive('MMapper.Combat.Event {"actor":"a black wolf","kind":"death","text":"You hear a black wolf\'s death cry as it collapses."}')
	link.receive('MMapper.Combat.Event {"actor":"A black wolf","kind":"death","text":"A black wolf is dead! R.I.P."}')
	check(deaths.size() == 1, "a death cry and its R.I.P. are one death: %s" % str(deaths))
	check(dying.target() == "die" and occupants.corpses.of_view(dying) != null, "the wolf taken out lies dead")
	check(occupants.views.get(3) == living and living.target() != "die" and not occupants.is_dead(3) and occupants.corpses.of_view(living) == null,
		"its living twin still stands and fights")
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(is_instance_valid(living) and living.target() != "die" and is_zero_approx(living.fade), "and stays in sight")
	link.receive("Room.Chars.Remove 3")
	link.receive("Room.Chars.Remove 2")
	for _each: int in range(2):
		link.receive('MMapper.Combat.Event {"actor":"a black wolf","kind":"death","text":"You hear a black wolf\'s death cry as it collapses."}')
		link.receive('MMapper.Combat.Event {"actor":"A black wolf","kind":"death","text":"A black wolf is dead! R.I.P."}')
	check(deaths.size() == 3, "two twins dying together are two deaths: %d" % deaths.size())
	occupants.queue_free()
	director.queue_free()
	actor.queue_free()
	await process_frame
	feed.free()
	chars.free()
	vitals.free()
	link.free()

func death_order_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var feed := CombatFeed.new()
	feed.listen(link)
	var vitals := CharVitals.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var actor := EntityView.new()
	root.add_child(actor)
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 4), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))

	link.receive('Room.Info {"area":"Fornost","name":"Cockfighting Grounds"}')
	link.receive('Room.Chars.Set [{"id":5,"name":"rooster","position":"standing","type":"npc"},' +
		'{"id":4,"name":"man","position":"standing","type":"npc"},' +
		'{"id":3,"name":"rooster","fighting":"you","flags":["opponent"],"position":"fighting","type":"npc"}]')
	var first: EntityView = occupants.views[3]
	var second: EntityView = occupants.views[5]
	link.receive('Room.Chars.Update {"desc":"A rooster is lying here, incapacitated.","id":3,"position":"incapacitated"}')
	link.receive('MMapper.Combat.Event {"actor":"A rooster","detail":"incapacitated","kind":"condition","text":"A rooster is incapacitated and will slowly die, if not aided."}')
	# 11:13:28.828: out of the list first, then the death.
	link.receive("Room.Chars.Remove 3")
	link.receive('Room.Chars.Update {"flags":["opponent"],"id":5}')
	link.receive('MMapper.Combat.Event {"actor":"A rooster","kind":"death","text":"A rooster is dead! R.I.P."}')
	check(is_instance_valid(first) and occupants.corpses.of_view(first) != null, "the rooster just taken out is the one that died, and lies there")
	check(occupants.views.get(5) == second and not occupants._dead.has(5) and not second.dead,
		"and the one still standing is not dead")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(is_instance_valid(first) and not first.is_queued_for_deletion() and first.dead and is_zero_approx(first.fade),
		"it is not walked out or faded while it lies dead")
	occupants.corpses.listed([{"index": 0, "line": "The corpse of a rooster is lying here.", "keyword": "corpse"}], true)
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS).timeout
	check(is_instance_valid(first) and is_zero_approx(first.fade), "listed, it lies on")
	occupants.corpses.listed([], false)
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS).timeout
	check(not is_instance_valid(first) or first.is_queued_for_deletion(), "and goes, fading, once it is listed no more")

	# 11:13:51.327: the last one dies as the room empties: a Set with no room shown before it, then the death.
	link.receive('Room.Chars.Remove 4')
	link.receive('Room.Chars.Update {"desc":"A rooster is lying here, mortally wounded.","id":5,"position":"dying"}')
	link.receive("Room.Chars.Set []")
	check(is_instance_valid(second) and not second.is_queued_for_deletion(), "a Set emptying the same room takes nobody away at once")
	link.receive('MMapper.Combat.Event {"actor":"A rooster","kind":"death","text":"A rooster is dead! R.I.P."}')
	check(is_instance_valid(second) and occupants.corpses.of_view(second) != null and second.dead, "and the second rooster dies where it lay")

	occupants.queue_free()
	director.queue_free()
	actor.queue_free()
	await process_frame
	feed.free()
	chars.free()
	vitals.free()
	link.free()
