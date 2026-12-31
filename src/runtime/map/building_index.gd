class_name BuildingIndex
extends RefCounted


const PLANS := &"building_plans"
const CROWNS_PATH: String = "res://data/house_kit/fornost_crowns.json"
const TOWERS_PATH: String = "res://data/house_kit/tower_bodies.json"
const ROOF_GONE: String = "gone"

var catalogue: MapCatalogue
var kept_from := Callable()
var revealed_since := Callable()
var house_approaches := HouseApproaches.new()

var _basis: Array = []

var planned_keys: Dictionary[String, String] = {}
var planned_clusters: Dictionary[String, Dictionary] = {}

func planned(map_data: MapCatalogue, plans: Dictionary) -> Dictionary:
	catalogue = map_data
	planned_keys.clear()
	planned_clusters.clear()
	_storey_parts.clear()
	var keys: Dictionary = TypedRead.dict(_held(), "keys")
	var clusters: Dictionary = TypedRead.dict(_held(), "clusters")
	var by_cluster: Dictionary[String, Dictionary] = {}
	var candidates := compatible_plans(plans)
	var frames := {}
	for anchor: String in candidates:
		frames[map_data.layout.frame_of(anchor)] = true
		var key: String = TypedRead.text(keys, anchor)
		var members: Array = TypedRead.arr(TypedRead.dict(candidates, anchor), "rooms")
		if key.is_empty():
			if members.size() == 1 and members[0] == anchor and map_data != null and map_data.room_table.has(anchor):
				register_hillside_home(anchor, TypedRead.dict(candidates, anchor))
			continue
		if not members.all(func(id: Variant) -> bool: return TypedRead.text(keys, str(id)) == key):
			var joined := join_planned_rooms(members, keys, clusters)
			if not joined.is_empty():
				planned_clusters[anchor] = joined
				for room: String in joined["rooms"]:
					planned_keys[room] = anchor
			continue
		if not by_cluster.has(key):
			by_cluster[key] = {}
		var owners: Dictionary = by_cluster[key]
		for room: String in members:
			owners[room] = anchor
	if not frames.is_empty():
		for key: String in clusters:
			var cluster := TypedRead.dict(clusters, key)
			var members := TypedRead.arr(cluster, "rooms")
			if members.size() != 1 or not plain_roof(cluster):
				continue
			var room: String = members[0]
			if map_data.layout.frame_of(room) in frames and BakedRooms.sky(map_data, room) == BakedRooms.OPEN:
				planned_keys[room] = ""
	for key: String in by_cluster:
		var cluster := TypedRead.dict(clusters, key)
		var outdoors: Array[String] = []
		for room: String in TypedRead.arr(cluster, "rooms"):
			if BakedRooms.sky(map_data, room) == BakedRooms.OPEN:
				outdoors.append(room)
		var parts := planned_parts(cluster, by_cluster[key], outdoors)
		if parts.is_empty():
			continue
		for room: String in outdoors:
			planned_keys[room] = ""
		for part: Dictionary in parts:
			var anchor: String = part["anchor"]
			planned_clusters[anchor] = part
			for room: String in part["rooms"]:
				planned_keys[room] = anchor
	if map_data != null:
		join_crown_groups()
		connect_hillsides()
		register_tower_rooms(map_data)
	return candidates

func stands_on(map_data: MapCatalogue) -> bool:
	return map_data != null and HouseApproaches.same_basis(_basis, basis_of(map_data))

static func basis_of(map_data: MapCatalogue) -> Array:
	var layout := map_data.layout
	if layout == null:
		return [map_data]
	return [map_data, layout, layout.version, layout.places.version, layout.elevation_version, layout.surface_version, layout.buildings,
		WayRecords.sides(map_data), BakedEdges.of(map_data) if BakedEdges.stands(map_data) else null, in_use(map_data)]

func configure(map_data: MapCatalogue, plans: Dictionary = {}, site_facts := Callable(), street_kept := Callable(), reveals := Callable()) -> void:
	if street_kept.is_valid():
		kept_from = street_kept
	if reveals.is_valid():
		revealed_since = reveals
	if map_data != null:
		map_data.derived_drop(PLANS)
	var candidates := planned(map_data, plans)
	if map_data != null:
		var plans_in_use := resolve(candidates)
		for anchor: String in refused(map_data, plans, plans_in_use):
			push_warning("the planned house of %s does not fit its rooms and is not drawn" % anchor)
		if site_facts.is_valid():
			plans_in_use.merge(TypedRead.dict_of(site_facts.call(map_data, TypedRead.dict(plans_in_use, "sockets"))))
		map_data.derived_set(PLANS, &"current", plans_in_use)
		if map_data.layout != null:
			map_data.layout.ground.building_sockets = plans_in_use["sockets"]
			house_approaches = HouseApproaches.new()
			renew_approaches()
	_basis = basis_of(map_data) if map_data != null else []

static func crown_groups() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(CROWNS_PATH)
	var crowns := TypedRead.dict(doc, "crowns")
	var groups := {}
	for anchor: String in crowns:
		var rooms := TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms")
		if rooms.size() > 1:
			groups[anchor] = rooms
	return groups

