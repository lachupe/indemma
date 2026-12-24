# tier: fast
extends "res://tests/test_support.gd"

# The elven roofs (MapRoof.build_elven_roof()): a lid over a house in one of the elven regions (a region whose
# `culture` is MapRoof.ELVEN_CULTURE, read through the overlay's region of the anchor room) is the elven covering -- grey slate with the slate grain, a
# steeper pitch, slopes that curve and turn up at a free eave, gables of pale stone, a board of pale wood along each
# gable's edge and a spire at each gable's peak -- while a house anywhere else keeps the covering it had. The elven lid
# keeps the lid's rules: nothing of it below the eave line (so its eaves stay clear of the walls), its ridge at
# base + rise, a valley between two ridges of one building at the eave line with no upturn, the board under its eaves
# reaching up under the turned-up edge after a lift, and it fades and comes back like any lid. A place that states its roofs (`elven_roof`,
# Rivendell's white tile, FEAT.407) builds its lids from its kit of roof models (MapRoof.LID_KITS): spans in the middle, gable
# ends facing out at the ridge's ends, a square over one room, the eaves past the walls, nothing below the eave line; its pavilions'
# lids from the dark wood pavilion pieces; the elven lands that state none keep the elven geometry. Synthetic: a small
# catalogue and overlay, no map. Headless: nothing is drawn.
#
#   ./run.sh --headless --script tests/elven_roof_smoke.gd

var failed: bool = false
var made_catalogue: MapCatalogue
var made_overlay: MapOverlay

func _initialize() -> void:
	call_deferred("run")

func room(id: String, area: String, position: Array) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "A House", "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": ["INDOORS"], "description": ["A quiet hall."], "area": [area]}, "exits": {}}

## The textures of a lid's pieces built from a kit (MapRoof.LID_KITS), each once, in the order they were built.
func kit_textures(lid: MapRoof) -> Array:
	var found: Array = []
	for piece: MeshInstance3D in lid.pieces:
		var material := piece.material_override as ShaderMaterial
		if lid.label_of(piece) == "Roof" and material != null and not material.get_shader_parameter("source_texture") in found:
			found.append(material.get_shader_parameter("source_texture"))
	return found

