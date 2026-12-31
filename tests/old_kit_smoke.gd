# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const UNLISTED := "no old place is asked for that is not on the list: %s"

var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces
var buildings := BuildingIndex.new()

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	check(OldKit.shipped(map), "the shipped map is held against the list")
	var ways: BakedEdges = BakedEdges.of(map)
	pieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		skip("the checkout has no side_pieces.bin")
		return
	pieces.use_shells(TileStore.of(map))
	check(not pieces.shells().owned.is_empty(), "the walls the cave shell takes over are left to it, as in the game")
	var plans := HouseKitCrown.wall_plans(map)
	buildings.configure(map, plans, SideKitDraw.site_facts)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	check_whole_plans(plans)
	check_walls()
	await check_roofs()
	await check_fronts()
	check(OldKit.refused(map).is_empty(), UNLISTED % ", ".join(OldKit.refused(map).keys()))
	check_refusal()
	end_test(0)

func check_whole_plans(plans: Dictionary) -> void:
	var crowns := BuildingIndex.resolved(map, "crowns")
	for room: String in WholeHouse.all_rooms():
		var plan := TypedRead.dict(plans, room)
		check(crowns.has(room) and WholeHouse.is_whole(plan), "room %s: the game takes the plan of its whole house" % room)
		var replaced: Array[String] = [OldKit.WALLS, OldKit.ROOFS]
		if not TypedRead.flag(plan, BuildingIndex.UNDER):
			replaced.append(OldKit.FRONTS)
		for drawer: String in replaced:
			check(not OldKit.listed(room, drawer), "room %s: a whole house has no older %s behind it" % [room, drawer])

func groups_of(tile: Vector4i) -> Dictionary:
	var span := pieces.span_of_tile(tile)
	var groups: Dictionary[String, Dictionary] = {}
	for row: int in range(span.x, span.x + span.y):
		var mesh := pieces.meshes[pieces.data.decode_u16(row * SidePieces.RECORD + SidePieces.MESH_AT)]
		var edge := pieces.edge_of_row(row)
		if not SideKitDraw.is_kit(mesh) or pieces.shell_wall_of(pieces.edge_index[edge], pieces.data[row * SidePieces.RECORD + 1] & SidePieces.ROLE_MASK):
			continue
		if not groups.has(edge):
			groups[edge] = {}
		groups[edge][mesh] = [mesh]
	return groups

func check_walls() -> void:
	var finishes := BuildingIndex.resolved(map, "finishes")
	var tiles: Array[Vector4i] = []
	for tile: Vector2i in pieces.tiles:
		tiles.append(Vector4i(0, 0, tile.x, tile.y))
	tiles.append_array(pieces.frame_tiles.keys())
	var seen := 0
	for tile: Vector4i in tiles:
		var groups := groups_of(tile)
		for edge: String in groups:
			seen += 1
			if WholeHouse.faces_on(edge, finishes).is_empty():
				OldKit.wall_stands(map, edge, TypedRead.dict(groups, edge), pieces.kit_meshes)
	check(seen > 1000, "the walls of the shipped world are read: %d" % seen)

func check_roofs() -> void:
	var keys: Dictionary[String, bool] = {}
	for room: String in map.room_table.ids():
		var key := buildings.key_held(room)
		if not key.is_empty():
			keys[key] = true
	var built := 0
	for key: String in keys:
		var levels: Dictionary[int, bool] = {}
		for cell: Vector3i in TypedRead.arr(buildings.building(key), "cells"):
			levels[cell.z] = true
		for level: int in levels:
			var cluster := BuildingIndex.on_level(buildings.building(key), level, level, map.layout)
			if cluster.is_empty() or BuildingIndex.unwalled(map, TypedRead.text(cluster, "anchor")) or BridgeModel.roofs_itself(map, TypedRead.arr(cluster, "rooms")):
				continue
			var roof := MapRoof.new()
			roof.map_catalogue = map
			roof.map_overlay = overlay
			root.add_child(roof)
			roof.build(cluster, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
			roof.free()
			built += 1
			if built % 50 == 0:
				await process_frame
	check(built > 100, "the roofs of the shipped world are built: %d" % built)

func check_fronts() -> void:
	var built := 0
	for id: StringName in SpaceRead.space_ids(map.layout):
		var record := map.layout.space(id)
		var parent := StringName(str(record.get("parent", MapLayout.WORLD)))
		for way: Dictionary in map.layout.portals_of(id):
			var front := TypedRead.flag(way, "front")
			if TypedRead.text(record, "outside") == "none" if front else TypedRead.text(way, "look") != "model" or not str(way["dir"]) in MapLayout.HORIZONTAL:
				continue
			var made := LocalSpaceRoot.new()
			root.add_child(made)
			if front:
				made.configure(map, overlay, id, buildings, Vector3i.ZERO, parent)
			else:
				made.configure_portal(map, overlay, way, buildings, Vector3i.ZERO, parent)
			made.free()
			built += 1
			if built % 50 == 0:
				await process_frame
	check(built > 100, "the ways in of the shipped world are built: %d" % built)
	var ways := BakedEdges.of(map)
	for room: String in map.room_table.ids():
		for side: int in Grid.SIDES.size():
			var look := PlaceFronts.look_at(map, ways.record_at(room, side), room, side)
			if look in OldKit.BUILT_ICONS:
				OldKit.front_stands(map, StringName(TypedRead.text(PlaceFronts.space_across(map, room, side), "id")))

func check_refusal() -> void:
	var room: String = WholeHouse.all_rooms().keys()[0]
	map.derived_drop(OldKit.TOLD)
	check(not OldKit.stands(map, [room], OldKit.ROOFS), "room %s is not on the list: no older roof is drawn" % room)
	check(OldKit.refused(map).has(room + ":" + OldKit.ROOFS), "and the refusal is told")
	var panel: String = pieces.kit_meshes.keys()[0]
	for side: int in Grid.SIDES.size():
		for edge: String in pieces.keys_along(BakedEdges.of(map), map.layout, room, side):
			check(not OldKit.wall_stands(map, edge, {panel: [panel]}, pieces.kit_meshes), "%s: no older panel stands for a whole house, whatever its neighbour" % edge)
			check(OldKit.wall_stands(map, edge, {}, pieces.kit_meshes), "%s: a side with no older panel is let be" % edge)
	map.derived_drop(OldKit.TOLD)