func join_crown_groups() -> void:
	var keys: Dictionary = TypedRead.dict(_held(), "keys")
	var clusters: Dictionary = TypedRead.dict(_held(), "clusters")
	var groups := crown_groups()
	var covered := {}
	var touched := {}
	for anchor: String in groups:
		var members := TypedRead.arr(groups, anchor)
		if not members.all(func(room: Variant) -> bool: return keys.has(room) and clusters.has(str(keys[room]))):
			continue
		var joined := crown_cluster(anchor, members, keys, clusters)
		if joined.is_empty():
			continue
		planned_clusters[anchor] = joined
		for room: Variant in members:
			covered[str(room)] = anchor
			touched[TypedRead.text(keys, str(room))] = true
	for key: String in touched:
		apply_crown_owners(TypedRead.dict(clusters, key), covered)

func apply_crown_owners(cluster: Dictionary, covered: Dictionary) -> void:
	var owners := crown_owners(cluster, covered)
	planned_keys.merge(owners, true)
	for room: String in owners:
		var owner := owners[room]
		if owner.is_empty() or covered.has(room):
			continue
		var crown := planned_clusters[owner]
		if not crown.has("cutaway_rooms"):
			crown["cutaway_rooms"] = [] as Array[String]
		TypedRead.arr(crown, "cutaway_rooms").append(room)

static func crown_owners(cluster: Dictionary, covered: Dictionary) -> Dictionary[String, String]:
	var rooms := TypedRead.arr(cluster, "rooms")
	var cells := TypedRead.arr(cluster, "cells")
	var crowns := {}
	for i: int in rooms.size():
		if covered.has(str(rooms[i])):
			var cell: Vector3i = cells[i]
			crowns[cell] = covered[str(rooms[i])]
	var owners: Dictionary[String, String] = {}
	for i: int in rooms.size():
		var room := str(rooms[i])
		owners[room] = TypedRead.text(covered, room)
		for cell: Vector3i in crowns:
			var site: Vector3i = cells[i]
			if owners[room].is_empty() and site.x == cell.x and site.y == cell.y and site.z > cell.z:
				owners[room] = str(crowns[cell])
	return owners

static func crown_cluster(anchor: String, members: Array, keys: Dictionary, clusters: Dictionary) -> Dictionary:
	var wanted := {}
	for room: Variant in members:
		wanted[str(room)] = true
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var over: Array = []
	var ways: Array = []
	var roof := {}
	var seen_keys := {}
	for room: Variant in members:
		var id := str(room)
		var key := TypedRead.text(keys, id)
		if key.is_empty() or seen_keys.has(key):
			continue
		seen_keys[key] = true
		var cluster := TypedRead.dict(clusters, key)
		if cluster.is_empty() or not own_lid(cluster):
			return {}
		var held := TypedRead.arr(cluster, "rooms")
		var sites := TypedRead.arr(cluster, "cells")
		if sites.size() != held.size():
			return {}
		var edges := TypedRead.arr(cluster, "eaves")
		var caps := TypedRead.arr(cluster, "capped")
		var above := TypedRead.arr(cluster, "over")
		for i: int in held.size():
			var held_id := str(held[i])
			if not wanted.has(held_id):
				continue
			rooms.append(held_id)
			cells.append(sites[i])
			eaves.append(edges[i] if i < edges.size() else [true, true, true, true])
			capped.append(i < caps.size() and TypedRead.flag_of(caps[i]))
			over.append(TypedRead.arr_of(above[i]) if i < above.size() else [])
		var cover := TypedRead.dict(cluster, "roof")
		if roof.is_empty():
			roof = cover.duplicate()
		for way: Array in TypedRead.arr(cover, "ways"):
			if not wanted.has(str(way[2])):
				ways.append(way)
	if cells.is_empty():
		return {}
	for room: Variant in members:
		if not rooms.has(str(room)):
			return {}
	roof["ways"] = ways
	var joined := {"anchor": anchor, "rooms": rooms, "cells": cells, "eaves": eaves, "capped": capped, "roof": roof,
			"house": {"rooms": members, "front": front_of(roof, cells)}}
	if over.any(func(found: Array) -> bool: return not found.is_empty()):
		joined["over"] = over
	return footprint_part(joined, range(rooms.size()))

func renew_approaches() -> void:
	if catalogue != null and catalogue.layout != null:
		catalogue.layout.ground.building_approaches = house_approaches.standing(catalogue, resolved(catalogue, "sockets"), kept_from, revealed_since)

func compatible_plans(plans: Dictionary) -> Dictionary:
	var candidates := {}
	var counts: Dictionary[String, int] = {}
	for plan: Dictionary in plans.values():
		for room: String in TypedRead.arr(plan, "rooms"):
			counts[room] = counts.get(room, 0) + 1
	for anchor: String in plans:
		var plan := TypedRead.dict(plans, anchor)
		var rooms := TypedRead.arr(plan, "rooms")
		if rooms.any(func(id: String) -> bool: return counts[id] != 1):
			continue
		if fits(anchor, rooms, TypedRead.arr(plan, "offsets"), plot_of(plan), TypedRead.arr(plan, "spans")) and not TypedRead.dict(plan, "finish").is_empty():
			candidates[anchor] = plan
	return candidates

