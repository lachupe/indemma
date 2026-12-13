extends SceneTree

const SCHEMA: int = 14
const SIDES: Array[String] = ["west", "north", "east", "south"]
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]
const VERTICAL: Array[String] = ["up", "down"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("emit")
	if map_path.is_empty() or out.is_empty():
		push_error("layout_rooms: --map=SEED and --emit=FILE are required (bake/layout_rooms/transform_layout_rooms.py)")
		quit(2)
		return
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.world_path()) or BakeFolder.trial().is_empty():
		push_error("layout_rooms: reads no land: run it with MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off (bake/layout_rooms/transform_layout_rooms.py)")
		quit(2)
		return
	LandAsk.asking({})
	var looks_out: String = BakeLoad.argument("looks")
	if not looks_out.is_empty():
		LandAsk.keep_looks()
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false, BakeLoad.argument("overlay"))
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var made: Dictionary = emit_of(laid.catalogue, laid.overlay)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("layout_rooms: cannot write " + out)
		quit(1)
		return
	file.store_string(JSON.stringify(made))
	file.close()
	if not looks_out.is_empty():
		var looks := FileAccess.open(looks_out, FileAccess.WRITE)
		if looks == null:
			push_error("layout_rooms: cannot write " + looks_out)
			quit(1)
			return
		looks.store_string(JSON.stringify({"schema": 1, "looks": LandAsk.kept_looks()}))
		looks.close()
	print("layout_rooms: %d rooms, the front stairs of %d -> %s" % [(made["rooms"] as Dictionary).size(), (made["front_stairs"]["rooms"] as Dictionary).size(), out])
	quit(0)

static func front_stairs_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	return FrontStairs.made(catalogue, overlay, PlateRim.HOLE_MARGIN)

static func emit_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var front_stairs: Dictionary = front_stairs_of(catalogue, overlay)
	var layout: MapLayout = catalogue.layout
	layout.build_incoming()
	var buildings: MapBuildings = buildings_of(catalogue, overlay)
	var rooms: Dictionary = {}
	var spaces: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		rooms[id] = room_of(catalogue, layout, id, buildings)
		var frame: StringName = layout.frame_of(id)
		if frame != MapLayout.WORLD:
			rooms[id]["grounds_differ"] = not GroundEdges.cell_grounds(catalogue, overlay, id).is_empty()
			if not spaces.has(str(frame)):
				spaces[str(frame)] = frame_space(layout, frame)
	return {"schema": SCHEMA, "paths_drawn": layout.paths_drawn, "has_elevation": layout.has_elevation(), "spaces": spaces, "rooms": rooms,
		"front_stairs": front_stairs, "settle": settle_of(catalogue, layout), "elevation": elevation_of(layout)}


static func elevation_of(layout: MapLayout) -> Array:
	var records: Array = []
	for group: Dictionary in layout.elevation_groups:
		if not bool(group["raised"]):
			continue
		for pair: Dictionary in group["pairs"]:
			var words: Array = pair.get("words", ["none"])
			if str(words[0]) == "none":
				continue
			var sentence: String = str(pair.get("sentence_lower", ""))
			if sentence.is_empty():
				sentence = str(pair.get("sentence_upper", ""))
			records.append({"upper": str(pair["upper"]), "lower": str(pair["lower"]), "group_kind": str(group["kind"]),
				"word": str(words[0]), "step": float(pair.get("step", words[1])), "found": str(words[2]),
				"where": str(words[3]), "sentence": sentence, "step_by": str(pair.get("step_by", ""))})
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a["lower"]), int(a["upper"])] < [int(b["lower"]), int(b["upper"])])
	return records


