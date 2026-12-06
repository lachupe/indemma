# tier: fast
extends "res://tests/test_support.gd"

# The found layer's ids across runs (docs/current/map-knowledge.md, "The found layer"; FoundMatch.match_ids()), and its format and
# keys: synthetic, no map.
#
# The matcher: the first run takes today's ids; a find whose today's id is stored keeps it when Jaccard >= 0.5; an
# anchor moved one room keeps the id by overlap; a split keeps the id in the larger part and a merge takes the larger
# part's id, the other gone (and where its rooms went); a pair at Jaccard 0.4 keeps the id only with the same anchor;
# the anchor bonus and then the lower id break ties; a three-way split below 0.5 keeps the id in the largest part; a
# new find whose id is stored, retired or given already this run gets `#2`, `#3` on its base, never a used id; a
# parent's id follows its match; a hand's space takes no part.
#
# The format: a file written and read back is the same, a space to a line; a bad field is refused; OverlayIO reads a
# found file apart (MapOverlay.found), never into `data`, with its rooms bound to the map's ids; SpaceRulesLoad.as_rules()
# gives SpaceRules' shape; FoundLayer.check() never tells this map from another (ADR 0255): the stored answers hold on an edited
# map, by their keys.
#
#   ./run.sh --headless --script tests/found_ids_smoke.gd

## Where the test writes: a folder of its own (test_path()), removed at the end.
var dir: String = ""

var failed: bool = false

## A find or a stored space: its rooms `mume:<n>` for each n of `rooms`, entered from `anchor` into `to`.
static func space(rooms: Array, anchor: int = -1, to: int = -1, parent: String = "") -> Dictionary:
	var keys: Array = []
	for n: Variant in rooms:
		keys.append("mume:%d" % int(n))
	var result: Dictionary = {"rooms": keys, "origin": "rule", "rule": "cave"}
	if anchor >= 0:
		result["front"] = "mume:%d north" % anchor
		if to >= 0 and to != int(rooms[0]):
			result["into"] = "mume:%d" % to
	if not parent.is_empty():
		result["parent"] = parent
	return result

static func stored_of(spaces: Dictionary, retired: Array = []) -> Dictionary:
	var file: Dictionary = FoundLayer.empty({"tool": 1})
	file["spaces"] = spaces
	file["retired"] = retired
	return file

func run() -> void:
	matcher_checks()
	adopt_checks()
	format_checks()
	end_test(1 if failed else 0)

