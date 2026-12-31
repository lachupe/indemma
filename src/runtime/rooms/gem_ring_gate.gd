class_name GemRingGate
extends RefCounted
const LapSpy_gem_ring_gate = preload("res://tools/lap_spy.gd")

## The leaf a gem's palisade ring hangs in its gate (GemStand.hang_gates(), FIX.604): a model drawer's own leaf, the gem's, not a side row's
## (its rows say drawer "model:gem:<space>", so WayObject draws nothing there). Was FenceDoors.build_fence_doorway()'s `ring` path; the
## gate's leaf is WayObject's gate model or mesh, hung in the ring's own gap (RoomDoors.GATE_HALF wide, which the ring's gate model is
## built to take), turning for DoorState as a lid does (WayLid.hang_leaf()).
static func hang(view: MapRoomView, holder: Node3D, turn: Transform3D) -> void:
	LapSpy_gem_ring_gate.lap("gem_ring_gate:9")
	var height: float = CourseHeights.of("palisade")
	LapSpy_gem_ring_gate.lap("gem_ring_gate:10")
	var gate_half: float = RoomDoors.GATE_HALF
	LapSpy_gem_ring_gate.lap("gem_ring_gate:11")
	var gate := MeshInstance3D.new()
	LapSpy_gem_ring_gate.lap("gem_ring_gate:12")
	gate.name = "DoorLeaf"
	LapSpy_gem_ring_gate.lap("gem_ring_gate:13")
	var piece: String = WayObject.leaf_piece(true, "palisade")
	LapSpy_gem_ring_gate.lap("gem_ring_gate:14")
	var model: Mesh = WayObject.leaf_model(piece, 2.0 * gate_half - 0.06, height - 0.1)
	LapSpy_gem_ring_gate.lap("gem_ring_gate:15")
	if model != null:
		LapSpy_gem_ring_gate.lap("gem_ring_gate:16")
		gate.mesh = model
		LapSpy_gem_ring_gate.lap("gem_ring_gate:17")
		gate.material_override = Palette.shade(model.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0)
		LapSpy_gem_ring_gate.lap("gem_ring_gate:18")
		gate.set_meta("leaf_model", piece)
	else:
		LapSpy_gem_ring_gate.lap("gem_ring_gate:20")
		gate.mesh = WayObject.gate_mesh(2.0 * gate_half - 0.06, height - 0.1)
		LapSpy_gem_ring_gate.lap("gem_ring_gate:21")
		gate.material_override = Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
	LapSpy_gem_ring_gate.lap("gem_ring_gate:22")
	gate.set_meta("opaque_material", gate.material_override)
	LapSpy_gem_ring_gate.lap("gem_ring_gate:23")
	gate.set_meta("made", "fence")
	LapSpy_gem_ring_gate.lap("gem_ring_gate:24")
	holder.add_child(gate)
	LapSpy_gem_ring_gate.lap("gem_ring_gate:25")
	var foot: float = RoomDoors.ground_at(view, holder, turn, Vector3.ZERO) + 0.08
	LapSpy_gem_ring_gate.lap("gem_ring_gate:26")
	WayLid.hang_leaf(view, gate, turn, Vector3.DOWN, Vector3(gate_half - 0.03, foot, 0.0), Vector3.ONE, Transform3D.IDENTITY, WayLid.DOOR_SWING)
