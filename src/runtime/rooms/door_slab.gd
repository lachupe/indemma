class_name DoorSlab
extends MeshInstance3D
## A leaf that is a slab of the wall (RoomDoors.hang_slab_leaf(), ARCH.15): the depths of its two faces from the side and
## the rest transform and half width it hangs by, as typed fields where they were metas read by name.

## Its room face's depth from the side, and its far face's (what a bookcase on it stands against).
var near: float = 0.0
var far: float = 0.0
## The slab's mesh-to-leaf offset when it lies shut.
var rest: Transform3D = Transform3D.IDENTITY
## Half its width: where the hinge stands.
var half: float = 0.0
