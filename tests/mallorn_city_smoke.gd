# tier: fast
extends "res://tests/test_support.gd"

const TRUNK: String = "mallorn-bole"
const TRUNK_FAR: String = "bole-far"
const TRUNK_FAR_STAIR: String = "bole-far-stair"
const STAIR_STEP: String = "flet-step"
const HOLE := Rect2(1.0, -2.0, 2.4, 3.6)


func run() -> void:
	KitLoad.mode = KitLoad.Mode.OFFLINE
	check_rails()
	check_deck()
	check_walked_decks()
	check_table()
	check_city()
	check_trunks()
	check_gate()
	end_test(0)


func check_gate() -> void:
	var gates := TypedRead.dict(MallornFrames.table(), "gates")
	check(not gates.is_empty(), "the table names the city's gate")
	for key: String in gates:
		var room := key.get_slice(":", 0)
		var side := key.get_slice("|", 0).get_slice(":", 1)
		var beyond := key.get_slice("|", 1)
		check(MallornFrames.laid(room) and MallornFrames.laid(beyond.get_slice(":", 0)), "%s: both rooms of the gate are the city's own" % key)
		var face := {"room": room, "dir": side, "frame": "space:lorien", "wall": "course:city", "window": {"at": [8.0, 0.0], "depth": 0.6, "width": 2.95, "height": 3.5}}
		var across := {"room": beyond.get_slice(":", 0), "dir": beyond.get_slice(":", 1), "frame": "space:lorien", "wall": "course:city", "window": {"at": [-8.0, 0.0], "depth": 0.6, "width": 2.95, "height": 3.5}}
		var row := {"key": key, "kind": "door", "drawer": "way_object", "states": ["open", "closed"], "frame": {"kind": "kit_gate"}, "faces": {"a": face, "b": across}, "leaf": {"kind": "timber_gate", "hinge": "a", "size": [2.95, 3.5]}}
		var way := WayObject.make(row, "a")
		check(way.transform.origin.distance_to(Vector3(8.0, 0.0, 0.0)) > 1.0, "%s: the door stands in the gate, not on the side of its room" % key)
		check(TypedRead.dict(TypedRead.dict(row, "leaf"), "hung").is_empty() and WayRecords.hangs_own_gate(way.row, "a"), "%s: its own leaves hang there and the record stays as it was" % key)
		root.add_child(way)
		var node := Node3D.new()
		way.add_child(node)
		way.hang_own_gate(node, TypedRead.dict(TypedRead.dict(way.row, "leaf"), "hung"))
		var leaves := WayObject.hung_leaves(node)
		check_eq(leaves.size(), 2, "%s: two leaves" % key)
		var shut := AABB()
		for leaf: MeshInstance3D in leaves:
			var box := leaf.transform * leaf.mesh.get_aabb()
			check(box.size.x > 1.9 and box.size.y > 3.2, "%s: a leaf fills its half of the opening" % key)
			shut = box if not shut.has_volume() else shut.merge(box)
		check(absf(shut.get_center().x) < 0.01 and absf(shut.size.x - 4.06) < 0.1, "%s: shut they fill the opening" % key)
		for leaf: MeshInstance3D in leaves:
			WayLid.turn_leaf(null, Door.of(leaf).open_angle, leaf)
			var box := leaf.transform * leaf.mesh.get_aabb()
			check(box.size.x < 0.7 and box.get_center().z < -0.8, "%s: open they stand along the lane, inward" % key)
		way.free()
	var way_in := MallornFrames.walk_between("21954", "21955")
	var way_out := MallornFrames.walk_between("21955", "21954")
	way_out.reverse()
	check(way_in.size() > 0 and way_in == way_out, "the way through the gate is walked by the same stops both ways")
	var lane := MallornFrames.kept_clear("21956")
	check(KeptClear.in_wells(lane, Vector3(3.4, 0.0, 6.3), 0.0), "the lane's inner end is kept clear in the room behind the gate")
	check(not KeptClear.in_wells(lane, Vector3(-4.0, 0.0, -4.0), 0.5) and not KeptClear.in_wells(lane, Vector3.ZERO, 0.0), "the rest of that room keeps its things")


func check_rails() -> void:
	var open: Array[bool] = [true, false, false, true]
	var trunk := Vector2(1.0, -1.0)
	var lines := TreeDeck.runs(open, trunk)
	for side: int in 4:
		var middle := TreeDeck.AHEAD[side] * TreeDeck.RAIL_AT
		var nearest: float = INF
		for line: PackedVector2Array in lines:
			nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(middle, line[0], line[1]).distance_to(middle))
		check(nearest >= TreeDeck.GAP - 0.01 if open[side] else nearest < 0.01, "side %d: the rail opens at a way out and nowhere else (%.2f m)" % [side, nearest])
	var bole := trunk * TreeDeck.RAIL_AT * 0.82
	for line: PackedVector2Array in lines:
		check(line[0].lerp(line[1], 0.5).distance_to(bole) > 1.0, "no rail runs across the bole")


