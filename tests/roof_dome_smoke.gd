# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func roof_over(domes: Array, covered: Array) -> MapRoof:
	var roof := MapRoof.new()
	roof.rooms.assign(["1", "2"])
	roof.cells.assign([Vector3i(0, 0, 0), Vector3i(1, 0, 0)])
	roof.roof_facts = {"domes": domes}
	roof.add_domes(covered, Vector3i(0, 0, 0), {})
	return roof

func piece(roof: MapRoof, label: String) -> MeshInstance3D:
	for one: MeshInstance3D in roof.pieces:
		if roof.label_of(one) == label:
			return one
	return null

func make_room(id: String, cell: Array, area: String) -> Dictionary:
	return {
		"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": cell,
		"fields": {"terrain": ["INDOORS"], "area": [area], "description": ["Stone walls."], "sundeath": ["NO_SUNDEATH"]},
		"exits": {},
	}

func build_cluster(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array, cells: Array, roof_facts: Dictionary = {}, culture: String = "") -> MapRoof:
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	root.add_child(roof)
	var eaves: Array = []
	for _i: int in range(cells.size()):
		eaves.append([true, true, true, true])
	var cluster: Dictionary = {
		"anchor": str(rooms[0]), "rooms": rooms, "cells": cells, "eaves": eaves,
		"ridge_x": true, "roof": roof_facts, "culture": culture,
	}
	roof.build(cluster, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
	return roof

func check_stone_surfaces(roof: MapRoof) -> void:
	for faded: bool in [false, true, false]:
		roof.set_faded(faded)
		for label: String in ["StoneRoof", "StoneDeck", "Fascia"]:
			var one: MeshInstance3D = piece(roof, label)
			if one == null:
				check(label == "Fascia" and (MapRoof.wall_height() <= 0.0 or roof.base - MapRoof.wall_height() < MapRoof.FASCIA_MIN),
					"the stone roof has its %s" % label)
				continue
			var worn := one.material_override as ShaderMaterial
			check(worn != null and worn.shader == HouseScans.RELIEF_SHADER
				and worn.get_shader_parameter("albedo_height") != null
				and int(worn.get_shader_parameter("layer")) == HouseScans.material_layer(StoneRoof.KIND),
				"%s of the flat stone roof is drawn with the scanned stone (in the way: %s)" % [label, faded])
			check(worn != null and (worn.get_shader_parameter("house_cutaway") == true) == faded,
				"%s opens round the figure only when it is in the way (in the way: %s)" % [label, faded])
	for label: String in ["StoneRoof", "StoneDeck", "Fascia"]:
		var one: MeshInstance3D = piece(roof, label)
		if one != null:
			check(front_faces_match_normals(one.mesh), "%s shows its front face where its normal points" % label)

func check_slab_edge(roof: MapRoof) -> void:
	var one: Array[Vector3i] = [Vector3i.ZERO]
	var both: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true, Vector3i(1, 0, 0): true}
	var reach: Dictionary[Vector3i, Array] = {Vector3i.ZERO: [true, true, true, true]}
	var held: int = roof.pieces.size()
	StoneRoof.build(roof, one, both, reach, Vector3i.ZERO, {"tint": Palette.COUNTRY})
	var arrays: Array = GpuReadback.arrays(roof.pieces[held + 1].mesh, 0)
	var closed: bool = false
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
		closed = closed or absf(normal.y) < 0.1
	check(closed, "the deck's edge is closed beside a cell of the lid that is drawn as something else")

func front_faces_match_normals(mesh: Mesh) -> bool:
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for at: int in range(0, points.size(), 3):
		if (points[at + 1] - points[at]).cross(points[at + 2] - points[at]).dot(normals[at]) >= 0.0:
			return false
	return not points.is_empty()

