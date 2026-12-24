# tier: fast
extends "res://tests/test_support.gd"

const DWARVEN: String = "dwarven"
const ELVEN_KITS: Array[String] = ["elven", "elven_house", "elven_ruined", "elven_house_ruined"]
const OVER: float = 0.04

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	chosen_checks()
	worded_checks()
	for size: Vector2 in [Vector2(1.8, 3.4), Vector2(1.8, 4.15), Vector2(1.8, 5.0)]:
		for reach: float in [2.3, 4.5, 4.6, 6.9, 9.2]:
			for up: bool in [true, false]:
				for kit: String in [DWARVEN, "elven", "elven_house"]:
					laid_checks(kit, size, reach, up)
	end_test(1 if failed else 0)

func chosen_checks() -> void:
	var size := Vector2(1.8, 4.15)
	check(KitStair.draws(DWARVEN, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "a finished dwarven room's stone stair is laid from the kit's parts")
	for finish: String in [WayShape.FINISH_NATURAL, WayShape.FINISH_ROUGH]:
		check(not KitStair.draws(DWARVEN, "stairs", "stone", finish, 4.6, size, true), "a %s room keeps its own stair" % finish)
	for kit: String in ["", "dwarven_cut", "stone"]:
		check(not KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "the kit '%s' lays no kit stair" % kit)
	for kit: String in ELVEN_KITS:
		check(KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "a finished room of the kit '%s' lays its stair from the elven parts" % kit)
		check(KitStair.files(kit).all(func(path: String) -> bool: return path.begins_with("res://assets/house_parts/elven/")), "the kit '%s' stands on elven parts only" % kit)
	check(KitStair.files(DWARVEN).all(func(path: String) -> bool: return path.begins_with("res://assets/house_parts/dwarven/")), "the dwarven kit keeps its parts")
	for kind: String in ["winding", "slope", "ladder", "hole"]:
		check(not KitStair.draws(DWARVEN, kind, "stone", WayShape.FINISHED, 4.6, size, true), "a %s is no straight stair" % kind)
	check(not KitStair.draws(DWARVEN, "stairs", "wood", WayShape.FINISHED, 4.6, size, true), "a stair said to be of wood stays of wood")
	check(not KitStair.draws(DWARVEN, "stairs", "stone", WayShape.FINISHED, 4.0, Vector2.ONE, true), "a stair too short for its climb is not laid from parts")

func worded_checks() -> void:
	check(KitStair.words_keep_model(DWARVEN), "a dwarven room's words may keep a modelled stair")
	for kit: String in ELVEN_KITS:
		check(not KitStair.words_keep_model(kit), "the words 'ancient' or 'moss' in a room of the kit '%s' keep no mossy stair: its own people are old" % kit)
	const CARVED: String = "way_rock_cut_steps"
	const MOSSY: String = "stair_flight_mossy_walled"
	const PLAIN: String = "stair_flight_sandstone"
	for piece: String in [CARVED, MOSSY, PLAIN]:
		check(not NatureKit.entry_of(piece).is_empty(), "the catalogue has %s" % piece)
	for words: String in ["a stair . an ancient stairway, carved in the stone.", "a hall . rough-hewn steps climb."]:
		check(RoomWaysBuilder.asked_for(CARVED, words), "a look from the room's words keeps its stair: '%s'" % words)
	check(RoomWaysBuilder.asked_for(MOSSY, "a stair . these ancient stairs lie undisturbed."), "a mossy look from the room's words keeps its stair")
	check(not RoomWaysBuilder.asked_for(CARVED, "a shaft . the staircase spirals through the rock."), "'through' asks for no rough stair")
	check(not RoomWaysBuilder.asked_for(MOSSY, "a hall . carved steps climb."), "words for one look do not keep another")
	check(not RoomWaysBuilder.asked_for(PLAIN, "a hall . ancient carved steps climb."), "a look no word can ask for goes")
	check(not RoomWaysBuilder.asked_for("", "a hall . ancient carved steps climb."), "where no model stands no look is kept")

func laid_checks(kit: String, size: Vector2, reach: float, up: bool) -> void:
	var what := "%s %.2f by %.2f, %.1f %s" % [kit, size.x, size.y, reach, "up" if up else "down"]
	var count := KitStair.steps(reach, KitStair.run_of(size, up))
	if count == 0:
		check(reach > size.y * 2.0, "%s: only a climb over twice its length has no such stair" % what)
		return
	check(reach / count <= KitStair.number("in_rooms", "most_rise"), "%s: %d steps" % [what, count])
	var mesh := KitStair.laid(kit, up, reach, size)
	check(mesh != null, "%s: the parts are laid" % what)
	if mesh == null:
		return
	var box := mesh.get_aabb()
	check(box.position.x >= -size.x / 2.0 - 0.001 and box.end.x <= size.x / 2.0 + 0.001, "%s: no wider than the way: %s" % [what, box])
	check(box.position.z >= -size.y / 2.0 - OVER and box.end.z <= size.y / 2.0 + OVER, "%s: no longer than the way: %s" % [what, box])
	check(absf(box.end.y - (reach if up else -reach / count)) < 0.01, "%s: the highest tread at its height: %s" % [what, box])
	check(box.position.y >= -0.2 if up else absf(box.position.y + reach) < 0.01, "%s: from the floor: %s" % [what, box])
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var anchor := {"way": "stairs", "size": [size.x, size.y], WayShape.REACH: reach, KitStair.KIT: kit}
	RoomWaysBuilder.shape(m, "stairs", "up" if up else "down", size, "stone", "stone", false, anchor)
	check(m.steps == count and m.model.is_empty(), "%s: the core has the steps of the parts, and no model stands beside them: %d" % [what, m.steps])
	closed_checks(what, kit, mesh, m, size, up)

func texture_checks(what: String, kit: String, core: ArrayMesh) -> void:
	var arrays := GpuReadback.arrays(core, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var patch := KitStair.core_patch(kit)
	var from: Vector2 = patch["from"]
	var spread: Vector2 = patch["spread"]
	var metres := 0.0
	var drawn := 0.0
	var outside := 0
	for t: int in range(0, order.size() - 2, 3):
		metres += (points[order[t + 1]] - points[order[t]]).cross(points[order[t + 2]] - points[order[t]]).length() / 2.0
		drawn += absf((uvs[order[t + 1]] - uvs[order[t]]).cross(uvs[order[t + 2]] - uvs[order[t]])) / 2.0
	for uv: Vector2 in uvs:
		if uv.x < from.x - 0.0001 or uv.y < from.y - 0.0001 or uv.x > from.x + spread.x + 0.0001 or uv.y > from.y + spread.y + 0.0001:
			outside += 1
	var per_metre := drawn / maxf(metres, 0.0001)
	var wanted: float = (float(TypedRead.num(TypedRead.dict(KitStair.set_of(KitStair.people_of(kit)), "core"), "metre")) / 1024.0) ** 2
	check(per_metre > 0.01 and absf(per_metre - wanted) < wanted * 0.05, "%s: the core's sides carry the wall's stone at its own scale: %.4f of the picture per square metre, wanted %.4f" % [what, per_metre, wanted])
	check(outside == 0, "%s: the core's texture stays inside the stone patch: %d points out" % [what, outside])

func closed_checks(what: String, kit: String, mesh: ArrayMesh, m: RoomWaysBuilder.Mesher, size: Vector2, up: bool) -> void:
	if not KitStair.closed_sides(size, up):
		return
	var core := KitStair.core_mesh(kit, m.height, size)
	check(m.solid_mesh() == null and core.get_surface_count() > 0, "%s: the core is laid of the kit's own parts, not of a mesher box" % what)
	check(core.get_aabb().size.x >= size.x - 0.05, "%s: the stone core fills the way from cheek to cheek" % what)
	texture_checks(what, kit, core)
	var run := KitStair.run_of(size, true)
	var start := KitStair.start_of(size, true)
	var count := KitStair.steps(m.height, run)
	var tread := run / count
	var rise := m.height / count
	var high := 0.0
	var topmost := 0.0
	for point: Vector3 in GpuReadback.arrays(core, 0)[Mesh.ARRAY_VERTEX]:
		var line: float = (point.z - start) * m.height / run
		high = maxf(high, point.y - line)
		topmost = maxf(topmost, point.y)
	check(high < 0.011 and absf(topmost - m.height) < 0.011, "%s: the core's upper edge is one straight slope, no tooth over it: %.3f" % [what, high])
	var gap := 0.0
	var cheek: AABB = KitStair.parts_of(kit)[1].get_aabb()
	var slope := Vector2(run, m.height).normalized()
	var tucked: float = -(KitStair.number("cheek", "over") + cheek.position.y / slope.x)
	for k: int in 41:
		var z: float = run * k / 40.0
		var floor_of_step: float = minf(floori(z / tread + 0.0001), count - 1) * rise
		gap = maxf(gap, floor_of_step - z * m.height / run)
	check(gap < 0.005, "%s: the core meets the underside of every step along the run, no gap: %.3f" % [what, gap])
	check(tucked > 0.02, "%s: the core's edge lies behind the cheek's underside: %.3f" % [what, tucked])
	var floor_y := INF
	var points: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	for point: Vector3 in points:
		if absf(point.x) > size.x * 0.5 - KitStair.number("cheek", "wide") and point.z < -size.y * 0.5 + 0.3:
			floor_y = minf(floor_y, point.y)
	check(floor_y <= 0.01, "%s: a cheek ends in a pier that stands on the floor: lowest %.2f" % [what, floor_y])
