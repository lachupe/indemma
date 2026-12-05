class_name GroundDiff
extends RefCounted


const WHOLE: String = "*whole"
const SPACES: String = "*spaces"
const MOST: int = 2000
const NEAR: float = 0.05
const FIELDS: Array[String] = ["ground_color", "road_style"]
const GROUPS: Array[String] = ["terrain", "regions", "areas", "rooms"]

static func overlay_snapshot(overlay: MapOverlay) -> MapOverlay:
	var copy := MapOverlay.new()
	copy.sources = overlay.sources.duplicate()
	copy.seeding = overlay.seeding
	var data: Dictionary = {}
	for group: String in GROUPS:
		data[group] = (overlay.data.get(group, {}) as Dictionary).duplicate(not group in OverlayCopies.SHARED_GROUPS)
	copy.data = data
	return copy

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
			if was[1]:
				near_rooms(old_layout, catalogue, was[2], found)
			if now[1]:
				near_rooms(new_layout, catalogue, now[2], found)
			if (old_tables["fronts_from"] as Dictionary).has(id) or (new_tables["fronts_from"] as Dictionary).has(id):
				spaces = true
			if found.size() > MOST:
				return PackedStringArray([WHOLE])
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
	var ids: PackedStringArray = []
	for id: String in found:
		if level0(old_layout, catalogue, id) or level0(new_layout, catalogue, id):
			ids.append(id)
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

static func beside_footprint(layout: MapLayout, catalogue: MapCatalogue, id: String) -> bool:
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	if claims.is_empty() or not level0(layout, catalogue, id):
		return false
	for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(1.0), 0):
		if claims.has(cell):
			return true
	return false

static func whole(ids: PackedStringArray) -> bool:
	return ids.has(WHOLE)

static func spaces_changed(ids: PackedStringArray) -> bool:
	return ids.has(SPACES)

static func rooms(ids: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in ids:
		if not id.begins_with("*"):
			found.append(id)
	return found

static func level0(layout: MapLayout, catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.rooms.has(id) and layout.frame_of(id) == MapLayout.WORLD and not layout.deathtrap(id) \
		and layout.storey_in_space(id) == 0 and layout.storey_of(id) == 0

static func place(layout: MapLayout, catalogue: MapCatalogue, id: String) -> Array:
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	return [level0(layout, catalogue, id), frame == MapLayout.WORLD and storey == 0, layout.rect_of(id), layout.ground.band_lift(id),
		layout.scale_of(id), frame, storey, layout.storey_in_space(id)]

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
	changed_entries(rooms_a, rooms_b, changed)
	for id: String in changed:
		if catalogue.rooms.has(id) and ground_fields(old.data, catalogue, id) != ground_fields(new.data, catalogue, id):
			found[id] = true
	return true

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