static func settle_of(catalogue: MapCatalogue, layout: MapLayout) -> Dictionary:
	var surface_ids: Array = []
	var land: Dictionary = {}
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id):
			continue
		surface_ids.append(id)
		land[id] = layout.ground.at_cell(layout.cell_of(id))
	var under: Array = []
	var under_bridges: Dictionary[String, Array] = layout.under_bridges()
	for id: String in under_bridges:
		var entry: Array = under_bridges[id]
		under.append([id, str(entry[0]), str(entry[1]), str(entry[2])])
	var decks: Dictionary = {}
	var deck_pairs: Dictionary[String, Array] = layout.deck_pairs()
	for id: String in deck_pairs:
		var pairs: Array = []
		for pair: Variant in deck_pairs[id]:
			var banks: Array = pair
			pairs.append([str(banks[0]), str(banks[1]), int(banks[2])])
		decks[id] = pairs
	var bridges: Array = []
	for id: String in layout.bridge_ids():
		bridges.append(id)
	var afloat: Array = []
	var over: Array = []
	var asked: Dictionary = {}
	for id: String in bridges:
		asked[id] = true
	for id: String in decks:
		asked[id] = true
	for id: String in under_bridges:
		asked[str(under_bridges[id][0])] = true
	for id: String in asked:
		if LayoutLand.afloat_by_hand(layout, id):
			afloat.append(id)
		if LayoutLand.over_by_hand(layout, id):
			over.append(id)
	var frames: Dictionary = {}
	var spaces: Dictionary = {}
	for bridge: String in asked:
		if not catalogue.rooms.has(bridge):
			continue
		for direction: String in MapLayout.HORIZONTAL:
			for bank: String in ExitRule.of_room(layout.rooms, bridge, direction):
				if layout.frame_of(bank) == MapLayout.WORLD and not layout.realised(bank):
					continue
				var space: StringName = layout.space_of(bank)
				frames[bank] = str(space)
				if spaces.has(str(space)):
					continue
				var record: Dictionary = layout.space(space)
				var level: Dictionary = record.get("level", {})
				var cells: Array = []
				var claims: Dictionary = SpaceRead.footprints(layout, record.get("parent", MapLayout.WORLD))
				for cell: Variant in claims:
					if claims[cell] == space:
						cells.append([(cell as Vector3i).x, (cell as Vector3i).y, (cell as Vector3i).z])
				spaces[str(space)] = {"floor": str(level.get("floor", "")), "land": float(level.get("land", 0.0)), "cells": cells,
					"front_room": SpaceSchema.front_room(record), "miniature": layout.miniature_space(space)}
	var house_floors: Array[String] = []
	for id: String in surface_ids:
		if layout.house_floor(id):
			house_floors.append(id)
	return {"storeys": layout.storey_rule,
		"land": {"bridges": bridges, "decks": decks, "under": under, "afloat": afloat, "over_by_hand": over,
			"frames": frames, "spaces": spaces, "house_floors": house_floors, "land": land,
			"way_down_reach": WayRules.small_plate_reach(), "way_hole_margin": PlateRim.HOLE_MARGIN}}

static func buildings_of(catalogue: MapCatalogue, overlay: MapOverlay) -> MapBuildings:
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	return buildings

static func plan_of(catalogue: MapCatalogue, buildings: MapBuildings, id: String) -> Dictionary:
	if not buildings.stands(id):
		return {}
	var key: String = buildings.key_of(id)
	return buildings.building(key).get("house", {}) if not key.is_empty() else MapBuildings.house_plan(catalogue, [id], [Vector3i.ZERO])

static func keeps_inside_of(buildings: MapBuildings, id: String) -> bool:
	var key: String = buildings.key_of(id)
	if key.is_empty():
		return false
	var rooms: Array[String] = []
	rooms.assign((buildings.building(key).get("rooms", []) as Array).map(func(room: Variant) -> String: return str(room)))
	return MapBuildings.keeps_inside(buildings.catalogue, buildings.overlay, rooms)

static func house_of(plan: Dictionary) -> Array:
	return (plan.get("rooms", []) as Array).map(func(room: Variant) -> String: return str(room))

