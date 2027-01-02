class_name GroundWayPlan
extends RefCounted

var points: PackedVector3Array
var piece: String
var faces: Array
var width: float
var course: PackedVector3Array
var rock: Material
var stages: Array
var look: String
var tint: Color
var rope_across: Vector3
var legs: Array

func bare() -> bool:
	return points.size() < 2 or piece == "arrow"

func draft() -> WayDraft:
	return null if bare() else WayDraft.new(GroundWayBuilder.shaped.bind(self))
