class_name RoomSink
extends RefCounted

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
	id = room

func add(part: StringName, key: String, arrays: Array, record: Dictionary) -> Dictionary:
	var batch: Dictionary = {"part": part, "key": key, "arrays": arrays, "record": record}
	batches.append(batch)
	return batch

func of_part(part: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for batch: Dictionary in batches:
		var held: StringName = batch["part"]
		if held == part:
			found.append(batch)
	return found

static func whole(batch: Dictionary) -> bool:
	return not (batch["arrays"] as Array).is_empty()

func to_emit() -> Dictionary:
	var rows: Array = []
	var records: Array = []
	for batch: Dictionary in batches:
		GroundProducer.complete(batch)
		var arrays: Array = batch["arrays"]
		if arrays.size() <= Mesh.ARRAY_INDEX or arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_INDEX] == null:
			continue
		var row: Dictionary = {"key": batch["key"]}
		for k: int in range(ARRAYS.size()):
			var held: Variant = arrays[SLOTS[k]] if arrays.size() > SLOTS[k] else null
			if held != null:
				row[ARRAYS[k]] = held.to_byte_array()
		rows.append(row)
		records.append({"part": str(batch["part"]), "record": batch["record"]})
	var record: Dictionary = {"batches": records}
	return {"frame": frame, "storey": storey, "cell": [cell.x, cell.y], "batches": rows, "record": var_to_bytes(record)}

static func batch_ranges(tile: Dictionary) -> Dictionary[int, Vector2i]:
	var geometry: Dictionary = tile.get(TileStore.GEOMETRY, {})
	var batches: Array = geometry.get("batches", [])
	var ranges: Dictionary[int, Vector2i] = {}
	if batches.is_empty():
		return ranges
	var first: int = 0
	var slot: int = (batches[0] as Array)[0]
	for i: int in range(1, batches.size()):
		var next: int = (batches[i] as Array)[0]
		if next == slot:
			continue
		if ranges.has(next):
			return {}
		ranges[slot] = Vector2i(first, i)
		slot = next
		first = i
	ranges[slot] = Vector2i(first, batches.size())
	return ranges

static func from_tile(tile: Dictionary, index: int, store: TileStore, room: String, ranges: Dictionary[int, Vector2i] = {}) -> RoomSink:
	var sink := RoomSink.new(room)
	var geometry: Dictionary = tile.get(TileStore.GEOMETRY, {})
	var materials: Array = (tile.get(TileStore.KEYS, [[], []]) as Array)[0]
	var record: Dictionary = TileStore.room_record(geometry, index, 0)
	sink.prop_plan = TileStore.room_record(geometry, index, RoomTileKeys.PROPS_SLOT)
	var rows: Array = record.get("batches", [])
	var k: int = 0
	var entries: Array = geometry.get("batches", [])
	var span: Vector2i = Vector2i(0, entries.size()) if ranges.is_empty() else ranges.get(index, Vector2i.ZERO)
	for i: int in range(span.x, span.y):
		var batch: Array = entries[i]
		if int(batch[0]) != index:
			continue
		if k >= rows.size() or int(batch[1]) >= materials.size():
			store.fault("a room's batches outnumber its record's or name a key the tile lacks")
			break
		var row: Dictionary = rows[k]
		var arrays: Array = (batch[2] as Array).duplicate()
		arrays[Mesh.ARRAY_COLOR] = null
		arrays[Mesh.ARRAY_CUSTOM0] = null
		arrays[Mesh.ARRAY_CUSTOM1] = null
		sink.add(StringName(str(row["part"])), str(materials[int(batch[1])]), arrays, row["record"])
		k += 1
	return sink
