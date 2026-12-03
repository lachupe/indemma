class_name WayRubbleLook
extends RefCounted
## The look of a "plug" leaf (the row's leaf.kind, decided by the bake: DoorLook.arch_leaf()), the old CaveRubble brought back into WayObject's
## look library (FIX.794 slice 2f): a shut door of rock in a cave shell: the arch the shell carves, stopped by a fall of rubble (the kit's rubble collapse, FEAT.212). The model has a
## flat back, so one stands against each face of the side, or only on the face that knows the door. One leaf: it moves aside whole when the door opens
## (WayLid.hang_leaf()).

const MODEL: String = "res://assets/props/meshy-cave-formations/Cave_Rubble_Collapse.glb"
## Units past the opening's sides and top that the rubble reaches, how deep one face of it is, and how far its foot is sunk.
const LIP: float = 0.3
const DEPTH: float = 1.1
const SINK: float = 0.9
## The model is painted pale, to be tinted to its cave's rock.
const TINT: float = 1.05
## How much the palette lifts the rubble's colour (tinted()).
const LIFT: float = 0.02
## The heap narrows toward its top: how much wider it stands, per unit of an opening taller than TALL, to fill the arch's shoulders.
const TALL: float = 3.0
const WIDEN: float = 0.12

## Hangs the rubble in the opening `clear` (half its width, its top, half its depth) of `view`'s side, in the frame `turn`. False where the model is not
## installed. `face` 1 or -1: a door hidden from the other room, on this face of the side only (+Z or -Z), so that the rock of the other stays whole.
static func hang(view: MapRoomView, holder: Node3D, turn: Transform3D, _side: int, clear: Vector3, colour: Color, face: int = 0) -> bool:
	var mesh: Mesh = model()
	if mesh == null:
		return false
	var box: AABB = mesh.get_aabb()
	var half: float = clear.x + LIP + WIDEN * maxf(clear.y - TALL, 0.0)
	var ground: float = lowest_floor(view, holder, turn, half) - SINK
	var stretch := Vector3(2.0 * half / box.size.x, (clear.y + LIP - ground) / box.size.y, DEPTH / box.size.z)
	var rock: Material = tinted(mesh, colour)
	var leaf := MeshInstance3D.new()
	leaf.name = WayLooks.PIECE
	leaf.mesh = mesh
	leaf.material_override = rock
	leaf.set_meta("opaque_material", rock)
	leaf.set_meta("made", "rock")
	holder.add_child(leaf)
	var across: float = 2.0 * half
	var pivot := Vector3(clear.x + WayLooks.BOULDER_PIVOT * across, 0.0, 0.0)
	var foot := Vector3(box.get_center().x, box.position.y, box.position.z)   # its flat back, on the side's line
	var toward: float = -1.0 if face < 0 else 1.0
	var offset := Transform3D(Basis(Vector3.UP, 0.0 if toward > 0.0 else PI), Vector3(-pivot.x / stretch.x, ground / stretch.y, 0.0)) * Transform3D(Basis(), -foot)
	WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, stretch, offset, WayLooks.BOULDER_ROLL)
	if face == 0:   # the other face's, back to back with it
		var twin := MeshInstance3D.new()
		twin.name = "DoorHeap"
		twin.mesh = mesh
		twin.material_override = rock
		twin.set_meta("opaque_material", rock)
		twin.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0 * foot.x, 0.0, 2.0 * foot.z))
		leaf.add_child(twin, true)
	return true

## The lowest the shell's floor stands across the opening, `half` either side of its middle, over the frame `turn`: the rubble's foot reaches it all along.
static func lowest_floor(view: MapRoomView, holder: Node3D, turn: Transform3D, half: float) -> float:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null:
		return RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	var to_view := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			to_view = (node as Node3D).transform * to_view
		node = node.get_parent()
	var whole: Transform3D = to_view * turn
	var lowest: float = INF
	for k: int in range(-2, 3):
		var foot: Vector3 = whole * Vector3(half * k * 0.5, 0.0, 0.0)
		lowest = minf(lowest, field.floor_at(foot.x, foot.z) - foot.y)
	return lowest

## The model's mesh, loaded once (CaveKit's cache); null where it is not installed.
static func model() -> Mesh:
	return CaveKit.loaded("cave_formation/rubble_door", MODEL)

## The model's own paint, multiplied by its cave's rock, through the palette (one material a colour, Palette's cache); lifted a little, for the map
## camera, which looks down where no lamp reaches.
static func tinted(mesh: Mesh, colour: Color) -> Material:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(minf(colour.r * TINT, 1.0), minf(colour.g * TINT, 1.0), minf(colour.b * TINT, 1.0)), 1.0, LIFT)
