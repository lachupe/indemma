# tier: fast
extends "res://tests/test_support.gd"

const DWARVEN: String = "dwarven"
const ELVEN_KITS: Array[String] = ["elven", "elven_house", "elven_ruined", "elven_house_ruined", "rivendell_wall", "rivendell_house"]
const OVER: float = 0.04

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	chosen_checks()
	worded_checks()
	ledge_checks()
	tracery_checks()
	spiral_checks()
	engraving_checks()
	return_checks()
	landing_checks()
	broken_checks()
	for size: Vector2 in [Vector2(1.8, 3.4), Vector2(1.8, 4.15), Vector2(1.8, 5.0)]:
		for reach: float in [2.3, 4.5, 4.6, 6.9, 9.2]:
			for up: bool in [true, false]:
				for kit: String in [DWARVEN, "elven", "elven_house"]:
					laid_checks(kit, size, reach, up)
	end_test(1 if failed else 0)

func return_checks() -> void:
	var size := Vector2(3.6, 6.9)
	var hand := {"placed_by": "hand"}
	var rows := TypedRead.dict(TypedRead.dict(KitStair.table(), "returns"), "rows")
	check(not rows.is_empty(), "The table names the flights that climb into a return")
	for key: String in rows:
		var id := key.get_slice(" ", 0)
		check(KitStair.has_return(DWARVEN, size, id, "up", hand), "%s: the named flight climbs into a return" % key)
		check(not KitStair.has_return(DWARVEN, size, id, "down", hand), "%s: the well stays open" % key)
		check(not KitStair.has_return(DWARVEN, size, id, "up", {}), "%s: an unplanned stair keeps its footprint" % key)
		check(not KitStair.has_return(DWARVEN, Vector2(1.8, 4.15), id, "up", hand), "%s: a utility stair has no return" % key)
	check(not KitStair.has_return(DWARVEN, size, "0", "up", hand), "A broad flight no row names has no return")
	var m := RoomWaysBuilder.Mesher.new(true, Vector2.ZERO)
	m.height = 4.6
	KitStair.return_landing(m, size)
	var faces := GpuReadback.faces(m.solid_mesh())
	var entry := Vector3(0.0, m.height + 1.8, size.y * 0.5 - 0.5)
	var inside := entry + Vector3.BACK * 1.6
	check(not crosses(faces, entry, inside), "The head of the flight is clear")
	check(crosses(faces, inside, inside + Vector3.BACK * 2.0), "The back of the turn is closed")
	check(crosses(faces, inside, inside + Vector3.RIGHT * 2.0), "The east reveal is backed by stone")
	check(crosses(GpuReadback.faces(m.dark_mesh()), inside, inside + Vector3.RIGHT * 2.0), "The return opens into shadow on the east")
	check(crosses(faces, inside, inside - Vector3.UP * 1.85), "The landing meets the last tread")
	check(crosses(faces, inside - Vector3.UP * 2.0, inside - Vector3.UP * 7.0), "The landing support reaches the room floor")

