# tier: fast
extends "res://tests/test_support.gd"

const Stream = preload("res://src/runtime/render/texture_stream.gd")
const PICTURE: String = "res://assets/house_parts/oak-bark.webp"
const SHADER: String = """shader_type spatial;
uniform sampler2D source_texture : source_color;
uniform sampler2D normal_texture : hint_normal;
uniform sampler2D any_other_name;
uniform float strength = 1.0;
void fragment() {
	ALBEDO = texture(source_texture, UV).rgb + texture(any_other_name, UV).rgb * strength;
	NORMAL_MAP = texture(normal_texture, UV).rgb;
}"""

var stream: Stream
var eye: Camera3D
var sources: Dictionary[int, Image] = {}

func run() -> void:
	check_costs()
	check_small_request()
	check_memory()
	check_slow_round()
	check_yielding()
	check_tight_card()
	check_steady_view()
	check_whole()
	var source := Image.create_empty(2048, 1024, true, Image.FORMAT_RGBA8)
	stream = Stream.new()
	for tier: String in ["minimum", "low", "medium", "high"]:
		stream.quality = tier
		var picture: ImageTexture = stream.create_picture(source, false)
		var data: Stream.Detail = picture.get_meta(Stream.DETAIL)
		check(data.small.get_width() == Stream.BASES[tier], "the fallback follows %s" % tier)
		check(data.near.get_width() == (2048 if tier == "high" else Stream.LIMITS[tier]), "the nearby mip follows %s" % tier)
		check(data.near.get_height() * 2 == data.near.get_width(), "mip aspect")
	stream.quality = "minimum"
	var actor: ImageTexture = stream.create_picture(source, true)
	var house: ImageTexture = stream.create_picture(source, false)
	var character: Stream.Detail = actor.get_meta(Stream.DETAIL)
	var scenery: Stream.Detail = house.get_meta(Stream.DETAIL)
	check(character.near.get_width() == 2048 and not character.promoted, "Medium characters start with a small resident image")
	stream.request(house, 10)
	stream.request(actor, 10)
	stream.advance(10, stream.memory.target, Stream.UPLOAD_MOST_USEC)
	check(not character.promoted and not scenery.promoted, "no promotion without temporary space")
	stream.advance(11, 0, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and not scenery.promoted and stream.upgrades == 1, "one upload, visible character first")
	stream.advance(12, 0, Stream.UPLOAD_MOST_USEC)
	check(scenery.promoted and stream.upgrades == 2, "nearby scenery follows")
	check(stream.memory.characters > 0 and stream.memory.scenery > 0, "both categories can use the spare space")
	stream.request(actor, 5000)
	stream.advance(5000, stream.memory.target, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and not scenery.promoted, "return unused scenery to its small mip before characters")
	check(stream.memory.scenery == 0 and stream.memory.characters > 0, "only the visible actor still takes detail space")
	stream.advance(10000, 0, Stream.UPLOAD_MOST_USEC)
	check(not character.promoted and stream.downgrades == 2, "unseen character yields memory")
	check(stream.memory.characters == 0, "no character charge left after expiry")
	stream.request(actor, 10001)
	stream.advance(10001, 0, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and actor.get_size() == Vector2(source.get_size()), "return from the CPU image with the same layout")
	stream.memory.page_in = true
	stream.request(house, 10002)
	stream.advance(10002, 0, Stream.UPLOAD_MOST_USEC)
	check(not scenery.promoted, "under pressure wait for the worker before uploading")
	for frame: int in 120:
		await process_frame
		stream.advance(10003 + frame, 0, Stream.UPLOAD_MOST_USEC)
		if scenery.promoted:
			break
	check(scenery.promoted and stream.page_task < 0 and stream.paging == null, "upload resumes after touching the retained image")
	stream.stop(self)
	eye = Camera3D.new()
	root.add_child(eye)
	eye.make_current()
	await process_frame
	check_mip_reads()
	check_load()
	check_leaves()
	check_painting()
	await check_drawn()
	await check_budget()
	eye.free()
	end_test()

class Card extends RefCounted:
	var reading: PackedInt64Array

	func sample() -> PackedInt64Array:
		return reading

