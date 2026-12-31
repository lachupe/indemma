extends RefCounted

const LAMP_HIGH := 2.0
const METRES := 24.0
const AGED = preload("res://tools/great_way_stage/moria_age.gdshader")
const AGED_CARVED = preload("res://tools/great_way_stage/moria_age_carved.gdshader")


static func stone(folder: String, name: String, roughness: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	if not folder.is_empty():
		var picture := Image.load_from_file("%s/%s.png" % [folder, name])
		picture.generate_mipmaps()
		made.albedo_texture = ImageTexture.create_from_image(picture)
	made.uv1_scale = Vector3.ONE / METRES
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.vertex_color_use_as_albedo = true
	made.roughness = roughness
	return made


static func polish(looks: Dictionary[String, Material], asked: Dictionary) -> void:
	for role: String in asked:
		var wanted := TypedRead.dict(asked, role)
		var softer := looks[role].duplicate() as StandardMaterial3D
		softer.roughness = TypedRead.num(wanted, "rough")
		softer.metallic_specular = TypedRead.num(wanted, "shine")
		looks[role] = softer


static func spread(held: Dictionary, room: Vector4, feet: PackedVector3Array, flight: Vector4) -> Dictionary[String, Variant]:
	var found: Dictionary[String, Variant] = {}
	for name: String in ["worn", "base", "heap", "drift", "patchy", "stain", "nose_dust", "broken", "pocket", "ledge"]:
		found[name] = TypedRead.num(held, name)
	for name: String in ["dust_colour", "film"]:
		var three := TypedRead.arr(held, name)
		found[name] = Vector3(TypedRead.num_of(three[0]), TypedRead.num_of(three[1]), TypedRead.num_of(three[2]))
	var wander := TypedRead.arr(held, "wander")
	found["wander"] = Vector2(TypedRead.num_of(wander[0]), TypedRead.num_of(wander[1]))
	var lanes := PackedVector4Array()
	var halves := PackedFloat32Array()
	for entry: Variant in TypedRead.arr(held, "lanes"):
		var lane := TypedRead.arr_of(entry)
		lanes.append(Vector4(TypedRead.num_of(lane[0]), -TypedRead.num_of(lane[1]), TypedRead.num_of(lane[2]), -TypedRead.num_of(lane[3])))
		halves.append(TypedRead.num_of(lane[4]))
	found["lanes"] = lanes
	found["lane_half"] = halves
	found["lane_count"] = lanes.size()
	found["feet"] = feet
	found["foot_count"] = feet.size()
	found["room"] = room
	found["flight"] = flight
	return found


static func joint_spread(held: Dictionary, found: Dictionary[String, Variant]) -> Dictionary[String, Variant]:
	var filled: Dictionary[String, Variant] = found.duplicate()
	var dust: Vector3 = found["dust_colour"]
	filled["dust_colour"] = dust * TypedRead.num(held, "joint_dust")
	return filled


static func loose_spread(held: Dictionary, found: Dictionary[String, Variant]) -> Dictionary[String, Variant]:
	var lit: Dictionary[String, Variant] = found.duplicate()
	var spill := TypedRead.arr(held, "spill")
	lit["spill"] = Vector3(TypedRead.num_of(spill[0]), TypedRead.num_of(spill[1]), TypedRead.num_of(spill[2]))
	return lit


static func hang_lamp(looks: Dictionary[String, Material], under: Vector3) -> void:
	for role: String in looks:
		var aged_stone := looks[role] as ShaderMaterial
		if aged_stone != null:
			aged_stone.set_shader_parameter("lamp", under + Vector3.UP * LAMP_HIGH)


static func stair_spread(held: Dictionary, found: Dictionary[String, Variant], from: float, to: float) -> Dictionary[String, Variant]:
	var lit: Dictionary[String, Variant] = found.duplicate()
	var bounce := TypedRead.arr(held, "bounce")
	lit["bounce"] = Vector3(TypedRead.num_of(bounce[0]), TypedRead.num_of(bounce[1]), TypedRead.num_of(bounce[2]))
	lit["lean"] = TypedRead.num(held, "lean")
	lit["settle"] = TypedRead.num(held, "settle")
	lit["climb"] = Vector2(from, to)
	return lit


static func aged(clean: StandardMaterial3D, asked: Dictionary[String, Variant], carved: bool) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = AGED_CARVED if carved else AGED
	for name: String in asked:
		made.set_shader_parameter(name, asked[name])
	made.set_shader_parameter("metres", METRES)
	made.set_shader_parameter("stone", clean.detail_albedo if carved else clean.albedo_texture)
	var paint := clean.albedo_color.srgb_to_linear()
	made.set_shader_parameter("tint", Vector3(paint.r, paint.g, paint.b))
	made.set_shader_parameter("rough", clean.roughness)
	made.set_shader_parameter("shine", clean.metallic_specular)
	if carved:
		made.set_shader_parameter("skin", clean.albedo_texture)
		made.set_shader_parameter("bumps", clean.normal_texture)
	return made


static func in_game(place: Node3D, stones: Dictionary[String, StandardMaterial3D], asked: Dictionary) -> int:
	var made: Dictionary[Material, ShaderMaterial] = {}
	for name: String in stones:
		made[stones[name]] = _shaded(stones[name], TypedRead.num(asked, name))
	var changed := 0
	for node: Node in place.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.material_override not in made:
			continue
		piece.mesh = _in_tiles(piece.mesh)
		piece.material_override = made[piece.material_override]
		changed += 1
	return changed


static func _shaded(stone_of: StandardMaterial3D, roughness: float) -> ShaderMaterial:
	var shaded := ShaderMaterial.new()
	shaded.shader = Palette.BOTH_SHADER
	shaded.set_shader_parameter("use_texture", stone_of.albedo_texture != null)
	shaded.set_shader_parameter("source_texture", stone_of.albedo_texture)
	shaded.set_shader_parameter("saturation", 1.0)
	shaded.set_shader_parameter("detail_kind", Palette.DETAIL_NONE)
	shaded.set_shader_parameter("base_roughness", roughness)
	return shaded


static func _in_tiles(mesh: Mesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i: int in spots.size():
			spots[i] /= METRES
		arrays[Mesh.ARRAY_TEX_UV] = spots
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i: int in tones.size():
			tones[i] = tones[i].linear_to_srgb()
		arrays[Mesh.ARRAY_COLOR] = tones
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
