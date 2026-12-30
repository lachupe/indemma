# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const HEADER: int = 12
const ROW: int = 80

var failed: bool = false
var folder: String = test_path("floor_pictures_smoke")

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
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(name)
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
	the_job()
	late_pictures()
	fitted_in_either_order()
	worn_rows_follow_the_fact()
	smooth_rock_keeps_the_rock_layer()
	a_paved_way_is_the_floor()
	numbers_cost()
	one_bad_picture()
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
	var missing := FloorPictures.new(folder.path_join("nothing.bin"))
	check(read_on_worker(missing, digest_of(1)) == null, "a missing file gives no pictures")
	check_eq(missing.warnings, 1, "a missing file is said once")
	check(read_on_worker(missing, digest_of(2)) == null, "and again no picture")
	check_eq(missing.warnings, 1, "without saying it twice")

func one_bad_picture() -> void:
	var specs: Array[Dictionary] = [spec(1, 128, 128, 3, 4), spec(2, 128, 128, 3, 4), spec(3, 128, 128, 3, 4)]
	var whole: PackedByteArray = build(specs)
	var ordered: Array[String] = []
	for at: int in 3:
		ordered.append(whole.slice(HEADER + at * ROW, HEADER + at * ROW + 16).hex_encode())
	var bad_row: int = 1
	var damaged: PackedByteArray = whole.duplicate()
	damaged.encode_u8(HEADER + bad_row * ROW + 30, 40)
	var reader := FloorPictures.new(store("one_bad.bin", damaged))
	var ours: Array[FloorPictureData] = []
	for at: int in 3:
		ours.append(read_on_worker(reader, ordered[at] + "0".repeat(32)))
	check(ours[bad_row] == null, "a picture that cannot be unpacked is no picture")
	check(ours[0] != null and ours[2] != null and ours[0].where != null, "the pictures round it stay")
	check_eq(reader.warnings, 1, "one warning")
	check(not reader.broken, "the file is not broken")
	check(read_on_worker(reader, ordered[bad_row] + "0".repeat(32)) == null, "the bad one stays plain")
	check_eq(reader.warnings, 1, "and is not said twice")
	var emptied: PackedByteArray = whole.duplicate()
	emptied.encode_u32(HEADER + 0 * ROW + 20, 0)
	var second := FloorPictures.new(store("one_empty.bin", emptied))
	check(read_on_worker(second, ordered[0] + "0".repeat(32)) == null and read_on_worker(second, ordered[2] + "0".repeat(32)) != null, "a row without bytes leaves only its own floor plain")
	check(not second.broken and second.warnings == 1, "said once")

func sharing() -> void:
	var shelf := FloorPictureShelf.new(FloorPictures.new())
	var data := FloorPictureData.new()
	data.digest = digest_of(777)
	data.flags = 3
	data.where = Image.create_from_data(16, 16, true, Image.FORMAT_RGBA8, chain(1, 16, 16, 5))
	data.shade = Image.create_from_data(16, 16, true, Image.FORMAT_RGBA8, chain(2, 16, 16, 5))
	var first: FloorTextures = shelf.upload(data)
	var second: FloorTextures = shelf.upload(data)
	check(first == second, "the same digest is the same textures")
	check_eq(shelf.made_count(), 1, "made once")
	check_eq(shelf.live_bytes(), data.bytes(), "the memory is counted once")
	var rooms: Array[FloorPicture] = []
	for room: int in 3:
		var picture := FloorPicture.new()
		picture.settle(shelf.find(data.digest), data)
		rooms.append(picture)
	check(rooms[0].where == rooms[2].where and rooms[0].where != null, "three rooms read one texture")
	first = null
	second = null
	rooms.pop_back()
	rooms.pop_back()
	check_eq(shelf.live_count(), 1, "kept while one room has it")
	rooms.clear()
	check_eq(shelf.live_count(), 0, "freed when the last room is gone")
	check_eq(shelf.live_bytes(), 0, "and its memory is given back")
	check(shelf.find(data.digest) == null, "and not found any more")
	var again: FloorTextures = shelf.upload(data)
	check_eq([shelf.made_count(), shelf.live_bytes()], [2, data.bytes()], "made again after it was freed")
	again = null
	check_eq(shelf.live_bytes(), 0, "and freed again")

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

