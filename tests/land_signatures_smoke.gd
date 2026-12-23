# tier: fast
extends "res://tests/test_support.gd"

const LandSignatures = preload("res://tools/land_signatures.gd")

var failed: bool = false

func run() -> void:
	var lines: PackedStringArray = [row("10", {"eases": "1", "land_edge": "a1", "sides": "F..P"}), row("11", {}), row("12", {"sides": "...."}),
		row("13", LandSignatures.not_built())]
	var rooms: Dictionary = LandSignatures.parse(lines)
	check(rooms.size() == 4 and str(rooms["10"]["sides"]) == "F..P" and str(rooms["10"]["name"]) == "Room 10", "Every line reads back as a room, by field: %s" % [rooms])
	var path: String = test_path("land_signatures_smoke.tsv")
	var levels: Array[int] = [0]
	check(AtomicFile.write_text(path, LandSignatures.header(levels, 4, 3) + "\n".join(lines) + "\n") == OK, "The file is written")
	var stored: Dictionary = LandSignatures.read(path)
	check(not stored.has("error") and stored.get("rooms", {}) == rooms, "The file reads back: %s" % stored.get("error", ""))
	var same: Dictionary = LandSignatures.compare(stored.get("rooms", {}), rooms)
	check(int(same["compared"]) == 4 and int(same["differing"]) == 0 and int(same["built_both"]) == 3 and int(same["built_one"]) == 0,
		"Against its own file nothing differs: %s" % same)
	var changed: Dictionary = LandSignatures.parse(lines)
	(changed["10"] as Dictionary)["eases"] = "0"
	changed.erase("11")
	(changed["12"] as Dictionary).merge(LandSignatures.not_built(), true)
	var seen: Dictionary = LandSignatures.compare(stored.get("rooms", {}), changed)
	check(int(seen["differing"]) == 2 and int((seen["by_field"] as Dictionary).get("eases", 0)) == 1 and int(seen["built_one"]) == 1,
		"A changed field and a missing room are two rooms that differ, a room built on one side only is not: %s" % seen)
	var told: PackedStringArray = seen["lines"]
	check(told.size() == 2 and told[0].contains(" 10 Room 10 ") and told[0].contains("eases 1 -> 0") and told[1].contains(" 11 "), "The differing rooms are named: %s" % [told])
	(changed["10"] as Dictionary).merge({"eases": "1", "faces": "other"}, true)
	check(int((LandSignatures.compare(rooms, changed)["by_field"] as Dictionary).get("faces", 0)) == 1, "What a room built on both sides shows is compared")
	check(LandSignatures.read(test_path("land_signatures_smoke_none.tsv")).has("error"), "A file that is not there is an error, not an empty set")
	print("Land signatures smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func row(id: String, given: Dictionary) -> String:
	var fields: Dictionary = {"id": id, "cell": "%s,0,0" % id, "eases": "0", "land_edge": LandSignatures.NOT_BUILT, "land_spans": "s", "sides": "s.f.",
		"floor": "f", "faces": "g", "signature": "h" + id, "name": "Room " + id}
	fields.merge(given, true)
	return "\t".join(PackedStringArray(LandSignatures.FIELDS.map(func(field: String) -> String: return str(fields[field]))))
