class_name FaceHolder
extends Node3D
const LapSpy_face_holder = preload("res://tools/lap_spy.gd")
## The holder of a side's cliff face (RoomCliffs.build_cliff(), ARCH.15), with what a neighbour asks of it as a typed field.

## Where two of the side's cliffs turn a corner: the hip kept for each end (RoomCliffs.corner_hip()); empty for a side
## that is not cliffed.
var hips: Dictionary = {}
