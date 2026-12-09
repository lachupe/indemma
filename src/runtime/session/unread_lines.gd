class_name UnreadLines
extends RefCounted

const PATH: String = "user://unread_item_lines.txt"

static func keep(command: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	IoQueue.append(PATH, "%s\t%s\n" % [command, text])
