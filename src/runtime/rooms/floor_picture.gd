class_name FloorPicture
extends RefCounted

const KEPT: StringName = &"floor_picture"

var settled: bool = false
var found: bool = false
var flags: int = 0
var where: Texture2D = null
var shade: Texture2D = null
var kinds := PackedInt32Array([-1, -1, -1, -1])
var colours := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
var textures: FloorTextures = null
var _users: Array[Dictionary] = []

static func of(material: ShaderMaterial) -> FloorPicture:
	return material.get_meta(KEPT) as FloorPicture if material.has_meta(KEPT) else null

func attach(material: ShaderMaterial, fitting: Callable = Callable()) -> void:
	if not fitting.is_valid():
		fitting = FloorSlots.refit
	material.set_meta(KEPT, self)
	if settled:
		fitting.call(material)
	else:
		_users.append({"material": weakref(material), "fitting": fitting})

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
	for user: Dictionary in _users:
		var material: ShaderMaterial = (user["material"] as WeakRef).get_ref() as ShaderMaterial
		var fitting: Callable = user["fitting"]
		if material != null and fitting.is_valid():
			fitting.call(material)
	_users.clear()

func wanted() -> bool:
	for user: Dictionary in _users:
		if (user["material"] as WeakRef).get_ref() != null:
			return true
	return false

func has_textures() -> bool:
	return where != null or shade != null
