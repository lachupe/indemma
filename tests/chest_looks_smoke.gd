# tier: fast
extends "res://tests/test_support.gd"

# FEAT.397: the `chest` kind draws the model the room line's WORDS name (its `facets`, data/props/rules.json), and the people
# who built the place only where the words name no material. A rule contract on made-up lines, no map.
#
#   ./run.sh --headless --script tests/chest_looks_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var spec: Dictionary = PropNames.kind_row("chest")
	var looks: Dictionary = spec["appearances"]
	var facets: Dictionary = spec["facets"]
	# look "" is the base piece, the wooden chest: a wooden line keeps it in a dwarven or elven place too
	var cases: Array = [
		["A large stone chest is here.", "", "stone"],
		["A granite chest is here, its sides inlaid with wood.", "", "stone"],
		["A large chest of stone sits solidly here.", "", "stone"],
		["A wooden chest stands against the stone wall.", "", ""],
		["A large encrusted cedar chest is standing here.", "", "cedar"],
		["A crate and a chest stand here.", "", "crate"],
		["A musty old chest is here.", "", "rickety"],
		["A solid ironbound chest is here.", "", "ironbound"],
		["A heavy chest of oak, banded with iron, stands here.", "", "ironbound"],
		["A rosewood chest with runic markings stands in a corner.", "", "runes"],
		["A simple wooden chest is here.", "", ""],
		["A simple wooden chest is here.", "dwarven", ""],
		["A large stone chest is here.", "elven", "stone"],
		["A dwarven chest is here.", "", "dwarven"],
		["A large chest bearing the faded emblem of a white tree sits here.", "", ""],
		["A large chest bearing the faded emblem of a white tree sits here.", "dwarven", "dwarven"],
		["A large chest bearing the faded emblem of a white tree sits here.", "elven", "elven"],
		["A large chest bearing the faded emblem of a white tree sits here.", "orcish", "orcish"],
	]
	for row: Array in cases:
		var look: String = PropLooks.faceted(facets, looks, "k", str(row[0]), str(row[1]), "")
		check(look == str(row[2]), "'%s' (%s) is look '%s', got '%s'" % [row[0], row[1], row[2], look])
	for look: String in looks:
		var entry: Dictionary = looks[look]
		var piece: String = str(entry.get("piece", ""))
		var of: Dictionary = entry.get("of", {})
		for key: String in of:
			piece = str((of[key] as Dictionary)["piece"])
		check(piece.is_empty() or NatureKit.has(piece), "Chest look %s's piece %s is installed" % [look, piece])
	for model: Variant in spec["pieces"][0]["any"]:
		check(NatureKit.has(str(model)), "The base chest %s is installed" % model)
	end_test(1 if failed else 0)
