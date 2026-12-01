class_name GroundDiff
extends RefCounted

# Which rooms of the world's level 0 a change of the layout or the overlay may have changed as the ground draws them
# (docs/current/world-streaming.md, "Level 0 residency"): what MapHorizon.adopt_layout() and GroundDiscovery.adopt_layout() take up a
# room at a time instead of making the level's 21,000 rooms again.
#
# A room of level 0 is drawn by (MapHorizon.make_rooms(), GroundDiscovery.paint_ground_room(), offsets_of()):
#   - whether it is on level 0 (MapHorizon.rooms_on(): the world's frame, not a deathtrap, the ground floor of its
#     miniature, storey 0) and its rectangle (MapLayout.rect_of());
#   - its colour and its roads: the catalogue's terrain and exits, which a layout does not change, and the overlay's
#     `ground_color` and `road_style` as MapOverlay.resolve() merges them (terrain < region < room);
#   - where its roads leave its sides (SecretWays.offsets_of(), RoomFacts.side_facts()): its rectangle and scale and
#     those of the rooms beside it (MapLayout.beside(), same_lift()).
# So a room is named where its place differs between the two layouts (the layout's room tables, diff_tables()) and it
# is on level 0 in either, where its overlay fields differ, and every room of level 0 beside a room whose place
# differs, before or after, and of every room that gained or lost a space entered from it or a model across its side
# (RectIndex.crossing_shift() reads both). The spaces' footprints on level 0 (the horizon's tiles, the land's holes) are named apart
# (SPACES), and a change the rooms cannot be named for -- the terrains', regions' or areas' colours or road styles, a
# layer of the overlay added or taken away -- or more than MOST rooms asks for the whole level (WHOLE).
#
# Threads: any. It reads the two layouts' tables and index, the catalogue's rooms and the overlays' `data` as data:
# no resolve(), no side_facts(), no Node, nothing a layout works out lazily. The layouts must be laid out (after
# LayoutPipeline.commit() for the new one: seat_vertical() moves the spaces entered by a way up or down, and with
# them the rooms of a miniature among them) and neither may change while it runs. A layout laid out again is another
# object (LayoutPipeline.relayout()): apply_spaces() on the same one empties its tables in place, and the same object
# passed twice is taken for a layout that did not change.
#
# The hook (GroundDiscovery.take_relayout(), called by map_explorer's adopt_laid_out() and the geometry editor's
# take_up()): MapHorizon keeps the layout and a snapshot of the overlay the ground was last made from
# (ground_layout(), ground_overlay(): overlay_snapshot() taken when level 0 is made or taken up); after commit(),
#     var ids := GroundDiff.changed_level0(horizon.ground_layout(), catalogue.layout, horizon.ground_overlay(), overlay, catalogue)
#     var kept: bool = world_terrain.adopt_layout(catalogue, overlay, window, ids)
#     window.reload_visuals(kept)   # keep_distant: the level-0 batch and the land's base were brought up to date
# (see GroundDiscovery.adopt_layout() and MapHorizon.adopt_layout()). Passing the same overlay object twice compares the
# layouts alone: the geometry editor edits its overlay in place, so the one the ground was made from is a snapshot.

## Marks the ids may carry, which no room's id looks like (a map id is a number).
## The whole level is to be made again.
const WHOLE: String = "*whole"
## The spaces' footprints on level 0 may have changed: the horizon's tiles and the land's footprints are worked out
## again (the rooms named beside it are still taken a room at a time).
const SPACES: String = "*spaces"
## More rooms than this and the whole level is made again: a room at a time costs about what a room of a whole build
## costs, and more (the index kept up, the fog, the extents), so past a tenth of the level a build is as quick.
const MOST: int = 2000
## How far round a room's rectangle another room stands beside it (MapLayout.BESIDE_GAP) and more, in cells.
const NEAR: float = 0.05
## The overlay's fields a room of level 0 is drawn by, as resolve() merges them.
const FIELDS: Array[String] = ["ground_color", "road_style"]
## The groups of the overlay's data changed_level0() reads (overlay_rooms(), ground_fields()), with its `sources`.
const GROUPS: Array[String] = ["terrain", "regions", "areas", "rooms"]

