class_name FrameDiff
extends RefCounted

# Which frames a layout laid out again or an overlay taken up changed, for the frames the window keeps built and
# hidden (FrameCache, docs/current/world-streaming.md, "The frame cache"): MapWindow.reload_visuals()
# drops those and keeps the rest, where before the cache every kept frame went on any reload.
#
# By frame, not by room: a room's view reads the whole resolved entry, the regions, the seeding and the buildings, so
# a frame any room of which changed is built again whole. A frame is named where
#   - a room of it differs in the layout's room tables (MapLayout.diff_tables(): its place, size, scale, frame,
#     storey, lift), in the old layout or the new;
#   - a room of it has another record in the overlay's `rooms`;
#   - its space's record differs, or that of a space it stands in or of one standing in it;
# a space's with every frame on its way out to the world, whose windows draw its model or its miniature. Everything (ALL) where the
# change cannot be told by the frame: another stack of layers, any group of the overlay other than `rooms` and
# `spaces` (a terrain's, a region's or an area's look reaches rooms everywhere), the footprints the spaces claim in
# the world or which spaces stand in it (GroundDiff's SPACES: the world's window and every instance's way out
# follow them), a layout or an overlay missing, or more than MOST rooms.
#
# Main thread, after LayoutPipeline.commit(). It reads the two layouts' tables and the overlays' data as data. A
# relayout is rare (an overlay reloaded from disk, a step of the geometry editor); the cost is a comparison of the
# layout's tables, as GroundDiff.changed_level0() makes beside it. The overlay the frames were built from is kept as
# OverlayCopies.said_snapshot(), whose groups and entries are the same objects, so an entry no write has replaced
# (changed_keys()) costs one identity comparison rather than a deep one.

## reload_visuals()' mark for every frame.
const ALL: StringName = &"*"
## More rooms changed than this and every frame goes.
const MOST: int = 2000
## The layout's tables other than the rooms' and the spaces' records: a difference in any is not told by the frame.
const WORLD_TABLES: Array[String] = ["claims", "children", "fronts_from"]

static func changed_frames(old_layout: MapLayout, new_layout: MapLayout, old_overlay: MapOverlay, new_overlay: MapOverlay,
		catalogue: MapCatalogue) -> Array[StringName]:
	var all: Array[StringName] = [ALL]
	if old_layout == null or new_layout == null or old_overlay == null or new_overlay == null or catalogue == null:
		return all
	if old_overlay.sources != new_overlay.sources:
		return all
	var groups: Dictionary = {}
	for group: Variant in old_overlay.data:
		groups[group] = true
	for group: Variant in new_overlay.data:
		groups[group] = true
	var rooms: Dictionary[String, bool] = {}
	var spaces: Dictionary[String, bool] = {}
	for group: Variant in groups:
		var before: Variant = old_overlay.data.get(group)
		var after: Variant = new_overlay.data.get(group)
		# The same group object says the same thing, whichever it holds: nothing to compare.
		if is_same(before, after):
			continue
		if str(group) == "rooms" and before is Dictionary and after is Dictionary:
			changed_keys(before, after, rooms)
		elif str(group) == "spaces" and before is Dictionary and after is Dictionary:
			changed_keys(before, after, spaces)
		elif before != after:
			return all
	if not is_same(old_layout, new_layout):
		var old_tables: Dictionary = old_layout.diff_tables()
		var new_tables: Dictionary = new_layout.diff_tables()
		for table: String in WORLD_TABLES:
			if old_tables[table] != new_tables[table]:
				return all
		var old_rooms: Dictionary = old_tables["rooms"]
		var new_rooms: Dictionary = new_tables["rooms"]
		for table: Variant in old_rooms:
			if old_rooms[table] != new_rooms.get(table, {}):
				changed_keys(old_rooms[table], new_rooms.get(table, {}), rooms)
		changed_keys(old_tables["spaces"], new_tables["spaces"], spaces)
	if rooms.size() > MOST:
		return all
	var found: Dictionary[StringName, bool] = {}
	for layout: MapLayout in [old_layout, new_layout]:
		for id: String in rooms:
			if catalogue.rooms.has(id):
				found[layout.frame_of(id)] = true
		if spaces.is_empty():
			continue
		for id: String in spaces:
			add_way_out(layout, StringName(id), found)
		# And the spaces standing in a space that changed.
		for id: StringName in SpaceNesting.space_ids(layout):
			for other: String in spaces:
				if SpaceNesting.within(layout, id, StringName(other)):
					add_way_out(layout, id, found)
					break
	var frames: Array[StringName] = []
	frames.assign(found.keys())
	return frames

## Adds the frame `space` is drawn in and every frame on the way out of it to the world, the world's too: each draws
## the space, or the one it stands in, as a model or a miniature.
static func add_way_out(layout: MapLayout, space: StringName, found: Dictionary[StringName, bool]) -> void:
	var up: StringName = space
	var steps: int = 0
	found[MapLayout.WORLD] = true
	while up != MapLayout.WORLD and not layout.space(up).is_empty() and steps < 64:
		found[up] = true
		found[layout.drawn_frame(up)] = true
		up = layout.parent_of(up)
		steps += 1

## Adds to `into` every key whose entry differs between two dictionaries: in one only, or different in both.
## An entry that is the same object in both says the same thing as itself and costs one comparison; a
## table equal as a whole costs one comparison.
static func changed_keys(old: Dictionary, new: Dictionary, into: Dictionary[String, bool]) -> void:
	for key: Variant in old:
		if not new.has(key):
			into[str(key)] = true
			continue
		var a: Variant = old[key]
		var b: Variant = new[key]
		if is_same(a, b):
			continue
		if a != b:
			into[str(key)] = true
	for key: Variant in new:
		if not old.has(key):
			into[str(key)] = true
