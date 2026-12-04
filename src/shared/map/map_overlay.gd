class_name MapOverlay
extends RefCounted

# Authored presentation data, layered over the imported map.
#
# The map file says what a room *is*: identity, coordinates, topology, terrain. This says
# how that room should *look*. The two are kept apart deliberately -- reimporting a map
# replaces everything in the first category and must not discard anything in the second.
#
# Four levels, each overriding the one before it, field by field. Changing one property of
# one room never requires restating the rest:
#
#     built-in default  <  terrain  <  region (via the room's area)  <  room
#
# A region is a named visual identity -- shire, mirkwood, moria -- that several areas can
# share. Among other things it says what gets left lying about there (`accents`) and what
# colour it is: `palette` tints every asset-pack mesh in it and `saturation` decides how
# much of the pack's own colour survives, which is what keeps five packs from each
# insisting on their own.
#
# Rooms are keyed by MUME's own room id, as `mume:<server id>`, wherever the game supplied
# one. That id survives a reimport and means the same room in another map, so a file
# curated against one export reads correctly against the next. A room the game gave no id --
# 2,611 of adra.xml's -- is keyed by its fingerprint, `fp:<twelve hex>`, a hash of its name,
# description, terrain, exits and the names of the rooms they lead to
# (MapCatalogue.room_fingerprint()), which a re-export that numbers the rooms afresh keeps too.
# The few rooms alike to another even with their neighbours' descriptions counted are keyed
# `local:<export's hash>:<map id>`, which names them only in that export. The map file's own
# id is still read as a key -- it is the number the explorer shows beside a room, and older
# files and tools write it -- and such an entry may record the `server_id` it was written
# against, so that a reimport which renumbers it is reported rather than silently applied to
# the wrong room. In memory every room is under its map-file id, which is what the rest of the
# renderer speaks; the translation happens when a file is read and again when one is written,
# so a file read with map ids is written with fingerprints, and a `mume:` or `fp:` room this
# map does not contain is kept as it is, for a map that does. The same goes for the rooms a
# space names, its anchor and seed, and a space's id or a position's frame that embeds a room's
# key (`house:2447` in memory is `house:fp:...` in the file).
#
# Multiple files may be layered (base, then world, then local edits); later files override
# earlier ones per field. The last of them is the one being edited. Saving writes only what
# differs from the layers under it, so a personal overlay never takes a frozen copy of the
# regions and readings that ship with the project, which would hide every later change to
# them from anyone who loads it.
#
# A prop may say where it stands. By default the rules in MapProps find it a place; an author
# who has put it somewhere by hand writes the place beside its name, in the room's own frame
# -- east and north of the room's middle, in room units -- so that the prop moves with its
# room wherever the room itself is later drawn, and at whatever scale.
#
# One layer is not authored at all. Between the region and the room sits what the map's own
# words say about the room -- see RoomProps -- so that a forest described as pines comes out
# as conifers whatever its region's default, and a room whose contents list a chest gets a
# chest. It is derived, so a room's own entry always wins over it; an author who lists a
# room's `props` has said the last word. bake_rooms() writes the derived result into that
# form, one room or all of them, so an overlay can be generated, curated by hand, and have
# single rooms generated again without losing the hand's work.
#
# The `spaces` section says which places are local spaces (docs/current/map-layout.md, "Frames and local spaces"): frames of
# their own, drawn in the world as a miniature of their rooms or as a model of what they are.
# It is layered like the rest, field by field, and keyed by the space's id rather than by a
# room; the rooms a space names are keyed as rooms are keyed here. Only what a hand or a rule
# says is stored. Where the rooms stand inside, the footprint's default and the fit are
# MapLayout's, worked out again at every load.

## Regional identity that ships with the project. Layered under anything the user edits.
const REGIONS: String = "res://data/overlays/regions.json"
## Per-room readings that ship with the project: what a reader made of a room's words where
## the rules could not -- which way its bridge runs, that its "bridge" is the one seen from
## the bank. Layered over the regions and under anything the user edits.
const READINGS: String = "res://data/overlays/readings.json"
## The local spaces that ship with the project (docs/current/map-layout.md, "Where spaces come from"): the places drawn as a frame of
## their own, and what a hand corrected in those the rules find; the hand's room positions and sizes. Layered under
## anything the user edits, so that one line of theirs changes or reverts one thing about a space. The hand layer, in
## overlay schema 4 since FEAT.83 step 3 (SpaceSchema; spaces.json before, renamed as FEAT.76 decided).
const SPACES: String = "res://data/overlays/layout_hand.json"
## found.json (FoundLayer, R.4) is the lowest: what the rules and the layout found, under every hand's layer. It is
## read with them but kept apart (MapOverlay.found), never merged, so its place in the list only says that it ships.
## The readings' blocked sides (OverlaySchema.READINGS_SIDES_LAYER) lie over the regions and under readings.json, so every
## hand side wins; the props layer (OverlaySchema.PROPS_LAYER, FEAT.126) over them, also under readings.json, so a
## hand's `add` wins; the readings' water current (OverlaySchema.READINGS_WATER_LAYER) over them, under readings.json, so
## a hand's `water_pace` wins; the readings' accepted skies (OverlaySchema.READINGS_SKIES_LAYER) over them, under
## readings.json, so a hand's sky, environment or up_a_tree wins; the place readings' accepted skies
## (OverlaySchema.READINGS_PLACES_LAYER) over those, also under readings.json; the readings' light (OverlaySchema.READINGS_LIGHT_LAYER)
## over them, under readings.json, so a hand's gloom or saturation wins; the readings' mist
## (OverlaySchema.READINGS_MIST_LAYER, data only so far) and the particles and ground
## cover (OverlaySchema.READINGS_GROUND_LAYER, data only) and the waterfronts
## (OverlaySchema.READINGS_PLACE_LAYER, data only) and the places' cultures (data/overlays/place_culture.json, tools/place_culture.py: a place's culture for its rooms that read none) over them, under readings.json; the readings' materials
## (OverlaySchema.READINGS_MATERIALS_LAYER, TODO Y.21) over them, under readings.json, so a hand's `masonry` wins. The readings'
## ceilings (OverlaySchema.READINGS_CEILINGS_LAYER, TODO FEAT.18) over them, under readings.json, so a hand's `ceiling_rise` wins. The vast places' envelopes (OverlaySchema.PLACES_ENVELOPES_LAYER, TODO FEAT.29) over the ceilings, under readings.json, so a hand's `ceiling_rise` or `envelope` wins. The readings' climbs (OverlaySchema.READINGS_CLIMBS_LAYER, TODO FIX.125) over them, under readings.json and the hand layer, so a hand's `climb` wins. The seeds lie lowest, right over the regions: Pandora's first positions (OverlaySchema.PANDORA_SEED_LAYER; the user, 2026-11-01: Pandora only seeds positions) and the Pandora-era relief reading's climbs and scales (RELIEF_CLIMBS_LAYER, RELIEF_SCALE_LAYER), so every reading and every hand line wins over them. The Pandora layers (pandora.json, pandora_surface.json) and the ways readings' (readings_ways.json) were retired 2026-10-24 (FEAT.109) into the hand layer; on 2026-11-02 the Pandora lines among them moved out to the seed layer, the ways readings' stayed. The house census (OverlaySchema.HOUSE_CENSUS_LAYER, FIX.797 H1) lies right under the hand layer, over readings.json: the models a rule chose, which a hand's model overrides.
const DEFAULTS: Array[String] = [FoundLayer.PATH, REGIONS, OverlaySchema.PANDORA_SEED_LAYER,
	OverlaySchema.RELIEF_CLIMBS_LAYER, OverlaySchema.RELIEF_SCALE_LAYER, OverlaySchema.READINGS_SIDES_LAYER,
	OverlaySchema.PROPS_LAYER, OverlaySchema.READINGS_WATER_LAYER,
	OverlaySchema.READINGS_SKIES_LAYER,
	OverlaySchema.READINGS_PLACES_LAYER,
	OverlaySchema.READINGS_LIGHT_LAYER,
	OverlaySchema.READINGS_MIST_LAYER,
	OverlaySchema.READINGS_GROUND_LAYER,
	OverlaySchema.READINGS_PLACE_LAYER, "res://data/overlays/place_culture.json",
	OverlaySchema.READINGS_MATERIALS_LAYER, OverlaySchema.READINGS_CEILINGS_LAYER, OverlaySchema.PLACES_ENVELOPES_LAYER,
	OverlaySchema.READINGS_CLIMBS_LAYER, READINGS, OverlaySchema.HOUSE_CENSUS_LAYER, SPACES,
	OverlaySchema.READINGS_PLACES_OVER_LAYER]

