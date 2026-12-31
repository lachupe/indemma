# tier: fast
extends "res://tests/test_support.gd"

const TOLERANCE: float = 0.05
const CURTAIN_MODEL: String = "res://assets/props/meshy-east-temple/Temple_Dark_Curtain.glb"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func make_view(id: String, kit: String) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.normals = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	view.side_kits = [kit, kit, kit, kit]
	view.door_faces = [3, 3, 3, 3]
	view.door_entries = [{}, {}, {}, {}]
	return view

func make_piece_record(mesh_idx: int, role_idx: int, yaw: float, edge_idx: int) -> PackedByteArray:
	var rec := PackedByteArray()
	rec.resize(SidePieces.RECORD)
	rec.encode_u16(SidePieces.MESH_AT, mesh_idx)
	rec[1] = role_idx | SidePieces.CLOSES_BIT
	rec.encode_u16(2, 0)
	rec.encode_u16(4, 0)
	rec.encode_s16(6, 0)
	rec.encode_u16(8, int(round(fposmod(yaw, TAU) / TAU * 65535.0)))
	rec.encode_u16(10, 200)
	rec.encode_u16(12, 415)
	rec[14] = 0
	rec[15] = 0
	rec[16] = 1
	rec.encode_u32(17, edge_idx)
	rec[0] = 0
	return rec

func make_baked_pieces(key: String) -> SidePieces:
	var pieces := SidePieces.new()
	pieces.loaded = true
	pieces.meshes = PackedStringArray(["kit:house_parts/bree/stone-wall-half", "kit:house_parts/bree/stone-wall-half:lining"])
	pieces.roles = PackedStringArray(["kit_wall", "kit_lining"])
	pieces.edges = PackedStringArray([key])
	pieces.edge_index = {key: 0}
	pieces.closed = PackedByteArray([1])
	pieces.joined = PackedByteArray([0])
	pieces.kit_edges = PackedByteArray([1])
	pieces.plain_edges = PackedByteArray([0])
	pieces.room_a = PackedStringArray(["1"])
	pieces.room_b = PackedStringArray(["2"])
	pieces.kit_meshes = {
		"kit:house_parts/bree/stone-wall-half": {"path": "res://assets/house_parts/bree/stone-wall-half.glb", "width": 2.0, "height": 4.15, "depth": 0.5, "mirror": false},
		"kit:house_parts/bree/stone-wall-half:lining": {"path": "res://assets/house_parts/bree/stone-wall-half.glb", "width": 2.0, "height": 4.15, "depth": 1.0, "mirror": false, "flat": 0.15},
	}
	var raw := PackedByteArray()
	raw.append_array(make_piece_record(0, 0, PI * 0.5, 0))
	raw.append_array(make_piece_record(1, 1, PI * 1.5, 0))
	pieces.data = raw
	pieces.count = 2
	pieces.tiles = {Vector2i(0, 0): Vector2i(0, 2)}
	pieces.add_room_tile("1", Vector4i(0, 0, 0, 0))
	pieces.add_room_tile("2", Vector4i(0, 0, 0, 0))
	return pieces

func leaf_backs(holder: Node3D) -> Dictionary:
	var backs: Dictionary = {}
	for child: Node in holder.get_children():
		var mesh_node := child as MeshInstance3D
		if mesh_node == null or str(mesh_node.get_meta("made", "")) != "cloth":
			continue
		var face: int = int(mesh_node.get_meta("face", 0))
		var box: AABB = mesh_node.transform * mesh_node.mesh.get_aabb()
		backs[face] = box.end.z if face == 1 else box.position.z
	return backs

