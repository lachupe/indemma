# tier: fast
extends "res://tests/test_support.gd"

const FOLDER: String = "user://floor_pictures_smoke"
const HEADER: int = 12
const ROW: int = 80

var failed: bool = false

class Made:
	var bytes := PackedByteArray()
	var digests: Array[String] = []

static func digest_of(seed_value: int) -> String:
	return FloorNumbers.digest_of_bytes(PackedByteArray([seed_value, seed_value >> 8, 7, 7]))

static func level_bytes(seed_value: int, width: int, height: int, level: int) -> PackedByteArray:
	var size := Vector2i(maxi(1, width >> level), maxi(1, height >> level))
	var out := PackedByteArray()
	out.resize(size.x * size.y * 4)
	for at: int in out.size():
		out[at] = (seed_value * 31 + level * 37 + at * 7 + (at >> 8)) & 255
	return out

static func chain(seed_value: int, width: int, height: int, mips: int) -> PackedByteArray:
	var out := PackedByteArray()
	for level: int in mips:
		out.append_array(level_bytes(seed_value, width, height, level))
	return out

static func row_bytes(spec: Dictionary, offset: int, length: int) -> PackedByteArray:
	var row := PackedByteArray()
	row.resize(ROW)
	var key: PackedByteArray = str(spec["digest"]).substr(0, 32).hex_decode()
	for at: int in 16:
		row[at] = key[at]
	row.encode_u32(16, offset)
	row.encode_u32(20, length)
	row.encode_u16(24, int(spec["width"]))
	row.encode_u16(26, int(spec["height"]))
	row.encode_u16(28, int(spec["flags"]))
	row.encode_u8(30, int(spec["mips"]))
	for slot: int in 4:
		var base: int = 32 + slot * 12
		row.encode_s16(base, int((spec["kinds"] as Array)[slot]))
		var colour: Color = (spec["colours"] as Array)[slot]
		row.encode_u8(base + 4, roundi(colour.r * 255.0))
		row.encode_u8(base + 5, roundi(colour.g * 255.0))
		row.encode_u8(base + 6, roundi(colour.b * 255.0))
		row.encode_u8(base + 7, 255)
	return row

static func spec(seed_value: int, width: int, height: int, flags: int, mips: int) -> Dictionary:
	return {"digest": digest_of(seed_value), "seed": seed_value, "width": width, "height": height, "flags": flags, "mips": mips,
		"kinds": [seed_value % 5, 3, -1, 1], "colours": [Color8(10, 20, 30), Color8(200, 100, 50), Color8(0, 0, 0), Color8(255, 255, 255)]}

static func build(specs: Array[Dictionary], magic: String = "FLP1", version: int = 1) -> PackedByteArray:
	var ordered: Array[Dictionary] = specs.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["digest"]).substr(0, 32) < str(b["digest"]).substr(0, 32))
	var head := PackedByteArray()
	head.resize(HEADER)
	var letters: PackedByteArray = magic.to_ascii_buffer()
	for at: int in 4:
		head[at] = letters[at]
	head.encode_u32(4, version)
	head.encode_u32(8, ordered.size())
	var table := PackedByteArray()
	var pictures := PackedByteArray()
	var first: int = HEADER + ordered.size() * ROW
	for one: Dictionary in ordered:
		var packed := PackedByteArray()
		if int(one["flags"]) != 0:
			var raw := PackedByteArray()
			for flag: int in [1, 2]:
				if int(one["flags"]) & flag != 0:
					raw.append_array(chain(int(one["seed"]) + flag, int(one["width"]), int(one["height"]), int(one["mips"])))
			packed = raw.compress(FileAccess.COMPRESSION_ZSTD)
		table.append_array(row_bytes(one, first + pictures.size() if not packed.is_empty() else 0, packed.size()))
		pictures.append_array(packed)
	return head + table + pictures

func store(name: String, bytes: PackedByteArray) -> String:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path: String = FOLDER.path_join(name)
	var handle: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	handle.store_buffer(bytes)
	handle.close()
	return path

func read_on_worker(pictures: FloorPictures, digest: String) -> FloorPictureData:
	var got: Array[FloorPictureData] = [null]
	var worker: Thread = Workers.thread(func() -> void: got[0] = pictures.read(digest))
	worker.wait_to_finish()
	return got[0]