func check_walked_decks() -> void:
	for mallorn: bool in [true, false]:
		var view := MapRoomView.new()
		view.shell_facts = RoomWalls.new()
		for side: int in 4:
			view.shell_facts.sides.append({ShellFacts.OPENING: false})
		if mallorn:
			MallornFlet.build(view, {"rail": ""}, [])
		else:
			WoodsmanDeck.build(view, [])
		var deck := view.get_node_or_null("Deck") as MeshInstance3D
		check(deck != null, "the tree platform has boards")
		if deck != null:
			var surface := GpuReadback.triangles(deck.mesh)
			var back := deck.transform.affine_inverse()
			var ground := Placement.view_ground(view)
			for at: Vector3 in [Vector3(0.37, 0.0, 0.41), Vector3(3.15, 0.0, -2.19)]:
				var hit := surface.intersect_segment(back * (at + Vector3.UP), back * (at + Vector3.DOWN))
				check(not hit.is_empty(), "boards underneath the sample point")
				if hit.is_empty():
					continue
				var point: Vector3 = hit["position"]
				var boards := (deck.transform * point).y
				check(absf(DrawnGround.in_room(view, at) - boards) < 0.012, "feet on deck")
				check(absf(float(ground.call(at)) - boards) < 0.012, "props on deck")
		view.free()


func check_deck() -> void:
	var whole := TreeDeck.mesh_of(MallornFlet.FOLDER + MallornFlet.DECK)
	check(whole != null, "the deck of a flet is in the kit")
	if whole == null:
		return
	var cut := TreeDeck.cut(whole, [TreeDeck.box(HOLE)])
	var before := area(whole, Rect2())
	var gone := area(whole, HOLE)
	check(absf(area(cut, Rect2()) - (before - gone)) < 0.02 * before, "the deck loses the stair's opening and no more")
	check(area(cut, HOLE.grow(-0.02)) < 0.01, "nothing of the deck stands in the stair's opening")


func area(mesh: Mesh, only: Rect2) -> float:
	var faces := mesh.get_faces()
	var sum: float = 0.0
	for i: int in range(0, faces.size(), 3):
		var a := Vector2(faces[i].x, faces[i].z)
		var b := Vector2(faces[i + 1].x, faces[i + 1].z)
		var c := Vector2(faces[i + 2].x, faces[i + 2].z)
		var shape := PackedVector2Array([a, b, c])
		if absf((b - a).cross(c - a)) < 0.000001:
			continue
		if not only.has_area():
			sum += absf((b - a).cross(c - a)) * 0.5
			continue
		var window := PackedVector2Array([only.position, Vector2(only.end.x, only.position.y), only.end, Vector2(only.position.x, only.end.y)])
		for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, window):
			for k: int in range(1, part.size() - 1):
				sum += absf((part[k] - part[0]).cross(part[k + 1] - part[0])) * 0.5
	return sum


func check_table() -> void:
	var table := MallornFrames.table()
	var frames := TypedRead.dict(table, "frames")
	check(not frames.is_empty(), "the table names its frames")
	for space: String in frames:
		check(not MallornFrames.cuts(StringName(space), Vector3i.ZERO).is_empty(), "%s: land is cut where the city lays its own" % space)
	var flets := TypedRead.dict(table, "flets")
	for id: String in flets:
		var row := TypedRead.dict(flets, id)
		var rail := TypedRead.text(row, "rail")
		check(rail.is_empty() or MallornFlet.PIECES.has(rail), "%s: a rail the kit has" % id)
		check(rail.is_empty() or not TypedRead.text(row, "said").is_empty(), "%s: a rail only where the room's words give one" % id)
		check(TypedRead.arr(row, "trunk").size() == 2, "%s: a bole stands at a corner of the flet" % id)
		if not TypedRead.text(row, "living_wall").is_empty():
			check_living_walls(row)
		var standing := TypedRead.text(row, "stands")
		check(standing.is_empty() or TreeDeck.mesh_of(MallornFlet.FOLDER + standing) != null, "%s: what stands on the flet is in the kit" % id)
		check(frames.has(TypedRead.text(row, "frame")), "%s: in a frame the city is drawn round" % id)