## What changed_level0() compares of an overlay, as it stands now: a MapOverlay holding the overlay's `sources` and the
## groups it reads (terrain, regions, areas, rooms), nothing else (not the spaces, the base layer or the caches), to
## pass as `old_overlay` once the overlay has been edited in place. Main thread, or wherever the overlay is not being
## written. Each group is another dictionary of the same entries, so that an entry replaced under the overlay is
## another object and every other entry is what it was: the compares tell the two apart by identity
## (OverlayCopies.entries_same(), changed_entries()), which costs one comparison an entry where a deep copy of the group
## cost about 1.2 us an entry. An entry is never written into in place, only replaced.
static func overlay_snapshot(overlay: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	copy.sources = overlay.sources.duplicate()
	copy.seeding = overlay.seeding
	var data: Dictionary = {}
	for group: String in GROUPS:
		# Another dictionary of the same entries, so that an entry replaced under the overlay is another
		# object and every other entry is what it was: changed_level0() tells the two apart by identity
		# (OverlayCopies.entries_same()), which costs one comparison an entry where a deep copy of the
		# group cost about 1.2 us an entry. Only the rooms: the terrains, regions and areas are a few dozen
		# entries, copied whole, so that a patch written into in place is still told apart (FIX.146).
		data[group] = (overlay.data.get(group, {}) as Dictionary).duplicate(not group in OverlayCopies.SHARED_GROUPS)
	copy.data = data
	return copy

## The rooms of level 0 whose ground may differ between `old_layout` with `old_overlay` and `new_layout` with
## `new_overlay`, sorted, with SPACES first where the spaces' footprints may; [WHOLE] where the whole level is to be
## made again. Empty where nothing of level 0 changed.
static func changed_level0(old_layout: MapLayout, new_layout: MapLayout, old_overlay: MapOverlay, new_overlay: MapOverlay,
		catalogue: MapCatalogue) -> PackedStringArray:
	if old_layout == null or new_layout == null or catalogue == null:
		return PackedStringArray([WHOLE])
	var found: Dictionary[String, bool] = {}
	if not is_same(old_overlay, new_overlay):
		if old_overlay == null or new_overlay == null or not overlay_rooms(old_overlay, new_overlay, catalogue, found):
			return PackedStringArray([WHOLE])
	var spaces: bool = false
	if not is_same(old_layout, new_layout):
		var old_tables: Dictionary = old_layout.diff_tables()
		var new_tables: Dictionary = new_layout.diff_tables()
		var moved: Dictionary[String, bool] = {}
		changed_keys(old_tables["rooms"], new_tables["rooms"], moved)
		if moved.size() > MOST * 4:
			return PackedStringArray([WHOLE])
		for id: String in moved:
			if not catalogue.rooms.has(id):
				continue
			var was: Array = place(old_layout, catalogue, id)
			var now: Array = place(new_layout, catalogue, id)
			if was == now:
				continue
			if was[0] or now[0]:
				found[id] = true
			# Whoever stands beside it, before and after: where their roads leave them follows it. And whether it is the
			# anchor of a space, whose footprint stands off its cell.
			if was[1]:
				near_rooms(old_layout, catalogue, was[2], found)
			if now[1]:
				near_rooms(new_layout, catalogue, now[2], found)
			if (old_tables["fronts_from"] as Dictionary).has(id) or (new_tables["fronts_from"] as Dictionary).has(id):
				spaces = true
			if found.size() > MOST:
				return PackedStringArray([WHOLE])
		# A room that gained or lost a space entered from it, or a model across its side, stands at the middle of its
		# sides (RectIndex.crossing_shift()): the roads of the rooms beside it no longer leave off the middle, though
		# neither its place nor theirs moved.
		var entered: Dictionary[String, bool] = {}
		for table: String in ["fronts_from", "side_doors"]:
			var was_rooms: Dictionary = old_tables[table]
			var now_rooms: Dictionary = new_tables[table]
			for id: Variant in was_rooms:
				if not now_rooms.has(id):
					entered[str(id)] = true
			for id: Variant in now_rooms:
				if not was_rooms.has(id):
					entered[str(id)] = true
		for id: String in entered:
			if not catalogue.rooms.has(id):
				continue
			found[id] = true
			near_rooms(old_layout, catalogue, old_layout.rect_of(id), found)
			near_rooms(new_layout, catalogue, new_layout.rect_of(id), found)
			spaces = true
		if found.size() > MOST:
			return PackedStringArray([WHOLE])
		spaces = spaces or old_tables["spaces"] != new_tables["spaces"] or old_tables["claims"] != new_tables["claims"] \
			or old_tables["children"] != new_tables["children"]
	# Only the rooms of level 0 of either layout.
	var ids: PackedStringArray = []
	for id: String in found:
		if level0(old_layout, catalogue, id) or level0(new_layout, catalogue, id):
			ids.append(id)
	# A room beside a footprint's cell gives the footprint its roads (GroundEdges.foot_roads()): the footprint is
	# painted again with it.
	if not spaces:
		for id: String in ids:
			if beside_footprint(old_layout, catalogue, id) or beside_footprint(new_layout, catalogue, id):
				spaces = true
				break
	if ids.size() > MOST:
		return PackedStringArray([WHOLE])
	ids.sort()
	if spaces:
		ids.insert(0, SPACES)
	return ids

## Whether a room of a layout stands beside a cell a footprint of the world's level 0 claims (SpaceNesting.footprints(),
## a table read): on a side or across a corner.
static func beside_footprint(layout: MapLayout, catalogue: MapCatalogue, id: String) -> bool:
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	if claims.is_empty() or not level0(layout, catalogue, id):
		return false
	for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(1.0), 0):
		if claims.has(cell):
			return true
	return false

