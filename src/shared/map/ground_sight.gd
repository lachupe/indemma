class_name GroundSight
extends RefCounted


var enabled: bool = false
var visited: Dictionary = {}
var secrets: Dictionary = {}
var space_drawn: Callable = Callable()


static func live(on: bool, seen: Dictionary, found: Dictionary, drawn: Callable) -> GroundSight:
	var sight := GroundSight.new()
	sight.enabled = on
	sight.visited = seen
	sight.secrets = found
	sight.space_drawn = drawn
	return sight


static func far(rows: RoomRowsFile) -> GroundSight:
	var seen: Dictionary = {}
	for id: String in rows.rooms:
		if not rows.behind(id):
			seen[id] = true
	return live(true, seen, {}, func(space: StringName) -> bool: return not rows.foot_hidden(space))
