# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
var failed: bool = false
var sent: Array[String] = []
var clock_now: float = 100.0
var group: GroupState
var column: GroupFrames

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return Answers.enrol(text)

func answer_asked(kind: String, word: String) -> void:
	var press: CommandPress = group.press_of(kind, word)
	press.lines[0].take({"state": CommandLine.DONE, "ground": "words"})
	press.changed.emit()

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

func leads_tagged() -> Array[int]:
	var found: Array[int] = []
	for id: int in column.tags.keys():
		if GroupFrames.LEADS_TEXT in column.tags[id].text.split(" · "):
			found.append(id)
	return found

func pick(id: int, label: String) -> Array[String]:
	column.open_menu(id, Vector2(40, 40))
	return press(label)

func disabled(label: String) -> bool:
	for index: int in range(column.menu.item_count):
		if column.menu.get_item_text(index) == label:
			return column.menu.is_item_disabled(index)
	return false

func press(label: String) -> Array[String]:
	sent.clear()
	for index: int in range(column.menu.item_count):
		if column.menu.get_item_text(index) == label and not column.menu.is_item_disabled(index):
			column.menu.id_pressed.emit(column.menu.get_item_id(index))
			break
	column.menu.hide()
	return sent.duplicate()

func lead() -> void:
	the_group()
	package({"leader": {"you": true}, "players": ["Gandalf", "Sam"]})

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
	lead()
	await settle()

	check(group.you_lead() and group.leader_id() == 1, "MMapper's leader.you: the player leads")
	check(leads_tagged().is_empty(), "the player leads: no other member's card carries the leads tag: %s" % [leads_tagged()])
	check(column.open_menu(2, Vector2(40, 40)), "a member's menu opens")
	check(labels() == ["Follow Gandalf", "Protect Gandalf", "Abandon Gandalf", "Remove from group", "Make leader"],
		"the leader is offered Remove and Make leader under the bond entries: %s" % [labels()])
	column.menu.hide()
	check(sent.is_empty(), "opening it sends nothing")
	check(column.menu_entries(30).is_empty(), "a creature of the group has no group entries")
	check(pick(3, "Remove from group") == ["group sam remove"], "choosing Remove sends exactly `group sam remove`, which works out of the room too: %s" % [sent])
	column.open_menu(3, Vector2(40, 40))
	check(disabled("Remove from group"), "and waits: reopened, the entry is disabled")
	check(press("Remove from group").is_empty(), "and nothing more is sent")
	group.receive("Group.Remove", 3)
	check(group.group_waiting(GroupState.REMOVE, "sam"), "the group's change does not end the wait")
	answer_asked(GroupState.REMOVE, "sam")
	check(not group.group_waiting(GroupState.REMOVE, "sam"), "the answer to the line does")

	lead()
	check(pick(2, "Make leader") == ["group gandalf transfer"], "choosing Make leader sends exactly `group gandalf transfer`: %s" % [sent])
	group.receive("Group.Remove", 2)
	group.receive("Group.Add", {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100})
	answer_asked(GroupState.TRANSFER, "gandalf")
	check(not group.group_waiting(GroupState.TRANSFER, "gandalf"),
		"Gandalf leaves and rejoins, and the line is answered: the wait is over")
	check(pick(2, "Make leader") == ["group gandalf transfer"], "so it may be sent again: %s" % [sent])
	check(group.group_waiting(GroupState.TRANSFER, "gandalf"), "it waits for its own answer")
	answer_asked(GroupState.TRANSFER, "gandalf")
	check(not group.group_waiting(GroupState.TRANSFER, "gandalf"), "and ends with it")

	column.open_menu(3, Vector2(40, 40))
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": []})
	check(press("Remove from group").is_empty(), "a menu opened while leading sends nothing once Gandalf leads")
	lead()
	column.open_menu(3, Vector2(40, 40))
	group.receive("Group.Remove", 3)
	check(press("Make leader").is_empty(), "nor once its member has left the group")
	lead()
	column.open_menu(3, Vector2(40, 40))
	group.receive("Group.Update", {"id": 3, "name": "Merry"})
	check(press("Remove from group").is_empty(), "nor once its frame names somebody else")
	lead()

	check(column.open_menu(0, Vector2(40, 40)), "the player's own frame menu opens")
	check(labels() == ["Disband group"], "the leader's own menu offers Disband, not Leave: %s" % [labels()])
	check(press("Disband group").is_empty() and column.confirm.visible, "Disband asks first and sends nothing yet")
	column.confirm.get_cancel_button().pressed.emit()
	await settle()
	check(sent.is_empty() and not column.confirm.visible and column.confirming.is_empty(), "cancelled, the dialog goes and nothing is sent")
	column.confirm.get_ok_button().pressed.emit()
	check(sent.is_empty(), "nor by a later OK")
	press_disband()
	column.confirm.get_ok_button().pressed.emit()
	check(sent == ["group tester"], "confirmed, exactly `group <own name>` is sent: %s" % [sent])
	answer_asked(GroupState.DISBAND, "")
	group.receive("Group.Add", {"id": 4, "name": "Pippin", "type": "ally", "mapid": 100})
	press_disband()
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": []})
	column.confirm.get_ok_button().pressed.emit()
	check(sent.is_empty() and not column.confirm.visible, "Gandalf leads while the dialog is open: it goes and nothing is sent")
	lead()
	press_disband()
	group.receive("Group.Remove", 2)
	column.confirm.get_ok_button().pressed.emit()
	check(sent.is_empty(), "a member leaves while the dialog is open: nothing is sent")
	column.confirm.hide()

	the_group()
	package({"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": []})
	check(not group.may_lead(), "following Gandalf, the player does not lead")
	await settle()
	check(leads_tagged() == [2], "Gandalf's card alone carries the leads tag when MMapper names him: %s" % [leads_tagged()])
	check(of_kind(column.menu_entries(3)).is_empty(), "a member's menu has no leader entries then")
	column.open_menu(0, Vector2(40, 40))
	check(labels() == ["Leave group"], "the own menu offers Leave alone: %s" % [labels()])
	check(press("Leave group") == ["group me"], "choosing Leave sends exactly `group me`: %s" % [sent])

	package({"players": []})
	group.receive("Group.Update", {"id": 2, "leader": false})
	check(group.leader_id() == 0 and group.may_lead(), "with nobody known to lead the entries are offered; MUME refuses what cannot be done")
	await settle()
	check(leads_tagged().is_empty(), "with nobody known to lead no card carries the leads tag: %s" % [leads_tagged()])
	check(of_kind(column.menu_entries(3)) == [GroupState.REMOVE, GroupState.TRANSFER], "Remove and Make leader: %s" % [of_kind(column.menu_entries(3))])
	column.open_menu(0, Vector2(40, 40))
	check(labels() == ["Leave group", "Disband group"], "with nobody known to lead the own menu offers Leave and Disband: %s" % [labels()])
	check(press("Disband group").is_empty() and column.confirm.visible, "Disband asks first while the leader is unknown")
	column.confirm.get_ok_button().pressed.emit()
	check(sent == ["group tester"], "confirmed while the leader is unknown, exactly `group <own name>` is sent: %s" % [sent])
	column.confirm.hide()

	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 5, "name": "-Brego the Rider-", "type": "ally"},
		{"id": 6, "name": "Sam", "type": "ally"}, {"id": 7, "name": "Samwise", "type": "ally"}])
	check(pick(5, "Remove from group") == ["group brego remove"], "a decorated name is named by its first word of letters: %s" % [sent])
	check(of_kind(column.menu_entries(6)).is_empty(), "Sam cannot be named apart from Samwise: no Remove or Make leader on him")
	check(pick(7, "Remove from group") == ["group samwise remove"], "Samwise can: %s" % [sent])
	group.receive("Group.Set", [{"id": 1, "name": "Sam", "type": "you"}, {"id": 7, "name": "Samwise", "type": "ally"}])
	check(column.menu_entries(1).filter(func(one: Dictionary) -> bool: return one["kind"] == GroupState.DISBAND).is_empty(),
		"nor is Disband offered when the player's own word names another member too")

	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 30, "name": "a mother eagle", "type": "npc"}])
	check(column.menu_entries(1).is_empty(), "a group of the player and a creature has no Leave or Disband")

	for node: Node in [hud, group]:
		node.queue_free()
	await process_frame
	if not failed:
		print("PASS: the group's own menu entries: Remove, Make leader, Leave and Disband (asked first), each one command sent on a choice, checked again against the group as it stands, waiting for the group's change, never on a name shared by two")
	end_test(1 if failed else 0)

func press_disband() -> void:
	column.open_menu(0, Vector2(40, 40))
	press("Disband group")

static func of_kind(offers: Array[Dictionary]) -> Array[String]:
	var kinds: Array[String] = []
	for offer: Dictionary in offers:
		if str(offer["kind"]) in [GroupState.REMOVE, GroupState.TRANSFER]:
			kinds.append(str(offer["kind"]))
	return kinds
