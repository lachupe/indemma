class_name RoomWalls
extends RefCounted

var sides: Array[Dictionary] = []
var toward := PackedVector3Array()
var deck_ways := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var floor: Dictionary = {}
var own: Dictionary = {}
