class_name RoomNotesLines
extends RefCounted

# The room card's two lines under the doors, "Drawn: ...", "Missing: ..." and "Read, not drawn: ...", and the room details' "Drawn here" section,
# from RoomNotes (tools/room_record.py notes: what the bake drew of the room's words, and what it left out or drew wrong).
# Shown only with the developer options on or in free travel, each hidden where it has nothing. The client decides nothing here.

## Items of a line the card shows before "+N more"; the dossier section lists them all.
const SHOWN: int = 4

var drawn := RichTextLabel.new()
var missing := RichTextLabel.new()
var read := RichTextLabel.new()
var _notes: Dictionary = {}
var _free_travel: bool = false

func _init() -> void:
	HeldNodes.own(self)
	drawn.visible = false
	missing.visible = false
	read.visible = false

## A new room's notes (RoomNotes.of()) and whether the player travels free; {} for none.
func show(notes: Dictionary, free_travel: bool, developer: bool) -> void:
	_notes = notes
	_free_travel = free_travel
	refresh(developer)

## The developer options went on or off, or the room changed: the lines' text and whether each shows.
func refresh(developer: bool) -> void:
	for pair: Array in [[drawn, "d", "Drawn: "], [missing, "m", "Missing: "], [read, "r", "Read, not drawn: "]]:
		var text: String = RoomNotes.line(_notes, str(pair[1]), SHOWN)
		(pair[0] as RichTextLabel).text = str(pair[2]) + text if not text.is_empty() else ""
		(pair[0] as RichTextLabel).visible = (developer or _free_travel) and not text.is_empty()

## The room details' "Drawn here" section with the same two rows, so Copy all carries them. Not a developer section: a
## room with no notes has no rows.
static func section(notes: Dictionary) -> Dictionary:
	var found: Dictionary = RoomDossier.section("Drawn here", false)
	for pair: Array in [["Drawn", "d"], ["Missing", "m"], ["Read, not drawn", "r"]]:
		var text: String = RoomNotes.line(notes, str(pair[1]))
		if not text.is_empty():
			# Not RoomDossier.add(): it cuts a value at VALUE_LIMIT, and this section lists every item.
			(found["rows"] as Array).append({"label": pair[0], "value": text, "source": RoomNotes.FILE, "routine": not RoomDossier.overridden(RoomNotes.FILE)})
	return found
