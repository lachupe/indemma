class_name FloorPicture
extends RefCounted

const KEPT: StringName = &"floor_picture"
const WHERE: StringName = &"floor_where"
const SHADE: StringName = &"floor_shade"
const SLOT_KINDS: StringName = &"floor_slot_kinds"
const SLOT_COLOURS: StringName = &"floor_slot_colours"
const FLAGS: StringName = &"floor_picture_flags"

var settled: bool = false
var found: bool = false
var flags: int = 0
var where: Texture2D = null
var shade: Texture2D = null
var kinds := PackedInt32Array([-1, -1, -1, -1])
var colours := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
var textures: FloorTextures = null
var _users: Array[WeakRef] = []

func attach(material: ShaderMaterial) -> void:
	material.set_meta(KEPT, self)
	if settled:
		bind(material)
	else:
		_users.append(weakref(material))

func settle(from: FloorTextures, data: FloorPictureData) -> void:
	settled = true
	if from != null:
		textures = from
		found = true
		flags = from.flags
		where = from.where
		shade = from.shade
		kinds = from.kinds
		colours = from.colours
	elif data != null:
		found = true
		flags = data.flags
		kinds = data.kinds
		colours = data.colours
	for held: WeakRef in _users:
		var material: ShaderMaterial = held.get_ref() as ShaderMaterial
		if material != null:
			bind(material)
	_users.clear()

func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter(WHERE, where)
	material.set_shader_parameter(SHADE, shade)
	material.set_shader_parameter(SLOT_KINDS, Vector4i(kinds[0], kinds[1], kinds[2], kinds[3]))
	material.set_shader_parameter(SLOT_COLOURS, colours)
	material.set_shader_parameter(FLAGS, flags)

func wanted() -> bool:
	for held: WeakRef in _users:
		if held.get_ref() != null:
			return true
	return false

func has_textures() -> bool:
	return where != null or shade != null
