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
	stream.advance(10, Stream.TARGET, Stream.UPLOAD_MOST_USEC)
	check(not character.promoted and not scenery.promoted, "no promotion without temporary space")
	stream.advance(11, 0, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and not scenery.promoted and stream.upgrades == 1, "one upload, visible character first")
	stream.advance(12, 0, Stream.UPLOAD_MOST_USEC)
	check(scenery.promoted and stream.upgrades == 2, "nearby scenery follows")
	stream.request(actor, 5000)
	stream.advance(5000, Stream.TARGET, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and not scenery.promoted, "return unused scenery to its small mip before characters")
	stream.advance(10000, 0, Stream.UPLOAD_MOST_USEC)
	check(not character.promoted and stream.downgrades == 2, "unseen character yields memory")
	stream.request(actor, 10001)
	stream.advance(10001, 0, Stream.UPLOAD_MOST_USEC)
	check(character.promoted and actor.get_size() == Vector2(source.get_size()), "return from the CPU image with the same layout")
	stream.stop(self)
	eye = Camera3D.new()
	root.add_child(eye)
	eye.make_current()
	await process_frame
	check_load()
	check_painting()
	await check_drawn()
	await check_budget()
	eye.free()
	end_test()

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