func whole_with(capacity_gib: int, used_gib: int, tier: String = "high", shared: bool = false) -> bool:
	var asked := Stream.new()
	var card := Card.new()
	card.reading = PackedInt64Array([capacity_gib << 30, capacity_gib << 30, used_gib << 30])
	asked.quality = tier
	asked.memory.shared = shared
	asked.memory.heap = card
	return asked.whole_on_card()

func check_whole() -> void:
	check(whole_with(16, 1), "a card with room for every picture keeps no copies in memory")
	check(not whole_with(8, 1) and not whole_with(4, 0), "a smaller card streams")
	check(not whole_with(16, 12), "a card another program fills streams")
	check(not whole_with(16, 1, "medium"), "a lower texture setting still limits what is loaded")
	check(not whole_with(16, 1, "high", true), "a card that shares the machine's memory streams")
	var unread := Stream.new()
	unread.quality = "high"
	check(not unread.whole_on_card(), "a card that tells nothing streams")

func ctex_header(path: String, kind: int, image: Image) -> FileAccess:
	var file := FileAccess.open(path, FileAccess.WRITE)
	var header: PackedByteArray = "GST2".to_ascii_buffer()
	header.resize(36)
	header.encode_u32(4, 1)
	file.store_buffer(header)
	file.store_32(kind)
	file.store_16(image.get_width())
	file.store_16(image.get_height())
	file.store_32(image.get_mipmap_count())
	file.store_32(image.get_format())
	return file

func check_mip_reads() -> void:
	var path: String = test_path("mips.ctex")
	stream = Stream.new()
	stream.quality = "minimum"
	for format: Image.Format in [Image.FORMAT_DXT1, Image.FORMAT_DXT5, Image.FORMAT_RGBA8]:
		var source := Image.create_empty(516, 36, true, format)
		var offset: int = source.get_mipmap_offset(3)
		var data: PackedByteArray = source.get_data()
		data.fill(0)
		data[offset] = 123
		var file: FileAccess = ctex_header(path, 0, source)
		file.store_buffer(data)
		file.close()
		var read := ImportedSource.PictureRead.new()
		var near: Image = ImportedSource.image_file(path, 128, read)
		check_eq(read.skipped, offset, "skip exact block-aligned mip bytes")
		check(near != null and near.get_data() == data.slice(offset), "the tail of an odd-sized chain stays intact")
		check_eq(read.original, source.get_size(), "keep the unscaled dimensions")
	var limited: ImageTexture = stream.read_picture(path, PICTURE)
	check(limited != null and limited.get_size() == Vector2(516, 36) and detail_of(limited).near.get_width() == 64, "read only nearby levels and keep the layout")
	var saved: int = stream.memory.skipped_bytes
	check(saved > 0, "count bypassed texture bytes")
	for folder: String in ["texture_variants/characters/medium/creatures", "murals"]:
		var kept := stream.read_picture(path, "res://assets/%s/file.png" % folder)
		check(kept != null and detail_of(kept).near.get_width() == 516, "retain all source levels for %s" % folder)
	check_eq(stream.memory.skipped_bytes, saved, "full reads skip no bytes")
	for kind: int in [1, 2]:
		var chain := Image.create_empty(256, 8, true, Image.FORMAT_RGBA8)
		var encoded: FileAccess = ctex_header(path, kind, chain)
		encoded.store_32(3)
		encoded.store_buffer(PackedByteArray([0, 1, 2]))
		for level: int in range(1, chain.get_mipmap_count() + 1):
			var part := Image.create_empty(256 >> level, maxi(1, 8 >> level), false, Image.FORMAT_RGBA8)
			part.fill(Color.RED)
			var payload: PackedByteArray = part.save_png_to_buffer() if kind == 1 else part.save_webp_to_buffer()
			encoded.store_32(payload.size())
			encoded.store_buffer(payload)
		encoded.close()
		var tail: Image = ImportedSource.image_file(path, 128)
		check(tail != null and tail.get_size() == Vector2i(128, 4) and tail.get_pixel(0, 0) == Color.RED, "skip decoding the omitted level")
	var broken: FileAccess = ctex_header(path, 0, Image.create_empty(512, 16, true, Image.FORMAT_RGBA8))
	broken.close()
	check(ImportedSource.image_file(path, 128) == null, "truncated input falls back to the engine")

