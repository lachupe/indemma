class_name FloorPictureData
extends RefCounted
const LapSpy_floor_picture_data = preload("res://tools/lap_spy.gd")

var digest: String = ""
var flags: int = 0
var width: int = 0
var height: int = 0
var mips: int = 0
var where: Image = null
var shade: Image = null
var kinds := PackedInt32Array()
var colours := PackedColorArray()

func needs_none() -> bool:
	LapSpy_floor_picture_data.lap("floor_picture_data:15")
	return flags == 0

func bytes() -> int:
	LapSpy_floor_picture_data.lap("floor_picture_data:18")
	var total: int = 0
	LapSpy_floor_picture_data.lap("floor_picture_data:19")
	for image: Image in [where, shade]:
		LapSpy_floor_picture_data.lap("floor_picture_data:20")
		if image != null:
			LapSpy_floor_picture_data.lap("floor_picture_data:21")
			total += image.get_data_size()
	LapSpy_floor_picture_data.lap("floor_picture_data:22")
	return total