func matcher_checks() -> void:
	# The first run: nothing stored, every find takes today's id.
	var finds: Dictionary = {"cave:mume:1": space(range(2, 8), 1), "tower:mume:20": space(range(21, 25), 20),
		"cave:mume:1>mume:30": space(range(30, 33), 1, 30)}
	var first: Dictionary = FoundMatch.match_ids(finds, FoundLayer.empty())
	var all_today: bool = true
	for id: String in finds:
		all_today = all_today and first["ids"][id] == id and first["how"][id] == "new"
	check(all_today and (first["gone"] as Array).is_empty(), "the first run takes today's ids: %s" % [first])

	# The same find again keeps its id; one whose anchor moved a room keeps it by overlap.
	var stored: Dictionary = stored_of({"cave:mume:1": space(range(2, 8), 1), "tower:mume:20": space(range(21, 25), 20)})
	var again: Dictionary = FoundMatch.match_ids({"cave:mume:1": space(range(2, 8), 1), "tower:mume:19": space(range(20, 25), 19, 21)}, stored)
	check(again["ids"]["cave:mume:1"] == "cave:mume:1" and again["how"]["cave:mume:1"] == "exact", "the same find keeps its id: %s" % [again])
	check(again["ids"]["tower:mume:19"] == "tower:mume:20" and again["how"]["tower:mume:19"] == "overlap",
		"an anchor moved one room keeps the id by overlap: %s" % [again])
	check((again["gone"] as Array).is_empty(), "nothing gone when every space is found again: %s" % [again["gone"]])

	# Exact needs Jaccard >= 0.5: today's id with a third of the rooms is new, and the stored one is gone.
	var shrunk: Dictionary = FoundMatch.match_ids({"cave:mume:1": space([2, 3, 40, 41, 42, 43], 1)},
		stored_of({"cave:mume:1": space(range(2, 8), 1)}))
	# Jaccard 2/10, but the same anchor: still below ANCHOR_SHARE, so not kept, and the id is taken: #2.
	check(shrunk["ids"]["cave:mume:1"] == "cave:mume:1#2" and shrunk["gone"] == ["cave:mume:1"],
		"a find sharing 2 of 10 rooms is new, under #2, and the stored space gone: %s" % [shrunk])

	# Split: one stored space of 10 found as 6 and 4; the 6 keeps the id, the 4 is new and says where it came from.
	var split: Dictionary = FoundMatch.match_ids({"cave:mume:100": space(range(1, 7), 100), "cave:mume:7": space(range(7, 11), 50)},
		stored_of({"cave:mume:0": space(range(1, 11), 0)}))
	check(split["ids"]["cave:mume:100"] == "cave:mume:0" and split["ids"]["cave:mume:7"] == "cave:mume:7"
		and split["from"].get("cave:mume:7") == "cave:mume:0", "a split keeps the id in the larger part: %s" % [split])

	# Merge: stored 6 and 4 found as one of 10; the 6's id is kept, the 4 is gone into it.
	var merge: Dictionary = FoundMatch.match_ids({"cave:mume:200": space(range(1, 11), 200)},
		stored_of({"cave:mume:A": space(range(1, 7), 0), "cave:mume:B": space(range(7, 11), 0)}))
	check(merge["ids"]["cave:mume:200"] == "cave:mume:A" and merge["gone"] == ["cave:mume:B"]
		and merge["into"].get("cave:mume:B") == "cave:mume:A", "a merge takes the larger part's id: %s" % [merge])

	# Jaccard 0.4 keeps the id only with the same anchor room.
	var low_stored: Dictionary = stored_of({"cave:mume:300": space(range(1, 8), 300)})
	var with_anchor: Dictionary = FoundMatch.match_ids({"cave:mume:301": space([1, 2, 3, 4, 20, 21, 22], 300, 1)}, low_stored)
	var without: Dictionary = FoundMatch.match_ids({"cave:mume:301": space([1, 2, 3, 4, 20, 21, 22], 301, 1)}, low_stored)
	check(with_anchor["ids"]["cave:mume:301"] == "cave:mume:300" and with_anchor["how"]["cave:mume:301"] == "overlap",
		"J = 0.4 with the same anchor keeps the id: %s" % [with_anchor])
	check(without["ids"]["cave:mume:301"] == "cave:mume:301" and without["gone"] == ["cave:mume:300"],
		"J = 0.4 without it is new: %s" % [without])

	# Two finds at J = 0.5 to one stored space: the one with the same anchor wins, whatever its id.
	var contest_stored: Dictionary = stored_of({"cave:mume:400": space(range(1, 9), 400)})
	# Each shares 6 of the stored 8 and brings 4 of its own, entered at a room of its own.
	var part_a: Array = [9, 10, 11, 12, 1, 2, 3, 4, 5, 6]
	var part_b: Array = [13, 14, 15, 16, 3, 4, 5, 6, 7, 8]
	var contest: Dictionary = FoundMatch.match_ids({"cave:mume:a": space(part_a, 999), "cave:mume:b": space(part_b, 400)}, contest_stored)
	check(contest["ids"]["cave:mume:b"] == "cave:mume:400" and contest["ids"]["cave:mume:a"] == "cave:mume:a",
		"the anchor bonus wins a tie of overlap: %s" % [contest])
	# The same without anchors: the lower find id.
	var tie: Dictionary = FoundMatch.match_ids({"cave:mume:b": space(part_b, 998), "cave:mume:a": space(part_a, 999)}, contest_stored)
	check(tie["ids"]["cave:mume:a"] == "cave:mume:400" and tie["ids"]["cave:mume:b"] == "cave:mume:b", "a tie goes to the lower id: %s" % [tie])

	# A three-way split, 5, 4 and 3 of 12, each below 0.5 and none at the anchor: the split pass keeps the id in the
	# largest part.
	var thirds: Dictionary = FoundMatch.match_ids({"cave:mume:p": space(range(1, 6), 77), "cave:mume:q": space(range(6, 10), 78),
		"cave:mume:r": space(range(10, 13), 79)}, stored_of({"cave:mume:500": space(range(1, 13), 500)}))
	check(thirds["ids"]["cave:mume:p"] == "cave:mume:500" and thirds["how"]["cave:mume:p"] == "split"
		and thirds["ids"]["cave:mume:q"] == "cave:mume:q" and thirds["ids"]["cave:mume:r"] == "cave:mume:r" and (thirds["gone"] as Array).is_empty(),
		"a three-way split keeps the id in the largest part: %s" % [thirds])
	# Two rooms of a dissolved keep of forty do not take the keep's id.
	var crumb: Dictionary = FoundMatch.match_ids({"house:mume:9000": space([1, 2], 9000)}, stored_of({"keep:mume:600": space(range(1, 41), 600)}))
	check(crumb["ids"]["house:mume:9000"] == "house:mume:9000" and crumb["gone"] == ["keep:mume:600"],
		"a small find in a dissolved large space is new: %s" % [crumb])

	# Retired and used ids are never given again; `#n` counts on the base.
	var retired: Dictionary = FoundMatch.match_ids({"cave:mume:700": space([1, 2], 700), "cave:mume:800#2": space([50, 51], 800)},
		stored_of({"cave:mume:800#2": space([60, 61, 62], 800)}, ["cave:mume:700", "cave:mume:700#2"]))
	check(retired["ids"]["cave:mume:700"] == "cave:mume:700#3", "a retired id and its #2 are never given again: %s" % [retired])
	check(retired["ids"]["cave:mume:800#2"] == "cave:mume:800#3" and retired["gone"] == ["cave:mume:800#2"],
		"a stored id another space held is not reused; #n counts on its base: %s" % [retired])
	check(FoundLayer.fresh_id("x:1", {}) == "x:1" and FoundLayer.fresh_id("x:1", {"x:1": true, "x:1#2": true}) == "x:1#3"
		and FoundLayer.fresh_id("x:1#5", {"x:1#5": true}) == "x:1#2", "fresh_id counts from #2 on the base")
	var reserved: Dictionary = FoundMatch.match_ids({"village:mume:1": space([1], 1)}, FoundLayer.empty(), ["village:mume:1"])
	check(reserved["ids"]["village:mume:1"] == "village:mume:1#2", "a reserved id is not taken: %s" % [reserved])

	# A parent's id follows its match.
	var nested: Dictionary = FoundMatch.match_ids({"cave:mume:901": space(range(1, 11), 901), "house:mume:3": space([3, 4], 2, 3, "cave:mume:901")},
		stored_of({"cave:mume:900": space(range(1, 11), 900)}))
	var next: Dictionary = FoundLayer.renamed({"cave:mume:901": space(range(1, 11), 901), "house:mume:3": space([3, 4], 2, 3, "cave:mume:901")}, nested)
	check(nested["ids"]["cave:mume:901"] == "cave:mume:900" and next["house:mume:3"]["parent"] == "cave:mume:900"
		and next.has("cave:mume:900"), "a parent's id follows its match: %s" % [next.keys()])

	# A hand's space in the file takes no part and is not gone.
	var hand: Dictionary = stored_of({"village:hobbiton": {"rooms": ["mume:1", "mume:2"], "origin": "hand"}})
	var with_hand: Dictionary = FoundMatch.match_ids({"cave:mume:1": space([1, 2], 1)}, hand)
	check(with_hand["ids"]["cave:mume:1"] == "cave:mume:1" and (with_hand["gone"] as Array).is_empty(), "a hand's space takes no part: %s" % [with_hand])

