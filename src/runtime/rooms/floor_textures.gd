class_name FloorTextures
extends RefCounted

var shelf: FloorPictureShelf = null
var digest: String = ""
var flags: int = 0
var kinds := PackedInt32Array()
var colours := PackedColorArray()
var where: ImageTexture = null
var shade: ImageTexture = null
var bytes: int = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and shelf != null:
		shelf.release(digest, bytes)
