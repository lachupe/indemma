class_name Door
extends RefCounted
const LapSpy_door = preload("res://tools/lap_spy.gd")

## How a door's leaf is hung and where it stands: what MapRoomView.hang_leaf() gives it and what
## set_door_open() and turn_leaf() keep up as it swings. One per leaf, kept on the leaf under the meta
## "door" (Door.of()), so that its builder, its swing, the walk (Walker.walk_out_local()) and the tests
## read typed fields instead of a dozen loose metas whose names and types nothing checked.
##
## A reference, where the metas were values: a leaf duplicated with Node.duplicate() would share its Door with
## the copy. Nothing duplicates a leaf (they are built or instantiated), so this changes nothing today.
## The swing's tween binds the leaf, never the Door, so that the Door and its tween do not hold each other.

## The meta a leaf keeps its Door under.
const META: StringName = &"door"
## The node a gem's gate leaf hangs under in the view of the room its way comes from, and the way's direction (GemStand.hang_gates(), FIX.604):
## WayLid.door_leaves() finds it there, so the room's door state turns it.
const GEM_GATE: String = "GemGate_"
## How long any hung leaf (WayLid.hang_leaf()) swings shut to open, easing out (FIX.433: 0.4 s eased in and out felt slow).
const SWING_SECONDS: float = 0.5
## A DELAYED door's leaf (MapPresentation.delayed_door()): a slow, heavy opening, a boulder rolled or a slab ground aside.
const DELAYED_SWING_SECONDS: float = 2.2

## The side's (or the hatch's) frame the leaf hangs in; its origin is the middle of the opening.
var frame: Transform3D = Transform3D.IDENTITY
## What the leaf turns about, in the frame.
var axis: Vector3 = Vector3.DOWN
## Where the hinge stands, in the frame.
var hinge: Vector3 = Vector3.ZERO
## The leaf's scale, applied about the hinge.
var stretch: Vector3 = Vector3.ONE
## What carries the mesh from the hinge to where it lies, in the mesh's own units before `stretch`.
var offset: Transform3D = Transform3D.IDENTITY
## How far it turns when open.
var open_angle: float = 0.0
## Whether it is drawn open, or swinging open.
var open: bool = false
## How far it stands turned from shut now.
var angle: float = 0.0
## Whether it swings away, into the room across (MapRoomView.set_door_open()).
var away: bool = false
## Whether it swings one way whoever opens it (set_door_open()'s `away` is not asked): a gem's gate, which opens outward (FIX.604; the user,
## 2026-11-19: all a gem's leaves open outward).
var fixed: bool = false
## How far it moves when open, in the frame, where it moves and does not turn (a gem's stone block, pushed out and slid aside: FEAT.324).
## ZERO for a leaf that swings; `open_angle` is then 1, the share of the move.
var slide: Vector3 = Vector3.ZERO
var lift_holder: Node3D = null
var laid: Node3D = null
var aside: Vector3 = Vector3.ZERO
## Where it turns about when it swings away (MapRoomView.away_hinge()); worked out the first time it does.
var away_hinge: Vector3 = Vector3.ZERO
## Whether away_hinge has been worked out yet (it was a meta set only then).
var has_away_hinge: bool = false
## How long a swing from shut to open takes: SWING_SECONDS, or DELAYED_SWING_SECONDS for a DELAYED door.
var seconds: float = 0.0
## The swing under way, or null.
var tween: Tween = null

## The Door a leaf was hung with, or null for a node that is not a hung leaf.
static func of(node: Node) -> Door:
	LapSpy_door.lap("door:61")
	if node == null or not node.has_meta(META):
		LapSpy_door.lap("door:62")
		return null
	LapSpy_door.lap("door:63")
	return node.get_meta(META) as Door

## Where the leaf lies shut, in the frame, before the frame: its mesh carried to the hinge and stretched.
func shut_transform() -> Transform3D:
	LapSpy_door.lap("door:67")
	return Transform3D(Basis.from_scale(stretch), hinge) * offset

## The leaf's transform turned `at` from shut, about its hinge or, swung away, about `away_hinge` the other way.
func transform_at(at: float) -> Transform3D:
	LapSpy_door.lap("door:71")
	if aside == Vector3.ZERO:
		LapSpy_door.lap("door:72")
		return swung_at(at)
	LapSpy_door.lap("door:73")
	return Transform3D(Basis(), aside * (at / open_angle)) * swung_at(at)

func swung_at(at: float) -> Transform3D:
	LapSpy_door.lap("door:76")
	if slide != Vector3.ZERO:
		LapSpy_door.lap("door:77")
		return frame * Transform3D(Basis(), slide * (at / open_angle)) * shut_transform()
	LapSpy_door.lap("door:78")
	if away:
		LapSpy_door.lap("door:79")
		return frame * Transform3D(Basis(-axis, at), away_hinge) * Transform3D(Basis(), -away_hinge) * shut_transform()
	LapSpy_door.lap("door:80")
	return frame * Transform3D(Basis(axis, at) * Basis.from_scale(stretch), hinge) * offset