## A made-up map of five rooms, three with MUME ids, two by fingerprint only.
## derive()'s adoption of found.json's ids (TODO 2.22, SpaceRulesLoad.adopt_found_ids()): a space stored as `#2` takes that
## id, a new one whose today's id is retired gets `#2` on it, never the retired id, and its parent follows the match;
## the rules' own result is left as it was.
func adopt_checks() -> void:
	var map: MapCatalogue = make_map()
	var rules := SpaceRules.new(null, null)
	rules.entries[&"cave:1"] = {"members": ["1", "2"], "front": "3 north", "into": "1", "parent_id": &""}
	rules.entries[&"house:4"] = {"members": ["4", "5"], "into": "4", "parent_id": &"cave:1"}
	var found: Dictionary = {"spaces": {"cave:1#2": {"rooms": ["1", "2"], "origin": "rule", "front": "3 north"}},
		"retired": ["house:4"]}
	var adopted: SpaceRules = SpaceRulesLoad.adopt_found_ids(rules, found, map, null)
	var ids: Array = adopted.entries.keys()
	check(ids == [&"cave:1#2", &"house:4#2"], "derive() adopts the stored #2 id, and a new space never takes a retired id: %s" % [ids])
	check(adopted.entries.get(&"house:4#2", {}).get("parent_id") == &"cave:1#2", "and the parent follows its match: %s" % [adopted.entries])
	check(rules.entries.keys() == [&"cave:1", &"house:4"] and rules.entries[&"house:4"]["parent_id"] == &"cave:1",
		"while the rules' own result is left as it was: %s" % [rules.entries.keys()])
	check(str(adopted.adopted.get("cave:1", "")) in ["exact", "overlap"], "the stored space is matched by its rooms: %s" % [adopted.adopted])

