class_name FloorPictureData
extends RefCounted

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
	return flags == 0

func bytes() -> int:
	var total: int = 0
	for image: Image in [where, shade]:
		if image != null:
			total += image.get_data_size()
	return total