func engraving_checks() -> void:
	for up: bool in [true, false]:
		for width: float in [1.8, 3.6]:
			var size := Vector2(width, 6.9 if up else 7.2)
			laid_checks(DWARVEN, size, 4.6, up)
			var mesh := KitStair.laid(DWARVEN, up, 4.6, size)
			if mesh == null:
				continue
			var arrays := GpuReadback.arrays(mesh, 0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var left: Dictionary[int, bool] = {}
			var right: Dictionary[int, bool] = {}
			var clear := true
			for i: int in points.size():
				if not uvs[i].is_equal_approx(KitStair.GRANITE):
					continue
				var point := points[i]
				var row := floori(absf(point.y) / 0.2)
				clear = clear and absf(point.x) > width * 0.5 - 0.7 and absf(point.x) < width * 0.5 - KitStair.number("cheek", "wide")
				if point.x < 0.0:
					left[row] = true
				else:
					right[row] = true
			var expected := (23 if up else 22) if width > 3.0 else 0
			check(clear and left.size() == expected and right.size() == expected, "Only the broad flight has engraving on both edges of each riser")

func tracery_checks() -> void:
	var size := Vector2(1.8, 4.15)
	for kit: String in [DWARVEN, "elven_ruined", "elven_house_ruined", "elven_house", "rivendell_wall", "rivendell_house"]:
		var maintained := kit in ["elven_house", "rivendell_wall", "rivendell_house"]
		check(KitStair.has_tracery(kit, size, true) == maintained, "%s keeps its own finish" % kit)
		check(not KitStair.has_tracery(kit, Vector2(1.6, 4.15), true), "narrow %s stairs keep the walking strip" % kit)
	for up: bool in [true, false]:
		for kit: String in ["rivendell_wall", "rivendell_house"]:
			laid_checks(kit, size, 4.6, up)
		var rails := KitStair.balustrade(up, 4.6, size)
		check(rails != null and rails.get_surface_count() == 1, "wooden stairs have railings available")
		if rails != null:
			var points: PackedVector3Array = GpuReadback.arrays(rails, 0)[Mesh.ARRAY_VERTEX]
			var nearest := INF
			for point: Vector3 in points:
				nearest = minf(nearest, absf(point.x))
			check(nearest >= 0.58, "standalone rails leave the timber stair clear")
	var distant := KitStair.laid("elven", true, 4.6, size, false)
	check(distant != null and distant.get_aabb().end.y < 4.61, "distant steps keep the simple silhouette")

func spiral_checks() -> void:
	var size := WayShape.size("winding")
	var half_step := 0.5 / WayShape.winding_steps()
	for kit: String in [DWARVEN, "elven_ruined", "elven_house", "rivendell_wall", "rivendell_house"]:
		for material: String in ["wood", "stone", "iron"]:
			var carved := kit == "rivendell_house" and material != "iron"
			check(KitStair.carved_rail(kit, "winding", material, size, true, "", 4.6, false) == carved, "Only the house spirals get leaf rails in " + kit)
	check(not KitStair.carved_rail("rivendell_house", "winding", "wood", Vector2(3.2, 2.8), true, "", 4.6, false), "Short wells keep their existing stair")
	check(not KitStair.carved_rail("rivendell_house", "winding", "wood", size, true, "", 4.6, true), "A covered spiral keeps its existing stair")
	var reach := 4.6
	for up: bool in [true, false]:
		var stair := Vector2(1.8, 4.15)
		for low: float in [0.0, 0.1, 1.8, 1.9]:
			check(KitStair.balustrade(up, low, stair, true) == null, "A low lid leaves no room for a rail")
		var covered := KitStair.balustrade(up, reach, stair, true)
		check(KitStair.carved_rail("rivendell_house", "stairs", "wood", stair, up, "", reach, true) == up, "Only the lower flight receives rails under a lid")
		if up:
			check(covered != null and covered.get_aabb().end.y < reach - 0.4, "Covered rails stop below the closed temple hatch")
		else:
			check(covered == null, "A lined shaft keeps the timber kerb without rails behind the lining")
		var rail := KitStair.spiral_balustrade(up, reach)
		var points: PackedVector3Array = GpuReadback.arrays(rail, 0)[Mesh.ARRAY_VERTEX]
		var clear := true
		var sectors := 0
		var turn := 1.0 if up else -1.0
		for point: Vector3 in points:
			var radius := Vector2(point.x, point.z).length()
			var arc := fposmod(atan2(point.x * turn, -point.z), TAU) / TAU
			var above := point.y - (arc + half_step) * turn * reach
			clear = clear and radius >= 1.24 and radius <= 1.56 and (point.z >= 0.0 or absf(point.x) >= 0.58)
			if above > 0.9 and above < 1.3:
				sectors |= 1 << floori(arc * 8.0)
		check(clear and sectors == 255, "The rail follows the spiral, clearing the walking circle, both approaches and the well")

func rail_checks(what: String, mesh: ArrayMesh, size: Vector2, reach: float, up: bool, highest: float) -> void:
	var run := KitStair.run_of(size, up)
	var points: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	var left := 0
	var right := 0
	var top := -INF
	var over := 0
	for point: Vector3 in points:
		var t := (point.z - KitStair.start_of(size, up)) / run
		var above := point.y - (reach if up else -reach) * t
		if absf(point.x) < 0.58 - 0.001:
			top = maxf(top, point.y)
			if above > 0.4:
				over += 1
		elif above > 0.9:
			var section := 1 << clampi(floori(t * 3.0), 0, 2)
			if point.x < 0.0:
				left |= section
			else:
				right |= section
	check(mesh.get_surface_count() == 1, "%s: stonework and ornament share a single surface" % what)
	check(left == 7 and right == 7, "%s: both rails span foot, middle and head" % what)
	check(over == 0 and absf(top - highest) < 0.01, "%s: walking strip is 1.16 m clear and reaches the highest tread" % what)
	check(mesh.get_aabb().end.y <= highest + 1.45, "%s: finials stay at rail height" % what)

func landing_checks() -> void:
	for size: Array in [[3.2, 3.2], [2.4, 3.0]]:
		var anchor := {"way": "winding", "size": size}
		var hole := WayShape.hole(anchor).grow(WayShape.opening_margin())
		var outer := hole.grow(1.2)
		outer.size.y += 0.5
		var area := 0.0
		for block: AABB in WayBuilder.landing_course(outer, hole, 4.5, 0.25):
			var slab := Rect2(block.position.x, block.position.z, block.size.x, block.size.z)
			check(not slab.intersects(hole.grow(-0.001)), "No masonry fills the stair aperture")
			check(is_equal_approx(block.end.y, 4.5), "All sides meet the upper tread level")
			area += slab.get_area()
		check(is_equal_approx(area, outer.get_area() - hole.get_area()), "The deck spans the rim all the way to the wall")
		check(WayBuilder.landing_course(hole, outer, 4.5, 0.25).is_empty(), "An oversized aperture cannot be bridged")

func broken_checks() -> void:
	var size := Vector2(1.8, 4.15)
	for up: bool in [true, false]:
		var what := "broken %s" % ("up" if up else "down")
		var sound := KitStair.laid(DWARVEN, up, 4.6, size)
		var broken := KitStair.laid(DWARVEN, up, 4.6, size, true, false, true)
		check(sound != null and broken != null, "%s: both flights are laid" % what)
		if sound == null or broken == null:
			continue
		check(GpuReadback.faces(broken).size() > GpuReadback.faces(sound).size(), "%s: some treads are the broken part" % what)
		var before := sound.get_aabb()
		var after := broken.get_aabb()
		check(absf(after.end.y - before.end.y) < 0.01 and absf(after.position.y - before.position.y) < 0.01, "%s: the stair stands between the same levels" % what)
		check(after.position.x >= -size.x / 2.0 - 0.001 and after.end.x <= size.x / 2.0 + 0.001, "%s: no wider than the way" % what)
		check((after.position.z < before.position.z - 0.2) == up, "%s: loose stones lie at the foot, drawn from the lower room" % what)
		var count := KitStair.steps(4.6, KitStair.run_of(size, up))
		var treads := range(count if up else count - 1).filter(func(i: int) -> bool: return KitStair.broken_tread(i, count, up)).size()
		check(treads > 1 and treads < count / 2.0, "%s: some treads break, not most: %d of %d" % [what, treads, count])
	for kit: String in ELVEN_KITS:
		check(KitStair.broken_part(kit) == null, "the kit '%s' has no broken step and keeps its sound stair" % kit)
	parapet_checks(size, 4.6)
	kerb_checks()

func parapet_checks(size: Vector2, reach: float) -> void:
	var sound := GpuReadback.faces(KitStair.laid(DWARVEN, true, reach, size, false))
	var broken := GpuReadback.faces(KitStair.laid(DWARVEN, true, reach, size, false, false, true))
	var span := KitStair.cheek_span(KitStair.parts_of(DWARVEN)[1], reach, size)
	var start := KitStair.start_of(size, true)
	var grade := reach / KitStair.run_of(size, true)
	var held := KitStair.broken_cheeks(KitStair.parts_of(DWARVEN)[1], reach, size)
	var points: PackedVector3Array = held["points"]
	var normals: PackedVector3Array = held["normals"]
	var order: PackedInt32Array = held["order"]
	var inward := 0
	for t: int in range(0, order.size(), 3):
		var turn := (points[order[t + 1]] - points[order[t]]).cross(points[order[t + 2]] - points[order[t]])
		inward += int(turn.dot(normals[order[t]]) > 0.0000001)
	check(not order.is_empty() and inward == 0, "the cut parapet and its broken ends face outward: %d triangles turned in" % inward)
	for side: float in [-1.0, 1.0]:
		var whole := 0
		var open := 0
		for k: int in 40:
			var z := lerpf(span.x + 0.05, span.y - 0.05, k / 39.0)
			var at := Vector3(side * (size.x / 2.0 + 0.05), z * grade + KitStair.number("cheek", "over") - 0.02, start + z)
			var to := at - Vector3.RIGHT * side * 0.12
			whole += int(crosses(sound, at, to))
			open += int(not crosses(broken, at, to))
		check(whole == 40, "a sound parapet on side %d has no gap: %d of 40" % [side, whole])
		check(open >= 6 and open <= 24, "a broken parapet on side %d has gaps and still stands in part: %d of 40 open" % [side, open])

func kerb_checks() -> void:
	var cut := Rect2(-0.9, -2.0, 1.8, 4.0)
	var made: Array[PackedVector3Array] = []
	for broken: bool in [false, true]:
		var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		WayMouth.kerb(m, "stairs", "stone", cut, broken)
		made.append(GpuReadback.faces(m.plain_mesh()))
	for x: float in [cut.position.x, cut.end.x]:
		var sound := 0
		var open := 0
		for k: int in 20:
			var at := Vector3(x - signf(x) * 0.07, 0.3, cut.position.y + cut.size.y * (k + 0.5) / 20.0)
			sound += int(crosses(made[0], at, at + Vector3.DOWN * 0.22))
			open += int(not crosses(made[1], at, at + Vector3.DOWN * 0.22))
		check(sound == 20 and open >= 3 and open < 12, "the kerb round a broken flight down is broken too: %d whole, %d open" % [sound, open])

func ledge_checks() -> void:
	var size := Vector2(1.8, 3.4)
	var map := made_up_catalogue({"1": {"exits": {"up": "2"}}, "2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}},
		"3": {"cell": Vector3i(1, 0, 0), "exits": {"up": "4"}}, "4": {"cell": Vector3i(1, 0, 1), "exits": {"down": "3"}}})
	var hill := {"rooms": ["mume:1001"], "ramps": {"mume:1003": [[0.0, 0.0], [1.0, 2.4]]}}
	map.layout.frames.spaces[&"town"] = {"entry": {"hillside": hill}}
	for id: String in ["1", "2", "3", "4"]:
		map.layout.frames.frame_of[id] = &"town"
	BakedFixture.room_rows(map, {"1": {"look_sky": BakedRooms.OPEN}, "2": {"look_sky": BakedRooms.OPEN, "exits": {"down": {"far_end": "1"}}},
		"3": {"look_sky": BakedRooms.OPEN}, "4": {"look_sky": BakedRooms.ROOFED, "exits": {"down": {"far_end": "3"}}}})
	for up: bool in [true, false]:
		var direction := "up" if up else "down"
		var terrace := KitStair.ledge_kit(map, "1" if up else "2", direction, "elven", size)
		var pavilion := KitStair.ledge_kit(map, "3" if up else "4", direction, "elven" if up else "rivendell_house", size)
		check(terrace == "elven" and pavilion == "elven", "the terrace and pavilion use the same stone looking %s" % direction)
		if terrace == "elven" and pavilion == "elven":
			ledge_walls(terrace, size, 5.12, up)
			ledge_walls(pavilion, size, 2.72, up)
	check(KitStair.ledge_kit(map, "1", "up", DWARVEN, size).is_empty(), "a dwarven flight keeps its own cheeks")
	check(KitStair.ledge_kit(map, "1", "up", "elven", Vector2(1.6, 3.4)).is_empty(), "a narrow stair keeps its clear width")
	check(KitStair.ledge_kit(map, "2", "up", "elven", size).is_empty(), "a stair above the hill keeps its open sides")

func ledge_walls(kit: String, size: Vector2, reach: float, up: bool) -> void:
	var what := "ledge %.2f m %s" % [reach, "up" if up else "down"]
	check(KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, reach, size, up), "%s uses the kit" % what)
	var mesh := KitStair.laid(kit, up, reach, size, true, true)
	check(mesh != null, "%s has a flight" % what)
	if mesh == null:
		return
	var base := 0.0 if up else -reach
	var top := base + reach + KitStair.number("ledge", "balustrade")
	var start := KitStair.start_of(size, up)
	var run := KitStair.run_of(size, up)
	var box := mesh.get_aabb()
	check(absf(box.position.y - base) < 0.01 and absf(box.end.y - top) < 0.01, "%s stands from floor to balustrade" % what)
	check(box.position.x >= -size.x / 2.0 - 0.001 and box.end.x <= size.x / 2.0 + 0.001, "%s fits its well" % what)
	var faces := GpuReadback.faces(mesh)
	for side: float in [-1.0, 1.0]:
		for y: float in [base + 0.05, base + reach * 0.5, base + reach + 0.1, top - 0.35, top - 0.08]:
			for t: float in [0.02, 0.37, 0.64, 0.98]:
				var at := Vector3(side * 0.92, y, start + run * t)
				check(crosses(faces, at, at - Vector3.RIGHT * side * 0.07), "%s has a solid side at %s" % [what, at])
			for end: float in [-1.0, 1.0]:
				var at := Vector3(side * 0.85, y, start if end < 0.0 else start + run)
				check(crosses(faces, at + Vector3.BACK * end * 0.03, at - Vector3.BACK * end * 0.03), "%s closes the end at %s" % [what, at])
		var centre := Vector3(side * KitStair.number("in_rooms", "least_clear") / 2.0, base + reach + 0.35, start - 0.05)
		check(not crosses(faces, centre, centre + Vector3.BACK * (run + 0.1)), "%s leaves the stair clear of frames" % what)

