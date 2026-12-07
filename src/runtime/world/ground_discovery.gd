class_name GroundDiscovery
extends RefCounted


const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const MASK_TEXELS: int = GroundRaster.MASK_TEXELS

var terrain: WorldTerrainScript
var takeup: GroundTakeup
var ways: SecretWays

func _init(land: WorldTerrainScript) -> void:
	terrain = land
	takeup = land.takeup
	ways = land.ways

func add_discoveries(catalogue: MapCatalogue, _ground: bool = true) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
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
	takeup.base.show_paths(policy.enabled, policy.visited, policy.secrets)
	takeup._mask_revision = policy.map_revision
	takeup.mask_texels = takeup.base.texels
	takeup.mask_cells = takeup.mask_texels / (MASK_TEXELS * MASK_TEXELS)
	return true

func discovery_learned(catalogue: MapCatalogue, id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var touched: Array[String] = [id]
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			touched.append(other)
	for room: String in touched:
		if takeup.base.drawn_rooms.has(room):
			paint_ground_room(catalogue, room, layout.rect_of(room))

func reconcile(catalogue: MapCatalogue) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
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
	if ways._ground != null:
		again.append_array(ways._ground.sensitive.keys())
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

func add_ground_room(catalogue: MapCatalogue, id: String) -> void:
	var rect: Rect2 = catalogue.layout.rect_of(id)
	takeup.base.cut_room(id, rect)
	paint_ground_room(catalogue, id, rect)

func add_ground_space(catalogue: MapCatalogue, space: StringName) -> void:
	takeup._foot_rects = []
	var foot: Dictionary = foot_of(catalogue, space, takeup._space_claims[space], true)
	foot["roads"] = GroundTable.foot_roads(catalogue.layout, foot["cells"], base_roads())
	takeup.base.add_foot(foot)

func base_roads() -> Callable:
	return func(id: String) -> Color:
		var index: int = int(takeup._ground_ids.get(id, -1))
		if index < 0 or takeup._base_secret.has(id) or not takeup.base.drawn_rooms.has(id):
			return Color(0, 0, 0, 0)
		return takeup._base_roads[index]

func feet_beside(catalogue: MapCatalogue, id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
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

func index_spaces(catalogue: MapCatalogue) -> void:
	var found: Array = spaces_index(catalogue)
	takeup._space_claims = found[0]
	takeup._space_watch = found[1]

static func spaces_index(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var space_claims: Dictionary[StringName, Array] = {}
	var space_watch: Dictionary = {}
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	var on_land: Dictionary[StringName, bool] = {}
	for cell: Vector3i in claims:
		if cell.z != 0:
			continue
		var space := StringName(str(claims[cell]))
		if not on_land.has(space):
			on_land[space] = FootRead.stands_on_land(layout, space)
		if on_land[space]:
			continue
		if not space_claims.has(space):
			space_claims[space] = []
		space_claims[space].append(cell)
	for space: StringName in space_claims.keys():
		if FootRead.under_land(layout, space, space_claims[space]):
			space_claims.erase(space)
		else:
			var kept: Array = FootRead.ground_cells(layout, space, space_claims[space])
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

static func foot_of(catalogue: MapCatalogue, space: StringName, cells: Array, drawn: bool) -> Dictionary:
	var rule: Dictionary = foot_rule(catalogue.layout, space, cells)
	return {"space": space, "cells": cells.duplicate(), "rects": rule["rects"], "blend": rule["blend"], "drawn": drawn,
		"paint": rule["paint"], "colour": rule["colour"], "kind": rule["kind"]}

static func foot_rule(layout: MapLayout, space: StringName, cells: Array) -> Dictionary:
	var record: Dictionary = layout.space(space)
	var rects: Array[Rect2] = []
	var blend: bool = false
	if record.has("cells") or str(record.get("display", "")) == "miniature":
		for cell: Vector3i in cells:
			rects.append(RectIndex.cell_rect(cell))
	else:
		rects.append(FootRead.footprint_rect(layout, space))
		blend = FootRead.blends_with_land(layout, space)
	var terrain: String = str(record.get("terrain", ""))
	var owned: bool = FootRead.land_owns_foot(layout, space, cells)
	if owned:
		rects.clear()
	return {"rects": rects, "blend": blend, "paint": not owned and not terrain in ["TUNNEL", "CAVERN"],
		"colour": Color(str(GroundKinds.COLOURS.get(terrain, GroundKinds.COLOUR_NONE))),
		"kind": int(GroundKinds.TYPES.get(terrain, 0)), "terrain": terrain}


static func space_mark(layout: MapLayout, space: StringName, cells: Array) -> Array:
	var rule: Dictionary = foot_rule(layout, space, cells)
	return [cells, rule["rects"], rule["blend"], rule["terrain"], rule["paint"]]
