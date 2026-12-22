extends SceneTree

# FEAT.397: prints every chest line of data/items/room_objects.json with the model the chest kind now draws for it
# (words first, then no people's culture), and the model each people's culture would give a line with no material word.
#
#   ./run.sh --headless --script tools/chest_lines_list.gd

func _initialize() -> void: call_deferred("run")

func run() -> void:
	RoomProps.load_rules()
	var spec: Dictionary = PropNames.kind_row("chest")
	var looks: Dictionary = spec["appearances"]
	var lines: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/items/room_objects.json")) as Dictionary)["lines"]
	var names: Array = lines.keys()
	names.sort()
	for line: String in names:
		var record: Array = lines[line]
		if str(record[2]) != "chest" and not line.to_lower().contains("chest"):
			continue
		for culture: String in ["", "dwarven", "elven", "orcish"]:
			var look: String = PropLooks.faceted(spec["facets"], looks, "k", line, culture, "")
			var piece: String = str(spec["pieces"][0]["piece"])
			if looks.has(look):
				var entry: Dictionary = looks[look]
				piece = str(entry.get("piece", piece))
				for key: String in entry.get("of", {}):
					piece = str((entry["of"][key] as Dictionary)["piece"])
			if culture.is_empty() or look in ["dwarven", "elven", "orcish"]:
				print("%s\t%s\t%s\t%s" % [culture if not culture.is_empty() else "-", look if not look.is_empty() else "(base)", piece, line])
	quit()
