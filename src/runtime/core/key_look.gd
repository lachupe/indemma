class_name KeyLook
extends Node

const SCOPE: StringName = &"input.look"

func _init() -> void:
	name = "KeyLook"
	FrameMarks.place(self, FrameMarks.LAST - 1)

func _process(_delta: float) -> void:
	look()

static func look() -> void:
	FrameBudget.begin(SCOPE)
	DisplayServer.process_events()
	DelayMeter.note_looked_again()
	FrameBudget.end(SCOPE)
