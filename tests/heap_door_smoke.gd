# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HEAPS: Array[String] = ["heap", "boulder", "plug"]
const LIES_LOW: float = 1.6
const LANE_LEAST: float = 0.6
const FLOOR_SLACK: float = 0.1
const IN_ROCK: float = 0.3
const STONE_LEAST: float = 0.6
const SHUT_SHOWS: int = 5
const ROLLS_LEAST: float = 0.5
const LEVEL: float = 0.05
const ROCK_SLACK: float = 0.25
const WAY_LANE: float = 0.7
const ROUND: int = 8
const BACKS: int = 13
const BACK_STEP: float = 0.25
const SAME_PLACE: float = 0.3
const STANDS_LOW: float = 1.5
const FLAT: float = 0.05
const SIZES_SPREAD: float = 0.18
const STONE_SEEN: float = 0.5
const OPENING: float = 0.85
const RAYS := Vector2i(17, 25)
const SILL: float = 0.1
const FAR: float = 20.0

var map: MapCatalogue
var overlay: MapOverlay
var rests: Dictionary = {}
var clear_at: Dictionary = {}
var rounds: Array[String] = []
var rock_round: Array[String] = []
var way_round: Array[String] = []
var prop_round: Array[String] = []
var formation_round: Array[String] = []
var hand_round: Array[String] = []
var picture_round: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var shell: TileStore = TileStore.of(map)
	var tally: Dictionary = {}
	var shown_shut: Array[String] = []
	var standing: Array[String] = []
	var hovering: Array[String] = []
	var in_rock: Array[String] = []
	var in_way: Array[String] = []
	var bare: Array[String] = []
	var few: Array[String] = []
	var sunk: Array[String] = []
	var walled: Array[String] = []
	var spread: Array[float] = []
	var triangles: Array[int] = []
	var cold: Array[float] = []
	var warm: Array[float] = []
	var kept: Array[float] = []
	var guarded: bool = false
	var open_through: Array[String] = []
	var off_tone: Array[String] = []
	var toned: Array[int] = [0]
	var off_shade: Array[String] = []
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var kind: String = TypedRead.text(TypedRead.dict(row, "leaf"), "kind")
		if not kind in HEAPS:
			continue
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if not WayObject.hangs_leaf(row, f) or not map.room_table.has(room):
				continue
			var shelled: bool = not shell.door_leaf(room, direction).is_empty() and shell.door_clear(room, direction).x > 0.0
			if not shelled and kind != "heap":
				continue
			var named := "%s %s (%s%s)" % [room, direction, kind, ", shell" if shelled else ""]
			var group := "%s%s" % [kind, " shell" if shelled else ""]
			tally[group] = int(tally.get(group, 0)) + 1
			policy.configure(map, {}, true)
			policy.visit(room)
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, room)
			view.transform = RectIndex.room_transform(map.layout, room, map.layout.frame_of(room))
			await process_frame
			if kind == "boulder":
				judge_one_stone(view, direction, shell.door_clear(room, direction), named, open_through)
				WayObject.hold_open(view, true)
				policy.learn(room, direction)
				await process_frame
				if shelled:
					judge_tone(view, room, direction, named, off_tone, toned, off_shade)
				WayObject.hold_open(view, true)
				MapProps.build(view, map, overlay)
				await process_frame
				judge_rolled(view, direction, key, named, sunk)
				view.free()
				continue
			if WayObject.covered(row, f) and laid_stones(view, direction).size() > 0:
				shown_shut.append(named)
			policy.learn(room, direction)
			await process_frame
			if laid_stones(view, direction).size() > 0:
				shown_shut.append(named + ", found")
			if shelled:
				var clear: Vector3 = shell.door_clear(room, direction)
				judge_shut(view, direction, clear, named, walled, open_through, spread, triangles)
				judge_one_sided(view, direction, clear, named, open_through)
				judge_tone(view, room, direction, named, off_tone, toned, off_shade)
				if not guarded and NatureKit.available():
					guarded = true
					check_made_once(view, direction, clear)
				time_build(view, direction, clear, cold, warm, kept)
			WayObject.hold_open(view, true)
			await process_frame
			for way: WayObject in WayObject.of_view(view):
				if way.direction() != direction:
					continue
				way.still_leaves()
				for leaf: MeshInstance3D in WayObject.hung_leaves(way):
					WayLid.turn_leaf(view, Door.of(leaf).open_angle, leaf)
				judge(view, way, named, standing, hovering, in_rock, in_way, bare)
			var big: int = stones_of_size(view, direction)
			if big < SHUT_SHOWS:
				few.append("%s: %d" % [named, big])
			view.free()
	policy.configure(map, {}, false)
	check(toned[0] > 0 and off_tone.is_empty(), "rock in a shell's arch wears the room's own wall rock: %d of %d leaves do not, e.g. %s"
			% [off_tone.size(), toned[0], off_tone.slice(0, 8)])
	check(off_shade.is_empty(), "rock in a shell's arch has the tones of the wall beside it: %d of %d leaves do not, e.g. %s"
			% [off_shade.size(), toned[0], off_shade.slice(0, 8)])
	check(sunk.is_empty(), "a door of one boulder rolls aside, level and clear of the way: %d do not, e.g. %s" % [sunk.size(), sunk.slice(0, 8)])
	print("heap_door_smoke: boulders that do not roll aside %d" % sunk.size())
	var apart: Array[String] = []
	var passed_by: Array[String] = []
	for key: String in rests:
		var found: Array = rests[key]
		for other: Array in found.slice(1):
			var first: Array = found[0]
			var near: bool = (first[0] as Vector3).distance_to(other[0]) < SAME_PLACE
			if not near and (first[1] != other[1] or absf(float(first[2]) - float(other[2])) > SAME_PLACE):
				apart.append("%s: %s / %s" % [key, first.slice(1), other.slice(1)])
	for key: String in clear_at:
		var held: Dictionary = clear_at[key]
		if not (held["clear"] as Array).is_empty() and not (held["stands"] as bool):
			passed_by.append(key)
	print("heap_door_smoke: rolled boulders %d; round not clear %d (in rock %d, before another exit %d, on a formation %d); clear place passed by %d, two places for one way %d"
		% [clear_at.size(), rounds.size(), rock_round.size(), way_round.size(), formation_round.size(), passed_by.size(), apart.size()])
	print("heap_door_smoke: in a boulder's round: placed things %d, hand-placed things %d %s, flat wall pictures %d %s"
		% [prop_round.size(), hand_round.size(), hand_round.slice(0, 8), picture_round.size(), picture_round.slice(0, 8)])
	check(passed_by.is_empty(), "a boulder rests clear of rock and exits wherever one side has room: %d do not, e.g. %s" % [passed_by.size(), passed_by.slice(0, 8)])
	check(prop_round.is_empty(), "nothing the game places by itself stands where a rolled boulder rests: %d do, e.g. %s" % [prop_round.size(), prop_round.slice(0, 8)])
	check(apart.is_empty(), "both rooms of one way put the boulder in the same place: %d do not, e.g. %s" % [apart.size(), apart.slice(0, 8)])
	spread.sort()
	triangles.sort()
	if not cold.is_empty():
		for times: Array[float] in [cold, warm, kept]:
			times.sort()
		print("heap_door_smoke: a shut heap has %d triangles (most %d); stone sizes spread %.2f (least %.2f)"
				% [triangles[triangles.size() / 2], triangles[-1], spread[spread.size() / 2], spread[0]])
		print("heap_door_smoke: hanging it takes %.1f ms cold (most %.1f), %.1f with its stones made (most %.1f), %.1f drawn again (most %.1f)"
				% [cold[cold.size() / 2], cold[-1], warm[warm.size() / 2], warm[-1], kept[kept.size() / 2], kept[-1]])
	print("heap_door_smoke: shut in a shell: walled %d, seen through %d" % [walled.size(), open_through.size()])
	check(walled.is_empty(), "shut, the stones are of many sizes, the big ones low, not coursed like a wall: %d are not, e.g. %s"
			% [walled.size(), walled.slice(0, 8)])
	check(open_through.is_empty(), "shut, the heap closes the opening: %d do not, e.g. %s" % [open_through.size(), open_through.slice(0, 8)])
	print("heap_door_smoke: faces by kind %s; shown while shut %d, standing as one piece %d, hovering %d, in rock %d, in the way %d, no stones %d, fewer stones than shut %d"
		% [tally, shown_shut.size(), standing.size(), hovering.size(), in_rock.size(), in_way.size(), bare.size(), few.size()])
	check(not tally.is_empty(), "the map has doors made of a heap of stones")
	check(shown_shut.is_empty(), "shut, no stones lie laid out: %s" % [shown_shut.slice(0, 8)])
	check(standing.is_empty(), "open, no heap stands as one piece: %d do, e.g. %s" % [standing.size(), standing.slice(0, 8)])
	check(bare.is_empty(), "open, the stones lie at the side of the way: %d have none, e.g. %s" % [bare.size(), bare.slice(0, 8)])
	check(few.is_empty(), "open, about as many stones lie as the shut heap shows: %d faces do not, e.g. %s" % [few.size(), few.slice(0, 8)])
	check(hovering.is_empty(), "every stone lies on the ground or on another: %d do not, e.g. %s" % [hovering.size(), hovering.slice(0, 8)])
	check(in_rock.is_empty(), "no stone stands in the wall: %d do, e.g. %s" % [in_rock.size(), in_rock.slice(0, 8)])
	check(in_way.is_empty(), "the way is free: %d are not, e.g. %s" % [in_way.size(), in_way.slice(0, 8)])
	end_test(0)