func numbers_for_job() -> Dictionary:
	return {"key": GroundProducer.LAND, "hidden": false, "lift": 0.0, "ground_color": Color(0.3, 0.4, 0.2), "terrain_type": 2,
		"map_origin": Vector2(1.0, 2.0), "road_widths": Vector4(1.0, 0.0, 0.0, 0.0)}

func compute_on_worker(job: FloorPictureJob) -> void:
	var worker: Thread = Workers.thread(job.compute.bind(false))
	worker.wait_to_finish()

func the_job() -> void:
	var numbers: Dictionary = numbers_for_job()
	check(FloorNumbers.needs_picture(numbers), "the made-up floor has a road")
	var digest: String = FloorNumbers.digest(numbers)
	var made_up: Dictionary = spec(900, 64, 64, 3, 3)
	made_up["digest"] = digest
	var file: String = store("job.bin", build([made_up]))
	var shelf := FloorPictureShelf.new(FloorPictures.new(file))
	var job := FloorPictureJob.new(numbers, shelf, FloorPicture.new())
	var material := ShaderMaterial.new()
	job.picture.attach(material)
	check(not job.usable() and not job.picture.settled and material.get_shader_parameter(&"floor_where") == null, "nothing is bound before the picture is there")
	compute_on_worker(job)
	check(job.usable() and job.digest == digest, "the worker worked out the digest and read the row")
	check(job.data != null and job.data.where != null, "and unpacked the picture")
	job.lay(null, 0)
	check(job.picture.settled and job.picture.found and job.picture.has_textures(), "laid on the main thread: textures made")
	check(material.get_shader_parameter(&"floor_where") == job.picture.where, "a material waiting for it is bound")
	check_eq(material.get_shader_parameter(&"has_where"), true, "the picture's flags reach the material")
	var second := FloorPictureJob.new(numbers, shelf, FloorPicture.new())
	compute_on_worker(second)
	check(second.shared != null and second.data == null, "a second room with the same numbers reads nothing: it finds the live textures")
	second.lay(null, 0)
	check(second.picture.where == job.picture.where, "and shares the first room's texture")
	compute_on_worker(second)
	check(second.shared != null, "a job computed twice keeps its first answer")
	var other: Dictionary = numbers.duplicate()
	other["road_widths"] = Vector4(2.0, 0.0, 0.0, 0.0)
	var plain := FloorPictureJob.new(other, shelf, FloorPicture.new())
	compute_on_worker(plain)
	plain.lay(null, 0)
	check(plain.picture.settled and not plain.picture.found and not plain.picture.has_textures(), "a digest with no row: the floor stays plain")
	check_eq(shelf.reader.opens, 1, "two rooms, the file opened once")

func late_pictures() -> void:
	var numbers: Dictionary = numbers_for_job()
	var made_up: Dictionary = spec(901, 64, 64, 3, 3)
	made_up["digest"] = FloorNumbers.digest(numbers)
	var shelf := FloorPictureShelf.new(FloorPictures.new(store("late.bin", build([made_up]))))
	var plans := RoomPlans.new()
	var job := FloorPictureJob.new(numbers, shelf, FloorPicture.new())
	var material := ShaderMaterial.new()
	job.picture.attach(material)
	plans.late_picture(job)
	check(not job.picture.settled, "a room finished at once shows plain first")
	plans.finish_all()
	check(job.picture.settled and job.picture.found and job.picture.has_textures(), "and gets its picture later, on the main thread")
	check(material.get_shader_parameter(&"floor_where") == job.picture.where, "the material is bound then")
	check(plans.late.is_empty() and plans.late_laid == 1, "the late list is served")
	var view := MapRoomView.new()
	var forced := FloorPictureJob.new(numbers, shelf, FloorPicture.new())
	var forced_material := ShaderMaterial.new()
	forced.picture.attach(forced_material)
	plans.begin(view)
	plans.enter(view)
	plans.collect(forced)
	check(plans.end(view, func() -> void: pass), "a room with a picture job is held for its plans")
	plans.finish(view)
	plans.finish_all()
	check(forced.picture.settled and forced.picture.found, "a room forced to finish still gets its picture")
	check_eq(forced.digest, FloorNumbers.digest(numbers), "computed once, on a worker")
	var gone := FloorPictureJob.new(numbers, shelf, FloorPicture.new())
	var kept: WeakRef = attach_and_free(gone.picture)
	check(kept.get_ref() == null, "the picture does not keep its room's material alive")
	plans.late_picture(gone)
	plans.finish_all()
	check(not gone.picture.settled, "a room freed before its picture is there takes none")
	check(plans.late.is_empty() and plans.late_dropped >= 1, "and its job is dropped")
	view.free()

