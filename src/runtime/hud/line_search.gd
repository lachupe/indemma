class_name LineSearch
extends RefCounted

var query: String = ""
var found: PackedInt32Array = []
var at: int = -1
var _lines: PackedStringArray = []

func start(lines: PackedStringArray, wanted: String = "") -> void:
	_lines = lines
	at = -1
	_find(wanted)
	at = 0 if not found.is_empty() else -1

func ask(wanted: String) -> void:
	if wanted == query:
		return
	var held: int = chosen_index()
	_find(wanted)
	at = 0 if not found.is_empty() else -1
	if held < 0:
		return
	for place: int in found.size():
		if found[place] <= held:
			at = place
			return

func step(by: int) -> bool:
	if found.is_empty():
		return false
	var next: int = clampi(at + by, 0, found.size() - 1)
	var moved: bool = next != at
	at = next
	return moved

func chosen_index() -> int:
	return found[at] if at >= 0 and at < found.size() else -1

func chosen() -> String:
	return line_at(at)

func line_at(place: int) -> String:
	return _lines[found[place]] if place >= 0 and place < found.size() else ""

func _find(wanted: String) -> void:
	query = wanted
	found = PackedInt32Array()
	var needle: String = wanted.to_lower()
	var seen: Dictionary[String, bool] = {}
	for index: int in range(_lines.size() - 1, -1, -1):
		var line: String = _lines[index]
		if seen.has(line) or not (needle.is_empty() or line.to_lower().contains(needle)):
			continue
		seen[line] = true
		found.append(index)