## Whether the ids ask for the whole level.
static func whole(ids: PackedStringArray) -> bool:
	return ids.has(WHOLE)

## Whether the ids say the spaces' footprints may have changed.
static func spaces_changed(ids: PackedStringArray) -> bool:
	return ids.has(SPACES)

## The rooms of the ids, the marks left out.
static func rooms(ids: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in ids:
		if not id.begins_with("*"):
			found.append(id)
	return found

## Whether a room is on the world's level 0 as MapHorizon.rooms_on() has it.
static func level0(layout: MapLayout, catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.rooms.has(id) and layout.frame_of(id) == MapLayout.WORLD and not layout.deathtrap(id) \
		and layout.storey_in_space(id) == 0 and layout.storey_of(id) == 0

## A room's place as the ground reads it: [on level 0, standing in the world on storey 0 (whoever is beside it there
## reads it), its rectangle, its lift, its scale, its frame, its storey].
static func place(layout: MapLayout, catalogue: MapCatalogue, id: String) -> Array:
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	return [level0(layout, catalogue, id), frame == MapLayout.WORLD and storey == 0, layout.rect_of(id), layout.ground.band_lift(id),
		layout.scale_of(id), frame, storey, layout.storey_in_space(id)]

## Adds the rooms of level 0 on the world's storey 0 (the layout's rectangle index) in the cells `rect` takes, and in
## those NEAR past each of its sides, as MapLayout.beside() looks across a side (side_strip()): the rooms it may stand
## beside, or in. Not the cells off its corners, which no side reaches.
static func near_rooms(layout: MapLayout, catalogue: MapCatalogue, rect: Rect2, found: Dictionary[String, bool]) -> void:
	var index: Dictionary = layout.index_of(MapLayout.WORLD)
	var cells: Dictionary[Vector3i, bool] = {}
	for grown: Rect2 in [rect.grow_individual(NEAR, 0.0, NEAR, 0.0), rect.grow_individual(0.0, NEAR, 0.0, NEAR)]:
		for cell: Vector3i in RectIndex.rect_cells(grown, 0):
			cells[cell] = true
	for cell: Vector3i in cells:
		if not index.has(cell):
			continue
		for other: Variant in index[cell]:
			var key: String = str(other)
			if not found.has(key) and level0(layout, catalogue, key):
				found[key] = true

## Adds to `into` every key whose entry differs between the tables of `old` and `new` (dictionaries of dictionaries by
## name): present in one only, or different in both. A table equal as a whole costs one comparison.
static func changed_keys(old: Dictionary, new: Dictionary, into: Dictionary[String, bool]) -> void:
	for name: Variant in old:
		var a: Dictionary = old[name]
		var b: Dictionary = new.get(name, {})
		if a == b:
			continue
		for key: Variant in a:
			if not b.has(key) or b[key] != a[key]:
				into[str(key)] = true
		for key: Variant in b:
			if not a.has(key):
				into[str(key)] = true

## Adds to `into` every room whose entry differs between two dictionaries of rooms: in one only, or
## different in both. An entry that is the same object in both -- an overlay snapshot taken as
## said_snapshot() shares the entries no write has replaced -- says the same thing as itself and costs
## one comparison, where comparing the rooms as a whole group costs a deep compare of every entry.
static func changed_entries(old: Dictionary, new: Dictionary, into: Dictionary[String, bool]) -> void:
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

## The overlay's changes to the rooms of level 0, into `found`: the rooms whose `ground_color` or `road_style` differ as
## resolve() merges them (ground_fields()). False where a change cannot be told by the room: another stack of layers, or
## a terrain's or a region's colour or road style, or an area's region, changed.
static func overlay_rooms(old: MapOverlay, new: MapOverlay, catalogue: MapCatalogue, found: Dictionary[String, bool]) -> bool:
	if old.sources != new.sources:
		return false
	for group: String in ["terrain", "regions"]:
		var a: Dictionary = old.data.get(group, {})
		var b: Dictionary = new.data.get(group, {})
		if a == b:
			continue
		var keys: Dictionary = a.duplicate()
		keys.merge(b)
		for key: Variant in keys:
			var was: Dictionary = a.get(key, {})
			var now: Dictionary = b.get(key, {})
			for field: String in FIELDS:
				if was.get(field) != now.get(field):
					return false
	var areas_a: Dictionary = old.areas()
	var areas_b: Dictionary = new.areas()
	if areas_a != areas_b:
		var keys: Dictionary = areas_a.duplicate()
		keys.merge(areas_b)
		for key: Variant in keys:
			if (areas_a.get(key, {}) as Dictionary).get("region") != (areas_b.get(key, {}) as Dictionary).get("region"):
				return false
	var rooms_a: Dictionary = old.rooms()
	var rooms_b: Dictionary = new.rooms()
	var changed: Dictionary[String, bool] = {}
	# By room, not as a whole group: an entry no write has replaced is the same object and costs one
	# comparison (the whole group costs a deep compare of every entry, whatever changed).
	changed_entries(rooms_a, rooms_b, changed)
	for id: String in changed:
		if catalogue.rooms.has(id) and ground_fields(old.data, catalogue, id) != ground_fields(new.data, catalogue, id):
			found[id] = true
	return true

## The overlay's fields a room is drawn by (FIELDS), as MapOverlay.resolve() merges them from `data` -- the room's own
## entry over its region's (its own `region`, else its area's) over its terrain's -- each null where no layer says.
static func ground_fields(data: Dictionary, catalogue: MapCatalogue, id: String) -> Array:
	var room: Dictionary = (data.get("rooms", {}) as Dictionary).get(id, {})
	var region: String = str(room["region"]) if room.has("region") else \
		str(((data.get("areas", {}) as Dictionary).get(catalogue.field(id, "area", ""), {}) as Dictionary).get("region", ""))
	var region_patch: Dictionary = (data.get("regions", {}) as Dictionary).get(region, {})
	var terrain_patch: Dictionary = (data.get("terrain", {}) as Dictionary).get(catalogue.field(id, "terrain", "FIELD"), {})
	var values: Array = []
	for field: String in FIELDS:
		values.append(room[field] if room.has(field) else region_patch[field] if region_patch.has(field)
			else terrain_patch.get(field))
	return values