func check_living_walls(row: Dictionary) -> void:
	var wall := TreeDeck.mesh_of(MallornFlet.LIVING_WALL)
	var drape := TreeDeck.mesh_of(MallornFlet.FOLDER + MallornFlet.DRAPE)
	var screen := TreeDeck.mesh_of(MallornFlet.FOLDER + MallornFlet.PIECES[MallornFlet.SCREEN])
	for opening: int in 4:
		var view := MapRoomView.new()
		view.shell_facts = RoomWalls.new()
		for side: int in 4:
			view.shell_facts.sides.append({ShellFacts.OPENING: side == opening})
		MallornFlet.build(view, row, [])
		var panels: int = 0
		var hanging: int = 0
		var lattice: int = 0
		var ahead := TreeDeck.AHEAD[opening]
		var along := Vector2(-ahead.y, ahead.x)
		var gap: float = TypedRead.num(MallornFrames.screen_opening(), "width") * 0.5
		for child: Node in view.get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null:
				continue
			var many := batch.multimesh
			if many.mesh == wall:
				panels += many.instance_count
			elif many.mesh == drape:
				hanging += many.instance_count
			elif many.mesh == screen:
				lattice += many.instance_count
			var rows := many.buffer
			check(rows.size() == many.instance_count * 12, "each panel has a complete transform")
			for i: int in range(0, rows.size(), 12):
				var bounds: AABB = BatchPoses.from_rows(rows, i) * many.mesh.get_aabb()
				var mid := Vector2(bounds.get_center().x, bounds.get_center().z)
				var reach := Vector2(bounds.size.x, bounds.size.z) * 0.5
				check(mid.dot(ahead) < 0.0 or absf(mid.dot(along)) - reach.dot(along.abs()) >= gap - 0.1, "the way through the screens stays open")
				if many.mesh == wall:
					check(is_equal_approx(bounds.position.y, TreeDeck.TOP), "the living wood rests on the deck")
					check(maxf(absf(mid.x) + reach.x, absf(mid.y) + reach.y) <= Grid.SIZE * 0.5, "the panel stays inside its deck")
		check(panels == 3 and hanging == 6 and lattice == 11, "three closed sides with paired drapes, screens to either side and around the clear corners")
		view.free()


func inside_rooms(points: PackedVector3Array, order: PackedInt32Array, batch: CityBatches.Batch) -> int:
	var found: int = 0
	for at: int in range(0, order.size(), 3):
		var box := AABB(batch.stood * points[order[at]], Vector3.ZERO).expand(batch.stood * points[order[at + 1]]).expand(batch.stood * points[order[at + 2]])
		if batch.clear.any(func(room: AABB) -> bool: return room.intersects(box.grow(-0.001)) or room.has_point(box.get_center())):
			found += 1
	return found


func check_trunks() -> void:
	var said := TypedRead.dict_of(JsonFile.read(TypedRead.text(MallornFrames.row_of(&"space:lorien"), MallornFrames.CITY)))
	var made: Array[CityBatches.Batch] = []
	for part: RefCounted in CityBatches.make(TypedRead.text(MallornFrames.row_of(&"space:lorien"), MallornFrames.CITY)):
		var batch := part as CityBatches.Batch
		if batch != null and batch.file.get_file() in [TRUNK, TRUNK_FAR, TRUNK_FAR_STAIR, STAIR_STEP]:
			made.append(batch)
	var mid := TypedRead.num(said, "mid_to")
	for value: Variant in TypedRead.arr(said, "trees"):
		var row := TypedRead.dict_of(value)
		var spot := MallornFrames.pair(row["at"])
		var hearts: Dictionary[Vector3, bool] = {}
		for batch: CityBatches.Batch in made:
			if Vector2(batch.middle.x, batch.middle.z).is_equal_approx(spot):
				hearts[(batch.middle + batch.box.get_center()).snappedf(0.01)] = true
		check(hearts.size() == 1, "every form of the great tree at %s measures its distance from one point: %s" % [spot, hearts.keys()])
		for far_off: float in [1.0, TypedRead.num(said, "near_to") + 1.0, mid - 1.0, mid + 1.0, mid * 4.0]:
			var drawn := PackedStringArray()
			for batch: CityBatches.Batch in made:
				if Vector2(batch.middle.x, batch.middle.z).is_equal_approx(spot) and far_off >= batch.from and (batch.until == 0.0 or far_off < batch.until):
					drawn.append(batch.file.get_file())
			var wanted := PackedStringArray([TRUNK] if far_off < mid else [TRUNK_FAR])
			if TypedRead.flag(row, "stair"):
				wanted = PackedStringArray([TRUNK, STAIR_STEP] if far_off < mid else [TRUNK_FAR_STAIR])
			check(drawn == wanted, "the great tree at %s seen from %.0f m has the trunk and the stair of that distance once: %s" % [spot, far_off, ", ".join(drawn)])