func judge_rolled(view: MapRoomView, direction: String, key: String, named: String, sunk: Array[String]) -> void:
	var seen: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		way.still_leaves()
		var node := way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			seen += 1
			var into_way: Transform3D = node.global_transform.affine_inverse()
			WayLid.turn_leaf(view, 0.0, leaf)
			var shut: AABB = into_way * leaf.global_transform * leaf.mesh.get_aabb()
			var closed: AABB = whole_stone(view, leaf)
			WayLid.turn_leaf(view, Door.of(leaf).open_angle, leaf)
			var open: AABB = into_way * leaf.global_transform * leaf.mesh.get_aabb()
			var moved: Vector3 = open.get_center() - shut.get_center()
			if not leaf.is_visible_in_tree() or absf(moved.y) > LEVEL or absf(moved.x) < ROLLS_LEAST \
					or (open.position.x < LANE_LEAST and open.end.x > -LANE_LEAST):
				sunk.append("%s: moved %s, open from %.2f to %.2f across" % [named, moved, open.position.x, open.end.x])
			judge_round(view, direction, key, named, closed, whole_stone(view, leaf))
	if seen == 0:
		sunk.append("%s: no leaf" % named)

func whole_stone(view: MapRoomView, leaf: MeshInstance3D) -> AABB:
	var into_view: Transform3D = view.global_transform.affine_inverse()
	var box: AABB = into_view * leaf.global_transform * leaf.mesh.get_aabb()
	for found: Node in leaf.get_children():
		var part := found as MeshInstance3D
		if part != null and part.mesh == leaf.mesh:
			box = box.merge(into_view * part.global_transform * part.mesh.get_aabb())
	return box

