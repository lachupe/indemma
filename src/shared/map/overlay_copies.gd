class_name OverlayCopies
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")


static func reading_copy(source: MapOverlay) -> MapOverlay:
	LapSpy.lap("overlay_copies:6")
	var copy := MapOverlay.new()
	LapSpy.lap("overlay_copies:7")
	for group: String in ["rooms", "areas", "regions", "terrain"]:
		LapSpy.lap("overlay_copies:8")
		var value: Variant = source.data.get(group, {})
		LapSpy.lap("overlay_copies:9")
		copy.data[group] = (value as Dictionary).duplicate(group in ["regions", "terrain"]) if value is Dictionary else value
	LapSpy.lap("overlay_copies:10")
	copy.disown()
	LapSpy.lap("overlay_copies:11")
	return copy

const SHARED_GROUPS: PackedStringArray = ["rooms", "spaces"]

static func said_snapshot(source: MapOverlay) -> MapOverlay:
	LapSpy.lap("overlay_copies:16")
	var copy := MapOverlay.new()
	LapSpy.lap("overlay_copies:17")
	var groups: Dictionary = {}
	LapSpy.lap("overlay_copies:18")
	for group: Variant in source.data:
		LapSpy.lap("overlay_copies:19")
		var value: Variant = source.data[group]
		LapSpy.lap("overlay_copies:20")
		var shared: bool = str(group) in SHARED_GROUPS
		LapSpy.lap("overlay_copies:21")
		groups[str(group)] = (value as Dictionary).duplicate(not shared) if value is Dictionary else value
	LapSpy.lap("overlay_copies:22")
	copy.data = groups
	LapSpy.lap("overlay_copies:23")
	copy.base = source.base
	LapSpy.lap("overlay_copies:24")
	copy.sources = source.sources.duplicate()
	LapSpy.lap("overlay_copies:25")
	copy.found = source.found
	LapSpy.lap("overlay_copies:26")
	copy.warnings = source.warnings.duplicate()
	LapSpy.lap("overlay_copies:27")
	copy.bound_to = source.bound_to
	LapSpy.lap("overlay_copies:28")
	copy.seeding = source.seeding
	LapSpy.lap("overlay_copies:29")
	copy.look_rule = source.look_rule
	LapSpy.lap("overlay_copies:30")
	copy.looks = source.looks
	LapSpy.lap("overlay_copies:31")
	copy.snapshot_of = source.get_instance_id()
	LapSpy.lap("overlay_copies:32")
	copy.said = groups.duplicate(false)
	LapSpy.lap("overlay_copies:33")
	return copy

static func said_same(mine_overlay: MapOverlay, other: MapOverlay) -> bool:
	LapSpy.lap("overlay_copies:36")
	if other == null:
		LapSpy.lap("overlay_copies:37")
		return false
	LapSpy.lap("overlay_copies:38")
	if is_same(mine_overlay, other):
		LapSpy.lap("overlay_copies:39")
		return true
	LapSpy.lap("overlay_copies:40")
	if mine_overlay.snapshot_of != other.get_instance_id():
		LapSpy.lap("overlay_copies:41")
		return false
	LapSpy.lap("overlay_copies:42")
	if mine_overlay.sources != other.sources:
		LapSpy.lap("overlay_copies:43")
		return false
	LapSpy.lap("overlay_copies:44")
	for group: Variant in mine_overlay.said:
		LapSpy.lap("overlay_copies:45")
		var mine: Variant = mine_overlay.said[group]
		LapSpy.lap("overlay_copies:46")
		var theirs: Variant = other.data.get(group, {})
		LapSpy.lap("overlay_copies:47")
		if mine is Dictionary and theirs is Dictionary:
			LapSpy.lap("overlay_copies:48")
			if not entries_same(mine as Dictionary, theirs as Dictionary):
				LapSpy.lap("overlay_copies:49")
				return false
		elif mine != theirs:
			LapSpy.lap("overlay_copies:51")
			return false
	LapSpy.lap("overlay_copies:52")
	return true

static func entries_same(mine: Dictionary, theirs: Dictionary) -> bool:
	LapSpy.lap("overlay_copies:55")
	if mine.size() != theirs.size():
		LapSpy.lap("overlay_copies:56")
		return false
	LapSpy.lap("overlay_copies:57")
	for key: Variant in mine:
		LapSpy.lap("overlay_copies:58")
		if not theirs.has(key):
			LapSpy.lap("overlay_copies:59")
			return false
		LapSpy.lap("overlay_copies:60")
		var a: Variant = mine[key]
		LapSpy.lap("overlay_copies:61")
		var b: Variant = theirs[key]
		LapSpy.lap("overlay_copies:62")
		if is_same(a, b):
			LapSpy.lap("overlay_copies:63")
			continue
		LapSpy.lap("overlay_copies:64")
		if a != b:
			LapSpy.lap("overlay_copies:65")
			return false
	LapSpy.lap("overlay_copies:66")
	return true
