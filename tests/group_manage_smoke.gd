# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var sent: Array[String] = []
var clock_now: float = 100.0
var group: GroupState
var column: GroupFrames

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func package(fields: Dictionary) -> void:
	var payload: Dictionary = {"followers": []}
	payload.merge(fields, true)
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, payload)

func the_group(extra: Array = []) -> void:
	var list: Array = [{"id": 1, "name": "Tester", "type": "you", "mapid": 100},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 101},
		{"id": 30, "name": "a mother eagle", "type": "npc", "label": "one", "mapid": 100}]
	list.append_array(extra)
	group.receive("Group.Set", list)

func labels() -> Array[String]:
	var found: Array[String] = []
	for index: int in range(column.menu.item_count):
		if column.menu.get_item_id(index) >= GroupFrames.MENU_BOND:
			found.append(column.menu.get_item_text(index))
	return found

func entry(id: int, kind: String) -> Dictionary:
	for one: Dictionary in column.menu_entries(id):
		if one["kind"] == kind:
			return one
	return {}

func leads_tagged() -> Array[int]:
	var found: Array[int] = []
	for id: int in column.tags.keys():
		if GroupFrames.LEADS_TEXT in column.tags[id].text.split(" · "):
			found.append(id)
	return found

func take(one: Dictionary) -> Array[String]:
	sent.clear()
	column.do_offer(one)
	return sent.duplicate()

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	group = GroupState.new()
	root.add_child(group)
	group.following.clock = func() -> float: return clock_now
	await settle()
	hud.layout(Vector2(1920, 1080))
	column = hud.group
	column.watch(group)
	column.send = record
	the_group()
	await settle()

	package({"leader": {"you": true}, "players": ["Gandalf", "Sam"]})
	check(group.you_lead() and group.leader_id() == 1, "MMapper's leader.you: the player leads")
	await settle()
	check(leads_tagged().is_empty(), "the player leads: no other member's card carries the leads tag: %s" % [leads_tagged()])
	check(column.open_menu(2, Vector2(40, 40)), "a member's menu opens")
	check(labels() == ["Follow Gandalf", "Protect Gandalf", "Remove from group", "Make leader"],
		"the leader is offered Remove and Make leader under the bond entries: %s" % [labels()])
	column.menu.hide()
	check(sent.is_empty(), "opening it sends nothing")
	check(column.menu_entries(30).is_empty(), "a creature of the group has no group entries")
	check(take(entry(3, GroupState.REMOVE)) == ["group sam remove"], "Remove sends `group sam remove`, which works out of the room too: %s" % [sent])
	check(entry(3, GroupState.REMOVE)["waiting"] and take(entry(3, GroupState.REMOVE)).is_empty(),
		"and waits: the entry is disabled and a second click sends nothing")
	group.receive("Group.Remove", 3)
	check(not group.group_waiting(GroupState.REMOVE, "sam"), "the group's change ends the wait")
	check(take(entry(2, GroupState.TRANSFER)) == ["group gandalf transfer"], "Make leader sends `group gandalf transfer`: %s" % [sent])
	clock_now += GroupState.ASK_SECONDS - 0.1
	check(group.group_waiting(GroupState.TRANSFER, "gandalf"), "still waiting before five seconds")
	clock_now += 0.2
	check(not group.group_waiting(GroupState.TRANSFER, "gandalf"), "over after five seconds with no word")

	check(column.open_menu(0, Vector2(40, 40)), "the player's own frame menu opens")
	check(labels() == ["Disband group"], "the leader's own menu offers Disband, not Leave: %s" % [labels()])
	column.menu.hide()
	sent.clear()
	column.do_offer(entry(1, GroupState.DISBAND))
	check(sent.is_empty() and column.confirm.visible, "Disband asks first and sends nothing yet")
	column.confirm.hide()
	column.confirming = {}
	check(sent.is_empty(), "cancelled, nothing goes")
	column.do_offer(entry(1, GroupState.DISBAND))
	column.confirm.confirmed.emit()
	check(sent == ["group tester"], "confirmed, it sends `group <own name>`: %s" % [sent])
	column.confirm.hide()

	the_group()
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": []})
	check(not group.may_lead(), "following Gandalf, the player does not lead")
	await settle()
	check(leads_tagged() == [2], "Gandalf's card alone carries the leads tag when MMapper names him: %s" % [leads_tagged()])
	check(of_kind(column.menu_entries(3)).is_empty(), "a member's menu has no leader entries then")
	column.open_menu(0, Vector2(40, 40))
	check(labels() == ["Leave group"], "the own menu offers Leave alone: %s" % [labels()])
	column.menu.hide()
	check(take(entry(1, GroupState.LEAVE)) == ["group me"], "Leave sends `group me`: %s" % [sent])

	package({"players": []})
	group.receive("Group.Update", {"id": 2, "leader": false})
	check(group.leader_id() == 0 and group.may_lead(), "with nobody known to lead the entries are offered; MUME refuses what cannot be done")
	await settle()
	check(leads_tagged().is_empty(), "with nobody known to lead no card carries the leads tag: %s" % [leads_tagged()])
	check(of_kind(column.menu_entries(3)) == [GroupState.REMOVE, GroupState.TRANSFER], "Remove and Make leader: %s" % [of_kind(column.menu_entries(3))])

	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 30, "name": "a mother eagle", "type": "npc"}])
	check(column.menu_entries(1).is_empty(), "a group of the player and a creature has no Leave or Disband")

	for node: Node in [hud, group]:
		node.queue_free()
	await process_frame
	if not failed:
		print("PASS: the group's own menu entries: Remove, Make leader, Leave and Disband (asked first), each one command sent on a click and waiting for the group's change")
	end_test(1 if failed else 0)

static func of_kind(offers: Array[Dictionary]) -> Array[String]:
	var kinds: Array[String] = []
	for offer: Dictionary in offers:
		if str(offer["kind"]) in [GroupState.REMOVE, GroupState.TRANSFER]:
			kinds.append(str(offer["kind"]))
	return kinds

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)
	else:
		print("ok: ", message)