static func house_front_of(plan: Dictionary) -> Dictionary:
	var front: Array = plan.get("front", [])
	if front.is_empty():
		return {}
	return {"room": str(front[4]), "dir": SIDES[int(front[1])], "to": str(front[2]), "door": bool(front[3])}

static func room_of(catalogue: MapCatalogue, layout: MapLayout, id: String, buildings: MapBuildings) -> Dictionary:
	var ground: GroundChoice = GroundChoice.of(layout)
	var frame: StringName = layout.frame_of(id)
	var space: StringName = layout.space_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var parents: Array = []
	var up: StringName = space
	for step: int in range(64):
		if up == MapLayout.WORLD:
			break
		up = layout.parent_of(up)
		parents.append(str(up))
	var beside: Array = []
	var side_doors: Array = []
	var door_only: Array = []
	var outer: Array = []
	var inner: Array = []
	var door_inside: Array = []
	var homes: Array = []
	var edge_rooms: Array = []
	var stacked: Array = []
	var footprints: Array = []
	var raised: Array = []
	for side: int in range(4):
		beside.append(layout.beside(id, side))
		side_doors.append(not layout.side_door(id, side).is_empty())
		door_inside.append(bool(layout.side_door(id, side).get("inside", false)))
		door_only.append(str(layout.door_only(id, side)))
		homes.append(space_record(layout, layout.door_only(id, side)) if not str(layout.door_only(id, side)).is_empty() else {})
		outer.append(str(SpaceNesting.outer_portal(layout, id, side)))
		inner.append(not SpaceRead.inner_footprint(layout, id, side).is_empty())
		var on_edge: Array = []
		for edge_cell: Vector3i in layout.edge_cells(id, side):
			on_edge.append(layout.rooms_at(frame, edge_cell).map(func(m: Variant) -> String: return str(m)))
		edge_rooms.append(on_edge)
		stacked.append(stacked_rooms(layout, id, side))
		raised.append(MapPresentation.raised_face(catalogue, id, side, layout))
		var printed: Variant = SpaceRead.footprints(layout, MapLayout.WORLD).get(cell + Grid.OFFSETS[side]) if frame == MapLayout.WORLD else null
		footprints.append(space_record(layout, StringName(str(printed))) if printed != null else {})
	var around: Array = []
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if x != 0 or y != 0:
				around.append(layout.rooms_at(frame, cell + Vector3i(x, y, 0)))
	var steps: Dictionary = {}
	for direction: String in DIRECTIONS:
		var side: int = SIDES.find(direction)
		var each: Dictionary = {}
		for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
			var adjacent: bool = RectIndex.adjacent(layout, id, target, side) if side >= 0 \
				else layout.frame_of(id) == layout.frame_of(target) and layout.cell_of(target) - cell == Vector3i(0, 0, 1 if direction == "up" else -1)
			var origin: Vector3i = layout.cell_of(id)
			var rise: float = RectIndex.room_transform(layout, target, frame, origin).origin.y - RectIndex.room_transform(layout, id, frame, origin).origin.y
			each[target] = {"adjacent": adjacent, "rise": rise}
		if not each.is_empty():
			steps[direction] = each
	var paths: Array = []
	for record: PathRecord in layout.paths_touching(id):
		var crossings: Array = []
		for crossing: PathRecord.Crossing in record.crossings:
			crossings.append([crossing.cell.x, crossing.cell.y, crossing.side, crossing.offset])
		paths.append({"from": record.from, "to": record.to, "pivot": record.pivot, "dir": record.dir, "kind": record.kind,
			"river": record.river, "enter_side": record.enter_side, "crossings": crossings, "steep": record.steep, "climb": record.climb})
	var portals: Array = []
	for found: Dictionary in layout.portals_from(id):
		var portal: Dictionary = {"dir": str(found.get("dir", "")), "space": str(found.get("space", found.get("id", ""))),
			"look": str(found.get("look", "")), "icon": str(found.get("icon", "")), "model": str(found.get("model", "")),
			"by": str(found.get("by", "")), "into": entered_space(layout, StringName(str(found.get("space", found.get("id", "")))))}
		if found.has("hand_front"):
			portal["hand_front"] = found["hand_front"]
		portals.append(portal)
	var eased: Array = []
	for side: int in range(4):
		for other: Variant in layout.beside(id, side):
			if not str(other) in eased and ElevationRead.eased_between(layout, id, str(other)):
				eased.append(str(other))
	var in_space: Rect2 = layout.rect_in(id, space)
	var under: Array = []
	for other: String in layout.taken_by(in_space, space, cell.z - 1):
		under.append(other)
	var level: Array = []
	for other: String in layout.taken_by(in_space, space, cell.z, [id]):
		level.append([other, ground.room_floor(other)])
	var village: StringName = Settlements.settlement_of(layout, id)
	var settlement: Dictionary = space_record(layout, village) if village != MapLayout.WORLD else {}
	var placed: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD)
	var front: Dictionary = layout.front_way(space)
	var flow: Vector2 = WaterFlow.flow(catalogue, id)
	var plan: Dictionary = plan_of(catalogue, buildings, id)
	var cell_rooms: Array = []
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			cell_rooms.append(id if east == 0 and south == 0 else GroundEdges.cell_room(layout, id, east, south))
	var view: Dictionary = {"deck_over": LayoutLand.deck_over(layout, id), "under_bridge": LandRead.under_bridge(layout, id),
		"river_under": MapLayout.river_under(layout, id), "deck_banks": LandRead.deck_banks(layout, id), "flow": [flow.x, flow.y], "by_cell": ElevationRead.by_cell(layout, id), "cell_rooms": cell_rooms, "settlement": settlement,
		"frame": str(frame), "space": str(space), "family": layout.family_of(space), "walls": str((layout.space(space).get("entry", {}) as Dictionary).get("walls", "")), "parents": parents, "group": str(layout.group_of(id)),
		"cell": [cell.x, cell.y, cell.z], "centre": [layout.centre_of(id).x, layout.centre_of(id).y], "size": [layout.dims_of(id).x, layout.dims_of(id).y],
		"scale": layout.scale_of(id), "realised": layout.realised(id), "floor": ground.room_floor(id), "beside": beside,
		"around": around, "side_door": side_doors, "door_only": door_only, "outer_portal": outer, "inner_footprint": inner,
		"side_models": (layout.side_models_of(id).keys() as Array), "incoming": layout.frames.incoming.get(id, []), "steps": steps,
		"paths": paths, "under": under, "level": level, "side_door_inside": door_inside, "homes": homes, "edge_rooms": edge_rooms,
		"stacked": stacked, "footprint_beside": footprints, "raised_face": raised, "portals": portals, "eased": eased, "fall_cell": layout.fall_cell(id), "authored_storey": RectIndex.authored_cell(layout, id).z, "stands": buildings.stands(id), "house": house_of(plan), "house_front": house_front_of(plan), "house_key": buildings.key_of(id), "keeps_inside": keeps_inside_of(buildings, id), "is_deck": layout.is_deck(id), "fronts_from": layout.frames.fronts_from.has(id),
		"has_side_doors": layout.doors.has_side_doors(id), "own_space": space_record(layout, space), "space_door_only": SpaceSchema.door_only(layout.space(space)),
		"front_way": {"room": str(front.get("room", "")), "to": str(front.get("to", "")), "dir": str(front.get("dir", ""))},
		"world": [placed.origin.x, placed.origin.z, placed.basis.x.x, placed.basis.x.z, placed.basis.z.x, placed.basis.z.z]}
	if layout.rects.sizes.has(id):
		view["own_size"] = true
	var ways: Dictionary = {}
	for direction: String in VERTICAL:
		if catalogue.exits_of(id).has(direction):
			ways[direction] = RoomWays.way_of(catalogue, buildings.overlay, id, direction)
	if not ways.is_empty():
		view["ways"] = ways
	return view

