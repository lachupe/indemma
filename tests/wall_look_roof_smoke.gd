# tier: fast
extends "res://tests/test_support.gd"

# The older lid over a group of rooms follows what its walls are (MapRoof.cover_from_walls()): cloth or leather walls
# wear a plain tent of that cloth, in the walls' own material and tint, with no gable boards, spires or chimney, in an
# elven place too; its cloth sags and folds between poles but keeps its edge on the walls' tops and ends at every cell
# border in one profile, so that neighbouring tents meet; an elven house of log walls that states no elven roof wears thatch. Every other group, a mixed one
# among them, keeps the covering and the rise it has when its walls are not known. Synthetic: a small catalogue and
# overlay, no map. Headless: nothing is drawn.
#
#   ./run.sh --headless --script tests/wall_look_roof_smoke.gd

const CANVAS_HOUSE: Array[String] = ["1", "2"]
const ELVEN_HIDE: Array[String] = ["3", "4"]
const ELVEN_CABIN: Array[String] = ["5", "6"]
const STATED_CABIN: Array[String] = ["7", "8"]
const MIXED_HOUSE: Array[String] = ["9", "10"]
const MANNISH_CABIN: Array[String] = ["11", "12"]
const ELVEN_MIXED: Array[String] = ["13", "14"]
const NEXT_TENT: Array[String] = ["15", "16"]
const MOST_TRIANGLES: int = 450
const ELVEN_ROOMS: Array[String] = ["3", "4", "5", "6", "7", "8", "13", "14"]

var failed: bool = false
var made_catalogue: MapCatalogue
var made_overlay: MapOverlay
var holder: Node3D

func _initialize() -> void:
	call_deferred("run")

func rows(walls: Dictionary) -> Dictionary:
	var made: Dictionary = {}
	for id: String in made_catalogue.room_table.ids():
		var row: Dictionary = {}
		if id in ELVEN_ROOMS:
			row["culture"] = "elven"
		if walls.has(id):
			row["wall_look"] = walls[id]
		made[id] = row
	return made

func lid(rooms: Array[String], stated: String = "", first: int = 0) -> MapRoof:
	var cells: Array[Vector3i] = [Vector3i(first, 0, 0), Vector3i(first + 1, 0, 0)]
	var all_free: Array = [true, true, true, true]
	var cluster: Dictionary = {"rooms": rooms, "cells": cells, "anchor": rooms[0], "ridge_x": true,
		"capped": [false, false], "eaves": [all_free, all_free]}
	cluster["roof"] = MapBuildings.roof_facts(made_catalogue, BakedFixture.baking(made_overlay), rooms, cells, rooms)
	if not stated.is_empty():
		cluster["roof"]["elven_roof"] = stated
	var roof := MapRoof.new()
	roof.map_catalogue = made_catalogue
	roof.map_overlay = made_overlay
	holder.add_child(roof)
	roof.build(cluster, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY,
		"gable": Color.GRAY})
	return roof

func labels(roof: MapRoof) -> Array[String]:
	var found: Array[String] = []
	for piece: MeshInstance3D in roof.pieces:
		found.append(roof.label_of(piece))
	return found

