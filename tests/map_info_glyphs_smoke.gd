# tier: fast
extends "res://tests/test_support.gd"

const PART_KINDS: Array[StringName] = [&"line", &"solid", &"dot", &"hole"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var kinds: Array[StringName] = [&"note", &"herb"]
	kinds.append_array(MapInfoGlyphs.MOB_KINDS)
	kinds.append_array(MapInfoGlyphs.LOAD_KINDS)
	kinds.append_array(MapInfoGlyphs.ROOM_KINDS)
	for kind: StringName in kinds:
		var parts: Array = MapInfoGlyphs.shape(kind)
		check(not parts.is_empty(), "%s has a glyph" % kind)
		check(MapInfoGlyphs.shape(kind) == parts, "%s answers the same glyph again" % kind)
		for part: Dictionary in parts:
			var points: PackedVector2Array = part["points"]
			check(part["kind"] in PART_KINDS and not points.is_empty(), "%s: a part of a known kind with points" % kind)
			for point: Vector2 in points:
				check(absf(point.x) <= 1.0 and absf(point.y) <= 1.0, "%s stays in its box (%s)" % [kind, point])
	check(MapInfoGlyphs.shape(&"nothing").is_empty(), "a kind without a glyph has no parts")
	end_test(1 if failed else 0)
