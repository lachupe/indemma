# tier: fast
extends "res://tests/test_support.gd"

# A storey's and a door's height by people (ADR 0215): one file, data/folk_sizes.json, read by FolkSize here and bake/folk.py in the
# bake. Rules: the base is the wall kit's storey and the roof's rise; every row has a door least under most and k over 0; a word the
# file names reads its row; an unknown folk reads the default row; the hobbit house rule reads the hobbit row.

var failed: bool = false

func run() -> void:
	var doc: Dictionary = FolkSize.table()
	check(not doc.is_empty(), "the folk table reads")
	var base: Dictionary = doc.get("base", {})
	check(is_equal_approx(float(base.get("storey", 0.0)), WallPieces.HEIGHT), "the base storey is the wall kit's: %s" % base)
	check(is_equal_approx(float(base.get("rise", 0.0)), MapRoof.RISE), "the base rise is the roof's: %s" % base)
	check(is_equal_approx(FolkSize.one_storey(""), MapRoof.BASE + MapRoof.RISE), "the default folk's one storey is MapRoof's house")
	for name: String in (doc.get("folks", {}) as Dictionary):
		check(FolkSize.door_least(name) > 0.0 and FolkSize.door_least(name) < FolkSize.door_most(name), "%s: door least under most" % name)
		check(FolkSize.storey(name) > 0.0, "%s: a storey over 0" % name)
	for word: String in (doc.get("words", {}) as Dictionary):
		check(not FolkSize.row_of(word).is_empty() and FolkSize.folk_of(word) == str(doc["words"][word]), "the word %s reads its row" % word)
	check(FolkSize.row_of("no such people") == FolkSize.row_of(""), "an unknown folk reads the default row")
	check(is_equal_approx(SmialModel.door_most(), FolkSize.door_most("hobbit")), "a hobbit's house reads the hobbit row")
	check(FolkSize.door_most("troll") > FolkSize.door_most("mannish") and FolkSize.door_most("mannish") > FolkSize.door_most("dwarven"),
		"a troll's door stands over a man's, a man's over a dwarf's")
	end_test(1 if failed else 0)
