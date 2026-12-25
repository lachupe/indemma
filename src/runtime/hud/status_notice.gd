class_name StatusNotice
extends RefCounted

signal told(words: String, colour: String)

var text: String = "Select an MMapper XML map."
var text_colour: String = ""
var text_bold: bool = false

func say(words: String, colour: String = "", bold: bool = false) -> void:
	text = words
	text_colour = colour
	text_bold = bold
	told.emit(words, colour)

func clear() -> void:
	text = ""
	text_colour = ""
	text_bold = false
	told.emit("", "")