## The generated list of the shipped layers, docs/current/overlay-layers.md (tools/overlay_layers.gd writes it,
## tests/overlay_layers_smoke.gd fails while it is out of date; AGT.4): DEFAULTS in order, so no doc names the layers by hand.
const LAYERS_PAGE: String = "res://docs/current/overlay-layers.md"
static func layers_page() -> String:
	var lines: PackedStringArray = ["---", "status: current", "checked: 2026-10-30", "---",
		"# Overlay layers", "",
		"Generated by `tools/overlay_layers.gd` from `MapOverlay.DEFAULTS`; do not edit by hand. "
		+ "`tests/overlay_layers_smoke.gd` fails where this page and the list differ.",
		"The shipped layers, lowest first: a later layer overrides an earlier one field by field, and the user's overlay "
		+ "file is read over all of them. Every layer is read at schema %d (`OverlaySchema.SCHEMA`); " % OverlaySchema.SCHEMA
		+ "the hand layer `%s` is the only one a hand writes." % SPACES.trim_prefix("res://"), "",
		"| # | File |", "| --- | --- |"]
	for i: int in DEFAULTS.size():
		lines.append("| %d | `%s` |" % [i + 1, DEFAULTS[i].trim_prefix("res://")])
	lines.append("")
	return "\n".join(lines)

## The table a layer of schema 3 or older is read through (FEAT.83's rekey, SpaceSchema.translate_ids()): null for the
## shipped one (SpaceSchema.table()); {} to read the layers as they were written (the rekey, FEAT.83 step 3).
var space_ids: Variant = null
## Every loaded layer merged, the edited file last: what the renderer reads, and what edits
## are made to.
var data: Dictionary = OverlaySchema.empty()
## The layers under the edited file, merged: for the explorer, the regions and readings that
## ship with the project. A save writes what `data` says that this does not.
var base: Dictionary = OverlaySchema.empty()
var error: String = ""
var warnings: Array[String] = []
## Files merged into `data`, oldest first. Shown by the debug inspector. A found layer read with them is listed too.
var sources: Array[String] = []
## The found layer (FoundLayer; docs/current/map-knowledge.md, "The found layer"), as read and bound by OverlayIO.load_files(): what the rules
## and the layout found, kept apart from `data` and `base` and never merged into them, so that what a rule said and
## what a hand said stay told apart (the give-way, "auto", a save that writes only the hand's difference). Empty when
## no found layer was read. A load takes the spaces from it where it holds (SpaceRulesLoad.for_load()).
var found: Dictionary = {}
## The placement answers of the bake folder's found_land.json (FoundLayer.read_land()), bound to this map: the land-dependent
## half of the found layer, shipped in the world pack. {} where the bake folder holds none for this map.
var found_land: Dictionary = {}
## Which layers named each entry (FEAT.26, OverlayProvenance): group -> key -> PackedInt32Array of indices into
## `sources`, noted while the layers are merged (note_layer()) or on first use. Indices only; values are read back
## from those files when asked (field_sources()).
var provenance_index: Dictionary = {}
## The path noted at each index of `sources` ("" for a found layer), to tell a stale index from a current one.
var provenance_paths: Array[String] = []
## What resolve() last worked out, so that a room is merged once rather than the twenty to forty
## times its build and its neighbours' builds ask about it. A room with no entry of its own is
## kept under its terrain, region and look together, which most rooms share; a room with an
## entry is kept under its id. Each result remembers the patches it was merged from and is used
## again only while the overlay still holds those same patches, so an entry replaced by any
## route -- an edit, an undo, a bake, a file loaded, a test writing `data` itself -- is merged
## afresh. Emptied as well wherever this file changes the overlay, so nothing outlives it.
var _resolved: Dictionary[String, Array] = {}
## How many times forget_resolved() ran: what a memo of the overlay's answers (RoomDataCache) is stamped with.
var forgotten: int = 0
var _resolved_catalogue: MapCatalogue
## What resolve()'s key reads of the map, by room (map_facts()), and the catalogue and layout it was read of.
## The thread whose reads and writes of the two memos below are allowed (ARCH.27 S2): the one that made this overlay, until a
## job claim()s it; 0 for a copy nobody owns yet (snapshot(), OverlayCopies.reading_copy()), which then keeps no memo. A job claims its copy
## first (LayoutPipeline.load(), relayout()); LayoutPipeline.commit() claims it back for the main thread.
var _memo_owner: int = Threads.id()
## Call sites already warned of asking the live overlay from another thread (once each), under _warned_lock.
var _warned_sites: Dictionary = {}
var _warned_lock := Mutex.new()
var _map_facts: Dictionary[String, Array] = {}
var _map_facts_stamp := PackedInt64Array()
## The map the files were read against (load_files()): what a room without a MUME id is keyed by its
## fingerprint in when the overlay is written again (portable()). Null for an overlay made in memory,
## which is written with the keys it holds.
var bound_to: MapCatalogue
## What scatters the region's accents in a room (collect_items(), last of its items): a Callable taking the overlay,
## the catalogue, the room's id and its resolved patch, and giving the accents as items -- RoomSeeding.seeded_items,
## installed by whoever builds the overlay (src/app's documents, LayoutPipeline.Options.seeding, the editor, the tools,
## the tests that read accents). Not named here because the draw is sized by NatureKit, a kit of meshes above the
## model: naming it tied the model's files into the views' dependency cycle (docs/current/architecture.md, "Layers").
## Empty, no accents are seeded, and the first room that has some to seed says so once (_warned_unseeded). Copied by
## snapshot(); a Callable to a static function, so any thread may call it.
var seeding: Callable
## Whether this overlay has said once that it holds accents and no `seeding` to scatter them.
var _warned_unseeded: bool = false
## What the overlay a copy of this one was taken from said, group by group (snapshot(), OverlayCopies.said_snapshot()):
## the same group objects, so a write to that overlay -- an entry or a whole group replaced under it
## (an entry is replaced, never written into, as resolve()'s memo reads it) -- leaves this copy looking
## at what it said. OverlayCopies.said_same() tells the two apart by identity first.
var said: Dictionary = {}
## The overlay a copy of this one was taken from, by instance id; -1 for an overlay that is nobody's
## copy. A copy of one overlay, while it holds, and a live overlay known to be that one (Storeys
## .rebind_prepared()).
var snapshot_of: int = -1
## The feature catalogue (FeatureLayer, data/world/features.json.gz), read on first ask (features()) and shared with snapshots:
## nothing writes it once read.
var _features: FeatureLayer

## The feature catalogue the dressing drawer reads (FeatureDressing): read once, on first ask.
func features() -> FeatureLayer:
	if _features == null:
		_features = FeatureLayer.read()
	return _features

## The local spaces every layer says, merged: what MapLayout.apply_spaces() lays out.
func spaces() -> Dictionary:
	return data.get("spaces", {})

## Merges `addition` onto `target`, one field at a time, so that a later file can change a
## single property without restating the entry it belongs to.
static func layer(target: Dictionary, addition: Dictionary) -> void:
	for group: String in OverlaySchema.GROUPS:
		for key: String in addition.get(group, {}):
			var existing: Dictionary = target[group].get(key, {}).duplicate(true)
			# A room has one place (SpaceSchema.lay_room_over()).
			var patch: Dictionary = SpaceSchema.lay_room_over(existing, addition[group][key]) if group == "rooms" else addition[group][key]
			merge_patch(existing, patch)
			target[group][key] = existing

