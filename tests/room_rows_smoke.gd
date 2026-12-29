# tier: fast
extends "res://tests/test_support.gd"

const ORC: String = "an orc soldier"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	sentences()
	people_lines()
	folding()
	things_lines()
	await card()
	end_test(0)

func mob(id: int, named: String, desc: String, more: Dictionary = {}) -> Dictionary:
	var made: Dictionary = {"id": id, "name": named, "type": "npc", "desc": desc, "position": "standing", "target": str(id)}
	made.merge(more, true)
	return made

func said(one: Dictionary) -> String:
	return RoomRows.words_of(RoomRows.person(one)).strip_edges()

func sentences() -> void:
	var line: String = "A big orc is here, fighting YOU."
	check_eq(RoomRows.live_sentence({"desc": line}), line, "a sentence without a fight field stays as it is")
	check_eq(RoomRows.live_sentence({"desc": line, "fighting": "you"}), line, "a true sentence stays as it is")
	check_eq(RoomRows.live_sentence({"desc": line, "fighting": null}), "A big orc is here.", "a fight that ended leaves the sentence")
	check_eq(RoomRows.live_sentence({"desc": "A big orc is standing here (glowing).", "fighting": "you"}),
		"A big orc is standing here, fighting YOU (glowing).", "a fight that began enters it")
	check_eq(RoomRows.live_sentence({"desc": line, "fighting": 7, "fighting_said": "Gandalf"}), "A big orc is here, fighting Gandalf.",
		"a changed opponent replaces the old one")
	check_eq(RoomRows.live_sentence({"desc": "A big orc is here, fighting Gandalf the Grey.", "fighting": 7, "fighting_said": "Gandalf"}),
		"A big orc is here, fighting Gandalf the Grey.", "a fuller name for the same opponent stays")
	var wolf: String = "A guard is here, fighting a huge, black wolf (x)."
	check_eq(RoomRows.live_sentence({"desc": wolf, "fighting": null}), "A guard is here (x).", "an opponent's name with a comma leaves whole")
	check_eq(RoomRows.live_sentence({"desc": wolf, "fighting": "you"}), "A guard is here, fighting YOU (x).", "and is replaced whole")
	check_eq(RoomRows.live_sentence({"desc": "A guard is here, fighting a woman.", "fighting": 7, "fighting_said": "a man"}),
		"A guard is here, fighting a man.", "a name inside another word is another name")
	check_eq(RoomRows.live_sentence({"desc": "A dog is here, fighting for scraps.", "fighting": null}), "A dog is here, fighting for scraps.",
		"words that name no opponent are no fight")

func people_lines() -> void:
	var cases: Array[Array] = [
		[mob(1, "a big orc", "A big orc is here, fighting YOU.", {"fighting": "you"}), "big orc → YOU"],
		[mob(2, "Gandalf", "Gandalf the Grey, wielding a staff, is here, fighting a big orc (glowing).",
			{"type": "ally", "fighting": 1, "fighting_said": "a big orc"}), "Gandalf the Grey (staff) · glowing → big orc"],
		[mob(3, "*an Orc*", "*an Orc*, wielding a spear, is here, riding a hungry warg.", {"type": "enemy"}), "*an Orc* (spear) on hungry warg"],
		[mob(4, "a hungry warg", "A hungry warg stands here, sniffing around for flesh."), "hungry warg sniffing around for flesh"],
		[mob(5, "a thief", "A thief is here looking for some stranger to rob (hidden)."), "thief · hidden looking for some stranger to rob"],
		[mob(6, "a mountain mule", "A mountain mule is lying here, incapacitated.", {"position": "incapacitated"}), "mountain mule incapacitated"],
		[mob(7, "a pack horse", "A sturdy pack horse is standing here, ridden by *an Orc*."), "sturdy pack horse ridden by *an Orc*"],
		[mob(8, "a Bree-lander", "A Bree-lander walks down the street."), "Bree-lander walks down the street"],
		[mob(9, "a stone giant", "A stone giant (pooky) is sleeping here.", {"position": "sleeping"}), "stone giant (pooky) sleeping"],
		[mob(10, "a scout", "A man who is here to help waves at you."), "A man who is here to help waves at you"],
		[mob(11, "a scout", "A scout is resting here.", {"position": "standing"}), "scout"],
		[mob(12, "a scout", "A scout is standing here.", {"position": "resting", "weapon": "a stiletto"}), "scout (stiletto) resting"],
		[mob(13, "a scout", ""), "scout"],
		[mob(14, "*an Orc*", "*an Orc* is here, riding a hungry warg, fighting a big orc.", {"type": "enemy"}), "*an Orc* on hungry warg → big orc"],
		[mob(16, "a guard", "A guard is here fighting a huge, black wolf."), "guard → huge, black wolf"],
		[mob(18, "a rider", "A rider is here, fighting *an Elf*, riding on a hungry warg."), "rider on hungry warg → *an Elf*"],
		[mob(17, "*an Orc*", "*an Orc*, wielding the huge, black mace, is here, riding a huge, black warg.", {"type": "enemy"}), "*an Orc* (huge, black mace) on huge, black warg"],
		[mob(15, "an eagle", "An eagle is sitting here, trying to fight a scout.", {"position": "sitting"}), "eagle sitting → scout"],
	]
	for case: Array in cases:
		var one: Dictionary = case[0]
		check_eq(said(one), case[1], "the line of: %s" % one["desc"])
	check(not TypedRead.text(RoomRows.person(cases[3][0]), "sentence").is_empty(), "a row keeps MUME's sentence")