func judge_round(view: MapRoomView, direction: String, key: String, named: String, shut: AABB, open: AABB) -> void:
	var side: int = Grid.SIDES.find(direction)
	var into: Vector3 = -RectIndex.side_normal(side)
	var along: Vector3 = Vector3.RIGHT if absf(into.z) > 0.5 else Vector3.FORWARD
	var faces := TypedRead.dict(TypedRead.dict(WayRecords.sides(map), key), "faces")
	var door: Vector3 = Vector3.ZERO
	for f: String in faces:
		var face := TypedRead.dict(faces, f)
		if TypedRead.text(face, "room") == view.id and TypedRead.text(face, "dir") == direction:
			door = WayObject.window_transform(face).origin
	var middle: Vector3 = open.get_center()
	var found: Array = rests.get(key, [])
	found.append([view.transform * middle, signf((middle - shut.get_center()).dot(along)), (middle - door).dot(into)])
	rests[key] = found
	var half := Vector2(absf(along.dot(open.size)), absf(into.dot(open.size))) * 0.5
	var free: Array[String] = []
	for hand: float in [1.0, -1.0]:
		for step: int in range(BACKS):
			var at: Vector3 = shut.get_center() + along * (hand * absf((middle - shut.get_center()).dot(along)))
			at += into * (step * BACK_STEP - (at - door).dot(into))
			if barred(view, direction, at, along, into, half).is_empty():
				free.append("%d:%d" % [int(hand), step])
	var faults: Array[String] = barred(view, direction, middle, along, into, half)
	var held: Dictionary = clear_at.get(key, {"clear": free, "stands": true})
	held["clear"] = (held["clear"] as Array).filter(func(place: String) -> bool: return free.has(place))
	held["stands"] = bool(held["stands"]) and faults.is_empty()
	clear_at[key] = held
	if not faults.is_empty():
		rounds.append(named)
	if faults.has("rock"):
		rock_round.append(named)
	if faults.has("way"):
		way_round.append(named)
	if faults.has("formation"):
		formation_round.append(named)
	var group := view.get_node_or_null("Props") as Node3D
	for child: Node in (group.get_children() if group != null else ([] as Array[Node])):
		var holder := child as Node3D
		if holder == null or not holder.visible:
			continue
		var box: AABB = group.transform * holder.transform * MapProps.extent_of(holder)
		if box.position.y >= STANDS_LOW or box.size.length_squared() <= 0.0 or not in_round(box.get_center(), middle, along, into, half):
			continue
		var list: Array[String] = hand_round if holder.has_meta("exact") else (picture_round if minf(box.size.x, box.size.z) <= FLAT else prop_round)
		if not list.has(named):
			list.append(named)