func run() -> void:
	var stone_wall: Mesh = CaveKit.mesh("wall", "worked", "bree_stone_blind")
	check(stone_wall != null, "the stone house wall mesh is installed")
	if stone_wall == null:
		end_test(1)
		return
	var stone_face: float = -stone_wall.get_aabb().position.z * CaveKit.FACE_DEPTH

	var view := make_view("1", "bree_stone_blind")
	var carved: Dictionary = {"named": "curtain", "file": CURTAIN_MODEL} if ResourceLoader.exists(CURTAIN_MODEL) else {}

	var kit_holder := Node3D.new()
	WayLooks.hang_cloth_leaf(view, kit_holder, kit_holder, Transform3D.IDENTITY, 2, "worked", Vector2(4.0, 4.4), "folded", carved, 0.6, null)
	var kit_backs: Dictionary = leaf_backs(kit_holder)
	check(kit_backs.has(1) and kit_backs.has(2), "kit wall curtain hangs on both faces")
	if kit_backs.has(1):
		var gap_1: float = absf(absf(float(kit_backs[1])) - stone_face)
		check(gap_1 <= TOLERANCE, "kit wall curtain face 1 back %.3f lies on wall face %.3f (gap %.3f <= %.2f)" % [float(kit_backs[1]), -stone_face, gap_1, TOLERANCE])
	if kit_backs.has(2):
		var gap_2: float = absf(absf(float(kit_backs[2])) - stone_face)
		check(gap_2 <= TOLERANCE, "kit wall curtain face 2 back %.3f lies on wall face %.3f (gap %.3f <= %.2f)" % [float(kit_backs[2]), stone_face, gap_2, TOLERANCE])
	kit_holder.free()

	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "1", "name": "Passage", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["INDOORS"]},
		"exits": {"east": {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "curtain", "outgoing": ["2"]}}})
	map.index_room({"room_id": "2", "server_id": "2", "name": "Study", "map_position_enu": [1, 0, 0], "fields": {"terrain": ["INDOORS"]},
		"exits": {"west": {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "curtain", "outgoing": ["1"]}}})
	BakedFixture.rooms(map)
	check_eq(BakedFixture.ways(map), "", "synthetic rooms have baked edges")
	var edge_key: String = "1:east|2:west"
	var ways: BakedEdges = BakedEdges.of(map)
	ways.bake_pieces = make_baked_pieces(edge_key)

	var baked_holder := Node3D.new()
	WayLooks.hang_cloth_leaf(view, baked_holder, baked_holder, Transform3D.IDENTITY, 2, "worked", Vector2(4.0, 4.4), "folded", carved, 0.6, map)
	var baked_backs: Dictionary = leaf_backs(baked_holder)
	check(baked_backs.has(1) and baked_backs.has(2), "baked wall curtain hangs on both faces")
	if baked_backs.has(1):
		var gap_own: float = absf(absf(float(baked_backs[1])) - stone_face)
		check(gap_own <= TOLERANCE, "baked owning wall curtain back %.3f lies on wall face %.3f (gap %.3f <= %.2f)" % [float(baked_backs[1]), -stone_face, gap_own, TOLERANCE])
	if baked_backs.has(2):
		var lining_face: float = 0.15
		var gap_lining: float = absf(absf(float(baked_backs[2])) - lining_face)
		check(gap_lining <= TOLERANCE, "baked lining wall curtain back %.3f lies on lining face %.3f (gap %.3f <= %.2f)" % [float(baked_backs[2]), lining_face, gap_lining, TOLERANCE])
	baked_holder.free()

	var course_holder := Node3D.new()
	WayLooks.hang_cloth_leaf(view, course_holder, course_holder, Transform3D.IDENTITY, 2, "", Vector2(2.0, 2.5), "folded", {}, 0.6, null)
	var course_backs: Dictionary = leaf_backs(course_holder)
	check(course_backs.has(1) and course_backs.has(2), "course wall curtain hangs on both faces")
	if course_backs.has(1):
		var gap_c1: float = absf(absf(float(course_backs[1])) - 0.3)
		check(gap_c1 <= TOLERANCE, "course wall curtain face 1 back %.3f lies on 0.30 face (gap %.3f <= %.2f)" % [float(course_backs[1]), gap_c1, TOLERANCE])
	course_holder.free()
	view.free()
	if not failed:
		print("PASS: curtains seat flush against kit, baked wall+lining, and course wall faces (stone=%.2f)" % stone_face)
	end_test(1 if failed else 0)
