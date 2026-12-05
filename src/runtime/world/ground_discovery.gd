class_name GroundDiscovery
extends RefCounted

# The land's base of level 0 brought up to date on the main thread, an increment at a time, in place of a whole
# pass: a room entered or a secret door found (add_discoveries()), the profile's knowledge read again (reconcile()),
# and a layout laid out again taken up a room at a time (take_relayout(), adopt_layout(), rooms_changed()); with what a
# room or a footprint is painted from (paint_ground_room(), spaces_index(), foot_of(), footprint_rect()). Moved out of
# WorldTerrain as they were (docs/current/architecture.md, "Split files"), which makes one of these (WorldTerrain.discovery)
# and keeps forwarders for what other files and the tests call.
#
# World layer: it reads the window and the distant map (MapWindow, MapHorizon: the record of level 0, the layout and
# overlay the ground stands for) and LocalSpaceRoot, and writes the take-up's base and bookkeeping (GroundTakeup) and
# the roads' offsets' cache (SecretWays). The bytes are those of a base worked out afresh
# (tests/ground_model_smoke.gd: incremental == whole).
#
# Main thread only.

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

## The land this works for (its surface, counters, meter and take_ground()), and the land's take-up and roads' offsets,
## which hold what is brought up to date here.
var terrain: WorldTerrainScript
var takeup: GroundTakeup
var ways: SecretWays

func _init(land: WorldTerrainScript) -> void:
	terrain = land
	takeup = land.takeup
	ways = land.ways

## Takes the discoveries made since the base was brought up to date into it, one at a time (DiscoveryPolicy
## .changes_since()): a room entered cuts its hole and paints its ground, a space whose way in that makes known -- by its
## main way's two rooms or one of its rooms (_space_watch) -- cuts and paints its footprint, and a secret door found
## paints its room's roads again and the offsets of the rooms beside it (discovery_learned()). A room a space is entered
## from, an entrance or a secret door found worked the whole base out again: 70-87 ms at 15-30,000 rooms known (the
## review, 2026-09-30). Always true, for the callers.
func add_discoveries(catalogue: MapCatalogue, _ground: bool = true) -> bool:
	var policy: DiscoveryPolicy = catalogue.discovery
	for change: Array in policy.changes_since(takeup._mask_revision):
		var id: String = change[2]
		if change[1] == "visit":
			if takeup._ground_ids.has(id) and not takeup.base.drawn_rooms.has(id):
				add_ground_room(catalogue, id)
				feet_beside(catalogue, id)
		else:
			discovery_learned(catalogue, id)
		for space: StringName in takeup._space_watch.get(id, []):
			if not takeup.base.drawn_spaces.has(space) and policy.space_drawn(catalogue, space):
				add_ground_space(catalogue, space)
	# The trodden paths whose rooms are now both entered and whose secret doors are found.
	takeup.base.show_paths(policy.enabled, policy.visited, policy.secrets)
	takeup._mask_revision = policy.map_revision
	takeup.mask_texels = takeup.base.texels
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	return true

