class_name GroundSight
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")


var enabled: bool = false
var visited: Dictionary = {}
var secrets: Dictionary = {}
var space_drawn: Callable = Callable()


static func live(on: bool, seen: Dictionary, found: Dictionary, drawn: Callable) -> GroundSight:
	LapSpy.lap("ground_sight:12")
	var sight := GroundSight.new()
	LapSpy.lap("ground_sight:13")
	sight.enabled = on
	LapSpy.lap("ground_sight:14")
	sight.visited = seen
	LapSpy.lap("ground_sight:15")
	sight.secrets = found
	LapSpy.lap("ground_sight:16")
	sight.space_drawn = drawn
	LapSpy.lap("ground_sight:17")
	return sight


static func far(rows: RoomRowsFile) -> GroundSight:
	LapSpy.lap("ground_sight:21")
	var seen: Dictionary = {}
	LapSpy.lap("ground_sight:22")
	for id: String in rows.rooms:
		LapSpy.lap("ground_sight:23")
		if not rows.behind(id):
			LapSpy.lap("ground_sight:24")
			seen[id] = true
	LapSpy.lap("ground_sight:25")
	return live(true, seen, {}, func(space: StringName) -> bool: return not rows.foot_hidden(space))
