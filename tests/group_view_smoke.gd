# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func member(id: int, name: String) -> Dictionary:
	return {"id": id, "name": name, "type": "player"}


func group(count: int) -> Array[Dictionary]:
	var names: PackedStringArray = ["Gandalf", "Sam", "Merry", "Pippin", "Gimli", "Legolas", "Boromir", "Aragorn", "Frodo", "Bilbo", "Elrond", "Glorfindel", "Arwen", "Eowyn"]
	var out: Array[Dictionary] = []
	for index: int in range(count):
		out.append(member(index + 2, names[index]))
	return out


func tiers(rows: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in rows:
		out[row["name"]] = row["tier"]
	return out


func counted(rows: Array[Dictionary], tier: StringName) -> int:
	return rows.filter(func(row: Dictionary) -> bool: return row["tier"] == tier).size()


func run() -> void:
	var shipped: Dictionary = GroupView.clean({})
	for size: int in [0, 1, 4, 5, 11, 14]:
		var rows: Array[Dictionary] = GroupView.arrange(group(size), shipped)
		check(counted(rows, GroupView.CORE) == mini(size, int(shipped["core_places"])), "a group of %d fills the core places first" % size)
		check(counted(rows, GroupView.CORE) + counted(rows, GroupView.SMALL) == mini(size, int(shipped["most_shown"])),
			"a group of %d shows no more than the most shown" % size)
		check(counted(rows, GroupView.NONE) == maxi(0, size - int(shipped["most_shown"])), "and the rest have no place (%d)" % size)
		var places: Array = rows.filter(func(row: Dictionary) -> bool: return int(row["place"]) >= 0).map(func(row: Dictionary) -> int: return row["place"])
		places.sort()
		check(places == range(places.size()), "the places of a group of %d run without a gap" % size)

	var chosen: Dictionary = GroupView.clean({"core_places": 2, "most_shown": 4, "members": [
		{"name": "Gimli", "as": "core"}, {"name": "Sam", "as": "small"}, {"name": "Merry", "as": "hidden"}, {"name": "Gimli", "as": "hidden"},
		{"name": "x", "as": "core"}, {"name": "Pippin", "as": "nonsense"}]})
	check((chosen["members"] as Array).size() == 3, "a name twice keeps its first entry; a bad name or choice is dropped: %s" % [chosen["members"]])
	var seen: Dictionary = tiers(GroupView.arrange(group(7), chosen))
	check(seen["Gimli"] == GroupView.CORE and seen["Gandalf"] == GroupView.CORE, "a hand-chosen core member takes a place before an automatic one: %s" % seen)
	check(seen["Sam"] == GroupView.SMALL, "a member stored small is never core")
	check(seen["Merry"] == GroupView.HIDDEN, "a hidden member has no card")
	check(seen["Pippin"] == GroupView.SMALL and seen["Legolas"] == GroupView.NONE and seen["Boromir"] == GroupView.NONE,
		"automatic members take the small bars left, then no place: %s" % seen)
	var joined: Array[Dictionary] = group(7)
	joined.append(member(40, "Eowyn"))
	var after: Dictionary = tiers(GroupView.arrange(joined, chosen))
	for name: String in seen:
		check(after[name] == seen[name], "a joiner beyond capacity moves nobody (%s)" % name)
	check(after["Eowyn"] == GroupView.NONE, "and takes no place")
	var regrouped: Array[Dictionary] = group(7)
	regrouped.reverse()
	for row: Dictionary in regrouped:
		row["id"] = int(row["id"]) + 100
	var again: Dictionary = tiers(GroupView.arrange(regrouped, chosen))
	check(again["Gimli"] == GroupView.CORE and again["Sam"] == GroupView.SMALL and again["Merry"] == GroupView.HIDDEN,
		"a hand choice outlives a regroup with new ids and another order: %s" % again)
	var without: Array[Dictionary] = group(7).filter(func(row: Dictionary) -> bool: return row["name"] != "Gimli")
	var moved: Dictionary = tiers(GroupView.arrange(without, chosen))
	check(moved["Gandalf"] == GroupView.CORE and moved["Merry"] == GroupView.HIDDEN and moved["Sam"] == GroupView.SMALL and moved["Pippin"] == GroupView.CORE,
		"a core member leaving lets the next automatic member up; a stored small member stays small: %s" % moved)
	var tight: Dictionary = tiers(GroupView.arrange(group(7), shipped, 1, 2))
	check(tight.values().count(GroupView.CORE) == 1 and tight.values().count(GroupView.SMALL) == 2, "what fits cuts the capacity: %s" % tight)

	var dragged: Dictionary = GroupView.clean({"core_places": 2, "most_shown": 3, "order": ["merry", "Sam", "gandalf", "sam", "x"]})
	check(dragged["order"] == (["merry", "sam", "gandalf"] as Array[String]), "the dragged order keeps each name once: %s" % [dragged["order"]])
	check(GroupView.shown_keys(GroupView.arrange(group(5), dragged)) == (["merry", "sam", "gandalf"] as Array[String]),
		"members stand in the dragged order, the others after them")
	dragged["members"] = [{"name": "Gimli", "as": "core"}]
	var picked: Array[Dictionary] = GroupView.arrange(group(5), dragged)
	check(tiers(picked)["Gimli"] == GroupView.CORE and tiers(picked)["Merry"] == GroupView.CORE and tiers(picked)["Sam"] == GroupView.SMALL,
		"a hand-chosen core member keeps a core place whatever the dragged order: %s" % tiers(picked))

	var asking: Dictionary = GroupView.clean({"new_members": "ask", "members": [{"name": "Sam", "as": "auto"}, {"name": "Merry", "as": "hidden"}]})
	var asked: Dictionary = tiers(GroupView.arrange(group(4), asking))
	check(asked["Sam"] == GroupView.CORE, "with new members asked, an enabled member is shown: %s" % asked)
	check(asked["Gandalf"] == GroupView.WAITING and asked["Pippin"] == GroupView.WAITING, "and a member never enabled waits, with no place")
	check(asked["Merry"] == GroupView.HIDDEN, "a hidden member stays hidden")

	var state := GroupState.new()
	var view := GroupView.new()
	root.add_child(view)
	view.watch(state)
	var heard: Array = []
	view.changed.connect(func() -> void: heard.append(true))
	state.apply_set([{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Gandalf", "type": "player"},
		{"id": 3, "name": "Sam", "type": "player"}, {"id": 4, "name": "a black wolf", "type": "npc"}])
	check(not heard.is_empty(), "the view says when the group changes")
	check(view.players().size() == 2, "the player and the followers are no members to place: %s" % [view.players()])
	check(view.shown_as(2) == GroupView.CORE and view.is_group_shown(2), "a member is shown by the shipped settings")
	view.choose("Sam", GroupView.HIDDEN)
	check(view.shown_as(3) == GroupView.HIDDEN and not view.is_group_shown(3), "hiding a member takes it from every group view")
	view.choose("Sam", GroupView.AUTO)
	check(view.shown_as(3) == GroupView.CORE and (view.settings()["members"] as Array).is_empty(), "back to automatic stores nothing")
	view.set_value("new_members", GroupView.NEW_ASK)
	check(view.shown_as(2) == GroupView.WAITING and not view.is_group_shown(2), "asked for new members, nobody appears unasked")
	view.enable("Gandalf")
	check(view.shown_as(2) == GroupView.CORE and view.shown_as(3) == GroupView.WAITING, "enabling one member shows that member only")
	view.set_value("core_places", 20)
	check(int(view.settings()["core_places"]) == GroupView.CORE_MOST, "the core places are held to their most")
	var profile: Dictionary = {}
	var second := GroupView.new()
	root.add_child(second)
	second.open(null, profile)
	second.choose("Gimli", GroupView.SMALL)
	var third := GroupView.new()
	root.add_child(third)
	third.open(null, profile)
	check(third.settings() == second.settings() and not (third.settings()["members"] as Array).is_empty(), "the choices are read back from the profile")
	view.queue_free()
	second.queue_free()
	third.queue_free()
	state.free()
	await settle()
	print("group_view_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