func soldiers() -> Array[Dictionary]:
	var line: String = "An orc soldier is resting here."
	var made: Array[Dictionary] = [
		mob(1, ORC, "An orc soldier is here, fighting YOU.", {"fighting": "you", "target": "1.soldier"}),
		mob(2, ORC, line, {"position": "resting", "target": "2.soldier"}),
		mob(3, ORC, line, {"position": "resting", "target": "3.soldier"}),
		mob(4, ORC, line, {"position": "resting", "target": "4.soldier"}),
		mob(5, "a black wolf", "A black wolf is here.", {"target": "wolf"}),
		mob(6, ORC, line, {"position": "resting", "target": "5.soldier"}),
	]
	return made

static func keys(rows: Array[Dictionary]) -> Array:
	return rows.map(func(row: Dictionary) -> Variant: return row["key"])

func folding() -> void:
	var rows: Array[Dictionary] = RoomRows.people(soldiers(), {})
	check_eq(keys(rows), [1, 2, 5, 6], "neighbours alike fold, in MUME's order; the one behind the wolf stays apart")
	check_eq(RoomList.row_text(rows[1]), "orc soldier ×3 resting · 2.soldier", "the fold says how many and the first one's word")
	check_eq(TypedRead.text(rows[2], "word"), "", "a word that only repeats the name is left out")
	check_eq(keys(RoomRows.people(soldiers(), {3: true})), [1, 2, 3, 4, 5, 6], "a chosen one stands alone and the others keep their order")
	var marked: Array[Dictionary] = soldiers()
	marked[1]["labels"] = PackedStringArray(["banana"])
	marked[1]["target"] = "banana"
	rows = RoomRows.people(marked, {})
	check_eq(keys(rows), [1, 2, 3, 5, 6], "a labelled one stands alone")
	check_eq(TypedRead.text(rows[1], "word"), "banana", "and shows its label")
	var elves: Array[Dictionary] = [mob(1, "*an Elf*", "*an Elf* is here.", {"type": "enemy"}), mob(2, "*an Elf*", "*an Elf* is here.", {"type": "enemy"})]
	check_eq(RoomRows.people(elves, {}).size(), 2, "players never fold")
	var strange: String = "Somebody waves at you."
	var alike: Array[Dictionary] = [mob(1, "a scout", strange, {"fighting": "you"}), mob(2, "a scout", strange, {"fighting": "you"})]
	check_eq(RoomRows.people(alike, {}).size(), 2, "attackers never fold, even in a line without their name")
	for one: Dictionary in alike:
		one.erase("fighting")
	check_eq(RoomRows.people(alike, {}).size(), 1, "calm ones do")
	alike[0]["other_side"] = true
	check_eq(RoomRows.people(alike, {}).size(), 2, "one of another side stands apart")

func thing(index: int, line: String, named: String, more: Dictionary = {}) -> Dictionary:
	var made: Dictionary = {"index": index, "line": line, "name": named, "count": 1, "container": false, "target": named, "state": {}}
	made.merge(more, true)
	return made

