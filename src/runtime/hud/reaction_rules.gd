class_name ReactionRules
extends RefCounted

static func shipped() -> Reactions:
	var made := Reactions.new()
	made.source = ReactionRules.shipped_rows
	return made

static func shipped_rows() -> Array[Dictionary]:
	return rows_of(ConfigTree.read_system())

static func of_text(text: String) -> Reactions:
	var layer := InputProfile.new()
	layer.name = Reactions.SYSTEM_LAYER
	for line: String in layer.read_text(text, "reactions"):
		push_warning(line)
	var layers: Array[InputProfile] = [layer]
	var made := Reactions.new()
	made.lay(rows_of(layers))
	return made

static func rows_of(layers: Array[InputProfile]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for rank: int in range(layers.size()):
		for key: String in layers[rank].actions:
			if InputProfile.rule_of(layers[rank].actions[key]) != "reaction":
				continue
			var row: Dictionary = layers[rank].actions[key].duplicate()
			row["layer"] = layers[rank].name
			row["key"] = key
			row["rank"] = rank
			Reactions.stack(rows, row)
	return rows

static func page(table: Reactions, word: String) -> String:
	var lines: PackedStringArray = []
	for row: Dictionary in table.rows_under(word):
		lines.append("%s (%s)" % [InputProfile.action_line(row).trim_prefix("#reaction "), row["layer"]])
	return "" if lines.is_empty() else "Reactions, %s:\n%s" % [Reactions.GROUPS.get(word, word), "\n".join(lines)]