func make_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var rooms: Array = [["1", "101", "Gate", Vector3i(0, 0, 0)], ["2", "102", "Hall", Vector3i(0, 1, 0)],
		["3", "103", "Stair", Vector3i(0, 2, 0)], ["4", "", "Cellar", Vector3i(1, 2, 0)], ["5", "", "Pit", Vector3i(2, 2, 0)]]
	for room: Array in rooms:
		var cell: Vector3i = room[3]
		map.index_room({"room_id": room[0], "server_id": room[1], "name": room[2], "attributes": {},
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["INDOORS"], "description": [room[2] + ".\n"]}, "exits": {}})
	map.source_hash = "f".repeat(64)
	map.source_path = "/maps/made_up.xml"
	return map

func format_checks() -> void:
	dir = test_path("found_ids_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var map: MapCatalogue = make_map()
	var cellar: String = map.stable_key("4")
	check(cellar == "mm:4", "the cellar, with no MUME id, is keyed by its map id (FIX.915): %s" % cellar)
	var file: Dictionary = FoundLayer.empty(FoundLayer.header({"tool": 1, "rules": "abc", "steps": "1-4"}))
	file["spaces"] = {
		"keep:mume:101": {"origin": "rule", "rule": "keep", "rule_id": "S-7", "rules": ["keep"], "rooms": ["mume:102", "mume:103", cellar],
			"front": "mume:101 north", "parent": "", "name": "The Keep", "kind": "keep",
			"icon": "house", "dark": false, "flags": [], "evidence": "3 rooms", "skies": {"roofed": 3}},
		"cave:%s" % cellar: {"origin": "rule", "rule": "cave", "rooms": [cellar, "mume:999"], "parent": "keep:mume:101", "into": cellar},
		"cave:mume:998": {"origin": "rule", "rule": "cave", "rooms": ["mume:998"]},
	}
	file["rooms"] = {"mume:103": {"position": {"at": [3, 4, 0], "was": [0, 2, 0], "origin": "rule", "rule": "L-4", "evidence": "a flet"}}}
	file["facts"] = {"sky": {"mume:101": "roofed", cellar: "underground"}, "maze": [cellar]}
	file["retired"] = ["cave:mume:5"]
	check(FoundLayer.validate(file).is_empty(), "a made file checks: %s" % FoundLayer.validate(file))

	var path: String = dir + "/found.json"
	check(FoundLayer.write(path, file) == OK, "the found file writes")
	var errors: Array[String] = []
	var read: Dictionary = FoundLayer.read(path, errors)
	check(errors.is_empty() and OverlayIO.same(read, file), "written and read back it is the same: %s" % [errors])
	var text: String = FileAccess.get_file_as_string(path)
	var keep_lines: int = 0
	for line: String in text.split("\n"):
		if line.contains("\"keep:mume:101\": {"):
			keep_lines += 1
			check(line.contains("mume:102") and line.contains("The Keep"), "a space is one line, its members on it")
	check(keep_lines == 1, "the keep is written on one line: %d" % keep_lines)
	check(FoundLayer.layout(read) == text, "writing it again gives the same bytes")
	check(FoundLayer.read(dir + "/none.json", errors).is_empty() and errors.is_empty(), "an absent file is empty, with no error")

	var bad: Dictionary = file.duplicate(true)
	bad["spaces"]["keep:mume:101"]["colour"] = "red"
	check(FoundLayer.validate(bad).contains("Unknown field 'colour'"), "an unknown field is refused: %s" % FoundLayer.validate(bad))
	bad = file.duplicate(true)
	bad["rooms"]["mume:103"]["position"]["origin"] = "hand"
	check(not FoundLayer.validate(bad).is_empty(), "a found position that is not the rules' is refused")
	bad = file.duplicate(true)
	bad["facts"]["sky"]["mume:101"] = "purple"
	check(not FoundLayer.validate(bad).is_empty(), "a sky that is none is refused")
	bad = file.duplicate(true)
	bad["found"]["format"] = FoundLayer.FORMAT + 1
	check(not FoundLayer.validate(bad).is_empty(), "a later format is refused")

	# Read with an overlay: kept apart, bound to the map's ids.
	var plain: String = dir + "/plain.json"
	var overlay_file: Dictionary = OverlaySchema.empty()
	overlay_file["rooms"] = {"mume:101": {"sky": "open"}}
	check(AtomicFile.write_text(plain, OverlayIO.layout(overlay_file)) == OK, "the plain overlay writes")
	var overlay := MapOverlay.new()
	var loaded: bool = OverlayMerge.load_files(overlay, [path, plain] as Array[String], map)
	check(loaded, "the found file loads with an overlay: %s" % overlay.error)
	check((overlay.data["spaces"] as Dictionary).is_empty() and not overlay.data["rooms"].has("3") and overlay.data["rooms"].has("1"),
		"nothing of the found file is in data: %s" % [overlay.data["rooms"].keys()])
	check((overlay.base["spaces"] as Dictionary).is_empty() and not overlay.base["rooms"].has("3"), "nor in base")
	check(overlay.sources.size() == 2, "both files are sources")
	var found: Dictionary = overlay.found
	check(found.has("spaces") and (found["spaces"] as Dictionary).has("keep:mume:101") and (found["spaces"] as Dictionary).has("cave:4"),
		"the found spaces are kept, the cellar's id bound to its map id: %s" % [(found.get("spaces", {}) as Dictionary).keys()])
	check(found["spaces"]["keep:mume:101"]["rooms"] == ["2", "3", "4"] and str(found["spaces"]["keep:mume:101"]["front"]).begins_with("1 "),
		"members and front are bound to map ids: %s" % [found["spaces"]["keep:mume:101"]])
	check(found["spaces"]["cave:4"]["into"] == "4", "the room a space is shown from is bound")
	check((found["rooms"] as Dictionary).has("3") and found["facts"]["sky"].get("4") == "underground" and found["facts"]["maze"] == ["4"],
		"rooms and facts are bound: %s" % [found["facts"]])
	check(found["retired"] == ["cave:mume:5"], "retired stays as written")
	check(overlay.snapshot().found == overlay.found, "a snapshot carries the found layer")
	var reloaded: bool = OverlayMerge.load_files(overlay, [plain] as Array[String], map)
	check(reloaded and overlay.found.is_empty(), "a load without the found file has none")

	# The layout's shape.
	var rules: SpaceRules = SpaceRulesLoad.as_rules(found, map)
	check(rules.source == "found" and rules.entries.size() == 2, "as_rules gives the spaces with a room in this map: %s" % [rules.entries.keys()])
	var keep: Dictionary = rules.entries.get(&"keep:mume:101", {})
	check(keep.get("members") == ["2", "3", "4"] and keep.get("parent_id") == &"" and keep.get("origin") == "rule"
		and keep.get("rule") == "keep" and keep.get("own") == ["2", "3", "4"] and not keep.has("rooms"),
		"an entry has SpaceRules' fields: %s" % [keep])
	var cave: Dictionary = rules.entries.get(&"cave:4", {})
	check(cave.get("members") == ["4"] and cave.get("parent_id") == &"keep:mume:101", "a member this map lacks is left out, the parent kept: %s" % [cave])
	check(rules.dropped.size() == 1 and int(rules.dropped[0]["rooms"]) == 1 and (rules.census["found"] as Dictionary).get("keep house") == 1,
		"a space with no room here is dropped, and counted: %s %s" % [rules.dropped, rules.census])

	# The header: no map in it (ADR 0255, the user: "We should never reference the map hash").
	check(not (file["found"] as Dictionary).has("map"), "the header names no map: %s" % [file["found"]])
	check(FoundLayer.check(found)["state"] == "fresh", "a found layer: fresh")
	check(FoundLayer.check(found, "xyz")["state"] == "rules changed", "other rules: rules changed")
	check(FoundLayer.check({})["state"] == "missing", "no found layer: missing")
	# An edited map (another file: its hash differs) keeps every stored answer: the same spaces, by their keys.
	var other: MapCatalogue = make_map()
	other.source_hash = "e".repeat(64)
	check(FoundLayer.check(found)["state"] == "fresh", "an edited map: still fresh")
	var again: SpaceRules = SpaceRulesLoad.as_rules(found, other)
	check(again.entries.keys() == rules.entries.keys() and OverlayIO.same(again.entries, rules.entries),
		"an edited map: every stored space applies as on the map it was made on: %s" % [again.entries.keys()])
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(plain)