func run() -> void:
	var specs: Array[Dictionary] = []
	for index: int in 40:
		specs.append(spec(index + 1, 128, 128, 3, 4))
	specs.append(spec(100, 96, 64, 1, 3))
	specs.append(spec(101, 32, 256, 2, 2))
	specs.append(spec(102, 128, 128, 0, 4))
	var path: String = store("whole.bin", build(specs))
	var pictures := FloorPictures.new(path)
	layout_matches()
	found_and_not_found(pictures, specs)
	mips_and_sizes(pictures)
	needs_none(pictures)
	main_thread_refused(pictures)
	broken_files(specs)
	sharing()
	two_threads(pictures, specs)
	the_job(path)
	print("floor_pictures_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func layout_matches() -> void:
	var layout: Variant = JsonFile.read(FloorPictures.LAYOUT)
	check(layout is Dictionary, "the layout file is read")
	var held: Dictionary = layout
	check_eq(TypedRead.int_of(held, "row_size"), ROW, "a row is 80 bytes")
	check_eq(TypedRead.int_of(held, "header_size"), HEADER, "the header is 12 bytes")
	check_eq(TypedRead.text(held, "magic"), "FLP1", "the magic")
	var row: Dictionary = held["row"]
	check_eq([TypedRead.int_of(row, "offset"), TypedRead.int_of(row, "length"), TypedRead.int_of(row, "width"), TypedRead.int_of(row, "height"),
		TypedRead.int_of(row, "flags"), TypedRead.int_of(row, "mips"), TypedRead.int_of(row, "slots")], [16, 20, 24, 26, 28, 30, 32], "the row's fields")
	check_eq(TypedRead.int_of(held, "slot_count") * TypedRead.int_of(held, "slot_size") + TypedRead.int_of(row, "slots"), ROW, "four slots fill the row")

func found_and_not_found(pictures: FloorPictures, specs: Array[Dictionary]) -> void:
	for one: Dictionary in specs:
		var got: FloorPictureData = read_on_worker(pictures, str(one["digest"]))
		check(got != null, "%s has a row" % str(one["digest"]).substr(0, 8))
		if got == null:
			continue
		check_eq(got.flags, int(one["flags"]), "flags")
		check_eq([got.width, got.height, got.mips], [int(one["width"]), int(one["height"]), int(one["mips"])], "size and mips")
		check_eq(Array(got.kinds), one["kinds"], "the four slot kinds")
		var expected: Array = one["colours"]
		for slot: int in 4:
			check(Color(got.colours[slot]).is_equal_approx(Color(expected[slot])), "slot %d colour" % slot)
		check_eq(got.where != null, (int(one["flags"]) & 1) != 0, "where is there when flagged")
		check_eq(got.shade != null, (int(one["flags"]) & 2) != 0, "shade is there when flagged")
	check(read_on_worker(pictures, digest_of(5000)) == null, "a digest without a row is null")
	check(read_on_worker(pictures, "not a digest") == null, "a malformed digest is null")
	check_eq(pictures.warnings, 0, "no warning for a sound file")

func mips_and_sizes(pictures: FloorPictures) -> void:
	var odd: FloorPictureData = read_on_worker(pictures, digest_of(100))
	var image: Image = odd.where
	check(image.has_mipmaps(), "the picture has its mips")
	check_eq(image.get_mipmap_count() + 1, FloorPictures.full_chain(96, 64), "the chain goes down to one texel")
	var sizes: Array[Vector2i] = FloorPictures.level_sizes(96, 64, 3)
	check_eq(sizes, [Vector2i(96, 64), Vector2i(48, 32), Vector2i(24, 16)] as Array[Vector2i], "the stored levels halve")
	for level: int in 3:
		var from: int = image.get_mipmap_offset(level)
		var upto: int = image.get_mipmap_offset(level + 1)
		check_eq(image.get_data().slice(from, upto), level_bytes(101, 96, 64, level), "level %d is the stored one" % level)
	var tall: FloorPictureData = read_on_worker(pictures, digest_of(101))
	check_eq([tall.shade.get_width(), tall.shade.get_height()], [32, 256], "a tall picture keeps its shape")
	check(tall.where == null, "a shade-only picture has no where")
	check_eq(FloorPictures.mips_for(128, 128, 16), 4, "128 texels go down to 16: four levels")
	check_eq(FloorPictures.mips_for(256, 32, 16), 2, "the short side counts")
	check_eq(FloorPictures.chain_bytes(FloorPictures.level_sizes(128, 128, 4), 4), (16384 + 4096 + 1024 + 256) * 4, "the stored bytes of a chain")

func needs_none(pictures: FloorPictures) -> void:
	var none: FloorPictureData = read_on_worker(pictures, digest_of(102))
	check(none != null and none.needs_none(), "flags 0: a row that needs no picture")
	check(none.where == null and none.shade == null, "and holds no images")

func main_thread_refused(pictures: FloorPictures) -> void:
	var before: int = pictures.main_refusals
	check(pictures.read(digest_of(1)) == null, "the main thread is given no picture")
	check_eq(pictures.main_refusals, before + 1, "and the refusal is counted")

func broken_files(specs: Array[Dictionary]) -> void:
	var whole: PackedByteArray = build(specs)
	var cases: Dictionary[String, PackedByteArray] = {}
	cases["magic"] = build(specs, "XXXX")
	cases["version"] = build(specs, "FLP1", 2)
	cases["short"] = whole.slice(0, 7)
	cases["table"] = whole.slice(0, HEADER + 5 * ROW)
	var cut: PackedByteArray = whole.slice(0, whole.size() - 20)
	cases["cut"] = cut
	for name: String in cases:
		var broken := FloorPictures.new(store("broken_" + name + ".bin", cases[name]))
		var wanted: Array[String] = []
		for one: Dictionary in specs:
			if int(one["flags"]) != 0:
				wanted.append(str(one["digest"]))
		var got: int = 0
		for digest: String in wanted:
			if read_on_worker(broken, digest) != null:
				got += 1
		if name == "cut":
			check(got < wanted.size() and got > 0, "%s: a picture past the end is no picture, the others stay" % name)
			check(broken.warnings >= 1, "%s: said" % name)
		else:
			check_eq(got, 0, "%s: a broken file gives no pictures" % name)
			check_eq(broken.warnings, 1, "%s: said once" % name)
	var missing := FloorPictures.new(FOLDER.path_join("nothing.bin"))
	check(read_on_worker(missing, digest_of(1)) == null, "a missing file gives no pictures")
	check_eq(missing.warnings, 1, "a missing file is said once")
	check(read_on_worker(missing, digest_of(2)) == null, "and again no picture")
	check_eq(missing.warnings, 1, "without saying it twice")

func sharing() -> void:
	var data := FloorPictureData.new()
	data.digest = digest_of(777)
	data.flags = 3
	data.where = Image.create_from_data(16, 16, true, Image.FORMAT_RGBA8, chain(1, 16, 16, 5))
	data.shade = Image.create_from_data(16, 16, true, Image.FORMAT_RGBA8, chain(2, 16, 16, 5))
	var made_before: int = FloorTextures.made_count()
	var live_before: int = FloorTextures.live_count()
	var bytes_before: int = FloorTextures.live_bytes()
	var first: FloorTextures = FloorTextures.upload(data)
	var second: FloorTextures = FloorTextures.upload(data)
	check(first == second, "the same digest is the same textures")
	check_eq(FloorTextures.made_count(), made_before + 1, "made once")
	check_eq(FloorTextures.live_bytes(), bytes_before + data.bytes(), "the memory is counted once")
	var rooms: Array[FloorPicture] = []
	for room: int in 3:
		var picture := FloorPicture.new()
		picture.settle(FloorTextures.find(data.digest), data)
		rooms.append(picture)
	check(rooms[0].where == rooms[2].where and rooms[0].where != null, "three rooms read one texture")
	first = null
	second = null
	rooms.pop_back()
	rooms.pop_back()
	check_eq(FloorTextures.live_count(), live_before + 1, "kept while one room has it")
	rooms.clear()
	check_eq(FloorTextures.live_count(), live_before, "freed when the last room is gone")
	check_eq(FloorTextures.live_bytes(), bytes_before, "and its memory is given back")
	check(FloorTextures.find(data.digest) == null, "and not found any more")

func two_threads(pictures: FloorPictures, specs: Array[Dictionary]) -> void:
	var bad: Array[int] = [0, 0]
	var wanted: Array[Dictionary] = []
	wanted.assign(specs.filter(func(each: Dictionary) -> bool: return int(each["flags"]) == 3))
	var work: Callable = func(lane: int) -> void:
		for pass_no: int in 20:
			for one: Dictionary in wanted:
				var got: FloorPictureData = pictures.read(str(one["digest"]))
				var seed_value: int = int(one["seed"])
				if got == null or got.where == null or got.shade == null \
						or got.where.get_data().slice(0, 4 * 128 * 128) != level_bytes(seed_value + 1, 128, 128, 0) \
						or got.shade.get_data().slice(0, 4 * 128 * 128) != level_bytes(seed_value + 2, 128, 128, 0):
					bad[lane] += 1
	var first: Thread = Workers.thread(work.bind(0))
	var second: Thread = Workers.thread(work.bind(1))
	first.wait_to_finish()
	second.wait_to_finish()
	check_eq(bad, [0, 0], "two threads read the same file at once and each gets its own picture")

func the_job(path: String) -> void:
	var numbers: Dictionary = {"key": GroundProducer.LAND, "hidden": false, "lift": 0.0, "ground_color": Color(0.3, 0.4, 0.2), "terrain_type": 2,
		"map_origin": Vector2(1.0, 2.0), "road_widths": Vector4(1.0, 0.0, 0.0, 0.0)}
	check(FloorNumbers.needs_picture(numbers), "the made-up floor has a road")
	var digest: String = FloorNumbers.digest(numbers)
	var made_up: Dictionary = spec(900, 64, 64, 3, 3)
	made_up["digest"] = digest
	var file: String = store("job.bin", build([made_up]))
	var job := FloorPictureJob.new(numbers, FloorPictures.new(file), FloorPicture.new())
	var material := ShaderMaterial.new()
	job.picture.attach(material)
	check(not job.picture.settled and material.get_shader_parameter(FloorPicture.WHERE) == null, "nothing is bound before the picture is there")
	var worker: Thread = Workers.thread(job.compute.bind(false))
	worker.wait_to_finish()
	check(job.usable() and job.digest == digest, "the worker worked out the digest and read the row")
	check(job.data != null and job.data.where != null, "and unpacked the picture")
	job.lay(null, 0)
	check(job.picture.settled and job.picture.found and job.picture.has_textures(), "laid on the main thread: textures made")
	check(material.get_shader_parameter(FloorPicture.WHERE) == job.picture.where, "a material waiting for it is bound")
	check_eq(material.get_shader_parameter(FloorPicture.SLOT_KINDS), Vector4i(900 % 5, 3, -1, 1), "the slot kinds reach the material")
	var second := FloorPictureJob.new(numbers, FloorPictures.new(file), FloorPicture.new())
	var again: Thread = Workers.thread(second.compute.bind(false))
	again.wait_to_finish()
	check(second.shared != null and second.data == null, "a second room with the same numbers reads nothing: it finds the live textures")
	second.lay(null, 0)
	check(second.picture.where == job.picture.where, "and shares the first room's texture")
	var skipped_before: int = FloorPictureJob.skipped()
	var reset: FloorPictureJob = job.reset({}) as FloorPictureJob
	reset.compute(false)
	check(reset.usable() and reset.data == null and reset.digest.is_empty(), "a job taken back to the main thread reads nothing")
	check_eq(FloorPictureJob.skipped(), skipped_before + 1, "and is counted")
	var other: Dictionary = numbers.duplicate()
	other["road_widths"] = Vector4(2.0, 0.0, 0.0, 0.0)
	var plain := FloorPictureJob.new(other, FloorPictures.new(FOLDER.path_join("whole.bin")), FloorPicture.new())
	var lost: Thread = Workers.thread(plain.compute.bind(false))
	lost.wait_to_finish()
	plain.lay(null, 0)
	check(plain.picture.settled and not plain.picture.found and not plain.picture.has_textures(), "a digest with no row: the floor stays plain")