static func plot_of(plan: Dictionary) -> Vector2:
	var size := TypedRead.arr(plan, "size")
	return Vector2(TypedRead.num_of(size[0]), TypedRead.num_of(size[1])) if size.size() == 2 else Vector2.ONE

static func span_in(spans: Array, at: int) -> Vector2:
	var span := TypedRead.arr_of(spans[at]) if at < spans.size() else []
	return Vector2(TypedRead.num_of(span[0]), TypedRead.num_of(span[1])) if span.size() == 2 else Vector2.ONE

static func room_rect(plan: Dictionary, room: String) -> Rect2:
	var at := TypedRead.arr(plan, "rooms").find(room)
	var offsets := TypedRead.arr(plan, "offsets")
	var offset := TypedRead.arr_of(offsets[at]) if at >= 0 and at < offsets.size() else []
	if offset.size() != 2:
		return Rect2()
	var plot := plot_of(plan)
	var size := plot * span_in(TypedRead.arr(plan, "spans"), at)
	return Rect2(Vector2(TypedRead.num_of(offset[0]), TypedRead.num_of(offset[1])) * plot - size * 0.5, size)

static func room_beyond(plan: Dictionary, room: String, side: int) -> bool:
	var own := room_rect(plan, room)
	var step := Grid.OFFSETS[side]
	var beyond := Rect2(own.position + Vector2(step.x, step.y) * own.size, own.size).grow(-0.01)
	return TypedRead.arr(plan, "rooms").any(func(other: String) -> bool: return other != room and room_rect(plan, other).intersects(beyond))

func fits(anchor: String, rooms: Array, offsets: Array, plot: Vector2, spans: Array = []) -> bool:
	if catalogue == null or catalogue.layout == null or rooms.is_empty() or rooms.front() != anchor or offsets.size() != rooms.size():
		return false
	if not spans.is_empty() and spans.size() != rooms.size():
		return false
	var layout := catalogue.layout
	for i: int in rooms.size():
		var id: String = rooms[i]
		var offset := TypedRead.arr_of(offsets[i])
		if not catalogue.placed(id) or BakedRooms.sky(catalogue, id) != BakedRooms.ROOFED or offset.size() != 2:
			return false
		if layout.frame_of(id) != layout.frame_of(anchor) or layout.cell_of(id).z != layout.cell_of(anchor).z:
			return false
		var dx: float = offset[0]
		var dy: float = offset[1]
		var rect := layout.rect_of(id)
		if not rect.size.is_equal_approx(plot * span_in(spans, i)) or not is_equal_approx(layout.scale_of(id), 1.0) or not (rect.get_center() - layout.centre_of(anchor)).is_equal_approx(Vector2(dx, dy) * plot):
			return false
		if not is_equal_approx(layout.ground.room_floor(id), layout.ground.room_floor(anchor)):
			return false
	return true

static func ground_windows(plan: Dictionary, offset: Array, span := Vector2.ONE) -> Dictionary:
	var windows: Dictionary[int, Array] = {}
	if offset.size() != 2:
		return windows
	var plot := plot_of(plan) * Grid.SIZE
	var centre := Vector3(TypedRead.num_of(offset[0]) * plot.x, 0, -TypedRead.num_of(offset[1]) * plot.y)
	for item: Dictionary in TypedRead.arr(plan, "miniature_ground"):
		if TypedRead.text(item, "part") != "blind_glass":
			continue
		var point := TypedRead.arr(item, "origin")
		var size := TypedRead.arr(item, "size")
		if point.size() != 3 or size.size() != 3:
			continue
		var local := Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2])) - centre
		var outward := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(TypedRead.num(item, "yaw"))).round()
		var along := local.dot(Vector3.UP.cross(outward))
		var extent := Vector2(TypedRead.num_of(size[0]), TypedRead.num_of(size[1]))
		var room := plot * span
		var half := Vector2(room.x, room.y) * 0.5 if is_zero_approx(outward.x) else Vector2(room.y, room.x) * 0.5
		if absf(local.dot(outward) - half.y) > 1.0 or absf(along) + extent.x * 0.5 >= half.x:
			continue
		if extent.x <= 0.0 or extent.y <= 0.0:
			continue
		for side: int in Grid.SIDES.size():
			if RectIndex.side_normal(side) == outward:
				if not windows.has(side):
					windows[side] = []
				windows[side].append(Rect2(Vector2(along, local.y) - extent * 0.5, extent))
	return windows

static func has_upper_storey(plan: Dictionary) -> bool:
	for piece: Dictionary in TypedRead.arr(plan, "placements"):
		if TypedRead.text(piece, "key").begins_with("s1/"):
			return true
	return false

static func upper_unconnected(map_data: MapCatalogue, room: String) -> bool:
	if map_data == null or map_data.room_table == null:
		return false
	for side: String in Grid.SIDES:
		if not map_data.room_table.leads(room, side).is_empty():
			return false
	return not map_data.room_table.leads(room, "down").is_empty()