func check_load() -> void:
	stream = Stream.new()
	stream.quality = "minimum"
	stream.attach(self)
	var loaded: Texture2D = ResourceLoader.load(PICTURE, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	stream.stop(self)
	check(loaded != null and loaded.has_meta(Stream.DETAIL), "a model picture starts small through the loader")
	var plain: Texture2D = ResourceLoader.load(PICTURE, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	check(plain != null and not plain.has_meta(Stream.DETAIL), "a stopped stream loads no picture")
	check(loaded != null and plain != null and loaded.get_size() == plain.get_size(), "the small picture keeps the layout size")

func check_leaves() -> void:
	for plant: Array in [["tevy-shrubs/Tevy_Heather_Carpet", "heather"], ["tevy-plants/Tevy_Clover_Patch", "clover"],
			["tevy-shrubs/Tevy_Bilberry_Bush", "bilberry"]]:
		var model: String = "res://assets/props/%s" % plant[0]
		var sheet: String = "%s_%s_levels_color.png" % [model, plant[1]]
		var samples: PackedVector2Array = leaf_samples(model + "_LOD1.glb")
		check(samples.size() > 0, "%s has cutout leaves to sample" % plant[1])
		if samples.is_empty():
			continue
		var whole: Stream.Detail = sheet_detail(sheet, "high")
		var full: float = leaf_cover(whole.near, samples)
		check(full > 0.1, "%s is leafy in its whole picture" % plant[1])
		for tier: String in ["minimum", "low"]:
			var detail: Stream.Detail = sheet_detail(sheet, tier)
			var shares := {"near": leaf_cover(detail.near, samples) / full, "small": leaf_cover(detail.small, samples) / full}
			print("Leaf cover %s %s: near %.2f small %.2f of %.3f" % [plant[1], tier, shares["near"], shares["small"], full])
			for which: String in shares:
				var share: float = shares[which]
				check(share > 0.45 and share < 1.5, "%s keeps its leaves and gaps in the %s %s picture: %.2f" % [plant[1], tier, which, share])
			check_eq(detail.near.get_data_size(), Stream.limited(whole.near, Stream.LIMITS[tier]).get_data_size(), "the same memory for %s" % plant[1])

func sheet_detail(path: String, tier: String) -> Stream.Detail:
	stream = Stream.new()
	stream.quality = tier
	stream.attach(self)
	var started: int = Time.get_ticks_usec()
	var loaded: Texture2D = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	print("Leaf sheet %s %s read in %d us" % [path.get_file(), tier, Time.get_ticks_usec() - started])
	stream.stop(self)
	return detail_of(loaded)

func leaf_samples(path: String) -> PackedVector2Array:
	var samples := PackedVector2Array()
	var scene: Node = (load(path) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null or material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				continue
			check_eq(material.alpha_scissor_threshold, 0.5, "the cut the sample assumes")
			var arrays: Array = mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var bounds := Rect2(uvs[0], Vector2.ZERO)
			for uv: Vector2 in uvs:
				bounds = bounds.expand(uv)
			print("Leaf mesh %s: %d triangles, uv %s" % [path.get_file(), floori(indices.size() / 3.0), bounds])
			var areas := PackedFloat32Array()
			for at: int in range(0, indices.size(), 3):
				areas.append((points[indices[at + 1]] - points[indices[at]]).cross(points[indices[at + 2]] - points[indices[at]]).length())
			var dice := RandomNumberGenerator.new()
			dice.seed = 1
			for sample: int in 20000:
				var at: int = 3 * dice.rand_weighted(areas)
				var a: float = dice.randf()
				var b: float = dice.randf()
				if a + b > 1.0:
					a = 1.0 - a
					b = 1.0 - b
				samples.append(uvs[indices[at]] * (1.0 - a - b) + uvs[indices[at + 1]] * a + uvs[indices[at + 2]] * b)
	scene.free()
	return samples

func leaf_cover(picture: Image, samples: PackedVector2Array) -> float:
	var flat := Image.create_from_data(picture.get_width(), picture.get_height(), false, picture.get_format(),
		picture.get_data().slice(0, picture.get_mipmap_offset(1) if picture.has_mipmaps() else picture.get_data_size()))
	check_eq(flat.decompress(), OK, "the sheet unpacks")
	var size: Vector2i = flat.get_size()
	var passing: int = 0
	for uv: Vector2 in samples:
		var at: Vector2 = uv * Vector2(size) - Vector2(0.5, 0.5)
		var from := Vector2i(at.floor())
		var part: Vector2 = at - at.floor()
		var alpha: float = 0.0
		for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var texel: Vector2i = from + step
			alpha += flat.get_pixel(posmod(texel.x, size.x), posmod(texel.y, size.y)).a \
				* (part.x if step.x == 1 else 1.0 - part.x) * (part.y if step.y == 1 else 1.0 - part.y)
		if alpha >= 0.5:
			passing += 1
	return float(passing) / samples.size()

func check_painting() -> void:
	stream = Stream.new()
	stream.quality = "minimum"
	var source: Image = Image.create_empty(768, 768, true, Image.FORMAT_RGBA8)
	var detail: Stream.Detail = detail_of(stream.create_picture(source, false, true))
	check_eq(detail.near.get_width(), 768, "a painting keeps its whole picture on the smallest preset")
	check(detail.small.get_width() >= 128, "and can be made out before it sharpens")

func picture(side: int = 256, character: bool = false) -> ImageTexture:
	if not sources.has(side):
		sources[side] = Image.create_empty(side, side, true, Image.FORMAT_RGBA8)
	return stream.create_picture(sources[side], character)

func detail_of(texture: Texture2D) -> Stream.Detail:
	return texture.get_meta(Stream.DETAIL)

func painted(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	return material

func box(material: Material = null) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.material = material
	return mesh

func block(material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = box(material)
	return node

func batch_of(mesh: Mesh) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = 1
	node.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	return node

func check_drawn() -> void:
	stream = Stream.new()
	stream.quality = "minimum"
	stream.attach(self)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.0, -5.0)
	root.add_child(holder)
	var shown: Dictionary[String, Texture2D] = {}
	var nodes: Array[Node3D] = []
	var standard := StandardMaterial3D.new()
	for slot: int in BaseMaterial3D.TEXTURE_MAX:
		var texture: ImageTexture = picture()
		shown["standard material slot %d" % slot] = texture
		standard.set_texture(slot as BaseMaterial3D.TextureParam, texture)
	nodes.append(block(standard))
	var shader := Shader.new()
	shader.code = SHADER
	var shaded := ShaderMaterial.new()
	shaded.shader = shader
	for name: String in ["source_texture", "normal_texture", "any_other_name"]:
		shown["shader parameter " + name] = picture()
		shaded.set_shader_parameter(name, shown["shader parameter " + name])
	nodes.append(block(shaded))
	shown["multimesh"] = picture()
	nodes.append(batch_of(box(painted(shown["multimesh"]))))
	var decal := Decal.new()
	nodes.append(decal)
	shown["next pass"] = picture()
	var first := StandardMaterial3D.new()
	first.next_pass = painted(shown["next pass"])
	nodes.append(block(first))
	var over: MeshInstance3D = block()
	shown["material overlay"] = picture()
	over.material_overlay = painted(shown["material overlay"])
	shown["surface override"] = picture()
	over.set_surface_override_material(0, painted(shown["surface override"]))
	nodes.append(over)
	var replaced: MultiMeshInstance3D = batch_of(box())
	shown["material override"] = picture()
	replaced.material_override = painted(shown["material override"])
	nodes.append(replaced)
	var sprite := Sprite3D.new()
	shown["sprite"] = picture()
	sprite.texture = shown["sprite"]
	nodes.append(sprite)
	var sparks := CPUParticles3D.new()
	shown["particles"] = picture()
	sparks.mesh = box(painted(shown["particles"]))
	nodes.append(sparks)
	var hidden: ImageTexture = picture()
	var unseen: MeshInstance3D = block(painted(hidden))
	unseen.visible = false
	nodes.append(unseen)
	var behind: ImageTexture = picture()
	var back: MeshInstance3D = block(painted(behind))
	back.position = Vector3(0.0, 0.0, 50.0)
	nodes.append(back)
	for node: Node3D in nodes:
		holder.add_child(node)
	for slot: int in Decal.TEXTURE_MAX:
		var texture: ImageTexture = picture()
		shown["decal picture %d" % slot] = texture
		decal.set_texture(slot as Decal.DecalTexture, texture)
	for frame: int in 120:
		stream.tick(eye)
		await process_frame
	for label: String in shown:
		check(detail_of(shown[label]).promoted, "a drawn picture sharpens: " + label)
	check(detail_of(hidden).seen == 0 and detail_of(behind).seen == 0, "a picture out of sight stays small")
	holder.free()
	stream.stop(self)

func check_budget() -> void:
	stream = Stream.new()
	stream.quality = "minimum"
	stream.attach(self)
	var budget := FrameBudget.new()
	var before: FrameBudget = FrameBudget.shared()
	budget.share()
	var traffic := DelayMeter.new()
	var texture: ImageTexture = picture(2048, true)
	var figure: MeshInstance3D = block(painted(texture))
	figure.skin = Skin.new()
	figure.position = Vector3(0.0, 0.0, -5.0)
	root.add_child(figure)
	stream.usec_per_mib = 0.0
	stream.saved_usec = -Stream.UPLOAD_MOST_USEC
	for frame: int in 2:
		budget.pacing.update(Time.get_ticks_usec(), true, true, false, true, traffic)
		stream.tick(eye)
		await process_frame
	check(stream.actors.has(texture.get_instance_id()), "a tight budget still sees the character")
	check(not detail_of(texture).promoted, "time overspent is paid back before the next upload")
	stream.saved_usec = 0
	stream.usec_per_mib = Stream.RATE_MOST
	check(stream.upload_cost(detail_of(texture).near) > 1000, "the upload is dearer than one frame allows")
	var frames: int = 0
	while frames < 60 and not detail_of(texture).promoted:
		budget.pacing.update(Time.get_ticks_usec(), true, true, false, true, traffic)
		stream.tick(eye)
		frames += 1
		await process_frame
	check(detail_of(texture).promoted, "a visible character sharpens beside an enemy however dear the last upload was")
	check(frames > 1, "a dear upload waits for saved time")
	check(stream.saved_usec <= 0, "an upload spends what was saved")
	figure.free()
	budget.unshare()
	if before != null:
		before.share()
	stream.stop(self)

func check_memory() -> void:
	const MIB: int = 1 << 20
	const GIB: int = 1 << 30
	var plan := Stream.Budget.new()
	var empty := PackedInt64Array()
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, empty, -1)
	check(plan.target == 2944 * MIB and plan.other == 148 * MIB, "unknown device keeps the conservative fallback and counts rendering overhead")
	var small := PackedInt64Array([4 * GIB, -1, -1])
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, small, -1)
	check(plan.target == 2944 * MIB, "a 4 GiB card without the extension stays below 3 GiB")
	check(Stream.Budget.card_limit(2 * GIB) < 2 * GIB, "small heaps lower the limit")
	var large := PackedInt64Array([8 * GIB, 7 * GIB, 2 * GIB])
	plan = Stream.Budget.new()
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, large, -1)
	check(plan.target > 6 * GIB and plan.target < 7 * GIB, "a larger heap admits extra detail")
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, PackedInt64Array([8 * GIB, 3 * GIB, 3 * GIB]), -1)
	var tight: int = plan.target
	check(tight == 2 * GIB - Stream.Budget.GUARD, "driver pressure takes effect immediately without counting the game twice")
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, large, -1)
	check(plan.target == tight + Stream.Budget.RECOVERY, "recovery is gradual")
	plan = Stream.Budget.new()
	plan.shared = true
	plan.physical = 32 * GIB
	plan.low_water = MemoryBudget.low_water(plan.physical)
	plan.update(2 * GIB, 600 * MIB, 1300 * MIB, empty, 10 * GIB)
	var initial: int = plan.target
	check(initial > 4 * GIB and initial < 5 * GIB, "32 GiB with 10 GiB available only lends a fraction of spare RAM to graphics")
	plan.charge(false, GIB)
	plan.update(3 * GIB, 600 * MIB + GIB, 1300 * MIB, empty, 9 * GIB)
	check(plan.target == initial and plan.base_textures == 600 * MIB, "own detail does not inflate the shared allowance on each sample")
	plan.physical = 16 * GIB
	plan.low_water = MemoryBudget.low_water(plan.physical)
	var local := PackedInt64Array([512 * MIB, 480 * MIB, 200 * MIB])
	plan.update(3 * GIB, 600 * MIB + GIB, 1300 * MIB, local, 7 * GIB)
	check(plan.target > 3 * GIB and plan.target < 3 * GIB + 280 * MIB, "a small integrated heap limits growth without charging the whole scene to it")
	plan.update(3 * GIB, 600 * MIB + GIB, 1300 * MIB, empty, GIB)
	check(plan.target < 3 * GIB, "a 16 GiB integrated system under host pressure sheds detail")
	plan.update(3 * GIB, 600 * MIB + GIB, 1300 * MIB, empty, 0)
	check(plan.target == 2 * GIB, "zero available RAM is pressure, not an unknown reading")