## Lays one patch over another. The keyed fields -- boundaries per side, placements per thing
## placed -- are merged key by key rather than replaced, so that moving one thing in a room
## does not restate where everything else in it stands.
static func merge_patch(target: Dictionary, patch: Dictionary) -> void:
	var keyed: Dictionary = {}
	for field: String in OverlaySchema.KEYED_FIELDS:
		var merged: Dictionary = (target.get(field, {}) as Dictionary).duplicate(true)
		if field == "portals":
			# A space's Portals by way, each field by field: a layer that sizes the front Portal keeps where the one under it
			# stood it.
			for key: Variant in (patch.get(field, {}) as Dictionary):
				var said: Variant = patch[field][key]
				if said is Dictionary and merged.get(key) is Dictionary:
					(merged[key] as Dictionary).merge((said as Dictionary).duplicate(true), true)
				else:
					merged[key] = said.duplicate(true) if said is Dictionary else said
			keyed[field] = merged
			continue
		merged.merge((patch.get(field, {}) as Dictionary).duplicate(true), true)
		keyed[field] = merged
	target.merge(patch.duplicate(true), true)
	for field: String in OverlaySchema.KEYED_FIELDS:
		if not (keyed[field] as Dictionary).is_empty():
			target[field] = keyed[field]

## Every room's `position` the layers say, merged, by map id: what MapLayout.apply_spaces() applies.
## A room's `size` comes with it, under "size", and alone for a room a hand sized but did not move; its
## `scale` likewise, under "scale".
func room_positions() -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary:
			continue
		if (entry as Dictionary).get("position") is Dictionary:
			result[str(id)] = (entry["position"] as Dictionary).duplicate(true)
		# Its place in the space holding it (OverlaySchema `local`): what MapLayout.hand_local() reads.
		if (entry as Dictionary).get("local") is Dictionary:
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["local"] = (entry["local"] as Dictionary).duplicate(true)
		if (entry as Dictionary).get("size") is Dictionary:
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["size"] = (entry["size"] as Dictionary).duplicate(true)
		if OverlaySchema.finite_number((entry as Dictionary).get("scale")):
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["scale"] = float(entry["scale"])
		# A built floor of its own (OverlaySchema `built_floor`): what GroundHeight.built_floor() reads, through the layout.
		var built: Variant = (entry as Dictionary).get("built_floor")
		if built is Dictionary or (built is bool and bool(built)):
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["built_floor"] = true
		# Where a hand stood the way across a side in the room (`place` "exit:<side>" with `at`, units round its middle): the
		# Portal's `hand_front` there (SpaceEntries.list_portals(), RoomPositions.hand_exit_at()), FIX.555.
		var places: Variant = (entry as Dictionary).get("place")
		if places is Dictionary:
			for side: String in MapPresentation.SIDES:
				var placed: Variant = (places as Dictionary).get("exit:" + side)
				if placed is Dictionary and (placed as Dictionary).get("at") is Array and ((placed as Dictionary)["at"] as Array).size() == 2:
					if not result.has(str(id)):
						result[str(id)] = {}
					if not (result[str(id)] as Dictionary).has("exits_at"):
						result[str(id)]["exits_at"] = {}
					result[str(id)]["exits_at"][side] = Vector2(float(placed["at"][0]), float(placed["at"][1]))
	return result

## Why a hand's position or size no longer does what it was made to (dead_positions()), in the order
## the notice counts them.
const DEAD_REASONS: Array[String] = ["frame_rejected", "frame_undefined", "room_not_in_frame", "moved_by_map"]

## The hand's positions and sizes that no longer do what they were made to (docs/current/editor-and-map-edits.md, "Hand positions
## the map moved"), once `layout` has applied this overlay's spaces and positions. Each is a
## MapLayout.places.stale entry, {"room", "frame", "reason", "was", "now", "in", "entry", "text"},
## with "field" added:
##
##   room    the room's map id
##   field   "position", "local" or "size": which line of the room's entry
##   frame   the space the line was made in; "" for the world
##   reason  frame_rejected     that space is turned down, by a layer or by the rules' list of refusals
##           frame_undefined    no layer names that space and the rules do not find it, or it could not
##                              be laid out
##           room_not_in_frame  that space, or the world, is laid out, but the room is in another now
##           moved_by_map       its frame holds the room, but MMapper's map or the local layout no longer
##                              puts it where the hand found it
##   was, now  where the hand found it (null where the line does not say) and where the layout puts it
##           now, in cells of the frame the room is in: what "move it with the map" needs
##   in      the frame the room is in now
##
## A line made in a rules' space that a hand's own now stands in for is applied in the hand's space and is
## not listed (MapLayout.repointed_positions); nor is a line for a room this map lacks, which is kept for a
## map that has it. Sorted by field, then room.
func dead_positions(layout: MapLayout) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var turned_down: Dictionary[String, bool] = {}
	var section: Dictionary = spaces()
	for id: Variant in section:
		if SpaceIds.is_rejected(section[id]):
			turned_down[str(id)] = true
	for stale: Dictionary in layout.places.stale:
		var line: Dictionary = stale.duplicate()
		line["field"] = str(stale.get("field", "position"))
		if str(line.get("reason", "")) == "frame_undefined" and turned_down.has(str(line.get("frame", ""))):
			line["reason"] = "frame_rejected"
			line["text"] = RoomPositions.stale_text(line)
		result.append(line)
	# A size given in another frame is not reported by the layout, which draws the room at its own size.
	var rooms: Dictionary = data.get("rooms", {})
	for key: Variant in rooms:
		var id: String = str(key)
		var size: Variant = (rooms[key] as Dictionary).get("size") if rooms[key] is Dictionary else null
		if not size is Dictionary or SpaceNesting.resolve_key(layout, id) != id:
			continue
		var frame: String = SpaceSchema.size_frame(rooms[key])
		if layout.superseded.has(StringName(frame)):
			frame = str(layout.superseded[StringName(frame)])
		# A size is made in the space that holds the room: a miniature's own frame (MapLayout.space_of(), R3).
		var now_in: String = str(layout.space_of(id))
		if frame == now_in: continue
		var reason: String = "room_not_in_frame"
		if not frame.is_empty() and (turned_down.has(frame) or StringName(frame) in layout.rejected):
			reason = "frame_rejected"
		elif not frame.is_empty() and layout.space(StringName(frame)).is_empty():
			reason = "frame_undefined"
		if RoomPositions.seed_answered(rooms[key], "size", reason): continue  # the seed's, in a frame turned down
		var line: Dictionary = {"room": id, "field": "size", "frame": frame, "reason": reason, "was": null,
			"now": RectIndex.authored_cell(layout, id), "in": now_in, "entry": (size as Dictionary).duplicate(true)}
		line["text"] = RoomPositions.stale_text(line)
		result.append(line)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["field"]) < str(b["field"]) or (a["field"] == b["field"] and str(a["room"]).naturalnocasecmp_to(str(b["room"])) < 0))
	return result

## The region a room belongs to, from its own override or its area, or "" when unassigned.
func region_of(catalogue: MapCatalogue, id: String) -> String:
	if not BuildClock.on:
		return _region_of_body(catalogue, id)
	var clock_at: int = BuildClock.enter()
	var result: String = _region_of_body(catalogue, id)
	BuildClock.leave(&"overlay.region_of", clock_at)
	return result

func _region_of_body(catalogue: MapCatalogue, id: String) -> String:
	var room: Dictionary = data["rooms"].get(id, {})
	if room.has("region"):
		return str(room["region"])
	var area: String = catalogue.field(id, "area", "")
	return str(data["areas"].get(area, {}).get("region", ""))

## What the layers state of a room for one field, raw (no derived props, no PlaceFloor): its own entry, then its
## region's (its own `region`, else its area's), then its terrain's, the order resolve() merges them in. The one
## cascade of the sky rule's readers (SkyRule.OnLayout, SpaceRules over MMapper's grid), ARCH.7; "" where none states it.
## The terrain is the map's own, not the land a natural place is drawn as (PlaceFloor.terrain_of(), which resolve() keys
## by for the look): the sky is a fact of the map's room, and PlaceFloor's land table is itself worked out from the skies.
func stated(catalogue: MapCatalogue, id: String, field: String) -> String:
	return stated_in(data, id, catalogue.field(id, "area", ""), catalogue.field(id, "terrain", "FIELD"), field)