func resolve(candidates: Dictionary) -> Dictionary:
	var accepted := {}
	var owners := {}
	var finishes := {}
	var sockets: Dictionary[String, Vector2] = {}
	for anchor: String in candidates:
		var plan := TypedRead.dict(candidates, anchor)
		var members := TypedRead.arr(plan, "rooms")
		var level := RectIndex.authored_cell(catalogue.layout, anchor).z
		var cluster := building(key_held(anchor))
		if cluster.is_empty():
			continue
		var part := on_level(cluster, level, level, catalogue.layout)
		var rooms := {}
		for room: String in TypedRead.arr(part, "rooms"):
			rooms[room] = true
		if TypedRead.text(part, "anchor") != anchor or rooms.size() != members.size():
			continue
		if not members.all(func(id: String) -> bool: return rooms.has(id) and key_held(id) == key_held(anchor)):
			continue
		accepted[anchor] = plan
		var floor := SpaceRead.floor_in_frame(catalogue.layout, anchor, catalogue.layout.frame_of(anchor))
		var height := TypedRead.num(plan, "wall_top", 0.0)
		for room: String in members:
			owners[room] = anchor
			var lining := TypedRead.dict(TypedRead.dict(plan, "linings"), room)
			var finish := TypedRead.dict(plan, "finish").merged(lining, true)
			var offsets := TypedRead.arr(plan, "offsets")
			if offsets.size() == members.size():
				var at := members.find(room)
				var middle := room_rect(plan, room).get_center()
				finish["plan"] = plan
				finish["offset"] = [middle.x, middle.y]
				finish["windows"] = ground_windows(plan, TypedRead.arr_of(offsets[at]), span_in(TypedRead.arr(plan, "spans"), at))
			finishes[room] = finish
			if height > 0.0:
				sockets[room] = Vector2(floor, height)
		if height > 0.0 and has_upper_storey(plan):
			var upper_part := on_level(cluster, level + 1, level + 1, catalogue.layout)
			var frame := catalogue.layout.frame_of(anchor)
			for upper: String in TypedRead.arr(upper_part, "rooms"):
				if finishes.has(upper) or sockets.has(upper) or not catalogue.placed(upper) or not upper_unconnected(catalogue, upper):
					continue
				if BakedRooms.sky(catalogue, upper) != BakedRooms.ROOFED or catalogue.layout.frame_of(upper) != frame or not is_equal_approx(catalogue.layout.scale_of(upper), 1.0):
					continue
				var upper_rect := catalogue.layout.rect_of(upper)
				if not members.any(func(id: String) -> bool: return catalogue.layout.rect_of(id).grow(0.01).encloses(upper_rect)):
					continue
				var upper_lining := TypedRead.dict(TypedRead.dict(plan, "linings"), upper)
				var upper_finish := TypedRead.dict(plan, "finish").merged(upper_lining, true)
				upper_finish["upper"] = true
				if TypedRead.arr(plan, "upper_rooms").has(upper) and members == [anchor] and TypedRead.arr(cluster, "rooms").size() == 2:
					var below: Vector3i = part["cells"][0]
					var above: Vector3i = upper_part["cells"][0]
					if above == below + Vector3i(0, 0, 1) and catalogue.room_table.leads(upper, "down").has(anchor):
						var lid := part.merged({"cutaway_rooms": [upper]})
						planned_clusters[key_held(anchor)] = cluster.merged({"shared_lid": lid})
				finishes[upper] = upper_finish
				sockets[upper] = Vector2(SpaceRead.floor_in_frame(catalogue.layout, upper, frame), height)
	var fronts := {}
	var layout := catalogue.layout
	for id: String in owners:
		var space := layout.space_of(id)
		var frame := layout.frame_of(id)
		if space == frame or fronts.has(id):
			continue
		var record := layout.space(space)
		if record.get("display") != "miniature":
			continue
		var rooms := SpaceRead.members_at(layout, space, int(TypedRead.num(record, "front_level", 0.0)))
		var members := SpaceRead.members_of(layout, space)
		if rooms.is_empty() or members.is_empty() or not members.all(func(member: String) -> bool: return owners.has(member) and layout.frame_of(member) == frame):
			continue
		for member: String in rooms:
			fronts[member] = frame
	var made := {"crowns": accepted, "owners": owners, "finishes": finishes, "fronts": fronts, "sockets": sockets}
	made.merge(HouseReach.table(self, accepted, owners))
	return made

static func homes(houses: Dictionary) -> Dictionary:
	var found := {}
	for house: String in houses:
		for room: String in TypedRead.arr(houses, house):
			found[room] = house
	return found

func heard(houses: Dictionary, seen_from: Dictionary) -> Dictionary:
	var told := {}
	for house: String in houses:
		var rooms := TypedRead.arr(houses, house)
		var near := TypedRead.arr(seen_from, house).duplicate()
		for room: String in rooms:
			for pair: Array in WayRecords.sides_of(catalogue, room):
				var row := TypedRead.dict(WayRecords.sides(catalogue), str(pair[0]))
				for face: Dictionary in TypedRead.dict(row, "faces").values():
					var end := TypedRead.text(face, "room")
					if not near.has(end):
						near.append(end)
		told[house] = near
	return houses_by_room(told)

