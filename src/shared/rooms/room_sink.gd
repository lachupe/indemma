class_name RoomSink
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const GROUND: StringName = &"ground"
const ARRAYS: PackedStringArray = ["vertex", "normal", "uv2", "index"]
const SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]

var id: String = ""
var frame: String = ""
var storey: int = 0
var cell: Vector2i = Vector2i.ZERO
var prop_plan: Dictionary = {}
var batches: Array[Dictionary] = []
var floors: Array[ArrayMesh] = []

func _init(room: String = "") -> void:
	LapSpy.lap("room_sink:17")
	id = room

func add(part: StringName, key: String, arrays: Array, record: Dictionary) -> Dictionary:
	LapSpy.lap("room_sink:20")
	var batch: Dictionary = {"part": part, "key": key, "arrays": arrays, "record": record}
	LapSpy.lap("room_sink:21")
	batches.append(batch)
	LapSpy.lap("room_sink:22")
	return batch

func of_part(part: StringName) -> Array[Dictionary]:
	LapSpy.lap("room_sink:25")
	var found: Array[Dictionary] = []
	LapSpy.lap("room_sink:26")
	for batch: Dictionary in batches:
		LapSpy.lap("room_sink:27")
		var held: StringName = batch["part"]
		LapSpy.lap("room_sink:28")
		if held == part:
			LapSpy.lap("room_sink:29")
			found.append(batch)
	LapSpy.lap("room_sink:30")
	return found

static func whole(batch: Dictionary) -> bool:
	LapSpy.lap("room_sink:33")
	return not (batch["arrays"] as Array).is_empty()

func to_emit() -> Dictionary:
	LapSpy.lap("room_sink:36")
	var rows: Array = []
	LapSpy.lap("room_sink:37")
	var records: Array = []
	LapSpy.lap("room_sink:38")
	for batch: Dictionary in batches:
		LapSpy.lap("room_sink:39")
		GroundProducer.complete(batch)
		LapSpy.lap("room_sink:40")
		var arrays: Array = batch["arrays"]
		LapSpy.lap("room_sink:41")
		if arrays.size() <= Mesh.ARRAY_INDEX or arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_INDEX] == null:
			LapSpy.lap("room_sink:42")
			continue
		LapSpy.lap("room_sink:43")
		var row: Dictionary = {"key": batch["key"]}
		LapSpy.lap("room_sink:44")
		for k: int in range(ARRAYS.size()):
			LapSpy.lap("room_sink:45")
			var held: Variant = arrays[SLOTS[k]] if arrays.size() > SLOTS[k] else null
			LapSpy.lap("room_sink:46")
			if held != null:
				LapSpy.lap("room_sink:47")
				row[ARRAYS[k]] = held.to_byte_array()
		LapSpy.lap("room_sink:48")
		rows.append(row)
		LapSpy.lap("room_sink:49")
		records.append({"part": str(batch["part"]), "record": batch["record"]})
	LapSpy.lap("room_sink:50")
	var record: Dictionary = {"batches": records}
	LapSpy.lap("room_sink:51")
	return {"frame": frame, "storey": storey, "cell": [cell.x, cell.y], "batches": rows, "record": var_to_bytes(record)}

static func batch_ranges(tile: Dictionary) -> Dictionary[int, Vector2i]:
	LapSpy.lap("room_sink:54")
	var geometry: Dictionary = tile.get(TileStore.GEOMETRY, {})
	LapSpy.lap("room_sink:55")
	var batches: Array = geometry.get("batches", [])
	LapSpy.lap("room_sink:56")
	var ranges: Dictionary[int, Vector2i] = {}
	LapSpy.lap("room_sink:57")
	if batches.is_empty():
		LapSpy.lap("room_sink:58")
		return ranges
	LapSpy.lap("room_sink:59")
	var first: int = 0
	LapSpy.lap("room_sink:60")
	var slot: int = (batches[0] as Array)[0]
	LapSpy.lap("room_sink:61")
	for i: int in range(1, batches.size()):
		LapSpy.lap("room_sink:62")
		var next: int = (batches[i] as Array)[0]
		LapSpy.lap("room_sink:63")
		if next == slot:
			LapSpy.lap("room_sink:64")
			continue
		LapSpy.lap("room_sink:65")
		if ranges.has(next):
			LapSpy.lap("room_sink:66")
			return {}
		LapSpy.lap("room_sink:67")
		ranges[slot] = Vector2i(first, i)
		LapSpy.lap("room_sink:68")
		slot = next
		LapSpy.lap("room_sink:69")
		first = i
	LapSpy.lap("room_sink:70")
	ranges[slot] = Vector2i(first, batches.size())
	LapSpy.lap("room_sink:71")
	return ranges

static func from_tile(tile: Dictionary, index: int, store: TileStore, room: String, ranges: Dictionary[int, Vector2i] = {}) -> RoomSink:
	LapSpy.lap("room_sink:74")
	var sink := RoomSink.new(room)
	LapSpy.lap("room_sink:75")
	var geometry: Dictionary = tile.get(TileStore.GEOMETRY, {})
	LapSpy.lap("room_sink:76")
	var materials: Array = (tile.get(TileStore.KEYS, [[], []]) as Array)[0]
	LapSpy.lap("room_sink:77")
	var record: Dictionary = TileStore.room_record(geometry, index, 0)
	LapSpy.lap("room_sink:78")
	sink.prop_plan = TileStore.room_record(geometry, index, RoomTileKeys.PROPS_SLOT)
	LapSpy.lap("room_sink:79")
	var rows: Array = record.get("batches", [])
	LapSpy.lap("room_sink:80")
	var k: int = 0
	LapSpy.lap("room_sink:81")
	var entries: Array = geometry.get("batches", [])
	LapSpy.lap("room_sink:82")
	var span: Vector2i = Vector2i(0, entries.size()) if ranges.is_empty() else ranges.get(index, Vector2i.ZERO)
	LapSpy.lap("room_sink:83")
	for i: int in range(span.x, span.y):
		LapSpy.lap("room_sink:84")
		var batch: Array = entries[i]
		LapSpy.lap("room_sink:85")
		if int(batch[0]) != index:
			LapSpy.lap("room_sink:86")
			continue
		LapSpy.lap("room_sink:87")
		if k >= rows.size() or int(batch[1]) >= materials.size():
			LapSpy.lap("room_sink:88")
			store.fault("a room's batches outnumber its record's or name a key the tile lacks")
			LapSpy.lap("room_sink:89")
			break
		LapSpy.lap("room_sink:90")
		var row: Dictionary = rows[k]
		LapSpy.lap("room_sink:91")
		var arrays: Array = (batch[2] as Array).duplicate()
		LapSpy.lap("room_sink:92")
		arrays[Mesh.ARRAY_COLOR] = null
		LapSpy.lap("room_sink:93")
		arrays[Mesh.ARRAY_CUSTOM0] = null
		LapSpy.lap("room_sink:94")
		arrays[Mesh.ARRAY_CUSTOM1] = null
		LapSpy.lap("room_sink:95")
		sink.add(StringName(str(row["part"])), str(materials[int(batch[1])]), arrays, row["record"])
		LapSpy.lap("room_sink:96")
		k += 1
	LapSpy.lap("room_sink:97")
	return sink
