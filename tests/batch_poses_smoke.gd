# tier: fast
extends "res://tests/test_support.gd"

const STRIDE: int = 20
const AT: Array[Vector3] = [Vector3(1.0, 0.5, 1.0), Vector3(4.0, 0.25, -3.0), Vector3(-6.0, 0.0, 2.0)]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func laid() -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	for index: int in AT.size():
		rows.append_array(BatchPoses.to_rows([Transform3D(Basis(Vector3.UP, 0.4 * index), AT[index])]))
		for number: int in range(12, STRIDE):
			rows.append(0.01 * (index * STRIDE + number))
	return rows

func whole(rows: PackedFloat32Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.instance_count = AT.size()
	many.buffer = rows
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_scatter"
	batch.multimesh = many
	batch.set_meta("decorative", true)
	BatchPoses.keep_rows(batch, rows, STRIDE)
	return batch

func drawn(batch: MultiMeshInstance3D, index: int) -> Transform3D:
	return BatchPoses.from_rows(batch.multimesh.buffer, index * STRIDE)

func tail(rows: PackedFloat32Array, index: int) -> PackedFloat32Array:
	return rows.slice(index * STRIDE + 12, (index + 1) * STRIDE)

func run() -> void:
	cleared()
	turned()
	stood_round()
	held()
	print("Batch poses smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func cleared() -> void:
	var given := laid()
	var kept := given.duplicate()
	var room := MapRoomView.new()
	var batch := whole(given)
	room.add_child(batch)
	var circles: Array[Vector3] = [Vector3(AT[1].x, AT[1].z, 0.5)]
	PropSlots.clear_scatter(room, circles)
	check(drawn(batch, 1).basis.get_scale().x < 0.001 and drawn(batch, 1).origin.is_equal_approx(AT[1]),
		"what a prop stands on is gone from the numbers the graphics card is given: %s" % drawn(batch, 1))
	for index: int in [0, 2]:
		check(drawn(batch, index).is_equal_approx(BatchPoses.from_rows(kept, index * STRIDE)), "piece %d stays where it was" % index)
	for index: int in AT.size():
		check(tail(batch.multimesh.buffer, index) == tail(kept, index), "piece %d keeps its colour and its numbers for the shader" % index)
		var pose: Transform3D = BatchPoses.of(batch)[index]
		check(pose.is_equal_approx(drawn(batch, index)), "piece %d is known where it is drawn" % index)
	check(given == kept, "the numbers the batch was laid from, which other rooms may share, are not written into")
	circles = [Vector3(AT[2].x, AT[2].z, 0.5)]
	PropSlots.clear_scatter(room, circles)
	check(drawn(batch, 1).basis.get_scale().x < 0.001 and drawn(batch, 2).basis.get_scale().x < 0.001, "a second prop's clearing keeps the first's")
	room.free()

func turned() -> void:
	var given := laid()
	var batch := whole(given)
	batch.multimesh.visible_instance_count = 2
	var back := Basis.from_scale(Vector3(0.5, 1.0, 0.25))
	BatchPoses.turn(batch, back)
	for index: int in AT.size():
		var was: Transform3D = BatchPoses.from_rows(given, index * STRIDE)
		check(drawn(batch, index).is_equal_approx(Transform3D(back * was.basis, was.origin)), "piece %d keeps its shape in a stretched room" % index)
		check(tail(batch.multimesh.buffer, index) == tail(given, index), "piece %d keeps its colour in a stretched room" % index)
		check((BatchPoses.of(batch)[index] as Transform3D).is_equal_approx(was), "piece %d is still known at its own size in a stretched room" % index)
	check(batch.multimesh.visible_instance_count == 2, "a batch turned back draws as many pieces as before")
	batch.free()

func stood_round() -> void:
	for yaw: float in [0.0, PI * 0.5]:
		var place := Vector3(3.0, 0.0, 1.0)
		var rows := BatchPoses.to_rows([Transform3D(Basis(Vector3.UP, yaw), place)])
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.instance_count = 1
		many.buffer = rows
		var batch := MultiMeshInstance3D.new()
		batch.name = "Terrain_scatter"
		batch.multimesh = many
		batch.set_meta("decorative", true)
		BatchPoses.keep_rows(batch, rows, 12)
		var room := MapRoomView.new()
		room.add_child(batch)
		var before := PropSlots.occupied(room)
		check(not before.is_empty(), "a rock takes its place in the room")
		LocalSpaceRoot.unstretch_by(room, Vector2(5.0, 0.375))
		check(BatchPoses.from_rows(many.buffer, 0).basis.get_scale().distance_to(Vector3.ONE) > 0.5, "the room is drawn stretched, the rock turned back")
		check(PropSlots.occupied(room) == before, "a rock at yaw %.2f takes as much room in a stretched room: %s, not %s" % [yaw, PropSlots.occupied(room), before])
		room.free()

func held() -> void:
	var given := laid()
	var batch := whole(given)
	BatchPoses.keep(batch, [])
	batch.remove_meta(BatchPoses.META)
	BatchPoses.hold_rows(batch, given, STRIDE)
	check(not BatchPoses.has(batch) and BatchPoses.of(batch).is_empty(), "numbers only held do not make the batch's pieces something that stands in the room")
	BatchPoses.turn(batch, Basis.from_scale(Vector3.ONE * 0.5))
	check(is_equal_approx(drawn(batch, 0).basis.get_scale().x, 0.5), "a batch whose numbers are only held turns too")
	batch.free()