static func houses_by_room(near: Dictionary) -> Dictionary:
	var found := {}
	for house: String in near:
		for room: String in TypedRead.arr(near, house):
			var beside := TypedRead.arr(found, room).duplicate()
			beside.append(house)
			found[room] = beside
	return found

static func standing(map_data: MapCatalogue) -> Dictionary:
	return map_data.houses_standing() if map_data != null else {}

static func outside_stands(map_data: MapCatalogue, id: String) -> bool:
	return standing(map_data).has(id)

static func outside_only(map_data: MapCatalogue, id: String) -> bool:
	return map_data != null and not map_data.drawn(id) and outside_stands(map_data, id)

static func outer_edge_stands(houses: Dictionary, one: String, other: String) -> bool:
	return TypedRead.text(houses, one) != TypedRead.text(houses, other)

static func houses_seen_from(map_data: MapCatalogue, rooms: Array) -> Array[String]:
	var found: Array[String] = []
	var told := resolved(map_data, "heard")
	var houses := resolved(map_data, "houses")
	var taken: Dictionary[String, bool] = {}
	for id: String in rooms:
		for house: String in TypedRead.arr(told, id):
			if taken.has(house):
				continue
			taken[house] = true
			for room: String in TypedRead.arr(houses, house):
				found.append(room)
	return found

static func refused(map_data: MapCatalogue, plans: Dictionary, in_use: Dictionary) -> Array[String]:
	var accepted := TypedRead.dict(in_use, "crowns")
	var left: Array[String] = []
	for anchor: String in plans:
		if not accepted.has(anchor) and map_data.room_table.has(anchor) and map_data.drawn(anchor):
			left.append(anchor)
	return left

static func resolved(map_data: MapCatalogue, section: String) -> Dictionary:
	if map_data == null:
		return {}
	return TypedRead.dict(in_use(map_data), section)

static func in_use(map_data: MapCatalogue) -> Dictionary:
	return TypedRead.dict_of(map_data.derived_get(PLANS, &"current"))

static func hillside_ways(map_data: MapCatalogue, room: String) -> Array[Array]:
	var ways: Array[Array] = []
	if not BakedRooms.flag(map_data, room, "home") or BakedRooms.sky(map_data, room) != BakedRooms.ROOFED \
			or BakedRooms.look_sky(map_data, room) != BakedRooms.UNDERGROUND:
		return ways
	var layout := map_data.layout
	if RectIndex.authored_dims(layout, room) != Vector2.ONE or layout.frame_of(room) == MapLayout.WORLD:
		return ways
	var cell := RectIndex.authored_cell(layout, room)
	var edges := BakedEdges.of(map_data)
	for side: int in Grid.SIDES.size():
		var edge := edges.record_at(room, side)
		if edge == null:
			continue
		var outside := edge.far_of(room)
		if outside.is_empty() or not map_data.room_table.has(outside) or layout.frame_of(outside) != layout.frame_of(room):
			continue
		if RectIndex.authored_cell(layout, outside) != cell + Grid.OFFSETS[side]:
			continue
		ways.append([cell, side, outside, not edge.door.is_empty(), room])
	return ways

func register_hillside_home(room: String, plan: Dictionary) -> void:
	var ways := hillside_ways(catalogue, room)
	if ways.is_empty():
		return
	var cell := RectIndex.authored_cell(catalogue.layout, room)
	var turf := not TypedRead.flag(plan, "hillside_crown")
	var roof := {"smial": turf, "wall_entrances": turf, "ways": ways, "house": {}}
	var house := {"rooms": [room], "front": front_of(roof, [cell])}
	planned_clusters[room] = {"anchor": room, "rooms": [room], "cells": [cell], "capped": [false],
			"ridge_x": true, "eaves": [[true, true, true, true]], "house": house, "roof": roof}
	planned_keys[room] = room

static func roofless(catalogue: MapCatalogue, id: String) -> bool:
	return BakedRooms.roof_state(catalogue, id) == ROOF_GONE or TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(TOWERS_PATH)), "unceiled").has(id)

static func tower_bodies() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(TOWERS_PATH)), "crowns")

func register_tower_rooms(map_data: MapCatalogue) -> void:
	var towers := tower_bodies()
	for room: String in towers:
		if TypedRead.arr(TypedRead.dict(towers, room), "placements").is_empty():
			continue
		if planned_clusters.has(room) or not map_data.room_table.has(room) or not _key(room).is_empty():
			continue
		planned_clusters[room] = {"anchor": room, "rooms": [room], "cells": [RectIndex.authored_cell(map_data.layout, room)], "capped": [false],
				"ridge_x": true, "eaves": [[true, true, true, true]], "house": {}, "roof": {}}
		planned_keys[room] = room

