# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const ROOM: String = "116749"
const DIRECTION: String = "east"
const SWING_TIME: float = 2.0
const TURNED: float = 0.3

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var pockets: int = 0
	var drawn_twice: Array[String] = []
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var faces := TypedRead.dict(TypedRead.dict(rows, key), "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var asked := {"room": TypedRead.text(face, "room"), "dir": TypedRead.text(face, "dir")}
			if TypedRead.text(CaveMouth.drawn_of(map, {}, asked), "drawn") != "pocket":
				continue
			pockets += 1
			if TypedRead.text(face, "wall") == "kit":
				drawn_twice.append("%s %s" % [asked["room"], asked["dir"]])
	print("pocket_leaf_smoke: %d way sides with a mouth pocket, %d of them in a kit wall too" % [pockets, drawn_twice.size()])
	check(pockets > 0, "the map has ways through a mouth pocket")
	check(drawn_twice.is_empty(), "one drawer owns an opening, never a pocket and a kit wall: %s" % [drawn_twice.slice(0, 8)])
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit(ROOM)
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, ROOM)
	view.transform = RectIndex.room_transform(map.layout, ROOM, map.layout.frame_of(ROOM))
	await process_frame
	await process_frame
	var ways: Array[WayObject] = []
	for one: WayObject in WayObject.of_view(view):
		one.follow_doors(doors)
		if one.direction() == DIRECTION:
			ways.append(one)
	check(ways.size() == 1, "the mouth at %s %s has one way drawn: %d" % [ROOM, DIRECTION, ways.size()])
	if ways.size() == 1:
		var way: WayObject = ways[0]
		check(way.get_node_or_null(WayObject.FRAME_NODE) == null, "the way draws no second frame in the mouth")
		var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(way)
		check(not leaves.is_empty(), "a door leaf hangs in the mouth")
		var shut: Array[Transform3D] = []
		for leaf: MeshInstance3D in leaves:
			check(leaf.is_visible_in_tree(), "the shut leaf is seen")
			shut.append(leaf.global_transform)
		var face := way.own_face()
		doors.open(doors.key_of(map, ROOM), WayRecords.exit_of(face), true)
		await create_timer(SWING_TIME).timeout
		var after: Array[MeshInstance3D] = WayObject.hung_leaves(way)
		check(after.size() == shut.size(), "the same leaves hang when the exit is open")
		for i: int in range(mini(after.size(), shut.size())):
			var turned: float = after[i].global_basis.get_rotation_quaternion().angle_to(shut[i].basis.get_rotation_quaternion())
			check(turned > TURNED, "the exit opened, the leaf turned: %.2f rad" % turned)
		check(WayFixture.swung_open(way), "open, the leaf stops nobody")
	policy.configure(map, {}, false)
	view.free()
	end_test(0)