## stated() over `sections` (an overlay's data, or a snapshot of its rooms, areas, regions and terrain) for a room of
## `area` and `terrain`, where no catalogue is at hand (SpaceRules reads MMapper's map as arrays).
static func stated_in(sections: Dictionary, id: String, area: String, terrain: String, field: String) -> String:
	var own: Variant = (sections.get("rooms", {}) as Dictionary).get(id)
	if own is Dictionary and (own as Dictionary).has(field):
		return str(own[field])
	var region: String = str((own as Dictionary)["region"]) if own is Dictionary and (own as Dictionary).has("region") \
		else str(((sections.get("areas", {}) as Dictionary).get(area, {}) as Dictionary).get("region", ""))
	var patch: Variant = (sections.get("regions", {}) as Dictionary).get(region)
	if patch is Dictionary and (patch as Dictionary).has(field):
		return str(patch[field])
	patch = (sections.get("terrain", {}) as Dictionary).get(terrain)
	if patch is Dictionary and (patch as Dictionary).has(field):
		return str(patch[field])
	return ""

## How the rock of the region a room lies in looks and its mountains are formed (FEAT.91 package 14; OverlaySchema.valid_land(), bake/regions.py
## land_of_area()): land_of_area() of its area, and the room's own over it key by key (MAPEDIT.126: Caradhras' red rock, not the whole pass).
func land_of(catalogue: MapCatalogue, id: String) -> Dictionary:
	var land: Dictionary = land_of_area(catalogue.field(id, "area", ""), region_of(catalogue, id))
	var room: Variant = data["rooms"].get(id)
	if room is Dictionary and (room as Dictionary).get("land") is Dictionary: land.merge((room as Dictionary)["land"], true)
	return land

## An area's land by name (`region`: its own region where null): its region's with the area's own over it (RegionRock's named ranges).
func land_of_area(area: String, region: Variant = null) -> Dictionary:
	var own: Variant = data["areas"].get(area)
	var found: Variant = data["regions"].get(region if region != null else ((own as Dictionary).get("region", "") if own is Dictionary else ""))
	var land: Dictionary = ((found as Dictionary).get("land", {}) as Dictionary).duplicate() if found is Dictionary else {}
	if own is Dictionary and (own as Dictionary).get("land") is Dictionary: land.merge((own as Dictionary)["land"], true)
	return land

## Who built the place a room lies in, or "": its area's `culture` where the area says one (`areas` in
## data/overlays/regions.json: the Grey Havens' town, not the whole country of its region), else its region's.
func place_culture(catalogue: MapCatalogue, id: String) -> String:
	var own: String = area_culture(catalogue.field(id, "area", ""))
	if not own.is_empty():
		return own
	var found: Variant = data["regions"].get(region_of(catalogue, id))
	return str((found as Dictionary).get("culture", "")) if found is Dictionary else ""

## The `culture` an area's own entry states, or "".
func area_culture(area: String) -> String:
	var found: Variant = data["areas"].get(area)
	return str((found as Dictionary).get("culture", "")) if found is Dictionary else ""

## What closes the outer edge of the town a room's area is (`town_edge` of its area's entry, OverlaySchema), or "" where
## the area states none and the edge is the town's own wall.
func town_edge(catalogue: MapCatalogue, id: String) -> String:
	var found: Variant = data["areas"].get(catalogue.field(id, "area", ""))
	return str((found as Dictionary).get("town_edge", "")) if found is Dictionary else ""