func check_costs() -> void:
	for preset: Dictionary in GraphicsSettings.PRESETS.values():
		for key: String in preset:
			check(RenderSnapshot.Costs.ROWS.has(key), "preset row with a cost basis: " + key)
	for key: String in GraphicsSettings.LIGHTING_ROWS:
		check(RenderSnapshot.Costs.ROWS.has(key), "lighting row with a cost basis: " + key)
	var switches: Dictionary[String, bool] = {}
	for row: Dictionary in PerformanceSwitches.SWITCHES:
		var key: String = row["key"]
		check(row.has("ram_mb") and not str(row.get("depends_on", "")).is_empty(), "performance row with requirements: " + key)
		switches[key] = true
	var file := ConfigFile.new()
	var low: Dictionary[String, bool] = PerformanceSwitches.recommend(2048, switches, file)
	check(not low["prepare_world"] and not low["prepare_faces"] and low["prepare_props"], "keep inexpensive preparation and honor the world dependency")
	check(PerformanceSwitches.recommend(10240, switches, file) == switches, "ample free RAM allows all estimates")
	file.set_value(PerformanceSwitches.SECTION, "prepare_world", true)
	check(PerformanceSwitches.recommend(2048, switches, file)["prepare_world"], "explicit settings survive")
	check(RenderSnapshot.Costs.surface_pixels(Vector2i(1280, 800), 0.5) == 256000, "half scale uses a quarter of the area")
	var sample := Stream.new()
	sample.quality = "high"
	var image := Image.create_empty(2048, 1024, true, Image.FORMAT_RGBA8)
	var texture: ImageTexture = sample.create_picture(image, false)
	sample.request(texture, 1)
	sample.advance(1, 0, Stream.UPLOAD_MOST_USEC)
	check(sample.memory.high_extra == (2048 * 1024 + 1024 * 512) * 4, "High counts the actual two mip levels over Medium")
	sample.advance(5000, 0, Stream.UPLOAD_MOST_USEC)
	check(sample.memory.high_extra == 0, "expired detail releases the charge")

