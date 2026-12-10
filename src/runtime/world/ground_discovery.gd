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
	var cells: Array = foot["cells"]
	var beside: Array = foot["beside"]
	foot["roads"] = GroundTable.foot_roads(cells, beside, base_roads())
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
	var feet: Dictionary = catalogue.layout.room_rows.feet
	var space_claims: Dictionary[StringName, Array] = {}
	var space_watch: Dictionary = {}
	for key: String in feet:
		var space := StringName(key)
		var record: Dictionary = feet[key]
		space_claims[space] = record["cells"]
		for id: String in record.get("watch", PackedStringArray()):
			if not space_watch.has(id):
				space_watch[id] = []
			(space_watch[id] as Array).append(space)
	return [space_claims, space_watch]

static func foot_of(catalogue: MapCatalogue, space: StringName, cells: Array, drawn: bool) -> Dictionary:
	var record: Dictionary = catalogue.layout.room_rows.feet.get(str(space), {})
	return {"space": space, "cells": cells.duplicate(), "rects": record.get("rects", []), "blend": record.get("blend", false), "drawn": drawn,
		"paint": record.get("paint", false), "colour": record.get("colour", Color(GroundKinds.COLOUR_NONE)), "kind": int(record.get("kind", 0)),
		"beside": record.get("beside", [])}
