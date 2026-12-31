class_name KeyLook
extends Node

const SCOPE: StringName = &"input.look"
const NEVER_HELD: String = "X11"

func _init() -> void:
	name = "KeyLook"
	FrameMarks.place(self, FrameMarks.LAST - 1)

func _process(_delta: float) -> void:
	look()

static func may_look(display: String) -> bool:
	return display == NEVER_HELD

static func look() -> void:
	if not may_look(DisplayServer.get_name()):
		return
	FrameBudget.begin(SCOPE)
	DisplayServer.process_events()
	DelayMeter.note_looked_again()
	FrameBudget.end(SCOPE)