func check_slow_round() -> void:
	stream = Stream.new()
	stream.quality = "high"
	var shown: ImageTexture = picture(512)
	stream.watching.append(1)
	stream.scenery_round.turn(0)
	stream.request(shown, 100)
	stream.advance(100, 0, Stream.UPLOAD_MOST_USEC)
	check(detail_of(shown).promoted, "a picture in view sharpens")
	stream.advance(9000, 0, Stream.UPLOAD_MOST_USEC)
	check(detail_of(shown).promoted, "a slow look round the place drops no picture it has not come back to")
	stream.scenery_round.turn(9000)
	stream.advance(9001, 0, Stream.UPLOAD_MOST_USEC)
	check(detail_of(shown).promoted, "the round it was seen in does not count against it")
	stream.scenery_round.turn(18000)
	stream.advance(18001, 0, Stream.UPLOAD_MOST_USEC)
	check(not detail_of(shown).promoted, "a whole round without it lets it go")

func check_yielding() -> void:
	stream = Stream.new()
	stream.quality = "high"
	var kept: ImageTexture = picture(512)
	var away: ImageTexture = picture(512)
	stream.request(kept, 100)
	stream.advance(100, 0, Stream.UPLOAD_MOST_USEC)
	stream.request(away, 101)
	stream.advance(101, 0, Stream.UPLOAD_MOST_USEC)
	stream.request(kept, 6000)
	stream.advance(6000, stream.memory.target, Stream.UPLOAD_MOST_USEC)
	check(detail_of(kept).promoted and not detail_of(away).promoted, "what is out of sight makes room before what is shown")
	stream.advance(6001, stream.memory.target, Stream.UPLOAD_MOST_USEC)
	check(not detail_of(kept).promoted, "a full card still drops a shown picture")
	stream.request(kept, 6002)
	stream.advance(6002, stream.memory.target - (4 << 20), Stream.UPLOAD_MOST_USEC)
	check(not detail_of(kept).promoted, "it does not come straight back on a sliver of room")
	stream.advance(6003, stream.memory.target - (256 << 20), Stream.UPLOAD_MOST_USEC)
	check(detail_of(kept).promoted, "it comes back when there is real room")