## A secret door of room `id` found: its road through the door is painted (MapHorizon.known_roads()), and the offsets of
## its roads and those of the rooms beside it, which ask which ways it knows (secret_rooms_near()), are painted again.
func discovery_learned(catalogue: MapCatalogue, id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var touched: Array[String] = [id]
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			touched.append(other)
	for room: String in touched:
		if takeup.base.drawn_rooms.has(room):
			paint_ground_room(catalogue, room, layout.rect_of(room))

## The profile's knowledge read again with Discovery mode as it was (a profile chosen, the same mode set again): one pass
## over the rooms and the spaces, taking in those now discovered, and the roads of the rooms beside secret doors painted
## again. Whether that was enough: something discovered before is not now -- another profile's knowledge -- and the base
## must be worked out again.
func reconcile(catalogue: MapCatalogue) -> bool:
	var policy: DiscoveryPolicy = catalogue.discovery
	var rooms: Array[String] = []
	if policy.enabled:
		for id: String in takeup._ground_ids:
			var now: bool = policy.visited.has(id)
			if now == takeup.base.drawn_rooms.has(id):
				continue
			if not now:
				return false
			rooms.append(id)
	var spaces: Array[StringName] = []
	for space: StringName in takeup._space_claims:
		var now: bool = policy.space_drawn(catalogue, space)
		if now == takeup.base.drawn_spaces.has(space):
			continue
		if not now:
			return false
		spaces.append(space)
	for id: String in takeup.base.secret_painted:
		var known: Color = MapHorizon.known_roads(catalogue, id, takeup._base_roads[int(takeup._ground_ids[id])])
		for side: int in range(4):
			if known[side] < takeup.base.secret_painted[id][side]:
				return false
	var layout: MapLayout = catalogue.layout
	var again: Array[String] = []
	again.append_array(takeup.base.secret_painted.keys())
	again.append_array(ways._sensitive.keys())
	for id: String in again:
		if takeup.base.drawn_rooms.has(id):
			paint_ground_room(catalogue, id, layout.rect_of(id))
	for id: String in rooms:
		add_ground_room(catalogue, id)
		feet_beside(catalogue, id)
	for space: StringName in spaces:
		add_ground_space(catalogue, space)
	takeup.base.show_paths(policy.enabled, policy.visited, policy.secrets)
	takeup._mask_revision = policy.map_revision
	takeup._base_configured_at = policy.configured_at
	takeup.mask_texels = takeup.base.texels
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	return true

## A room of level 0 taken into the base: its rectangle cut (GroundRaster.Base.cut_room()) and its ground painted
## (paint_ground_room()).
func add_ground_room(catalogue: MapCatalogue, id: String) -> void:
	var rect: Rect2 = catalogue.layout.rect_of(id)
	takeup.base.cut_room(id, rect)
	paint_ground_room(catalogue, id, rect)

## A space's footprint on level 0 taken into the base: its hole cut, its cells kept and painted in its terrain's
## colour (GroundRaster.Base.add_foot(), of what foot_of() reads of it).
func add_ground_space(catalogue: MapCatalogue, space: StringName) -> void:
	takeup._foot_rects = []
	var foot: Dictionary = foot_of(catalogue, space, takeup._space_claims[space], true)
	# Its cells' roads from the rooms beside them as the base paints those rooms (the table's, GroundEdges.foot_roads()).
	foot["roads"] = GroundEdges.foot_roads(catalogue.layout, foot["cells"], base_roads())
	takeup.base.add_foot(foot)

## A room's roads by side as the base kept paints it (paint_ground_room(): the batch's widths), for
## GroundEdges.foot_roads(); none for a room the base has not drawn (with Discovery mode on, not entered), one the batch
## has no tile of, or one with a road through a secret door, as GroundEdges.table_roads() has a table's rows.
func base_roads() -> Callable:
	return func(id: String) -> Color:
		var index: int = int(takeup._ground_ids.get(id, -1))
		if index < 0 or takeup._base_secret.has(id) or not takeup.base.drawn_rooms.has(id):
			return Color(0, 0, 0, 0)
		return takeup._base_roads[index]

## A room taken into the base gives the footprints drawn beside it their roads towards it (GroundEdges.foot_roads()):
## each is painted again, as a whole pass paints it after the rooms.
func feet_beside(catalogue: MapCatalogue, id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	if claims.is_empty():
		return
	var again: Array[StringName] = []
	for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(1.0), 0):
		var space: Variant = claims.get(cell)
		if space == null:
			continue
		var key := StringName(str(space))
		if not key in again and takeup.base.drawn_spaces.has(key) and takeup._space_claims.has(key):
			again.append(key)
	for space: StringName in again:
		add_ground_space(catalogue, space)

## Paints a room of level 0 into the grounds the land draws it by (FIX.22, GroundRaster.Base.paint_room()): the colour, the
## kind and the roads its tile has in the distant map's batch, a road through a secret door not found left out, as the
## tile leaves it (MapHorizon.known_roads()), by its rank (MapHorizon.room_ranks()); and its roads' offsets, which the
## base asks of this thread (answer_offsets()). Nothing where the batch has no tile of it.
func paint_ground_room(catalogue: MapCatalogue, id: String, rect: Rect2) -> void:
	if takeup._base_kinds.is_empty():
		return
	var index: int = int(takeup._ground_ids.get(id, -1))
	if index < 0:
		return
	var widths: Color = takeup._base_roads[index]
	var secret: bool = takeup._base_secret.has(id)
	if secret:
		widths = MapHorizon.known_roads(catalogue, id, widths)
	takeup._asking = catalogue
	takeup.base.paint_room(id, rect, takeup._base_colours[index], takeup._base_kinds[index], widths, secret, int(takeup._ranks[id]))

## The footprints standing on level 0 that the base cuts and paints, by space, each with the cells the layout claims for
## it there in the layout's order (SpaceNesting.footprints()); not a miniature standing on the land
## (GroundEdges.stands_on_land()), whose own rooms are cut as rooms are and over the rest of which the land runs on
## to meet them along its wandering line (TODO FIX.18, FIX.12). And, by room, the spaces a discovery there may make the
## way into known (DiscoveryPolicy.way_in_known()): the two rooms of its main way (MapLayout.front_way()), and for a space entered
## from nowhere on the map its rooms.
func index_spaces(catalogue: MapCatalogue) -> void:
	var found: Array = spaces_index(catalogue)
	takeup._space_claims = found[0]
	takeup._space_watch = found[1]

## index_spaces()' two lookups for the catalogue's layout, [the cells claimed by space, the spaces to look at again by
## room], made afresh and kept by nobody: what a base worked out on a worker is given (base_input()) while the base
## kept goes on with its own.
static func spaces_index(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var space_claims: Dictionary[StringName, Array] = {}
	var space_watch: Dictionary = {}
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var on_land: Dictionary[StringName, bool] = {}
	for cell: Vector3i in claims:
		if cell.z != 0:
			continue
		var space := StringName(str(claims[cell]))
		if not on_land.has(space):
			on_land[space] = GroundEdges.stands_on_land(layout, space)
		if on_land[space]:
			continue
		if not space_claims.has(space):
			space_claims[space] = []
		space_claims[space].append(cell)
	# A miniature under the land is not cut either (GroundEdges.under_land()): the hole showed it far down under the ledge.
	for space: StringName in space_claims.keys():
		if GroundEdges.under_land(layout, space, space_claims[space]):
			space_claims.erase(space)
		else:
			# FIX.662: a miniature with a ground of its own cuts and paints only the cells its rooms take (LayoutLand.ground_cells());
			# the rest of its box is the land's, which the bake owns.
			var kept: Array = LayoutLand.ground_cells(layout, space, space_claims[space])
			if kept.is_empty():
				space_claims.erase(space)
			else:
				space_claims[space] = kept
	for space: StringName in space_claims:
		var front: Dictionary = layout.front_way(space)
		var from: String = str(front.get("room", ""))
		var watched: Array = [from, str(front.get("to", ""))]
		if from.is_empty() or not catalogue.rooms.has(from):
			watched.append_array(layout.space(space).get("members", []))
		for id: Variant in watched:
			if str(id).is_empty():
				continue
			if not space_watch.has(str(id)):
				space_watch[str(id)] = []
			(space_watch[str(id)] as Array).append(space)
	return [space_claims, space_watch]

## What a space's footprint on level 0 cuts and paints, as the base takes it (GroundRaster.Base.add_foot(), BaseInput.feet):
## the cells the layout claims for it there (`cells`); what it cuts -- its own rectangle, with whether it meets the
## land along its wandering line (GroundEdges.blends_with_land()), or, standing in its own rooms' cells, those
## cells whole --; whether it is `drawn`; and what its cells are painted with: its terrain's colour (GroundModel
## .COLOURS, the room view's) and its ground's kind, or nothing for a cave's, whose footprint is the ground over it,
## which the land draws as its own.
static func foot_of(catalogue: MapCatalogue, space: StringName, cells: Array, drawn: bool) -> Dictionary:
	var rule: Dictionary = foot_rule(catalogue.layout, space, cells)
	return {"space": space, "cells": cells.duplicate(), "rects": rule["rects"], "blend": rule["blend"], "drawn": drawn,
		"paint": rule["paint"], "colour": rule["colour"], "kind": rule["kind"]}

## The one rule of what a footprint claiming `cells` of level 0 of `layout` cuts and paints, for the whole pass (foot_of()) and
## for a layout taken up a room at a time alike (rooms_changed(), foot_rects(), space_mark()): {"rects" it cuts, "blend" whether
## it meets the land along its wandering line, "paint" whether its cells are painted, "colour", "kind", "terrain"}. A footprint
## the land owns (GroundEdges.land_owns_foot(), 7efe0761e) cuts nothing and paints nothing: the land is its ground. The take-up
## had its own copy of the cut and the paint without that, and marked and painted owned footprints a whole pass leaves.
static func foot_rule(layout: MapLayout, space: StringName, cells: Array) -> Dictionary:
	var record: Dictionary = layout.space(space)
	var rects: Array[Rect2] = []
	var blend: bool = false
	if record.has("cells") or str(record.get("display", "")) == "miniature":
		# A miniature's own ground lies in its rooms' cells alone (FIX.662: spaces_index() hands only those), not over its box.
		for cell: Vector3i in cells:
			rects.append(RectIndex.cell_rect(cell))
	else:
		rects.append(GroundEdges.footprint_rect(layout, space))
		blend = GroundEdges.blends_with_land(layout, space)
	var terrain: String = str(record.get("terrain", ""))
	var owned: bool = GroundEdges.land_owns_foot(layout, space, cells)
	if owned:
		rects.clear()
	return {"rects": rects, "blend": blend, "paint": not owned and not terrain in ["TUNNEL", "CAVERN"],
		"colour": Color(str(GroundKinds.COLOURS.get(terrain, GroundKinds.COLOUR_NONE))),
		"kind": int(GroundKinds.TYPES.get(terrain, 0)), "terrain": terrain}

# --- A layout taken up a room at a time (docs/current/world-streaming.md, "Level 0 residency") -----------------------------------
# An edit in the geometry editor, or the overlay changed on disk, laid the map out again, and the new layout drew the
# distant map's level 0 again (21,000 rooms, 460-600 ms), and so the land's base (73-500 ms) and the offsets of its
# roads (307 ms), whatever the edit moved. adopt_layout() takes the rooms GroundDiff names up instead: the distant map's
# (MapHorizon.adopt_layout()), then the base's (rooms_changed()), which paints and marks again only the cells those rooms
# stood in and stand in, from every room and footprint there, so that the bytes are those of a base worked out afresh
# (tests/ground_model_smoke.gd's layout_edits()).

## A layout laid out again taken up by the ground (the geometry editor's take_up(), the overlay's adopt_laid_out()):
## after LayoutPipeline.commit(), the rooms of level 0 that differ between the layout and the overlay the ground was
## made from (window.horizon.ground_layout(), ground_overlay(): a snapshot, since the editor edits its overlay in place)
## and the catalogue's layout and `overlay` (GroundDiff.changed_level0()), taken up a room at a time (adopt_layout()).
## Returns reload_visuals()' keep_distant:
##     window.reload_visuals(world_terrain.take_relayout(catalogue, overlay, window))
## Main thread.
##
## `ground` is the relayout's own input for the ground (LayoutResult.ground, made on its thread where it found that
## the ground would be made whole again; step 7): where the level 0 was not kept, the distant map makes it from that
## table on a worker and the land its base beside it, with the roads' offsets looked up, instead of both on this thread.
func take_relayout(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, ground: GroundModel.GroundInput = null) -> bool:
	terrain.meter.begin()
	var kept: bool = take_relayout_now(catalogue, overlay, window)
	if not kept and ground != null and is_same(ground.catalogue, catalogue) and is_same(ground.layout, catalogue.layout):
		window.horizon.take_ground(ground)
		terrain.take_ground(ground)
		terrain.count("relayout_grounds")
	terrain.meter.end()
	return kept

func take_relayout_now(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow) -> bool:
	var started: int = Time.get_ticks_usec()
	var horizon: MapHorizon = window.horizon
	var ids: PackedStringArray = GroundDiff.changed_level0(horizon.ground_layout(), catalogue.layout, horizon.ground_overlay(),
		overlay, catalogue)
	terrain.stats["diff_last_us"] = Time.get_ticks_usec() - started
	terrain.stats["diff_last_ids"] = ids.size()
	var kept: bool = adopt_layout(catalogue, overlay, window, ids)
	terrain.stats["take_relayout_last_us"] = Time.get_ticks_usec() - started
	return kept

## The seam for a layout laid out again (take_relayout()): after LayoutPipeline.commit(), with `ids` from
## GroundDiff.changed_level0() of the layout the ground stands for (window.horizon.ground_layout()) and the catalogue's,
## and of the overlay before (window.horizon.ground_overlay()) and `overlay`:
##     var ids := GroundDiff.changed_level0(window.horizon.ground_layout(), catalogue.layout, old_overlay, overlay, catalogue)
##     window.reload_visuals(world_terrain.adopt_layout(catalogue, overlay, window, ids))
## The distant map's level 0 is taken up a room at a time (MapHorizon.adopt_layout()), and the land's base with it
## (rooms_changed()) where it stands for that level 0 and its layout; the next update_mask() hands the land what changed.
## Returns whether the distant map kept its level 0 -- reload_visuals()' keep_distant -- else every level is forgotten
## and made afresh as before, the base with it. Where the base could not be taken up (not worked out yet, or for
## something else) it is worked out afresh at the next update_mask(), as before. Main thread.
func adopt_layout(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, ids: PackedStringArray) -> bool:
	var started: int = Time.get_ticks_usec()
	var horizon: MapHorizon = window.horizon
	var record: Dictionary = horizon.kept_level(0)
	var ready: bool = terrain.surface != null and terrain.surface.loaded and takeup._base_layout != null and record.has("kinds") \
		and takeup.base.mask.size() == terrain.surface.width * terrain.surface.height * MASK_TEXELS * MASK_TEXELS \
		and is_same(takeup._base_layout, horizon.ground_layout()) and takeup._mask_base_key == GroundTakeup.base_key_for(catalogue, takeup._base_layout, record) \
		and (ways._offsets_key.is_empty() or ways._offsets_key == SecretWays.offsets_key_for(catalogue, takeup._base_layout)) \
		and not GroundDiff.whole(ids)
	if ready:
		takeup.ensure_index()
	var taken: Dictionary = horizon.adopt_layout(catalogue, overlay, ids)
	if taken.is_empty():
		terrain.count("adopts_refused")
		return false
	if not ready:
		terrain.count("adopts_base_left")
		return true
	rooms_changed(catalogue, window, ids)
	terrain.count("adopts")
	terrain.stats["adopt_last_us"] = Time.get_ticks_usec() - started
	return true

## The base brought up to the catalogue's layout for the rooms of `ids` (GroundDiff.changed_level0()), the distant map's
## level 0 already taken up (MapHorizon.adopt_layout()): each room's cells before and after, and the footprints' where
## GroundDiff says the spaces changed, are painted and marked again from every room and footprint there -- the grounds,
## roads and offsets by rank (GroundRaster.Base.paint()), the mask's texels by texel_value() -- and their offsets worked out again;
## the mask's tiles there go to the mipmaps' job. No pass over the level: the rooms by cell come from the index
## (_cell_rooms).
func rooms_changed(catalogue: MapCatalogue, window: MapWindow, ids: PackedStringArray) -> void:
	var started: int = Time.get_ticks_usec()
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
	var record: Dictionary = window.horizon.kept_level(0)
	takeup._ground_ids = record["indices"]
	takeup._base_colours = record["colours"]
	takeup._base_roads = record["roads"]
	takeup._base_kinds = record["kinds"]
	takeup._base_secret = record["secret_roads"]
	var named: PackedStringArray = GroundDiff.rooms(ids)
	var gone: Dictionary[String, bool] = {}
	var touched: Dictionary[Vector2i, bool] = {}
	for id: String in named:
		gone[id] = true
		var was: bool = takeup._room_rects.has(id)
		if was:
			for cell: Vector2i in GroundRaster.index_cells(takeup._room_rects[id]):
				touched[cell] = true
				if takeup._cell_rooms.has(cell):
					var list: Array = takeup._cell_rooms[cell]
					list.erase(id)
					if list.is_empty():
						takeup._cell_rooms.erase(cell)
			takeup._room_rects.erase(id)
		if not takeup._ground_ids.has(id):
			takeup.base.drawn_rooms.erase(id)
			takeup.base.secret_painted.erase(id)
			continue
		var rect: Rect2 = layout.rect_of(id)
		takeup._room_rects[id] = rect
		for cell: Vector2i in GroundRaster.index_cells(rect):
			touched[cell] = true
			if takeup._cell_rooms.has(cell):
				takeup._cell_rooms[cell].append(id)
			else:
				takeup._cell_rooms[cell] = [id]
		# A room come onto the level is drawn as a whole pass draws it: with Discovery mode on, once entered.
		if not was:
			if not policy.enabled or policy.visited.has(id):
				takeup.base.drawn_rooms[id] = true
			else:
				takeup.base.drawn_rooms.erase(id)
	# Where the roads of these rooms leave them follows the rooms beside them, which GroundDiff named with them: worked
	# out again for the new layout. The rest of the cache holds (offsets_of()).
	for key: String in ways._offsets_known.keys():
		if gone.has(key.get_slice("|", 0)):
			ways._offsets_known.erase(key)
	for id: String in named:
		ways._sensitive.erase(id)
	# The load's offsets carried over the same way, where they stood for the layout before (take_ground()).
	var carry: bool = ways._ground != null and takeup._base_layout != null and ways._ground_key == SecretWays.offsets_key_for(catalogue, takeup._base_layout)
	ways._offsets_key = SecretWays.offsets_key_for(catalogue, layout)
	if carry:
		ways._ground = ways._ground.carried(layout, named)
		ways._ground_key = ways._offsets_key
	else:
		terrain.take_ground(null)
	# A footprint's cells beside a room named carry that room's roads (GroundEdges.foot_roads()): painted again with it,
	# before and after, though the footprint itself did not change.
	for frame_layout: MapLayout in [takeup._base_layout, layout]:
		if frame_layout == null:
			continue
		var claims: Dictionary = SpaceNesting.footprints(frame_layout, MapLayout.WORLD)
		if claims.is_empty():
			continue
		for id: String in named:
			if not catalogue.rooms.has(id):
				continue
			for cell: Vector3i in RectIndex.rect_cells(frame_layout.rect_of(id).grow(1.0), 0):
				if claims.has(cell):
					touched[Vector2i(cell.x, cell.y)] = true
	if GroundDiff.spaces_changed(ids):
		spaces_changed(catalogue, touched)
	# The trodden paths of the new layout (GroundModel.path_rows()): the cells of those painted before and of those now
	# are painted again, so that a path the layout moved, gave or took is as a whole pass paints it.
	# Where the new layout draws none (MapLayout.paths_drawn), those painted are taken away.
	var paths: Array[GroundModel.PathRow] = []
	if layout.paths_drawn:
		paths = GroundModel.path_rows(catalogue, layout)
	for index: int in takeup.base.paths_shown:
		for cell: Vector2i in takeup.base.paths[index].cells:
			touched[cell] = true
	for row: GroundModel.PathRow in paths:
		for cell: Vector2i in row.cells:
			touched[cell] = true
	# The cells touched, emptied: nothing painted them yet. Painted again by every room and footprint there, each only
	# there (GroundRaster.Base.clear_cells() clips the painting to them).
	takeup.base.clear_cells(touched)
	var painters: Dictionary[String, bool] = {}
	for cell: Vector2i in touched:
		for id: Variant in takeup._cell_rooms.get(cell, []):
			if takeup.base.drawn_rooms.has(str(id)):
				painters[str(id)] = true
	for id: String in painters:
		paint_ground_room(catalogue, id, takeup._room_rects[id])
	var none := Color(0, 0, 0, 0)
	var foot_priority: int = takeup.base.foot_priority()
	# A footprint's cells carry the roads of the rooms beside them (GroundEdges.foot_roads()), as the whole pass paints
	# them (base_input()): a room moved beside a footprint gives it a road, one moved away takes it.
	var table: GroundModel.GroundTable = window.horizon.ground_table(catalogue)
	var roads_of: Callable = GroundEdges.table_roads(table, policy.enabled, policy.visited) if table != null else Callable()
	for space: StringName in takeup._space_claims:
		if not takeup.base.drawn_spaces.has(space):
			continue
		# As foot_of() paints it (foot_rule()).
		var rule: Dictionary = foot_rule(layout, space, takeup._space_claims[space])
		if not bool(rule["paint"]):
			continue
		var colour: Color = rule["colour"]
		var kind: int = int(rule["kind"])
		var cells: Array = []
		for cell: Vector3i in takeup._space_claims[space]:
			if touched.has(Vector2i(cell.x, cell.y)):
				cells.append(cell)
		if cells.is_empty():
			continue
		var roads: Dictionary = GroundEdges.foot_roads(layout, cells, roads_of) if roads_of.is_valid() else {}
		for cell: Vector3i in cells:
			takeup.base.paint(Vector2i(cell.x, cell.y), foot_priority, colour, kind, roads.get(cell, none))
	var shown: Dictionary[int, bool] = {}
	takeup.base.paths_on = layout.paths_drawn
	takeup.base.paths = paths
	takeup.base.paths_shown = shown
	takeup.base.show_paths(policy.enabled, policy.visited, policy.secrets)
	takeup.base.end_clip()
	remark(catalogue, touched)
	takeup.mask_texels = takeup.base.texels
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	takeup._mask_base_key = takeup.base_key(catalogue, record)
	takeup._base_layout = layout
	terrain.textures._detail_key = ""
	terrain._preparing = {}
	terrain.stats["changed_rooms"] = named.size()
	terrain.stats["changed_cells"] = touched.size()
	terrain.stats["changed_painters"] = painters.size()
	terrain.stats["rooms_changed_us"] = Time.get_ticks_usec() - started

## The mask's texels of the cells touched marked again from every room and footprint covering them
## (GroundRaster.Base.remark()): the rooms by cell from the index, the footprints the base marks (foot_rects()).
func remark(catalogue: MapCatalogue, touched: Dictionary[Vector2i, bool]) -> void:
	if takeup._foot_rects.is_empty() and not takeup.base.drawn_spaces.is_empty():
		takeup._foot_rects = foot_rects(catalogue)
	takeup.base.remark(touched, takeup._cell_rooms, takeup._room_rects, takeup._foot_rects)

## The footprints the base marks (base.drawn_spaces), each [rectangle, blends], as add_ground_space() marks them.
func foot_rects(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var found: Array = []
	for space: StringName in takeup._space_claims:
		if not takeup.base.drawn_spaces.has(space):
			continue
		var rule: Dictionary = foot_rule(layout, space, takeup._space_claims[space])
		for rect: Rect2 in rule["rects"]:
			found.append([rect, bool(rule["blend"])])
	return found

## The footprints on level 0 laid out again (GroundDiff.SPACES): the spaces indexed again (index_spaces()), and each whose
## cells, rectangle, blend, terrain or drawing changed has its cells before and after touched, and is drawn or not as
## a whole pass draws it.
func spaces_changed(catalogue: MapCatalogue, touched: Dictionary[Vector2i, bool]) -> void:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
	var before: Dictionary[StringName, Array] = takeup._space_claims
	var old_layout: MapLayout = takeup._base_layout
	index_spaces(catalogue)
	var spaces: Dictionary[StringName, bool] = {}
	for space: StringName in before:
		spaces[space] = true
	for space: StringName in takeup._space_claims:
		spaces[space] = true
	for space: StringName in spaces:
		var was: Array = space_mark(old_layout, space, before[space]) if before.has(space) else []
		var now: Array = space_mark(layout, space, takeup._space_claims[space]) if takeup._space_claims.has(space) else []
		var drawn: bool = takeup._space_claims.has(space) and (not policy.enabled or policy.space_drawn(catalogue, space))
		if was == now and drawn == takeup.base.drawn_spaces.has(space):
			continue
		for mark: Array in [was, now]:
			if mark.is_empty():
				continue
			for cell: Vector3i in mark[0]:
				touched[Vector2i(cell.x, cell.y)] = true
			for rect: Rect2 in mark[1]:
				for cell: Vector2i in GroundRaster.index_cells(rect):
					touched[cell] = true
		if drawn:
			takeup.base.drawn_spaces[space] = true
			takeup.base.space_cells[space] = (takeup._space_claims[space] as Array).duplicate()
		else:
			takeup.base.drawn_spaces.erase(space)
			takeup.base.space_cells.erase(space)
	takeup._foot_rects = []

## What a space's footprint marks and paints on level 0 of `layout`, for spaces_changed(): [its cells, its rectangles,
## whether it blends with the land, its terrain].
static func space_mark(layout: MapLayout, space: StringName, cells: Array) -> Array:
	var rule: Dictionary = foot_rule(layout, space, cells)
	return [cells, rule["rects"], rule["blend"], rule["terrain"], rule["paint"]]
