class_name FloorPicture
extends RefCounted
const LapSpy_floor_picture = preload("res://tools/lap_spy.gd")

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
	LapSpy_floor_picture.lap("floor_picture:17")
	return material.get_meta(KEPT) as FloorPicture if material.has_meta(KEPT) else null

func attach(material: ShaderMaterial, fitting: Callable = Callable()) -> void:
	LapSpy_floor_picture.lap("floor_picture:20")
	if not fitting.is_valid():
		LapSpy_floor_picture.lap("floor_picture:21")
		fitting = FloorSlots.refit
	LapSpy_floor_picture.lap("floor_picture:22")
	material.set_meta(KEPT, self)
	LapSpy_floor_picture.lap("floor_picture:23")
	if settled:
		LapSpy_floor_picture.lap("floor_picture:24")
		fitting.call(material)
	else:
		LapSpy_floor_picture.lap("floor_picture:26")
		_users.append({"material": weakref(material), "fitting": fitting})

func settle(from: FloorTextures, data: FloorPictureData) -> void:
	LapSpy_floor_picture.lap("floor_picture:29")
	settled = true
	LapSpy_floor_picture.lap("floor_picture:30")
	if from != null:
		LapSpy_floor_picture.lap("floor_picture:31")
		textures = from
		LapSpy_floor_picture.lap("floor_picture:32")
		found = true
		LapSpy_floor_picture.lap("floor_picture:33")
		flags = from.flags
		LapSpy_floor_picture.lap("floor_picture:34")
		where = from.where
		LapSpy_floor_picture.lap("floor_picture:35")
		shade = from.shade
		LapSpy_floor_picture.lap("floor_picture:36")
		kinds = from.kinds
		LapSpy_floor_picture.lap("floor_picture:37")
		colours = from.colours
	elif data != null:
		LapSpy_floor_picture.lap("floor_picture:39")
		found = true
		LapSpy_floor_picture.lap("floor_picture:40")
		flags = data.flags
		LapSpy_floor_picture.lap("floor_picture:41")
		kinds = data.kinds
		LapSpy_floor_picture.lap("floor_picture:42")
		colours = data.colours
	LapSpy_floor_picture.lap("floor_picture:43")
	for user: Dictionary in _users:
		LapSpy_floor_picture.lap("floor_picture:44")
		var material: ShaderMaterial = (user["material"] as WeakRef).get_ref() as ShaderMaterial
		LapSpy_floor_picture.lap("floor_picture:45")
		var fitting: Callable = user["fitting"]
		LapSpy_floor_picture.lap("floor_picture:46")
		if material != null and fitting.is_valid():
			LapSpy_floor_picture.lap("floor_picture:47")
			fitting.call(material)
	LapSpy_floor_picture.lap("floor_picture:48")
	_users.clear()

func wanted() -> bool:
	LapSpy_floor_picture.lap("floor_picture:51")
	for user: Dictionary in _users:
		LapSpy_floor_picture.lap("floor_picture:52")
		if (user["material"] as WeakRef).get_ref() != null:
			LapSpy_floor_picture.lap("floor_picture:53")
			return true
	LapSpy_floor_picture.lap("floor_picture:54")
	return false

func has_textures() -> bool:
	LapSpy_floor_picture.lap("floor_picture:57")
	return where != null or shade != null
