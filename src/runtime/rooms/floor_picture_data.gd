class_name FloorPictureData
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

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
	LapSpy.lap("floor_picture_data:15")
	return flags == 0

func bytes() -> int:
	LapSpy.lap("floor_picture_data:18")
	var total: int = 0
	LapSpy.lap("floor_picture_data:19")
	for image: Image in [where, shade]:
		LapSpy.lap("floor_picture_data:20")
		if image != null:
			LapSpy.lap("floor_picture_data:21")
			total += image.get_data_size()
	LapSpy.lap("floor_picture_data:22")
	return total