func check_tight_card() -> void:
	stream = Stream.new()
	stream.quality = "high"
	var shown: ImageTexture = picture(512)
	var sliver: int = stream.memory.target - (4 << 20)
	stream.request(shown, 0)
	stream.advance(0, 0, Stream.UPLOAD_MOST_USEC)
	var waits: Array[int] = []
	var now: int = 0
	for turn: int in 6:
		stream.request(shown, now)
		stream.advance(now, stream.memory.target, Stream.UPLOAD_MOST_USEC)
		check(not detail_of(shown).promoted, "a full card takes the shown picture down")
		var left: int = now
		while not detail_of(shown).promoted and now - left < 600000:
			now += 250
			stream.request(shown, now)
			stream.advance(now, sliver, Stream.UPLOAD_MOST_USEC)
		waits.append(now - left)
	check(detail_of(shown).promoted, "a picture in view sharpens again though the card stays tight")
	check(waits[0] >= 1000 and waits[0] <= 30000, "its first wait is short and still a wait: %d ms" % waits[0])
	check(waits[5] > waits[0], "a picture that keeps being taken down waits longer, so it does not flicker")
	check(waits.max() <= 180000, "and never for good: %d ms" % waits.max())
	stream.advance(now + Stream.HOLD_MS + 1, 0, Stream.UPLOAD_MOST_USEC)
	check(not detail_of(shown).promoted, "looked away from, it goes")
	now += Stream.HOLD_MS + 2
	stream.request(shown, now)
	stream.advance(now, sliver, Stream.UPLOAD_MOST_USEC)
	check(detail_of(shown).promoted, "and comes back at once at the next look")