func check_tent(roof: MapRoof, look: String, colour: Color) -> void:
	check(roof.covering == MapRoof.CLOTH_COVERING and roof.elven_look.is_empty() and roof.kit.is_empty(),
		"Rooms walled in %s wear a cloth lid: %s %s %s" % [look, roof.covering, roof.elven_look, roof.kit])
	check(is_equal_approx(roof.rise, MapRoof.CLOTH_RISE), "at the one pitch of all cloth: %.2f" % roof.rise)
	check(labels(roof) == ["Slopes", "Gables"], "two slopes and two gables, no boards: %s" % [labels(roof)])
	check(roof.finials.is_empty() and roof.fascia == null, "no spires and no board under the eaves")
	if roof.pieces.is_empty():
		return
	check(roof.pieces[0].get_node_or_null("Chimney") == null, "and no chimney")
	var worn := roof.pieces[0].material_override as ShaderMaterial
	var wall: ShaderMaterial = WallPieces.material(look, Palette.COUNTRY, Palette.SATURATION)
	check(worn != null and worn.shader == Palette.BOTH_SHADER
		and worn.get_shader_parameter("tint") == wall.get_shader_parameter("tint")
		and worn.get_shader_parameter("detail_kind") == wall.get_shader_parameter("detail_kind"),
		"in the tint and surface of the %s walls" % look)
	var painted: PackedColorArray = roof.pieces[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	check(wears(painted, WallPieces.toned(colour, WallPieces.CLOTH_TONE))
		and wears(painted, WallPieces.toned(colour, WallPieces.CLOTH_SEAM)),
		"and in the walls' %s colour, with darker seams" % look)
	check_shape(roof)

func wears(painted: PackedColorArray, wanted: Color) -> bool:
	for worn: Color in painted:
		if absf(worn.r - wanted.r) < 0.005 and absf(worn.g - wanted.g) < 0.005 and absf(worn.b - wanted.b) < 0.005:
			return true
	return false

func points_of(roof: MapRoof, piece: int) -> PackedVector3Array:
	return roof.pieces[piece].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func check_shape(roof: MapRoof) -> void:
	var half: float = Grid.SIZE / 2.0
	var least: float = INF
	var edge: float = 0.0
	var lowest_mid: float = INF
	var highest_mid: float = -INF
	for point: Vector3 in points_of(roof, 0):
		least = minf(least, point.y)
		if absf(absf(point.z) - half) < 0.001:
			edge = maxf(edge, absf(point.y - roof.base))
		if absf(absf(point.z) - half * 0.5) < 0.001:
			lowest_mid = minf(lowest_mid, point.y)
			highest_mid = maxf(highest_mid, point.y)
	check(absf(least - roof.base) < 0.001 and edge < 0.001,
		"The cloth's edge lies on the wall tops: lowest %.3f, edge off by %.3f" % [least, edge])
	check(highest_mid < roof.base + roof.rise * 0.5 - 0.1 and highest_mid - lowest_mid > 0.15,
		"and its slopes sag and fold: %.2f to %.2f halfway up" % [lowest_mid - roof.base, highest_mid - roof.base])
	var triangles: int = floori((points_of(roof, 0).size() + points_of(roof, 1).size()) / 3.0)
	check(triangles <= MOST_TRIANGLES * 2, "within %d triangles a cell: %d over two" % [MOST_TRIANGLES, triangles])

func profile(roof: MapRoof, x: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for point: Vector3 in points_of(roof, 0):
		var at := Vector2(point.z, point.y).snappedf(0.001)
		if absf(point.x - x) < 0.001 and not at in found:
			found.append(at)
	found.sort()
	return found

func check_neighbours(west: MapRoof, east: MapRoof) -> void:
	var ours: Array[Vector2] = profile(west, Grid.SIZE * 1.5)
	check(ours.size() > 4 and ours == profile(east, -Grid.SIZE * 0.5),
		"Two tents end to end meet in one profile: %s, %s" % [ours, profile(east, -Grid.SIZE * 0.5)])
	check(profile(west, Grid.SIZE * 0.5) == ours, "which is the profile at every cell border")
	var gable: PackedVector3Array = points_of(west, 1)
	for at: Vector2 in ours:
		check(Array(gable).any(func(point: Vector3) -> bool: return Vector2(point.z, point.y).distance_to(at) < 0.002),
			"and the gable reaches the slope at %s" % at)

func run() -> void:
	made_catalogue = MapCatalogue.new()
	made_overlay = MapOverlay.new()
	for i: int in range(1, 17):
		var id: String = str(i)
		var area: String = "Rivendell" if id in ELVEN_ROOMS else "Bree"
		made_catalogue.index_room({"room_id": id, "server_id": "", "name": "A House", "attributes": {},
			"map_position_enu": [i * 10, 0, 0], "exits": {},
			"fields": {"terrain": ["INDOORS"], "description": ["A quiet hall."], "area": [area]}})
	made_overlay.data["areas"]["Rivendell"] = {"region": "rivendell"}
	made_overlay.data["areas"]["Bree"] = {"region": "eriador"}
	made_overlay.data["regions"]["rivendell"] = {"culture": "elven"}
	made_overlay.data["regions"]["eriador"] = {}
	var people: Dictionary = {}
	for id: String in ELVEN_ROOMS:
		people[id] = ["elven", "region"]
	PlacePeople.use_record({"rooms": people})
	var holder_script := GDScript.new()
	holder_script.source_code = "extends Node3D\nvar catalogue: MapCatalogue\nvar overlay: MapOverlay\n"
	holder_script.reload()
	holder = holder_script.new()
	holder.set("catalogue", made_catalogue)
	holder.set("overlay", made_overlay)
	root.add_child(holder)

	BakedFixture.room_rows(made_catalogue, rows({}))
	var mixed_before := lid(MIXED_HOUSE)
	var mannish_before := lid(MANNISH_CABIN)
	var elven_mixed_before := lid(ELVEN_MIXED)
	var stated_before := lid(STATED_CABIN, "weathered_shingle")
	var unwalled := lid(ELVEN_CABIN)
	check(unwalled.covering == "elven", "An elven house of unknown walls is roofed the elven way: %s" % unwalled.covering)

	BakedFixture.room_rows(made_catalogue, rows({
		"1": BakedRooms.CANVAS, "2": BakedRooms.CANVAS, "3": BakedRooms.LEATHER, "4": BakedRooms.LEATHER,
		"5": BakedRooms.LOGS, "6": BakedRooms.LOGS, "7": BakedRooms.LOGS, "8": BakedRooms.LOGS,
		"9": BakedRooms.CANVAS, "10": BakedRooms.TIMBER, "11": BakedRooms.LOGS, "12": BakedRooms.LOGS,
		"13": BakedRooms.LOGS, "14": BakedRooms.TIMBER, "15": BakedRooms.CANVAS, "16": BakedRooms.CANVAS}))
	check_tent(lid(CANVAS_HOUSE), BakedRooms.CANVAS, WallPieces.CANVAS)
	check_tent(lid(ELVEN_HIDE), BakedRooms.LEATHER, WallPieces.LEATHER)
	check_neighbours(lid(CANVAS_HOUSE), lid(NEXT_TENT, "", 2))

	var cabin := lid(ELVEN_CABIN)
	var span: Vector2 = MapRoof.COVERINGS["thatch"]["rise"]
	check(cabin.covering == "thatch" and cabin.elven_look.is_empty(),
		"An elven log house with no stated roof is thatched: %s %s" % [cabin.covering, cabin.elven_look])
	check(cabin.rise >= span.x - 0.001 and cabin.rise <= span.y + 0.001, "at the thatch pitch: %.2f" % cabin.rise)
	check(cabin.finials.is_empty(), "with no elven spires: %d" % cabin.finials.size())

	for pair: Array in [[lid(MIXED_HOUSE), mixed_before], [lid(MANNISH_CABIN), mannish_before],
			[lid(ELVEN_MIXED), elven_mixed_before], [lid(STATED_CABIN, "weathered_shingle"), stated_before]]:
		var now: MapRoof = pair[0]
		var before: MapRoof = pair[1]
		check(now.covering == before.covering and is_equal_approx(now.rise, before.rise)
			and now.elven_look == before.elven_look and labels(now) == labels(before),
			"The house at %s keeps its roof: %s %.2f %s, was %s %.2f %s" % [now.anchor_id, now.covering, now.rise,
			now.elven_look, before.covering, before.rise, before.elven_look])
	holder.queue_free()
	end_test(1 if failed else 0)
