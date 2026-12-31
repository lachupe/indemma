class_name FloorTextures
extends RefCounted
const LapSpy_floor_textures = preload("res://tools/lap_spy.gd")

var shelf: FloorPictureShelf = null
var digest: String = ""
var flags: int = 0
var kinds := PackedInt32Array()
var colours := PackedColorArray()
var where: ImageTexture = null
var shade: ImageTexture = null
var bytes: int = 0

func _notification(what: int) -> void:
	LapSpy_floor_textures.lap("floor_textures:14")
	if what == NOTIFICATION_PREDELETE and shelf != null:
		LapSpy_floor_textures.lap("floor_textures:15")
		shelf.release(digest, bytes)