func things_lines() -> void:
	var lying: String = "The corpse of a pack horse is lying here."
	var objects: Array[Dictionary] = [
		thing(0, lying, "corpse of a pack horse", {"container": true, "keyword": "corpse", "target": "corpse"}),
		thing(1, lying, "corpse of a pack horse", {"container": true, "keyword": "corpse", "target": "2.corpse"}),
		thing(2, "A large torch lies here among the dust.", "torch", {"count": 3}),
		thing(3, lying, "corpse of a pack horse", {"container": true, "keyword": "corpse", "target": "3.corpse"}),
		thing(4, "A wooden chest stands in the corner.", "wooden chest", {"container": true, "keyword": "chest", "target": "chest",
			"state": {"locked": true}, "holds": [{"name": "a map of Bree", "count": 1}, {"name": "scrolls", "count": 3}]}),
	]
	var rows: Array[Dictionary] = RoomRows.things(objects, {})
	check_eq(rows.map(RoomList.row_text), ["corpse of pack horse ×2", "large torch ×3 among the dust", "corpse of pack horse · 3.corpse",
		"wooden chest in the corner · locked · holds map of Bree, scrolls ×3"], "things in MUME's order, neighbours alike as one")
	check_eq(keys(rows), [0, 2, 3, 4], "each row keeps its first object")

func press_at(list: RoomList, point: Vector2, twice: bool = false) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.double_click = twice
	press.position = list.get_global_transform_with_canvas() * point
	root.push_input(press, true)

func card() -> void:
	var info := InfoBar.new()
	info.size = Vector2(760.0, 500.0)
	root.add_child(info)
	var chosen: Array[int] = [-1, -1]
	info.selection = func() -> int: return chosen[0]
	info.target = func() -> int: return chosen[1]
	info.show_room("Camp", "", "1", "1")
	info.show_present_entries(soldiers(), [])
	await settle(3)
	var list: RoomList = info.people_list
	check(list.rows.size() == 6 and not list.rows[0].has("runs"), "classic keeps a row a figure and MUME's sentences")
	info.set_modern_mode(true)
	await settle(3)
	check_eq(keys(list.rows), [1, 2, 5, 6], "modern folds")
	var pressed: Array[int] = []
	info.row_pressed.connect(func(_kind: StringName, key: Variant, _press: InputEventMouseButton) -> void: pressed.append(TypedRead.int_val(key)))
	press_at(list, list.row_rect(1).get_center())
	check_eq(pressed, [2], "a press on a fold is a press on its first")
	chosen[1] = 2
	await settle(3)
	check_eq(keys(list.rows), [1, 2, 3, 5, 6], "the target leaves the fold")
	press_at(list, list.fold_rect(2).get_center())
	check_eq(pressed, [2], "a press on the count sends nothing")
	check_eq(keys(list.rows), [1, 2, 3, 4, 5, 6], "and unfolds")
	press_at(list, list.row_rect(2).get_center(), true)
	check_eq(pressed, [2], "the second half of a double click on it sends nothing either")
	var time: Array[int] = [1000]
	list.clock = func() -> int: return time[0]
	list.point_at(list.row_rect(2).get_center())
	check_eq(info.hovered_person(), 3, "the row under the pointer names its figure")
	var fewer: Array[Dictionary] = soldiers()
	fewer.remove_at(1)
	info.show_present_entries(fewer, [])
	press_at(list, list.row_rect(2).get_center())
	check_eq(pressed, [2], "a press right after the row under the pointer changed does nothing")
	time[0] += RoomList.SETTLE_MSEC
	press_at(list, list.row_rect(2).get_center())
	check_eq(pressed, [2, 4], "and counts again once it has settled")
	var turned: Array[Dictionary] = fewer.duplicate(true)
	turned[1]["fighting"] = "you"
	info.show_present_entries(turned, [])
	check(list.pulses.has(3) and not list.pulses.has(1), "whoever turns on you flashes, the one already on you does not")
	check_eq(keys(list.rows)[0], 1, "and the order stays MUME's")
	list.size.y = list.line_height()
	list.scroll = 0.0
	check_eq(list.attackers_out_of_sight(), Vector2i(0, 1), "attackers below the edge are counted")
	info.set_classical_peek(true)
	check(not list.rows[0].has("runs") and not list.marked, "a held peek shows MUME's own lines")
	info.set_classical_peek(false)
	var ways: Array[Dictionary] = [{"direction": "east", "flags": PackedStringArray()}, {"direction": "down", "flags": PackedStringArray(["deathtrap"])}]
	info.show_exits(ways)
	info.set_notices_shown(false)
	check(info.confirm_way("east"), "a plain way goes at once")
	check(not info.confirm_way("down") and info.notice.visible, "a death trap asks first")
	check(info.confirm_way("down"), "and goes at the second click")
	check(not info.confirm_way("down"), "which counts once")
	info.process_frame_work(InfoBar.DEATHTRAP_SECONDS + 0.1)
	check(not info.confirm_way("down"), "a late second click asks again")
	info.free()
