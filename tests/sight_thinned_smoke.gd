# tier: fast
extends "res://tests/test_support.gd"

const FEET := Vector3(3.0, 2.0, -5.0)
const HEIGHTS: Array[float] = [-1.2, -0.4, 0.0, 0.1, 0.2]
const TILTS: Array[float] = [0.3, 0.5, 0.8, 1.2]
const YAWS: int = 8
const REACH: int = 12
const STEP: float = 0.25
const AWAY: float = 12.0

var failed: bool = false

func _initialize() -> void:
	for scale: float in [1.0, 0.4]:
		for tilt: float in TILTS:
			for turn: int in YAWS:
				look(scale, tilt, TAU * turn / YAWS)
	print("Sight thinned smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func look(scale: float, tilt: float, yaw: float) -> void:
	var figure: Vector3 = SightCone.figure(FEET, scale)
	var flat := Vector3(sin(yaw), 0.0, cos(yaw))
	var eye: Vector3 = figure + (flat * cos(tilt) + Vector3.UP * sin(tilt)) * AWAY * scale
	var width: float = SightCone.Props.radius_for(scale, false)
	var said: String = "scale %.1f tilt %.1f yaw %.2f" % [scale, tilt, yaw]
	var floors: bool = false
	for height: float in HEIGHTS:
		for x: int in range(-REACH, REACH + 1):
			for z: int in range(-REACH, REACH + 1):
				var at: Vector3 = FEET + Vector3(x * STEP, height, z * STEP) * scale
				floors = floors or SightCone.Props.opens(eye, figure, width, at)
	check(not floors, "The floor, steps and a plinth round the feet stay whole, %s" % said)
	var behind: Vector3 = figure - (eye - figure).normalized() * width
	check(not SightCone.Props.opens(eye, figure, width, behind), "What stands behind the figure stays whole, %s" % said)
	var between: Vector3 = figure.lerp(eye, 0.3)
	check(SightCone.Props.opens(eye, figure, width, between), "What stands on the line to the figure opens, %s" % said)
	var aside: Vector3 = between + flat.rotated(Vector3.UP, PI * 0.5) * width * 3.0
	check(not SightCone.Props.opens(eye, figure, width, aside), "What stands beside the line stays whole, %s" % said)
	check(not SightCone.Props.opens(eye, figure, SightCone.Props.radius_for(scale, true), between), "First person opens nothing")
