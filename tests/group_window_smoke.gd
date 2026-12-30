# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func headings(window: GroupWindow) -> PackedStringArray:
	var out: PackedStringArray = []
	for column: Node in window.rows.get_children():
		var heading: Node = column.get_child(0)
		var words: Label = heading.get_node("Words")
		out.append(words.text)
	return out

func run() -> void:
	root.size = Vector2i(1280, 800)
	var state := GroupState.new()
	root.add_child(state)
	var view := GroupView.new()
	root.add_child(view)
	view.open(null, {})
	view.watch(state)
	var shown_flag: Array[bool] = [true]
	var window := GroupWindow.new()
	root.add_child(window)
	window.bind(view)
	window.frames_shown = func() -> bool: return shown_flag[0]
	window.set_frames_shown = func(on: bool) -> void: shown_flag[0] = on
	var put_back: Array[int] = [0]
	window.put_cards_back = func() -> void: put_back[0] += 1
	var list: Array = [{"id": 1, "name": "Tester", "type": "you"}]
	var names: PackedStringArray = ["Gandalf", "Sam", "Merry", "Pippin", "Gimli", "Legolas"]
	for index: int in names.size():
		list.append({"id": 10 + index, "name": names[index], "type": "ally", "hp-string": "fine"})
	list.append({"id": 30, "name": "a black wolf", "type": "npc"})
	state.receive(Protocol.GROUP_SET, list)
	window.open(11)
	await settle()
	check(window.visible and window.size.x >= TypedRead.num(WindowPlace.CLASSES[&"list"], "least") - 0.5,
		"the Group window opens with List class width: %s" % window.size)
	for key: String in ["frames", "core_places", "most_shown", "size", "stands", "new_members", "reset"]:
		check(window.controls.has(key), "the layout group has %s" % key)
	var seen: PackedStringArray = headings(window)
	check(seen.size() >= 2 and seen[0] == "CORE · 4 OF 4 PLACES" and seen[1] == "SMALL · 2",
		"Members tab lists tiers with counts: %s" % seen)
	window.select_tab("layout")
	await settle()
	var layout_seen: PackedStringArray = headings(window)
	check(layout_seen.size() >= 1 and layout_seen[0] == "LAYOUT",
		"Layout tab holds layout controls: %s" % layout_seen)
	window.select_tab("members")
	await settle()
	check(window.controls.has("member:10") and window.controls.has("member:15") and not window.controls.has("member:30"),
		"every player of the group has a row; a follower has none")
	var frames_box: CheckBox = window.controls["frames"]
	frames_box.button_pressed = false
	check(not shown_flag[0], "the first control switches the group frames off")
	var core: OptionButton = window.controls["core_places"]
	core.select(2)
	core.item_selected.emit(2)
	await settle()
	check(int(view.settings()["core_places"]) == 2 and view.count(GroupView.CORE) == 2, "Core places 2: two cards at once")
	var sam: OptionButton = window.controls["member:11"]
	var hidden: int = GroupView.CHOICES.find(GroupView.HIDDEN)
	sam.select(hidden)
	sam.item_selected.emit(hidden)
	await settle()
	check(view.shown_as(11) == GroupView.HIDDEN and "HIDDEN · 1" in headings(window), "Sam set Hidden moves under HIDDEN: %s" % headings(window))
	var news: OptionButton = window.controls["new_members"]
	news.select(1)
	news.item_selected.emit(1)
	await settle()
	check(view.asking() and "WAITING · 5" in headings(window), "new members wait until enabled: %s" % headings(window))
	var gandalf: OptionButton = window.controls["member:10"]
	gandalf.select(0)
	gandalf.item_selected.emit(0)
	await settle()
	check(view.is_group_shown(10), "Auto on a waiting member enables it")
	state.receive(Protocol.GROUP_SET, list.slice(0, 2))
	await settle()
	check(window.controls.has("absent:sam") and view.absent().size() == 1, "Sam, stored and out of the group, is listed to forget")
	var forget: Button = window.controls["absent:sam"]
	forget.pressed.emit()
	await settle()
	check(view.absent().is_empty() and view.choice_of("Sam") == GroupView.AUTO, "Forget drops the stored choice")
	var reset: Button = window.controls["reset"]
	reset.pressed.emit()
	await settle()
	check(view.settings() == GroupView.clean({}) and put_back[0] == 1, "Reset gives the shipped settings back and the cards their own place")
	window.close()
	check(not window.visible, "and it closes")
	numeric_label_member_through_link(window, state)
	await row_freed_before_shown(window, state, list)
	window.queue_free()
	view.queue_free()
	state.queue_free()
	await settle()
	end_test(1 if failed else 0)

