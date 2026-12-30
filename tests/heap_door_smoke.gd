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

var map: MapCatalogue
var overlay: MapOverlay
var rests: Dictionary = {}
var clear_at: Dictionary = {}
var rounds: Array[String] = []
var rock_round: Array[String] = []
var way_round: Array[String] = []
var prop_round: Array[String] = []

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
				WayObject.hold_open(view, true)
				policy.learn(room, direction)
				await process_frame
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
			var row: Dictionary = TypedRead.dict(WayRecords.sides(map), key)
			policy.configure(map, {}, true)
			var best: Vector2 = WayRubbleLook.resting(map, row)
			var shares: Array[String] = []
			for text: String in held["clear"]:
				var line := text + " ="
				for place: Dictionary in WayRubbleLook.rest_places(map, row):
					line += " %.2f(half %.2f deep %.2f at %s)" % [WayRubbleLook.free_share(place, float(text.get_slice(":", 0)), int(text.get_slice(":", 1)) * 0.25), place["half"], place["deep"], place["at"]]
				shares.append(line)
			print("PROBE %s best %s shares %s seen %s" % [key, best, shares.slice(0, 2), held.get("seen", [])])
	print("heap_door_smoke: rolled boulders %d; round not clear %d (in rock %d, before another exit %d, on a prop %d); clear place passed by %d, two places for one way %d"
		% [clear_at.size(), rounds.size(), rock_round.size(), way_round.size(), prop_round.size(), passed_by.size(), apart.size()])
	check(passed_by.is_empty(), "a boulder rests clear of rock and exits wherever one side has room: %d do not, e.g. %s" % [passed_by.size(), passed_by.slice(0, 8)])
	check(prop_round.is_empty(), "nothing stands where a rolled boulder rests: %d do, e.g. %s" % [prop_round.size(), prop_round.slice(0, 8)])
	check(apart.is_empty(), "both rooms of one way put the boulder in the same place: %d do not, e.g. %s" % [apart.size(), apart.slice(0, 8)])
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
	var seen_now: Array = held.get("seen", [])
	seen_now.append("room %s half %s middle %s shut %s faults %s door %s" % [view.id, half, middle, shut.get_center(), faults, door])
	held["seen"] = seen_now
	clear_at[key] = held
	if not faults.is_empty():
		rounds.append(named)
	if faults.has("rock"):
		rock_round.append(named)
	if faults.has("way"):
		way_round.append(named)
	for standing: AABB in standing_things(view):
		if in_round(standing.get_center(), middle, along, into, half):
			prop_round.append(named)
			print("PROBEPROP %s %s size %s middle %s half %s" % [named, standing, standing.size, middle, half])
			break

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

func standing_things(view: MapRoomView) -> Array[AABB]:
	var out: Array[AABB] = []
	var group := view.get_node_or_null("Props") as Node3D
	if group != null:
		for child: Node in group.get_children():
			var holder := child as Node3D
			if holder == null or not holder.visible:
				continue
			var box: AABB = group.transform * holder.transform * MapProps.extent_of(holder)
			if box.position.y < STANDS_LOW and minf(box.size.x, box.size.z) > FLAT:
				out.append(box)
	return out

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