static func space_record(layout: MapLayout, space: StringName) -> Dictionary:
	var record: Dictionary = layout.space(space)
	return {"space": str(space), "family": str(record.get("family", "")), "display": str(record.get("display", "")),
		"door_look": str(record.get("door_look", "")), "front_to": str(layout.front_way(space).get("to", "")),
		"members": (record.get("members", []) as Array).map(func(m: Variant) -> String: return str(m)),
		"front": str((record.get("front", {}) as Dictionary).get("room", "")),
		"claimed": (record.get("claimed", []) as Array).map(func(m: Variant) -> String: return str(m)),
		"has_claimed": record.has("claimed"), "origin": str(record.get("origin", "")), "legend_house": SpaceSchema.legend_house(record), "house_model": SpaceRead.house_model(layout, space)}

static func frame_space(layout: MapLayout, frame: StringName) -> Dictionary:
	var record: Dictionary = layout.space(frame)
	var found: Dictionary = space_record(layout, frame)
	var front: Dictionary = layout.front_way(frame) if layout.frames.spaces.has(frame) else {}
	var footprints: Array = []
	for cell: Vector3i in SpaceRead.footprints(layout, frame):
		footprints.append([cell.x, cell.y, cell.z])
	found["has_display"] = record.has("display")
	found["icon"] = str(record.get("icon", ""))
	found["front_way"] = {"room": str(front.get("room", "")), "to": str(front.get("to", "")), "dir": str(front.get("dir", ""))}
	found["footprints"] = footprints
	return found

