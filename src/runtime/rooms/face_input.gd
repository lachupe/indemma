class_name FaceInput
extends RefCounted
const LapSpy_face_input = preload("res://tools/lap_spy.gd")

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

var id: String = ""
var catalogue: MapCatalogue = null
var normals: Array[Vector3] = NORMALS
var side_steps: Array[Dictionary] = []
var ground_facts := RoomGroundFacts.new()
var field: CaveRoomField = null
var floor_mesh: ArrayMesh = null
var segment := Transform3D.IDENTITY
var piece: Dictionary = {}

static func of_room(map: MapCatalogue, overlay: MapOverlay, room: String, steps: Array[Dictionary], tile_floor: ArrayMesh) -> FaceInput:
	LapSpy_face_input.lap("face_input:17")
	var made := FaceInput.new()
	LapSpy_face_input.lap("face_input:18")
	made.id = room
	LapSpy_face_input.lap("face_input:19")
	made.catalogue = map
	LapSpy_face_input.lap("face_input:20")
	made.side_steps = steps
	LapSpy_face_input.lap("face_input:21")
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(map)
	LapSpy_face_input.lap("face_input:22")
	var ground: RoomFloor = RoomFloor.of(map, overlay, room, knowledge)
	LapSpy_face_input.lap("face_input:23")
	made.ground_facts = ground.facts
	LapSpy_face_input.lap("face_input:24")
	made.field = CaveRoomField.of_room(map, room)
	LapSpy_face_input.lap("face_input:25")
	if ground.laid and not BakedRooms.flag(map, room, "aloft"):
		LapSpy_face_input.lap("face_input:26")
		made.floor_mesh = tile_floor if RoomTiles.ground_row(map, room, overlay, knowledge) >= 0 else grid_of(ground.produce())
	LapSpy_face_input.lap("face_input:27")
	made.segment = RoomGroundFrame.whole_ground(map.layout.ground.relief_scale(room))
	LapSpy_face_input.lap("face_input:28")
	return made

static func grid_of(sink: RoomSink) -> ArrayMesh:
	LapSpy_face_input.lap("face_input:31")
	var mesh: ArrayMesh = null
	LapSpy_face_input.lap("face_input:32")
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		LapSpy_face_input.lap("face_input:33")
		if bool((batch["record"] as Dictionary).get("relief", false)):
			LapSpy_face_input.lap("face_input:34")
			GroundProducer.complete(batch)
			LapSpy_face_input.lap("face_input:35")
			mesh = ArrayMesh.new()
			LapSpy_face_input.lap("face_input:36")
			RoomRelief.keep_grid(mesh, batch["arrays"])
	LapSpy_face_input.lap("face_input:37")
	return mesh

func floor_at(local: Vector3) -> float:
	LapSpy_face_input.lap("face_input:40")
	var at: Vector3 = segment * local
	LapSpy_face_input.lap("face_input:41")
	if field != null:
		LapSpy_face_input.lap("face_input:42")
		return field.floor_at(at.x, at.z)
	LapSpy_face_input.lap("face_input:43")
	return DrawnGround.relief_floor(ground_facts, floor_mesh, at)

func cell() -> Vector3i:
	LapSpy_face_input.lap("face_input:46")
	if ground_facts.has_cell():
		LapSpy_face_input.lap("face_input:47")
		return ground_facts.cell()
	LapSpy_face_input.lap("face_input:48")
	if catalogue != null and catalogue.layout != null and catalogue.room_table.has(id):
		LapSpy_face_input.lap("face_input:49")
		return catalogue.layout.cell_of(id)
	LapSpy_face_input.lap("face_input:50")
	return Vector3i.ZERO

func piece_cell() -> Vector3i:
	LapSpy_face_input.lap("face_input:53")
	return piece.get("cell", cell())

func keyed_by_cell() -> bool:
	LapSpy_face_input.lap("face_input:56")
	return not piece.is_empty() or ground_facts.has_cell()

func edge_key(side: int) -> String:
	LapSpy_face_input.lap("face_input:59")
	if not keyed_by_cell():
		LapSpy_face_input.lap("face_input:60")
		return id + ":" + str(side)
	LapSpy_face_input.lap("face_input:61")
	return MapRoomView.cell_edge_key(piece_cell(), side)