class TimedStream extends Stream:
	func lapsed(detail: Detail, now: int) -> bool:
		return now - detail.seen > HOLD_MS

func drops_in_a_steady_view(over: Stream, round_ms: int) -> int:
	stream = over
	stream.quality = "high"
	var shown: Array[ImageTexture] = [picture(512), picture(512), picture(512)]
	stream.watching.append(1)
	for now: int in range(0, round_ms * 5, 100):
		if now % round_ms == 0:
			stream.scenery_round.turn(now)
		for index: int in shown.size():
			if now % round_ms == index * 100:
				stream.request(shown[index], now)
		stream.advance(now, 0, Stream.UPLOAD_MOST_USEC)
	return stream.downgrades

func check_steady_view() -> void:
	check(drops_in_a_steady_view(TimedStream.new(), 9000) >= 9, "a hold by the clock alone takes every picture down and up at each slow round")
	for round_ms: int in [1000, 9000, 30000]:
		check(drops_in_a_steady_view(Stream.new(), round_ms) == 0, "what stays in view keeps its look when a round takes %d ms" % round_ms)

func check_small_request() -> void:
	for character: bool in [true, false]:
		stream = Stream.new()
		stream.quality = "high"
		var large: ImageTexture = picture(2048, character)
		var little: ImageTexture = picture(512, character)
		stream.request(large, 100)
		stream.request(little, 100)
		stream.advance(100, stream.memory.target - (3 << 20), Stream.UPLOAD_MOST_USEC)
		check(detail_of(little).promoted and not detail_of(large).promoted, "an oversized request cannot starve the next picture")
		stream.advance(101, 0, Stream.UPLOAD_MOST_USEC)
		check(detail_of(large).promoted, "deferred pictures return when memory permits")
