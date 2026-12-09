class_name OverlayCopies
extends RefCounted


static func reading_copy(source: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	for group: String in ["rooms", "areas", "regions", "terrain"]:
		var value: Variant = source.data.get(group, {})
		copy.data[group] = (value as Dictionary).duplicate(group in ["regions", "terrain"]) if value is Dictionary else value
	copy.disown()
	return copy

const SHARED_GROUPS: PackedStringArray = ["rooms", "spaces"]

static func said_snapshot(source: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	var groups: Dictionary = {}
	for group: Variant in source.data:
		var value: Variant = source.data[group]
		var shared: bool = str(group) in SHARED_GROUPS
		groups[str(group)] = (value as Dictionary).duplicate(not shared) if value is Dictionary else value
	copy.data = groups
	copy.base = source.base
	copy.sources = source.sources.duplicate()
	copy.found = source.found
	copy.found_land = source.found_land
	copy.warnings = source.warnings.duplicate()
	copy.bound_to = source.bound_to
	copy.seeding = source.seeding
	copy.look_rule = source.look_rule
	copy.looks = source.looks
	copy.snapshot_of = source.get_instance_id()
	copy.said = groups.duplicate(false)
	return copy

static func said_same(mine_overlay: MapOverlay, other: MapOverlay) -> bool:
	if other == null:
		return false
	if is_same(mine_overlay, other):
		return true
	if mine_overlay.snapshot_of != other.get_instance_id():
		return false
	if mine_overlay.sources != other.sources:
		return false
	for group: Variant in mine_overlay.said:
		var mine: Variant = mine_overlay.said[group]
		var theirs: Variant = other.data.get(group, {})
		if mine is Dictionary and theirs is Dictionary:
			if not entries_same(mine as Dictionary, theirs as Dictionary):
				return false
		elif mine != theirs:
			return false
	return true

static func entries_same(mine: Dictionary, theirs: Dictionary) -> bool:
	if mine.size() != theirs.size():
		return false
	for key: Variant in mine:
		if not theirs.has(key):
			return false
		var a: Variant = mine[key]
		var b: Variant = theirs[key]
		if is_same(a, b):
			continue
		if a != b:
			return false
	return true
