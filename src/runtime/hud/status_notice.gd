class_name StatusNotice
extends RefCounted
## The status line's notice (ARCH.17): the last thing the client said of itself, shown on the menu bar's status line.
## One owner, held by Contexts.UiContext; say() is the only writer. The line is redrawn by update_status() on its next pass.

var text: String = "Select an MMapper XML map."

func say(words: String) -> void:
	text = words
