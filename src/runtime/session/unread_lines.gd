class_name UnreadLines
extends RefCounted

# The game lines that followed a command and that MMapper cannot read yet, kept to teach it (FEAT.25 decision 15):
# one per line in PATH, the command, a tab, the game's line. The inventory keeps its moves' unknown outcomes here, and
# the shop's Offer the keeper's `value` replies (FEAT.32).

const PATH: String = "user://unread_item_lines.txt"

## Appends one line to PATH.
static func keep(command: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	var file: FileAccess = FileAccess.open(PATH, FileAccess.READ_WRITE if FileAccess.file_exists(PATH) else FileAccess.WRITE)
	if file != null:
		file.seek_end()
		file.store_line("%s\t%s" % [command, text])