## The texture of the model in `slot` of the kit `look`.
func piece_texture(look: String, slot: String) -> Texture2D:
	var mesh: Mesh = NatureMeshes.mesh(str((MapRoof.LID_KITS[look][slot] as Dictionary)["piece"]))
	return (mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture

## What a lid's roof pieces occupy (not the board under its eaves).
func lid_box(lid: MapRoof) -> AABB:
	var box := AABB()
	for piece: MeshInstance3D in lid.pieces:
		if lid.label_of(piece) == "Roof":
			var own: AABB = piece.transform * piece.mesh.get_aabb()
			box = own if box.size == Vector3.ZERO else box.merge(own)
	return box

func baked(cluster: Dictionary) -> Dictionary:
	var made: Dictionary = cluster.duplicate()
	if not (cluster["rooms"] as Array).is_empty():
		made["roof"] = MapBuildings.roof_facts(made_catalogue, BakedFixture.baking(made_overlay), cluster["rooms"], cluster["cells"], cluster["rooms"])
	return made

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "Rivendell", [0, 0, 0]))
	catalogue.index_room(room("2", "Rivendell", [1, 0, 0]))
	catalogue.index_room(room("3", "Bree", [10, 0, 0]))
	catalogue.index_room(room("4", "Bree", [11, 0, 0]))
	catalogue.index_room(room("5", "the Grey Havens", [20, 0, 0]))
	catalogue.index_room(room("6", "the Grey Havens", [20, 1, 0]))
	var overlay := MapOverlay.new()
	overlay.data["areas"]["Rivendell"] = {"region": "rivendell"}
	overlay.data["areas"]["Bree"] = {"region": "eriador"}
	overlay.data["areas"]["the Grey Havens"] = {"region": "grey_havens"}
	overlay.data["regions"]["rivendell"] = {"culture": "elven"}
	overlay.data["regions"]["grey_havens"] = {"culture": "elven"}
	overlay.data["regions"]["eriador"] = {}
	var people: Dictionary = {}
	var baked_rows: Dictionary = {}
	for id: String in ["1", "2", "5", "6", "7", "8", "9"]:
		people[id] = ["elven", "region"]
		baked_rows[id] = {"culture": "elven"}
	PlacePeople.use_record({"rooms": people})
	BakedFixture.room_rows(catalogue, baked_rows)
	made_catalogue = catalogue
	made_overlay = overlay
	var holder_script := GDScript.new()
	holder_script.source_code = "extends Node3D\nvar catalogue: MapCatalogue\nvar overlay: MapOverlay\n"
	holder_script.reload()
	var holder: Node3D = holder_script.new()
	holder.set("catalogue", catalogue)
	holder.set("overlay", overlay)
	root.add_child(holder)
	var look: Dictionary = {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY}
	var all_free: Array = [true, true, true, true]
	check(MapRoof.is_elven(catalogue, overlay, "1") and not MapRoof.is_elven(catalogue, overlay, "3")
		and not MapRoof.is_elven(catalogue, null, "1") and not MapRoof.is_elven(catalogue, overlay, "hole:0:0:0"),
		"Rivendell is elven, Bree is not, and nothing is without an overlay or for what is not a room")

	# A house of two rooms in Rivendell, its ridge along X: two gables, two spires.
	var elven := MapRoof.new()
	elven.map_catalogue = holder.get("catalogue")
	elven.map_overlay = holder.get("overlay")
	holder.add_child(elven)
	elven.build(baked({"rooms": ["1", "2"], "cells": [Vector3i(0, 0, 0), Vector3i(1, 0, 0)], "anchor": "1", "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}), look)
	check(elven.covering == "elven", "A house in Rivendell is roofed the elven way: %s" % elven.covering)
	var steep: Vector2 = MapRoof.ELVEN["rise"]
	check(elven.rise >= steep.x - 0.001 and elven.rise <= steep.y + 0.001, "at the elven pitch: %.2f" % elven.rise)
	var names: Array[String] = []
	for piece: MeshInstance3D in elven.pieces:
		names.append(str(piece.name))
	check(names.has("Slopes") and names.has("Gables") and names.has("Trim") and not names.has("Roof"),
		"in its own slopes, gables and trim, not the kit's pieces: %s" % [names])
	var slopes: MeshInstance3D = elven.pieces[0]
	var slate := slopes.material_override as ShaderMaterial
	check(slate != null and int(slate.get_shader_parameter("detail_kind")) == Palette.DETAIL_SLATE and slate.shader == Palette.BOTH_SHADER,
		"slate grain, drawn from both faces")
	if slate != null:
		var tint: Color = slate.get_shader_parameter("tint")
		check(tint.b > tint.r and tint.b - tint.r < 0.12 and tint.get_luminance() < 0.6 and is_equal_approx(tint.a, 1.0),
			"in a muted grey-blue: %s" % tint)
	var box: AABB = slopes.transform * slopes.mesh.get_aabb()
	check(absf(box.end.y - (elven.base + elven.rise)) < 0.01, "The ridge stands at base + rise: %.2f" % box.end.y)
	check(absf(box.position.y - (elven.base + MapRoof.ELVEN_KICK)) < 0.01,
		"and a free eave's edge turns up over the eave line: %.2f over %.2f" % [box.position.y, elven.base])
	check(elven.elven_height(0.5, false) < elven.rise * 0.5 - 0.3 and elven.elven_height(0.0, false) == 0.0
		and absf(elven.elven_height(1.0, true) - elven.rise) < 0.001, "The slope curves: steep under the ridge, easing to the eave")
	var lowest: float = INF
	for piece: MeshInstance3D in elven.pieces:
		if piece == elven.fascia:
			continue
		lowest = minf(lowest, (piece.transform * piece.mesh.get_aabb()).position.y)
	check(lowest >= elven.base - 0.001, "Nothing of the lid comes below the eave line: %.2f, %.2f" % [lowest, elven.base])
	check(elven.finials.size() == 2, "A spire at each gable's peak: %d" % elven.finials.size())
	var half: float = Grid.SIZE / 2.0
	for peak: Vector3 in elven.finials:
		check(absf(peak.x) > half + 0.5 and absf(peak.x) < half * 3.0 + MapRoof.EAVE + 0.1 and absf(peak.z) < 0.01
			and absf(peak.y - (elven.base + elven.rise)) < 0.2,
			"standing at the ridge's end, past the gable: %s" % peak)
	check(elven.pieces[0].get_node_or_null("Chimney") == null, "and no chimney")
	if elven.fascia != null:
		var board: AABB = elven.fascia.transform * elven.fascia.mesh.get_aabb()
		check(board.end.y > elven.base + 0.2 and board.end.y < elven.base + MapRoof.ELVEN_KICK,
			"The board under the eaves reaches up under the turned-up edge: %.2f" % board.end.y)
		elven.seat_on(elven.base + 0.3, MapRoof.wall_height())
		board = elven.fascia.transform * elven.fascia.mesh.get_aabb()
		var lifted: AABB = elven.pieces[0].transform * elven.pieces[0].mesh.get_aabb()
		check(absf(board.end.y - (elven.base + elven.fascia_extra)) < 0.01 and board.end.y < lifted.position.y
			and board.position.y < MapRoof.wall_height(), "and still does once the lid is seated higher: %s" % board)
		check(absf(elven.finials[0].y - (elven.base + elven.rise + MapRoof.BARGE_LIFT - 0.1)) < 0.01, "the spires going with it")
	else:
		print("  skip: no fascia without the cave kit's wall height")
	var trim: MeshInstance3D = elven.pieces[names.find("Trim")]
	var wood: Material = trim.material_override
	elven.set_faded(true)
	check(trim.material_override != wood and elven.pieces[0].material_override != slate, "An elven lid in the way goes see-through")
	elven.set_faded(false)
	check(trim.material_override == wood and elven.pieces[0].material_override == slate, "and comes back")
	elven.take_off(true)
	check(not elven.visible, "and comes off over whoever is inside")
	var shade: Node3D = elven.lid_shade
	check(shade != null and shade.visible and shade.get_parent() == elven.get_parent() and shade.transform == elven.transform,
		"but its shade stays beside it, where it stood")
	var shading: int = 0
	var seen: int = 0
	if shade != null:
		for twin: MeshInstance3D in shade.find_children("*", "MeshInstance3D", true, false):
			shading += int(twin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
			seen += int(twin.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	check(shading > 0 and seen == 0 and shading == elven.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible).size(),
		"every piece of the lid keeps the sun off the floor without being drawn: %d, %d drawn" % [shading, seen])
	elven.take_off(false)
	check(not shade.visible, "and the shade goes when the lid stands again")
	var again := MapRoof.new()
	again.map_catalogue = holder.get("catalogue")
	again.map_overlay = holder.get("overlay")
	holder.add_child(again)
	again.build(baked({"rooms": ["1", "2"], "cells": [Vector3i(0, 0, 0), Vector3i(1, 0, 0)], "anchor": "1", "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}), look)
	check(again.covering == "elven" and is_equal_approx(again.rise, elven.rise) and again.pieces[0].material_override == slate,
		"The same house gets the same roof every time, in a shared material")

	# Two rooms side by side across the ridge, in the Grey Havens: two ridges, their slopes meeting in a valley at the
	# eave line with no upturn there, and four spires; the ridge along map north puts the spires north and south.
	var havens := MapRoof.new()
	havens.map_catalogue = holder.get("catalogue")
	havens.map_overlay = holder.get("overlay")
	holder.add_child(havens)
	havens.build(baked({"rooms": ["5", "6"], "cells": [Vector3i(20, 0, 0), Vector3i(20, 1, 0)], "anchor": "5", "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}), look)
	check(havens.covering == "elven" and havens.finials.size() == 4, "Two ridges side by side: %d spires" % havens.finials.size())
	var valley: AABB = havens.pieces[0].transform * havens.pieces[0].mesh.get_aabb()
	check(absf(valley.position.y - havens.base) < 0.01, "meeting in a valley at the eave line: %.2f" % valley.position.y)
	var north := MapRoof.new()
	north.map_catalogue = holder.get("catalogue")
	north.map_overlay = holder.get("overlay")
	holder.add_child(north)
	north.build(baked({"rooms": ["5"], "cells": [Vector3i(20, 0, 0)], "anchor": "5", "ridge_x": false,
		"capped": [false], "eaves": [all_free]}), look)
	var along_north: bool = north.finials.size() == 2
	for peak: Vector3 in north.finials:
		along_north = along_north and absf(peak.x) < 0.01 and absf(peak.z) > half
	check(along_north, "A ridge along map north has its spires at its north and south ends: %s" % [north.finials])
	# No room for an eave on the east (the house next door): the slopes stop at the gable there, with no spire past it.
	var tight := MapRoof.new()
	tight.map_catalogue = holder.get("catalogue")
	tight.map_overlay = holder.get("overlay")
	holder.add_child(tight)
	tight.build(baked({"rooms": ["5"], "cells": [Vector3i(20, 0, 0)], "anchor": "5", "ridge_x": true,
		"capped": [false], "eaves": [[true, true, false, true]]}), look)
	var east: float = -INF
	for peak: Vector3 in tight.finials:
		east = maxf(east, peak.x)
	var tight_box: AABB = tight.pieces[0].transform * tight.pieces[0].mesh.get_aabb()
	check(tight_box.end.x < half + 0.01 and east < half, "Where no eave reaches out, the lid stops at the boundary: %.2f, %.2f"
		% [tight_box.end.x, east])

	# A place of the elven lands that states its roofs (`elven_roof`, MapRoof.ELVEN_LOOKS; Rivendell's white tile, the user, 2026-11-29):
	# a house there is built from its kit of roof models (MapRoof.LID_KITS), a pavilion's lid there from the dark wood pavilion pieces.
	catalogue.index_room(room("7", "Tiled Vale", [30, 0, 0]))
	catalogue.index_room(room("8", "Tiled Vale", [31, 0, 0]))
	var pavilion_room: Dictionary = room("9", "Tiled Vale", [40, 0, 0])
	pavilion_room["name"] = "White Platform with a Pavilion"
	catalogue.index_room(pavilion_room)
	overlay.data["areas"]["Tiled Vale"] = {"region": "tiled_vale"}
	overlay.data["regions"]["tiled_vale"] = {"culture": "elven", "elven_roof": "white_tile"}
	check(OverlaySchema.valid_value("elven_roof", "white_tile") and not OverlaySchema.valid_value("elven_roof", "gold"),
		"A place may state white tile for its elven roofs, and nothing the roofs cannot draw")
	var tiled := MapRoof.new()
	tiled.map_catalogue = holder.get("catalogue")
	tiled.map_overlay = holder.get("overlay")
	holder.add_child(tiled)
	tiled.build(baked({"rooms": ["7", "8"], "cells": [Vector3i(30, 0, 0), Vector3i(31, 0, 0)], "anchor": "7", "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}), look)
	var kit_here: bool = true
	for look_name: String in ["white_tile", "dark_wood"]:
		for slot: String in ["span", "end", "single"]:
			kit_here = kit_here and NatureMeshes.mesh(str((MapRoof.LID_KITS[look_name][slot] as Dictionary)["piece"])) != null
	check(tiled.covering == "elven" and tiled.elven_look == "white_tile", "A house where the place states white tile is elven, in white tile: %s, %s"
		% [tiled.covering, tiled.elven_look])
	if not kit_here:
		print("  skip: Rivendell's roof kit is not installed (the store); its lids are the elven geometry in tile")
		check(tiled.kit == "" and tiled.finials.size() == 2, "Without the kit, the elven lid in tile, with its spires")
	else:
		# Built from the kit's pieces (MapRoof.LID_KITS): its ends from the gable end, drawn in the model's own texture.
		check(tiled.kit == "white_tile" and kit_textures(tiled) == [piece_texture("white_tile", "end")],
			"A house of two rooms there is built from the kit's gable ends: %s" % tiled.kit)
		check(tiled.finials.is_empty(), "with no spire of the elven geometry: the model has its own")
		var tiled_box: AABB = lid_box(tiled)
		var half_size: float = Grid.SIZE / 2.0
		check(absf(tiled_box.position.y - tiled.base) < 0.01 and tiled_box.end.y > tiled.base + tiled.rise,
			"from the eave line up past its ridge (its spires): %s, base %.2f, rise %.2f" % [tiled_box, tiled.base, tiled.rise])
		check(absf(tiled_box.position.x + half_size + MapRoof.EAVE) < 0.02 and absf(tiled_box.end.x - (3.0 * half_size + MapRoof.EAVE)) < 0.02
			and absf(tiled_box.position.z + half_size + MapRoof.EAVE) < 0.02 and absf(tiled_box.end.z - (half_size + MapRoof.EAVE)) < 0.02,
			"its eaves reaching past the walls on every free side: %s" % tiled_box)
		# Each gable faces out: what rises over the ridge (the spire at a gable's peak) stands past the middle of its own cell, outwards.
		var spires: Array[float] = []
		for piece: MeshInstance3D in tiled.pieces:
			if tiled.label_of(piece) != "Roof":
				continue
			for vertex: Vector3 in (piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if (piece.transform * vertex).y > tiled.base + tiled.rise + 0.3:
					spires.append((piece.transform * vertex).x)
		var outwards: bool = not spires.is_empty() and spires.min() < -half_size * 0.5 and spires.max() > 3.0 * half_size - half_size * 0.5
		for x: float in spires:
			outwards = outwards and (x < -half_size * 0.5 or x > 3.0 * half_size - half_size * 0.5)
		check(outwards, "each gable faces out, its spire at the building's end: %d points from %.1f to %.1f" % [spires.size(),
			spires.min() if not spires.is_empty() else 0.0, spires.max() if not spires.is_empty() else 0.0])
		if tiled.fascia != null:
			check(tiled.fascia_extra == 0.0, "the board under its eaves up to the eave line, the model's eave having no upturn")
		# A building of three rooms in a row: its middle from the span; one room: the single piece.
		catalogue.index_room(room("10", "Tiled Vale", [32, 0, 0]))
		var long := MapRoof.new()
		long.map_catalogue = holder.get("catalogue")
		long.map_overlay = holder.get("overlay")
		holder.add_child(long)
		long.build(baked({"rooms": ["7", "8", "10"], "cells": [Vector3i(30, 0, 0), Vector3i(31, 0, 0), Vector3i(32, 0, 0)], "anchor": "7",
			"ridge_x": true, "capped": [false, false, false], "eaves": [all_free, all_free, all_free]}), look)
		var long_textures: Array = kit_textures(long)
		check(long_textures.size() == 2 and piece_texture("white_tile", "span") in long_textures and piece_texture("white_tile", "end") in long_textures,
			"Three rooms in a row: the middle from the span, the ends from the gable ends")
		var lone := MapRoof.new()
		lone.map_catalogue = holder.get("catalogue")
		lone.map_overlay = holder.get("overlay")
		holder.add_child(lone)
		lone.build(baked({"rooms": ["7"], "cells": [Vector3i(30, 0, 0)], "anchor": "7", "ridge_x": false, "capped": [false], "eaves": [all_free]}), look)
		check(kit_textures(lone) == [piece_texture("white_tile", "single")], "One room: the square roof")
		var own := tiled.pieces[0].material_override as ShaderMaterial
		check(own != null and int(own.get_shader_parameter("detail_kind")) == Palette.DETAIL_NONE
			and absf(float(own.get_shader_parameter("saturation")) - float(MapRoof.LID_KITS["white_tile"]["saturation"])) < 0.001,
			"in the model's own colours, no grain of a covering laid over them")
		tiled.set_faded(true)
		check(tiled.pieces[0].material_override != own, "A kit's lid in the way goes see-through")
		tiled.set_faded(false)
		check(tiled.pieces[0].material_override == own, "and comes back")
	var wooden := MapRoof.new()
	wooden.map_catalogue = holder.get("catalogue")
	wooden.map_overlay = holder.get("overlay")
	holder.add_child(wooden)
	wooden.build(baked({"rooms": ["9"], "cells": [Vector3i(40, 0, 0)], "anchor": "9", "ridge_x": true,
		"capped": [false], "eaves": [all_free]}), look)
	check(wooden.elven_look == MapRoof.PAVILION_LOOK, "and a pavilion there is roofed in dark wood: %s" % wooden.elven_look)
	if kit_here:
		check(wooden.kit == "dark_wood" and kit_textures(wooden) == [piece_texture("dark_wood", "single")],
			"from the pavilion's square roof: %s" % wooden.kit)
		var pavilion_two: Dictionary = room("14", "Tiled Vale", [41, 0, 0])
		pavilion_two["name"] = "A Pavilion by the River"
		catalogue.index_room(pavilion_two)
		var hall := MapRoof.new()
		hall.map_catalogue = holder.get("catalogue")
		hall.map_overlay = holder.get("overlay")
		holder.add_child(hall)
		hall.build(baked({"rooms": ["9", "14"], "cells": [Vector3i(40, 0, 0), Vector3i(41, 0, 0)], "anchor": "9", "ridge_x": true,
			"capped": [false, false], "eaves": [all_free, all_free]}), look)
		var hall_box: AABB = lid_box(hall)
		check(hall.kit == "dark_wood" and kit_textures(hall) == [piece_texture("dark_wood", "span")]
			and absf(hall_box.position.y - hall.base) < 0.01 and absf(hall_box.end.y - (hall.base + hall.rise)) < 0.2,
			"a longer one from the pavilion span, levelled from the eave line to its ridge: %s" % hall_box)
	check(elven.kit == "" and havens.kit == "", "The elven lands with no stated roof keep the elven geometry, not a kit")
	check(elven.elven_look == "" and havens.elven_look == "", "Where no roof is stated, the elven lands keep the grey slate")

	# A house in Bree keeps the covering it had.
	var bree := MapRoof.new()
	bree.map_catalogue = holder.get("catalogue")
	bree.map_overlay = holder.get("overlay")
	holder.add_child(bree)
	bree.build(baked({"rooms": ["3", "4"], "cells": [Vector3i(10, 0, 0), Vector3i(11, 0, 0)], "anchor": "3", "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}), look)
	var bree_names: Array[String] = []
	for piece: MeshInstance3D in bree.pieces:
		bree_names.append(str(piece.name))
	check(bree.kit == ("town" if NatureMeshes.mesh("roof_gable") != null else ""), "A house in Bree is built from the town kit: %s" % bree.kit)
	check(MapRoof.COVERINGS.has(bree.covering) and bree.finials.is_empty() and not bree_names.has("Trim"),
		"A house in Bree keeps its %s, with no elven trim: %s" % [bree.covering, bree_names])
	var bree_box: AABB = bree.pieces[0].transform * bree.pieces[0].mesh.get_aabb()
	check(absf(bree_box.position.y - bree.base) < 0.01 and absf(bree_box.end.y - (bree.base + bree.rise)) < 0.01,
		"its lid from the eave line to its ridge as before")
	if bree.fascia != null:
		check(bree.fascia_extra == 0.0, "and its eave board stops at the eave line")
	# A house whose rooms the map gives no area (an instance's inner rooms: Naril's Chambers in Rivendell) is in the place of the rooms
	# about it, through its exits: the elven lid in the place's tile where that place is elven, the kit's where it is not.
	for pair: Array in [["11", "7", true], ["12", "3", false]]:
		var bare: Dictionary = room(str(pair[0]), "", [60 + int(pair[0]), 0, 0])
		(bare["fields"] as Dictionary).erase("area")
		bare["exits"] = {"east": {"flags": ["EXIT"], "outgoing": [str(pair[1])], "incoming": []}}
		catalogue.index_room(bare)
		var inner := MapRoof.new()
		inner.map_catalogue = holder.get("catalogue")
		inner.map_overlay = holder.get("overlay")
		holder.add_child(inner)
		inner.build(baked({"rooms": [str(pair[0])], "cells": [Vector3i(60 + int(pair[0]), 0, 0)], "anchor": str(pair[0]), "ridge_x": true,
			"capped": [false], "eaves": [all_free]}), look)
		check((inner.covering == "elven") == bool(pair[2]) and (inner.elven_look == "white_tile") == bool(pair[2]),
			"A house with no area beside room %s: elven in tile is %s: %s, %s" % [pair[1], pair[2], inner.covering, inner.elven_look])
	check(MapRoof.place_of({"anchor": "hole:50:0:0", "place": ""}, catalogue) == "", "A hole's lid with no room beside it has no place")
	for given: Array in [["3", "7"], ["7"], ["3"], ["no-such-room"]]:
		var flank: Array[String] = []
		flank.assign(given)
		var hole := MapRoof.new()
		hole.map_catalogue = holder.get("catalogue")
		hole.map_overlay = holder.get("overlay")
		holder.add_child(hole)
		var cell := Vector3i(50, 0, 0)
		var record: Dictionary = MapBuildings.hole_record(catalogue, BakedFixture.baking(overlay), cell, flank)
		hole.build({"rooms": [], "cells": [cell], "anchor": SpaceRead.hole_key(cell), "place": MapRoof.flank_place(catalogue, overlay, record["flanking"]),
			"roof": record["roof"], "ridge_x": true, "capped": [false], "eaves": [all_free]}, look)
		var wanted: bool = flank.has("7")
		check((hole.covering == "elven") == wanted and (hole.elven_look == "white_tile") == wanted,
			"A mass in a hole flanked by %s is %s: %s, %s" % [flank, "elven in tile" if wanted else "not elven", hole.covering, hole.elven_look])
	check(not "elven" in MapRoof.COVERINGS, "The elven covering is not among those a town model picks from")
	holder.queue_free()
	await process_frame
	PlacePeople.reset()
	print("elven_roof_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
