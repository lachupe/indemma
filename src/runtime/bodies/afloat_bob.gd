extends Node3D

# A boat afloat rocks on its water (MapProps.place(), the kind placed "water"): a slow heave, a slower roll from side to
# side and a little pitch, each boat out of step with the next by where it lies. Three sines a frame on one node; the
# boat's pieces ride on it, and the prop's holder, which the editor moves, stays where it was put.

## How far the boat rises and falls, in units, and how far it rolls and pitches, in radians.
const HEAVE: float = 0.05
const ROLL: float = 0.04
const PITCH: float = 0.02

var phase: float = 0.0

func _ready() -> void:
	phase = fposmod(global_position.x * 0.37 + global_position.z * 0.61, TAU)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"bodies.afloat_bob")
	process_frame_work(_delta)
	FrameBudget.end(&"bodies.afloat_bob")

func process_frame_work(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.001 + phase
	position.y = HEAVE * sin(t * 1.1)
	rotation.z = ROLL * sin(t * 0.7)
	rotation.x = PITCH * sin(t * 0.9 + 1.3)