func connect_hillsides() -> void:
	for room: String in planned_clusters:
		var roof := TypedRead.dict(planned_clusters[room], "roof")
		if not TypedRead.flag(roof, "wall_entrances"):
			continue
		var ways := TypedRead.arr(roof, "ways")
		if ways.size() != 1:
			continue
		var front := TypedRead.int_val(ways[0][1])
		var joins := {}
		var layout := catalogue.layout
		var plot := layout.rect_of(room)
		for side: int in [(front + 1) % 4, (front + 3) % 4]:
			var step := Grid.OFFSETS[side]
			var next := plot.position + Vector2(step.x, step.y) * plot.size
			for other: String in layout.beside(room, side):
				if not planned_clusters.has(other) or layout.frame_of(other) != layout.frame_of(room):
					continue
				var adjacent := TypedRead.dict(planned_clusters[other], "roof")
				var exits := TypedRead.arr(adjacent, "ways")
				if not TypedRead.flag(adjacent, "wall_entrances") or exits.size() != 1 or TypedRead.int_val(exits[0][1]) != front:
					continue
				if exits[0][0] != ways[0][0] + step or not layout.rect_of(other).is_equal_approx(Rect2(next, plot.size)):
					continue
				if is_equal_approx(layout.scale_of(room), layout.scale_of(other)):
					joins[side] = other
		roof["hillside_joins"] = joins

static func plain_roof(cluster: Dictionary) -> bool:
	return not TypedRead.arr(cluster, "capped").has(true) and own_lid(cluster)

static func own_lid(cluster: Dictionary) -> bool:
	var roof := TypedRead.dict(cluster, "roof")
	return not TypedRead.flag(roof, "smial") \
			and not TypedRead.flag(roof, "model_over") and TypedRead.dict(roof, "house").is_empty()

static func join_planned_rooms(members: Array, keys: Dictionary, clusters: Dictionary) -> Dictionary:
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var capped: Array[bool] = []
	var ways: Array[Array] = []
	var eaves: Array = []
	var over: Array = []
	var roof := {}
	var taken := {}
	for room: String in members:
		var key := TypedRead.text(keys, room)
		if taken.has(key):
			continue
		taken[key] = true
		var cluster := TypedRead.dict(clusters, key)
		var held := TypedRead.arr(cluster, "rooms")
		var sites := TypedRead.arr(cluster, "cells")
		var at := held.find(room)
		if at < 0 or sites.size() != held.size() or not own_lid(cluster):
			return {}
		var own_site: Vector3i = sites[at]
		for i: int in held.size():
			var site: Vector3i = sites[i]
			if site.z == own_site.z and (held[i] not in members or held.find(held[i]) != i):
				return {}
		var edges := TypedRead.arr(cluster, "eaves")
		var caps := TypedRead.arr(cluster, "capped")
		var above := TypedRead.arr(cluster, "over")
		for i: int in held.size():
			rooms.append(str(held[i]))
			cells.append(sites[i])
			eaves.append(edges[i] if i < edges.size() else [true, true, true, true])
			capped.append(i < caps.size() and TypedRead.flag_of(caps[i]))
			over.append(TypedRead.arr_of(above[i]) if i < above.size() else [])
		var cover := TypedRead.dict(cluster, "roof")
		if roof.is_empty():
			roof = cover.duplicate()
		for way: Array in TypedRead.arr(cover, "ways"):
			if way[2] not in members:
				ways.append(way)
	if cells.is_empty():
		return {}
	roof["ways"] = ways
	var joined := {"anchor": members[0], "rooms": rooms, "cells": cells, "eaves": eaves, "capped": capped, "roof": roof,
			"house": {"rooms": members, "front": front_of(roof, cells)}}
	if over.any(func(found: Array) -> bool: return not found.is_empty()):
		joined["over"] = over
	return footprint_part(joined, range(rooms.size()))

static func planned_parts(cluster: Dictionary, owners: Dictionary, outdoors: Array[String] = []) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var rooms: Array = TypedRead.arr(cluster, "rooms")
	var roof: Dictionary = TypedRead.dict(cluster, "roof")
	if rooms.size() < 2 or not plain_roof(cluster):
		return parts
	var groups: Dictionary[String, Array] = {}
	for i: int in rooms.size():
		if rooms[i] in outdoors:
			continue
		var anchor: String = owners.get(rooms[i], "")
		if not groups.has(anchor):
			groups[anchor] = []
		var indices: Array = groups[anchor]
		indices.append(i)
	if groups.size() < 2 and outdoors.is_empty():
		return parts
	for anchor: String in groups:
		var part: Dictionary = footprint_part(cluster, groups[anchor])
		if not anchor.is_empty():
			part["anchor"] = anchor
		var cover: Dictionary = roof.duplicate()
		cover["ways"] = ways_out(roof, TypedRead.arr(part, "cells"))
		part["roof"] = cover
		part["house"] = {"rooms": part["rooms"], "front": front_of(roof, TypedRead.arr(part, "cells"))}
		parts.append(part)
	return parts

func _held() -> Dictionary:
	return catalogue.layout.buildings if catalogue != null and catalogue.layout != null else {}

func key_of(id: String) -> String:
	return _key(id) if catalogue != null and (catalogue.drawn(id) or outside_stands(catalogue, id)) else ""

func key_held(id: String) -> String:
	return _key(id) if catalogue != null and catalogue.placed(id) else ""

func belongs(id: String, key: String) -> bool:
	return _key(id) == key

func _key(id: String) -> String:
	if planned_keys.has(id):
		return planned_keys[id]
	return TypedRead.text(TypedRead.dict(_held(), "keys"), id)