func settled_data() -> FloorPictureData:
	var data := FloorPictureData.new()
	data.flags = 4
	data.kinds = PackedInt32Array([0, 1, 2, 0])
	data.colours = PackedColorArray([Color(0.3, 0.4, 0.2), Color(0.2, 0.3, 0.1), Color(0.5, 0.5, 0.5), Color(0.1, 0.4, 0.1)])
	return data

func held_slots(material: ShaderMaterial) -> Array:
	return [material.get_shader_parameter(&"slot_tile"), material.get_shader_parameter(&"slot_wet"), material.get_shader_parameter(&"own_sloped"),
		material.get_shader_parameter(&"where_roads")]

func fitted_in_either_order() -> void:
	var facts: Dictionary = {"terrain_type": 0, "floor_kind": 0, "culture_floor": 0, "ground_color": Color(0.3, 0.4, 0.2)}
	var early := FloorPicture.new()
	var before: ShaderMaterial = RoomAttach.ground_material(null, facts, false, early)
	FloorSlots.set_fact(before, &"terrain_type", 3)
	FloorSlots.set_fact(before, &"floor_kind", 4)
	early.settle(null, settled_data())
	var late := FloorPicture.new()
	late.settle(null, settled_data())
	var after: ShaderMaterial = RoomAttach.ground_material(null, facts, false, late)
	FloorSlots.set_fact(after, &"terrain_type", 3)
	FloorSlots.set_fact(after, &"floor_kind", 4)
	check_eq(held_slots(before), held_slots(after), "a fact set before the picture settles and one set after give the same slots")
	var plain: ShaderMaterial = RoomAttach.ground_material(null, facts)
	check(held_slots(plain) != held_slots(after), "the changed floor is not the plain one")
	check_eq(after.get_shader_parameter(&"own_sloped"), false, "the street floor is not sloped")

func smooth_rock_keeps_the_rock_layer() -> void:
	var facts: Dictionary = {"terrain_type": 3, "floor_kind": FloorLook.kind_of_floor("rock")}
	var plain: ShaderMaterial = RoomAttach.ground_material(null, facts)
	var smooth: ShaderMaterial = RoomAttach.ground_material(null, facts.merged({"smooth_rock": true}))
	check_eq(first_slot(plain, &"slot_tile").x, first_slot(smooth, &"slot_tile").x, "both finishes sample rock")
	check(first_slot(smooth, &"slot_tint").w < 0.05, "smooth rock has subdued relief")
	check(first_slot(smooth, &"slot_more").y < 0.05, "smooth rock has little grain")
	FloorSlots.set_fact(plain, &"smooth_rock", true)
	check_eq(held_slots(plain), held_slots(smooth), "late smoothing gives the same slots")

func a_paved_way_is_the_floor() -> void:
	var picture := FloorPicture.new()
	picture.kinds = PackedInt32Array([-1, -1, 3, -1])
	for kind: int in FloorSlots.STREET_FLOOR_KINDS:
		for culture: int in [0, FloorSlots.CULTURE_PICTURE, FloorSlots.DWARVEN_TILES, FloorSlots.DWARVEN_GRAND]:
			var facts: Dictionary = {"terrain_type": FloorSlots.PAVING, "floor_kind": kind, "culture_floor": culture, "ground_color": Color(0.5, 0.43, 0.31)}
			var made: Array[Dictionary] = FloorSlots.slots_of(facts, picture)
			check_eq(made[2], made[0], "a paved way over floor kind %d, culture %d, is drawn as the floor" % [kind, culture])

func first_slot(material: ShaderMaterial, key: StringName) -> Vector4:
	var column: Array = material.get_shader_parameter(key) as Array
	return column[0] as Vector4

func stain_of(row: String) -> float:
	return float(TypedRead.int_of(TypedRead.dict(TypedRead.dict(FloorSlots.table(), "materials"), row), "stain", -1))

