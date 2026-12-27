class_name RoomNotesLines
extends RefCounted

const SHOWN: int = 4

var drawn := RichTextLabel.new()
var missing := RichTextLabel.new()
var read := RichTextLabel.new()
var _notes: Dictionary = {}
var wanted: bool = false

func _init() -> void:
	HeldNodes.own(self)
	drawn.visible = false
	missing.visible = false
	read.visible = false

func show(notes: Dictionary) -> void:
	_notes = notes
	refresh()

func set_wanted(on: bool) -> void:
	wanted = on
	refresh()

func refresh() -> void:
	for pair: Array in [[drawn, "d", "Drawn: "], [missing, "m", "Missing: "], [read, "r", "Read, not drawn: "]]:
		var text: String = RoomNotes.line(_notes, str(pair[1]), SHOWN)
		(pair[0] as RichTextLabel).text = str(pair[2]) + text if not text.is_empty() else ""
		(pair[0] as RichTextLabel).visible = wanted and not text.is_empty()

static func section(notes: Dictionary) -> Dictionary:
	var found: Dictionary = RoomDossier.section("Drawn here", true)
	for pair: Array in [["Drawn", "d"], ["Missing", "m"], ["Read, not drawn", "r"]]:
		var text: String = RoomNotes.line(notes, str(pair[1]))
		if not text.is_empty():
			(found["rows"] as Array).append({"label": pair[0], "value": text, "source": RoomNotes.FILE, "routine": not RoomDossier.overridden(RoomNotes.FILE)})
	return found