func building(key: String) -> Dictionary:
	if planned_clusters.has(key):
		return planned_clusters[key]
	var held: Variant = TypedRead.dict(_held(), "clusters").get(key)
	return held if held is Dictionary else storey_part(key)

const STOREY_MARK: String = "@"
var _storey_parts: Dictionary[String, Dictionary] = {}

static func house_of(key: String) -> String:
	return key.get_slice(STOREY_MARK, 0)

static func is_wing(key: String) -> bool:
	return key.contains(STOREY_MARK)

static func wing_storey(key: String) -> int:
	return key.get_slice(STOREY_MARK, 1).to_int()

func wings_of(key: String, low: int, roof: int) -> Array[String]:
	var found: Array[String] = []
	var cluster := building(key)
	if cluster.has("shared_lid"):
		return found
	var capped := TypedRead.arr(cluster, "capped")
	var over := TypedRead.arr(cluster, "over")
	var cells := TypedRead.arr(cluster, "cells")
	for i: int in cells.size():
		var cell: Vector3i = cells[i]
		var storey: int = cell.z
		var wing: String = key + STOREY_MARK + str(storey)
		if storey < low or storey >= roof or found.has(wing):
			continue
		if i >= capped.size() or not TypedRead.flag_of(capped[i]) or (i < over.size() and not TypedRead.arr_of(over[i]).is_empty()):
			found.append(wing)
	return found

func storey_part(key: String) -> Dictionary:
	if not is_wing(key):
		return {}
	if not _storey_parts.has(key):
		var whole := building(house_of(key))
		var storey: int = wing_storey(key)
		var under: Array[bool] = []
		var over: Array = []
		var held := TypedRead.arr(whole, "over")
		var cells := TypedRead.arr(whole, "cells")
		for i: int in cells.size():
			var cell: Vector3i = cells[i]
			under.append(true)
			if cell.z == storey:
				over.append(TypedRead.arr_of(held[i]) if i < held.size() else [])
		var part := level_part(whole, storey, under)
		if not part.is_empty() and over.any(func(rooms: Array) -> bool: return not rooms.is_empty()):
			part = part.merged({"over": over})
		_storey_parts[key] = part
	return _storey_parts[key]

static func hole(map_data: MapCatalogue, frame: StringName, cell: Vector3i) -> Dictionary:
	if map_data == null or map_data.layout == null:
		return {}
	var here: Dictionary = TypedRead.dict_of(TypedRead.dict(map_data.layout.buildings, "holes").get(str(frame)))
	return TypedRead.dict_of(here.get(SpaceRead.hole_key(cell)))

func keys_among(ids: Array) -> Dictionary[String, bool]:
	var result: Dictionary[String, bool] = {}
	for id: Variant in ids:
		var key: String = key_of(str(id))
		if not key.is_empty():
			result[key] = true
	return result

func occupied(cell: Vector3i, frame: StringName = MapLayout.WORLD) -> bool:
	return not catalogue.layout.is_free(RectIndex.cell_rect(cell), frame, cell.z)

func eave_reaches(beside: Vector3i, own: Array[Vector3i], frame: StringName = MapLayout.WORLD) -> bool:
	if beside in own:
		return true
	if occupied(beside + Vector3i(0, 0, 1), frame):
		return false
	for room: String in catalogue.layout.taken_by(RectIndex.cell_rect(beside), frame, beside.z):
		if BakedRooms.flag(catalogue, room, "stops_eave"):
			return false
	return true

static func roof_flag(map_data: MapCatalogue, id: String, flag: String) -> bool:
	if map_data == null or map_data.layout == null:
		return false
	return TypedRead.flag(TypedRead.dict(cluster_of(map_data, id), "roof"), flag)

static func cluster_of(map_data: MapCatalogue, id: String) -> Dictionary:
	var held: Dictionary = map_data.layout.buildings
	var key: String = TypedRead.text(TypedRead.dict(held, "keys"), id)
	return TypedRead.dict(TypedRead.dict(held, "clusters"), key)

static func keeps_inside(map_data: MapCatalogue, id: String) -> bool:
	return roof_flag(map_data, id, "keeps_inside")

static func unwalled(map_data: MapCatalogue, id: String) -> bool:
	return roof_flag(map_data, id, "unwalled") and not resolved(map_data, "owners").has(id)

static func sky_over(map_data: MapCatalogue, id: String) -> String:
	if keeps_inside(map_data, id) or unwalled(map_data, id):
		return BakedRooms.OPEN
	return BakedRooms.look_sky(map_data, id)

static func ways_out(roof: Dictionary, from: Array) -> Array[Array]:
	var found: Array[Array] = []
	for way: Variant in roof.get("ways", []):
		if from.has(TypedRead.arr_of(way)[0]):
			found.append(way)
	return found

static func front_of(roof: Dictionary, from: Array) -> Array:
	var best: Array = []
	for way: Array in ways_out(roof, from):
		if way[3] == true:
			return way
		if best.is_empty():
			best = way
	return best