func run() -> void:
	for words: String in ["Domed Chamber . The chamber is covered with a low ornamented dome.",
			"far above it in the domed roof of the hall there is a louver", "The ceiling is a great dome, decorated with frescoes",
			"The roof is high and shaped like a dome"]:
		check(DomeRule.says_dome(words), "a room whose own words call its roof a dome is domed: %s" % words)
	for words: String in ["You can see the dome of the sky above you", "its dome-like ceiling lost in the dark",
			"The great dome of the tower rises to the north", "A small hill shaped like a dome", ""]:
		check(not DomeRule.says_dome(words), "words that name a dome elsewhere make no dome: %s" % words)
	var both: Array = [Vector3i(0, 0, 0), Vector3i(1, 0, 0)]
	var roof: MapRoof = roof_over(["2"], both)
	var cap: MeshInstance3D = piece(roof, "Dome")
	var drum: MeshInstance3D = piece(roof, "DomeDrum")
	check(cap != null and drum != null, "a domed room's roof carries a drum and a dome")
	if cap != null and drum != null:
		var ridge: float = roof.base + roof.rise
		var whole: AABB = cap.mesh.get_aabb().merge(drum.mesh.get_aabb())
		var half: float = Grid.SIZE * 0.5
		check(whole.position.x >= Grid.SIZE - half - 0.001 and whole.end.x <= Grid.SIZE + half + 0.001
			and whole.position.z >= -half - 0.001 and whole.end.z <= half + 0.001,
			"the dome stands inside its own room's footprint: %s" % whole)
		check(is_equal_approx(drum.mesh.get_aabb().position.y, roof.base), "its drum rises from the eaves: %.2f" % drum.mesh.get_aabb().position.y)
		check(cap.mesh.get_aabb().position.y > ridge and cap.mesh.get_aabb().end.y > cap.mesh.get_aabb().position.y + 1.0,
			"its dome springs over the ridge (%.2f) and rises: %s" % [ridge, cap.mesh.get_aabb()])
	roof.free()
	roof = roof_over([], both)
	check(piece(roof, "Dome") == null and piece(roof, "DomeDrum") == null, "a roof with no domed room has no dome")
	roof.free()
	roof = roof_over(["2"], [Vector3i(0, 0, 0)])
	check(piece(roof, "Dome") == null, "a domed room this roof does not cover gets no dome from it")
	roof.free()

	var catalogue := MapCatalogue.new()
	catalogue.index_room(make_room("10", [0, 0, 0], "the Old East Road"))
	catalogue.index_room(make_room("11", [1, 0, 0], "the Old East Road"))
	catalogue.index_room(make_room("20", [5, 0, 0], "Bree"))
	catalogue.index_room(make_room("30", [10, 0, 0], "Rivendell"))
	check_eq(BakedFixture.ways(catalogue), "", "the made-up map's ways are baked")
	BakedFixture.room_rows(catalogue, {})
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	overlay.data["rooms"]["10"] = {"materials": {"roof": "stone"}}
	overlay.data["rooms"]["11"] = {"materials": {"roof": "stone"}}
	overlay.data["rooms"]["20"] = {"materials": {"roof": "timber"}}
	overlay.data["rooms"]["30"] = {"materials": {"roof": "stone"}}

	var temple: MapRoof = build_cluster(catalogue, overlay, ["10", "11"], [Vector3i(0, 0, 0), Vector3i(1, 0, 0)], {"domes": ["10"]})
	check(temple.covering == "stone", "stone-roofed temple chooses stone covering, not house thatch/shingles: %s" % temple.covering)
	check(temple.lid_kit().is_empty(), "stone-roofed temple never uses the town house kit: %s" % temple.lid_kit())
	check(piece(temple, "StoneRoof") != null and piece(temple, "StoneDeck") != null, "stone-roofed temple builds stone parapet and deck")
	check(piece(temple, "Roof") == null, "stone-roofed temple does not build normal town house kit pieces")
	check(piece(temple, "Dome") != null and piece(temple, "DomeDrum") != null, "build() draws domes on a domed stone temple")
	var parapet: MeshInstance3D = piece(temple, "StoneRoof")
	if parapet != null:
		var box: AABB = parapet.mesh.get_aabb()
		check(is_equal_approx(box.position.y, temple.base) and is_equal_approx(box.end.y, temple.base + temple.rise),
			"stone parapet spans base to base + rise: %s" % box)
	check_stone_surfaces(temple)
	check_slab_edge(temple)
	var before_y: float = temple.base
	temple.seat_on(before_y + 0.5, before_y - 0.5)
	check(is_equal_approx(temple.base, before_y + 0.5), "stone roof seats cleanly on wall height")
	temple.free()

	var house: MapRoof = build_cluster(catalogue, overlay, ["20"], [Vector3i(5, 0, 0)])
	check(house.covering in MapRoof.COVERINGS, "timber house keeps normal house covering: %s" % house.covering)
	check(house.lid_kit() == "town", "timber house keeps town kit: %s" % house.lid_kit())
	house.free()

	var elven: MapRoof = build_cluster(catalogue, overlay, ["30"], [Vector3i(10, 0, 0)], {}, "elven")
	check(elven.covering == "elven", "elven culture keeps elven roof even with stone roof material: %s" % elven.covering)
	elven.free()

	var smial: MapRoof = build_cluster(catalogue, overlay, ["10"], [Vector3i(0, 0, 0)], {"smial": true})
	check(smial.covering == "turf", "smial keeps turf roof even with stone roof material: %s" % smial.covering)
	smial.free()

	var stepped: MapRoof = build_cluster(catalogue, overlay, ["10", "11"], [Vector3i(0, 0, 0), Vector3i(1, 0, 1)])
	var stepped_deck: MeshInstance3D = piece(stepped, "StoneDeck")
	var stepped_parapet: MeshInstance3D = piece(stepped, "StoneRoof")
	check(stepped_deck != null and stepped_parapet != null, "stepped multi-storey stone roof builds deck and parapet")
	if stepped_deck != null and stepped_parapet != null:
		var deck_box: AABB = stepped_deck.mesh.get_aabb()
		var expected_top: float = stepped.base + Grid.LEVEL_HEIGHT + MapRoof.STONE_DECK_HEIGHT
		check(is_equal_approx(deck_box.end.y, expected_top),
			"stepped stone deck follows upper cell's storey height (expected %.2f, got %.2f)" % [expected_top, deck_box.end.y])
		check(is_equal_approx(stepped_parapet.mesh.get_aabb().end.y, stepped.base + Grid.LEVEL_HEIGHT + stepped.rise),
			"stepped stone parapet follows upper cell's storey height: %s" % stepped_parapet.mesh.get_aabb())
	stepped.free()

	print("Roof dome smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
