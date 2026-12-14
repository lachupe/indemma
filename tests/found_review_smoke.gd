# tier: fast
extends "res://tests/test_support.gd"

# The found layer's diff and review (docs/current/map-knowledge.md, "The found layer"; FoundReview.diff(), accept(), reject()):
# synthetic, no map.
#
# A run's proposals against the stored file are one entry per change, numbered, in the review's order with the flagged
# first, each with its hash. Accepting writes the entry's value into the found file: a space added, a gone one retired
# for good, a field changed, a room moved, a sky set. Rejecting an added space writes `{"state": "rejected", "origin":
# "hand", "evidence": why}` into the hand's spaces layer, which OverlayIO reads as it reads today's rejections; the next
# run does not propose it again. Rejecting a change holds its hash in `held`: the same proposal is not asked again, a
# different one is, and accepting a later proposal clears the hold. A rejected `gone` keeps the space. The diff file
# reads back as written.
#
#   ./run.sh --headless --script tests/found_review_smoke.gd

## Where the test writes: a folder of its own (test_path()), removed at the end.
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

## The entries of `entries` of `type` about `id`.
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

	# The run: the cave gains a room, the hole is gone, the den is renamed and flagged, a new space, a moved room and a
	# room taken off its rule's position, a sky changed.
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

	# Flagged first within a type.
	var two: Dictionary = next.duplicate(true)
	two["spaces"]["cave:mume:2"] = space([40, 41], 2, "Plain")
	two["spaces"]["cave:mume:3"] = space([42, 43], 3, "Flagged", ["maze"])
	var added: Array = FoundReview.diff(stored, two).filter(func(change: Dictionary) -> bool: return change["type"] == "added").map(
		func(change: Dictionary) -> String: return change["id"])
	check(added == ["cave:mume:3", "cave:mume:2", "tower:mume:30"], "flagged first among the added: %s" % [added])

	# The diff file reads back.
	var diff_path: String = dir + "/found.diff.json"
	check(AtomicFile.write_text(diff_path, FoundReview.diff_text(entries)) == OK, "the diff writes")
	var errors: Array[String] = []
	var back: Array[Dictionary] = FoundReview.read_diff(diff_path, errors)
	check(errors.is_empty() and back.size() == entries.size() and OverlayIO.same(back[2], entries[2]), "the diff reads back as written")

	# Accept: the rooms change, the gone space, what the rules say of the den (its flags), the move, the unmove and the sky.
	var found: Dictionary = stored.duplicate(true)
	FoundReview.accept(found, FoundReview.pick(back, [2, 3, 5, 6, 7, 8] as Array[int]))
	check(found["spaces"]["cave:mume:20"]["flags"] == ["split place"] and found["spaces"]["cave:mume:20"]["name"] == "Den",
		"accepting a said entry stores the rules' words, not the name it leaves to its own entry: %s" % [found["spaces"]["cave:mume:20"]])
	check(OverlayIO.same(found["spaces"]["cave:mume:1"]["rooms"], keys([2, 3, 4, 5, 6, 7])), "accepting a rooms entry stores the new members")
	check(not found["spaces"].has("cave:mume:10") and found["retired"] == ["cave:mume:10"], "accepting a gone space retires its id")
	check(OverlayIO.same(found["rooms"].get("mume:60", {}).get("position"), next["rooms"]["mume:60"]["position"]) and not found["rooms"].has("mume:50"),
		"accepting moves and unmoves the rooms: %s" % [found["rooms"]])
	check(found["facts"]["sky"]["mume:2"] == "roofed", "accepting a sky sets it")
	check(FoundLayer.validate(found).is_empty(), "the accepted file checks: %s" % FoundLayer.validate(found))
	# A room's facts beside a rule's move (landing 5): one `found` entry each, accepted set or cleared.
	var facts_before: Dictionary = FoundLayer.empty({"tool": 1})
	facts_before["rooms"] = {"mume:80": {"found": {"banks": [["mume:81", "mume:82", 1]]}}}
	var facts_after: Dictionary = FoundLayer.empty({"tool": 1})
	facts_after["rooms"] = {"mume:70": {"position": {"at": [3, 3, 0], "was": [3, 5, 0], "origin": "rule", "rule": "L-4", "evidence": "a flet"},
		"found": {"move": {"how": "over its way up", "anchor": "mume:71", "way": "up", "start": "mume:70", "n": 0}}}}
	var facts_diff: Array[Dictionary] = FoundReview.diff(facts_before, facts_after)
	var facts_types: Array = facts_diff.map(func(change: Dictionary) -> String: return "%s %s %s" % [change["type"], change["id"], change["rule_id"]])
	check(facts_types == ["moved mume:70 L-4", "found mume:70 L-4", "found mume:80 L-2a"], "a room's facts are a `found` entry after the moves: %s" % [facts_types])
	FoundReview.accept(facts_before, facts_diff)
	check(OverlayIO.same(facts_before["rooms"], facts_after["rooms"]) and FoundLayer.validate(facts_before).is_empty(),
		"accepting them sets the move's facts and clears the banks: %s" % [facts_before["rooms"]])
	var unflagged: Array[Dictionary] = FoundReview.pick(entries, [] as Array[int], true)
	check(unflagged.size() == entries.size() - 2, "--unflagged picks all but the flagged")

	# Reject the added space: the hand's spaces layer turns it down as today, and OverlayIO reads that layer.
	var spaces_layer: Dictionary = OverlaySchema.empty()
	FoundReview.reject(found, spaces_layer, FoundReview.pick(back, [1] as Array[int]), "not a tower", "2026-10-02")
	check(OverlayIO.same(spaces_layer["spaces"]["tower:mume:30"], {"state": "rejected", "origin": "hand", "evidence": "not a tower"}),
		"a rejected new space is `state: rejected` in spaces.json: %s" % [spaces_layer["spaces"]])
	var spaces_path: String = dir + "/spaces.json"
	check(AtomicFile.write_text(spaces_path, OverlayIO.layout(spaces_layer)) == OK, "the spaces layer writes")
	var reader := MapOverlay.new()
	check(not OverlayIO.read_file(reader, spaces_path).is_empty(), "OverlayIO reads the rejection as it reads today's: %s" % reader.error)
	check(not found["spaces"].has("tower:mume:30"), "a rejected new space is not stored")

	# Reject the rename: held by its hash, and not asked again.
	FoundReview.reject(found, spaces_layer, FoundReview.pick(back, [4] as Array[int]), "the den is a den", "2026-10-02")
	var held: Dictionary = found["held"]["cave:mume:20"]["name"]
	check(held["proposed"] == of(entries, "name", "cave:mume:20")[0]["hash"] and held["why"] == "the den is a den" and held["on"] == "2026-10-02",
		"a rejected change is held with its hash: %s" % [held])
	check(found["spaces"]["cave:mume:20"]["name"] == "Den", "and the stored value stays")
	var shipped: Dictionary = {"spaces.json": spaces_layer}
	var again: Array[Dictionary] = FoundReview.diff(found, next, matched, shipped)
	var left: Array = again.map(func(change: Dictionary) -> String: return "%s %s" % [change["type"], change["id"]])
	check(left.is_empty(), "the held rename and the rejected space are not asked again: %s" % [left])

	# A different proposal for the held field is asked again; accepting it clears the hold.
	var renamed: Dictionary = next.duplicate(true)
	renamed["spaces"]["cave:mume:20"]["name"] = "Lair of the Wolf"
	var asked: Array[Dictionary] = FoundReview.diff(found, renamed, matched, shipped)
	check(asked.size() == 1 and asked[0]["type"] == "name" and asked[0]["after"] == "Lair of the Wolf", "a different proposal is asked: %s" % [asked])
	FoundReview.accept(found, asked)
	check(found["spaces"]["cave:mume:20"]["name"] == "Lair of the Wolf" and not found["held"].has("cave:mume:20"),
		"accepting it stores it and clears the hold: %s" % [found["held"]])

	# A rejected gone keeps the space, frozen, and is not asked again.
	var without: Dictionary = renamed.duplicate(true)
	without["spaces"].erase("cave:mume:20")
	var gone: Array[Dictionary] = of(FoundReview.diff(found, without, {}, shipped), "gone", "cave:mume:20")
	check(gone.size() == 1, "the den's going is proposed")
	FoundReview.reject(found, spaces_layer, gone, "keep the den", "2026-10-02")
	check(found["spaces"].has("cave:mume:20") and found["held"]["cave:mume:20"].has("gone"), "a rejected gone keeps the space, held")
	check(of(FoundReview.diff(found, without, {}, shipped), "gone", "cave:mume:20").is_empty(), "and is not asked again")
	check(FoundLayer.validate(found).is_empty(), "the file with its holds checks: %s" % FoundLayer.validate(found))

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
	var fact_rejected: Array[Dictionary] = of(all_facts_diff, "masonry", "mume:6") + of(all_facts_diff, "aloft", "mume:8")
	var fact_accepted: Array[Dictionary] = all_facts_diff.filter(func(change: Dictionary) -> bool:
		return not (change["type"] == "masonry" and change["id"] == "mume:6") and not (change["type"] == "aloft" and change["id"] == "mume:8"))
	FoundReview.accept(all_facts_before, fact_accepted)
	FoundReview.reject(all_facts_before, OverlaySchema.empty(), fact_rejected, "hold non-sky facts", "2026-12-14")
	check(all_facts_before["facts"]["sky"]["mume:1"] == "roofed"
		and all_facts_before["facts"]["masonry"]["mume:2"]["finish"] == "finished"
		and not all_facts_before["facts"]["masonry"].has("mume:6")
		and all_facts_before["facts"]["maze"] == ["mume:7"]
		and all_facts_before["facts"]["aloft"] == ["mume:4"]
		and all_facts_before["facts"]["chamber"] == [],
		"accepted facts apply and rejected masonry/aloft stay held: %s" % [all_facts_before["facts"]])
	check(FoundReview.diff(all_facts_before, all_facts_after).is_empty(), "held masonry and aloft proposals are not asked again")
	check(FoundLayer.validate(all_facts_before).is_empty(), "the file with held non-sky facts validates: %s" % FoundLayer.validate(all_facts_before))
	var bad_masonry: Dictionary = all_facts_before.duplicate(true)
	bad_masonry["facts"]["masonry"]["mume:2"] = "not-an-object"
	check(not FoundLayer.validate(bad_masonry).is_empty(), "non-object masonry fact is refused")

	DirAccess.remove_absolute(diff_path)
	DirAccess.remove_absolute(spaces_path)
	end_test(1 if failed else 0)