static func entered_space(layout: MapLayout, space: StringName) -> Dictionary:
	var record: Dictionary = layout.space(space)
	var front: Dictionary = layout.front_way(space)
	var entered: Dictionary = {"icon": str(record.get("icon", "")), "icon_by": str(record.get("icon_by", "")), "kind": str(record.get("kind", "")),
		"display": str(record.get("display", "")), "has_model": record.has("model"), "dark": bool(record.get("dark", false)),
		"name": str(record.get("name", "")), "storeys": int(record.get("storeys", 0)), "inside": bool(record.get("inside", false)),
		"footprint_by": str(record.get("footprint_by", "")), "seed": SpaceSchema.seed_of(layout, str(space)),
		"members": (record.get("members", []) as Array).map(func(m: Variant) -> String: return str(m)),
		"front": {"room": str(front.get("room", "")), "to": str(front.get("to", "")), "dir": str(front.get("dir", ""))}}
	var fit: Variant = record.get("front_fit")
	if fit is Dictionary and (fit as Dictionary).has("size"):
		var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
		entered["fit"] = [size.x, size.y]
	return entered

static func stacked_rooms(layout: MapLayout, id: String, side: int) -> Array:
	var rect: Rect2 = layout.rect_of(id)
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	var offset: Vector3i = Grid.OFFSETS[side]
	var probe: Rect2 = Rect2(rect.position + Vector2(maxf(offset.x, 0.0) * rect.size.x + minf(offset.x, 0.0) * 0.5, maxf(offset.y, 0.0) * rect.size.y + minf(offset.y, 0.0) * 0.5),
			Vector2(rect.size.x if offset.x == 0 else 0.5, rect.size.y if offset.y == 0 else 0.5))
	var found: Array = []
	for other_storey: int in range(storey - Settlement.STACK_REACH, storey + Settlement.STACK_REACH + 1):
		if other_storey == storey:
			continue
		for other: String in layout.taken_by(probe, frame, other_storey) + (layout.taken_by(rect, frame, other_storey) if other_storey > storey else []):
			found.append(other)
	return found
