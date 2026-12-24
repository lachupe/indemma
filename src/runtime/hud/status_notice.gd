class_name StatusNotice
extends RefCounted

signal told(words: String, colour: String)

var text: String = "Select an MMapper XML map."

func say(words: String) -> void:
	text = words
	told.emit(words, "")