func barred(view: MapRoomView, direction: String, middle: Vector3, along: Vector3, into: Vector3, half: Vector2) -> Array[String]:
	var field: CaveRoomField = CaveRoomField.of(view)
	var out: Array[String] = []
	var solid: Array[Vector3] = CaveFormations.footprints_of(field, TileStore.of(map).formation_kinds)
	for index: int in range(ROUND * 2 + 1):
		var reach: float = 0.0 if index == 0 else (1.0 if index <= ROUND else 0.5)
		var angle: float = TAU * index / ROUND
		var point: Vector3 = middle + along * (cos(angle) * reach * half.x) + into * (sin(angle) * reach * half.y)
		if field != null and field.depth_at(point.x, point.z) < -ROCK_SLACK and not out.has("rock"):
			out.append("rock")
		for circle: Vector3 in solid:
			if Vector2(point.x - circle.x, point.z - circle.y).length() < circle.z and not out.has("formation"):
				out.append("formation")
		var flat := Vector3(point.x, 0.0, point.z)
		for named: String in map.exits_of(view.id):
			var other: int = Grid.SIDES.find(named)
			if other < 0 or named == direction:
				continue
			var way: Vector3 = RectIndex.side_normal(other)
			if flat.dot(way) > 0.0 and flat.cross(way).length() < WAY_LANE and not out.has("way"):
				out.append("way")
	return out

func in_round(point: Vector3, middle: Vector3, along: Vector3, into: Vector3, half: Vector2) -> bool:
	var off: Vector3 = point - middle
	var x: float = off.dot(along) / maxf(half.x, 0.01)
	var y: float = off.dot(into) / maxf(half.y, 0.01)
	return x * x + y * y < 1.0

func laid_stones(view: MapRoomView, direction: String) -> Array[Node]:
	var out: Array[Node] = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			for pile: Node in way.find_children("DoorPile*", "Node3D", true, false):
				if (pile as Node3D).is_visible_in_tree():
					out.append_array(pile.get_children())
	return out

