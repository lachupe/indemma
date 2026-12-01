class_name OverlayCopies
extends RefCounted

# The copies of a MapOverlay taken for others to read, and the identity compares that tell a copy from what it was taken of:
# reading_copy() (a worker's, ARCH.27 S1), said_snapshot() (the compares of MapWindow and GroundDiff) and said_same(),
# entries_same() (Storeys.rebind_prepared()). MapOverlay.snapshot() stays with the overlay: it copies its private feature catalogue.

## What a worker thread that only reads the stated skies and regions needs (ForestBand.for_map(): region_of(), regions(),
## RoomSky.indoor()): the rooms, areas, regions and terrain, the rooms and areas as another dictionary of the same entries (an edit
## replaces an entry whole, set_room_entry(); see said_snapshot()), regions and terrain copied deep, nothing else.
## Taken on the main thread, it costs a fraction of snapshot() (ARCH.27 S1).
static func reading_copy(source: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	for group: String in ["rooms", "areas", "regions", "terrain"]:
		var value: Variant = source.data.get(group, {})
		copy.data[group] = (value as Dictionary).duplicate(group in ["regions", "terrain"]) if value is Dictionary else value
	copy.disown()
	return copy

## The groups said_snapshot() and GroundDiff.overlay_snapshot() share entry by entry rather than copy: the big ones, which
## an edit replaces an entry of (set_room_entry(), set_space_entry()). The rest are small and copied whole (FIX.146).
const SHARED_GROUPS: PackedStringArray = ["rooms", "spaces"]

## What this overlay says, as one shallow copy for the compares that tell a write from what came
## before (MapWindow.note_built_from(), GroundDiff.overlay_snapshot()): every group another dictionary
## of the same entries, so that an entry a write replaced is another object and every other entry is
## what it was, and the compare is an identity one (said_same(), entries_same()). Not for a worker
## thread to read while this overlay is written to: use snapshot() for that.
static func said_snapshot(source: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	var groups: Dictionary = {}
	for group: Variant in source.data:
		var value: Variant = source.data[group]
		# The big groups by identity (SHARED_GROUPS); the small ones -- a few dozen terrains, regions and areas --
		# copied whole, so that a patch written into in place (the tests do) is still told apart.
		var shared: bool = str(group) in SHARED_GROUPS
		groups[str(group)] = (value as Dictionary).duplicate(not shared) if value is Dictionary else value
	copy.data = groups
	copy.base = source.base
	copy.sources = source.sources.duplicate()
	# Shared, not copied: nothing writes the found layer once it is read (only the found tool writes its file).
	copy.found = source.found
	copy.found_land = source.found_land
	copy.warnings = source.warnings.duplicate()
	copy.bound_to = source.bound_to
	copy.seeding = source.seeding
	copy.snapshot_of = source.get_instance_id()
	copy.said = groups.duplicate(false)
	return copy

## Whether `other` says what this copy's overlay said when it was taken (snapshot(), said_snapshot();
## Storeys.rebind_prepared()): it is that very overlay, it lists the same files, and every group either
## holds the same entries or the same things. An entry written into in place -- which no writer of this
## project does, as resolve()'s memo reads it too -- is seen by both and so says the same as the
## other's. The layers under the edited file are only ever replaced whole, by the layers being read
## again, which makes another overlay: the identity of this one's source covers them.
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

## Whether two dictionaries of entries by name hold the same entries: one that is the same object says
## the same thing as itself; one that was replaced -- a room's or a space's entry, a layer read again --
## is compared as it was. Keys in one only are not the same.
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
