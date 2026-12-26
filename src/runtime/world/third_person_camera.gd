class_name ThirdPersonCamera
extends RefCounted

const PITCH_LEAST: float = -0.9
## The closest the wheel takes third person, a camera size at full size: about a body length (2 units) off the figure.
const CLOSEST: float = 1.5
## How far over the land the eye and its line are kept, at full size (the high view's OrbitRig.KEEP_CLEAR is 0.7), and how
## near what it looks at the land is read from and the camera comes in to.
const CLEAR: float = 0.3
const FROM: float = 0.25
const IN_HOLD: float = 0.3
const OUT_HOLD: float = 1.0
## How it eases to what was taken: the share of what is left a second, and the fastest it goes, a second, as a share of
## the distance (the move in) and radians (the lift: third person is never lifted, but a lift the high view had is
## given back so, the view mode changed).
const IN_RATE: float = 4.0
const OUT_RATE: float = 2.5
const IN_SPEED: float = 0.6
const OUT_SPEED: float = 0.55
const LIFT_IN_SPEED: float = 0.9
const LIFT_OUT_SPEED: float = 0.4
## Within this much of the share, or radians of the lift, the land is taken to ask for what the camera has.
const SAME: float = 0.02