func check_city() -> void:
	for space: String in TypedRead.dict(MallornFrames.table(), "frames"):
		var made := CityBatches.make(TypedRead.text(MallornFrames.row_of(StringName(space)), MallornFrames.CITY))
		check(made.size() > 20, "%s: the city has its parts" % space)
		var ends: Dictionary[float, bool] = {}
		var begins: Dictionary[float, bool] = {}
		var cleared_leaves := PackedStringArray()
		check(made.any(func(part: RefCounted) -> bool: return part is CityBatches.Sheet and (part as CityBatches.Sheet).inner), "%s: ground under the rooms for one who looks down" % space)
		for part: RefCounted in made:
			var batch := part as CityBatches.Batch
			if batch == null:
				continue
			check(batch.count() > 0, "%s stands somewhere" % batch.file)
			check(batch.wear == "picture" or TreeDeck.mesh_of(MallornFlet.FOLDER + batch.file.get_file()) != null, "%s is a model of the kit" % batch.file)
			if not batch.clear.is_empty():
				cleared_leaves.append(batch.file.get_file())
				var leaves := TreeDeck.mesh_of(MallornFlet.FOLDER + batch.file.get_file())
				var whole: PackedInt32Array = GpuReadback.arrays(leaves, 0)[Mesh.ARRAY_INDEX]
				var thin: Array = GpuReadback.arrays(CityBatches.cleared(leaves, batch.stood, batch.clear), 0)
				var kept: PackedInt32Array = thin[Mesh.ARRAY_INDEX]
				var points: PackedVector3Array = thin[Mesh.ARRAY_VERTEX]
				check(inside_rooms(points, whole, batch) > 0, "%s: the whole tree reaches into the rooms" % batch.file)
				check(inside_rooms(points, kept, batch) == 0, "%s: no leaf is left in the rooms" % batch.file)
				check(kept.size() < whole.size() and kept.size() > whole.size() * 0.6, "%s: only the clumps inside the rooms go: %d of %d" % [batch.file, kept.size(), whole.size()])
			if batch.from > 0.0:
				begins[batch.from] = true
			if batch.until > 0.0:
				ends[batch.until] = true
		check(cleared_leaves == PackedStringArray(["mallorn-crown", "mallorn-sprays", "mallorn-crown-mid", "mallorn-crown-far"]), "%s: every leaf form of the one trunk tree keeps out of the library and the hall: %s" % [space, ", ".join(cleared_leaves)])
		for from: float in begins:
			check(ends.has(from), "%s: a far form begins at %.0f m, where a nearer one ends" % [space, from])
	var city := MallornCity.new()
	root.add_child(city)
	var parts := CityBatches.make(TypedRead.text(MallornFrames.row_of(&"space:lorien"), MallornFrames.CITY))
	city.take(parts)
	var wanted := parts.size()
	city.stand_some(-1)
	var held := city.parts()
	var held_id := held.get_instance_id()
	check(city.get_child_count() == 1 and held.get_child_count() == wanted, "every part is drawn under the one node of the city: %d of %d" % [held.get_child_count(), wanted])
	for node: Node in held.get_children():
		check((node as GeometryInstance3D).material_override != null, "%s wears its material" % node.name)
	var late: CityBatches.Batch
	for part: RefCounted in parts:
		if part is CityBatches.Batch and (part as CityBatches.Batch).wear != "picture":
			late = part as CityBatches.Batch
			break
	check(late != null, "the city has a model to wait for")
	city.drop()
	check(not city.waiting() and city.city.is_empty() and city.get_child_count() == 0, "left behind, the city holds nothing")
	city.stand_late(late, held_id)
	check(city.get_child_count() == 0 and not city.waiting(), "a model that arrives after the player left is hung nowhere")
	city.take(CityBatches.make(TypedRead.text(MallornFrames.row_of(&"space:lorien"), MallornFrames.CITY)))
	city.stand_some(-1)
	city.stand_late(late, held_id)
	check(city.get_child_count() == 1 and city.parts().get_child_count() == wanted, "back again, every part stands once: %d of %d" % [city.parts().get_child_count(), wanted])
	city.free()
	var walked := MallornCity.new()
	root.add_child(walked)
	walked.take(CityBatches.make(TypedRead.text(MallornFrames.row_of(&"space:lorien"), MallornFrames.CITY)))
	var cut: int = parts.filter(func(part: RefCounted) -> bool: return part is CityBatches.Batch and not (part as CityBatches.Batch).clear.is_empty()).size()
	for turn: int in wanted:
		walked.stand_some(0)
	check(walked.waiting() and walked.parts().get_child_count() == wanted - cut, "the leaves are cut beside the game: %d of %d stand" % [walked.parts().get_child_count(), wanted])
	walked.finish()
	check(not walked.waiting() and walked.parts().get_child_count() == wanted, "and then every part stands: %d of %d" % [walked.parts().get_child_count(), wanted])
	walked.free()