func row_freed_before_shown(window: GroupWindow, state: GroupState, list: Array) -> void:
	state.receive(Protocol.GROUP_SET, list)
	window.open(11)
	await settle()
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	window.refresh()
	var row: Control = window.controls["member:11"]
	row.free()
	await process_frame
	await process_frame
	OS.remove_logger(errors)
	check(errors.lines.is_empty(), "A member row freed before it is scrolled to logs no engine error: %s" % [errors.lines])
	errors = EngineErrors.new()
	OS.add_logger(errors)
	window.refresh()
	window.refresh()
	await process_frame
	await process_frame
	OS.remove_logger(errors)
	check(errors.lines.is_empty(), "A member row rebuilt before it is scrolled to logs no engine error: %s" % [errors.lines])
	window.close()

func numeric_label_member_through_link(window: GroupWindow, state: GroupState) -> void:
	var link := MumeLink.new()
	state.clear()
	var lines: Array[String] = []
	state.event.connect(func(text: String, _kind: String) -> void: lines.append(text))
	state.listen(link)
	link.receive(Protocol.GROUP_SET + ' [{"bashed":false,"blind":false,"hungry":false,"id":1,"poison":false,'
		+ '"sanctuary":false,"slept":false,"snared":false,"thirsty":false,"type":"you","waiting":false,"wound":false}]')
	check(lines == ["The group: you"], "MUME names no name for the player's own entry, and the Group tab says you: %s" % [lines])
	link.receive(Protocol.GROUP_ADD + ' {"id": 42, "name": "Gandalf", "label": 1, "type": "ally", "hp": 180, "maxhp": 220, "hp-string": "hurt",'
		+ ' "mana": 90, "maxmana": 100, "mp": 120, "maxmp": 140, "mapid": 117080, "room": "Lodging Foyer"}')
	link.receive(Protocol.GROUP_UPDATE + ' {"id": 42, "position": "standing", "mapid": 117080}')
	link.receive(Protocol.GROUP_UPDATE + ' {"id":42,"waiting":true}')
	link.receive(Protocol.GROUP_UPDATE + ' {"id":42,"mana":136,"mana-string":"burning","waiting":false}')
	check(lines.size() >= 3 and lines[1] == "Gandalf joins the group." and not "someone" in "\n".join(lines),
		"the updates after the join keep the name in the Group tab: %s" % [lines])
	check(link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) == 0,
		"numeric label in Group.Add is not dropped: %s" % str(link.decoder.drops))
	check(state.members.has(42) and GroupState.label_of(state.members[42]) == "Gandalf"
		and GroupState.label_word(state.members[42]) == "1"
		and GroupState.pool_word(state.members[42], "hp") == "hurt",
		"member keeps real name, numeric label and stats: %s" % str(state.members.get(42, {})))
	window.open(42)
	var picker: OptionButton = window.controls.get("member:42")
	check(picker != null, "member 42 has a row in the Group window")
	if picker != null:
		var row: SettingsWindow.Row = picker.get_parent().get_parent().get_parent() as SettingsWindow.Row
		check(row != null and row.words.text == "Gandalf" and row.note != null and row.note.text == "hurt",
			"Group window shows member name and stats, not someone: %s / %s" % [row.words.text if row != null else "", row.note.text if row != null and row.note != null else ""])
	window.close()
	link.free()

class EngineErrors extends Logger:
	var lines: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if not rationale.begins_with("FAIL: ") and not code.begins_with("FAIL: "):
			lines.append("%s %s" % [code, rationale])
