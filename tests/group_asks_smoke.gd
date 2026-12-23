# tier: fast
extends "res://tests/test_support.gd"

# The group's two asks (FEAT.42, GroupAsks), with no map: a fake link, the group's state and the commands a press runs.
#   - MMapper.Room.HandRaised gives a "group" button beside that figure (where it is on screen); a click sends
#     `group <keyword>` and the button goes; nothing is sent without the click;
#   - no button for one already grouped; a button goes when they join, when it is old, and hides while their figure
#     is not to be seen;
#   - the gtell button opens the Prompted field for `tell group`, and shows only while the player has a group.
#
#   ./run.sh --headless --script tests/group_asks_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var link := OfflineLink.new()
	var group := GroupState.new()
	root.add_child(group)
	var sent: Array[String] = []
	var ran: Array[String] = []
	var ctx := Contexts.new()
	ctx.session.link = link
	ctx.session.group = group
	ctx.commands._send_to_mume = func(text: String, _echo: bool) -> bool:
		sent.append(text)
		return true
	ctx.commands._run = func(command: String) -> void: ran.append(command)
	var asks := GroupAsks.new()
	asks.bind_contexts(ctx)
	var clock: Array[float] = [100.0]
	asks.now = func() -> float: return clock[0]
	# Tipp's figure stands at (300, 200) on screen; nobody else is to be seen.
	var seen: Dictionary = {"tipp": Vector2(300, 200)}
	asks.spot_of = func(keyword: String) -> Variant: return seen.get(keyword.to_lower())
	root.add_child(asks)
	await process_frame

	# A hand raised: a button beside the figure, nothing sent.
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Tipp", "keyword": "Tipp", "text": "Tipp raises his hand."})
	await process_frame
	check(asks.hands.has("tipp"), "a raised hand is kept: %s" % [asks.hands.keys()])
	var button: Button = asks.hands["tipp"]["button"] if asks.hands.has("tipp") else null
	check(button != null and button.visible and button.text == GroupAsks.GROUP_WORDS
		and button.global_position.x > 300.0 and absf(button.global_position.y + button.size.y * 0.5 - 200.0) < 1.0,
		"a small 'group' button stands right beside the figure: %s" % [button.global_position if button != null else null])
	check(sent.is_empty() and ran.is_empty(), "nothing is sent by itself: %s %s" % [sent, ran])
	# One whose figure is not to be seen: kept, hidden.
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Misfit the Mountain Troll-", "keyword": "Misfit", "text": "-Misfit the Mountain Troll- raises his hand."})
	await process_frame
	check(asks.hands.has("misfit") and not (asks.hands["misfit"]["button"] as Button).visible, "a hand whose figure is not seen has its button hidden")
	seen["misfit"] = Vector2(500, 220)
	await process_frame
	check((asks.hands["misfit"]["button"] as Button).visible, "and shown once the figure is")
	# The click groups them.
	button.pressed.emit()
	await process_frame
	check(sent == ["group Tipp"] and not asks.hands.has("tipp"), "a click sends `group Tipp` and the button goes: %s" % [sent])
	# Old hands go.
	clock[0] += GroupAsks.HAND_SECONDS + 1.0
	await process_frame
	check(not asks.hands.has("misfit"), "a hand raised long ago goes")

	# No gtell button without a group, and no "group" for a member.
	check(not asks.has_group() and not asks.gtell.visible, "without a group there is no gtell button")
	group.receive("Group.Set", [{"id": 1, "name": "Seeker", "type": "you"}, {"id": 2, "name": "Ellara", "type": "player"},
		{"id": 3, "name": "a mother eagle", "type": "npc"}])
	check(asks.has_group(), "with another player in it, the player has a group")
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Ellara", "keyword": "Ellara", "text": "Ellara raises her hand."})
	await process_frame
	check(not asks.hands.has("ellara"), "a member raising a hand gets no button")
	clock[0] = 500.0
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Zmej", "keyword": "Zmej", "text": "Zmej raises his hand."})
	await process_frame
	check(asks.hands.has("zmej"), "another's does")
	group.receive("Group.Set", [{"id": 1, "name": "Seeker", "type": "you"}, {"id": 2, "name": "Ellara", "type": "player"},
		{"id": 4, "name": "Zmej", "type": "player"}])
	await process_frame
	check(not asks.hands.has("zmej"), "and it goes when they join")
	# gtell: the Prompted field for MUME's group tell.
	asks.gtell.pressed.emit()
	check(ran == ["#prompt gtell: tell group $0"], "gtell opens the Prompted field for `tell group`: %s" % [ran])

	seen["budach"] = Vector2(400, 210)
	sent.clear()
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "leader": {"you": true}, "players": ["Budach"]})
	await process_frame
	check(asks.hands.has("budach") and (asks.hands["budach"]["button"] as Button).visible and asks.hands["budach"]["by"] == "follow",
		"a player who starts following gets the same 'group' button beside the figure: %s" % [asks.hands.keys()])
	check(sent.is_empty(), "nothing is sent by itself")
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "leader": {"you": true}, "players": ["Budach", "Zmej"]})
	await process_frame
	check(not asks.hands.has("zmej"), "a follower already in the group gets none")
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Zmej"]})
	await process_frame
	check(not asks.hands.has("budach"), "the button goes when they stop following")
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Zmej", "Budach"]})
	await process_frame
	(asks.hands["budach"]["button"] as Button).pressed.emit()
	await process_frame
	check(sent == ["group Budach"] and not asks.hands.has("budach"), "following again, a click sends `group Budach`: %s" % [sent])

	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Zmej", "-Brego the Rider-"]})
	await process_frame
	check(asks.hands.has("brego") and asks.hands["brego"]["keyword"] == "Brego",
		"a decorated follower is named by the first word of letters of the name: %s" % [asks.hands.keys()])
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Zmej", "-Brego the Rider-", "Thor", "Thorin"]})
	await process_frame
	check(not asks.hands.has("thor") and asks.hands.has("thorin"),
		"Thor cannot be named apart from Thorin, so only Thorin gets a button: %s" % [asks.hands.keys()])
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Thorin"]})
	await process_frame
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Thor", "keyword": "Thor", "text": "Thor raises his hand."})
	await process_frame
	check(not asks.hands.has("thor"), "a raised hand whose word also begins a follower's name gets no button: %s" % [asks.hands.keys()])
	clock[0] += GroupAsks.HAND_SECONDS + 1.0
	await process_frame
	seen["thorin"] = Vector2(600, 200)
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Thorin the Tall", "keyword": "Thorin", "text": "-Thorin the Tall- raises his hand."})
	await process_frame
	check(asks.hands.has("thorin") and (asks.hands["thorin"]["button"] as Button).visible,
		"a raised hand named differently from its own follower entry still gets a button: %s" % [asks.hands.keys()])
	sent.clear()
	link.package_received.emit(Protocol.MMAPPER_ROOM_HAND_RAISED, {"name": "Gimli", "keyword": "Gimli", "text": "Gimli raises his hand."})
	await process_frame
	check(asks.hands.has("gimli"), "a raised hand with a word of its own gets a button: %s" % [asks.hands.keys()])
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"followers": [], "players": ["Thorin", "Gimlison"]})
	await process_frame
	(asks.hands["gimli"]["button"] as Button).pressed.emit()
	await process_frame
	check(sent.is_empty() and not asks.hands.has("gimli"),
		"Gimlison following meanwhile, the click works the word out again and sends nothing: %s" % [sent])

	for node: Node in [asks, group, link]:
		node.queue_free()
	await process_frame
	if not failed:
		print("PASS: a raised hand or a new follower gets a 'group' button beside the figure, sent only on a click, gone when grouped or old; the gtell button opens the field for `tell group` while there is a group")
	end_test(1 if failed else 0)
