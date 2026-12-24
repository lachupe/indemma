# tier: fast
extends "res://tests/test_support.gd"

const BLOCK: int = 4096
const HEAD: int = 16
const SIDE: int = 128

var failed: bool = false
var folder: String = ""

func _initialize() -> void: call_deferred("run")

func run() -> void:
	folder = test_path("compressed_file")
	DirAccess.make_dir_recursive_absolute(folder)
	good_files_read()
	print("  (errors follow: every damaged or cut file is refused, said)")
	damaged_files_are_refused()
	cut_files_are_refused()
	damage_past_the_first_share_is_refused()
	every_reader_refuses()
	end_test(1 if failed else 0)

func good_files_read() -> void:
	for size: int in [0, 10, BLOCK * 3, BLOCK * 5 + 77]:
		var value: Dictionary = {"cells": noise(size), "name": "good"}
		store("good.var", pack(value))
		check(WorldPack.read(at("good.json")) == value, "a good file of %d cells reads as written" % size)
	var empty_block: Dictionary = {"cells": noise(BLOCK * 3 - 4 - var_to_bytes({"cells": PackedByteArray()}).size())}
	check_eq(payload_of(empty_block).size() % BLOCK, 0, "the made-up file ends on a block's edge")
	store("edge.var", pack(empty_block))
	check(WorldPack.read(at("edge.json")) == empty_block, "a file whose last block is empty reads as written")

func damaged_files_are_refused() -> void:
	var value: Dictionary = {"cells": noise(BLOCK * 5 + 77)}
	var good: PackedByteArray = pack(value)
	var count: int = blocks_of(good)
	for block: int in count:
		store("damaged.var", damaged(good, block))
		check(WorldPack.read(at("damaged.json")) == null, "damage in block %d of %d is refused" % [block + 1, count])

func cut_files_are_refused() -> void:
	var good: PackedByteArray = pack({"cells": noise(BLOCK * 5 + 77)})
	for left: int in [0, 3, HEAD, HEAD + 6, floori(good.size() * 0.5), good.size() - BLOCK, good.size() - 1]:
		store("cut.var", good.slice(0, left))
		check(WorldPack.read(at("cut.json")) == null, "a file cut to %d of %d bytes is refused" % [left, good.size()])

func damage_past_the_first_share_is_refused() -> void:
	var value: Dictionary = {"cells": noise(CompressedFile.SHARE * 2 + BLOCK * 3 + 77)}
	var good: PackedByteArray = pack(value)
	var count: int = blocks_of(good)
	var share: int = floori(float(CompressedFile.SHARE) / BLOCK)
	store("long.var", good)
	var read: CompressedFile = CompressedFile.read(at("long.var"))
	check(read.error.is_empty() and read.value == value, "a good file of %d blocks reads as written (%s)" % [count, read.error])
	for block: int in [share - 1, share, share * 2 - 1, share * 2 + 1, count - 1]:
		store("long.var", damaged(good, block))
		read = CompressedFile.read(at("long.var"))
		check(read.value == null and read.error.contains("block %d of %d " % [block + 1, count]),
			"damage in block %d of %d is refused and named (%s)" % [block + 1, count, read.error])

func every_reader_refuses() -> void:
	var rows: Dictionary = {"format": WorldRows.FORMAT, "version": WorldRows.VERSION, "head": {}, "defaults": {},
		"tables": {"rooms": {"index": {}, "starts": PackedInt64Array([0]), "bytes": noise(BLOCK * 5), "defaults": "", "nested": {}, "packed": ""}}}
	store("rows.var", pack(rows))
	check_eq(WorldRows.read(at("rows.var")).error, "", "a good row file opens")
	store("rows.var", last_damaged(pack(rows)))
	names_it(WorldRows.read(at("rows.var")).error, "rows.var", "WorldRows")

	var land: Dictionary = {"format": LandInputsFile.FORMAT, "version": LandInputsFile.VERSION, "box": Rect2(0, 0, SIDE, SIDE), "palette": {},
		"plate_cuts": [], "held_rooms": {}, "country": noise(SIDE * SIDE), "rock": PackedByteArray(), "owned": noise(SIDE * SIDE)}
	store(LandInputsFile.FILE, pack(land))
	check_eq(LandInputsFile.new().read_in(folder), "", "good land inputs open")
	store(LandInputsFile.FILE, last_damaged(pack(land)))
	names_it(LandInputsFile.new().read_in(folder), LandInputsFile.FILE, "LandInputsFile")

	var overlay: Dictionary = {"version": OverlayCompiled.VERSION, "room_ids": ["1"], "data": {"cells": noise(BLOCK * 5)}}
	store(OverlayCompiled.FILE, pack(overlay))
	check(OverlayCompiled.read(folder) == overlay, "a good overlay reads as written")
	store(OverlayCompiled.FILE, last_damaged(pack(overlay)))
	check(OverlayCompiled.read(folder).is_empty(), "OverlayCompiled refuses a damaged last block")

func names_it(error: String, file: String, reader: String) -> void:
	check(error.contains(file) and error.contains("damaged"), "%s refuses a damaged last block and names the file (%s)" % [reader, error])

func at(name: String) -> String:
	return folder.path_join(name)

func store(name: String, bytes: PackedByteArray) -> void:
	var path: String = at(name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

static func noise(size: int) -> PackedByteArray:
	var random := RandomNumberGenerator.new()
	random.seed = 1446
	var bytes := PackedByteArray()
	bytes.resize(size)
	for i: int in size:
		bytes[i] = random.randi_range(0, 63)
	return bytes

static func payload_of(value: Variant) -> PackedByteArray:
	var encoded: PackedByteArray = var_to_bytes(value)
	var payload := PackedByteArray()
	payload.resize(4)
	payload.encode_u32(0, encoded.size())
	payload.append_array(encoded)
	return payload

static func pack(value: Variant) -> PackedByteArray:
	var payload: PackedByteArray = payload_of(value)
	var count: int = floori(float(payload.size()) / BLOCK) + 1
	var head := PackedByteArray()
	head.resize(HEAD + count * 4)
	head.encode_u32(0, "GCPF".to_ascii_buffer().decode_u32(0))
	head.encode_u32(4, FileAccess.COMPRESSION_DEFLATE)
	head.encode_u32(8, BLOCK)
	head.encode_u32(12, payload.size())
	var body := PackedByteArray()
	for block: int in count:
		var part: PackedByteArray = payload.slice(block * BLOCK, (block + 1) * BLOCK)
		var packed: PackedByteArray = part.compress(FileAccess.COMPRESSION_DEFLATE) if not part.is_empty() else PackedByteArray([120, 156, 3, 0, 0, 0, 0, 1])
		head.encode_u32(HEAD + block * 4, packed.size())
		body.append_array(packed)
	head.append_array(body)
	return head

static func blocks_of(file: PackedByteArray) -> int:
	return floori(float(file.decode_u32(12)) / file.decode_u32(8)) + 1

static func last_damaged(file: PackedByteArray) -> PackedByteArray:
	return damaged(file, blocks_of(file) - 1)

static func damaged(file: PackedByteArray, block: int) -> PackedByteArray:
	var start: int = HEAD + blocks_of(file) * 4
	for before: int in block:
		start += file.decode_u32(HEAD + before * 4)
	var made: PackedByteArray = file.duplicate()
	var middle: int = start + floori(file.decode_u32(HEAD + block * 4) * 0.5)
	for i: int in 8:
		made[middle + i] = made[middle + i] ^ 0xff
	return made
