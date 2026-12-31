class_name RoomWalls
extends RefCounted
const LapSpy_room_walls = preload("res://tools/lap_spy.gd")

var sides: Array[Dictionary] = []
var toward := PackedVector3Array()
var deck_ways := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var floor: Dictionary = {}
var own: Dictionary = {}