func worn_rows_follow_the_fact() -> void:
	var facts: Dictionary = {"terrain_type": 0, "floor_kind": 0, "culture_floor": 0, "ground_color": Color(0.3, 0.4, 0.2)}
	var plain: ShaderMaterial = RoomAttach.ground_material(null, facts)
	check_eq(first_slot(plain, &"slot_tile").w, stain_of("grass"), "a floor that is not weathered takes the plain grass row")
	check_eq(first_slot(plain, &"slot_more").z, 0.0, "and does not fade its wear")
	var worn: ShaderMaterial = RoomAttach.ground_material(null, facts.merged({"weathered": true}))
	check_eq(first_slot(worn, &"slot_tile").w, stain_of("grass_worn"), "a weathered floor takes the worn grass row")
	check_eq(first_slot(worn, &"slot_more").z, 1.0, "and fades its wear")
	check_eq(TypedRead.dict_of(worn.get_meta(FloorSlots.FACTS_META))["weathered"], true, "the fact is kept with the material")
	FloorSlots.set_fact(plain, &"weathered", true)
	check_eq(held_slots(plain), held_slots(worn), "the fact set later gives the same slots")
	var names: Array[String] = []
	for each: Dictionary in worn.shader.get_shader_uniform_list():
		names.append(str(each["name"]))
	check(not "weathered" in names, "nothing in the shader asks for it")
	var table: Dictionary = FloorSlots.table()
	for kind: String in TypedRead.dict(table, "worn"):
		var row: String = TypedRead.text(TypedRead.dict(table, "worn"), kind)
		check(TypedRead.dict(TypedRead.dict(table, "materials"), row).has("mean"), "the worn row %s has its mean" % row)
	var earth: Dictionary = {"terrain_type": 3, "floor_kind": 2, "culture_floor": 0, "ground_color": Color(0.5, 0.43, 0.31), "weathered": true}
	check_eq(first_slot(RoomAttach.ground_material(null, earth), &"slot_tile").w, stain_of("earth_worn"), "an earth floor is worn too")
	var gravel: Dictionary = earth.merged({"floor_kind": 10}, true)
	check_eq(first_slot(RoomAttach.ground_material(null, gravel), &"slot_tile").w, stain_of("gravel_worn"), "and a gravel floor")
	check_eq(first_slot(RoomAttach.ground_material(null, gravel), &"slot_tile").x, float(TypedRead.int_of(TypedRead.dict(TypedRead.dict(table, "materials"), "gravel_worn"), "layer")), "with gravel's own stones")
	var street: Dictionary = earth.merged({"floor_kind": 0}, true)
	check_eq(first_slot(RoomAttach.ground_material(null, street), &"slot_tile").w, stain_of("paving"), "a street floor keeps its paving")

func attach_and_free(picture: FloorPicture) -> WeakRef:
	var material := ShaderMaterial.new()
	picture.attach(material)
	return weakref(material)

func numbers_cost() -> void:
	var rooms: Dictionary = {"1": "FIELD", "2": "ROAD", "3": "WATER", "5": "SHALLOW", "7": "FOREST", "8": "HILLS"}
	var map := MapCatalogue.new()
	var x: int = 0
	for id: String in rooms:
		LayoutOrder.add_room(map, id, Vector3i(x, 0, 0), rooms[id])
		x += 2
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's ways are baked")
	var grounds: Array[RoomFloor] = []
	for id: String in rooms:
		grounds.append(RoomFloor.of(map, overlay, id, RecordingKnowledge.new()))
	var spent := PackedInt64Array()
	var needing: int = 0
	for pass_no: int in 40:
		for ground: RoomFloor in grounds:
			var at: int = Time.get_ticks_usec()
			var held: Dictionary = FloorPictureJob.numbers_of(map, ground)
			spent.append(Time.get_ticks_usec() - at)
			needing += 1 if FloorNumbers.needs_picture(held) else 0
	var first: PackedInt64Array = spent.slice(0, grounds.size())
	spent = spent.slice(grounds.size())
	spent.sort()
	print("floor_pictures_smoke: the first pass, room by room: %s usec" % str(first))
	print("floor_pictures_smoke: numbers on the main thread over %d floors (%d of them need a picture): median %d usec, worst %d usec" % [spent.size(), needing, spent[spent.size() / 2], spent[spent.size() - 1]])
