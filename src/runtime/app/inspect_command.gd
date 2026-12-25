class_name InspectCommand
extends RefCounted

const ABOUT: String = "#inspect WHAT [ARGS]: what the client knows and shows, read and never changed, with the link down too:" \
	+ " about · state · look PATH (#inspect look readers.vitals) · find WORD · errors · frames · dialogs [WORD]" \
	+ " · story [SECONDS] (what came and what it changed, while it is recorded: Developer options on, or a script's on_flow)" \
	+ " · wire [SECONDS] (MUME's own bytes both ways, telnet and all, spelled out; recorded as the story is)" \
	+ " · trace WORDS (one text on the screen back to MUME's bytes and the reads they came in, and all that was made of them; also trace #N, trace byte N)" \
	+ " · moment NAME (keeps the story so far) · save NAME (writes it all to a folder)"
const ROWS_MOST: int = 200
const ROW_LONGEST: int = 1000

static func text_of(told: Dictionary, asked: String = "#inspect") -> String:
	if told.has("error"):
		return "%s: %s" % [asked, told["error"]]
	var rows: PackedStringArray = []
	for key: Variant in told:
		var held: Variant = told[key]
		if held is Dictionary and held != {}:
			var fields: Dictionary = held
			for inner: Variant in fields:
				rows.append(row("%s.%s" % [key, inner], fields[inner]))
		elif held is Array and held != []:
			var items: Array = held
			for item: Variant in items:
				rows.append(row(str(key), item))
		else:
			rows.append(row(str(key), held))
	if rows.size() > ROWS_MOST:
		var left_out: int = rows.size() - ROWS_MOST
		rows = rows.slice(left_out)
		rows.insert(0, "(%d earlier rows left out)" % left_out)
	return "\n".join(rows)

static func row(title: String, held: Variant) -> String:
	var words: String = str(held) if held is String else JSON.stringify(held, "", false)
	return "%s: %s" % [title, words if words.length() <= ROW_LONGEST else words.left(ROW_LONGEST) + "…"]