## Flattened presentation values for one room, highest-priority source last.
##
## Kept returning a plain dictionary because it is the renderer's long-standing entry
## point. RoomResolver wraps this when provenance is wanted.
##
## Each caller gets its own copy, which it may change without touching what is remembered.
## Answered by this file's own memo (_resolve_body), which knows the patches each answer was
## merged from; RoomDataCache deliberately keeps no second one beside it (FIX.126), since a
## stamp could not see a room's entry replaced by a route that does not call forget_resolved().
func resolve(catalogue: MapCatalogue, id: String) -> Dictionary:
	if not BuildClock.on:
		return _resolve_body(catalogue, id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _resolve_body(catalogue, id)
	BuildClock.leave(&"overlay.resolve", clock_at)
	return result

func _resolve_body(catalogue: MapCatalogue, id: String) -> Dictionary:
	# The memo is its owner thread's alone (_memo_owner; a thread that is not the owner merges afresh each time): two threads
	# filling one Dictionary corrupt the heap (as map_facts() did, 3b5905107).
	var own: bool = _owns_memo("resolve")
	if own and not is_same(catalogue, _resolved_catalogue):
		_resolved.clear()
		_resolved_catalogue = catalogue
	# What the key reads of the map itself, kept by room (map_facts()): the overlay's own layers are read afresh below.
	var facts: Array = map_facts(catalogue, id)
	# A natural place (PlaceFloor) resolves as its land's terrain: its ground colour and looks are the rooms' round it.
	var terrain: String = facts[0]
	var area: String = facts[1]
	var room_patch: Variant = data["rooms"].get(id)
	var region: String = str(room_patch["region"]) if room_patch is Dictionary and (room_patch as Dictionary).has("region") \
		else str(data["areas"].get(area, {}).get("region", ""))
	var terrain_patch: Variant = data["terrain"].get(terrain)
	var region_patch: Variant = data["regions"].get(region)
	# An area's own culture lies between its region's and the room's (place_culture()); part of what is remembered by.
	var of_area: String = area_culture(area)
	# What its street is laid in (MaterialRule.street_floor()): its area's `streets`, or its own; part of the key too.
	var area_patch: Variant = data["areas"].get(area)
	var street: String = MaterialRule.street_floor(terrain, area_patch, room_patch)
	# A rural place (WallKitRule.rural_kit()) wears other walls than the rooms of its terrain and region: part of the key.
	var rural: String = "|rural" if bool(facts[2]) else ""
	# One dressing per complex (ComplexRule, FIX.537): a walled room of a complex is answered by its own name and words, so by itself.
	var complex: String = ComplexRule.culture_of(area_patch) if terrain in ComplexRule.WALLED and catalogue.rooms.has(id) else ""
	var key: String = id + "|" + of_area + "|" + street if room_patch != null or not complex.is_empty() \
		else "%s|%s|%s|%s%s" % [terrain, region, of_area, street, rural]
	var kept: Array = _resolved.get(key, []) if own else []
	if not kept.is_empty() and is_same(kept[0], terrain_patch) and is_same(kept[1], region_patch) \
			and is_same(kept[2], room_patch):
		return (kept[3] as Dictionary).duplicate(true)
	var result: Dictionary = {}
	for patch: Dictionary in [
		terrain_patch if terrain_patch != null else {},
		region_patch if region_patch != null else {},
		room_patch if room_patch != null else {},
	]:
		merge_patch(result, patch)
	# A room's masonry has one owner (MasonryRule.of(), FIX.803): the layers' masonry, the readings', the uncut words, the complex's
	# verdict and the cut rock, in that order, asked once here; nothing else writes `masonry`, `hewn` or the cut kit.
	var merged_masonry: String = str(result.get("masonry", ""))
	var before_lay: Variant = result.get("materials")
	var description: String = catalogue.field(id, "description", "") if catalogue.rooms.has(id) else ""
	var stated: String = str((room_patch as Dictionary).get("masonry", "")) if room_patch is Dictionary else ""
	# A complex's room wears the complex's dressing or the natural rock, over what its own reading alone would give (ComplexRule).
	var natural_room: bool = false
	var found: Dictionary = {}
	if not complex.is_empty():
		found = ComplexRule.verdict(complex, terrain, str(catalogue.rooms[id].get("name", "")), description, result.get("materials"),
			stated, str((room_patch as Dictionary).get("culture", "")) if room_patch is Dictionary else "")
		ComplexRule.lay(result, complex, found)
		natural_room = str(found["wears"]) == ComplexRule.NATURAL
	# Its place states its walls: a complex, or a region's masonry (Moria's worked dwarven halls; MasonryRule.in_rock()).
	var region_states: bool = region_patch is Dictionary and (region_patch as Dictionary).has("masonry")
	var masonry: Dictionary = MasonryRule.of(merged_masonry, stated,
		(room_patch as Dictionary).get("materials") if room_patch is Dictionary else null, before_lay, result.get("materials"), description,
		CaveRule.applies_to(terrain) or region_states, found, complex, of_area, str(result.get("culture", "")),
		MasonryRule.in_rock(terrain, not complex.is_empty() or region_states,
			str(catalogue.rooms[id].get("name", "")) if catalogue.rooms.has(id) else ""))
	if str(masonry["masonry"]).is_empty():
		result.erase("masonry")
	else:
		result["masonry"] = masonry["masonry"]
	if bool(masonry["hewn"]):
		# Cut rock either way: its roof is the cut one and nothing stands on its floor, whichever pieces its walls are.
		result["hewn"] = true
	var cut_kit: String = str(masonry["cut_kit"])
	# A street of earth or sand lays its ground in that colour and its roads as a dirt road's, where the room itself
	# states neither; under a roof (a shop the map calls CITY) the floor is the building's, not the street's.
	if not street.is_empty() and not WallKitRule.roofed(terrain, result):
		var own_said: Dictionary = {}
		if room_patch is Dictionary and (room_patch as Dictionary).has("ground_color"):
			own_said["ground_color_own"] = true
		if room_patch is Dictionary and (room_patch as Dictionary).has("road_style"):
			own_said["road_style_own"] = true
		result.merge(MaterialRule.street_patch(street, own_said), true)
	# The wall kit: the look of its built walls, apart from their structure (WallKitRule, TODO FEAT.3). By who built the
	# room -- its own readings over its area's or its region's `culture` --, its state, its masonry as resolved and whether it is roofed.
	if not of_area.is_empty() and not natural_room and not (room_patch is Dictionary and (room_patch as Dictionary).has("culture")):
		result["culture"] = of_area
	var said: Variant = result.get("materials")
	var kit: String = WallKitRule.kit_for(WallKitRule.culture_of(said, str(result.get("culture", ""))),
		str((said as Dictionary).get("state", "")) if said is Dictionary else "",
		str(result.get("masonry", CaveRule.default_family(terrain))), WallKitRule.roofed(terrain, result),
		MaterialRule.wall_look(said), str((said as Dictionary).get("walls", "")) if said is Dictionary else "")
	if not cut_kit.is_empty():
		kit = cut_kit
	# The place kind over the region's culture: a farm or an orchard wears the walls of Men, not the elves' carved ones.
	kit = WallKitRule.rural_kit(kit, str(catalogue.rooms[id].get("name", "")) if catalogue.rooms.has(id) else "", terrain)
	# Anyone else's cut rock: the flat tool-marked wall, in the place's rock colour (WallKitRule.hewn_kit()).
	if kit.is_empty() and bool(result.get("hewn", false)):
		kit = WallKitRule.hewn_kit(WallKitRule.culture_of(said, str(result.get("culture", ""))))
	if not kit.is_empty():
		result["wall_kit"] = kit
	if own:
		_resolved[key] = [terrain_patch, region_patch, room_patch, result.duplicate(true)]
	return result

## What resolve()'s key reads of the map, by room: its terrain as PlaceFloor takes it, its area and whether its name makes it
## a rural place (WallKitRule.rural()). The map's alone, never the overlay's (FIX.126: whatever the overlay says is read
## at each call); kept for one catalogue and one layout as it stands, and forgotten with forget_resolved() too (P.19,
## 2026-10-23: resolve() is asked ~120k times a walk, and its key's catalogue reads were most of its cost).
##
## The memo is its owner thread's (claim()): two threads filling one Dictionary corrupted the heap (seat_vertical_smoke,
## "double free or corruption", on main after 8f7360558). A thread that is not the owner works the facts out each time.
func map_facts(catalogue: MapCatalogue, id: String) -> Array:
	if not _owns_memo("map_facts"):
		return read_map_facts(catalogue, id)
	var layout: MapLayout = catalogue.layout
	var stamp := PackedInt64Array([catalogue.get_instance_id(), layout.get_instance_id() if layout != null else 0,
		layout.version if layout != null else 0, layout.places.version if layout != null else 0])
	if stamp != _map_facts_stamp:
		_map_facts.clear()
		_map_facts_stamp = stamp
	var found: Array = _map_facts.get(id, [])
	if found.is_empty():
		found = read_map_facts(catalogue, id)
		_map_facts[id] = found
	return found

static func read_map_facts(catalogue: MapCatalogue, id: String) -> Array:
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	return [terrain, catalogue.field(id, "area", ""),
		WallKitRule.rural(str(catalogue.rooms[id].get("name", "")) if catalogue.rooms.has(id) else "", terrain)]

## Makes the calling thread the owner of this overlay's memos: a job on its copy, or the main thread taking it back.
func claim() -> void:
	_memo_owner = Threads.id()

## Leaves the memos to nobody: a copy handed to a job, which claim()s it first.
func disown() -> void:
	_memo_owner = 0

## How many answers resolve() keeps (the tests').
func memo_size() -> int:
	return _resolved.size()

## Whether the calling thread may read and write the memos. A thread that is not the owner of the live overlay (the main
## thread's) is a caller that resolves it from a worker: warned of once per call site, and answered afresh.
func _owns_memo(what: String) -> bool:
	var me: int = Threads.id()
	if me == _memo_owner:
		return true
	if Threads.is_main_id(_memo_owner):
		var stack: Array = get_stack()
		var site: String = what
		for frame: Variant in stack:
			var at: Dictionary = frame
			if str(at.get("function", "")) not in ["_owns_memo", "_resolve_body", "map_facts", "resolve"]:
				site = "%s:%s %s" % [at.get("source", "?"), at.get("line", 0), at.get("function", "?")]
				break
		_warned_lock.lock()
		var fresh: bool = not _warned_sites.has(site)
		_warned_sites[site] = true
		_warned_lock.unlock()
		if fresh:
			push_warning("MapOverlay.%s asked of the live overlay from a worker thread, at %s (ARCH.27: resolve a snapshot())" % [what, site])
	return false

## Forgets every room resolve() has worked out. Called wherever this file changes the overlay;
## anything else that changes it is caught by the patches each result remembers.
func forget_resolved() -> void:
	_resolved.clear()
	_map_facts.clear()
	forgotten += 1

## Whether the doorway named `name` (an archway, a portcullis: RoomProps.DOORWAY_KINDS, "kind[:look]@side") of room `id` is the
## door of a place whose own model stands at that side's way in (a Portal of look "model": the place's tower, keep
## or gate, LocalSpaceRoot.configure_portal()): that model's door is the doorway, and the prop stood loose before it.
## The user, 2026-10-23, of End of the Worn Trail (87), "An ornate archway to the east leads inside" the Dwarven Guard
## Tower: "that silly archway standing there in the middle". Asked when the room's props are taken up, since the layout
## may not have placed the place before.
func place_draws_doorway(catalogue: MapCatalogue, id: String, name: String) -> bool:
	var side: String = RoomProps.side_of(name)
	if side.is_empty() or not RoomProps.kind_of(name) in RoomProps.DOORWAY_KINDS or catalogue.layout == null:
		return false
	for portal: Dictionary in catalogue.layout.portals_from(id):
		# Not an open-air place's way marker (PortalIcon.build_trail()), which has no door: a garden's archway stays.
		if str(portal.get("dir", "")) == side and str(portal.get("look", "")) == "model" and str(portal.get("icon", "")) != "path":
			return true
	return false

## The props the props layer holds for the room (`baked_props` of `patch`, a resolve() of it), as items numbered "baked:<name>#n"
## in the layer's order; those a place's own model draws (place_draws_doorway()) carry `by_place`. A room the layer does not
## hold has none (FEAT.126 Q3): nothing here reads the room's words.
func baked_items(catalogue: MapCatalogue, id: String, patch: Dictionary) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var counted: Dictionary[String, int] = {}
	for value: Variant in patch.get("baked_props", []):
		var item: Dictionary = (value as Dictionary).duplicate(true)
		item["id"] = numbered("baked", str(item["prop"]), counted)
		item["authored"] = false
		if place_draws_doorway(catalogue, id, str(item["prop"])):
			item["by_place"] = true
		items.append(item)
	return items

## The one answer to "what doorway does room `id` stand on side `side` ("north" ...)": its item (an archway or a portcullis named
## "kind[:look]@side" among what the room shows, after a hand's changes) with `dropped` false, or, where a place's own model
## draws it (place_draws_doorway()), the item with `dropped` true; {} where there is none. EdgeWays and BarrierOpening both ask this;
## nothing else reads a room's doorways (FEAT.126, 3.4).
func opening_on(catalogue: MapCatalogue, id: String, side: String) -> Dictionary:
	for item: Dictionary in _shown_items(catalogue, id, false, true):
		var name: String = str(item["prop"])
		if RoomProps.kind_of(name) in RoomProps.DOORWAY_KINDS and RoomProps.side_of(name) == side:
			var found: Dictionary = item.duplicate()
			found["dropped"] = bool(item.get("by_place", false))
			return found
	return {}

## The fields of a room's entry that a bake owns and may write again. Anything else in the
## entry -- a boundary, an environment, the curated flag -- was put there by hand and stays.
const BAKED_FIELDS: Array[String] = ["props", "note", "variant", "server_id"]
## How a baked note begins, so that a reader can tell the tool's words from a curator's.
const NOTE_PREFIX: String = "props: "

## The entry that keeps a room's props as its own list ("Keep room props"): what the props layer holds for it, a forest's look
## where the layer gives one, and the server id a reimport is checked against. Empty when the layer holds nothing for it.
##
## Each prop is written with the origin and evidence the layer gave it. A kept list is curated by hand afterwards, and without
## that a prop the layer holds and one a curator added to the list would look the same.
func bake_entry(catalogue: MapCatalogue, id: String) -> Dictionary:
	var entry: Dictionary = {}
	var patch: Dictionary = resolve(catalogue, id)
	var props: Array = []
	for item: Dictionary in baked_items(catalogue, id, patch):
		var kept: Dictionary = {}
		for key: String in OverlaySchema.PLACED_KEYS:
			if item.has(key):
				kept[key] = item[key]
		props.append(kept)
	if not props.is_empty():
		entry["props"] = props
	if patch.has("variant"):
		entry["variant"] = patch["variant"]
	if entry.is_empty():
		return entry
	var server: String = str(catalogue.rooms[id]["server_id"])
	if not server.is_empty():
		entry["server_id"] = server
	return entry

## Writes the derived entries for `ids` into this overlay's rooms, field by field, and
## returns how many were written, cleared and kept.
##
## A room marked `curated` is kept unless `explicit` is set: a curator's word outlasts the
## rules, but someone naming one room again means it, and the flag comes off with the
## rewrite. A room whose text no longer earns anything loses the baked fields and nothing
## else; an entry left empty is removed.
func bake_rooms(catalogue: MapCatalogue, ids: Array[String], explicit: bool) -> Dictionary:
	var counts: Dictionary = {"written": 0, "cleared": 0, "kept": 0}
	forget_resolved()
	var rooms: Dictionary = data["rooms"]
	for id: String in ids:
		var existing: Dictionary = rooms.get(id, {})
		if not explicit and bool(existing.get("curated", false)):
			counts["kept"] += 1
			continue
		var entry: Dictionary = bake_entry(catalogue, id)
		var patch: Dictionary = existing.duplicate(true)
		var prints: Dictionary = {}
		for item: Dictionary in collect_items(catalogue, id, resolve(catalogue, id)):
			if item.has("print"):
				prints[item["id"]] = item["print"]
		carry_hand(existing, entry, patch, prints)
		var had_baked: bool = false
		for field: String in BAKED_FIELDS:
			if patch.erase(field):
				had_baked = true
		if explicit:
			patch.erase("curated")
		patch.merge(entry, true)
		if patch.is_empty():
			rooms.erase(id)
		else:
			rooms[id] = patch
		if not entry.is_empty():
			counts["written"] += 1
		elif had_baked:
			counts["cleared"] += 1
	return counts

## What a hand did to a room's props, carried into the list a bake writes for it. A placement
## goes beside its prop, whether it was written under `place` against the words' prop or beside
## the prop in the list being replaced, and a prop the hand took out stays out. Matched by name
## and by which of that name each prop is, which is how the words number them; `patch` loses the
## `place`, `remove` and `fingerprints` entries that the list now carries. A change whose
## fingerprint no longer matches what `prints` says the id names now was made to something else,
## and is left where it is to be reported rather than carried onto the wrong prop.
static func carry_hand(existing: Dictionary, entry: Dictionary, patch: Dictionary, prints: Dictionary = {}) -> void:
	if not entry.has("props"):
		return
	var placed: Dictionary = (patch.get("place", {}) as Dictionary).duplicate(true)
	var removed: Array = (patch.get("remove", []) as Array).duplicate()
	var recorded: Dictionary = (patch.get("fingerprints", {}) as Dictionary).duplicate(true)
	var old: Dictionary = {}
	var counted_old: Dictionary[String, int] = {}
	for value: Variant in existing.get("props", []):
		var item: Dictionary = entry_of(value)
		old[numbered("list", str(item["prop"]), counted_old)] = item
	var kept: Array = []
	var counted: Dictionary[String, int] = {}
	for value: Variant in entry["props"]:
		var baked: Dictionary = value
		var words_id: String = numbered("baked", str(baked["prop"]), counted)
		if recorded.has(words_id) and str(recorded[words_id]) != str(prints.get(words_id, "")):
			kept.append(baked)
			continue
		recorded.erase(words_id)
		if words_id in removed:
			removed.erase(words_id)
			continue
		var list_id: String = "list:" + words_id.trim_prefix("baked:")
		var by_hand: Dictionary = placed.get(words_id, old.get(list_id, {}))
		for key: String in OverlaySchema.PLACEMENT_KEYS:
			if by_hand.has(key):
				baked[key] = by_hand[key]
		placed.erase(words_id)
		kept.append(baked)
	entry["props"] = kept
	if patch.has("place"):
		patch["place"] = placed
		if placed.is_empty():
			patch.erase("place")
	if patch.has("remove"):
		patch["remove"] = removed
		if removed.is_empty():
			patch.erase("remove")
	if patch.has("fingerprints"):
		patch["fingerprints"] = recorded
		if recorded.is_empty():
			patch.erase("fingerprints")

## The props that stand in a room, by name: the room's own `props` if an author wrote them,
## else what its text says, then what readers and hands added, less anything taken out. Seeded
## accents are left out: they are pieces, not kinds, and nothing that asks for names wants them.
func room_props(catalogue: MapCatalogue, id: String) -> Array[String]:
	var names: Array[String] = []
	# Not drawn at all (room_items()' `seeded`): the loader's thread asks this (RoomFacts.stands_aloft(), from
	# MapLayout.prepare_vertical()), and the accents' draw reads MapTerrain's roads of the room being dressed, which
	# the main thread sets meanwhile.
	for item: Dictionary in room_items(catalogue, id, false):
		if item["origin"] != "seeded":
			names.append(str(item["prop"]))
	return names

## Everything that stands in a room as a prop, in the order MapProps builds it, each an item:
##
##   id        where it is defined and which of that name it is; see ITEM_KINDS
##   prop      its name, kind[:appearance][@side], or for a seeded accent the piece
##   origin    why it is there: one of ORIGINS, or LISTED where a room's list does not say
##   evidence  what earned it, where anything did
##   authored  whether the room's entry holds the prop itself, in `props` or `hand`, so that
##             where it stands is written beside it rather than under `place`
##   by_hand   whether a hand decided where it stands
##
## and `at`, `facing` and `scale` wherever they are known: from the entry itself, from `place`,
## or, for a seeded accent, from the draw that scattered it.
##
## Deliberately not part of resolve(): deriving props runs every rule over the room's text,
## which is affordable for the rooms that are built in detail and not for the whole level.
##
## An edit made to one thing that now names another -- `words:chest#0` after a change to the
## rules made a different chest the first one -- is not applied to it: see stale_edits().
##
## `seeded` false leaves the seeded accents out. They come last, so every other item is as it is with them: its
## ordinal, its place and its fingerprint.
func room_items(catalogue: MapCatalogue, id: String, seeded: bool = true) -> Array[Dictionary]:
	if not BuildClock.on:
		return _room_items_body(catalogue, id, seeded)
	var clock_at: int = BuildClock.enter()
	var result: Array[Dictionary] = _room_items_body(catalogue, id, seeded)
	BuildClock.leave(&"overlay.room_items", clock_at)
	return result

func _room_items_body(catalogue: MapCatalogue, id: String, seeded: bool = true) -> Array[Dictionary]:
	return _shown_items(catalogue, id, seeded, false)

## room_items()' work; `with_by_place` keeps the doorways a place's own model draws (opening_on() asks for them).
func _shown_items(catalogue: MapCatalogue, id: String, seeded: bool, with_by_place: bool) -> Array[Dictionary]:
	var patch: Dictionary = resolve(catalogue, id)
	var items: Array[Dictionary] = collect_items(catalogue, id, patch, seeded)
	var removed: Array = patch.get("remove", [])
	var suppressed: Array = patch.get("suppress", [])
	var places: Dictionary = patch.get("place", {})
	var prints: Dictionary = patch.get("fingerprints", {})
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		var name: String = item["prop"]
		var stale: bool = prints.has(item["id"]) and str(prints[item["id"]]) != str(item.get("print", ""))
		# A hand item always draws (ADR 0210): `remove` and `suppress` take the words' items out, never the hand's own.
		var hand: bool = item.get("origin") == "hand"
		if not hand and ((item["id"] in removed and not stale) or name in suppressed or RoomProps.kind_of(name) in suppressed):
			continue
		if bool(item.get("by_place", false)) and not with_by_place:
			continue
		if bool(item["authored"]):
			item["by_hand"] = item.has("at")
		else:
			var placed: Dictionary = {} if stale else places.get(item["id"], {})
			item.merge(placed, true)
			item["by_hand"] = placed.has("at")
		item["stale"] = stale
		result.append(item)
	return result

## Every prop the room's lists, words, readers and accents put in it, before anything a hand took
## out or moved: each with its id, name, origin and evidence, which of its name it is down the
## whole list, and -- for what the room's own entry does not hold -- a fingerprint of what the id
## names now.
func collect_items(catalogue: MapCatalogue, id: String, patch: Dictionary, seeded: bool = true) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if patch.has("props"):
		items = listed_items("list", patch["props"], LISTED)
	else:
		items = baked_items(catalogue, id, patch)
	# A reader's correction replaces whatever else in the room is of its own kind, and a span
	# any other span. What a reader writes about the room is the reading, unless it is a bake's.
	var note: String = str(patch.get("note", ""))
	# Two of a kind in the same `add` list both stand (several houses the words see along a side, wire what's read
	# package 5); only what came before the list gives way.
	var listed: Array[Dictionary] = []
	for added: Dictionary in listed_items("reading", patch.get("add", []), "reading"):
		var kind: String = RoomProps.kind_of(added["prop"])
		var kept: Array[Dictionary] = []
		for item: Dictionary in items:
			var other: String = RoomProps.kind_of(item["prop"])
			if (other == kind or (is_span(kind) and is_span(other))) and not listed.has(item):
				continue
			kept.append(item)
		items = kept
		if not added.has("evidence") and not note.is_empty() and not note.begins_with(NOTE_PREFIX):
			added["evidence"] = note
		items.append(added)
		listed.append(added)
	items.append_array(listed_items("hand", patch.get("hand", []), "hand"))
	if seeded:
		if seeding.is_valid():
			items.append_array(seeding.call(self, catalogue, id, patch))
		elif not _warned_unseeded and not (patch.get("accents", []) as Array).is_empty():
			# An overlay built without its seeding loses the accents without a word otherwise, and check_edits() would
			# call every hand's change to one stale.
			_warned_unseeded = true
			push_warning("MapOverlay: room %s has accents but this overlay was given no seeding (RoomSeeding.seeded_items); none are scattered" % id)
	# Which of its name each prop is, counted down the whole list before anything is taken out.
	# MapProps seeds where the rules put a prop from this, so that a prop keeps its place when
	# the list it came from is baked, and when another of its name is taken out of the room.
	var named: Dictionary[String, int] = {}
	for item: Dictionary in items:
		var ordinal: int = named.get(str(item["prop"]), 0)
		named[str(item["prop"])] = ordinal + 1
		item["place_key"] = "%s#%d" % [item["prop"], ordinal]
		if not bool(item["authored"]):
			item["print"] = fingerprint(item)
	return items

## What an id named when a hand changed it, as a short hash of the thing's name and the evidence
## that put it in the room, and for a seeded accent where it was scattered. Ids of the words'
## props are counted down the rules' output, so a change to the rules or to the room's text can
## make the same id name something else; the fingerprint is what tells.
static func fingerprint(item: Dictionary) -> String:
	var where: String = str(item.get("at", [])) if item.get("origin") == "seeded" else ""
	return ("%s|%s|%s" % [item["prop"], item.get("evidence", ""), where]).md5_text().left(8)

## The hand's changes in a room that no longer name what they were made to: each as {"id",
## "state"}, "missing" when nothing in the room has the id any more and "changed" when what has it
## is not what the change was made to. A change made before fingerprints were kept is taken on
## trust and never reported.
func stale_edits(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var patch: Dictionary = resolve(catalogue, id)
	var prints: Dictionary = patch.get("fingerprints", {})
	if prints.is_empty():
		return result
	var current: Dictionary = {}
	for item: Dictionary in collect_items(catalogue, id, patch):
		if item.has("print"):
			current[item["id"]] = item["print"]
	for item_id: String in prints:
		if not current.has(item_id):
			result.append({"id": item_id, "state": "missing"})
		elif str(current[item_id]) != str(prints[item_id]):
			result.append({"id": item_id, "state": "changed"})
	return result

## The same over every room the edited file changes, as counts and the rooms concerned. Reads the
## words of each such room, so it costs what building them would; the results are kept.
func check_edits(catalogue: MapCatalogue) -> Dictionary:
	var report: Dictionary = {"checked": 0, "missing": 0, "changed": 0, "rooms": []}
	for id: String in data["rooms"]:
		if not catalogue.rooms.has(id) or (data["rooms"][id] as Dictionary).get("fingerprints", {}).is_empty():
			continue
		report["checked"] += 1
		var stale: Array[Dictionary] = stale_edits(catalogue, id)
		if stale.is_empty():
			continue
		(report["rooms"] as Array).append(id)
		for edit: Dictionary in stale:
			report[edit["state"]] += 1
	return report

## The origin shown for a prop in a room's own list that does not say where it came from.
const LISTED: String = "listed"

## The entries of a `props`, `add` or `hand` value as items, numbered by name within the list.
static func listed_items(list: String, values: Array, default_origin: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var counted: Dictionary[String, int] = {}
	for value: Variant in values:
		var item: Dictionary = entry_of(value)
		item["id"] = numbered(list, str(item["prop"]), counted)
		if not item.has("origin"):
			item["origin"] = default_origin
		item["authored"] = list in ["list", "hand"]
		result.append(item)
	return result

## "kind:name#n", n counting the names already given in this list.
static func numbered(list: String, name: String, counted: Dictionary[String, int]) -> String:
	var ordinal: int = counted.get(name, 0)
	counted[name] = ordinal + 1
	return "%s:%s#%d" % [list, name, ordinal]

## Where the room's `place` says things stand, by id.
func room_places(catalogue: MapCatalogue, id: String) -> Dictionary:
	return resolve(catalogue, id).get("place", {})

static func is_span(kind: String) -> bool:
	return RoomProps.kinds().get(kind, {}).get("place", "") == "span"

## A `props`, `add` or `hand` value as an entry, whichever form the file wrote it in.
static func entry_of(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {"prop": str(value)}

## An item as a room's list holds it: its name, and where it stands and why it is there only
## where there is something to say. `implied_origin` is what the list itself already says --
## "hand" for the `hand` list -- and is not repeated on every entry. The id and the flags belong
## to the renderer, not to the file.
static func stored(item: Dictionary, implied_origin: String = "") -> Variant:
	var entry: Dictionary = {}
	for key: String in OverlaySchema.PLACED_KEYS:
		if item.has(key):
			entry[key] = item[key]
	var origin: String = str(entry.get("origin", ""))
	if origin == implied_origin or not origin in OverlaySchema.ORIGINS:
		entry.erase("origin")
	if is_equal_approx(float(entry.get("scale", 1.0)), 1.0):
		entry.erase("scale")
	return str(entry["prop"]) if entry.size() == 1 else entry

## The names in a `props` or `add` value, whichever form each entry takes.
static func names_in(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value: Variant in values:
		result.append(str(entry_of(value)["prop"]))
	return result

## The rooms a hand stands a building model over (a room's `house_model`, a res:// .glb that exists; MapRoof.named_house_model()), by map id:
## {id: the model's path}. Their floor is the land's (GroundHeight.built_floor(); FIX.668, the user, 2026-11-26: "the terrain is changed,
## there is a flat surface, but the surface is actually the same as it otherwise would be in this area"): the bake levels a pad under the
## model's drawn footprint (bake/house_pads.py) and the land draws it, no plate or turf apron of the house's own. LayoutPipeline hands it to
## the catalogue (MapCatalogue.house_floors) as it does the open skies.
## A building drawn in place (a room's `house_in_place`, FIX.797 step 3b) is here as IN_PLACE, no path: the one chooser that picks its
## model is the rooms layer's (DoorLook.building_model()), which this layer may not name; bake_facts.gd asks it for the file.
## house_models()' value for a building drawn in place: its model is chosen a layer above.
const IN_PLACE: String = "in_place"

func house_models(catalogue: MapCatalogue) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary:
			continue
		var path: Variant = (entry as Dictionary).get("house_model", "")
		if path is String and (path as String).begins_with("res://") and ResourceLoader.exists(path as String):
			result[str(id)] = path
		elif (entry as Dictionary).has("house_in_place") and catalogue != null and catalogue.rooms.has(str(id)):
			result[str(id)] = IN_PLACE   # its file is the one chooser's, a layer above (DoorLook.building_model(), read by bake_facts.gd)
	return result

## The rooms whose own entry, every layer merged, states the open sky (`sky` "open"), by map id: what PlaceFloor reads through
## MapCatalogue.open_skies (a built name under the open sky stands on the land, FIX.266; the bake takes PlaceFloor's answer
## through bake/steps/bake_facts.gd `natural`, BAKE.5).
func open_skies() -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and str((entry as Dictionary).get("sky", "")) == SkyRule.OPEN:
			result[str(id)] = true
	return result

## The rooms whose own entry, every layer merged, states their walls natural rock (`masonry` "natural": a part of a complex the user
## sees as the mountain's own rock, ComplexRule), by map id: what PlaceFloor reads through MapCatalogue.rock_floors. Their floor is the
## rock's, a cavern's, not a street's or a people's paving (FIX.537: Gabil Felak, the Blue Mountains' great cavern, natural walls over
## paved flags).
func rock_floors() -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and str((entry as Dictionary).get("masonry", "")) == ComplexRule.NATURAL:
			result[str(id)] = true
	return result

## The merged sections the renderer reads, live and not copied: callers read them and never write (ARCH.7; the
## `overlay_raw_read` lint forbids `.data["rooms"]` and the like outside the overlay files). A field "as stated" goes
## through stated(); one room's merged entry through room_entry().
func rooms() -> Dictionary:
	return data.get("rooms", {})

## Per-terrain patches (ground colour and the like), keyed by terrain name.
func terrains() -> Dictionary:
	return data.get("terrain", {})

## Per-region patches, keyed by region name.
func regions() -> Dictionary:
	return data.get("regions", {})

## Per-area patches, keyed by area name.
func areas() -> Dictionary:
	return data.get("areas", {})

## A room's entry as the renderer reads it, every layer merged. Empty when no layer says
## anything about the room.
func room_entry(id: String) -> Dictionary:
	return (data["rooms"].get(id, {}) as Dictionary).duplicate(true)

## Where each field of room_entry(id) came from and why (FEAT.26): field -> [{"layer", "value", "won", "why"}], in
## precedence order, exactly one `won` per field -- the value the game uses. "layer" is a layer's file name, or
## "unsaved edit" for what memory holds beyond the files. A keyed field (OverlaySchema.KEYED_FIELDS, merged key by
## key) is reported per key, as "boundaries.north". The merge rules are described in OverlayProvenance. Reads the
## layers that name the room again, so meant for one room on demand (a details window), not for a whole map.
func field_sources(id: String) -> Dictionary:
	return OverlayProvenance.entry_sources(self, "rooms", id)

## Notes which entries one layer names while the layers are merged: OverlayIO.load_files() calls it for each file it
## merges, `index` its place in `sources`, `candidate` the file as bound. Indices only (OverlayProvenance.note()).
func note_layer(path: String, index: int, candidate: Dictionary) -> void:
	OverlayProvenance.note(self, path, index, candidate)

## Replaces a room's entry. Given nothing, the room goes back to what the layers under the
## edited file say about it, which is all that resetting a room can mean: the edited file
## forgets it.
func set_room_entry(id: String, entry: Dictionary) -> void:
	forget_resolved()
	if not entry.is_empty():
		data["rooms"][id] = entry.duplicate(true)
		return
	var under: Dictionary = base["rooms"].get(id, {})
	if under.is_empty():
		data["rooms"].erase(id)
	else:
		data["rooms"][id] = under.duplicate(true)

## A local space's entry as the layout reads it, every layer merged: {} where no layer says anything
## about it (the rules may still find it).
func space_entry(id: String) -> Dictionary:
	return (data["spaces"].get(id, {}) as Dictionary).duplicate(true)

## Replaces a space's entry, as set_room_entry() does a room's: given nothing, the space goes back to
## what the layers under the edited file say about it.
func set_space_entry(id: String, entry: Dictionary) -> void:
	forget_resolved()
	if not entry.is_empty():
		data["spaces"][id] = entry.duplicate(true)
		return
	var under: Dictionary = base["spaces"].get(id, {})
	if under.is_empty():
		data["spaces"].erase(id)
	else:
		data["spaces"][id] = under.duplicate(true)

## What the layers under the edited file say about a space, merged.
func space_under(id: String) -> Dictionary:
	return (base["spaces"].get(id, {}) as Dictionary).duplicate(true)

## A copy of what this overlay says, for a worker thread to read while the editor goes on changing
## this one: the layers merged and the layers under the edited file, and where they came from. None of
## what is kept from reading it comes along.
func snapshot() -> MapOverlay:
	var copy := MapOverlay.new()
	var groups: Dictionary = {}
	var said: Dictionary = {}
	for group: Variant in data:
		var name: String = str(group)
		var value: Variant = data[group]
		# Every group copied whole, entry by entry: the rooms and the spaces are what an edit replaces
		# an entry of, and a terrain's, a region's or an area's patch is written into in place by the
		# tests and by OverlayKeys.repoint_frame(), so neither may be shared with the worker's read.
		groups[name] = (value as Dictionary).duplicate(true) if value is Dictionary else value
		# What the overlay said, for OverlayCopies.said_same(): another dictionary of the live entries, so that an
		# entry a write replaced is another object and every other entry is what it was.
		said[name] = (value as Dictionary).duplicate(false) if value is Dictionary else value
	copy.data = groups
	# The layers under the edited file are never written into -- only replaced whole, by the layers
	# being read again, which makes another overlay -- so they are shared, as the found layer is.
	copy.base = base
	copy.sources = sources.duplicate()
	# Shared, not copied: nothing writes the found layer once it is read (only the found tool writes its file).
	copy.found = found
	copy.found_land = found_land
	copy._features = _features
	copy.warnings = warnings.duplicate()
	copy.bound_to = bound_to
	copy.seeding = seeding
	copy.snapshot_of = get_instance_id()
	copy.said = said
	copy.disown()
	return copy

## Whether the edited file says anything of its own about a room.
func edits_room(id: String) -> bool:
	var changed: Dictionary = OverlayIO.difference(data["rooms"].get(id, {}), base["rooms"].get(id, {}))
	changed.erase("server_id")
	return not changed.is_empty()