func stones_of_size(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for node: Node in laid_stones(view, direction):
		var stone := node as MeshInstance3D
		if stone == null or stone.mesh == null:
			continue
		var box: AABB = stone.global_transform * stone.mesh.get_aabb()
		if maxf(box.size.x, box.size.z) >= STONE_LEAST:
			count += 1
	return count

func judge_tone(view: MapRoomView, room: String, direction: String, named: String, off_tone: Array[String], toned: Array[int],
		off_shade: Array[String]) -> void:
	var wall: Material = RockMass.shell_face(map, room)
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			toned[0] += 1
			for surface: int in range(leaf.mesh.get_surface_count()):
				if leaf.get_active_material(surface) != wall:
					off_tone.append(named)
					break
			if not shaded_as_wall(view, leaf):
				off_shade.append(named)

func shaded_as_wall(view: MapRoomView, leaf: MeshInstance3D) -> bool:
	var above := leaf.get_parent() as Node3D
	var at: Transform3D = view.global_transform.affine_inverse() * above.global_transform * Door.of(leaf).transform_at(0.0)
	var shut: AABB = CaveRoomField.of(view).to_rock * at * leaf.mesh.get_aabb()
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	WayRubbleLook.wall_points(TileStore.of(map), view.id, map.layout.cell_of(view.id).z,
			shut.grow(2.0 * WayRubbleLook.TONE_ROUND), points, colours)
	var beside: Dictionary[Color, bool] = {}
	for colour: Color in colours:
		beside[colour] = true
	for surface: int in range(leaf.mesh.get_surface_count()):
		var own: Variant = GpuReadback.arrays(leaf.mesh, surface)[Mesh.ARRAY_COLOR]
		if own == null or (own as PackedColorArray).is_empty():
			return false
		for colour: Color in own as PackedColorArray:
			if not beside.has(colour):
				return false
	return true

func judge_shut(view: MapRoomView, direction: String, clear: Vector3, named: String, walled: Array[String],
		open_through: Array[String], spread: Array[float], triangles: Array[int]) -> void:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			var faces: PackedVector3Array = faces_of(leaf)
			triangles.append(faces.size() / 3)
			var sizes: Vector2 = sizes_of_stones(faces)
			spread.append(sizes.x)
			if sizes.x < SIZES_SPREAD or sizes.y >= 0.0:
				walled.append("%s: sizes spread %.2f, the bigger lie %.2f higher" % [named, sizes.x, sizes.y])
			see_through(faces, clear, named, open_through)

func judge_one_sided(view: MapRoomView, direction: String, clear: Vector3, named: String, open_through: Array[String]) -> void:
	var side: int = Grid.SIDES.find(direction)
	if side < 0:
		return
	for face: int in [-1, 1]:
		var holder := Node3D.new()
		view.add_child(holder)
		var leaf: MeshInstance3D = hung_heap(view, holder, side, clear, face)
		if leaf != null:
			see_through(faces_of(leaf), clear, "%s, one-sided %d" % [named, face], open_through)
		view.remove_child(holder)
		holder.free()

func judge_one_stone(view: MapRoomView, direction: String, clear: Vector3, named: String, open_through: Array[String]) -> void:
	var side: int = Grid.SIDES.find(direction)
	for face: int in [-1, 0, 1]:
		var holder := Node3D.new()
		view.add_child(holder)
		var leaf: MeshInstance3D = hung_heap(view, holder, side, clear, face, true)
		check(leaf != null, "%s: one stone hangs, one-sided %d" % [named, face])
		if leaf != null:
			see_through(faces_of(leaf), clear, "%s, one stone %d" % [named, face], open_through)
		view.remove_child(holder)
		holder.free()

func hung_heap(view: MapRoomView, holder: Node3D, side: int, clear: Vector3, face: int = 0, one_stone: bool = false) -> MeshInstance3D:
	WayRubbleLook.hang(view, holder, Transform3D.IDENTITY, side, clear, RockSkin.country(), face, null, one_stone)
	return holder.find_child(WayLooks.PIECE, true, false) as MeshInstance3D

func faces_of(leaf: MeshInstance3D) -> PackedVector3Array:
	var faces := PackedVector3Array()
	gather(leaf, Door.of(leaf).frame.affine_inverse() * leaf.transform, faces)
	return faces

func see_through(faces: PackedVector3Array, clear: Vector3, named: String, open_through: Array[String]) -> void:
	var shape := TriangleMesh.new()
	shape.create_from_faces(faces)
	for from: float in [-1.0, 1.0]:
		var through: int = 0
		for k: int in range(RAYS.x):
			for j: int in range(RAYS.y):
				var at := Vector3(lerpf(-OPENING, OPENING, k / float(RAYS.x - 1)) * clear.x,
						lerpf(SILL, OPENING * clear.y, j / float(RAYS.y - 1)), from * FAR)
				var hit: Dictionary = shape.intersect_ray(at, Vector3(0.0, 0.0, -from))
				if hit.is_empty():
					through += 1
		if through > 0:
			open_through.append("%s: %d rays" % [named, through])

func check_made_once(view: MapRoomView, direction: String, clear: Vector3) -> void:
	var side: int = Grid.SIDES.find(direction)
	ModelMeshes.forget("heap_")
	for piece: Callable in WayObject.prepare(map):
		piece.call()
	var stones: Dictionary[String, Mesh] = ModelMeshes.made(WayRubbleLook.HEAP_KEY)
	var holder := Node3D.new()
	view.add_child(holder)
	var first: MeshInstance3D = hung_heap(view, holder, side, clear)
	var other := Node3D.new()
	view.add_child(other)
	var again: MeshInstance3D = hung_heap(view, other, side, clear)
	var after: Dictionary[String, Mesh] = ModelMeshes.made(WayRubbleLook.HEAP_KEY)
	check(not stones.is_empty() and after == stones,
			"the fill makes the stones of a heap, so hanging one makes none: %d made before, %d after" % [stones.size(), after.size()])
	check(first != null and again != null and is_same(first.mesh, again.mesh), "a heap drawn again is not merged again")
	for each: Node3D in [holder, other]:
		view.remove_child(each)
		each.free()
	ModelMeshes.forget("heap_")
	var most: float = 0.0
	for piece: Callable in WayRubbleLook.warm_pieces():
		var from: int = Time.get_ticks_usec()
		piece.call()
		most = maxf(most, (Time.get_ticks_usec() - from) / 1000.0)
	print("heap_door_smoke: the longest of the fill's pieces for the heap's stones takes %.1f ms" % most)

func time_build(view: MapRoomView, direction: String, clear: Vector3, cold: Array[float], warm: Array[float], kept: Array[float]) -> void:
	var side: int = Grid.SIDES.find(direction)
	if side < 0:
		return
	var passes: Dictionary = {"heap_": cold, "heap_piled:": warm, "": kept}
	for forgot: String in passes:
		if not forgot.is_empty():
			ModelMeshes.forget(forgot)
		var holder := Node3D.new()
		view.add_child(holder)
		var from: int = Time.get_ticks_usec()
		WayRubbleLook.hang(view, holder, Transform3D.IDENTITY, side, clear, RockSkin.country())
		var times: Array[float] = passes[forgot]
		times.append((Time.get_ticks_usec() - from) / 1000.0)
		view.remove_child(holder)
		holder.free()

func sizes_of_stones(faces: PackedVector3Array) -> Vector2:
	var welded: Dictionary[Vector3, int] = {}
	var joined := PackedInt32Array()
	var of := PackedInt32Array()
	for point: Vector3 in faces:
		var key: Vector3 = point.snappedf(0.0001)
		if not welded.has(key):
			welded[key] = joined.size()
			joined.append(joined.size())
		of.append(welded[key])
	for k: int in range(0, of.size(), 3):
		for corner: int in range(1, 3):
			var first: int = root_of(joined, of[k])
			joined[root_of(joined, of[k + corner])] = first
	var boxes: Dictionary[int, AABB] = {}
	for k: int in range(faces.size()):
		var part: int = root_of(joined, of[k])
		boxes[part] = boxes[part].expand(faces[k]) if boxes.has(part) else AABB(faces[k], Vector3.ZERO)
	var stones: Array[Vector2] = []
	for box: AABB in boxes.values():
		if box.get_longest_axis_size() >= STONE_SEEN:
			stones.append(Vector2(box.get_longest_axis_size(), box.get_center().y))
	if stones.size() < 2:
		return Vector2.ZERO
	stones.sort()
	var mean: float = 0.0
	for stone: Vector2 in stones:
		mean += stone.x / stones.size()
	var variance: float = 0.0
	var higher: float = 0.0
	var half: int = stones.size() / 2
	for k: int in range(stones.size()):
		variance += (stones[k].x - mean) ** 2 / stones.size()
		if k < half:
			higher -= stones[k].y / half
		elif k >= stones.size() - half:
			higher += stones[k].y / half
	return Vector2(sqrt(variance) / mean, higher)

func root_of(joined: PackedInt32Array, at: int) -> int:
	while joined[at] != at:
		at = joined[at]
	return at

func gather(node: Node3D, local: Transform3D, faces: PackedVector3Array) -> void:
	var piece := node as MeshInstance3D
	if piece != null and piece.mesh != null:
		for point: Vector3 in piece.mesh.get_faces():
			faces.append(local * point)
	for child: Node in node.get_children():
		if child is Node3D:
			gather(child as Node3D, local * (child as Node3D).transform, faces)

func judge(view: MapRoomView, way: WayObject, named: String, standing: Array[String], hovering: Array[String], in_rock: Array[String],
		in_way: Array[String], bare: Array[String]) -> void:
	var node := way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
	if node == null:
		bare.append(named)
		return
	var into_view: Transform3D = view.global_transform.affine_inverse()
	var into_way: Transform3D = node.global_transform.affine_inverse()
	var boxes: Array[AABB] = []
	var stones: Array[MeshInstance3D] = []
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var stone := found as MeshInstance3D
		if stone.is_visible_in_tree() and stone.mesh != null and stone.name != &"DoorVines" and not stone.name.begins_with("DoorShoulder"):
			stones.append(stone)
			boxes.append(into_view * stone.global_transform * stone.mesh.get_aabb())
	if stones.is_empty():
		bare.append(named)
		return
	var field: CaveRoomField = CaveRoomField.of(view)
	var judged: Dictionary = {}
	for k: int in range(stones.size()):
		var box: AABB = boxes[k]
		var middle: Vector3 = box.get_center()
		var local: AABB = into_way * stones[k].global_transform * stones[k].mesh.get_aabb()
		if box.size.y > LIES_LOW:
			judged["standing"] = "%.1f high" % box.size.y
		var foot: Vector3 = local.get_center()
		foot.y = RoomDoors.ground_at(view, node, Transform3D.IDENTITY, foot)
		var floor_y: float = field.floor_at(middle.x, middle.z) if field != null else (into_view * node.global_transform * foot).y
		var held: bool = box.position.y <= floor_y + FLOOR_SLACK
		for other: int in range(stones.size()):
			var under: AABB = boxes[other]
			if other != k and under.position.y < box.position.y and under.end.y >= box.position.y \
					and under.position.x < box.end.x and under.end.x > box.position.x and under.position.z < box.end.z and under.end.z > box.position.z:
				held = true
		if not held:
			judged["hovering"] = "foot %.2f, floor %.2f" % [box.position.y, floor_y]
		if field != null and field.depth_at(middle.x, middle.z) < minf(box.size.x, box.size.z) * IN_ROCK:
			judged["in_rock"] = "depth %.2f, stone %.2f wide" % [field.depth_at(middle.x, middle.z), box.size.x]
		if local.position.x < LANE_LEAST and local.end.x > -LANE_LEAST:
			judged["in_way"] = "from %.2f to %.2f across" % [local.position.x, local.end.x]
	var lists: Dictionary = {"standing": standing, "hovering": hovering, "in_rock": in_rock, "in_way": in_way}
	for what: String in judged:
		var list: Array[String] = lists[what]
		list.append("%s: %s" % [named, judged[what]])
