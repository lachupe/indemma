class_name OverlayCopies
extends RefCounted
const LapSpy_overlay_copies = preload("res://tools/lap_spy.gd")


static func reading_copy(source: MapOverlay) -> MapOverlay:
	LapSpy_overlay_copies.lap("overlay_copies:6")
	var copy := MapOverlay.new()
	LapSpy_overlay_copies.lap("overlay_copies:7")
	for group: String in ["rooms", "areas", "regions", "terrain"]:
		LapSpy_overlay_copies.lap("overlay_copies:8")
		var value: Variant = source.data.get(group, {})
		LapSpy_overlay_copies.lap("overlay_copies:9")
		copy.data[group] = (value as Dictionary).duplicate(group in ["regions", "terrain"]) if value is Dictionary else value
	LapSpy_overlay_copies.lap("overlay_copies:10")
	copy.disown()
	LapSpy_overlay_copies.lap("overlay_copies:11")
	return copy

const SHARED_GROUPS: PackedStringArray = ["rooms", "spaces"]

static func said_snapshot(source: MapOverlay) -> MapOverlay:
	LapSpy_overlay_copies.lap("overlay_copies:16")
	var copy := MapOverlay.new()
	LapSpy_overlay_copies.lap("overlay_copies:17")
	var groups: Dictionary = {}
	LapSpy_overlay_copies.lap("overlay_copies:18")
	for group: Variant in source.data:
		LapSpy_overlay_copies.lap("overlay_copies:19")
		var value: Variant = source.data[group]
		LapSpy_overlay_copies.lap("overlay_copies:20")
		var shared: bool = str(group) in SHARED_GROUPS
		LapSpy_overlay_copies.lap("overlay_copies:21")
		groups[str(group)] = (value as Dictionary).duplicate(not shared) if value is Dictionary else value
	LapSpy_overlay_copies.lap("overlay_copies:22")
	copy.data = groups
	LapSpy_overlay_copies.lap("overlay_copies:23")
	copy.base = source.base
	LapSpy_overlay_copies.lap("overlay_copies:24")
	copy.sources = source.sources.duplicate()
	LapSpy_overlay_copies.lap("overlay_copies:25")
	copy.found = source.found
	LapSpy_overlay_copies.lap("overlay_copies:26")
	copy.warnings = source.warnings.duplicate()
	LapSpy_overlay_copies.lap("overlay_copies:27")
	copy.bound_to = source.bound_to
	LapSpy_overlay_copies.lap("overlay_copies:28")
	copy.seeding = source.seeding
	LapSpy_overlay_copies.lap("overlay_copies:29")
	copy.look_rule = source.look_rule
	LapSpy_overlay_copies.lap("overlay_copies:30")
	copy.looks = source.looks
	LapSpy_overlay_copies.lap("overlay_copies:31")
	copy.snapshot_of = source.get_instance_id()
	LapSpy_overlay_copies.lap("overlay_copies:32")
	copy.said = groups.duplicate(false)
	LapSpy_overlay_copies.lap("overlay_copies:33")
	return copy

static func said_same(mine_overlay: MapOverlay, other: MapOverlay) -> bool:
	LapSpy_overlay_copies.lap("overlay_copies:36")
	if other == null:
		LapSpy_overlay_copies.lap("overlay_copies:37")
		return false
	LapSpy_overlay_copies.lap("overlay_copies:38")
	if is_same(mine_overlay, other):
		LapSpy_overlay_copies.lap("overlay_copies:39")
		return true
	LapSpy_overlay_copies.lap("overlay_copies:40")
	if mine_overlay.snapshot_of != other.get_instance_id():
		LapSpy_overlay_copies.lap("overlay_copies:41")
		return false
	LapSpy_overlay_copies.lap("overlay_copies:42")
	if mine_overlay.sources != other.sources:
		LapSpy_overlay_copies.lap("overlay_copies:43")
		return false
	LapSpy_overlay_copies.lap("overlay_copies:44")
	for group: Variant in mine_overlay.said:
		LapSpy_overlay_copies.lap("overlay_copies:45")
		var mine: Variant = mine_overlay.said[group]
		LapSpy_overlay_copies.lap("overlay_copies:46")
		var theirs: Variant = other.data.get(group, {})
		LapSpy_overlay_copies.lap("overlay_copies:47")
		if mine is Dictionary and theirs is Dictionary:
			LapSpy_overlay_copies.lap("overlay_copies:48")
			if not entries_same(mine as Dictionary, theirs as Dictionary):
				LapSpy_overlay_copies.lap("overlay_copies:49")
				return false
		elif mine != theirs:
			LapSpy_overlay_copies.lap("overlay_copies:51")
			return false
	LapSpy_overlay_copies.lap("overlay_copies:52")
	return true

static func entries_same(mine: Dictionary, theirs: Dictionary) -> bool:
	LapSpy_overlay_copies.lap("overlay_copies:55")
	if mine.size() != theirs.size():
		LapSpy_overlay_copies.lap("overlay_copies:56")
		return false
	LapSpy_overlay_copies.lap("overlay_copies:57")
	for key: Variant in mine:
		LapSpy_overlay_copies.lap("overlay_copies:58")
		if not theirs.has(key):
			LapSpy_overlay_copies.lap("overlay_copies:59")
			return false
		LapSpy_overlay_copies.lap("overlay_copies:60")
		var a: Variant = mine[key]
		LapSpy_overlay_copies.lap("overlay_copies:61")
		var b: Variant = theirs[key]
		LapSpy_overlay_copies.lap("overlay_copies:62")
		if is_same(a, b):
			LapSpy_overlay_copies.lap("overlay_copies:63")
			continue
		LapSpy_overlay_copies.lap("overlay_copies:64")
		if a != b:
			LapSpy_overlay_copies.lap("overlay_copies:65")
			return false
	LapSpy_overlay_copies.lap("overlay_copies:66")
	return true
