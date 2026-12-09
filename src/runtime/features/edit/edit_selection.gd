class_name EditSelection
extends RefCounted


var rooms: Array[String] = []
var space: StringName = &""
var looked_at: String = ""
var body: String = ""
var portal: String = ""

func copy() -> EditSelection:
	var result := EditSelection.new()
	result.rooms = rooms.duplicate()
	result.space = space
	result.portal = portal
	result.looked_at = looked_at
	result.body = body
	return result
