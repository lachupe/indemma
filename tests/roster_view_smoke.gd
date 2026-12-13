# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void:
	call_deferred("run")

func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at: int in 100:
		out.append({"name": "N%03d" % at, "race": ["man", "orc", "elf", "tro"][at % 4], "class": ["W", "M"][at % 2], "level": at, "logon": "%d days" % (at % 7 + 1)})
	out.append({"name": "Porien", "lvl": "Mc", "logon": "8 days"})
	out.append({"name": "Gjurza", "race": "orc", "level": 40, "playing": true})
	return out

func run() -> void:
	var view := RosterView.new()
	var all: Array[Dictionary] = entries()
	check(view.filtered(all).size() == 102, "no filter: all 102 stay in MUME's order")
	view.side = RosterView.FREE
	check(view.filtered(all).size() == 50, "Free Peoples: men and elves, a race-less row is neither: %d" % view.filtered(all).size())
	view.side = &""
	view.query = "porien"
	check(view.filtered(all).size() == 1, "search by name, any case")
	view.query = ""
	view.sort = RosterView.SORT_LEVEL
	check(str(view.filtered(all)[0].get("name")) == "N099" and str(view.filtered(all).back().get("name")) == "Porien", "Level ↓, a character with no level last")
	view.sort = RosterView.SORT_RECENT
	check(str(view.filtered(all)[0].get("name")) == "Gjurza", "Last played: the one in the game first")
	view.sort = RosterView.SORT_NAME
	view.set_pinned("N050", true)
	view.set_pinned("n010", true)
	var top: Array[Dictionary] = view.filtered(all)
	check(str(top[0].get("name")) == "N010" and str(top[1].get("name")) == "N050" and str(top[2].get("name")) == "Gjurza", "pins first, then the sort")
	check(view.pinned_names().size() == 2, "pins are kept case-blind")
	check(RosterView.races_in(all) == PackedStringArray(["man", "orc", "elf", "tro"]), "the races that appear, in order of appearance")
	end_test(0)
