# tier: fast
extends "res://tests/test_support.gd"

var dir: String = ""

var failed: bool = false

static func keys(numbers: Array) -> Array:
	var result: Array = []
	for n: Variant in numbers:
		result.append("mume:%d" % int(n))
	return result

static func space(rooms: Array, anchor: int, name: String, flags: Array = []) -> Dictionary:
	return {"origin": "rule", "rule": "cave", "rule_id": "S-8", "rooms": keys(rooms), "name": name, "flags": flags,
		"front": "mume:%d north" % anchor, "evidence": "under rock"}

static func of(entries: Array[Dictionary], type: String, id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for change: Dictionary in entries:
		if change["type"] == type and change["id"] == id:
			result.append(change)
	return result

func run() -> void:
	dir = test_path("found_review_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var stored: Dictionary = FoundLayer.empty({"tool": 1})
	stored["spaces"] = {"cave:mume:1": space([2, 3, 4, 5, 6], 1, "Cave"), "cave:mume:10": space([11, 12], 10, "Hole"),
		"cave:mume:20": space([21, 22, 23], 20, "Den")}
	stored["rooms"] = {"mume:50": {"position": {"at": [1, 2, 0], "origin": "rule", "rule": "L-4", "evidence": "a flet"}}}
	stored["facts"] = {"sky": {"mume:2": "underground"}}

	var next: Dictionary = FoundLayer.empty({"tool": 1})
	next["spaces"] = {"cave:mume:1": space([2, 3, 4, 5, 6, 7], 1, "Cave"), "cave:mume:20": space([21, 22, 23], 20, "Lair", ["split place"]),
		"tower:mume:30": space([31, 32], 30, "Tower")}
	next["rooms"] = {"mume:60": {"position": {"at": [5, 5, 0], "origin": "rule", "rule": "L-2b", "evidence": "under a bridge"}}}
	next["facts"] = {"sky": {"mume:2": "roofed"}}
	var matched: Dictionary = {"into": {"cave:mume:10": "cave:mume:1"}}
	var layers: Dictionary = {"spaces.json": {"spaces": {"cave:mume:1": {"display": "portal"}},
		"rooms": {"mume:4": {"position": {"at": [0, 0], "frame": "cave:mume:1"}}}}}
	var entries: Array[Dictionary] = FoundReview.diff(stored, next, matched, layers)
	var types: Array = entries.map(func(change: Dictionary) -> String: return "%s %s" % [change["type"], change["id"]])
	check(types == ["added tower:mume:30", "gone cave:mume:10", "rooms cave:mume:1", "name cave:mume:20", "said cave:mume:20", "moved mume:60",
		"unmoved mume:50", "sky mume:2"], "one entry per change, in the review's order: %s" % [types])
	var numbered: bool = true
	for index: int in range(entries.size()):
		numbered = numbered and int(entries[index]["n"]) == index + 1 and str(entries[index]["hash"]).length() == 16
	check(numbered, "numbered from 1, each with its hash")
	var rooms: Dictionary = of(entries, "rooms", "cave:mume:1")[0]
	check(int(rooms["before"]) == 5 and int(rooms["after"]) == 6 and rooms["added"] == ["mume:7"] and (rooms["removed"] as Array).is_empty()
		and rooms["rule_id"] == "S-8", "a rooms entry counts and lists its keys: %s" % [rooms])
	check(rooms["hand"] == ["spaces.json: says display", "spaces.json: places 1 room in its frame"], "and says what the hand says of it: %s" % [rooms["hand"]])
	check(of(entries, "name", "cave:mume:20")[0]["flags"] == ["split place"], "S-16's flags are carried")
	check(str(of(entries, "gone", "cave:mume:10")[0]["evidence"]).contains("cave:mume:1"), "a gone space says where its rooms went")
	var lines: PackedStringArray = FoundReview.review_lines(entries)
	check(lines.size() == entries.size() + 8 and lines[0] == "added:" and lines[1].begins_with("   1  tower:mume:30"),
		"the review prints a line per entry under its type: %s" % ["\n".join(lines)])

	var two: Dictionary = next.duplicate(true)
	two["spaces"]["cave:mume:2"] = space([40, 41], 2, "Plain")
	two["spaces"]["cave:mume:3"] = space([42, 43], 3, "Flagged", ["maze"])
	var added: Array = FoundReview.diff(stored, two).filter(func(change: Dictionary) -> bool: return change["type"] == "added").map(
		func(change: Dictionary) -> String: return change["id"])
	check(added == ["cave:mume:3", "cave:mume:2", "tower:mume:30"], "flagged first among the added: %s" % [added])

	var diff_path: String = dir + "/found.diff.json"
	check(AtomicFile.write_text(diff_path, FoundReview.diff_text(entries)) == OK, "the diff writes")
	var errors: Array[String] = []
	var back: Array[Dictionary] = FoundReview.read_diff(diff_path, errors)
	check(errors.is_empty() and back.size() == entries.size() and OverlayIO.same(back[2], entries[2]), "the diff reads back as written")

	var facts_before: Dictionary = FoundLayer.empty({"tool": 1})
	facts_before["rooms"] = {"mume:80": {"found": {"banks": [["mume:81", "mume:82", 1]]}}}
	var facts_after: Dictionary = FoundLayer.empty({"tool": 1})
	facts_after["rooms"] = {"mume:70": {"position": {"at": [3, 3, 0], "was": [3, 5, 0], "origin": "rule", "rule": "L-4", "evidence": "a flet"},
		"found": {"move": {"how": "over its way up", "anchor": "mume:71", "way": "up", "start": "mume:70", "n": 0}}}}
	var facts_diff: Array[Dictionary] = FoundReview.diff(facts_before, facts_after)
	var facts_types: Array = facts_diff.map(func(change: Dictionary) -> String: return "%s %s %s" % [change["type"], change["id"], change["rule_id"]])
	check(facts_types == ["moved mume:70 L-4", "found mume:70 L-4", "found mume:80 L-2a"], "a room's facts are a `found` entry after the moves: %s" % [facts_types])

	var spaces_layer: Dictionary = OverlaySchema.empty()
	spaces_layer["spaces"]["tower:mume:30"] = {"state": "rejected", "origin": "hand", "evidence": "not a tower"}
	var spaces_path: String = dir + "/spaces.json"
	check(AtomicFile.write_text(spaces_path, OverlayIO.layout(spaces_layer)) == OK, "the spaces layer writes")
	var reader := MapOverlay.new()
	check(not OverlayIO.read_file(reader, spaces_path).is_empty(), "OverlayIO reads the rejection as it reads today's: %s" % reader.error)

	var held_found: Dictionary = next.duplicate(true)
	held_found["spaces"].erase("tower:mume:30")
	held_found["spaces"]["cave:mume:20"]["name"] = "Den"
	held_found["held"] = {"cave:mume:20": {"name": {"proposed": of(entries, "name", "cave:mume:20")[0]["hash"], "why": "the den is a den", "on": "2026-10-02"}}}
	var shipped: Dictionary = {"spaces.json": spaces_layer}
	var again: Array[Dictionary] = FoundReview.diff(held_found, next, matched, shipped)
	check(again.is_empty(), "the held rename and the rejected space are not asked again: %s" % [again])

	var renamed: Dictionary = next.duplicate(true)
	renamed["spaces"]["cave:mume:20"]["name"] = "Lair of the Wolf"
	var asked: Array[Dictionary] = FoundReview.diff(held_found, renamed, matched, shipped)
	check(asked.size() == 1 and asked[0]["type"] == "name" and asked[0]["after"] == "Lair of the Wolf", "a different proposal is asked: %s" % [asked])

	var all_facts_before: Dictionary = FoundLayer.empty({"tool": 1})
	all_facts_before["facts"] = {
		"sky": {"mume:1": "underground"},
		"masonry": {"mume:2": {"drawer": "shell", "masonry": "natural", "hewn": false, "cut_kit": "", "finish": "natural"}},
		"maze": ["mume:3"],
		"aloft": ["mume:4"],
		"chamber": ["mume:5"],
	}
	var all_facts_after: Dictionary = FoundLayer.empty({"tool": 1})
	all_facts_after["facts"] = {
		"sky": {"mume:1": "roofed"},
		"masonry": {
			"mume:2": {"drawer": "shell", "masonry": "worked", "hewn": true, "cut_kit": "dwarf", "finish": "finished"},
			"mume:6": {"drawer": "shell", "masonry": "natural", "hewn": false, "cut_kit": "", "finish": "natural"},
		},
		"maze": ["mume:7"],
		"aloft": ["mume:4", "mume:8"],
		"chamber": [],
	}
	var all_facts_diff: Array[Dictionary] = FoundReview.diff(all_facts_before, all_facts_after)
	var all_facts_order: Array = all_facts_diff.map(func(change: Dictionary) -> String: return "%s %s" % [change["type"], change["id"]])
	check(all_facts_order == ["sky mume:1", "masonry mume:2", "masonry mume:6", "maze mume:3", "maze mume:7", "aloft mume:8", "chamber mume:5"],
		"all five fact families diff in TYPES order: %s" % [all_facts_order])
	var held_facts: Dictionary = all_facts_after.duplicate(true)
	(held_facts["facts"]["masonry"] as Dictionary).erase("mume:6")
	(held_facts["facts"]["aloft"] as Array).erase("mume:8")
	held_facts["held"] = {
		"mume:6": {"masonry": {"proposed": of(all_facts_diff, "masonry", "mume:6")[0]["hash"], "why": "hold", "on": "2026-12-14"}},
		"mume:8": {"aloft": {"proposed": of(all_facts_diff, "aloft", "mume:8")[0]["hash"], "why": "hold", "on": "2026-12-14"}},
	}
	check(FoundReview.diff(held_facts, all_facts_after).is_empty(), "held masonry and aloft proposals are not asked again")
	check(FoundLayer.validate(held_facts).is_empty(), "the file with held non-sky facts validates: %s" % FoundLayer.validate(held_facts))
	var bad_masonry: Dictionary = held_facts.duplicate(true)
	bad_masonry["facts"]["masonry"]["mume:2"] = "not-an-object"
	check(not FoundLayer.validate(bad_masonry).is_empty(), "non-object masonry fact is refused")

	DirAccess.remove_absolute(diff_path)
	DirAccess.remove_absolute(spaces_path)
	end_test(1 if failed else 0)