func crosses(faces: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

func chosen_checks() -> void:
	var size := Vector2(1.8, 4.15)
	check(KitStair.draws(DWARVEN, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "a finished dwarven room's stone stair is laid from the kit's parts")
	for finish: String in [WayShape.FINISH_NATURAL, WayShape.FINISH_ROUGH]:
		check(not KitStair.draws(DWARVEN, "stairs", "stone", finish, 4.6, size, true), "a %s room keeps its own stair" % finish)
	for kit: String in ["", "dwarven_cut", "stone"]:
		check(not KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "the kit '%s' lays no kit stair" % kit)
	for kit: String in ELVEN_KITS:
		check(KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, 4.6, size, true), "a finished room of the kit '%s' lays its stair from the elven parts" % kit)
		check(KitStair.draws(kit, "stairs", "stone", WayShape.FINISHED, 4.6, size, false), "the kit '%s' also dresses a descending stair" % kit)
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
	for row: Array in [["words", "an ornate stone stairway runs upward", true], ["words", "An ornate staircase climbs", true],
			["words", "a small, broken staircase runs along the wall", false], ["words", "two staircases lead up past an ornate arch", false],
			["words", "an ornate arcade of nine old pillars hides the stairs", false], ["", "an ornate stone stairway runs upward", false]]:
		check(KitStair.called_fine({"way_origin": row[0], "way_evidence": row[1]}) == row[2], "the way's own sentence alone calls its stair fine: %s" % [row])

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
	var highest := reach if up else -reach / count
	if kit in ["elven", "elven_house", "rivendell_wall", "rivendell_house"]:
		rail_checks(what, mesh, size, reach, up, highest)
	else:
		check(absf(box.end.y - highest) < 0.01, "%s: the highest tread at its height: %s" % [what, box])
	check(box.position.y >= -0.2 if up else absf(box.position.y + reach) < 0.01, "%s: from the floor: %s" % [what, box])
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var anchor := {"way": "stairs", "size": [size.x, size.y], WayShape.REACH: reach, KitStair.KIT: kit}
	RoomWaysBuilder.shape(m, "stairs", "up" if up else "down", size, "stone", "stone", false, anchor)
	check(m.steps == count and m.model.is_empty(), "%s: the core has the steps of the parts, and no model stands beside them: %d" % [what, m.steps])
	closed_checks(what, kit, mesh, m, size, up)

func texture_checks(what: String, kit: String, held: Dictionary, size: Vector2) -> void:
	var points: PackedVector3Array = held["points"]
	var uvs: PackedVector2Array = held["uvs"]
	var order: PackedInt32Array = held["order"]
	var patch := KitStair.core_patch(kit)
	var rects: Array[Vector2] = patch["from"]
	var spread: Vector2 = patch["spread"]
	var block: Vector2 = patch["size"]
	var metres := 0.0
	var drawn := 0.0
	var flux := Vector3.ZERO
	var joints := false
	for t: int in range(0, order.size() - 2, 3):
		var turn := (points[order[t + 1]] - points[order[t]]).cross(points[order[t + 2]] - points[order[t]])
		flux += turn / 2.0
		if t >= int(held["joints_from"]):
			joints = true
			continue
		metres += turn.length() / 2.0
		drawn += absf((uvs[order[t + 1]] - uvs[order[t]]).cross(uvs[order[t + 2]] - uvs[order[t]])) / 2.0
	var outside := 0
	for at: int in order.slice(0, int(held["joints_from"])):
		var uv := uvs[at]
		var held_in := false
		for from: Vector2 in rects:
			held_in = held_in or (uv.x >= from.x - 0.0001 and uv.y >= from.y - 0.0001 and uv.x <= from.x + spread.x + 0.0001 and uv.y <= from.y + spread.y + 0.0001)
		if not held_in:
			outside += 1
	check(joints == not (patch["joint"] as Dictionary).is_empty(), "%s: the core has joint strips where its stone has no joints of its own, and only there" % what)
	var per_metre := drawn / maxf(metres, 0.0001)
	var wanted := spread.x * spread.y / (block.x * block.y)
	check(per_metre > 0.01 and absf(per_metre - wanted) < wanted * 0.05,
		"%s: the core's faces carry the stone at the wall's course size: %.4f of the picture per square metre, wanted %.4f" % [what, per_metre, wanted])
	check(outside == 0, "%s: the core's texture stays inside the stone patches: %d points out" % [what, outside])
	check(block.y > 0.4 and block.y < 0.7 and block.x > 1.0 and block.x < 1.7, "%s: a course is as high and a block as long as the wall's: %s" % [what, block])
	var wide := KitStair.core_width(size)
	var deep := KitStair.core_run(size)
	check(absf(flux.x) < 0.01 and absf(flux.z) < 0.01 and absf(flux.y + wide * deep) < 0.01, "%s: the core is closed on both sides, the back and the top, open only on the floor: %s" % [what, flux])

func closed_checks(what: String, kit: String, mesh: ArrayMesh, m: RoomWaysBuilder.Mesher, size: Vector2, up: bool) -> void:
	if not KitStair.closed_sides(size, up):
		return
	var held := KitStair.core_faces(kit, m.height, size)
	var core_points: PackedVector3Array = held["points"]
	check(m.solid_mesh() == null and not core_points.is_empty(), "%s: the core is laid of the kit's own parts, not of a mesher box" % what)
	texture_checks(what, kit, held, size)
	var core_x := 0.0
	for point: Vector3 in core_points:
		core_x = maxf(core_x, absf(point.x))
	check(core_x * 2.0 >= size.x - 0.2, "%s: the stone core fills the way from cheek to cheek" % what)
	var drawn := GpuReadback.arrays(mesh, 0)
	var seen: PackedVector3Array = drawn[Mesh.ARRAY_VERTEX]
	var used: PackedInt32Array = drawn[Mesh.ARRAY_INDEX] if drawn[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	var corner := Vector3(KitStair.core_width(size) / 2.0, m.height * KitStair.core_run(size) / KitStair.run_of(size, true), KitStair.start_of(size, true) + KitStair.core_run(size))
	var reached := false
	for at: int in (used if not used.is_empty() else PackedInt32Array(range(seen.size()))):
		reached = reached or seen[at].distance_to(corner) < 0.01
	check(KitStair.core_run(size) < KitStair.run_of(size, true) - 0.005, "%s: the core's back stands in from the last step's rear face" % what)
	check(reached, "%s: the core's back corner is in the drawn triangles of the laid stair, not left out of its index" % what)
	var run := KitStair.run_of(size, true)
	var start := KitStair.start_of(size, true)
	var count := KitStair.steps(m.height, run)
	var tread := run / count
	var rise := m.height / count
	var high := 0.0
	var topmost := 0.0
	for point: Vector3 in core_points:
		var line: float = (point.z - start) * m.height / run
		high = maxf(high, point.y - line)
		topmost = maxf(topmost, point.y)
	check(high < 0.011 and absf(topmost - m.height * KitStair.core_run(size) / run) < 0.011, "%s: the core's upper edge is one straight slope, no tooth over it: %.3f" % [what, high])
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