class Seen extends RefCounted:
	var top: int
	var body: String
	var map: MapCatalogue
	var sight: StoreyRead.Sight

	func _init(highest: int, room: String, known_by: MapCatalogue = null, seen_by: StoreyRead.Sight = null) -> void:
		top = highest
		body = room
		map = known_by
		sight = seen_by if seen_by != null and seen_by.body == room else StoreyRead.Sight.new(room)

	func shows(layout: MapLayout, room: String) -> bool:
		if map != null and map.discovering() and not map.drawn(room) and not BuildingIndex.outside_stands(map, room):
			return false
		if layout.frame_of(room) != layout.frame_of(body) or layout.storey_of(room) > top:
			return false
		return sight.shows(layout, room)

static func covers(cluster: Dictionary, layout: MapLayout, seen: Seen) -> Array[bool]:
	var found: Array[bool] = []
	for rooms: Array in TypedRead.arr(cluster, "over"):
		found.append(seen != null and layout != null and rooms.any(func(room: String) -> bool: return seen.shows(layout, room)))
	return found

static func under_rooms(cluster: Dictionary) -> bool:
	var capped := TypedRead.arr(cluster, "capped")
	return not capped.is_empty() and not capped.has(false)

static func on_level(cluster: Dictionary, level: int, top: int = level, layout: MapLayout = null, seen: Seen = null) -> Dictionary:
	if cluster.has("shared_lid") and TypedRead.arr(cluster, "cells").any(func(cell: Vector3i) -> bool: return cell.z == level):
		return TypedRead.dict(cluster, "shared_lid")
	var part: Dictionary = level_part(cluster, level, roofed_over(cluster, level + 1 <= top, layout, seen))
	return part if layout == null or part.is_empty() else main_footprint(part, layout)

static func roofed_over(cluster: Dictionary, next_drawn: bool, layout: MapLayout, seen: Seen) -> Array[bool]:
	var found: Array[bool] = []
	var covered := covers(cluster, layout, seen)
	var over := TypedRead.arr(cluster, "over")
	var rooms := TypedRead.arr(cluster, "rooms")
	var cells := TypedRead.arr(cluster, "cells")
	var within := TypedRead.arr(cluster, "cutaway_rooms")
	for i: int in cells.size():
		if i < over.size() and not TypedRead.arr_of(over[i]).is_empty():
			found.append(covered[i])
		elif not next_drawn or layout == null or seen == null:
			found.append(next_drawn)
		else:
			var cell: Vector3i = cells[i]
			var above: Array = layout.rooms_at(layout.space_of(str(rooms[i])), cell + Vector3i(0, 0, 1))
			found.append(above.is_empty() or above.any(func(room: Variant) -> bool:
				return room not in within and seen.shows(layout, str(room))))
	return found

static func footprint_groups(rects: Array[Rect2]) -> Array[Array]:
	var groups: Array[Array] = []
	var seen: Dictionary = {}
	for first: int in range(rects.size()):
		if seen.has(first):
			continue
		seen[first] = true
		var group: Array = [first]
		var queue: Array[int] = [first]
		while not queue.is_empty():
			var at: Rect2 = rects[queue.pop_back()].grow(MapLayout.RECT_EPSILON)
			for j: int in range(rects.size()):
				if not seen.has(j) and at.intersects(rects[j]):
					seen[j] = true
					group.append(j)
					queue.append(j)
		groups.append(group)
	return groups

static func main_footprint(cluster: Dictionary, layout: MapLayout) -> Dictionary:
	var rects: Array[Rect2] = []
	for room: Variant in cluster["rooms"]:
		rects.append(layout.rect_of(str(room)))
	var groups: Array[Array] = footprint_groups(rects)
	if groups.size() < 2:
		return cluster
	var best: Array = groups[0]
	var best_area: float = -1.0
	for group: Array in groups:
		var area: float = 0.0
		for i: int in group:
			area += rects[i].get_area()
		if area > best_area + 0.000001:
			best = group
			best_area = area
	best.sort()
	return footprint_part(cluster, best)

static func footprint_part(cluster: Dictionary, best: Array) -> Dictionary:
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	for i: int in best:
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cluster["cells"][i])
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		capped.append(i < all_capped.size() and TypedRead.flag_of(all_capped[i]))
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	var part := {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {}), "roof": cluster.get("roof", {})}
	if cluster.has("over"):
		part["over"] = best.map(func(i: int) -> Array: return TypedRead.arr_of(TypedRead.arr(cluster, "over")[i]))
	return part

static func level_part(cluster: Dictionary, level: int, covered: Array[bool]) -> Dictionary:
	if cluster.is_empty():
		return {}
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	var same_caps: bool = true
	for i: int in range(TypedRead.arr(cluster, "cells").size()):
		var cell: Vector3i = cluster["cells"][i]
		if cell.z != level:
			continue
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cell)
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		var was: bool = i < all_capped.size() and TypedRead.flag_of(all_capped[i])
		var drawn_over: bool = was and i < covered.size() and covered[i]
		capped.append(drawn_over)
		same_caps = same_caps and drawn_over == was
	if rooms.is_empty():
		return {}
	if rooms.size() == TypedRead.arr(cluster, "rooms").size():
		if same_caps:
			return cluster
		var uncovered: Dictionary = cluster.duplicate()
		uncovered["capped"] = capped
		return uncovered
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	return {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {}), "roof": cluster.get("roof", {})}
