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
	var list: Array = [{"id": 1, "name": "Tester", "type": "you"}]
	var names: PackedStringArray = ["Gandalf", "Sam", "Merry", "Pippin", "Gimli", "Legolas"]
	for index: int in names.size():
		list.append({"id": 10 + index, "name": names[index], "type": "ally", "hp-string": "fine"})
	list.append({"id": 30, "name": "a black wolf", "type": "npc"})
	state.receive(Protocol.GROUP_SET, list)
	window.open(11)
	await settle()
	check(window.visible and window.size.x <= GroupWindow.WIDTH + 0.5, "the Group window opens, one column: %s" % window.size)
	for key: String in ["frames", "core_places", "most_shown", "size", "stands", "new_members", "reset"]:
		check(window.controls.has(key), "the layout group has %s" % key)
	var seen: PackedStringArray = headings(window)
	check(seen.size() >= 3 and seen[0] == "LAYOUT" and seen[1] == "CORE · 4 OF 4 PLACES" and seen[2] == "SMALL · 2",
		"Layout, then the members under their tiers with counts: %s" % seen)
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
	check(view.settings() == GroupView.clean({}), "Reset gives the shipped settings back")
	window.close()
	check(not window.visible, "and it closes")
	window.queue_free()
	view.queue_free()
	state.queue_free()
	await settle()
	end_test(1 if failed else 0)
