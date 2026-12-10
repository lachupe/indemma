class_name RoomSink
extends RefCounted

const GROUND: StringName = &"ground"
const ARRAYS: PackedStringArray = ["vertex", "normal", "uv2", "index"]
const SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]

var id: String = ""
var frame: String = ""
var storey: int = 0
var cell: Vector2i = Vector2i.ZERO
var batches: Array[Dictionary] = []

func _init(room: String = "") -> void:
	id = room

func add(part: StringName, key: String, arrays: Array, record: Dictionary) -> Dictionary:
	var batch: Dictionary = {"part": part, "key": key, "arrays": arrays, "record": record}
	batches.append(batch)
	return batch

func of_part(part: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for batch: Dictionary in batches:
		if batch["part"] == part:
			found.append(batch)
	return found

static func whole(batch: Dictionary) -> bool:
	return not (batch["arrays"] as Array).is_empty()

func to_dump() -> Dictionary:
	var rows: Array = []
	for batch: Dictionary in batches:
		RoomGround.complete(batch)
		var arrays: Array = batch["arrays"]
		var row: Dictionary = {"part": str(batch["part"]), "key": batch["key"], "record": JSON.from_native(batch["record"])}
		for k: int in range(ARRAYS.size()):
			var held: Variant = arrays[SLOTS[k]] if arrays.size() > SLOTS[k] else null
			if held != null:
				row[ARRAYS[k]] = Marshalls.raw_to_base64(held.to_byte_array())
		rows.append(row)
	return {"id": id, "frame": frame, "storey": storey, "cell": [cell.x, cell.y], "batches": rows}

func dump_line() -> String:
	return JSON.stringify(to_dump(), "", true, true)

static func from_dump(dump: Dictionary) -> RoomSink:
	var sink := RoomSink.new(str(dump.get("id", "")))
	sink.frame = str(dump.get("frame", ""))
	sink.storey = int(dump.get("storey", 0))
	var at: Array = dump.get("cell", [0, 0])
	sink.cell = Vector2i(int(at[0]), int(at[1]))
	for row: Dictionary in dump.get("batches", []):
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		for k: int in range(ARRAYS.size()):
			if row.has(ARRAYS[k]):
				arrays[SLOTS[k]] = _unpacked(SLOTS[k], Marshalls.base64_to_raw(str(row[ARRAYS[k]])))
		sink.add(StringName(str(row["part"])), str(row["key"]), arrays, JSON.to_native(row["record"]))
	return sink

static func _unpacked(slot: int, raw: PackedByteArray) -> Variant:
	var floats: PackedFloat32Array = raw.to_float32_array()
	match slot:
		Mesh.ARRAY_INDEX:
			return raw.to_int32_array()
		Mesh.ARRAY_TEX_UV2:
			var flat := PackedVector2Array()
			flat.resize(floats.size() / 2)
			for k: int in range(flat.size()):
				flat[k] = Vector2(floats[k * 2], floats[k * 2 + 1])
			return flat
	var points := PackedVector3Array()
	points.resize(floats.size() / 3)
	for k: int in range(points.size()):
		points[k] = Vector3(floats[k * 3], floats[k * 3 + 1], floats[k * 3 + 2])
	return points

static func from_tile(geometry: Dictionary, index: int, store: TileStore, room: String) -> RoomSink:
	var sink := RoomSink.new(room)
	var record: Dictionary = (geometry.get("records", {}) as Dictionary).get(index, {})
	var rows: Array = record.get("batches", [])
	var k: int = 0
	for batch: Array in geometry.get("batches", []):
		if int(batch[0]) != index:
			continue
		if k >= rows.size():
			store.fault("a room's batches outnumber its record's")
			break
		var row: Dictionary = rows[k]
		var arrays: Array = batch[2]
		arrays[Mesh.ARRAY_COLOR] = null
		arrays[Mesh.ARRAY_CUSTOM0] = null
		arrays[Mesh.ARRAY_CUSTOM1] = null
		sink.add(StringName(str(row["part"])), store.material_key(int(batch[1])), arrays, JSON.to_native(row["record"]))
		k += 1
	return sink
