class_name FaceInput
extends RefCounted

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
	var made := FaceInput.new()
	made.id = room
	made.catalogue = map
	made.side_steps = steps
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var ground: RoomFloor = RoomFloor.of(map, overlay, room, knowledge)
	made.ground_facts = ground.facts
	var shells: TileStore = TileStore.of(map)
	made.field = CaveRoomField.in_shell(shells, room) if shells != null and shells.owns(room) else null
	if ground.laid and not BakedRooms.flag(map, room, "aloft"):
		made.floor_mesh = tile_floor if RoomTiles.ground_row(map, room, overlay, knowledge) >= 0 else grid_of(ground.produce())
	made.segment = RoomGroundFrame.whole_ground(map.layout.ground.relief_scale(room))
	return made

static func grid_of(sink: RoomSink) -> ArrayMesh:
	var mesh: ArrayMesh = null
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		if bool((batch["record"] as Dictionary).get("relief", false)):
			GroundProducer.complete(batch)
			mesh = ArrayMesh.new()
			RoomRelief.keep_grid(mesh, batch["arrays"])
	return mesh

func floor_at(local: Vector3) -> float:
	var at: Vector3 = segment * local
	if field != null:
		return field.floor_at(at.x, at.z)
	return DrawnGround.relief_floor(ground_facts, floor_mesh, at)

func cell() -> Vector3i:
	if ground_facts.has_cell():
		return ground_facts.cell()
	if catalogue != null and catalogue.layout != null and catalogue.room_table.has(id):
		return catalogue.layout.cell_of(id)
	return Vector3i.ZERO

func piece_cell() -> Vector3i:
	return piece.get("cell", cell())

func keyed_by_cell() -> bool:
	return not piece.is_empty() or ground_facts.has_cell()

func edge_key(side: int) -> String:
	if not keyed_by_cell():
		return id + ":" + str(side)
	return MapRoomView.cell_edge_key(piece_cell(), side)
