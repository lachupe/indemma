class_name StatusNotice
extends RefCounted

var text: String = "Select an MMapper XML map."

func say(words: String) -> void:
	text = words
